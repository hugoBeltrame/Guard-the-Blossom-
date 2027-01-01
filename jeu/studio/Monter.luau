--!strict
--[[
Met le jeu en place dans Studio, une fois les fichiers de construit/envoi/ envoyés sur le compte.
À lancer hors partie, dans la barre de commande ou par l'assistant :

	local Monter = require(...)
	Monter.code(id)                         -- code.rbxm (ou code_sans_map.rbxm, qui garde MapData et MapBuilder en place)
	Monter.maillages({ id, id, ... })       -- tous les fichiers map_*.glb et modeles_*.glb
	Monter.matieres()
	Monter.images({ id, ... })              -- images.glb : lueurs, ciel et menus
	print(Monter.bilan())

On peut relancer chaque étape : elle remplace ce qui était déjà là.
]]
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local RS = game:GetService("ReplicatedStorage")

local Monter = {}

local function remplacer(objet: Instance, parent: Instance)
	local ancien = parent:FindFirstChild(objet.Name)
	if ancien then
		ancien:Destroy()
	end
	objet.Parent = parent
end

function Monter.code(id: number)
	local charge = AssetService:LoadAssetAsync(id)
	local racine = charge:FindFirstChild("ReplicatedStorage", true)
	assert(racine and racine.Parent, "Ce n'est pas code.rbxm")
	local code = racine.Parent :: Instance
	-- les maillages déjà posés restent
	for _, nom in { "Maillages", "MapMaillages", "Cieux" } do
		local neuf = racine:FindFirstChild(nom)
		if neuf and RS:FindFirstChild(nom) then
			neuf:Destroy()
		end
	end
	for _, o in racine:GetChildren() do
		remplacer(o, RS)
	end
	for _, o in (code:FindFirstChild("ServerScriptService") :: Instance):GetChildren() do
		remplacer(o, game:GetService("ServerScriptService"))
	end
	local scripts = (game:GetService("StarterPlayer") :: any).StarterPlayerScripts
	for _, o in (code:FindFirstChild("StarterPlayerScripts") :: Instance):GetChildren() do
		remplacer(o, scripts)
	end
	charge:Destroy()
	workspace.StreamingEnabled = false
	-- la dalle grise d'une place neuve gênerait la map
	for _, nom in { "Baseplate", "SpawnLocation" } do
		local o = workspace:FindFirstChild(nom)
		if o then
			o:Destroy()
		end
	end
end

-- L'import range les os de tous les modèles dans une pièce commune : chaque maillage reprend les siens
local function prendreOs(m: MeshPart, charge: Instance)
	local vieux = {}
	for _, o in m:GetChildren() do
		if o:IsA("Bone") or o:IsA("Motor6D") or o:IsA("Weld") or o:IsA("WeldConstraint") then
			table.insert(vieux, o)
		end
	end
	for _, b in charge:GetDescendants() do
		if b:IsA("Bone") and not (b.Parent :: Instance):IsA("Bone") and string.sub(b.Name, 1, #m.Name + 1) == m.Name .. "." then
			local copie = b:Clone()
			copie.CFrame = m.CFrame:ToObjectSpace(b.WorldCFrame)
			copie.Parent = m
		end
	end
	for _, o in vieux do
		o:Destroy()
	end
end

function Monter.maillages(ids: { number }): { string }
	local Centres = (require :: any)((RS :: any).Modeles.Centres)
	local inconnus = {}
	for _, id in ids do
		local charge = AssetService:LoadAssetAsync(id)
		for _, m in charge:GetDescendants() do
			if m:IsA("MeshPart") then
				m.Anchored = true
				if string.match(m.Name, "^Matiere__") then
					local d = RS:FindFirstChild("Matieres") or Instance.new("Folder")
					d.Name, d.Parent = "Matieres", RS
					remplacer(m, d)
				elseif string.match(m.Name, "__.+__") then
					-- seuls les troncs, murs et rochers arrêtent le joueur ; le sol a ses propres boîtes
					if string.match(m.Name, "^Sol_") or string.match(m.Name, "^Eau_") or not string.match(m.Name, "__bois$") then
						m.CollisionFidelity = Enum.CollisionFidelity.Box
					end
					remplacer(m, (RS :: any).MapMaillages)
				elseif Centres[m.Name] then
					local c = Centres[m.Name]
					prendreOs(m, charge)
					m.CollisionFidelity = Enum.CollisionFidelity.Box
					m.Size = Vector3.new(c[4], c[5], c[6])
					remplacer(m, (RS :: any).Maillages)
				else
					table.insert(inconnus, m.Name)
				end
			end
		end
		charge:Destroy()
	end
	return inconnus
end

-- Les matières répétables de la map (herbe, roche, bois...)
function Monter.matieres(): number
	local Data = (require :: any)((RS :: any).MapData)
	local dossier = (RS :: any).Matieres :: Folder
	local n = 0
	for _, m in Data.Matieres do
		local source = dossier:FindFirstChild("Matiere__" .. m[2])
		local sa = source and source:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			local v = Instance.new("MaterialVariant")
			v.Name, v.StudsPerTile = m[1], m[3]
			v.BaseMaterial = (Enum.Material :: any)[m[4]]
			v.ColorMap, v.NormalMap, v.RoughnessMap = sa.ColorMap, sa.NormalMap, sa.RoughnessMap
			remplacer(v, MaterialService)
			n += 1
		else
			warn("Matière introuvable : " .. m[2])
		end
	end
	local cascade = dossier:FindFirstChild("Matiere__cascade") :: MeshPart?
	if cascade then
		local sa = cascade:FindFirstChildOfClass("SurfaceAppearance")
		local texture = if sa then sa.ColorMap else cascade.TextureID;
		(RS :: any).MapBuilder:SetAttribute("TextureCascade", texture)
	end
	return n
end

local function lire(liste: { number }): { [string]: string }
	local ids: { [string]: string } = {}
	for _, id in liste do
		local charge = AssetService:LoadAssetAsync(id)
		for _, m in charge:GetDescendants() do
			local nom = if m:IsA("MeshPart") then string.match(m.Name, "^Image__(.+)$") else nil
			if nom then
				local sa = m:FindFirstChildOfClass("SurfaceAppearance")
				ids[nom] = if sa then sa.ColorMap else (m :: MeshPart).TextureID
			end
		end
		charge:Destroy()
	end
	return ids
end

local function atlas(ids: { [string]: string })
	local a, b = ids.Menus_atlas_1, ids.Menus_atlas_2
	if a and b then
		local config = (game:GetService("StarterPlayer") :: any).StarterPlayerScripts.MenusBlossom.Config :: ModuleScript
		config.Source = string.gsub(config.Source, "atlas = {[^}]*}", string.format('atlas = { "%s", "%s" }', a, b))
	end
end

-- menus.glb : seulement les deux planches de dessins des menus
function Monter.menus(id: number)
	atlas(lire({ id }))
end

function Monter.images(liste: { number }): number
	local ids = lire(liste)
	-- ce qui brille la nuit
	local n = 0
	for _, m in (RS :: any).Maillages:GetChildren() do
		local lueur = ids[m.Name .. "_Lueur"]
		if lueur then
			-- un matériau avec une seule couleur arrive en TextureID, sans SurfaceAppearance
			local sa: any = m:FindFirstChildOfClass("SurfaceAppearance")
			if not sa then
				sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = m.TextureID
				sa.Parent = m
			end
			sa.EmissiveMaskContent = Content.fromUri(lueur)
			sa.EmissiveStrength = 2
			n += 1
		end
	end
	for _, nom in { "Vivant", "Mort" } do
		local ciel = Instance.new("Sky")
		ciel.Name = nom
		for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
			local image = ids["Ciel_" .. string.lower(nom) .. "_" .. face]
			assert(image, "Image du ciel manquante : " .. nom .. " " .. face);
			(ciel :: any)["Skybox" .. face] = image
		end
		ciel.CelestialBodiesShown = nom == "Vivant"
		remplacer(ciel, (RS :: any).Cieux)
	end
	atlas(ids)
	for _, s in Lighting:GetChildren() do
		if s:IsA("Sky") then
			s:Destroy()
		end
	end
	return n
end

function Monter.bilan(): string
	local Data = (require :: any)((RS :: any).MapData)
	local Centres = (require :: any)((RS :: any).Modeles.Centres)
	local manque = {}
	for _, pieces in Data.Modeles do
		for _, p in pieces do
			if not (RS :: any).MapMaillages:FindFirstChild(p[1]) then
				table.insert(manque, p[1])
			end
		end
	end
	for nom in Centres do
		if not (RS :: any).Maillages:FindFirstChild(nom) then
			table.insert(manque, nom)
		end
	end
	return `{#(RS :: any).MapMaillages:GetChildren()} maillages de map, {#(RS :: any).Maillages:GetChildren()} modèles, `
		.. `{#manque} manquants : {table.concat(manque, ", ", 1, math.min(#manque, 20))}`
end

return Monter
