-- Côté joueur : prépare une scène, fait avancer le temps image par image, place la caméra.
-- La caméra est couchée sur le côté : une vue large de Studio donne ainsi une vidéo verticale en pleine définition.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local T = RS:WaitForChild("Tournage")
local H = require(T:WaitForChild("Horloge"))
local moi = Players.LocalPlayer
local Client = script.Parent:WaitForChild("Client")
local Modeles = require(Client:WaitForChild("Modeles"))
local Armes = require(Client:WaitForChild("Armes"))
local Sons = require(Client:WaitForChild("Sons"))
local Effets = require(Client:WaitForChild("Effets"))
local Catalogue = require(RS:WaitForChild("Jeu"):WaitForChild("Catalogue"))
local Grille = require(RS.Jeu.Grille)
local Data = require(RS:WaitForChild("MapData"))
local ordre = RS:WaitForChild("OrdreTournage") -- RemoteEvent : on n'attend pas de réponse
local demande = RS:WaitForChild("DemandeTournage") -- RemoteFunction

---------------------------------------------------------------- le code-barres lu par le capteur
local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset, gui.ResetOnSpawn = "CodeTournage", 1000000, true, false
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
local cases = {}
local N = 22 -- rose, 7 bits de scène, 12 bits d'image, parité, vert
for i = 1, N do
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.Size, f.Position = 0, UDim2.new(0, 22, 1 / N, 1), UDim2.new(0, 0, (i - 1) / N, 0)
	f.Parent = gui
	cases[i] = f
end
-- le trait de droite dit au capteur où finit l'image
local bord = Instance.new("Frame")
bord.BorderSizePixel, bord.BackgroundColor3 = 0, Color3.fromRGB(0, 255, 255)
bord.Size, bord.Position, bord.Parent = UDim2.new(0, 6, 1, 0), UDim2.new(1, -6, 0, 0), gui
local function code(scene, image)
	local bits, pair = {}, 0
	for b = 0, 6 do
		table.insert(bits, bit32.extract(scene, b))
	end
	for b = 0, 11 do
		table.insert(bits, bit32.extract(image, b))
	end
	for _, b in bits do
		pair = (pair + b) % 2
	end
	table.insert(bits, pair)
	cases[1].BackgroundColor3, cases[N].BackgroundColor3 = Color3.fromRGB(255, 0, 255), Color3.fromRGB(0, 255, 0)
	for i, b in bits do
		cases[i + 1].BackgroundColor3 = if b == 1 then Color3.new(1, 1, 1) else Color3.new()
	end
end
code(0, 0)
gui.Enabled = false
gui.Parent = moi:WaitForChild("PlayerGui")

---------------------------------------------------------------- outils des scènes
local dossier = Instance.new("Folder")
dossier.Name = "Acteurs"
dossier.Parent = workspace
local function sol(x, z)
	return Grille.sol(x, z) or 0
end
local function chemin(n)
	local l = {}
	for i, p in Data.Chemins[n] do
		l[i] = Vector3.new(p[1], p[2], p[3])
	end
	return l
end
local function catmull(a, b, c, d, t)
	return 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end
-- cles : { {t, position, cible, fov}, ... }
local function trajet(cles)
	return function(t)
		local i = 1
		while i < #cles - 1 and cles[i + 1][1] <= t do
			i += 1
		end
		local b, c = cles[i], cles[i + 1] or cles[i]
		local a, d = cles[i - 1] or b, cles[i + 2] or c
		local k = math.clamp((t - b[1]) / math.max(1e-3, c[1] - b[1]), 0, 1)
		return catmull(a[2], b[2], c[2], d[2], k), catmull(a[3], b[3], c[3], d[3], k), catmull(a[4] or 50, b[4] or 50, c[4] or 50, d[4] or 50, k)
	end
end
-- tourne autour d'un point ; angles en degrés, 90 = devant le grand arbre (+Z)
local function orbite(centre, r0, r1, h0, h1, a0, a1, fov, duree, cible)
	return function(t)
		local k = t / duree
		local a, r = math.rad(a0 + (a1 - a0) * k), r0 + (r1 - r0) * k
		return centre + Vector3.new(math.cos(a) * r, h0 + (h1 - h0) * k, math.sin(a) * r), cible or centre, fov
	end
end

local Outils = { sol = sol, chemin = chemin, trajet = trajet, orbite = orbite, H = H, Modeles = Modeles, Catalogue = Catalogue, Armes = Armes, Effets = Effets, moi = moi }

-- objets du décor retirés du champ (seulement à l'écran) ; ils reviennent à la scène suivante
local masques = {}
local function demasquer()
	for _, p in masques do
		p.LocalTransparencyModifier = 0
	end
	table.clear(masques)
end
-- noms : { Lanterne = true } ou nil pour tout sauf le sol ; puis la zone
local function masquer(noms, x0, x1, z0, z1)
	for _, m in workspace.Map:GetChildren() do
		if (noms and noms[m.Name]) or (not noms and not string.find(m.Name, "^Sol_") and m.Name ~= "Collisions" and not string.find(m.Name, "^Eau")) then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Position.X > x0 and p.Position.X < x1 and p.Position.Z > z0 and p.Position.Z < z1 then
					p.LocalTransparencyModifier = 1
					table.insert(masques, p)
				end
			end
		end
	end
end

Outils.masquer = masquer

local function nouveau()
	local c = { acteurs = {}, notes = {} }
	setmetatable(c, { __index = Outils })
	-- options : anim, vitesse, suite, route (points), allure, avance, cote, altitude, skin
	function c.acteur(id, cf, o)
		o = o or {}
		local a = { id = id, vue = Modeles.creer(id, dossier, nil, o.skin), cf = cf or CFrame.new(), o = o, d = o.avance or 0 }
		a.vue:jouer(o.anim or (if o.route then "Marche" else "Repos"), o.vitesse or 1, o.suite)
		function a.jouer(nom, vitesse, suite)
			a.vue:jouer(nom, vitesse or 1, suite)
		end
		function a.partir()
			a.vue:detruire()
			local i = table.find(c.acteurs, a)
			if i then
				table.remove(c.acteurs, i)
			end
		end
		function a.suivre(dt)
			if o.route then
				a.d += (o.allure or 12) * dt
				local d, k = a.d, 1
				while k < #o.route - 1 and d > ((o.route[k + 1] - o.route[k]) * Vector3.new(1, 0, 1)).Magnitude do
					d -= ((o.route[k + 1] - o.route[k]) * Vector3.new(1, 0, 1)).Magnitude
					k += 1
				end
				local p, q = o.route[k], o.route[k + 1]
				local dir = ((q - p) * Vector3.new(1, 0, 1)).Unit
				a.dir = if a.dir then a.dir:Lerp(dir, math.min(1, dt * 5)).Unit else dir
				local ou = p + dir * d + dir:Cross(Vector3.yAxis) * (o.cote or 0)
				local y = sol(ou.X, ou.Z) + (o.altitude or 0)
				a.y = if a.y then a.y + (y - a.y) * math.min(1, dt * 8) else y
				a.cf = CFrame.lookAlong(Vector3.new(ou.X, a.y, ou.Z), a.dir)
			end
			a.vue:placer(a.cf)
			a.vue:avancer(dt)
		end
		a.suivre(0)
		table.insert(c.acteurs, a)
		return a
	end
	function c.serveur(...)
		ordre:FireServer(...)
	end
	function c.demander(...)
		return demande:InvokeServer(...)
	end
	-- laisse le jeu avancer vite, sans filmer (nuit qui tombe, nuages, insectes qui arrivent)
	function c.passer(s)
		for _ = 1, math.ceil(s / 0.05) do
			H.avancer(0.05)
		end
	end
	function c.nuit(oui)
		workspace:SetAttribute("Nuit", oui)
	end
	function c.vie(v)
		workspace:SetAttribute("Vie", v)
	end
	function c.special(id)
		workspace:SetAttribute("Special", id)
	end
	-- le personnage : posé et animé à la main
	function c.joueur(cf, arme, o)
		c.perso = { cf = cf, o = o or {}, t = 0 }
		moi:SetAttribute("Arme", arme)
	end
	-- un coup lourd : la terre saute et la caméra tremble
	function c.impact(pos, t, force)
		c.notes.choc, c.notes.force = t, force or 1
		for n = 0, 4 do
			local a = n * math.pi * 2 / 5
			Effets.eclats(pos + Vector3.new(math.cos(a) * 4, 1, math.sin(a) * 4), Color3.fromHex(if n % 2 == 0 then "#8a5a3c" else "#6fbf3a"), 9, 46)
		end
	end
	function c.frapper(arme)
		if moi.Character then
			Armes.frapper(moi.Character, arme)
		end
	end
	return c
end

---------------------------------------------------------------- le personnage
local pistes = {}
local function piste(nom)
	local corps = moi.Character
	local h = corps and corps:FindFirstChildOfClass("Humanoid")
	local an = h and h:FindFirstChildOfClass("Animator")
	if not an then
		return nil
	end
	local cle = nom .. tostring(corps)
	if not pistes[cle] then
		local source = corps:FindFirstChild("Animate")
		local d = source and source:FindFirstChild(nom)
		local anim = d and d:FindFirstChildOfClass("Animation")
		if not anim then
			anim = Instance.new("Animation")
			anim.AnimationId = if nom == "run" then "rbxassetid://913376220" elseif nom == "sit" then "rbxassetid://2506281703" else "rbxassetid://507766388"
		end
		pistes[cle] = an:LoadAnimation(anim)
	end
	return pistes[cle]
end
-- petits gestes ajoutés à la pose : { Neck = CFrame, LeftKnee = CFrame, ... } ; tout revient en place quand il n'y en a plus
local poses = {}
local function gestes(corps, voulus)
	for m, base in poses do
		if m:IsA("Attachment") then m.CFrame = base else m.C0 = base end
	end
	table.clear(poses)
	for _, m in if voulus then corps:GetDescendants() else {} do
		if m:IsA("Motor6D") and voulus[m.Name] then
			poses[m] = m.C0
			m.C0 *= voulus[m.Name]
		elseif m:IsA("AnimationConstraint") and voulus[m.Name] and m.Attachment0 then -- avatars récents
			local a = m.Attachment0
			poses[a] = a.CFrame
			a.CFrame *= voulus[m.Name]
		end
	end
end
local function placerJoueur(c, dt)
	local corps = moi.Character
	local r = corps and corps:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	r.Anchored = true
	local h = corps:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local p = c.perso
	gestes(corps, p and p.o.gestes and p.o.gestes(p.t))
	if not p then
		r.CFrame = CFrame.new(0, 900, 0)
		return
	end
	p.t += dt
	if type(p.cf) == "function" then
		p.vrai = p.cf(p.t)
	else
		p.vrai = p.cf
	end
	r.CFrame = p.vrai * CFrame.new(0, (if p.o.assis then p.o.assis else h.HipHeight) + r.Size.Y / 2, 0)
	local anime = corps:FindFirstChild("Animate")
	if anime then
		anime.Enabled = false
	end
	local voulu = piste(if p.o.assis then "sit" elseif p.o.course then "run" else "idle")
	for _, t in h:FindFirstChildOfClass("Animator"):GetPlayingAnimationTracks() do
		if t ~= voulu then
			t:Stop(0)
		end
	end
	if voulu then
		if not voulu.IsPlaying then
			voulu:Play(0)
		end
		voulu:AdjustSpeed(0)
		if voulu.Length > 0 then
			voulu.TimePosition = (p.t * (p.o.cadence or 1)) % voulu.Length
		end
	end
end

---------------------------------------------------------------- filmer
local INVISIBLES = { "Menace", "Fleches", "FlechesMenace" }
local droit, interface = false, false -- caméra non couchée ; interface du jeu gardée à l'écran
local function cacher()
	if interface then
		return
	end
	for _, g in moi.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui then
			if g.Enabled then
				g:SetAttribute("AvantTournage", true)
			end
			g.Enabled = false
		end
	end
	for _, nom in INVISIBLES do
		local d = workspace:FindFirstChild(nom)
		if d then
			d.Parent = nil
		end
	end
end
local cadre = CFrame.new()
local fovActuel = 50
local function camera(scene, c, t)
	local pos, cible, fov, roulis = scene.cam(t, c)
	-- un choc fait trembler la caméra, puis elle se calme
	local d = if c.notes.choc then t - c.notes.choc else -1
	if d >= 0 and d < 0.7 then
		local f = (1 - d / 0.7) ^ 2 * (c.notes.force or 1)
		cible += Vector3.new(math.sin(d * 71) * f, math.cos(d * 83) * f, 0)
		pos += Vector3.new(math.sin(d * 63) * f * 0.25, math.sin(d * 97) * f * 0.25, 0)
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cadre = CFrame.lookAt(pos, cible) * CFrame.Angles(0, 0, math.rad((if droit then 0 else 90) + (roulis or 0)))
	fovActuel = fov or 50
	cam.FieldOfView, cam.CFrame = fovActuel, cadre
end

local vieuxEmetteurs = {}
local function emetteurs(ratio)
	for _, e in workspace:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			e.TimeScale = ratio
		end
	end
end

local function dire(x)
	workspace:SetAttribute("EtatTournage", x)
	print("[tournage] " .. x)
end

local function filmer(Scenes, nom, rythme, essai)
	local numero, scene
	for i, s in Scenes do
		if s.nom == nom then
			numero, scene = i, s
		end
	end
	if not scene then
		dire("scène inconnue : " .. nom)
		return
	end
	dire("prépare " .. nom)
	demasquer()
	local c = nouveau()
	workspace:SetAttribute("Special", nil)
	workspace:SetAttribute("Nuit", false)
	workspace:SetAttribute("Vie", 1)
	droit, interface = scene.droit or scene.hud, scene.hud
	H.roulis = if droit then nil else 90
	for _, k in { "Style_compagnon", "Skin_EpeePetale" } do
		moi:SetAttribute(k, nil)
	end
	moi:SetAttribute("Arme", nil)
	if not scene.lobby then
		c.demander("partie")
	end
	c.demander("vider")
	c.passer(6) -- le jour revient, la cendre s'en va
	-- un petit coup de lumière sur les scènes de nuit, comme on règle l'exposition d'un appareil photo
	game:GetService("Lighting").ExposureCompensation = scene.expo or 0
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	if interface then
		for _, g in moi.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g:GetAttribute("AvantTournage") then
				g.Enabled = true
			end
		end
	end
	local ok, erreur = pcall(function()
		if scene.prepare then
			scene.prepare(c)
		end
		placerJoueur(c, 0)
		camera(scene, c, 0)
		cacher()
		-- les textures et les maillages arrivent, les ombres se posent
		local tenir = RunService.PreRender:Connect(function()
			camera(scene, c, 0)
			cacher()
			placerJoueur(c, 0)
		end)
		task.wait(scene.chauffe or 2)
		tenir:Disconnect()

		local images = math.floor(scene.duree * 60 + 0.5)
		if essai then
			images = math.min(images, essai)
		end
		gui.Enabled = true
		code(0, 0)
		H.commencer()
		H.ratio = H.pas / rythme
		emetteurs(H.ratio)
		dire("filme " .. nom)
		local fait = 1
		local n, depuis, affichees = 0, 0, 99
		local reperage = workspace:GetAttribute("Reperage")
		local arrets = { math.floor(images * 0.12) + 1, math.floor(images * 0.5), math.floor(images * 0.88) }
		local fini = false
		local fil = coroutine.running()
		local lien
		lien = RunService.PreRender:Connect(function()
			local maintenant = os.clock()
			-- repérage : on file entre trois images arrêtées, au début, au milieu et à la fin
			local arret = n == arrets[1] or n == arrets[2] or n == arrets[3]
			local tenue = if reperage then (if arret then 1.6 else 0) else rythme
			if affichees >= (if reperage and not arret then 0 else 3) and maintenant - depuis >= tenue then
				if n >= images then
					lien:Disconnect()
					fini = true
					task.spawn(fil)
					return
				end
				n += 1
				depuis, affichees = maintenant, 0
				local t = (n - 1) / 60
				while scene.actions and scene.actions[fait] and scene.actions[fait][1] <= t do
					local bon, e = pcall(scene.actions[fait][2], c, t)
					if not bon then
						warn("[tournage] " .. nom .. " : " .. tostring(e))
					end
					fait += 1
				end
				if scene.pas then
					local bon, e = pcall(scene.pas, c, t)
					if not bon then
						warn("[tournage] " .. nom .. " : " .. tostring(e))
					end
				end
				placerJoueur(c, 1 / 60)
				for _, a in table.clone(c.acteurs) do
					a.suivre(1 / 60)
				end
				H.image()
				code(numero, if reperage and not table.find(arrets, n) then 0 else n)
				if n % 30 == 0 then
					emetteurs(H.ratio)
				end
			else
				affichees += 1
				-- la pose du bras se remet à chaque image affichée, et l'arme suit la main
				H.signaux.Stepped:tirer(H.t, 0)
				Armes.avancer(0)
			end
			camera(scene, c, math.max(0, n - 1) / 60)
			cacher()
			Modeles.dessiner()
		end)
		if not fini then
			coroutine.yield()
		end
		task.wait(rythme * 2)
	end)
	code(0, 0)
	task.wait(0.3)
	gui.Enabled = false
	H.finir()
	game:GetService("Lighting").ExposureCompensation = 0
	H.ratio = 1
	emetteurs(1)
	for _, a in table.clone(c.acteurs) do
		pcall(a.partir)
	end
	dire(if ok then "fini " .. nom else "ERREUR " .. nom .. " : " .. tostring(erreur))
end

RunService.Stepped:Connect(function()
	if H.prise then
		H.signaux.Stepped:tirer(H.t, 0)
	end
end)

-- workspace.Filmer = "nom nom nom" ; workspace.Rythme = secondes réelles par image ; workspace.EssaiImages = nombre d'images pour un essai
local occupe = false
local function lancer()
	local liste = workspace:GetAttribute("Filmer")
	if occupe or type(liste) ~= "string" or liste == "" then
		return
	end
	occupe = true
	pcall(Sons.volumes, 0, 0)
	local copie = T.Scenes:Clone()
	copie.Name = "ScenesJouees"
	copie.Parent = T
	local ok, Scenes = pcall(require, copie)
	if not ok then
		dire("ERREUR dans Scenes : " .. tostring(Scenes))
	else
		if liste == "tout" then
			local noms = {}
			for _, s in Scenes do
				table.insert(noms, s.nom)
			end
			liste = table.concat(noms, " ")
		end
		for nom in string.gmatch(liste, "%S+") do
			if workspace:GetAttribute("Couper") then
				break
			end
			filmer(Scenes, nom, workspace:GetAttribute("Rythme") or 0.12, workspace:GetAttribute("EssaiImages"))
		end
		dire("TOUT EST FINI : " .. liste)
	end
	occupe = false
end
workspace:GetAttributeChangedSignal("Filmer"):Connect(lancer)
dire("caméra prête")
lancer()
