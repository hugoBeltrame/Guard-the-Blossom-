--!strict
-- Pétales, feuilles, cendres, braises et lucioles.
local Anim = require(script.Parent.Anim)
local Dessins = require(script.Parent.Dessins)
local Etat = require(script.Parent.Etat)

local Particules = {}

local POSES = {
	petale = { "petale_0", "petale_1", "petale_2", "petale_3" },
	feuille = { "feuille_0", "feuille_1" },
	cendre = { "cendre_0", "cendre_1" },
	braise = { "braise_0", "braise_1" },
	luciole = { "luciole_0", "luciole_1" },
} :: { [string]: { string } }

local hasard = Random.new()

local function grain(parent: Instance, genre: string, z: number): ImageLabel
	local nom = POSES[genre][1]
	local l, h = Dessins.taille(nom)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.Size = UDim2.fromOffset(l, h)
	i.ZIndex = z
	i.Name = "Grain"
	Dessins.poser(i, nom)
	i.Parent = parent
	return i
end

-- Gerbe qui part de (x, y) puis retombe
function Particules.eclat(parent: Instance, x: number, y: number, n: number, genre: string, largeur: number?, z: number?)
	n = math.ceil(n * Etat.v.reglages.petales)
	for _ = 1, n do
		local g = grain(parent, genre, z or 20)
		local poses = POSES[genre]
		local px = x + hasard:NextNumber(-0.5, 0.5) * (largeur or 0)
		local py = y
		local vx, vy = hasard:NextNumber(-55, 55), hasard:NextNumber(-85, -20)
		local vie, tour = hasard:NextNumber(0.5, 1.1), hasard:NextNumber(6, 12)
		Anim.boucle(g, function(t, dt)
			if t > vie then
				g:Destroy()
				return true
			end
			vy += 150 * dt
			px += vx * dt
			py += vy * dt
			g.Position = UDim2.fromOffset(px, py)
			g.ImageTransparency = math.max(0, (t / vie - 0.7) / 0.3)
			Dessins.poser(g, poses[1 + math.floor(t * tour) % #poses])
			return false
		end)
	end
end

-- Pluie continue, avec des coups de vent. `force` (0 à 1) règle le nombre de grains visibles.
export type Pluie = { cadre: Frame, force: (number) -> () }
function Particules.pluie(parent: Instance, l: number, h: number, genre: string, n: number, z: number): Pluie
	local cadre = Instance.new("Frame")
	cadre.BackgroundTransparency = 1
	cadre.Size = UDim2.fromOffset(l, h)
	cadre.ZIndex = z
	cadre.Name = "Pluie"
	cadre.Parent = parent
	local force = 1
	local poses = POSES[genre]
	local monte = genre == "braise" or genre == "luciole"
	type Grain = { i: ImageLabel, x: number, y: number, v: number, p: number, pose: number }
	local grains: { Grain } = {}
	for k = 1, n do
		grains[k] = {
			i = grain(cadre, genre, 1),
			x = hasard:NextNumber(0, l + 60),
			y = hasard:NextNumber(0, h),
			v = hasard:NextNumber(0.6, 1.5),
			p = hasard:NextNumber(0, 6.28),
			pose = 0,
		}
	end
	Anim.boucle(cadre, function(t, dt)
		local rafale = math.max(0, math.sin(t * 0.43) * math.sin(t * 0.19 + 1)) ^ 2
		local visibles = n * force * Etat.v.reglages.petales
		for k, g in grains do
			local vu = k <= visibles
			g.i.Visible = vu
			if vu then
				if genre == "luciole" then
					g.x += math.sin(t * 0.7 * g.v + g.p) * 9 * dt
					g.y += math.cos(t * 0.9 * g.v + g.p * 2) * 7 * dt
					g.i.ImageTransparency = 0.5 + 0.5 * math.sin(t * 2.2 * g.v + g.p)
				else
					g.x -= (10 + 95 * rafale) * g.v * dt * (if monte then 0.3 else 1)
					g.y += (if monte then -22 else 17 + 14 * rafale) * g.v * dt
					if g.y > h then
						g.y = -6
						g.x = hasard:NextNumber(0, l + 60)
					elseif g.y < -6 then
						g.y = h
						g.x = hasard:NextNumber(0, l + 60)
					end
					if g.x < -6 then
						g.x = l + 6
					end
				end
				g.i.Position = UDim2.fromOffset(g.x + math.sin(t * 2 * g.v + g.p) * 3, g.y)
				local pose = 1 + math.floor(t * 5 * g.v + g.p) % #poses
				if pose ~= g.pose then
					g.pose = pose
					Dessins.poser(g.i, poses[pose])
				end
			end
		end
		return false
	end)
	return {
		cadre = cadre,
		force = function(f: number)
			force = f
		end,
	}
end

return Particules
