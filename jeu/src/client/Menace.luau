--!strict
-- D'où viennent les insectes : une colonne rouge sur chaque terrier ouvert, et des flèches au sol sur leur chemin.

local Menace = {}
local ROUGE = Color3.fromHex("#ff3b4a")
local FLECHE = Color3.fromHex("#e0301e")
-- les deux branches d'une flèche posée au sol, pointe en avant
local BRANCHES = { CFrame.new(-1.05, 0, 0) * CFrame.Angles(0, -math.pi / 4, 0), CFrame.new(1.05, 0, 0) * CFrame.Angles(0, math.pi / 4, 0) }
local N = 14 -- flèches par chemin

type Voie = { points: { Vector3 }, longs: { number }, long: number, fleches: { { Part } }, colonne: Part, anneau: Part }
local voies: { Voie } = {}
local dossier = Instance.new("Folder")
dossier.Name = "Menace"
dossier.Parent = workspace

local function piece(classe: string, taille: Vector3, couleur: Color3, transparence: number): Part
	local p = Instance.new(classe) :: Part
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.Transparency = Enum.Material.SmoothPlastic, couleur, taille, transparence
	p.Parent = dossier
	return p
end

function Menace.montrer(chemins: { { Vector3 } }?)
	table.clear(voies)
	dossier:ClearAllChildren()
	for _, points in chemins or {} do
		if #points < 2 then
			continue
		end
		local longs, long = { 0 }, 0
		for i = 2, #points do
			long += (points[i] - points[i - 1]).Magnitude
			longs[i] = long
		end
		local fleches = {}
		local taille = Vector3.new(1, 0.4, 3.8)
		for i = 1, N do
			fleches[i] = { piece("Part", taille, FLECHE, 0), piece("Part", taille, FLECHE, 0) }
		end
		local colonne = piece("Part", Vector3.new(150, 5, 5), ROUGE, 0.65)
		colonne.Shape = Enum.PartType.Cylinder
		colonne.CFrame = CFrame.new(points[1] + Vector3.new(0, 70, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		-- les falaises cachent les terriers : la colonne se voit au travers
		local h = Instance.new("Highlight")
		h.DepthMode, h.FillColor = Enum.HighlightDepthMode.AlwaysOnTop, ROUGE
		h.FillTransparency, h.OutlineTransparency = 0.55, 1
		h.Parent = colonne
		local anneau = piece("Part", Vector3.new(0.6, 14, 14), ROUGE, 0.4)
		anneau.Shape = Enum.PartType.Cylinder
		table.insert(voies, { points = points, longs = longs, long = long, fleches = fleches, colonne = colonne, anneau = anneau })
	end
end

function Menace.avancer(t: number)
	if #voies == 0 then
		return
	end
	local bat = 0.5 + 0.5 * math.sin(t * 4)
	for _, v in voies do
		-- les flèches glissent vers l'arbre
		local k = 1
		for i, f in v.fleches do
			local d = ((i - 1) / N * v.long + t * 9) % v.long
			if i == 1 or d < v.longs[k] then
				k = 1
			end
			while k < #v.points - 1 and v.longs[k + 1] <= d do
				k += 1
			end
			local a, b = v.points[k], v.points[k + 1]
			local e = b - a
			if e.Magnitude > 0.1 then
				local p = a + e.Unit * (d - v.longs[k])
				local cf = CFrame.lookAlong(p + Vector3.new(0, 0.8, 0), e.Unit)
				f[1].CFrame, f[2].CFrame = cf * BRANCHES[1], cf * BRANCHES[2]
			end
		end
		v.colonne.Transparency = 0.55 + 0.25 * bat
		v.anneau.Size = Vector3.new(0.6, 10 + 6 * bat, 10 + 6 * bat)
		v.anneau.CFrame = CFrame.new(v.points[1] + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

return Menace
