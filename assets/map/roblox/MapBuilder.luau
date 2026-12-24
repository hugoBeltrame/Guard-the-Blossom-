--!strict
-- Pose la map a partir des maillages importes, l'anime et fait avancer la cendre.
--
--   local Map = require(ReplicatedStorage.MapBuilder)
--   local dossier = Map.Construire(ReplicatedStorage.MapMaillages)   -- serveur (ou barre de commande)
--   Map.Animer(dossier)                                              -- client
--   Map.SetCorruption(dossier, 0.4)                                  -- 0 = vivante, 1 = morte
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Data: any = require(script.Parent:WaitForChild("MapData"))

local Map = {}

-- Image de assets/map/textures/cascade.png une fois envoyee sur Roblox
Map.TextureCascade = "rbxassetid://0"

local BOUCLE = 10 -- secondes, comme dans Blender (240 images a 24 i/s)
local TAU = 2 * math.pi

local function v3(t: any): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

-- Rayon du front de cendre : le meme calcul que dans Blender
local function front(c: number): number
	return 440 - 540 * c
end

local function lisse(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Map.Construire(maillages: Instance): Folder
	local index: { [string]: MeshPart } = {}
	for _, d in maillages:GetDescendants() do
		if d:IsA("MeshPart") then
			index[d.Name] = d
		end
	end

	local dossier = Instance.new("Folder")
	dossier.Name = "Map"
	local manquants = {}

	for _, p in Data.Placements do
		local modele = Instance.new("Model")
		modele.Name = p.m
		local pied = CFrame.new(v3(p.p)) * CFrame.Angles(0, p.r, 0)
		for _, piece in Data.Modeles[p.m] do
			local nom: string = piece[1]
			local source = index[nom]
			if not source then
				manquants[nom] = true
				continue
			end
			local morceaux = string.split(nom, "__")
			local cle, role = morceaux[2], morceaux[3]
			local part = source:Clone()
			part.Anchored = true
			part.Size = v3(piece[3]) * p.s
			part.CFrame = pied * CFrame.new(v3(piece[2]) * p.s)
			part.Color = Data.Palette[cle].vivant
			part.Material = if Data.Palette[cle].neonVivant then Enum.Material.Neon else Enum.Material.SmoothPlastic
			-- le sol a ses propres boites de collision ; fleurs, eau et ciel se traversent
			part.CanCollide = role == "bois" and p.tag ~= "Sol" and p.tag ~= "Eau" and p.tag ~= "Plante"
			part.CanQuery = part.CanCollide
			part.CanTouch = false
			part:SetAttribute("Cle", cle)
			part:SetAttribute("Role", role)
			part:SetAttribute("Taille", part.Size)
			part:SetAttribute("Repos", part.CFrame)
			part:SetAttribute("Pivot", v3(piece[4]) * p.s)
			local rayon = if p.tag == "Sol" or p.tag == "Eau" then part.Position else v3(p.p)
			part:SetAttribute("Rayon", p.rmort or Vector2.new(rayon.X, rayon.Z).Magnitude)
			if cle == "Eau" then
				part.Transparency = 0.15
			end
			if role == "mort" then
				part.Transparency = 1
			end
			local a = p.anim
			if a and (a.type ~= "feuillage" or role == "feuille") then
				part:SetAttribute("Anim", a.type)
				part:SetAttribute("Amp", a.amp or 0)
				part:SetAttribute("Tours", a.tours)
				part:SetAttribute("Phase", a.phase)
				part:SetAttribute("RayonNage", a.rayon or 0)
				if a.bob then
					part:SetAttribute("BobAmp", a.bob.amp)
					part:SetAttribute("BobPhase", a.bob.phase)
				end
				CollectionService:AddTag(part, "MapAnimee")
			end
			part.Parent = modele
		end
		if p.tag then
			CollectionService:AddTag(modele, p.tag)
		end
		modele.Parent = dossier
	end

	local cascades = Instance.new("Folder")
	cascades.Name = "Cascades"
	for nom, boites in Data.Cascades do
		for _, b in boites do
			local part = Instance.new("Part")
			part.Name = nom
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Size = v3(b[2])
			part.CFrame = CFrame.new(v3(b[1])) * CFrame.Angles(0, b[3], 0)
			part.Color = Data.Palette.Cascade.vivant
			part.Material = Enum.Material.SmoothPlastic
			part:SetAttribute("Cle", "Cascade")
			part:SetAttribute("Role", "bois")
			part:SetAttribute("Rayon", Vector2.new(part.Position.X, part.Position.Z).Magnitude)
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top } do
				local t = Instance.new("Texture")
				t.Face, t.Texture = face, Map.TextureCascade
				t.StudsPerTileU, t.StudsPerTileV = 8, 16
				t.Parent = part
			end
			part.Parent = cascades
		end
	end
	cascades.Parent = dossier

	local sol = Instance.new("Folder")
	sol.Name = "Collisions"
	for _, c in Data.Collisions do
		local part = Instance.new("Part")
		part.Name = "Sol"
		part.Anchored, part.Transparency, part.CastShadow = true, 1, false
		part.Size = Vector3.new(c[4], 12, c[5])
		part.Position = Vector3.new(c[1], c[3] - 6, c[2])
		part.Parent = sol
	end
	sol.Parent = dossier

	dossier.Parent = workspace
	local n = 0
	for nom in manquants do
		n += 1
		if n <= 5 then
			warn("Maillage introuvable : " .. nom)
		end
	end
	if n > 0 then
		warn(n .. " maillages manquent : verifie que les 3 fichiers .glb sont importes.")
	end
	return dossier
end

-- Balancement des arbres, iles qui flottent, carpes, nuages et cascades. A lancer sur le client.
function Map.Animer(dossier: Instance): RBXScriptConnection
	local textures = {}
	for _, d in dossier:GetDescendants() do
		if d:IsA("Texture") then
			table.insert(textures, d)
		end
	end
	local pieces = {}
	for _, part in CollectionService:GetTagged("MapAnimee") do
		if part:IsDescendantOf(dossier) then
			local bobAmp = part:GetAttribute("BobAmp")
			table.insert(pieces, {
				part = part,
				repos = part:GetAttribute("Repos"),
				type = part:GetAttribute("Anim"),
				amp = part:GetAttribute("Amp"),
				tours = part:GetAttribute("Tours"),
				phase = part:GetAttribute("Phase"),
				rayon = part:GetAttribute("RayonNage"),
				pivot = part:GetAttribute("Pivot"),
				taille = (part:GetAttribute("Taille") :: Vector3).Y,
				bobAmp = bobAmp,
				bobPhase = part:GetAttribute("BobPhase"),
			})
		end
	end
	return RunService.Heartbeat:Connect(function()
		local t = (workspace:GetServerTimeNow() % BOUCLE) / BOUCLE
		local parts, cadres = table.create(#pieces), table.create(#pieces)
		for i, p in pieces do
			local w = TAU * p.tours * t + p.phase
			local cf: CFrame = p.repos
			if p.type == "flotte" then
				cf += Vector3.new(0, p.amp * math.sin(w), 0)
			elseif p.type == "derive" then
				cf += Vector3.new(p.amp * math.sin(w), 0, 0)
			elseif p.type == "nage" then
				local r = p.rayon * (1 + 0.08 * math.sin(3 * w))
				local sens = if p.tours > 0 then 0 else math.pi
				cf = CFrame.new(r * math.cos(w), 0, -r * math.sin(w))
					* CFrame.new((cf * CFrame.new(p.pivot)).Position)
					* CFrame.Angles(0, w + sens, 0)
					* CFrame.new(-p.pivot)
			else
				local a = math.rad(p.amp)
				local k = p.part.Size.Y / p.taille -- < 1 quand les feuilles tombent
				local rot = CFrame.Angles(a * math.sin(w), 0, -0.7 * a * math.sin(w + 1.3))
				cf = cf * CFrame.new(p.pivot) * rot * CFrame.new(-p.pivot * k)
				if p.bobAmp then
					cf += Vector3.new(0, p.bobAmp * math.sin(TAU * t + p.bobPhase), 0)
				end
			end
			parts[i], cadres[i] = p.part, cf
		end
		workspace:BulkMoveTo(parts, cadres, Enum.BulkMoveMode.FireCFrameChanged)
		for _, tex in textures do
			tex.OffsetStudsV = (t * 8 % 1) * 16
		end
	end)
end

-- c = 0 : map vivante. c = 1 : tout est gris, jusqu'au grand sakura. La cendre part des bords.
function Map.SetCorruption(dossier: Instance, c: number)
	c = math.clamp(c, 0, 1)
	local f = front(c)
	for _, part in dossier:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local cle = part:GetAttribute("Cle") :: string?
		if not cle then
			continue
		end
		local r = part:GetAttribute("Rayon") :: number
		local role = part:GetAttribute("Role")
		local mort = lisse((r - f) / 45)
		local pal = Data.Palette[cle]
		part.Color = (pal.vivant :: Color3):Lerp(pal.mort, mort)
		local neon = if mort < 0.5 then pal.neonVivant else pal.neonMort
		part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if role == "feuille" then -- les feuilles tombent
			local s = 1 - math.clamp((r - f - 30) / 50, 0, 1)
			part.Transparency = if s <= 0.02 then 1 else 0
			part.Size = (part:GetAttribute("Taille") :: Vector3) * math.max(s, 0.02)
		elseif role == "mort" then -- les ronces poussent
			local s = math.clamp((r - f - 25) / 45, 0, 1)
			part.Transparency = if s <= 0.02 then 1 else 0
			part.Size = (part:GetAttribute("Taille") :: Vector3) * math.max(s, 0.02)
		end
		if cle == "Cascade" then
			for _, t in part:GetChildren() do
				if t:IsA("Texture") then
					t.Color3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(125, 125, 130), mort)
				end
			end
		end
	end
	Lighting.Ambient = Color3.fromRGB(150, 110, 170):Lerp(Color3.fromRGB(82, 74, 74), c)
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 125, 190):Lerp(Color3.fromRGB(92, 82, 80), c)
	Lighting.Brightness = 3 - 1.8 * c
end

return Map
