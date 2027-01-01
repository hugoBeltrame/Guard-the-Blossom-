--!strict
-- La fleur en pixels au centre d'un cercle du lobby. La dalle de pierre, les lanternes et le torii viennent de Blender.
-- cœur, creux des pétales, pétale, bord
local function teintes(a: string, b: string, c: string, d: string): { Color3 }
	return { Color3.fromHex(a), Color3.fromHex(b), Color3.fromHex(c), Color3.fromHex(d) }
end
local ROSE = teintes("#ffc53a", "#8f2f86", "#cf4fa3", "#ee7fc4")
local DORE = teintes("#fff0b0", "#a8551a", "#dd8526", "#ffc24a")
local VERT = teintes("#ffe27a", "#1c6b86", "#2a9fa0", "#69d6c0")
local CASE, N, HAUT = 0.86, 8, 0.6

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

return function(parent: Instance, pos: Vector3, nom: string, tuto: boolean?): (BasePart, (boolean) -> ())
	local m = Instance.new("Model")
	m.Name = nom
	local base = if tuto then VERT else ROSE
	local dalle = Instance.new("Part")
	dalle.Name, dalle.Shape = "Dalle", Enum.PartType.Cylinder
	dalle.Size = Vector3.new(HAUT, 21, 21)
	dalle.CFrame = CFrame.new(pos + Vector3.new(0, HAUT / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	dalle.Anchored, dalle.Transparency, dalle.CastShadow, dalle.CanTouch = true, 1, false, false
	dalle.Parent = m

	-- une rangée de cases de même couleur à la fois
	local fleur: { { piece: Part, rang: number } } = {}
	for z = -N, N do
		local debut, rang = -N, 0
		for x = -N, N + 1 do
			local n = if x > N then 0 else nuance(x, z)
			if n ~= rang then
				if rang > 0 then
					local long, haut = x - debut, 0.1 + rang % 2 * 0.06
					local p = Instance.new("Part")
					p.Size = Vector3.new(long * CASE, haut, CASE)
					p.Position = pos + Vector3.new((debut + long / 2 - 0.5) * CASE, HAUT + haut / 2, z * CASE)
					p.Color, p.Material = base[rang], Enum.Material.SmoothPlastic
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					p.Parent = m
					table.insert(fleur, { piece = p, rang = rang })
				end
				debut, rang = x, n
			end
		end
	end

	local petales = Instance.new("ParticleEmitter")
	petales.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	petales.Size = NumberSequence.new(0.45, 0)
	petales.Lifetime, petales.Rate, petales.Speed = NumberRange.new(2, 3.5), 9, NumberRange.new(1.5, 3)
	petales.EmissionDirection = Enum.NormalId.Right -- le haut du cylindre couché
	petales.Color = ColorSequence.new(base[4], base[3])
	petales.Parent = dalle
	m.Parent = parent

	-- la fleur devient dorée quand un groupe attend
	return dalle, function(ouvert: boolean)
		local t = if ouvert then DORE else base
		for _, f in fleur do
			f.piece.Color = t[f.rang]
		end
		petales.Color = ColorSequence.new(t[4], t[3])
	end
end
