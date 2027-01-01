--!strict
--[[
Les deux moments où la caméra quitte le joueur :
	Cinema.boss(piece, fiche)      -- un boss sort de terre : on vole jusqu'à lui, on tourne autour, et on revient
	Cinema.victoire(apres)         -- toute l'équipe pose devant le grand sakura, puis `apres` ouvre l'écran de fin
L'interface se cache pendant ce temps. PASSER coupe la scène. Le serveur protège les joueurs pendant l'arrivée d'un boss.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Effets = require(script.Parent.Effets)
local Furie = require(script.Parent.Furie)
local Mort = require(script.Parent.Mort)
local Pantin = require(script.Parent.Pantin)
local Sol = require(script.Parent.Sol)
local Sons = require(script.Parent.Sons)

local Cinema = { encours = false }
local moi = Players.LocalPlayer
local PLAT = Vector3.new(1, 0, 1)

-- Une scène : où est la caméra à l'instant `t` (nil : c'est fini), et ce qu'il faut ranger après
type Scene = { t: number, duree: number, vue: (number, number) -> CFrame, ranger: () -> (), retour: boolean, depart: CFrame, fov: number }
local scene: Scene? = nil
local dossier = Instance.new("Folder")
dossier.Name = "Cinema"
dossier.Parent = workspace

local function doux(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

------------------------------------------------------------ les bandes noires et le bouton
local bandes: { Frame } = {}
local ecran: ScreenGui? = nil
local passer: TextButton
local function bande(y: number): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.fromHex("#1a0f2e")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0, y), UDim2.fromScale(0, y), UDim2.fromScale(1, 0)
	f.Parent = ecran
	return f
end
local function fabriquer()
	if ecran then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name, g.DisplayOrder, g.ResetOnSpawn, g.Enabled = "Cinema", 30, false, false
	g.ScreenInsets = Enum.ScreenInsets.None
	ecran = g
	bandes = { bande(0), bande(1) }
	passer = Instance.new("TextButton")
	passer.Text, passer.Font, passer.TextScaled, passer.TextColor3 = "PASSER", Enum.Font.Arcade, true, Color3.fromHex("#ffe9f7")
	passer.BackgroundColor3, passer.BorderSizePixel, passer.AutoButtonColor = Color3.fromHex("#4a2a63"), 0, false
	passer.AnchorPoint, passer.Position, passer.Size = Vector2.new(1, 0.5), UDim2.new(0.95, 0, 0.94, 0), UDim2.fromOffset(120, 34)
	passer.Selectable = false
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 7), UDim.new(0, 7)
	marge.Parent = passer
	passer.Activated:Connect(Cinema.passer)
	passer.Parent = g
	g.Parent = moi:WaitForChild("PlayerGui")
end

local function interface(oui: boolean)
	local pg = moi:FindFirstChild("PlayerGui")
	local m = pg and pg:FindFirstChild("MenusBlossom")
	if m and m:IsA("ScreenGui") then
		m.Enabled = oui
	end
end

------------------------------------------------------------ jouer une scène
local function racine(): (BasePart?, Humanoid?)
	local c = moi.Character
	return if c then c:FindFirstChild("HumanoidRootPart") :: BasePart? else nil, if c then c:FindFirstChildOfClass("Humanoid") else nil
end

-- Rend la caméra au joueur, dans son dos, comme il l'avait laissée
local function rendre()
	local cam = workspace.CurrentCamera
	local _, h = racine()
	cam.FieldOfView = if scene then scene.fov else cam.FieldOfView
	if h then
		cam.CameraSubject = h
	end
	cam.CameraType = Enum.CameraType.Custom
end

local function finir()
	local s = scene
	if not s then
		return
	end
	rendre()
	scene = nil
	Cinema.encours = false
	Mort.bloquer(false)
	interface(true)
	if ecran then
		(ecran :: ScreenGui).Enabled = false
	end
	s.ranger()
end

function Cinema.passer()
	local s = scene
	if s then
		-- on saute au retour, pas plus loin
		s.t = math.max(s.t, s.duree - (if s.retour then 0.45 else 0))
	end
end

-- Coupe tout de suite : une nouvelle partie commence, ou l'on retourne au lobby
function Cinema.couper()
	finir()
end

-- `retour` : la caméra revient en vol jusqu'au joueur à la fin
local function lancer(duree: number, retour: boolean, vue: (number, number) -> CFrame, ranger: () -> ())
	finir()
	fabriquer()
	local cam = workspace.CurrentCamera
	scene = { t = 0, duree = duree, vue = vue, ranger = ranger, retour = retour, depart = cam.CFrame, fov = cam.FieldOfView }
	Cinema.encours = true
	Mort.bloquer(true)
	interface(false);
	(ecran :: ScreenGui).Enabled = true
end

UserInputService.InputBegan:Connect(function(input)
	if scene and scene.t > 0.6 and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		Cinema.passer()
	end
end)

local ALLER, RETOUR = 0.6, 0.6
-- À appeler à chaque image, après la caméra de Roblox et avant la secousse
function Cinema.avancer(dt: number)
	local s = scene
	if not s then
		return
	end
	s.t += dt
	if s.t >= s.duree then
		finir()
		return
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local cf = s.vue(s.t, dt)
	if s.retour then
		local r, h = racine()
		if not r or not h or h.Health <= 0 then
			finir() -- il est mort pendant la scène : on lui rend tout de suite son écran
			return
		end
		local k = doux(s.t / ALLER) * (1 - doux((s.t - (s.duree - RETOUR)) / RETOUR))
		cf = s.depart:Lerp(cf, k)
	end
	cam.CFrame = cf
	-- les bandes se ferment et se rouvrent avec le vol
	local b = doux(s.t / 0.5) * (if s.retour then 1 - doux((s.t - (s.duree - 0.5)) / 0.5) else 1)
	for _, f in bandes do
		f.Size = UDim2.fromScale(1, 0.12 * b)
	end
	passer.Visible = s.t > 0.5 and b > 0.9
	local haut = math.clamp(cam.ViewportSize.Y * 0.075, 26, 52)
	passer.Size = UDim2.fromOffset(haut * 3.6, haut)
end

------------------------------------------------------------ trouver une place d'où l'on voit bien
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude
local function filtrer()
	local ignore: { Instance } = { dossier }
	for _, nom in { "Insectes", "VueInsectes", "Butin", "Compagnons", "Marchand", "VueConstructions", "Recoltes" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(ignore, d)
		end
	end
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(ignore, j.Character)
		end
	end
	rayon.FilterDescendantsInstances = ignore
end

-- Jusqu'où peut-on reculer depuis `de` vers `vers` sans rien devant la caméra ?
local function libre(de: Vector3, vers: Vector3): number
	local r = workspace:Raycast(de, vers, rayon)
	return if r then r.Distance / math.max(0.1, vers.Magnitude) else 1
end

-- Les feuillages ne barrent pas les rayons : tout arbre entre la caméra et ce qu'elle filme disparaît le temps de la scène.
-- Renvoie ce qu'il faut appeler à chaque image, et de quoi tout remettre à la fin.
local function feuillages(centre: Vector3, loin: number): ((Vector3, Vector3) -> (), () -> ())
	type Arbre = { m: Instance, pied: Vector3, rayon: number, cache: boolean }
	local arbres: { Arbre } = {}
	for _, tag in { "Bois", "Feuille", "Plante" } do
		for _, m in CollectionService:GetTagged(tag) do
			local pied = m:GetAttribute("Pied") :: Vector3?
			if pied and not m:GetAttribute("Epuise") and ((pied - centre) * PLAT).Magnitude < loin then
				local r = 0
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Name ~= "Hitbox" then
						local e = (p.Position - pied) * PLAT
						r = math.max(r, e.Magnitude + math.max(p.Size.X, p.Size.Z) / 2)
					end
				end
				if r > 3 then -- une fleur ne gêne pas
					table.insert(arbres, { m = m, pied = pied, rayon = math.min(r, 22), cache = false })
				end
			end
		end
	end
	local function voile(a: Arbre, oui: boolean)
		a.cache = oui
		for _, p in a.m:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = if oui then 1 else 0
			end
		end
	end
	return function(oeil: Vector3, cible: Vector3)
		local de, vers = oeil * PLAT, (cible - oeil) * PLAT
		local long = math.max(0.1, vers:Dot(vers))
		for _, a in arbres do
			if not a.cache then
				local p = a.pied * PLAT
				-- pas l'arbre juste derrière lui : il fait partie du décor
				local k = math.clamp((p - de):Dot(vers) / long, 0, 0.9)
				if (p - (de + vers * k)).Magnitude < a.rayon + 1 then
					voile(a, true)
				end
			end
		end
	end, function()
		for _, a in arbres do
			if a.cache and not a.m:GetAttribute("Epuise") then
				voile(a, false)
			end
		end
	end
end

------------------------------------------------------------ l'arrivée d'un boss
local vus: { [string]: number } = {}

-- Renvoie vrai si la scène commence
function Cinema.boss(piece: BasePart, fiche: Catalogue.Fiche): boolean
	local r, h = racine()
	local objet = fiche.objet
	if Cinema.encours or not r or not h or h.Health <= 0 or os.clock() - (vus[objet] or -100) < 60 then
		return false
	end
	vus[objet] = os.clock()
	filtrer()
	local t = fiche.taille
	local large = math.max(t.X, t.Z)
	local dir = (piece.CFrame.LookVector * PLAT).Unit
	local sol = Sol.sous(piece.Position + Vector3.new(0, 4, 0), 80) or piece.Position.Y
	local function coeur(): Vector3
		return piece.Position + Vector3.new(0, t.Y * 0.5, 0)
	end
	local loin = math.clamp(math.max(large * 1.15, t.Y * 1.7), 20, 62)
	local function place(angle: number, d: number, haut: number): Vector3
		local p = piece.Position * PLAT + CFrame.Angles(0, angle, 0) * dir * d
		local ici = Sol.sous(Vector3.new(p.X, piece.Position.Y + 30, p.Z), 90) or sol
		return Vector3.new(p.X, math.max(sol + haut, ici + 2.5), p.Z)
	end
	-- de face si possible : on prend le premier côté d'où rien ne le cache
	-- au ras du sol d'abord ; s'il y a des arbres ou des rochers partout, on regarde d'au-dessus
	local choix, mieux, sur = 0.5, 0, 0
	for _, plus in { 0, 0.9 } do
		for _, a in { 0.5, -0.5, 0.9, -0.9, 0.1, 1.4, -1.4, 2.2, -2.2 } do
			local sens = if a < 0 then 1 else -1
			local c = coeur() + Vector3.new(0, t.Y * 0.4, 0)
			local note = math.min(libre(c, place(a, loin, t.Y * (0.16 + plus)) - c), libre(c, place(a + sens * 0.5, loin * 0.8, t.Y * (0.55 + plus)) - c))
			if note > mieux + 0.02 then
				choix, mieux, sur = a, note, plus
			end
			if note >= 1 then
				break
			end
		end
		if mieux > 0.75 then
			break
		end
	end
	if mieux < 0.35 then
		return false -- enfermé dans un trou : mieux vaut ne rien montrer que montrer un mur
	end
	loin *= math.min(1, mieux * 0.95)
	local sens = if choix < 0 then 1 else -1
	local sortie = fiche.anims.Apparition.duree
	local duree = math.clamp(sortie + 0.5, 3.4, 4.6)
	local coups = { { sortie * 0.3, 0.7 }, { sortie * 0.66, 1.5 } }
	local vise = coeur()
	local degager, remettre = feuillages(piece.Position, loin + 30)
	lancer(duree, true, function(temps: number, dt: number): CFrame
		-- au ras du sol pendant qu'il sort de terre, puis on monte et on s'approche de sa tête
		local k = doux((temps - 0.4) / (duree - 1))
		local p = place(choix + sens * 0.5 * k, loin * (1 - 0.2 * k), t.Y * (0.16 + sur + 0.39 * k))
		local but = if piece.Parent then coeur() + Vector3.new(0, t.Y * (0.12 * k - 0.1), 0) else vise
		vise = vise:Lerp(but, math.min(1, dt * 6))
		for _, c in coups do
			if c[1] > 0 and temps >= c[1] then
				Furie.secouer(vise, c[2])
				Effets.eclats(Vector3.new(piece.Position.X, sol + 1, piece.Position.Z) + dir * large * 0.3, Color3.fromHex("#a9653a"), 14, 46)
				if c[2] > 1 then
					Sons.jouer("boss_cri", piece.Position, 1.2, 600)
				end
				c[1] = -1
			end
		end
		degager(p, vise)
		return CFrame.lookAt(p, vise)
	end, remettre)
	return true
end

------------------------------------------------------------ la victoire
local POSES = 4
local ECART = 4.6

function Cinema.victoire(apres: () -> ())
	filtrer()
	local joueurs = Players:GetPlayers()
	table.sort(joueurs, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	-- un endroit plat au pied du sakura, du côté où l'on est, avec de la place pour la caméra
	local r = racine()
	local vers = if r then r.Position * PLAT else Vector3.zAxis
	local debut = math.atan2(vers.X, vers.Z)
	local demi = (#joueurs - 1) * ECART / 2
	local cadre: CFrame? = nil
	local recul = 13 + demi * 1.1
	for i = 0, 15 do
		local a = debut + (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * math.pi / 8
		local d = Vector3.new(math.sin(a), 0, math.cos(a))
		local cote = d:Cross(Vector3.yAxis)
		local haut = Grille.sol(d.X * 24, d.Z * 24)
		if haut then
			local plat = true
			for _, e in { Vector3.zero, cote * (demi + 1.5), -cote * (demi + 1.5), d * 4, d * recul } do
				-- un mur ou une tourelle posés là comptent aussi
				local y = Sol.sous(d * 24 + e + Vector3.new(0, haut + 9, 0), 20)
				if not y or math.abs(y - haut) > (if e == d * recul then 4 else 0.6) then
					plat = false
				end
			end
			local c = d * 24 + Vector3.new(0, haut + 3, 0)
			if plat and libre(c, d * recul + Vector3.new(0, 1, 0)) >= 1 then
				cadre = CFrame.lookAlong(d * 24 + Vector3.new(0, haut, 0), d)
				break
			end
		end
	end
	if not cadre then
		apres()
		return
	end
	local sol = cadre :: CFrame
	type Acteur = { pantin: Pantin.Pantin, place: CFrame, anim: string, retard: number }
	local acteurs: { Acteur } = {}
	local caches: { Model } = {}
	for i, j in joueurs do
		local c = j.Character
		local ok, p = pcall(function()
			return if c then Pantin.creer(c, dossier) else nil
		end)
		if c then
			Mort.cacher(c, true)
			table.insert(caches, c)
		end
		if ok and p then
			local x = (i - 1) * ECART - demi
			local arc = math.abs(x) * 0.12 -- les bords avancent un peu, comme sur une photo
			table.insert(acteurs, {
				pantin = p, place = sol * CFrame.new(x, 0, -arc) * CFrame.Angles(0, x * 0.03, 0),
				anim = `Victoire{1 + (j.UserId + i) % POSES}`, retard = 0.12 * ((i * 2) % 3),
			})
		end
	end
	local function ranger()
		for _, a in acteurs do
			a.pantin:detruire()
		end
		for _, c in caches do
			if c.Parent then
				Mort.cacher(c, false)
			end
		end
	end
	if #acteurs == 0 then
		ranger()
		apres()
		return
	end
	local petales = 0
	local degager, remettre = feuillages(sol.Position, recul + 30)
	lancer(4.5, false, function(temps: number): CFrame
		for _, a in acteurs do
			a.pantin:poser(a.place, a.anim, math.max(0, temps - 0.35 - a.retard))
		end
		if temps > 0.9 + petales * 0.45 then
			-- une gerbe de pétales de chaque côté, en rythme
			petales += 1
			local cote = if petales % 2 == 0 then 1 else -1
			Effets.eclats(sol * Vector3.new(cote * (demi + 4), 1, -1), Color3.fromHex(if petales % 3 == 0 then "#ffd0f3" else "#ff9fe0"), 12, 52)
		end
		-- au ras du sol, on avance doucement vers l'équipe ; le sakura remplit le fond
		local k = doux(temps / 4)
		local oeil = sol * Vector3.new((1 - k) * 5 - 1, 1.7 + 1.1 * k, -recul * (1.12 - 0.3 * k))
		degager(oeil, sol.Position)
		return CFrame.lookAt(oeil, sol * Vector3.new(0, 4.4 - 0.5 * k, 0))
	end, function()
		remettre()
		ranger()
		apres()
	end)
end

return Cinema
