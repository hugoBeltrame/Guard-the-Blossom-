--!strict
-- Relie les menus, les commandes et le serveur, et fait avancer tous les dessins à chaque image.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local moi = Players.LocalPlayer
local Catalogue = require(RS:WaitForChild("Jeu"):WaitForChild("Catalogue"))
local E = require(RS.Jeu.Equilibrage)
local Reseau = require(RS.Jeu.Reseau)
local Menus = script.Parent:WaitForChild("MenusBlossom")
local Api: any = require(Menus:WaitForChild("Api"))
local Appareil: any = require(Menus:WaitForChild("Appareil"))
local Armes = require(script.Armes)
local Constructions = require(script.Constructions)
local Decor = require(script.Decor)
local Guide = require(script.Guide)
local Insectes = require(script.Insectes)
local Menace = require(script.Menace)
local Message = require(script.Message)
local Modeles = require(script.Modeles)
local Sons = require(script.Sons)
require(script.Effets)

local enJeu = false
local construit = false
local boss = false -- un boss a été annoncé cette nuit
local fini: string? = nil

------------------------------------------------------------ serveur -> menus
Reseau.quand("Etat", function(cle: string, valeur: any)
	Api.changer(cle, valeur)
	if cle == "tuto" then
		Guide.montrer(if valeur then valeur.but else nil)
	end
	if cle == "terriers" then
		Menace.montrer(valeur)
	end
	if cle == "depart" and valeur then
		Sons.jouer(if valeur > 1 then "compte" else "depart")
	end
end)
Reseau.quand("Gain", function(id: string, n: number)
	Api.gain(id, n)
	Sons.jouer("ramasser")
end)
Reseau.quand("Annonce", function(genre: string, n: any)
	Api.annoncer(genre, n)
	boss = genre == "boss"
	Sons.attenuer(2.5)
end)
Reseau.quand("Message", Message)
Reseau.quand("Decouverte", function(id: string, pieces: number)
	Api.decouverte(id, pieces)
end)
Reseau.quand("Bravo", function()
	Sons.jouer("fabriquer")
end)
Reseau.quand("Ouvrir", function(nom: string)
	if Api.base() == nil then
		Api.ouvrir(nom)
	end
end)
Reseau.quand("Fermer", function()
	local ouvert = Api.calque()
	if not enJeu and (ouvert == "groupe" or ouvert == "tuto") then
		Api.fermer()
	end
end)
Reseau.quand("Partie", function()
	enJeu, fini, boss = true, nil, false
	Api.changer("choix", 1) -- le serveur repart aussi de la première case
	Api.partie()
end)
Reseau.quand("Fin", function(gagne: boolean)
	enJeu = false
	fini = if gagne then "victoire" else "defaite"
	Constructions.mode(false)
	Api.fin(gagne)
end)
Reseau.quand("Lobby", function(prive: boolean)
	enJeu, fini = false, nil
	Constructions.mode(false)
	-- au retour d'une partie, on range ses menus
	if Api.base() == "jeu" then
		Api.lobby()
	end
	if prive then
		Api.attente("On attend le reste du groupe")
	elseif Api.base() == "attente" then
		Api.titre()
	end
end)
Reseau.quand("Attente", function(phrase: string)
	Api.attente(phrase)
end)

------------------------------------------------------------ menus -> serveur
local a = Api.actions
for _, nom in { "CreerGroupe", "QuitterGroupe", "Acheter", "ChoisirCase", "Fabriquer", "Jeter", "ToutJeter", "PasserJour", "FaireTuto", "PasserTuto", "Rejouer", "RetourLobby" } do
	a[nom]:quand(function(...)
		Reseau.demander(nom, ...)
	end)
end
local function construire()
	local raison = Constructions.agir()
	if raison then
		Message(raison)
		Sons.jouer("impossible")
	end
end
for _, nom in { "Jeter", "ToutJeter" } do
	a[nom]:quand(function()
		Sons.jouer("jeter")
	end)
end
a.Tourner:quand(Constructions.pivoter)

-- La table et le trou ne marchent que de près : la touche F ouvre le plus proche des deux
local LIEUX = {
	atelier = { tag = "TableAssemblage", texte = "Va à la table d'assemblage" },
	trou = { tag = "TrouRessources", texte = "Va au trou près de l'arbre" },
} :: { [string]: { tag: string, texte: string, pos: Vector3? } }
local function distance(l: { tag: string, texte: string, pos: Vector3? }): number
	local m = game:GetService("CollectionService"):GetTagged(l.tag)[1]
	if not l.pos and m and m:IsA("Model") and #m:GetChildren() > 0 then
		l.pos = m:GetBoundingBox().Position
	end
	local r = moi.Character and moi.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if l.pos and r then ((l.pos - r.Position) * Vector3.new(1, 0, 1)).Magnitude else math.huge
end
Api.peutOuvrir = function(nom: string): boolean
	local l = LIEUX[nom]
	if l and enJeu and distance(l) > 22 then
		Message(l.texte)
		Sons.jouer("impossible")
		return false
	end
	return true
end
Api.troploin = function()
	Message("Approche-toi de la table ou du trou")
	Sons.jouer("impossible")
end
task.spawn(function()
	while true do
		task.wait(0.15)
		local proche: string?, mieux = nil, 22
		if enJeu then
			for nom, l in LIEUX do
				local d = distance(l)
				if d < mieux then
					proche, mieux = nom, d
				end
			end
		end
		if Api.etat.lieu ~= proche then
			Api.changer("lieu", proche)
		end
	end
end)

------------------------------------------------------------ frapper
local pret = 0
local maintenu = false
-- Les arbres, rochers et buissons, avec leur pied et leur rayon
local noeuds: { [Model]: { pos: Vector3, rayon: number } } = {}
local function noeud(m: Model, tag: string): { pos: Vector3, rayon: number }?
	if not noeuds[m] and m:IsDescendantOf(workspace) and #m:GetChildren() > 0 then
		local cf, t = m:GetBoundingBox()
		noeuds[m] = { pos = cf.Position - Vector3.new(0, t.Y / 2, 0), rayon = if tag == "Bois" then 2.5 else math.min(t.X, t.Z) / 2 }
	end
	return noeuds[m]
end

-- Sans souris, on vise tout seul : l'insecte à portée, sinon ce que l'outil sait récolter
local PLAT = Vector3.new(1, 0, 1)
local function viserSeul(r: BasePart, a: any): Vector3
	local cam = workspace.CurrentCamera.CFrame.LookVector
	local devant = (cam * PLAT).Unit
	local origine = r.Position + Vector3.new(0, 1.2, 0)
	local pres = a.genre ~= "tir" and a.genre ~= "bombe" and a.genre ~= "sort"
	local but: Vector3?, mieux = nil, math.huge
	for _, p in (workspace:FindFirstChild("Insectes") :: Instance):GetChildren() do
		if p:IsA("BasePart") then
			local f = Catalogue[p:GetAttribute("Modele") :: string]
			local c = p.Position + Vector3.new(0, f.taille.Y / 2, 0)
			local e = (c - origine) * PLAT
			local d = math.max(0, e.Magnitude - math.min(f.taille.X, f.taille.Z) / 2)
			local face = if e.Magnitude > 0.5 then e.Unit:Dot(devant) else 1
			-- de loin, on tire vers là où l'on regarde
			if d < a.portee + (if pres then 2 else 0) and (pres or face > 0.35) then
				local note = d * (2 - face)
				if note < mieux then
					but, mieux = c, note
				end
			end
		end
	end
	if but then
		return but - origine
	end
	if a.genre == "coup" then
		-- d'abord ce que l'outil casse ; sinon le reste, et le serveur dira quel outil prendre
		for _, bon in { true, false } do
			mieux = math.huge
			for tag in E.recolte :: any do
				if ((tag == "Pierre") == (a.pierre ~= nil)) ~= bon then
					continue
				end
				for _, m in CollectionService:GetTagged(tag) do
					local n = if m:IsA("Model") and not m:GetAttribute("Epuise") then noeud(m, tag) else nil
					if n then
						local e = (n.pos - origine) * PLAT
						local d = e.Magnitude - n.rayon
						local haut = origine.Y - n.pos.Y
						if d < a.portee and d < mieux and haut > -9 and haut < 14 and e.Magnitude > 0.5 then
							but, mieux = e, d
						end
					end
				end
			end
			if but then
				return but
			end
		end
		return r.CFrame.LookVector * PLAT
	end
	return cam
end

-- `ou` : le point de l'écran qu'on vient de toucher
local function viser(arme: any, ou: Vector2?): Vector3?
	local r = moi.Character and moi.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = workspace.CurrentCamera
	if not r then
		return nil
	end
	local rayon: Ray
	if ou then
		rayon = cam:ViewportPointToRay(ou.X, ou.Y)
	elseif Appareil.mode ~= "clavier" then
		local d = viserSeul(r, arme)
		return if d.Magnitude > 0.1 then d.Unit else nil
	elseif UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
		local p = UserInputService:GetMouseLocation()
		rayon = cam:ViewportPointToRay(p.X, p.Y)
	else
		rayon = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y * 0.45)
	end
	local origine = r.Position + Vector3.new(0, 1.2, 0)
	-- un insecte proche de la ligne de visée est pris pour cible
	local but, mieux = nil, 6
	for _, p in (workspace:FindFirstChild("Insectes") :: Instance):GetChildren() do
		if p:IsA("BasePart") then
			local f = Catalogue[p:GetAttribute("Modele") :: string]
			local c = p.Position + Vector3.new(0, f.taille.Y / 2, 0)
			local e = c - rayon.Origin
			local d = (e - rayon.Direction * e:Dot(rayon.Direction)).Magnitude - math.min(f.taille.X, f.taille.Z) / 2
			if e:Dot(rayon.Direction) > 0 and d < mieux and (c - origine).Magnitude < 140 then
				but, mieux = c, d
			end
		end
	end
	if not but then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { moi.Character :: Instance }
		local t = workspace:Raycast(rayon.Origin, rayon.Direction * 300, params)
		but = if t then t.Position else rayon.Origin + rayon.Direction * 150
	end
	local dir = (but :: Vector3) - origine
	return if dir.Magnitude > 0.5 then dir.Unit else nil
end

local function frapper(ou: Vector2?)
	local id = moi:GetAttribute("Arme") :: string?
	local corps = moi.Character
	local h = corps and corps:FindFirstChildOfClass("Humanoid")
	if not enJeu or not corps or not h or h.Health <= 0 or not id or id == "" or not E.armes[id] or os.clock() < pret or Api.calque() ~= nil then
		return
	end
	local dir = viser(E.armes[id], ou)
	if not dir then
		return
	end
	pret = os.clock() + Catalogue[id].anims.Action.duree
	Armes.frapper(corps, id)
	Reseau.demander("Frapper", dir)
	-- le corps se tourne vers la cible
	local r = corps:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plat = dir * Vector3.new(1, 0, 1)
	if r and plat.Magnitude > 0.1 then
		r.CFrame = CFrame.lookAlong(r.Position, plat)
	end
end

Api.maintenir = function(oui: boolean)
	maintenu = oui
	if oui then
		frapper()
	end
end
Api.construire = construire
Api.sauter = function()
	local h = moi.Character and moi.Character:FindFirstChildOfClass("Humanoid")
	-- pas h.Jump : les commandes tactiles de Roblox le remettent à false avant qu'il serve
	if h and h.FloorMaterial ~= Enum.Material.Air then
		h:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

UserInputService.InputBegan:Connect(function(input, pris)
	if pris or game:GetService("GuiService").MenuIsOpen then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		if construit then
			construire()
		else
			maintenu = true
			frapper()
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		maintenu = false
	end
end)
local doigt: Vector2? = nil -- dernier endroit touché, pour l'aperçu sur téléphone
UserInputService.TouchTapInWorld:Connect(function(ou, pris)
	if pris then
		return
	end
	local point = ou -- déjà dans le repère de la caméra
	if construit then
		-- on touche une case : la pièce s'y pose
		doigt = point
		Constructions.viser(0, (doigt :: Vector2).X, (doigt :: Vector2).Y)
		construire()
	else
		frapper(point)
	end
end)

-- Sans souris, la pièce se pose devant le joueur : plus la caméra regarde loin, plus elle s'éloigne
local function devant(cam: Camera): Vector2
	local r = moi.Character and moi.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then
		local v = cam.CFrame.LookVector
		local plat = v * PLAT
		if plat.Magnitude > 0.05 then
			local loin = math.clamp(6 * plat.Magnitude / math.max(0.05, -v.Y), 7, 26)
			local s = cam:WorldToViewportPoint(r.Position - Vector3.new(0, 3, 0) + plat.Unit * loin)
			if s.Z > 0 then
				return Vector2.new(s.X, s.Y)
			end
		end
	end
	return cam.ViewportSize / 2
end

------------------------------------------------------------ à chaque image
local horloge = 0
RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	horloge += dt
	local cam = workspace.CurrentCamera
	if maintenu then
		frapper()
	end
	construit = enJeu and Api.calque() == "construction"
	if not construit then
		doigt = nil
	end
	Constructions.mode(construit, if construit then Api.etat.piece else nil, if construit then Api.etat.outil else nil)
	if construit then
		-- la pièce suit la souris ; au doigt, elle reste où l'on a touché ; à la manette, devant le joueur
		local p: Vector2
		local depuis: Vector3?, vers: Vector3? = nil, nil
		if Appareil.mode == "clavier" then
			p = UserInputService:GetMouseLocation()
		elseif Appareil.mode == "tactile" and doigt then
			p = doigt :: Vector2
		else
			p = devant(cam)
			local r = moi.Character and moi.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				depuis, vers = r.Position, (cam.CFrame.LookVector * PLAT).Unit
			end
		end
		Constructions.viser(dt, p.X, p.Y, depuis, vers)
		local _, cible = Constructions.cible()
		if cible ~= Api.etat.cible then
			Api.changer("cible", cible)
		end
	end
	Guide.avancer(horloge)
	Menace.avancer(horloge, cam)
	Insectes.avancer(dt, cam.CFrame)
	Constructions.avancer(dt, cam.CFrame)
	Armes.avancer(dt)
	Modeles.dessiner()
	Decor.avancer(dt)
	local nuit = workspace:GetAttribute("Nuit") == true
	if not nuit then
		boss = false
	end
	if fini then
		Sons.musique(fini, true)
	else
		Sons.musique(if not enJeu then "lobby" elseif not nuit then "jour" elseif boss then "boss" else "nuit")
	end
	Decor.butin(horloge)
end)

------------------------------------------------------------ sons
-- Les menus font leurs bruits avec le même module que le jeu
local Etat: any = require(Menus:WaitForChild("Etat"))
local UI: any = require(Menus:WaitForChild("UI"))
local MENUS = { jour = "annonce_jour", nuit = "annonce_nuit", boss = "annonce_nuit" } :: { [string]: string }
UI.son = function(nom: string)
	Sons.jouer(MENUS[nom] or nom)
end
Sons.volumes(Etat.v.reglages.musique, Etat.v.reglages.effets)
Etat.quand(script, "tutoFait", function(fait: boolean?)
	if fait then
		Reseau.demander("TutoVu")
	end
end)
Etat.quand(script, "reglages", function(r: any)
	Sons.volumes(r.musique, r.effets)
end)

-- Aïe
local function corps(c: Model)
	local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		local pv = h.Health
		h.HealthChanged:Connect(function(n)
			if n < pv - 1 then
				Sons.jouer("joueur_touche")
			end
			pv = n
		end)
	end
end
moi.CharacterAdded:Connect(corps)
if moi.Character then
	task.spawn(corps, moi.Character)
end
-- Au téléphone, la caméra de Roblox suit nos déplacements : le saut de la map au lobby la retourne.
-- On la coupe deux images pour qu'elle oublie d'où l'on vient, et on la remet dans notre dos.
-- Au lancement, deux personnages se suivent de très près et elle garde parfois le premier : on lui redonne le bon.
local function dos(c: Model)
	local r = c:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
	task.wait(0.1)
	if not r or not h or moi.Character ~= c then
		return
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	RunService.Heartbeat:Wait()
	RunService.Heartbeat:Wait()
	local t = r.Position + Vector3.new(0, 1.5, 0)
	cam.CFrame = CFrame.lookAt(t - r.CFrame.LookVector * 12 + Vector3.new(0, 4, 0), t)
	cam.CameraSubject = h
	cam.CameraType = Enum.CameraType.Custom
end
moi.CharacterAdded:Connect(dos)
if moi.Character then
	task.spawn(dos, moi.Character)
end

while not Api.pret do
	task.wait()
end
Insectes.commencer()
Constructions.commencer()
Armes.commencer()
task.spawn(Decor.commencer)
Reseau.demander("Pret")
