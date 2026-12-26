--!strict
-- D'où viennent les insectes : une colonne rouge sur chaque terrier ouvert, des flèches au sol sur leur chemin,
-- et une étiquette qui reste au bord de l'écran quand le terrier est derrière nous.
local Players = game:GetService("Players")

local Menace = {}
local ROUGE = Color3.fromHex("#ff3b4a")
local FLECHE = Color3.fromHex("#e0301e")
-- les deux branches d'une flèche posée au sol, pointe en avant
local BRANCHES = { CFrame.new(-1.05, 0, 0) * CFrame.Angles(0, -math.pi / 4, 0), CFrame.new(1.05, 0, 0) * CFrame.Angles(0, math.pi / 4, 0) }
local N = 14 -- flèches par chemin

type Voie = { points: { Vector3 }, longs: { number }, long: number, fleches: { { Part } }, colonne: Part, anneau: Part, etiquette: TextLabel }
local voies: { Voie } = {}
local dossier = Instance.new("Folder")
dossier.Name = "Menace"
dossier.Parent = workspace

local gui = Instance.new("ScreenGui")
gui.Name = "Menace"
gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = false, true, 1
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function piece(classe: string, taille: Vector3, couleur: Color3, transparence: number): Part
	local p = Instance.new(classe) :: Part
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.Transparency = Enum.Material.Neon, couleur, taille, transparence
	p.Parent = dossier
	return p
end

function Menace.montrer(chemins: { { Vector3 } }?)
	table.clear(voies)
	dossier:ClearAllChildren()
	gui:ClearAllChildren()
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
		local t = Instance.new("TextLabel")
		t.AnchorPoint, t.AutomaticSize = Vector2.new(0.5, 0.5), Enum.AutomaticSize.XY
		t.BackgroundColor3, t.BorderSizePixel = Color3.fromHex("#5c0f24"), 0
		t.Font, t.TextSize, t.TextColor3 = Enum.Font.Arcade, 14, Color3.new(1, 1, 1)
		local marge = Instance.new("UIPadding")
		marge.PaddingTop, marge.PaddingBottom, marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 8), UDim.new(0, 8)
		marge.Parent = t
		local bord = Instance.new("UIStroke")
		bord.ApplyStrokeMode, bord.LineJoinMode = Enum.ApplyStrokeMode.Border, Enum.LineJoinMode.Miter
		bord.Color, bord.Thickness = ROUGE, 2
		bord.Parent = t
		t.Parent = gui
		table.insert(voies, { points = points, longs = longs, long = long, fleches = fleches, colonne = colonne, anneau = anneau, etiquette = t })
	end
end

function Menace.avancer(t: number, cam: Camera)
	if #voies == 0 then
		return
	end
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local ecran = cam.ViewportSize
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

		local p = cam.CFrame:PointToObjectSpace(v.points[1] + Vector3.new(0, 14, 0))
		local s = cam:WorldToViewportPoint(v.points[1] + Vector3.new(0, 14, 0))
		local x, y = s.X, s.Y
		if p.Z >= 0 then
			-- derrière nous : au bord, du bon côté
			x, y = if p.X > 0 then ecran.X else 0, ecran.Y * 0.55
		end
		v.etiquette.Position = UDim2.fromOffset(math.clamp(x, 165, ecran.X - (if ecran.X < 1000 then 190 else 90)), math.clamp(y, ecran.Y * (if ecran.X < 1000 then 0.5 else 0.4), ecran.Y * 0.7))
		local loin = if r then math.floor((r.Position - v.points[1]).Magnitude) else 0
		local fleche = if p.Z >= 0 then (if p.X > 0 then " >" else "< ") else ""
		v.etiquette.Text = if fleche == " >" then `INSECTES {loin}m >` else `{fleche}INSECTES {loin}m`
	end
end

return Menace
