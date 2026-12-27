--!strict
--[[
Le chemin des insectes. La map est découpée en petites cases : l'eau est interdite, le décor se contourne et le pont se traverse.
On calcule une fois, au début de la partie, la distance de chaque case jusqu'au sakura ; un insecte n'a plus qu'à descendre.
Les chemins dessinés sur la map restent les préférés. Aucun appel à Roblox ici : tout vient des données de la map.
]]
local Navigation = {}

local PAS, N = 3, 216 -- 216 cases de 3 studs de côté
local BORD = -PAS * N / 2
local LARGE = 4.5 -- à partir de ce rayon, un insecte est trop gros pour le pont
Navigation.LARGE = LARGE

type Boite = { x: number, y: number, z: number, dx: number, dy: number, dz: number, angle: number } -- dx, dy, dz : demi-tailles
type Terrier = { x: number, z: number, angle: number }
type Pont = { x: number, z: number, angle: number, large: number, long: number, tablier: { { number } } } -- tablier : { z, demi-longueur, dessus }

local PLAQUE, L = 4, 160 -- le sol de la map est fait de plaques de 4 studs
local plaques: { number } = {}
local sols: { number } = {}
local eau: { boolean } = {}
local bloque: { boolean } = {}
local ponts: { Pont } = {}
local terriers: { Terrier } = {}
local restes: { [boolean]: { number } } = {} -- distance jusqu'à l'arbre, pour les petits (false) et les gros (true)

local function case(x: number, z: number): number?
	local i, j = math.floor((x - BORD) / PAS), math.floor((z - BORD) / PAS)
	return if i < 0 or j < 0 or i >= N or j >= N then nil else i * N + j + 1
end
local function centre(c: number): (number, number)
	return BORD + ((c - 1) // N + 0.5) * PAS, BORD + ((c - 1) % N + 0.5) * PAS
end

-- La hauteur exacte du sol de la map
local function hauteur(x: number, z: number): number
	local i, j = x // PLAQUE + L / 2, z // PLAQUE + L / 2
	return if i < 0 or j < 0 or i >= L or j >= L then -math.huge else plaques[i * L + j + 1]
end

local function dans(b: { x: number, z: number, angle: number }, x: number, z: number): (number, number)
	local dx, dz, c, s = x - b.x, z - b.z, math.cos(b.angle), math.sin(b.angle)
	return c * dx - s * dz, s * dx + c * dz
end
-- Sur le pont, à `marge` studs au moins des rambardes : l'écart avec son milieu, et la place dans sa longueur
local function surPont(x: number, z: number, marge: number): (Pont?, number, number)
	for _, p in ponts do
		local u, v = dans(p, x, z)
		if math.abs(u) <= p.large - marge and math.abs(v) <= p.long then
			return p, u, v
		end
	end
	return nil, 0, 0
end

-- Le dessus du pont à `v` studs de son milieu
local function dessus(p: Pont, v: number): number
	local h, pres, ecart = -math.huge, 0, math.huge
	for _, t in p.tablier do
		local d = math.abs(v - t[1]) - t[2]
		if d <= 0.3 then
			h = math.max(h, t[3])
		elseif d < ecart then
			ecart, pres = d, t[3]
		end
	end
	return if h == -math.huge then pres else h -- entre deux planches, la plus proche
end

-- Appelle `f` pour chaque case dont le milieu est dans ce rectangle tourné
local function remplir(b: { x: number, z: number, angle: number }, dx: number, dz: number, f: (number) -> ())
	local r = math.sqrt(dx * dx + dz * dz)
	for i = math.max(0, (b.x - r - BORD) // PAS), math.min(N - 1, (b.x + r - BORD) // PAS) do
		for j = math.max(0, (b.z - r - BORD) // PAS), math.min(N - 1, (b.z + r - BORD) // PAS) do
			local c = i * N + j + 1
			local x, z = centre(c)
			local u, v = dans(b, x, z)
			if math.abs(u) <= dx and math.abs(v) <= dz then
				f(c)
			end
		end
	end
end

-- Dijkstra depuis l'arbre, avec un tas binaire
local function mesurer(gros: boolean, prix: { number }): { number }
	local reste = table.create(N * N, math.huge)
	local tasC, tasD, n = {}, {}, 0
	local function poser(c: number, d: number)
		n += 1
		local i = n
		while i > 1 and tasD[i // 2] > d do
			tasC[i], tasD[i] = tasC[i // 2], tasD[i // 2]
			i //= 2
		end
		tasC[i], tasD[i] = c, d
	end
	local function prendre(): (number, number)
		local c, d = tasC[1], tasD[1]
		local fc, fd = tasC[n], tasD[n]
		n -= 1
		local i = 1
		while i * 2 <= n do
			local k = i * 2
			if k < n and tasD[k + 1] < tasD[k] then
				k += 1
			end
			if tasD[k] >= fd then
				break
			end
			tasC[i], tasD[i] = tasC[k], tasD[k]
			i = k
		end
		tasC[i], tasD[i] = fc, fd
		return c, d
	end
	local depart = case(0, 0) :: number
	reste[depart] = 0
	poser(depart, 0)
	while n > 0 do
		local c, d = prendre()
		if d > reste[c] then
			continue
		end
		local i, j = (c - 1) // N, (c - 1) % N
		for a = -1, 1 do
			for b = -1, 1 do
				local i2, j2 = i + a, j + b
				if (a == 0 and b == 0) or i2 < 0 or j2 < 0 or i2 >= N or j2 >= N then
					continue
				end
				local c2 = i2 * N + j2 + 1
				local p = prix[c2]
				if p == math.huge then
					continue
				end
				if a ~= 0 and b ~= 0 and (prix[i2 * N + j + 1] == math.huge or prix[i * N + j2 + 1] == math.huge) then
					-- en diagonale, on ne coupe pas le coin de l'eau, sauf sur le pont
					local x, z = centre(c)
					if gros or not surPont(x + a * PAS / 2, z + b * PAS / 2, 0.5) then
						continue
					end
				end
				-- une falaise coûte cher : on prend plutôt la pente
				local marche = math.max(0, math.abs(sols[c2] - sols[c]) - 1.2) * 14
				local d2 = d + (if a ~= 0 and b ~= 0 then PAS * 1.414 else PAS) * p + marche
				if d2 < reste[c2] then
					reste[c2] = d2
					poser(c2, d2)
				end
			end
		end
	end
	return reste
end

-- Ces objets n'arrêtent pas les insectes : l'arbre est leur but, et ils sortent des terriers
local LIBRES = { Sakura = true, Terrier = true, Sol = true, Eau = true, Plante = true, Pont = true } :: { [string]: boolean }

-- Les boîtes de collision de la map posées à leur place ; note au passage les ponts et les terriers
local function decor(Data: any, Hitbox: any): { Boite }
	local boites = {}
	ponts, terriers = {}, {}
	for _, p in Data.Placements do
		local k, c, s = p.s, math.cos(p.r), math.sin(p.r)
		if p.tag == "Pont" then
			local pont: Pont = { x = p.p[1], z = p.p[3], angle = p.r, large = 0, long = 0, tablier = {} }
			for _, b in Hitbox[p.m] or {} do
				if b[4] >= 11 then -- les planches ; le reste, ce sont les piliers et les rambardes
					table.insert(pont.tablier, { b[3] * k, b[6] / 2 * k, p.p[2] + (b[2] + b[5] / 2) * k })
					pont.large = math.max(pont.large, (b[4] / 2 - 0.5) * k)
					pont.long = math.max(pont.long, (math.abs(b[3]) + b[6] / 2) * k)
				end
			end
			table.insert(ponts, pont)
		elseif p.tag == "Terrier" then
			table.insert(terriers, { x = p.p[1], z = p.p[3], angle = p.r })
		elseif not LIBRES[p.tag or ""] then
			for _, b in Hitbox[p.m] or {} do
				local x, z = b[1] * k, b[3] * k
				table.insert(boites, {
					x = p.p[1] + c * x + s * z, y = p.p[2] + b[2] * k, z = p.p[3] - s * x + c * z,
					dx = b[4] / 2 * k, dy = b[5] / 2 * k, dz = b[6] / 2 * k, angle = p.r,
				})
			end
		end
	end
	return boites
end

-- `Data` : MapData ; `Hitbox` : MapHitbox
function Navigation.preparer(Data: any, Hitbox: any)
	local boites = decor(Data, Hitbox)
	sols = table.create(N * N, -math.huge)
	eau = table.create(N * N, false)
	bloque = table.create(N * N, false)
	plaques = table.create(L * L, -math.huge)
	for _, c in Data.Collisions do
		for i = math.max(0, (c[1] - c[4] / 2) // PLAQUE + L / 2), math.min(L - 1, (c[1] + c[4] / 2) // PLAQUE + L / 2 - 1) do
			for j = math.max(0, (c[2] - c[5] / 2) // PLAQUE + L / 2), math.min(L - 1, (c[2] + c[5] / 2) // PLAQUE + L / 2 - 1) do
				local k = i * L + j + 1
				plaques[k] = math.max(plaques[k], c[3])
			end
		end
	end
	for c = 1, N * N do
		local x, z = centre(c)
		for a = -1.4, 1.4, 2.8 do
			for b = -1.4, 1.4, 2.8 do
				local h = hauteur(x + a, z + b)
				sols[c] = math.max(sols[c], h)
				eau[c] = eau[c] or h < -0.5
			end
		end
	end
	for _, b in boites do
		-- 1.8 de marge : un panneau plus mince qu'une case ne doit pas passer entre deux milieux
		remplir(b, b.dx + 1.8, b.dz + 1.8, function(c)
			-- ce qui dépasse à peine du sol se piétine, ce qui est haut laisse passer dessous
			if b.y + b.dy > sols[c] + 1.2 and b.y - b.dy < sols[c] + 6 then
				bloque[c] = true
			end
		end)
	end
	local pont: { [number]: number } = {} -- les cases du pont, et leur écart avec son milieu
	for _, p in ponts do
		remplir(p, p.large + 2, p.long, function(c)
			local x, z = centre(c)
			local u, v = dans(p, x, z)
			local h = dessus(p, v)
			if math.abs(u) <= p.large - 1.6 then
				sols[c] = math.max(sols[c], h)
				pont[c] = math.abs(u)
				bloque[c] = false
			elseif not eau[c] and h > sols[c] + 1.5 then
				bloque[c] = true -- la rambarde
			end
		end)
	end

	-- plus on est près d'un obstacle ou de l'eau, plus ça coûte ; les chemins de la map sont les moins chers
	local prix = table.create(N * N, 1.7)
	for _, chemin in Data.Chemins do
		for k = 2, #chemin do
			local a, b = chemin[k - 1], chemin[k]
			for i = 0, 1, 0.1 do
				remplir({ x = a[1] + (b[1] - a[1]) * i, z = a[3] + (b[3] - a[3]) * i, angle = 0 }, 5, 5, function(c)
					prix[c] = 1
				end)
			end
		end
	end
	local pres = table.create(N * N, 0)
	for c = 1, N * N do
		if (eau[c] and not pont[c]) or bloque[c] then
			local i, j = (c - 1) // N, (c - 1) % N
			for a = math.max(0, i - 2), math.min(N - 1, i + 2) do
				for b = math.max(0, j - 2), math.min(N - 1, j + 2) do
					local k = a * N + b + 1
					pres[k] = math.max(pres[k], if math.abs(a - i) < 2 and math.abs(b - j) < 2 then 2 else 0.8)
				end
			end
		end
	end
	local petits, gros = table.create(N * N, 0), table.create(N * N, 0)
	for c = 1, N * N do
		local p = if bloque[c] then 40 elseif eau[c] then math.huge else prix[c] + pres[c]
		petits[c] = if pont[c] then 1 + pont[c] * 0.4 else p
		gros[c] = if pont[c] then math.huge else p + pres[c] * 2
	end
	restes = { [false] = mesurer(false, petits), [true] = mesurer(true, gros) }
end

-- Peut-on poser une patte ici ?
function Navigation.permis(x: number, z: number): boolean
	local c = case(x, z)
	return c == nil or not (eau[c] or bloque[c]) or surPont(x, z, 0.6) ~= nil
end

function Navigation.mouille(x: number, z: number): boolean
	local c = case(x, z)
	return c ~= nil and eau[c] and not surPont(x, z, 0.6)
end

-- La hauteur du pont ici, ou nil si on n'est pas dessus
function Navigation.pont(x: number, z: number): number?
	local p, _, v = surPont(x, z, 0)
	return if p then dessus(p, v) else nil
end

-- Le trajet est-il libre en ligne droite ?
function Navigation.droit(a: Vector3, b: Vector3): boolean
	local n = math.ceil(((b - a) * Vector3.new(1, 0, 1)).Magnitude / 1.5)
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		if not Navigation.permis(p.X, p.Z) then
			return false
		end
	end
	return true
end

-- La distance qui reste jusqu'à l'arbre, par le chemin
function Navigation.reste(p: Vector3, gros: boolean): number
	local c = case(p.X, p.Z)
	local r = if c and restes[gros] then restes[gros][c] else math.huge
	return if r == math.huge then (p * Vector3.new(1, 0, 1)).Magnitude else r
end

-- La case voisine la plus proche de l'arbre
local function suivante(c: number, reste: { number }): number?
	local i, j = (c - 1) // N, (c - 1) % N
	local mieux, choix = reste[c], nil
	local x, z = centre(c)
	for a = -1, 1 do
		for b = -1, 1 do
			local i2, j2 = i + a, j + b
			if i2 >= 0 and j2 >= 0 and i2 < N and j2 < N then
				local c2 = i2 * N + j2 + 1
				if reste[c2] < mieux and (a == 0 or b == 0 or bloque[c] or Navigation.permis(x + a * PAS / 2, z + b * PAS / 2)) then
					mieux, choix = reste[c2], c2
				end
			end
		end
	end
	return choix
end

-- Où aller depuis un point quelconque : trois cases plus loin sur le meilleur chemin
function Navigation.vers(p: Vector3, gros: boolean): Vector3?
	local c, reste = case(p.X, p.Z), restes[gros]
	if not c or not reste then
		return nil
	end
	local but: Vector3? = nil
	for _ = 1, 3 do
		c = suivante(c :: number, reste)
		if not c then
			break
		end
		local x, z = centre(c :: number)
		local q = Vector3.new(x, p.Y, z)
		if but and not Navigation.droit(p, q) then
			break
		end
		but = q
	end
	return but
end

-- Du fond du terrier à l'air libre, droit devant. Si la montagne bouche l'entrée, on sort de la paroi, au plus près.
local function sortie(fond: Vector3): (Vector3, Vector3)
	local mieux, choix = 30, nil :: Terrier?
	for _, t in terriers do
		local d = (Vector3.new(t.x, fond.Y, t.z) - fond).Magnitude
		if d < mieux then
			mieux, choix = d, t
		end
	end
	if not choix then
		return fond, fond
	end
	local dir = Vector3.new(math.sin(choix.angle), 0, math.cos(choix.angle))
	local dehors = Vector3.new(choix.x, fond.Y, choix.z) + dir * 9
	local n = 0
	while n < 60 and not Navigation.permis(dehors.X, dehors.Z) do
		dehors += dir
		n += 1
	end
	return if n > 2 then dehors - dir * 5 else fond, dehors + dir * 2
end

-- Le chemin complet depuis un terrier, un point tous les cinq studs environ
function Navigation.tracer(fond: Vector3, gros: boolean): { Vector3 }
	local debut, depart = sortie(fond)
	local brut = { depart }
	local c = case(depart.X, depart.Z)
	while c do
		c = suivante(c :: number, restes[gros])
		if c then
			local x, z = centre(c :: number)
			table.insert(brut, Vector3.new(x, sols[c :: number], z))
		end
	end
	-- on arrondit les angles, sans mordre sur l'eau ni sur le décor
	local doux = table.clone(brut)
	for _ = 1, 4 do
		local avant = table.clone(doux)
		for k = 2, #doux - 1 do
			local p = (avant[k - 1] + avant[k] * 2 + avant[k + 1]) / 4
			if Navigation.permis(p.X, p.Z) or not Navigation.permis(brut[k].X, brut[k].Z) then
				doux[k] = p
			end
		end
	end
	local res, dernier = { doux[1] }, 1
	for k = 2, #doux do
		local loin = (doux[k] - doux[dernier]).Magnitude
		if loin >= 5 or k == #doux then
			if k - dernier > 1 and not Navigation.droit(doux[dernier], doux[k]) then
				table.insert(res, doux[k - 1])
			end
			table.insert(res, doux[k])
			dernier = k
		end
	end
	if debut ~= depart then
		table.insert(res, 1, debut)
	end
	-- le chemin suit le sol, marche après marche
	local fin = {}
	for _, p in res do
		local q = Vector3.new(p.X, Navigation.pont(p.X, p.Z) or hauteur(p.X, p.Z), p.Z)
		local avant = fin[#fin]
		if avant then
			local m = avant:Lerp(q, 0.5)
			local h = Navigation.pont(m.X, m.Z) or hauteur(m.X, m.Z)
			if math.abs(h - m.Y) > 0.6 then
				table.insert(fin, Vector3.new(m.X, h, m.Z))
			end
		end
		table.insert(fin, q)
	end
	return fin
end

return Navigation
