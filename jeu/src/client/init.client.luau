--!strict
-- Relie les menus, les commandes et le serveur, et fait avancer tous les dessins à chaque image.
local ContentProvider = game:GetService("ContentProvider")
local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local moi = Players.LocalPlayer
local Catalogue = require(RS:WaitForChild("Jeu"):WaitForChild("Catalogue"))
local E = require(RS.Jeu.Equilibrage)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Menus = script.Parent:WaitForChild("MenusBlossom")
local Api: any = require(Menus:WaitForChild("Api"))
local Donnees: any = require(Menus:WaitForChild("Donnees"))
local Appareil: any = require(Menus:WaitForChild("Appareil"))
local Armes = require(script.Armes)
local Cinema = require(script.Cinema)
local Compagnons = require(script.Compagnons)
local Constructions = require(script.Constructions)
local Decor = require(script.Decor)
local Furie = require(script.Furie)
local Guide = require(script.Guide)
local Insectes = require(script.Insectes)
local Marchand = require(script.Marchand)
local Menace = require(script.Menace)
local Message = require(script.Message)
local Modeles = require(script.Modeles)
local Mort = require(script.Mort)
local Sol = require(script.Sol)
local Sons = require(script.Sons)
local Tableaux = require(script.Tableaux)
local Fiches = require(script.Fiches)
local Vitrine = require(script.Vitrine)
local Skins: any = require(Menus:WaitForChild("Skins"))
local Offres: any = require(Menus:WaitForChild("Offres"))
require(script.Etiquettes)
require(script.Effets)

local enJeu = false
local construit = false
local fini: string? = nil
local voyage: any = TeleportService:GetLocalPlayerTeleportData()
local apresTuto = type(voyage) == "table" and voyage.apresTuto == true
local retour = type(voyage) == "table" and voyage.retour == true -- il sort d'une partie : pas de menu titre

------------------------------------------------------------ serveur -> menus
Reseau.quand("Etat", function(cle: string, valeur: any)
	if cle == "reglages" then
		-- ceux qu'on avait choisis la dernière fois, par-dessus les réglages de départ
		for nom, x in valeur or {} do
			Api.etat.reglages[nom] = x
		end
		valeur = Api.etat.reglages
	end
	Api.changer(cle, valeur)
	if cle == "tuto" then
		Guide.montrer(if valeur then valeur.but else nil)
	end
	if cle == "troc" and valeur and Api.base() == nil and Api.calque() ~= "echange" then
		-- une demande arrive, ou la nôtre est acceptée : l'écran s'ouvre, sauf si on fait autre chose
		if valeur.etat == "invite" and Api.calque() ~= nil then
			Message(`{valeur.nom} veut échanger : ouvre ton INVENTAIRE`, 5)
		else
			Api.ouvrir("echange")
		end
		Sons.jouer("ouvrir")
	end
	if cle == "terriers" then
		Menace.montrer(valeur)
	end
	if cle == "marchand" then
		Marchand.montrer(if valeur then valeur.pos else nil)
	end
	if cle == "reste" and valeur then
		-- la fin du jour approche
		if valeur == 30 then
			Message("Plus que 30 secondes avant la nuit !")
		end
		if valeur <= 10 and valeur > 0 then
			Sons.jouer("compte")
		end
	end
	if cle == "special" and valeur then
		local s = Donnees.speciales[valeur]
		Message(`Cette nuit : {s.nom}. {s.texte}`, 5)
	end
	if cle == "depart" and valeur then
		Sons.jouer(if valeur > 1 then "compte" else "depart")
	end
end)
Reseau.quand("Gain", function(id: string, n: number)
	Api.gain(id, n)
	Sons.jouer("ramasser")
end)
-- Un modèle jamais vu s'affiche gris le temps que ses textures arrivent. Ceux des prochains bandeaux
-- sont donc dessinés un peu avant, presque transparents, derrière tout le reste.
local chauffe: ScreenGui? = nil
local function chauffer(ids: { string })
	if chauffe then
		chauffe:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name, g.DisplayOrder, g.ResetOnSpawn = "Chauffe", -20, false
	g.Parent = moi:WaitForChild("PlayerGui")
	chauffe = g
	local x = 0
	for _, id in ids do
		for _, nom in { id, id .. "Furie" } do
			if Catalogue[nom] then
				local f = Instance.new("Frame")
				-- minuscules et côte à côte, tout en bas : empilés en grand, ils faisaient un fantôme au milieu de l'écran
				f.BackgroundTransparency, f.Size, f.Position = 1, UDim2.fromOffset(6, 6), UDim2.new(0, x, 1, -6)
				x += 6
				f.Parent = g
				Vitrine.creer(f, nom)
				local image = f:FindFirstChildWhichIsA("ViewportFrame")
				if image then
					image.ImageTransparency = 0.98
				end
			end
		end
	end
end
Reseau.quand("Chauffe", chauffer)
-- Dans le lobby : les animaux des box, pour qu'ils aient leurs couleurs dès la première ouverture de la boutique
local function chaufferAnimaux()
	local ids = {}
	for _, b in Skins.box do
		if b.compagnons then
			for _, c in b.chances do
				table.insert(ids, Skins.lot(c[1]).modele)
			end
		end
	end
	chauffer(ids)
end
task.delay(2, function()
	if not enJeu then
		chaufferAnimaux()
	end
end)
Reseau.quand("Annonce", function(genre: string, n: any, special: string?, vedette: string?)
	apresTuto = apresTuto or genre == "tuto"
	if genre == "boss" then
		-- d'abord la caméra sur le boss, ensuite son bandeau
		task.wait(0.4)
		while Cinema.encours do
			task.wait(0.1)
		end
		if not enJeu then
			return
		end
	end
	Api.annoncer(genre, n, special, vedette)
	Sons.attenuer(if genre == "boss" then 2.5 else 1.5)
end)
Reseau.quand("Message", function(texte: string, duree: number?)
	-- une explication longue attend qu'on ait fermé son menu
	local debut = os.clock()
	while duree and Api.calque() and os.clock() - debut < 12 do
		task.wait(0.1)
	end
	Message(texte, duree)
end)
Reseau.quand("Decouverte", function(id: string, pieces: number)
	Api.decouverte(id, pieces)
end)
Reseau.quand("Cadeau", function(jour: number, pieces: number)
	Api.cadeau(jour, pieces)
	Sons.jouer("fabriquer")
end)
Reseau.quand("Box", function(box: string, theme: string, arme: string?, double: number?)
	if Api.base() == nil then
		Api.box(box, theme, arme, double)
	else
		-- en pleine partie, pas de grande ouverture devant les insectes
		Message(`{Skins.parBox[box].nom} : {if arme then Skins.arme[arme] .. " " else ""}{Skins.lot(theme).nom} !`, 5)
	end
end)
-- Un lot connu d'avance vient d'être donné (temps de jeu, passe)
Reseau.quand("Lot", function(lot: any)
	Sons.jouer("fabriquer")
	if lot.objet then
		Message(`{(Skins.objet(lot.objet) :: any).nom} est dans ton inventaire !`, 4)
	elseif lot.pieces then
		Message(`+{lot.pieces} pièces !`)
	end
end)
-- Un achat en Robux est arrivé
Reseau.quand("Merci", function(nom: string)
	Sons.jouer("fabriquer")
	local a = Offres.article[nom]
	Message(if nom == Offres.saison.passe then "Merci ! Ta passe de saison est ouverte" elseif a then `Merci ! {a.nom} : c'est à toi` else "Merci !", 5)
end)
Reseau.quand("Renaissance", function(nom: string)
	Sons.jouer("depart")
	Message(`{nom} a sauvé le sakura : il refleurit !`, 5)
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
	enJeu, fini, retour = true, nil, true
	Cinema.couper()
	chauffer({ "Soleil" })
	Api.changer("choix", 1) -- le serveur repart aussi de la première case
	Api.partie()
end)
Reseau.quand("Fin", function(gagne: boolean)
	enJeu = false
	fini = if gagne then "victoire" else "defaite"
	Constructions.mode(false)
	Cinema.couper()
	if gagne then
		-- toute l'équipe pose devant l'arbre, puis l'écran de fin
		Api.fermer()
		Api.mort(nil)
		Cinema.victoire(function()
			if fini then
				Api.fin(true)
			end
		end)
	else
		Api.fin(false)
	end
end)
Reseau.quand("Lobby", function(prive: boolean, rate: boolean?)
	enJeu, fini = false, nil
	Cinema.couper()
	Constructions.mode(false)
	-- au retour d'une partie, on range ses menus
	local cadeaux = apresTuto
	apresTuto = false
	local direct = Api.base() == "jeu" or rate or cadeaux or retour
	retour = false
	if direct then
		-- le tuto est fini : droit dans le lobby, où les cadeaux du jour s'ouvrent
		Api.lobby(cadeaux)
	end
	if prive then
		Api.attente("On attend le reste du groupe")
	elseif Api.base() == "attente" and not direct then
		Api.titre()
	end
end)
Reseau.quand("Attente", function(phrase: string)
	if fini then
		fini = nil -- on quitte pendant la pose de victoire : pas d'écran de fin par-dessus
	end
	Cinema.couper()
	if enJeu then
		enJeu = false
		Constructions.mode(false)
	end
	Api.attente(phrase)
	Sons.jouer("depart")
end)

------------------------------------------------------------ menus -> serveur
local a = Api.actions
for _, nom in { "CreerGroupe", "QuitterGroupe", "Acheter", "Style", "PrendreCadeau", "PrendreTemps", "PrendrePasse", "Recycler", "OuvrirBox", "Skin", "AcheterRobux", "ChoisirCase", "Fabriquer", "Jeter", "ToutJeter", "Lacher", "PasserJour", "PasserEtape", "FaireTuto", "Echanger", "Rejouer", "RetourLobby", "Reglage", "Troc" } do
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
for _, nom in { "Jeter", "ToutJeter", "Lacher" } do
	a[nom]:quand(function()
		Sons.jouer("jeter")
	end)
end
a.Tourner:quand(Constructions.pivoter)

-- La table, le trou et le marchand ne marchent que de près : la touche F ouvre le plus proche
local LIEUX = {
	atelier = { tag = "TableAssemblage", texte = "Va à la table d'assemblage" },
	trou = { tag = "TrouRessources", texte = "Va au trou près de l'arbre" },
	marchand = { tag = "", texte = "Approche-toi du marchand" },
} :: { [string]: { tag: string, texte: string, pos: Vector3? } }
local function distance(l: { tag: string, texte: string, pos: Vector3? }): number
	if l == LIEUX.marchand then
		l.pos = Marchand.pos -- il n'est là que certains jours
	end
	local m = l.tag ~= "" and game:GetService("CollectionService"):GetTagged(l.tag)[1]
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
	Message(if Marchand.pos then "Approche-toi de la table, du trou ou du marchand" else "Approche-toi de la table ou du trou")
	Sons.jouer("impossible")
end
task.spawn(function()
	while true do
		task.wait(0.15)
		local proche: string?, mieux = nil, 22
		if enJeu and not Mort.retour(moi) then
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

-- Les têtes en haut à droite, et la surbrillance des coéquipiers
task.spawn(function()
	local avant = ""
	while true do
		task.wait(0.2)
		Mort.eclairer(enJeu)
		local liste, cle = {}, ""
		local tous = Players:GetPlayers()
		table.sort(tous, function(x: Player, y: Player)
			-- nous d'abord
			return if (x == moi) ~= (y == moi) then x == moi else x.UserId < y.UserId
		end)
		for i, j in tous do
			local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			local retour = Mort.retour(j)
			local debout = h ~= nil and h.Health > 0 and not retour
			local pv = if h and debout then math.ceil(h.Health / math.max(1, h.MaxHealth) * 20) / 20 else 0
			liste[i] = { id = j.UserId, nom = j.DisplayName, vivant = debout, pv = pv, retour = retour }
			cle ..= `{j.UserId} {pv} {if retour then math.round(retour) else debout};`
		end
		if cle ~= avant then
			avant = cle
			Api.changer("equipe", liste)
		end
	end
end)

------------------------------------------------------------ frapper
local pret = 0
local maintenu = false
local PLAT = Vector3.new(1, 0, 1)
local TIRS = { tir = true, bombe = true, sort = true } :: { [string]: boolean }

-- On frappe droit devant le personnage. Un tir peut s'incliner vers l'insecte qui est devant lui.
local function viser(arme: any): Vector3?
	local r = moi.Character and moi.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return nil
	end
	local devant = (r.CFrame.LookVector * PLAT).Unit
	if not TIRS[arme.genre] then
		return devant
	end
	local origine = r.Position + Vector3.new(0, 1.2, 0)
	local but: Vector3?, mieux = nil, math.huge
	for _, p in (workspace:FindFirstChild("Insectes") :: Instance):GetChildren() do
		if p:IsA("BasePart") then
			local f = Catalogue[p:GetAttribute("Modele") :: string]
			local e = p.Position + Vector3.new(0, f.taille.Y / 2, 0) - origine
			local plat = e * PLAT
			if plat.Magnitude > 0.5 and e.Magnitude < arme.portee then
				local face = plat.Unit:Dot(devant)
				local note = plat.Magnitude * (1 + 6 * (1 - face))
				if face > 0.88 and note < mieux then
					but, mieux = e, note
				end
			end
		end
	end
	if not but and arme.zone then
		-- personne en face : la bombe ou le sort tombe au sol, un peu plus loin
		local p = r.Position + devant * arme.portee * 0.5
		but = Vector3.new(p.X, Grille.sol(p.X, p.Z) or r.Position.Y - 3, p.Z) - origine
	end
	return if but then but.Unit else devant
end

local function frapper()
	local id = moi:GetAttribute("Arme") :: string?
	local corps = moi.Character
	local h = corps and corps:FindFirstChildOfClass("Humanoid")
	if not enJeu or not corps or not h or h.Health <= 0 or Cinema.encours or not id or id == "" or not E.armes[id] or os.clock() < pret or Api.calque() ~= nil then
		return
	end
	local dir = viser(E.armes[id])
	if not dir then
		return
	end
	pret = os.clock() + Catalogue[id].anims.Action.duree
	Armes.frapper(corps, id)
	Reseau.demander("Frapper", dir)
end

Api.maintenir = function(oui: boolean)
	maintenu = oui
	if oui then
		frapper()
	end
end
Api.construire = construire
Insectes.arrive = function(piece: BasePart, fiche: any)
	-- pas pendant qu'il construit ou lit un menu, ni quand il attend de revenir
	if enJeu and Api.calque() == nil and not Mort.retour(moi) then
		Cinema.boss(piece, fiche)
	end
end
Insectes.phase = function(objet: string)
	Api.annoncer("phase", objet)
end
Api.modele3d = Vitrine.creer
Api.arsenal = Fiches
-- les barres de l'index : un boss a mille fois la vie d'une fourmi, on compare donc les ordres de grandeur
Api.insecte = function(id: string): { [string]: number }
	local f = Catalogue[id]
	local s = E.insectes[f.objet]
	local fort = f.rang == 2 and not f.boss
	local function part(x: number, bas: number, haut: number): number
		return math.clamp(math.log(x / bas) / math.log(haut / bas), 0.05, 1)
	end
	return {
		vie = part(s.pv * (if fort then E.ELITE.pv else 1), 35, 16000),
		degats = part(s.degats * (if fort then E.ELITE.degats else 1), 6, 190),
		allure = part(s.allure * (if fort then E.ELITE.allure else 1), 7, 30),
	}
end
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
		frapper()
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
local DERNIERS = { Colosse = true, Lucane = true, Ryu = true } :: { [string]: boolean } -- le dernier boss de chaque difficulté a sa musique
RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	horloge += dt
	local cam = workspace.CurrentCamera
	Sol.camera(cam)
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
	Menace.avancer(horloge)
	Insectes.avancer(dt, cam.CFrame)
	Constructions.avancer(dt, cam.CFrame)
	Armes.avancer(dt)
	Mort.avancer(dt)
	Compagnons.avancer(dt, cam.CFrame)
	Marchand.avancer(dt)
	Tableaux.avancer(dt, cam.CFrame.Position)
	Modeles.dessiner()
	Vitrine.avancer(dt)
	Decor.avancer(dt)
	local nuit = workspace:GetAttribute("Nuit") == true
	local boss = Insectes.boss()
	if fini then
		Sons.musique(fini, true)
	else
		Sons.musique(if not enJeu then "lobby" elseif not nuit then "jour" elseif boss and DERNIERS[boss] then "bossFinal" elseif boss then "boss" else "nuit")
	end
	Decor.butin(horloge)
	Cinema.avancer(dt)
	Furie.camera(dt)
end)

------------------------------------------------------------ sons
-- Les menus font leurs bruits avec le même module que le jeu
local Etat: any = require(Menus:WaitForChild("Etat"))
local UI: any = require(Menus:WaitForChild("UI"))
local MENUS = { jour = "annonce_jour", nuit = "annonce_nuit", boss = "annonce_boss", phase = "", marchand = "annonce_marchand", tuto = "annonce_tuto" } :: { [string]: string }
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

-- La manette tremble, sauf si les secousses sont coupées dans les réglages
local function vibrer(force: number, duree: number)
	if Appareil.mode ~= "manette" or Etat.v.reglages.secousses == false then
		return
	end
	pcall(function()
		HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, force)
		task.delay(duree, function()
			HapticService:SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Large, 0)
		end)
	end)
end

-- Aïe
local function corps(c: Model)
	local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		local pv = h.Health
		h.HealthChanged:Connect(function(n)
			if n < pv - 1 then
				Sons.jouer("joueur_touche")
				vibrer(0.6, 0.18)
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
if apresTuto or retour then
	Api.attente("Retour au lobby") -- pas de menu titre : il vient de jouer
end
Insectes.commencer()
Constructions.commencer()
Armes.commencer()
Mort.commencer(function(secondes: number)
	maintenu = false
	if enJeu then
		Api.mort(secondes)
	end
end, function(par: string?, k: number)
	if enJeu then
		Api.releve(par, k)
	end
end)
moi.CharacterAdded:Connect(function()
	Api.mort(nil)
end)
task.spawn(Decor.commencer)
task.spawn(Tableaux.commencer)
local function precharger(lot: { Instance })
	pcall(function()
		ContentProvider:PreloadAsync(lot)
	end)
end
-- Dans le lobby, on télécharge déjà la map de la partie, petit à petit : l'arrivée est bien plus rapide
task.delay(5, function()
	local maillages = RS:FindFirstChild("MapMaillages")
	local lot: { Instance } = {}
	for _, p in if maillages and not enJeu then maillages:GetDescendants() else {} do
		if p:IsA("MeshPart") then
			table.insert(lot, p)
			if #lot == 12 then
				precharger(lot)
				lot = {}
				task.wait(0.2)
			end
		end
	end
	precharger(lot)
end)
task.spawn(require(script.Prix) :: () -> ())
Reseau.demander("Pret")
