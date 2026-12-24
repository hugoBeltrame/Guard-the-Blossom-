--!strict
-- Le décor d'un cercle du lobby : une fleur de sakura en pixels au sol, des lanternes de pierre et un torii.
local MaterialService = game:GetService("MaterialService")

local ROUGE, NOIR, PIERRE = Color3.fromHex("#c9352f"), Color3.fromHex("#33243f"), Color3.fromHex("#a59fb8")
-- cœur, creux des pétales, pétale, bord
local ROSE = { Color3.fromHex("#ffd166"), Color3.fromHex("#c9559f"), Color3.fromHex("#ee8cc4"), Color3.fromHex("#f9c4e2") }
local DORE = { Color3.fromHex("#fff3c4"), Color3.fromHex("#c9781f"), Color3.fromHex("#f0a93a"), Color3.fromHex("#ffdc86") }
local CASE, N = 0.86, 8

-- 0 : pas de fleur ici ; sinon le rang de la couleur
local function nuance(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r < 1.5 then
		return 1
	end
	-- cinq pétales, avec la petite encoche des fleurs de cerisier au bout
	local a = (math.atan2(z, x) + math.pi * 0.7) % (2 * math.pi / 5) - math.pi / 5
	local bord = 8.9 * math.cos(a * 2.05) ^ 0.6 - 1.6 * math.max(0, 1 - math.abs(a) / 0.12)
	if r > bord then
		return 0
	elseif r < 3.3 then
		return 2
	elseif r > bord - 1.4 then
		return 4
	end
	return 3
end

return function(parent: Instance, pos: Vector3, nom: string): (BasePart, (boolean) -> ())
	local m = Instance.new("Model")
	m.Name = nom
	-- le torii est du côté opposé à l'arbre, comme une porte vers la fleur
	local dehors = (pos * Vector3.new(1, 0, 1)).Unit
	local base = CFrame.lookAlong(pos, -dehors)

	local function bloc(l: number, h: number, p: number, cf: CFrame, couleur: Color3, matiere: Enum.Material?, variante: string?, solide: boolean?): Part
		local b = Instance.new("Part")
		b.Size, b.CFrame, b.Color = Vector3.new(l, h, p), base * cf, couleur
		b.Material = matiere or Enum.Material.SmoothPlastic
		if variante and MaterialService:FindFirstChild(variante) then
			b.MaterialVariant = variante
		end
		b.TopSurface, b.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		b.Anchored, b.CanCollide, b.CanTouch, b.CanQuery = true, solide == true, false, false
		b.Parent = m
		return b
	end

	-- la dalle, puis la fleur, une rangée de cases de même couleur à la fois
	local dalle = bloc(0.2, 17, 17, CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), NOIR, Enum.Material.Cobblestone, "GtB_pierre_16")
	dalle.Shape = Enum.PartType.Cylinder
	dalle.Name = "Dalle"
	local fleur: { { piece: Part, rang: number } } = {}
	for z = -N, N do
		local debut, rang = -N, 0
		for x = -N, N + 1 do
			local n = if x > N then 0 else nuance(x, z)
			if n ~= rang then
				if rang > 0 then
					local long = x - debut
					local haut = 0.12 + rang % 2 * 0.06
					local p = bloc(long * CASE, haut, CASE, CFrame.new((debut + long / 2 - 0.5) * CASE, 0.2 + haut / 2, z * CASE), ROSE[rang])
					table.insert(fleur, { piece = p, rang = rang })
				end
				debut, rang = x, n
			end
		end
	end

	-- la margelle
	for i = 0, 27 do
		local a = i / 28 * 2 * math.pi
		local h = if i % 2 == 0 then 0.55 else 0.4
		bloc(1.75, h, 1.1, CFrame.Angles(0, a, 0) * CFrame.new(0, h / 2, 8.7), PIERRE, Enum.Material.Cobblestone, "GtB_pierre_16")
	end

	-- quatre lanternes de pierre
	local lueurs: { BasePart } = {}
	for i = 0, 3 do
		local pied = CFrame.Angles(0, math.pi / 4 + i * math.pi / 2, 0) * CFrame.new(0, 0, 10)
		local function pierre(l: number, y: number, h: number)
			bloc(l, h, l, pied * CFrame.new(0, y + h / 2, 0), PIERRE, Enum.Material.Cobblestone, "GtB_pierre_16", true)
		end
		pierre(1.9, 0, 0.5)
		pierre(0.9, 0.5, 1.9)
		pierre(1.8, 2.4, 0.4)
		local feu = bloc(1, 1, 1, pied * CFrame.new(0, 3.3, 0), Color3.fromHex("#ffc070"), Enum.Material.Neon)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			bloc(0.3, 1, 0.3, pied * CFrame.new(c[1] * 0.6, 3.3, c[2] * 0.6), PIERRE, Enum.Material.Cobblestone, "GtB_pierre_16")
		end
		pierre(2.3, 3.8, 0.35)
		pierre(1.5, 4.15, 0.35)
		pierre(0.5, 4.5, 0.5)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = feu.Color, 12, 0.8
		l.Parent = feu
		table.insert(lueurs, feu)
	end

	-- le torii
	local porte = CFrame.new(0, 0, 10.5)
	for _, x in { -5, 5 } do
		bloc(1.5, 0.9, 1.5, porte * CFrame.new(x, 0.45, 0), NOIR, Enum.Material.Cobblestone, "GtB_pierre_16", true)
		bloc(1, 9, 1, porte * CFrame.new(x, 5.4, 0), ROUGE, Enum.Material.Wood, "GtB_laque_9", true)
	end
	bloc(12, 0.8, 0.7, porte * CFrame.new(0, 7.6, 0), ROUGE, Enum.Material.Wood, "GtB_laque_9")
	bloc(0.9, 1.4, 0.8, porte * CFrame.new(0, 8.7, 0), Color3.fromHex("#e9b44c"))
	bloc(14, 0.8, 1.3, porte * CFrame.new(0, 9.9, 0), ROUGE, Enum.Material.Wood, "GtB_laque_9")
	bloc(15, 0.6, 1.7, porte * CFrame.new(0, 10.6, 0), NOIR, Enum.Material.Wood, "GtB_laque_9")
	for _, x in { -7.8, 7.8 } do -- les bouts du toit remontent
		bloc(1.6, 0.6, 1.7, porte * CFrame.new(x, 11, 0), NOIR, Enum.Material.Wood, "GtB_laque_9")
	end

	local petales = Instance.new("ParticleEmitter")
	petales.Color = ColorSequence.new(Color3.fromHex("#ffd0f3"), Color3.fromHex("#ff9fe0"))
	petales.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	petales.Size = NumberSequence.new(0.45, 0)
	petales.Lifetime, petales.Rate, petales.Speed = NumberRange.new(2, 3.5), 9, NumberRange.new(1.5, 3)
	petales.EmissionDirection = Enum.NormalId.Right -- le haut du cylindre couché
	petales.Parent = dalle
	m.Parent = parent

	-- la fleur devient dorée quand un groupe attend
	return dalle, function(ouvert: boolean)
		for _, f in fleur do
			f.piece.Color = (if ouvert then DORE else ROSE)[f.rang]
		end
		for _, l in lueurs do
			l.Color = Color3.fromHex(if ouvert then "#ffe08a" else "#ffc070")
		end
		petales.Color = ColorSequence.new(Color3.fromHex(if ouvert then "#ffe9a8" else "#ffd0f3"), Color3.fromHex(if ouvert then "#ffb84a" else "#ff9fe0"))
	end
end
