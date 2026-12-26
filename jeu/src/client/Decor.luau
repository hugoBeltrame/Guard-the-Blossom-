--!strict
-- L'ambiance : jour et nuit, cendre qui avance avec les dégâts de l'arbre, pétales, butin qui tourne.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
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
local petales: ParticleEmitter?
local cendres: ParticleEmitter?

local function epuises()
	-- les ressources récoltées disparaissent, sans gêner la cendre qui règle Transparency
	for _, tag in { "Bois", "Pierre", "Feuille", "Corde" } do
		for _, m in CollectionService:GetTagged(tag) do
			local function maj()
				local cache = if m:GetAttribute("Epuise") then 1 else 0
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = cache
						p.CastShadow = cache == 0
					end
				end
			end
			m:GetAttributeChangedSignal("Epuise"):Connect(maj)
			if m:GetAttribute("Epuise") then
				maj()
			end
		end
	end
end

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

local function laMap()
	local m = workspace:WaitForChild("Map", math.huge) :: Instance
	map = m
	m:WaitForChild("Collisions")
	task.wait(1) -- laisse arriver toutes les pièces de la map
	MapBuilder.Animer(m)
	epuises()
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
	-- de 15 h à minuit le soir, puis de minuit à 15 h le matin
	Lighting.ClockTime = (JOUR.heure + (NUIT.heure - JOUR.heure) * k) % 24
	local gris = c * 0.75
	-- la nuit reste assez claire pour voir les insectes, même quand tout est en cendre
	local mort = Color3.fromRGB(82, 74, 74):Lerp(Color3.fromRGB(122, 112, 140), k)
	Lighting.Ambient = JOUR.ambiant:Lerp(NUIT.ambiant, k):Lerp(mort, gris)
	Lighting.OutdoorAmbient = JOUR.dehors:Lerp(NUIT.dehors, k):Lerp(mort, gris)
	Lighting.Brightness = (JOUR.lumiere + (NUIT.lumiere - JOUR.lumiere) * k) * (1 - (0.45 - 0.2 * k) * c)
	atmos.Color = JOUR.brume:Lerp(NUIT.brume, k):Lerp(Color3.fromRGB(110, 100, 100), gris)
	atmos.Decay = atmos.Color
	atmos.Density = JOUR.densite + (NUIT.densite - JOUR.densite) * k + 0.12 * c * (1 - k)
	couleur.TintColor = JOUR.teinte:Lerp(NUIT.teinte, k)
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
		petales.Rate, cendres.Rate = 45 * (1 - c), 60 * c
	end
end

------------------------------------------------------------ butin
local COULEURS = {
	carapace = "#9568dd", dard = "#ffb01f", aile = "#6ff2ff", lueur = "#ffd84a", essence = "#ff8cf0", toile = "#ffd0f3",
	corde = "#e6c07a", feuille = "#7ad13a", pierre = "#b1abc7", bois = "#a9653a",
} :: { [string]: string }
local vus: { [Instance]: Part } = {}
function Decor.butin(t: number)
	if not butins then
		return
	end
	for _, b in butins:GetChildren() do
		if b:IsA("BasePart") and not vus[b] then
			local p = Instance.new("Part")
			p.Size = Vector3.one * 1.1
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Material, p.Color = Enum.Material.Neon, Color3.fromHex(COULEURS[b.Name] or "#ffffff")
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = p.Color, 7, 1.5
			l.Parent = p
			p.Parent = workspace
			vus[b] = p
		end
	end
	for b, p in vus do
		if b.Parent then
			p.CFrame = CFrame.new((b :: BasePart).Position + Vector3.new(0, 0.5 * math.sin(t * 3 + (b :: BasePart).Position.X), 0)) * CFrame.Angles(0.6, t * 2, 0.6)
		else
			p:Destroy()
			vus[b] = nil
		end
	end
end

return Decor
