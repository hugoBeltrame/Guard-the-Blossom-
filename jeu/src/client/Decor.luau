--!strict
-- L'ambiance : jour et nuit, cendre qui avance avec les dégâts de l'arbre, pétales, butin qui tourne.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Butins = require(RS.Jeu.Butins)
local Catalogue = require(RS.Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)
local Recolte = require(script.Parent.Recolte)
local Sons = require(script.Parent.Sons)

local Decor = {}

local JOUR = {
	heure = 15.2, ambiant = Color3.fromRGB(150, 142, 150), dehors = Color3.fromRGB(166, 158, 164), lumiere = 2.35,
	brume = Color3.fromHex("#e6d6e2"), densite = 0.17, teinte = Color3.fromHex("#fffaf6"), saturation = 0.15,
}
local NUIT = {
	heure = 23.6, ambiant = Color3.fromRGB(128, 112, 190), dehors = Color3.fromRGB(138, 126, 210), lumiere = 2.6,
	brume = Color3.fromHex("#3b2a86"), densite = 0.28, teinte = Color3.fromHex("#d4caff"), saturation = 0.14,
}

local atmos = Instance.new("Atmosphere")
atmos.Haze, atmos.Glare = 1.2, 0.2
atmos.Parent = Lighting
local couleur = Instance.new("ColorCorrectionEffect")
couleur.Parent = Lighting
local halo = Instance.new("BloomEffect")
halo.Intensity, halo.Size, halo.Threshold = 0.35, 22, 1.6
halo.Parent = Lighting

local cieux: { [string]: Sky } = {}
local function ciel(nom: string)
	local s = (RS :: any).Cieux:FindFirstChild(nom)
	if s and not cieux[nom] then
		cieux[nom] = s:Clone()
	end
	for k, c in cieux do
		c.Parent = if k == nom then Lighting else nil
	end
end

local k, c, cPose = 0, 0, -1
local dernierePose = 0
local prochainVent = 6
local MapBuilder: any
local map: Instance?
local butins: Instance?
-- Les nuits spéciales : chacune a son ciel, sa brume et ce qui tombe
local SPECIALES = {
	lune = { ambiant = Color3.fromRGB(196, 92, 104), dehors = Color3.fromRGB(206, 88, 96), brume = Color3.fromHex("#7a1626"), densite = 0.3, teinte = Color3.fromHex("#ffc4bc") },
	brume = { ambiant = Color3.fromRGB(150, 150, 186), dehors = Color3.fromRGB(158, 160, 196), brume = Color3.fromHex("#8f93b8"), densite = 0.52, teinte = Color3.fromHex("#dfe2f4") },
	pluie = { ambiant = Color3.fromRGB(104, 122, 176), dehors = Color3.fromRGB(108, 130, 188), brume = Color3.fromHex("#2f4a78"), densite = 0.36, teinte = Color3.fromHex("#c4d8ff") },
	petales = { ambiant = Color3.fromRGB(196, 150, 204), dehors = Color3.fromRGB(210, 156, 214), brume = Color3.fromHex("#b45cb0"), densite = 0.24, teinte = Color3.fromHex("#ffdcf6") },
} :: { [string]: { ambiant: Color3, dehors: Color3, brume: Color3, densite: number, teinte: Color3 } }
local special = SPECIALES.lune -- la dernière vue, pour s'effacer en douceur
local s, nomSpecial = 0, nil :: string?
local gouttes: ParticleEmitter?
local nuee: Part -- au-dessus de la caméra
local petales: ParticleEmitter?
local cendres: ParticleEmitter?

local function pluie(couleurs: ColorSequence, taille: number, debit: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color, e.Size = couleurs, NumberSequence.new(taille)
	e.Lifetime, e.Rate = NumberRange.new(7, 11), debit
	e.Speed, e.SpreadAngle = NumberRange.new(3, 6), Vector2.new(40, 40)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	e.Acceleration = Vector3.new(0.8, -0.3, 0.4)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	return e
end

-- De longues gouttes, tout autour de la caméra
local function averse(): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color, e.LightEmission = ColorSequence.new(Color3.fromHex("#a9d4ff")), 0
	e.Size, e.Squash = NumberSequence.new(0.55), NumberSequence.new(-2.6) -- négatif : étirée dans le sens de la chute
	e.Transparency = NumberSequence.new(0.35)
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Lifetime, e.Rate = NumberRange.new(0.7, 0.9), 0
	e.Speed, e.SpreadAngle = NumberRange.new(70, 85), Vector2.new(3, 3)
	e.EmissionDirection = Enum.NormalId.Bottom
	return e
end

-- L'île du lobby vient et s'en va avec le lobby
local nuage: Part
local function lobby(d: Instance)
	local fil: RBXScriptConnection? = nil
	nuage.Position = Vector3.new(0, 175, 1500)
	task.delay(1, function()
		if d.Parent and MapBuilder then
			fil = MapBuilder.Animer(d)
		end
	end)
	d.AncestryChanged:Connect(function()
		if not d.Parent then
			nuage.Position = Vector3.new(0, 70, 0)
			if fil then
				fil:Disconnect()
			end
		end
	end)
end

-- Aucune pièce fluo : le Neon fait un gros halo dès que Roblox monte la qualité. On garde la couleur, sans le halo.
-- La map elle-même n'est pas modifiée, seulement ce que ce joueur voit.
local function eteindre(p: Instance)
	if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
		p.Material = Enum.Material.SmoothPlastic
		if p:IsA("MeshPart") then
			p.TextureID = "" -- sinon l'image du maillage délave la couleur
		end
	end
end

local function laMap()
	for _, pal in (require(RS:WaitForChild("MapData")) :: any).Palette do
		pal.neonVivant, pal.neonMort = false, false -- pour que la cendre ne rallume rien
	end
	local m = workspace:WaitForChild("Map", math.huge) :: Instance
	map = m
	m:WaitForChild("Collisions")
	task.wait(1) -- laisse arriver toutes les pièces de la map
	for _, p in m:GetDescendants() do
		eteindre(p)
	end
	m.DescendantAdded:Connect(eteindre)
	MapBuilder.Animer(m)
	Recolte.commencer(MapBuilder)
	-- une seule source par cascade, au plus bas de l'eau
	local bas: { [string]: BasePart } = {}
	for _, p in (m:FindFirstChild("Cascades") :: Instance):GetChildren() do
		if p:IsA("BasePart") and (not bas[p.Name] or p.Position.Y < bas[p.Name].Position.Y) then
			bas[p.Name] = p
		end
	end
	for _, p in bas do
		Sons.boucle("cascade", p, 1, 1, 260)
	end
end

function Decor.commencer()
	MapBuilder = require(RS:WaitForChild("MapBuilder")) :: any
	nuage = Instance.new("Part")
	nuage.Name = "PluiePetales"
	nuage.Size, nuage.Position = Vector3.new(130, 1, 130), Vector3.new(0, 70, 0)
	nuage.Anchored, nuage.CanCollide, nuage.CanQuery, nuage.CanTouch, nuage.Transparency = true, false, false, false, 1
	petales = pluie(ColorSequence.new(Color3.fromHex("#ffd0f3"), Color3.fromHex("#ff9fe0")), 0.55, 45)
	cendres = pluie(ColorSequence.new(Color3.fromHex("#8a8088"), Color3.fromHex("#ff7a2a")), 0.4, 0);
	(petales :: ParticleEmitter).Parent = nuage;
	(cendres :: ParticleEmitter).Parent = nuage
	nuage.Parent = workspace
	nuee = nuage:Clone()
	nuee:ClearAllChildren()
	nuee.Name, nuee.Size = "Averse", Vector3.new(90, 1, 90)
	gouttes = averse();
	(gouttes :: ParticleEmitter).Parent = nuee
	nuee.Parent = workspace
	butins = workspace:WaitForChild("Butin")
	workspace.ChildAdded:Connect(function(d)
		if d.Name == "Lobby" then
			lobby(d)
		end
	end)
	local d = workspace:FindFirstChild("Lobby")
	if d then
		lobby(d)
	end
	-- un serveur public n'a pas de map
	task.spawn(laMap)
end

function Decor.avancer(dt: number)
	Recolte.avancer(dt)
	local but = if workspace:GetAttribute("Nuit") then 1 else 0
	k += math.clamp(but - k, -dt / 4, dt / 4)
	local vie = (workspace:GetAttribute("Vie") or 1) :: number
	-- la cendre avance en douceur vers les dégâts réels
	c += math.clamp((1 - vie) - c, -dt * 0.25, dt * 0.12)
	dernierePose += dt
	if MapBuilder and map and math.abs(c - cPose) > 0.012 and dernierePose > 0.6 then
		cPose, dernierePose = c, 0
		MapBuilder.SetCorruption(map, c)
	end
	local id = workspace:GetAttribute("Special") :: string?
	if id and SPECIALES[id] then
		special, nomSpecial = SPECIALES[id], id
	end
	s += math.clamp((if id then 1 else 0) - s, -dt / 4, dt / 4)
	-- de 15 h à minuit le soir, puis de minuit à 15 h le matin
	Lighting.ClockTime = (JOUR.heure + (NUIT.heure - JOUR.heure) * k) % 24
	local gris = c * 0.75
	-- la nuit reste assez claire pour voir les insectes, même quand tout est en cendre
	local mort = Color3.fromRGB(82, 74, 74):Lerp(Color3.fromRGB(122, 112, 140), k)
	Lighting.Ambient = JOUR.ambiant:Lerp(NUIT.ambiant, k):Lerp(special.ambiant, s):Lerp(mort, gris)
	Lighting.OutdoorAmbient = JOUR.dehors:Lerp(NUIT.dehors, k):Lerp(special.dehors, s):Lerp(mort, gris)
	Lighting.Brightness = (JOUR.lumiere + (NUIT.lumiere - JOUR.lumiere) * k) * (1 - (0.45 - 0.2 * k) * c)
	atmos.Color = JOUR.brume:Lerp(NUIT.brume, k):Lerp(special.brume, s):Lerp(Color3.fromRGB(110, 100, 100), gris)
	atmos.Decay = atmos.Color
	local densite = JOUR.densite + (NUIT.densite - JOUR.densite) * k + 0.12 * c * (1 - k)
	atmos.Density = densite + (special.densite - densite) * s
	couleur.TintColor = JOUR.teinte:Lerp(NUIT.teinte, k):Lerp(special.teinte, s)
	-- la cendre ramène toujours l'image au même gris, même si la map vivante est très colorée
	local vive = JOUR.saturation + (NUIT.saturation - JOUR.saturation) * k
	couleur.Saturation = vive + (-0.75 - vive) * c
	couleur.Contrast = 0.06 + 0.08 * c
	ciel(if c > 0.55 then "Mort" else "Vivant")
	-- la vie de la forêt s'éteint avec elle : les oiseaux laissent la place au vent
	Sons.ambiance("jour_oiseaux", (1 - k) * (1 - c))
	Sons.ambiance("nuit_grillons", k * (1 - 0.8 * c))
	-- de temps en temps, un coup de vent dans les feuilles
	prochainVent -= dt
	if prochainVent < 0 then
		prochainVent = 9 + math.random() * 14
		Sons.jouer("feuillage", nil, 1 - c)
	end
	Sons.ambiance("vent_mort", math.clamp(c * 1.4, 0, 1))
	if petales and cendres then
		-- la nuit des pétales, il en tombe cinq fois plus
		petales.Rate, cendres.Rate = 45 * (1 - c) + (if nomSpecial == "petales" then 200 * s else 0), 60 * c
	end
	if gouttes then
		gouttes.Rate = if nomSpecial == "pluie" then 420 * s else 0
		nuee.Position = workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 34, 0)
		Sons.ambiance("pluie", if nomSpecial == "pluie" then s else 0)
	end
end

------------------------------------------------------------ butin
-- Les modèles viennent de Blender (assets/butin), assemblés ici en petites boîtes
local PIED = 1.4
type Butin = { modele: Model, vue: Modeles.Vue?, pieces: { BasePart }, decales: { CFrame }, tour: number }
-- Ce qu'on ne ramasse qu'après l'avoir jeté
local SIMPLES = {
	bois = {
		{ 0, 0, 0, 1.1, 1.1, 2.6, "#8a5230" }, { 0, 0, 0, 0.8, 1.3, 2.6, "#7a4528" }, { 0, 0, 0, 1.3, 0.8, 2.6, "#7a4528" },
		{ 0, 0, 0, 0.8, 0.8, 2.72, "#e6c07a" }, { 0, 0, 0, 0.36, 0.36, 2.8, "#c99a55" }, { 0.75, 0.2, 0.4, 0.5, 0.36, 0.36, "#8a5230" },
	},
	planche = {
		{ 0, -0.3, 0, 1, 0.28, 2.8, "#c98a4e" }, { 0.55, 0, 0.1, 1, 0.28, 2.8, "#dba163" }, { -0.4, 0.3, -0.1, 1, 0.28, 2.8, "#c98a4e" },
		{ -0.4, 0.46, 0.6, 0.18, 0.06, 0.18, "#5b3a24" }, { -0.4, 0.46, -0.8, 0.18, 0.06, 0.18, "#5b3a24" },
	},
	pierretaillee = {
		{ 0, 0, 0, 2.2, 1.1, 1.5, "#a9a3bd" }, { 0, 0, 0, 2.4, 0.8, 1.3, "#968fae" }, { 0, 0.58, 0, 1.8, 0.1, 1.1, "#c6c1d6" },
		{ -0.5, 0, 0.78, 0.5, 0.3, 0.06, "#7f789a" }, { 0.6, 0.2, -0.78, 0.6, 0.24, 0.06, "#7f789a" },
	},
} :: { [string]: { { any } } }
local gabarits: { [string]: { modele: Model, decales: { CFrame } } } = {}
local vus: { [Instance]: Butin } = {}

local function gabarit(id: string): { modele: Model, decales: { CFrame } }
	if gabarits[id] then
		return gabarits[id]
	end
	local m = Instance.new("Model")
	m.Name = id
	local decales = {}
	for i, b in SIMPLES[id] or Butins[id] or Butins.essence do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.Color = Vector3.new(b[4], b[5], b[6]), Color3.fromHex(b[7]):Lerp(Color3.new(), if b[8] then 0.3 else 0.12)
		p.Material = Enum.Material.SmoothPlastic
		p.Name = tostring(i)
		p.Parent = m
		decales[i] = CFrame.new(b[1], b[2], b[3])
		if i == 1 and (id == "lueur" or id == "essence") then
			-- une lueur légère, et seulement pour ce qui brille : plus fort, les modèles clairs devenaient tout blancs
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = p.Color, 7, 0.4
			l.Parent = p
		end
	end
	gabarits[id] = { modele = m, decales = decales }
	return gabarits[id]
end

function Decor.butin(t: number)
	if not butins then
		return
	end
	for _, b in butins:GetChildren() do
		if b:IsA("BasePart") and not vus[b] and Catalogue[b.Name] then
			-- une arme jetée : son vrai modèle
			local m = Instance.new("Model")
			m.Parent = workspace
			vus[b] = { modele = m, vue = Modeles.creer(b.Name, m), pieces = {}, decales = {}, tour = -1 }
		elseif b:IsA("BasePart") and not vus[b] then
			local g = gabarit(b.Name)
			local m = g.modele:Clone()
			local pieces = {}
			for i = 1, #g.decales do
				pieces[i] = (m :: any)[tostring(i)]
			end
			m.Parent = workspace
			vus[b] = { modele = m, pieces = pieces, decales = g.decales, tour = -1 }
		end
	end
	local oeil = workspace.CurrentCamera.CFrame.Position
	local lot: { BasePart }, cadres: { CFrame } = {}, {}
	for b, v in vus do
		if b.Parent then
			-- de loin, le butin est posé une fois et ne tourne plus
			local pos = (b :: BasePart).Position
			if v.tour < 0 or (pos - oeil).Magnitude < 90 then
				v.tour = t
				local cf = CFrame.new(pos + Vector3.new(0, PIED + 0.35 * math.sin(t * 3 + pos.X), 0)) * CFrame.Angles(0, t * 1.6 + pos.Z, 0)
				if v.vue then
					v.vue:placer(cf)
					v.vue:avancer(0)
				end
				for i, p in v.pieces do
					table.insert(lot, p)
					table.insert(cadres, cf * v.decales[i])
				end
			end
		else
			if v.vue then
				v.vue:detruire()
			end
			v.modele:Destroy()
			vus[b] = nil
		end
	end
	if #lot > 0 then
		workspace:BulkMoveTo(lot, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Decor
