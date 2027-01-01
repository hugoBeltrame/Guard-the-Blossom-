--!strict
-- Le grand décor animé : ciel, étoiles filantes, îles, cascades et sakura.
-- scene.heure(0..1) passe du jour à la nuit, scene.mort(0..1) fait avancer la cendre des bords vers l'arbre.
local Anim = require(script.Parent.Anim)
local Particules = require(script.Parent.Particules)
local UI = require(script.Parent.UI)

local hex = Color3.fromHex
local L, H = 640, 270
local BANDES = 34

local CIELS = {
	jour = { hex("#4a1fb8"), hex("#8b2ff0"), hex("#c65cf0"), hex("#f08ad0"), hex("#ffb08a") },
	nuit = { hex("#0f0a33"), hex("#1d1257"), hex("#35207f"), hex("#5a2f9a"), hex("#8a3fa0") },
	aube = { hex("#6a3fe0"), hex("#c65cf0"), hex("#ff8ad8"), hex("#ffb46a"), hex("#ffe58a") },
	mort = { hex("#17121f"), hex("#2a2030"), hex("#46303c"), hex("#6e3a38"), hex("#a34a30") },
} :: { [string]: { Color3 } }

local function degrade(c: { Color3 }, f: number): Color3
	local k = math.clamp(f, 0, 1) * (#c - 1)
	local i = math.min(math.floor(k), #c - 2)
	return c[i + 1]:Lerp(c[i + 2], k - i)
end

export type Scene = {
	cadre: Frame,
	heure: (number) -> (),
	mort: (number) -> (),
	aube: (number) -> (),
	regard: (number, number, boolean?) -> (),
	petales: Particules.Pluie,
	fond: Frame,
	milieu: number,
}

type Couche = { nom: string, x: number, y: number, fond: number, z: number, bouge: ((number) -> (number, number))? }

return function(parent: Instance, vl: number, vh: number, decalage: number?): Scene
	local dec = decalage or 0
	local cadre = UI.cadre(parent, 0, 0, vl, vh, CIELS.jour[1], 1)
	cadre.Name = "Scene"
	cadre.ClipsDescendants = true

	-- le décor remplit toujours l'écran, même très large ou très haut
	local zoom = math.max(1, vl * 1.06 / L, vh / H)
	local l, h = vl / zoom, vh / zoom
	local toile = UI.cadre(cadre, 0, 0, l, h, nil, 1)
	local s = Instance.new("UIScale")
	s.Scale = zoom
	s.Parent = toile
	local ox, oy = (l - L) / 2 + dec, h - H + 1 -- 1 de plus : le dessin du sol s'arrête un pixel trop haut

	-- ciel
	local bandes: { any } = {}
	local hb = math.ceil(h / BANDES) + 1
	for i = 0, BANDES - 1 do
		bandes[i] = UI.cadre(toile, 0, math.floor(i * h / BANDES), l + 1, hb, CIELS.jour[1], 1)
	end
	local rng = Random.new(7)
	local etoiles: { any } = {}
	for i = 1, 46 do
		local e = UI.imageC(toile, "etoile_" .. (i % 7 == 0 and 2 or i % 3 == 0 and 1 or 0), rng:NextInteger(0, math.floor(l)), rng:NextInteger(2, math.floor(h * 0.6)), 2)
		etoiles[i] = { i = e, p = rng:NextNumber(0, 6.28), v = rng:NextNumber(1, 3) }
	end
	local oc = (l - L) / 2 -- le ciel reste centré
	local anneaux = UI.image(toile, "anneaux", oc, oy, 2)
	-- comètes qui suivent les anneaux
	local cometes: { any } = {}
	for i, r in { 176, 201, 236, 300 } do
		local queue: { any } = {}
		for k = 1, 7 do
			local f = UI.cadre(toile, 0, 0, if k < 3 then 3 else 2, if k < 3 then 3 else 2, if k < 3 then hex("#ffffff") else hex("#ffb8ff"), 3)
			f.BackgroundTransparency = (k - 1) / 8
			queue[k] = f
		end
		cometes[i] = { r = r, v = 0.05 + i * 0.012, p = i * 1.7, queue = queue }
	end
	local soleil = UI.imageC(toile, "soleil", 0, 0, 3)
	local lune = UI.imageC(toile, "lune", 0, 0, 3)
	local halo = UI.imageC(toile, "halo", 0, 0, 2, 2)
	local nuages: { any } = {}
	for i = 1, 5 do
		nuages[i] = { i = UI.image(toile, "nuage", 0, 0, 3), x = i * 150, y = 14 + (i * 37) % 70, v = 3 + i % 3 * 2 }
	end

	-- toutes les couches du monde existent trois fois : vivantes, et mortes dans les deux fenêtres de cendre
	local X = L / 2
	local COUCHES: { Couche } = {
		{ nom = "montagnes", x = 0, y = 92, fond = 0.25, z = 1 },
		{ nom = "ile_1", x = 78, y = 34, fond = 0.4, z = 2, bouge = function(t) return 0, math.sin(t * 0.8) * 5 end },
		{ nom = "ile_2", x = 506, y = 22, fond = 0.35, z = 2, bouge = function(t) return 0, math.sin(t * 0.65 + 2) * 6 end },
		{ nom = "falaises", x = 0, y = 60, fond = 0.5, z = 3 },
		{ nom = "sol", x = 0, y = 174, fond = 1, z = 5 },
		{ nom = "feuilles_fond", x = X - 117, y = 18, fond = 0.9, z = 6, bouge = function(t) return math.sin(t * 0.9) * 1.5, 0 end },
		{ nom = "tronc", x = X - 75, y = 84, fond = 0.9, z = 7 },
		{ nom = "feuilles_gauche", x = X - 140, y = 46, fond = 0.9, z = 8, bouge = function(t) return math.sin(t * 1.1 + 1) * 2.5, math.sin(t * 0.8) * 1.5 end },
		{ nom = "feuilles_droite", x = X - 4, y = 44, fond = 0.9, z = 8, bouge = function(t) return math.sin(t * 1.0 + 2) * 2.5, math.sin(t * 0.9 + 1) * 1.5 end },
		{ nom = "feuilles_haut", x = X - 78, y = 4, fond = 0.9, z = 9, bouge = function(t) return math.sin(t * 1.0 + 1.5) * 2, math.sin(t * 0.7) end },
		{ nom = "arbre_rose", x = 150, y = 144, fond = 1, z = 6, bouge = function(t) return math.floor(math.sin(t * 1.3) + 0.5), 0 end },
		{ nom = "arbre_orange", x = 470, y = 140, fond = 1, z = 6, bouge = function(t) return math.floor(math.sin(t * 1.2 + 2) + 0.5), 0 end },
		{ nom = "arbre_rose", x = 60, y = 158, fond = 1.05, z = 10 },
		{ nom = "arbre_orange", x = 556, y = 160, fond = 1.05, z = 10 },
		{ nom = "torii", x = X - 49, y = 186, fond = 1.1, z = 11 },
	}

	-- décor décalé : on prolonge les grands plans du côté découvert
	if dec > 0 then
		for i = 1, 5 do
			local c = COUCHES[i]
			if c.nom ~= "ile_1" and c.nom ~= "ile_2" then
				table.insert(COUCHES, { nom = c.nom, x = -L, y = c.y, fond = c.fond, z = c.z })
			end
		end
	end

	local vivant = UI.cadre(toile, 0, 0, l, h, nil, 4)
	local fenG = UI.cadre(toile, 0, 0, 0, h, nil, 5)
	local fenD = UI.cadre(toile, l, 0, 0, h, nil, 5)
	fenG.ClipsDescendants = true
	fenD.ClipsDescendants = true
	local mortD = UI.cadre(fenD, 0, 0, l, h, nil)
	local plans: { any } = {}
	for _, c in COUCHES do
		local a = UI.image(vivant, c.nom, 0, 0, c.z)
		local g = UI.image(fenG, c.nom .. "_mort", 0, 0, c.z)
		local d = UI.image(mortD, c.nom .. "_mort", 0, 0, c.z)
		table.insert(plans, { c = c, a = a, g = g, d = d })
	end

	-- cascades : bandes bleues qui défilent. Chacune part du bord herbu d'une falaise et finit derrière le sol
	local CASCADES = { { 104, 129, 12, 68 }, { 34, 148, 8, 50 }, { 515, 113, 12, 82 }, { 592, 131, 8, 66 } }
	if dec > 0 then
		for i = 1, 4 do
			local c = CASCADES[i]
			table.insert(CASCADES, { c[1] - L, c[2], c[3], c[4] })
		end
	end
	local chutes: { any } = {}
	for _, c in CASCADES do
		local f = UI.cadre(vivant, 0, 0, c[3], c[4], hex("#2f7ff0"), 4)
		f.ClipsDescendants = true
		UI.cadre(f, 0, 0, 1, c[4], hex("#a9dcff"), 2)
		UI.cadre(f, c[3] - 1, 0, 1, c[4], hex("#1b55c0"), 2)
		UI.cadre(f, 0, 0, c[3], 2, hex("#e4f6ff"), 3)
		local gouttes: { any } = {}
		for k = 1, 14 do
			gouttes[k] = UI.cadre(f, 1 + (k * 5) % (c[3] - 2), 0, if k % 3 == 0 then 2 else 1, 5 + k % 4 * 3, if k % 2 == 0 then hex("#8fd0ff") else hex("#5aa8ff"), 1)
		end
		local ecume = UI.cadre(vivant, 0, 0, c[3] + 6, 3, hex("#e4f6ff"), 5)
		table.insert(chutes, { c = c, f = f, g = gouttes, e = ecume })
	end

	-- lanternes allumées
	local feux: { any } = {}
	for i, x in { X - 84, X + 66, X - 132, X + 114 } do
		local y = if i < 3 then 190 else 214
		local hl = UI.imageC(vivant, "halo", 0, 0, 12, 0.7)
		local ln = UI.image(vivant, "lanterne", 0, 0, 11)
		feux[i] = { h = hl, l = ln, x = x, y = y }
	end

	-- yeux qui s'ouvrent dans les falaises la nuit
	local yeux: { any } = {}
	for i, p in { { 40, 150 }, { 120, 168 }, { 178, 160 }, { 455, 162 }, { 520, 150 }, { 575, 166 }, { 15, 176 }, { 612, 172 } } do
		local o = UI.cadre(vivant, 0, 0, 8, 2, nil, 4)
		UI.cadre(o, 0, 0, 2, 2, hex("#ff4a4a"))
		UI.cadre(o, 5, 0, 2, 2, hex("#ff4a4a"))
		yeux[i] = { o = o, x = p[1], y = p[2], p = i * 1.9 }
	end

	-- front de cendre : une ligne de braises irrégulière
	local fronts: { any } = {}
	for cote = 1, 2 do
		local f = UI.cadre(toile, 0, 0, 1, h, nil, 6)
		for y = 0, math.floor(h), 6 do
			-- la cendre déborde devant, plus ou moins loin, avec une braise au bout
			local n = 4 + math.floor((math.sin(y * 1.7) + math.sin(y * 0.53) + 2) * 7)
			local ombre = UI.cadre(f, if cote == 1 then 0 else -n, y, n, 6, if y % 12 == 0 then hex("#4a4356") else hex("#3a3445"))
			ombre.BackgroundTransparency = 0.3
			UI.cadre(f, if cote == 1 then n - 2 else -n, y, 2, 6, hex("#e8502a"))
			if y % 18 == 0 then
				UI.cadre(f, if cote == 1 then n else -n - 2, y + 2, 2, 2, hex("#ffd257"))
			end
		end
		fronts[cote] = f
	end

	local petales = Particules.pluie(toile, l, h, "petale", 70, 12)
	local lucioles = Particules.pluie(toile, l, h, "luciole", 26, 12)
	local cendres = Particules.pluie(toile, l, h, "cendre", 70, 12)
	local braises = Particules.pluie(toile, l, h, "braise", 30, 12)

	local heure, mort, aube = 0, 0, 0
	local rx, ry, cx, cy = 0, 0, 0, 0

	local function teintes()
		local nuit = degrade({ hex("#ffffff"), hex("#c9a8f0"), hex("#7d6ad0") }, heure)
		for i = 0, BANDES - 1 do
			local f = i / (BANDES - 1) * 1.35
			local c = degrade(CIELS.jour, f):Lerp(degrade(CIELS.nuit, f), heure):Lerp(degrade(CIELS.aube, f), aube):Lerp(degrade(CIELS.mort, f), mort)
			bandes[i].BackgroundColor3 = c
		end
		for _, p in plans do
			p.a.ImageColor3 = nuit
		end
		for _, n in nuages do
			n.i.ImageColor3 = nuit:Lerp(hex("#5a4a58"), mort)
			n.i.ImageTransparency = 0.12
		end
		anneaux.ImageTransparency = mort
		petales.force(1 - mort)
		lucioles.force(heure * (1 - mort))
		cendres.force(mort)
		braises.force(mort)
		local w = mort * (l / 2 + 8)
		fenG.Size = UDim2.fromOffset(w, h)
		fenD.Position = UDim2.fromOffset(l - w, 0)
		fenD.Size = UDim2.fromOffset(w, h)
		mortD.Position = UDim2.fromOffset(w - l, 0)
		for i, f in fronts do
			f.Visible = mort > 0.01 and mort < 0.985
			f.Position = UDim2.fromOffset(if i == 1 then w else l - w, 0)
		end
	end
	teintes()

	Anim.boucle(cadre, function(t, dt)
		cx += (rx - cx) * math.min(1, dt * 3)
		cy += (ry - cy) * math.min(1, dt * 3)
		for _, p in plans do
			local bx, by = 0, 0
			if p.c.bouge then
				bx, by = p.c.bouge(t)
			end
			local pos = UDim2.fromOffset(ox + p.c.x + bx - cx * p.c.fond, oy + p.c.y + by - cy * p.c.fond)
			p.a.Position = pos
			p.g.Position = pos
			p.d.Position = pos
		end
		anneaux.Position = UDim2.fromOffset(oc - cx * 0.1, oy - cy * 0.1)
		for _, c in chutes do
			local x, y = ox + c.c[1] - cx * 0.5, oy + c.c[2] - cy * 0.5
			c.f.Visible = mort < 0.98
			c.e.Visible = mort < 0.98
			c.f.Position = UDim2.fromOffset(x, y)
			for k, g in c.g do
				g.Position = UDim2.fromOffset(1 + (k * 5) % (c.c[3] - 2), ((t * (60 + k % 3 * 16) + k * 23) % (c.c[4] + 16)) - 14)
			end
			c.e.Position = UDim2.fromOffset(x - 3, y + c.c[4] - 2 + math.floor(t * 6) % 2)
		end
		for i, f in feux do
			local x, y = ox + f.x - cx * 1.1, oy + f.y - cy * 1.1
			f.l.Position = UDim2.fromOffset(x, y)
			f.h.Position = UDim2.fromOffset(x + 9, y + 13)
			f.h.ImageTransparency = math.clamp(0.75 - heure * 0.7 + math.sin(t * 7 + i * 2) * 0.06, 0, 1)
		end
		for _, o in yeux do
			local ouvert = heure > 0.6 and mort < 0.5 and math.sin(t * 0.6 + o.p) > 0 and (t * 0.8 + o.p) % 3 > 0.12
			o.o.Visible = ouvert
			o.o.Position = UDim2.fromOffset(ox + o.x - cx * 0.5, oy + o.y - cy * 0.5)
		end
		for _, e in etoiles do
			e.i.ImageTransparency = math.clamp(0.75 - heure * 0.5 - math.max(0, math.sin(t * e.v + e.p)) * 0.6 + mort, 0, 1)
		end
		for _, c in cometes do
			for k, f in c.queue do
				local a = ((t * c.v + c.p) % 1.4) + 0.85 - k * 0.018 * (200 / c.r)
				f.Position = UDim2.fromOffset(oc + 360 + math.cos(a) * c.r * 2.1 - cx * 0.1, oy - 130 + math.sin(a) * c.r - cy * 0.1)
				f.Visible = mort < 0.4
			end
		end
		for _, n in nuages do
			local x = (n.x + t * n.v) % (l + 80) - 70
			n.i.Position = UDim2.fromOffset(x, n.y - cy * 0.15)
		end
		-- soleil et lune se croisent derrière les montagnes
		local a = heure * math.pi
		soleil.ImageTransparency = mort
		lune.ImageColor3 = Color3.new(1, 1, 1):Lerp(hex("#ff7a5a"), mort)
		soleil.Position = UDim2.fromOffset(l * 0.86, h * (0.62 - 0.4 * math.cos(a)) - h * 0.02 - cy * 0.12)
		lune.Position = UDim2.fromOffset(l * 0.86, h * (0.62 + 0.4 * math.cos(a)) - h * 0.02 - cy * 0.12)
		halo.Position = if heure < 0.5 then soleil.Position else lune.Position
		halo.ImageTransparency = math.clamp(0.25 + math.sin(t * 1.5) * 0.12 + mort * 0.6, 0, 1)
		return false
	end)

	return {
		cadre = cadre,
		petales = petales,
		fond = toile,
		milieu = ox + X,
		heure = function(v)
			heure = math.clamp(v, 0, 1)
			teintes()
		end,
		mort = function(v)
			mort = math.clamp(v, 0, 1)
			teintes()
		end,
		aube = function(v)
			aube = math.clamp(v, 0, 1)
			teintes()
		end,
		-- déplace la caméra ; les plans lointains bougent moins
		regard = function(x, y, tout_de_suite)
			rx, ry = x, math.min(y, 0) -- plus bas, on verrait sous le sol
			if tout_de_suite then
				cx, cy = x, y
			end
		end,
	}
end
