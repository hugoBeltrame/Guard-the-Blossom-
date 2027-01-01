--!strict
-- L'île du lobby, modélisée dans Blender : pose les maillages, les boîtes de collision et le point d'arrivée.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Tableaux = require(RS.Jeu.Tableaux)

export type Plan = { cercles: { Vector3 }, tuto: Vector3 }

-- ce qu'on enlève quand un tableau prend sa place ; vrai : assez haut pour cacher les noms
local PLACE = { LobbyFleurs = false, LobbyHerbes = false, LobbyBuisson = true, LobbyRocherA = true, LobbyRocherB = true, LobbyCerisierA = true, LobbyCerisierB = true } :: { [string]: boolean }

local function v3(t: any): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function arrivee(d: Instance, pos: Vector3)
	local s = Instance.new("SpawnLocation")
	s.Name = "Arrivee"
	s.Size, s.Position = Vector3.new(9, 1, 5), pos + Vector3.new(0, 0.2, 0)
	s.Anchored, s.CanCollide, s.CanQuery, s.Transparency, s.Duration = true, false, false, 1, 0
	s.Parent = d
end

return function(d: Folder): Plan
	local fiche = RS:FindFirstChild("LobbyData")
	if not fiche then
		-- sans le modèle, une simple dalle permet de jouer quand même
		local c = Vector3.new(0, 120, 1500)
		local dalle = Instance.new("Part")
		dalle.Size, dalle.Position = Vector3.new(120, 4, 110), c - Vector3.new(0, 2, 0)
		dalle.Anchored, dalle.Material, dalle.Color = true, Enum.Material.Grass, Color3.fromHex("#8bf442")
		dalle.Parent = d
		arrivee(d, c + Vector3.new(0, 0, 46))
		return {
			cercles = { c + Vector3.new(-37, 0, 14), c + Vector3.new(37, 0, 14), c + Vector3.new(-31, 0, -17), c + Vector3.new(31, 0, -17) },
			tuto = c + Vector3.new(0, 0, -33),
		}
	end
	local Data: any = (require :: any)(fiche)
	local Palette: any = (require :: any)(RS:WaitForChild("MapData")).Palette
	local maillages = RS:WaitForChild("MapMaillages")
	local manque = 0
	for _, p in Data.Placements do
		if PLACE[p.m] ~= nil and Tableaux.gene(v3(p.p), PLACE[p.m]) then
			continue
		end
		local m = Instance.new("Model")
		m.Name = p.m
		local pied = CFrame.new(v3(p.p)) * CFrame.Angles(0, p.r, 0)
		for _, piece in Data.Modeles[p.m] do
			local source = maillages:FindFirstChild(piece[1])
			if not source then
				manque += 1
				continue
			end
			local morceaux = string.split(piece[1], "__")
			local pal, role = Palette[morceaux[2]], morceaux[3]
			local part = (source :: any):Clone() :: BasePart
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Size, part.CFrame = v3(piece[3]) * p.s, pied * CFrame.new(v3(piece[2]) * p.s)
			part.Color = pal.vivant
			if pal.neonVivant then
				part.Material = Enum.Material.SmoothPlastic -- la couleur sans le halo fluo
				if part:IsA("MeshPart") then
					part.TextureID = ""
				end
			elseif pal.variante then
				part.Material, part.MaterialVariant = (Enum.Material :: any)[pal.base], pal.variante
			else
				part.Material = Enum.Material.SmoothPlastic
			end
			if morceaux[2] == "Eau" then
				part.Transparency = 0.15
			end
			-- les mêmes repères que la map : MapBuilder.Animer s'en sert chez les joueurs
			local a = p.anim
			if a and (a.type ~= "feuillage" or role == "feuille") then
				part:SetAttribute("Anim", a.type)
				part:SetAttribute("Amp", a.amp or 0)
				part:SetAttribute("Tours", a.tours)
				part:SetAttribute("Phase", a.phase)
				part:SetAttribute("RayonNage", a.rayon or 0)
				part:SetAttribute("Repos", part.CFrame)
				part:SetAttribute("Taille", part.Size)
				part:SetAttribute("Pivot", v3(piece[4]) * p.s)
				CollectionService:AddTag(part, "MapAnimee")
			end
			part.Parent = m
		end
		m.Parent = d
	end
	if manque > 0 then
		warn(manque .. " maillages du lobby manquent")
	end
	for _, c in Data.Collisions do
		if c[1][2] > 120 and c[2][1] <= 3 and c[2][3] <= 3 and Tableaux.gene(v3(c[1]), true) then
			continue -- le tronc ou le caillou qui était là
		end
		local b = Instance.new("Part")
		-- les murs invisibles de la barrière (1 stud d'épaisseur) montent plus haut qu'un saut
		local plus = if c[2][3] == 1 then 40 else 0
		b.Name, b.Size = "Sol", v3(c[2]) + Vector3.new(0, plus, 0)
		b.CFrame = CFrame.new(v3(c[1]) + Vector3.new(0, plus / 2, 0)) * CFrame.Angles(0, c[3], 0)
		b.Anchored, b.Transparency, b.CastShadow, b.CanTouch = true, 1, false, false
		b.Parent = d
	end
	arrivee(d, v3(Data.Depart))
	local cercles = {}
	for i, c in Data.Cercles do
		cercles[i] = v3(c)
	end
	return { cercles = cercles, tuto = v3(Data.Tuto) }
end
