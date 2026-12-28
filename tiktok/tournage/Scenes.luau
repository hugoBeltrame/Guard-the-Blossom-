-- Les scènes. L'ordre compte (il est écrit dans le code-barres) : on ajoute seulement à la fin.
local V = Vector3.new
local S = {}
local function scene(nom, duree, t)
	t.nom, t.duree = nom, duree
	table.insert(S, t)
end
local function trajet(cles)
	return function(t, c)
		c.notes.trajet = c.notes.trajet or c.trajet(cles)
		return c.notes.trajet(t)
	end
end
local function orbite(...)
	local a = table.pack(...)
	return function(t, c)
		c.notes.orbite = c.notes.orbite or c.orbite(table.unpack(a, 1, a.n))
		return c.notes.orbite(t)
	end
end
local FACE = CFrame.Angles(0, math.pi, 0) -- regarde vers +Z, donc vers la caméra

---------------------------------------------------------------- lobby (avant de lancer une partie)
scene("lobby_tour", 5, { lobby = true, chauffe = 4, cam = orbite(V(0, 128, 1500), 118, 108, 52, 40, 60, 118, 48, 5) })
scene("lobby_pont", 4.5, { lobby = true, cam = trajet({ { 0, V(0, 129, 1566), V(0, 137, 1480), 56 }, { 2.2, V(0, 128.5, 1545), V(0, 138, 1480), 56 }, { 4.5, V(0, 130, 1521), V(0, 141, 1478), 60 } }) })
scene("lobby_cercle", 3.5, { lobby = true, cam = trajet({ { 0, V(-14, 131, 1532), V(-37, 124, 1514), 52 }, { 3.5, V(-18, 127, 1500), V(-37, 125, 1514), 52 } }) })

---------------------------------------------------------------- la map, de jour
scene("map_survol", 5, { chauffe = 5, cam = trajet({ { 0, V(0, 15, 222), V(0, 40, 0), 52 }, { 2.5, V(0, 22, 160), V(0, 48, 0), 54 }, { 5, V(0, 34, 98), V(0, 60, 0), 60 } }) })
scene("map_orbite", 5.5, { cam = orbite(V(0, 46, 0), 168, 150, 40, 26, 52, 122, 50, 5.5) })
scene("map_etang", 4.5, { cam = trajet({ { 0, V(176, 20, 138), V(100, 14, 78), 54 }, { 2.4, V(140, 19, 112), V(40, 32, 30), 54 }, { 4.5, V(98, 26, 82), V(0, 50, 0), 56 } }) })
scene("map_ile", 4.5, { cam = trajet({ { 0, V(-140, 7, 100), V(-232, 62, 62), 56 }, { 4.5, V(-152, 52, 36), V(-234, 92, 56), 54 } }) })
scene("map_monte", 4.5, { cam = trajet({ { 0, V(26, 21, 56), V(0, 44, 0), 62 }, { 2.2, V(52, 60, 92), V(0, 52, 0), 58 }, { 4.5, V(82, 150, 132), V(0, 30, 0), 54 } }) })
scene("map_sanctuaire", 3.5, { cam = trajet({ { 0, V(56, 23, 6), V(27, 28, -39), 50 }, { 3.5, V(20, 21, 8), V(27, 29, -39), 50 } }) })
scene("map_torii", 3.5, { cam = trajet({ { 0, V(0, 17, 100), V(0, 30, 0), 56 }, { 3.5, V(0, 22, 52), V(0, 46, 0), 64 } }) })

---------------------------------------------------------------- la cendre
scene("cendre_avance", 9, { chauffe = 3,
	prepare = function(c) c.H.vitesseCendre = 5 end,
	cam = orbite(V(0, 40, 0), 250, 215, 120, 92, 66, 104, 52, 9),
	pas = function(c, t) c.vie(1 - math.clamp((t - 0.9) / 6.6, 0, 1)) end })
scene("cendre_renait", 4.5, { chauffe = 3,
	prepare = function(c) c.H.vitesseCendre = 5 c.vie(0) c.passer(6) end,
	cam = orbite(V(0, 46, 0), 150, 172, 28, 44, 112, 78, 52, 4.5),
	pas = function(c, t) c.vie(math.clamp((t - 0.5) / 3, 0, 1)) end })
scene("cendre_morte", 4, { chauffe = 3,
	prepare = function(c) c.H.vitesseCendre = 5 c.vie(0.02) c.passer(6) end,
	cam = trajet({ { 0, V(-10, 18, 118), V(0, 36, 0), 54 }, { 4, V(6, 22, 80), V(0, 46, 0), 58 } }) })
scene("cendre_foret", 4.5, { chauffe = 3,
	prepare = function(c) c.H.vitesseCendre = 5 c.vie(0.72) c.passer(4) end,
	cam = trajet({ { 0, V(-16, 26, 84), V(-90, 8, 190), 58 }, { 4.5, V(-4, 30, 74), V(-80, 8, 190), 58 } }),
	pas = function(c, t) c.vie(0.72 - 0.4 * math.clamp((t - 0.3) / 3.8, 0, 1)) end })

---------------------------------------------------------------- jour et nuit
scene("nuit_tombe", 6, { cam = orbite(V(0, 46, 0), 155, 150, 20, 26, 100, 66, 52, 6), actions = { { 0.9, function(c) c.nuit(true) end } },
	pas = function(_, t) game:GetService("Lighting").ExposureCompensation = 0.7 * math.clamp((t - 1.5) / 3, 0, 1) end })
for _, id in { "lune", "brume", "pluie", "petales" } do
	scene("nuit_" .. id, 3.2, { expo = 0.8,
		prepare = function(c)
			c.nuit(true) c.special(id) c.passer(6)
			local r = c.chemin(1)
			for n = 1, 9 do
				c.acteur(({ "Fourmi", "Mante", "Araignee" })[n % 3 + 1], nil, { route = r, avance = 166 + n * 7, cote = (n % 3 - 1) * 9, allure = 9, vitesse = 1.5 })
			end
			c.passer(3)
		end,
		cam = trajet({ { 0, V(30, 17, 132), V(0, 34, 20), 54 }, { 3.2, V(14, 19, 126), V(0, 38, 20), 54 } }) })
end
scene("terrier", 4.5, { expo = 0.9,
	prepare = function(c)
		c.nuit(true) c.passer(6)
		local r = c.chemin(1)
		for n = 1, 11 do
			c.acteur(({ "Fourmi", "Coccinelle", "Fourmi", "Scarabee" })[n % 4 + 1], nil, { route = r, avance = 26 - n * 7, cote = (n % 3 - 1) * 4, allure = 13, vitesse = 2 })
		end
	end,
	cam = trajet({ { 0, V(15, 6, 236), V(0, 8, 285), 56 }, { 4.5, V(7, 9, 226), V(0, 8, 280), 56 } }) })

---------------------------------------------------------------- construire
local function enceinte()
	local l = {}
	for i = -6, 5 do
		if i < -1 or i > 1 then
			table.insert(l, { "MurBois", i, 6, 0 })
		end
	end
	table.insert(l, { "PortailBois", 0, 6, 0 })
	for k = 5, -6, -1 do
		table.insert(l, { "MurBois", 6, k, 1 })
	end
	for i = 5, -6, -1 do
		table.insert(l, { "MurBois", i, -6, 0 })
	end
	for k = -6, 5 do
		table.insert(l, { "MurBois", -6, k, 1 })
	end
	return l
end
local TOURELLES = {
	{ "Baliste", -4, 4, 2 }, { "Tournesol", -2, 4, 2 }, { "CristalSakura", 2, 4, 2 }, { "Catapulte", 4, 4, 2 },
	{ "Ruche", 4, 1, 1 }, { "MortierChampignon", 4, -2, 1 }, { "CracheGraines", -5, 1, 3 }, { "TotemLucioles", -5, -3, 3 },
	{ "MoulinPetales", -3, 5, 2 }, { "PommeDePin", 3, 5, 2 }, { "LotusSoigneur", -4, 2, 2 }, { "Dionee", 3, 7, 2 }, { "Dionee", -4, 7, 2 },
}
local PIEGES = { { "PicsBambou", 0, 8, 0 }, { "MachoireVerte", -1, 9, 0 }, { "FlaqueMiel", 0, 9, 0 }, { "Ronces", -2, 8, 0 }, { "TroncBalancier", 1, 9, 0 }, { "ChampignonRebond", -1, 8, 0 } }
local TOUT = {}
for _, l in { enceinte(), TOURELLES, PIEGES } do
	for _, p in l do
		table.insert(TOUT, p)
	end
end
local function fort(c, niveau)
	c.demander("poserTout", TOUT)
	for _ = 2, niveau or 1 do
		c.demander("ameliorer", 0, 0, 200)
	end
	task.wait(2)
end
do
	local a = {}
	for n, p in TOUT do
		table.insert(a, { 0.5 + (n - 1) * 8 / #TOUT, function(c) c.serveur("poser", p[1], p[2], p[3], p[4]) end })
	end
	scene("base_construit", 10.5, { cam = orbite(V(0, 18, 12), 104, 92, 64, 46, 140, 66, 52, 10.5), actions = a })
end
scene("murs_monte", 6, {
	prepare = function(c) c.demander("poserTout", TOUT) task.wait(2) end,
	cam = trajet({ { 0, V(-66, 32, 86), V(-22, 20, 46), 50 }, { 6, V(-8, 26, 92), V(-14, 21, 46), 50 } }),
	pas = function(c, t)
		-- la vague d'amélioration passe de gauche à droite
		for tour, debut in { 1.0, 3.3 } do
			local n = math.floor((t - debut) / 0.1)
			c.notes[tour] = c.notes[tour] or -1
			if n > c.notes[tour] and n <= 13 then
				c.notes[tour] = n
				c.serveur("ameliorer", -52 + n * 8, 48, 4.3, "murs")
			end
		end
	end })
local VAGUE = { { "Fourmi", 14 }, { "FourmiBraise", 5 }, { "Scarabee", 5 }, { "Araignee", 6 }, { "Mante", 5 }, { "Frelon", 6 } }
local function bataille(c)
	c.nuit(true)
	fort(c, 3)
	c.demander("nuit", true)
	c.demander("vague", VAGUE, 1, 104, 1.6)
	task.wait(3.2)
end
local function bataille_loin(c)
	c.nuit(true)
	fort(c, 3)
	c.demander("nuit", true)
	c.demander("vague", VAGUE, 1, 100, 1.6)
	c.demander("vague", VAGUE, 1, 150, 1.6)
	task.wait(1.6)
end
scene("bataille_dedans", 7, { prepare = bataille, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(-12, 47, 56), V(-1, 10, 88), 62 }, { 7, V(12, 43, 58), V(1, 10, 90), 62 } }) })
scene("bataille_dehors", 6, { prepare = bataille, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(64, 30, 112), V(0, 18, 58), 54 }, { 6, V(34, 21, 118), V(-2, 22, 50), 56 } }) })
scene("bataille_haut", 5, { prepare = bataille, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(-40, 92, 104), V(0, 14, 62), 54 }, { 5, V(6, 74, 112), V(0, 14, 58), 54 } }) })

---------------------------------------------------------------- tourelles et pièges, une par une
local LISTE_T = { "Baliste", "Tournesol", "Catapulte", "CristalSakura", "CracheGraines", "Ruche", "MortierChampignon", "TotemLucioles", "MoulinPetales", "Dionee", "PommeDePin", "LotusSoigneur" }
local SOCLE = V(-24, 16, 44)
do
	local a = {}
	for n, id in LISTE_T do
		table.insert(a, { (n - 1) * 0.95, function(c)
			if c.notes.piece then c.notes.piece.partir() end
			c.notes.piece = c.acteur(id, CFrame.new(SOCLE) * CFrame.Angles(0, math.rad(180 + 28), 0), { anim = "Construction", vitesse = 3.4, suite = "Repos" })
			c.notes.piece.vue:avancer(0.12)
			c.Effets.eclats(SOCLE + V(0, 1, 0), Color3.fromHex("#e6c07a"), 12, 26)
		end })
		table.insert(a, { (n - 1) * 0.95 + 0.42, function(c) c.notes.piece.jouer("Tir", 1.5, "Repos") end })
	end
	scene("tourelles", 11.4, { cam = orbite(SOCLE + V(0, 5, 0), 17, 15.5, 3, 4, 104, 62, 44, 11.4), actions = a })
end
local LISTE_P = { { "PicsBambou", "Fourmi" }, { "MachoireVerte", "Coccinelle" }, { "TroncBalancier", "PerceOreille" }, { "ChampignonRebond", "Sauterelle" }, { "Ronces", "Chenille" }, { "FlaqueMiel", "Araignee" } }
do
	local a = {}
	for n, p in LISTE_P do
		local d = (n - 1) * 1.75
		table.insert(a, { d, function(c)
			if c.notes.piece then c.notes.piece.partir() end
			if c.notes.bete then c.notes.bete.partir() end
			c.notes.piece = c.acteur(p[1], CFrame.new(SOCLE), { anim = "Repos" })
			c.notes.bete = c.acteur(p[2], nil, { route = { SOCLE + V(-14, 0, 3), SOCLE + V(20, 0, -4) }, allure = 17, vitesse = 2.3 })
		end })
		table.insert(a, { d + 0.7, function(c) c.notes.piece.jouer("Declenche", 1, "Repos") end })
		table.insert(a, { d + 0.86, function(c)
			c.notes.bete.o.allure = 0
			c.notes.bete.jouer(if p[1] == "FlaqueMiel" or p[1] == "Ronces" then "Touche" else "Mort", 1, if p[1] == "FlaqueMiel" or p[1] == "Ronces" then "Repos" else nil)
			
			c.Effets.eclats(SOCLE + V(0, 2, 0), Color3.fromHex("#c07bff"), 14, 30)
			c.notes.saut = p[1] == "ChampignonRebond"
			c.notes.sautT = 0
		end })
	end
	scene("pieges", 10.5, { cam = orbite(SOCLE + V(0, 2.2, 0), 21, 20, 7, 9, 112, 70, 44, 10.5), actions = a,
		pas = function(c)
			if c.notes.saut and c.notes.bete then
				c.notes.sautT += 1 / 60
				c.notes.bete.o.altitude = math.max(0, 34 * c.notes.sautT - 26 * c.notes.sautT ^ 2)
				c.notes.bete.y = nil
			end
		end })
end

---------------------------------------------------------------- insectes
local BOSS = { { "Phalene", 14 }, { "Tisseuse", 0 }, { "Shogun", 0 }, { "Reine", 12 }, { "VerLotus", 0 }, { "Colosse", 0 }, { "Lucane", 0 }, { "Ryu", 12 } }
for n, b in BOSS do
	scene("boss_" .. b[1], 2.4, { expo = 0.9,
		prepare = function(c)
			c.nuit(true) c.passer(6)
			c.notes.boss = c.acteur(b[1], CFrame.new(0, b[2], 150) * FACE, { anim = "Repos" })
		end,
		actions = { { 0.25, function(c) c.notes.boss.jouer(if n % 2 == 0 and b[1] ~= "Phalene" then "Attaque2" else "Attaque", 1, "Repos") end } },
		cam = trajet({ { 0, V(if n % 2 == 0 then 6 else 3, 6, 208), V(0, 22, 150), 50 }, { 2.4, V(if n % 2 == 0 then 2 else 0, 8, 198), V(0, 24, 150), 50 } }) })
end
scene("colosse_arrive", 6, { expo = 0.9,
	prepare = function(c)
		c.nuit(true) c.passer(6)
		c.notes.boss = c.acteur("Colosse", nil, { route = c.chemin(1), avance = 118, allure = 9, vitesse = 1.05 })
		c.joueur(CFrame.new(0, c.sol(0, 84), 84) * FACE, "EpeePetale")
	end,
	cam = trajet({ { 0, V(5, 17.5, 70), V(0, 25, 140), 56 }, { 6, V(2.5, 15.5, 74), V(0, 32, 128), 60 } }) })
scene("shogun_furie", 7, { expo = 0.9,
	prepare = function(c)
		c.nuit(true)
		c.demander("boss", "Shogun", 1, 130)
		task.wait(4.6)
	end, chauffe = 0.5,
	actions = { { 0.7, function(c) c.serveur("blesserTout", 0.55) end } },
	cam = trajet({ { 0, V(34, 9, 186), V(0, 22, 118), 52 }, { 3.2, V(12, 7, 184), V(0, 25, 116), 52 }, { 7, V(-26, 10, 178), V(0, 25, 112), 52 } }) })
scene("pov_fourmi", 8, { expo = 0.9,
	prepare = function(c)
		c.nuit(true) c.passer(6)
		local r = c.chemin(1)
		c.notes.moi = c.acteur("Fourmi", nil, { route = r, avance = 60, allure = 17, vitesse = 3 })
		for n = 1, 20 do
			c.acteur(({ "Fourmi", "FourmiBraise", "Coccinelle", "Fourmi", "PerceOreille" })[n % 5 + 1], nil,
				{ route = r, avance = 62 + n * 6.5, cote = ((n * 7) % 5 - 2) * 5, allure = 16 + (n % 3), vitesse = 2.8 })
		end
	end,
	cam = function(t, c)
		local a = c.notes.moi
		local but = a.cf.Position
		local dir = a.cf.LookVector
		c.notes.dir = if c.notes.dir then c.notes.dir:Lerp(dir, 0.04).Unit else dir
		c.notes.y = if c.notes.y then c.notes.y + (but.Y - c.notes.y) * 0.04 else but.Y
		local p = V(but.X, c.notes.y, but.Z)
		return p - c.notes.dir * 12 + V(0, 7.2, 0), p + c.notes.dir * 16 + V(0, 5.5, 0), 62
	end })
local DEFILE = { "Fourmi", "Chenille", "Coccinelle", "Frelon", "Scarabee", "Luciole", "Araignee", "Moustique", "Sauterelle", "Mante", "Libellule", "Scorpion", "Bombardier", "Bousier", "Cloporte", "PerceOreille", "Cigale", "Guepe", "Phasme", "Punaise", "MillePattes" }
scene("defile", 11.5, {
	prepare = function(c)
		local r = c.chemin(1)
		for n, id in DEFILE do
			local f = c.Catalogue[id]
			local pas = f.anims.Marche.vitesse
			c.acteur(id, nil, { route = r, avance = 92 - (n - 1) * 15, allure = 29, altitude = if f.vole then 3.2 else 0, vitesse = if pas then math.min(3, 20 / pas) else 1 })
		end
	end,
	cam = trajet({ { 0, V(16, 6, 158), V(-2, 4.5, 190), 52 }, { 11.5, V(15, 5, 152), V(-3, 4.5, 184), 50 } }) })
scene("arbre_attaque", 5, { chauffe = 3, expo = 0.7,
	prepare = function(c)
		c.H.vitesseCendre = 5 c.nuit(true) c.vie(0.16) c.passer(6)
		c.notes.boss = c.acteur("Colosse", CFrame.new(-6, 16, 46), { anim = "Attaque" })
	end,
	pas = function(c, t)
		c.vie(0.16 - 0.16 * math.clamp(t / 4, 0, 1))
		if c.notes.boss.vue.nom == "Repos" or c.notes.boss.vue.fini then
			c.notes.boss.vue.nom = ""
			c.notes.boss.jouer("Attaque", 1)
		end
	end,
	cam = trajet({ { 0, V(-70, 26, 92), V(-2, 38, 14), 54 }, { 5, V(-40, 22, 108), V(0, 42, 10), 56 } }) })

---------------------------------------------------------------- le joueur
local PLACE = V(-24, 16, 44)
local ARMES = { "EpeePetale", "HachePierre", "LanceBambou", "FauxMante", "MasseTronc", "DagueDard", "ArcBranche", "ArbaleteBambou", "SceptreFleur", "FouetLiane", "EventailPetale", "CanonGraines", "BouclierScarabee", "FrondeFourche", "BombeLuciole", "PiochePierre" }
do
	local a = {}
	for n, id in ARMES do
		table.insert(a, { (n - 1) * 0.62, function(c) c.moi:SetAttribute("Arme", id) end })
		table.insert(a, { (n - 1) * 0.62 + 0.07, function(c) c.frapper(id) end })
	end
	scene("armes", 9.92, { prepare = function(c) c.joueur(CFrame.new(PLACE) * CFrame.Angles(0, math.rad(228), 0), "EpeePetale") end,
		cam = orbite(PLACE + V(0, 3.6, 0), 13, 12, 1.2, 2, 112, 70, 44, 9.92), actions = a })
end
local SKINS = { "Erable", "Ocean", "Miel", "Givre", "Etoile", "Lave", "Cristal", "Dragon", "Celeste", "Spectre" }
do
	local a = {}
	for n, id in SKINS do
		table.insert(a, { 0.9 + (n - 1) * 0.8, function(c) c.moi:SetAttribute("Skin_EpeePetale", id) end })
		table.insert(a, { 0.9 + (n - 1) * 0.8 + 0.1, function(c) c.frapper("EpeePetale") end })
	end
	scene("skins", 8.9, { prepare = function(c) c.joueur(CFrame.new(PLACE) * CFrame.Angles(0, math.rad(230), 0), "EpeePetale") end,
		cam = orbite(PLACE + V(0, 4.4, 0), 11, 9.5, 0.8, 1.6, 116, 78, 42, 8.9), actions = a })
end
local ANIMAUX = { "Lapin", "Grenouille", "Herisson", "Renard", "Ecureuil", "PandaRoux", "Chouette", "Axolotl", "Carpe", "Grue", "Loup", "Dragonnet", "Kitsune", "Phenix" }
do
	local a = {}
	for n, id in ANIMAUX do
		table.insert(a, { (n - 1) * 0.76, function(c)
			if c.notes.piece then c.notes.piece.partir() end
			local h = if c.Catalogue[id].vole then 1.4 else 0
			c.notes.piece = c.acteur(id, CFrame.new(PLACE + V(0, h, 0)) * CFrame.Angles(0, math.rad(205), 0), { anim = "Joie", vitesse = 1.3, suite = "Repos" })
			c.Effets.eclats(PLACE + V(0, 1, 0), Color3.fromHex("#ffd84a"), 8, 20)
		end })
	end
	scene("animaux", 10.64, { cam = orbite(PLACE + V(0, 2.3, 0), 11, 10, 1.6, 2.4, 108, 72, 40, 10.64), actions = a })
end
scene("course", 5, {
	prepare = function(c)
		local r = c.chemin(1)
		c.joueur(function(t)
			local z = 176 - t * 21
			local y = c.sol(0, z)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.18 else y
			return CFrame.new(0, c.notes.y, z)
		end, "EpeePetale", { course = true, cadence = 1.25 })
		c.moi:SetAttribute("Style_compagnon", "comp_Kitsune")
	end,
	cam = function(t, c)
		local z = 176 - t * 21
		local y = c.notes.y or 0
		c.notes.cy = if c.notes.cy then c.notes.cy + (y - c.notes.cy) * 0.06 else y
		return V(9 - t * 1.4, c.notes.cy + 5.4, z + 15), V(0.8, c.notes.cy + 5.2, z - 8), 54
	end })
scene("combat", 6.5, { expo = 0.9,
	prepare = function(c)
		c.nuit(true)
		c.demander("joueur", V(0, 14, 92))
		c.demander("vague", { { "Fourmi", 9 }, { "Araignee", 3 }, { "Coccinelle", 4 } }, 1, 104, 0.8)
		c.joueur(function(t)
			local z = 92 + math.min(t, 6) * 3.4
			local y = c.sol(0, z)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.15 else y
			return CFrame.new(math.sin(t * 1.1) * 3, c.notes.y, z) * CFrame.Angles(0, math.pi + math.sin(t * 1.9) * 0.4, 0)
		end, "FauxMante", { course = true, cadence = 0.8 })
		task.wait(1.6)
	end, chauffe = 0.6,
	pas = function(c, t)
		local n = math.floor((t - 0.3) / 0.62)
		if n >= 0 and n > (c.notes.coup or -1) then
			c.notes.coup = n
			c.frapper("FauxMante")
		end
		local m = math.floor((t - 0.56) / 0.62)
		if m >= 0 and m > (c.notes.touche or -1) and c.perso.vrai then
			c.notes.touche = m
			local cf = c.perso.vrai
			c.serveur("joueur", cf.Position + V(0, 3, 0))
			c.serveur("zone", (cf * CFrame.new(0, 2, -6)).Position, 11, 62)
		end
	end,
	cam = function(t, c)
		local z = 92 + math.min(t, 6) * 3.4
		c.notes.cy = if c.notes.cy then c.notes.cy + ((c.notes.y or 9) - c.notes.cy) * 0.05 else (c.notes.y or 9)
		return V(8 - t * 1.6, c.notes.cy + 8.5, z - 15), V(0, c.notes.cy + 3.5, z + 10), 58
	end })
scene("recolte", 4.5, {
	prepare = function(c)
		c.joueur(CFrame.lookAt(V(-40, c.sol(-40, 164), 164), V(-46, c.sol(-40, 164), 162)), "HachePierre")
		c.demander("joueur", V(-40, 3, 164))
	end,
	pas = function(c, t)
		local n = math.floor((t - 0.35) / 0.82)
		if n >= 0 and n > (c.notes.coup or -1) and n < 4 then
			c.notes.coup = n
			c.frapper("HachePierre")
		end
		local m = math.floor((t - 0.75) / 0.82)
		if m >= 0 and m > (c.notes.touche or -1) and m < 4 then
			c.notes.touche = m
			c.serveur("recolter", V(-46, 0, 162), 2)
		end
	end,
	cam = trajet({ { 0, V(-28, 6, 178), V(-44, 7, 162), 52 }, { 4.5, V(-32, 8, 181), V(-44, 9, 162), 54 } }) })

---------------------------------------------------------------- longs plans lents de la map
-- un acteur suit une ligne droite dans le ciel
local function vol(c, a, de, vers, t, duree)
	local p = de:Lerp(vers, t / duree) + V(0, math.sin(t * 1.7) * 2.5, 0)
	a.cf = CFrame.lookAlong(p, (vers - de).Unit) * CFrame.Angles(0, 0, math.sin(t * 1.3) * 0.12)
end
scene("lent_ryu", 5, { chauffe = 5,
	prepare = function(c) c.masquer({ Panneau = true }, -30, 30, 120, 215) c.notes.a = c.acteur("Ryu", CFrame.new(60, 74, 40), { anim = "Marche", vitesse = 1.1 }) end,
	pas = function(c, t) vol(c, c.notes.a, V(52, 70, 60), V(-46, 84, 34), t, 5) end,
	cam = trajet({ { 0, V(0, 24, 196), V(0, 58, 0), 52 }, { 5, V(0, 25, 168), V(0, 60, 0), 52 } }) })
scene("lent_foret", 5, { cam = trajet({ { 0, V(62, 62, 246), V(-4, 40, 0), 50 }, { 5, V(44, 52, 216), V(-4, 42, 0), 50 } }) })
scene("lent_cascade", 5, { cam = trajet({ { 0, V(-140, 13.5, 100), V(-227, 60, 62), 56 }, { 5, V(-150, 20, 85), V(-228, 62, 62), 56 } }) })
scene("lent_sanctuaire", 5, { cam = trajet({ { 0, V(74, 24, 26), V(20, 34, -34), 54 }, { 5, V(56, 22, 34), V(20, 36, -34), 54 } }) })
scene("lent_pont", 5, { cam = trajet({ { 0, V(150, 21, 118), V(60, 28, 48), 54 }, { 5, V(130, 20, 106), V(50, 32, 40), 54 } }) })
scene("lent_nuit", 6, { cam = trajet({ { 0, V(-16, 40, 152), V(0, 48, 0), 52 }, { 6, V(-6, 34, 136), V(0, 50, 0), 52 } }),
	actions = { { 0.6, function(c) c.nuit(true) end } },
	pas = function(_, t) game:GetService("Lighting").ExposureCompensation = 0.7 * math.clamp((t - 1.2) / 3, 0, 1) end })
local COLONNE = { "Fourmi", "Scarabee", "Fourmi", "Mante", "Araignee", "FourmiBraise", "Coccinelle", "Scorpion", "Fourmi", "Cloporte", "PerceOreille", "Araignee" }
local function colonne(c, avance, allure)
	c.nuit(true) c.passer(6)
	local r = c.chemin(1)
	for n = 1, 26 do
		local id = COLONNE[n % #COLONNE + 1]
		c.acteur(id, nil, { route = r, avance = avance - n * 6, cote = ((n * 2) % 5 - 2) * 3.4, allure = allure, vitesse = 1.6 })
	end
end
scene("lent_colonne", 5, { expo = 0.9, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true }, -30, 30, 120, 230) colonne(c, 170, 9) end,
	cam = trajet({ { 0, V(-2, 23, 212), V(0, 26, 80), 50 }, { 5, V(-1, 20, 196), V(0, 30, 70), 50 } }) })
scene("lent_marche", 5, { expo = 0.9, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true }, -30, 30, 85, 230) colonne(c, 152, 9) end,
	cam = trajet({ { 0, V(-26, 24, 90), V(1, 9, 146), 50 }, { 5, V(-22, 24, 84), V(1, 10, 140), 50 } }) })
scene("lent_base", 5.5, { prepare = function(c) fort(c, 3) end,
	cam = trajet({ { 0, V(-70, 58, 108), V(0, 22, 10), 52 }, { 5.5, V(-46, 50, 112), V(0, 24, 10), 52 } }) })
scene("lent_tourelles", 5, {
	prepare = function(c)
		c.masquer({ LanternePierre = true, Lanterne = true, Panneau = true, Torii = true }, -45, 45, 36, 130)
		for n, id in { "Baliste", "Tournesol", "Catapulte", "CristalSakura", "Ruche", "MortierChampignon", "CracheGraines" } do
			c.notes[n] = c.acteur(id, CFrame.new(-36 + n * 9, 16, 38) * CFrame.Angles(0, math.pi, 0), {})
		end
	end,
	pas = function(c, t)
		for n = 1, 7 do
			local quand = 0.4 + n * 0.5
			if t >= quand and not c.notes["tir" .. n] then
				c.notes["tir" .. n] = true
				c.notes[n].jouer("Tir", 1, "Repos")
			end
		end
	end,
	cam = trajet({ { 0, V(-18, 42, 120), V(-8, 32, 38), 54 }, { 5, V(12, 40, 114), V(5, 32, 38), 54 } }) })

---------------------------------------------------------------- un joueur contre un géant (image droite, presque carrée au montage)
-- nom, hauteur de vol, recul du joueur et de la caméra, puis le gros plan : départ, arrivée, point visé
local GEANTS = {
	{ "Shogun", 0, 0, V(-7, 15, 176), V(-3, 17, 167), V(0, 29, 138) },
	{ "Colosse", 0, 12, V(-15, 9, 194), V(-9, 8, 184), V(0, 16, 146) },
	{ "Ryu", 3, 0, V(-9, 15, 186), V(-4, 17, 180), V(0, 25, 146) },
}
for _, g in GEANTS do
	local id, vol0, dz = g[1], g[2], g[3]
	local R = V(0, 0, dz)
	local GENE = { Lanterne = true, Panneau = true, Barriere = true, PalmierCreme1 = true, PalmierCreme0 = true, Ronces2 = true }
	local function pret(c, z, anim, vitesse)
		c.masquer(GENE, -34, 34, 118, 220)
		c.masquer(nil, -34, -9, 178, 232) -- le pommier et le bonsaï à gauche de la caméra
		c.nuit(true) c.passer(6)
		c.notes.boss = c.acteur(id, CFrame.new(0, c.sol(0, z) + vol0, z) * FACE, { anim = anim or "Repos", vitesse = vitesse or 1, suite = "Repos" })
	end
	-- dans son dos, il court vers le géant ; le coup tombe devant lui
	scene("duel_dos_" .. id, 2.6, { droit = true, expo = 0.9,
		prepare = function(c)
			pret(c, 138)
			c.joueur(function(t) local z = 190 + dz - t * 9 return CFrame.new(-1, c.sol(0, z), z) end, "EpeePetale", { course = true, cadence = 1.2 })
		end,
		actions = { { 0.35, function(c) c.notes.boss.jouer("Attaque", 1, "Repos") end }, { 1.15, function(c, t) c.impact(V(0, c.sol(0, 160 + dz), 160 + dz), t, 1.6) end } },
		cam = trajet({ { 0, V(-4, 6, 207) + R, V(0, 15, 138), 58 }, { 2.6, V(-2.5, 5.5, 184.5) + R, V(0, 17, 138), 58 } }) })
	-- tout près de sa tête
	scene("duel_face_" .. id, 1.8, { droit = true, expo = 0.9,
		prepare = function(c) pret(c, 138) end,
		actions = { { 0.15, function(c) c.notes.boss.jouer("Rage", 1.1, "Repos") end }, { 0.8, function(c, t) c.notes.choc, c.notes.force = t, 0.9 end } },
		cam = trajet({ { 0, g[4], g[6], 48 }, { 1.8, g[5], g[6] + V(0, 1, 0), 48 } }) })
	-- par-dessus l'épaule du géant : le joueur est minuscule
	scene("duel_haut_" .. id, 2.2, { droit = true, expo = 0.9,
		prepare = function(c)
			pret(c, 138)
			c.masquer(nil, -50, -11, 130, 186)
			c.joueur(function(t) return CFrame.new(math.clamp((t - 0.7) * 16, 0, 9), c.sol(0, 168 + dz), 168 + dz) * CFrame.Angles(0, if t > 0.7 and t < 1.27 then -math.pi / 2 else 0, 0) end, "EpeePetale", { course = true, cadence = 1.3 })
		end,
		actions = { { 0.2, function(c) c.notes.boss.jouer("Attaque2", 1.1, "Repos") end }, { 1.1, function(c, t) c.impact(V(-1, c.sol(0, 168 + dz), 168 + dz), t, 1.4) end } },
		cam = trajet({ { 0, V(-47, 20, 163) + R, V(0, 13, 153) + R * 0.5, 54 }, { 2.2, V(-40, 16, 166) + R, V(0, 13, 154) + R * 0.5, 54 } }) })
	-- de côté : le joueur frappe
	scene("duel_coups_" .. id, 2.4, { droit = true, expo = 0.9,
		prepare = function(c)
			pret(c, 138, "Attaque")
			c.joueur(function(t) return CFrame.new(-1, c.sol(0, 158 + dz), 160 + dz - t * 1.6) end, "EpeePetale", { course = true, cadence = 0.9 })
		end,
		pas = function(c, t)
			local n = math.floor((t - 0.1) / 0.58)
			if n >= 0 and n > (c.notes.coup or -1) then
				c.notes.coup = n
				c.frapper("EpeePetale")
			end
			local m = math.floor((t - 0.34) / 0.58)
			if m >= 0 and m > (c.notes.touche or -1) then
				c.notes.touche = m
				c.Effets.eclats(V(0, c.sol(0, 150 + dz) + 6, 151 + dz), Color3.fromHex("#ff9fe0"), 14, 34)
				c.notes.choc, c.notes.force = t, 0.35
			end
		end,
		cam = trajet({ { 0, V(-13, 6, 186) + R, V(0, 12, 146), 48 }, { 2.4, V(-10, 5.5, 182) + R, V(0, 12.5, 146), 48 } }) })
	-- au ras du sol, il arrive
	scene("duel_sol_" .. id, 2.2, { droit = true, expo = 0.9,
		prepare = function(c)
			c.masquer(GENE, -34, 34, 118, 220)
			c.nuit(true) c.passer(6)
			c.notes.boss = c.acteur(id, nil, { route = { V(0, 0, 116), V(0, 0, 200) }, altitude = vol0, allure = 9, vitesse = 1.1 })
			c.joueur(function() return CFrame.new(-2, c.sol(0, 172), 172) end, "EpeePetale", {})
		end,
		pas = function(c, t)
			local n = math.floor(t / 0.75)
			if n > (c.notes.pasLourd or 0) then
				c.notes.pasLourd = n
				c.notes.choc, c.notes.force = t, 0.8
			end
		end,
		cam = function(t, c) local y = c.sol(0, 182) return V(-3.4, y + 1.4, 182.5 - t * 0.6), V(0, y + 17, 130), 62 end })
end
-- la vague contre le fort, sans panneau ni lanterne devant
local function assaut(c)
	c.masquer({ Lanterne = true, LanternePierre = true, Panneau = true }, -36, 36, 50, 130)
	bataille(c)
end
scene("vague_mur", 3, { droit = true, prepare = assaut, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(-30, 25, 98), V(2, 12, 74), 56 }, { 3, V(-24, 22, 95), V(2, 13, 72), 56 } }) })
scene("vague_face", 3, { droit = true, prepare = assaut, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(26, 22, 100), V(-3, 14, 62), 56 }, { 3, V(16, 20, 104), V(-3, 15, 60), 56 } }) })
scene("vague_ciel", 3, { droit = true, prepare = assaut, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(-16, 58, 104), V(0, 12, 72), 54 }, { 3, V(8, 50, 104), V(0, 12, 70), 54 } }) })
scene("vague_tourelle", 2.6, { droit = true, prepare = assaut, chauffe = 1, expo = 0.9, cam = trajet({ { 0, V(34, 21, 74), V(-2, 15, 72), 54 }, { 2.6, V(27, 19, 78), V(-2, 14, 70), 54 } }) })

---------------------------------------------------------------- vrai jeu, sans coupure, avec l'interface (comme quand on joue)
local function derriere(c, t, p, cap, recul, haut)
	-- la caméra suit avec un petit retard, comme une souris qui tourne
	c.notes.cap = if c.notes.cap then c.notes.cap + (cap - c.notes.cap) * 0.06 else cap
	c.notes.cy = if c.notes.cy then c.notes.cy + (p.Y - c.notes.cy) * 0.08 else p.Y
	local dir = V(-math.sin(c.notes.cap), 0, -math.cos(c.notes.cap))
	local oeil = V(p.X, c.notes.cy + 4.5, p.Z)
	return oeil - dir * recul + V(0, haut, 0), oeil + dir * 6, 70
end
-- l'interface suit la scène : l'épée en main, la nuit, le temps qui reste, les insectes encore là
local BARRE = { "EpeePetale", "HachePierre", "PiochePierre" }
local function interface(c, v)
	c.notes.etat = c.notes.etat or require(c.moi.PlayerScripts.MenusBlossom.Etat)
	local E = c.notes.etat
	v.barre, v.choix = BARRE, 1
	if v.insectesTotal and E.v.insectesTotal ~= v.insectesTotal then
		E.changer("insectesTotal", v.insectesTotal) -- avant le reste : le compteur l'affiche
		E.changer("insectes", v.insectes)
	end
	for k, x in v do
		if E.v[k] ~= x then
			E.changer(k, x)
		end
	end
end
local function vivants()
	local d = workspace:FindFirstChild("Insectes")
	return if d then #d:GetChildren() else 0
end
scene("joue_combat", 10, { hud = true, expo = 0.8,
	prepare = function(c)
		c.masquer({ Lanterne = true, Panneau = true }, -30, 30, 60, 135)
		c.nuit(true)
		c.demander("joueur", V(0, 14, 88))
		c.demander("vague", { { "Fourmi", 12 }, { "Araignee", 3 }, { "Coccinelle", 5 } }, 1, 108, 0.8)
		interface(c, { nuit = true, jour = 1, insectes = 44, insectesTotal = 44 })
		c.joueur(function(t)
			local z = 84 + math.min(t, 9) * 4
			local y = c.sol(0, z)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.15 else y
			c.notes.angle = math.pi + math.sin(t * 1.15) * 0.45
			return CFrame.new(math.sin(t * 0.9) * 4, c.notes.y, z) * CFrame.Angles(0, c.notes.angle, 0)
		end, "EpeePetale", { course = true, cadence = 1 })
		task.wait(1.4)
	end, chauffe = 0.6,
	-- il en arrive toujours d'autres
	actions = {
		{ 1.2, function(c) c.serveur("vague", { { "Fourmi", 6 }, { "Scarabee", 2 } }, 1, 118, 0.8) end },
		{ 3.4, function(c) c.serveur("vague", { { "Coccinelle", 4 }, { "Fourmi", 4 } }, 1, 126, 0.8) end },
		{ 5.6, function(c) c.serveur("vague", { { "Araignee", 3 }, { "Fourmi", 5 } }, 1, 134, 0.8) end },
	},
	pas = function(c, t)
		local venus = 20 + (if t >= 1.5 then 8 else 0) + (if t >= 3.7 then 8 else 0) + (if t >= 5.9 then 8 else 0)
		c.notes.reste = math.min(c.notes.reste or 44, 44 - math.max(0, venus - vivants()))
		interface(c, { nuit = true, jour = 1, insectes = c.notes.reste, insectesTotal = 44 })
		local n = math.floor((t - 0.5) / 0.55)
		if n >= 0 and n > (c.notes.coup or -1) then
			c.notes.coup = n
			c.frapper("EpeePetale")
		end
		local m = math.floor((t - 0.72) / 0.55)
		if m >= 0 and m > (c.notes.touche or -1) and c.perso.vrai then
			c.notes.touche = m
			c.serveur("joueur", c.perso.vrai.Position + V(0, 3, 0))
			c.serveur("zone", (c.perso.vrai * CFrame.new(0, 2, -6)).Position, 10, 45)
		end
	end,
	cam = function(t, c)
		local p = if c.perso.vrai then c.perso.vrai.Position else V(0, 14, 84)
		return derriere(c, t, p, (c.notes.angle or math.pi) * 0.5 + math.pi * 0.5, 12, 3)
	end })
do
	local POSES = { { 0.5, "Baliste", -2, 9 }, { 1, "Catapulte", 1, 9 }, { 1.5, "Tournesol", -2, 11 }, { 2, "CristalSakura", 1, 11 } } -- des deux côtés du chemin
	local a = { { 2.2, function(c) c.nuit(true) end }, { 2.4, function(c) c.serveur("nuit", true) end },
		{ 2.4, function(c) c.serveur("vague", { { "Fourmi", 7 }, { "Araignee", 3 } }, 1, 108, 0.5) end },
		{ 4.4, function(c) c.serveur("vague", { { "Fourmi", 6 }, { "Scarabee", 2 }, { "Coccinelle", 2 } }, 1, 122, 0.5) end },
		{ 6.4, function(c) c.serveur("vague", { { "Fourmi", 7 }, { "Araignee", 3 } }, 1, 122, 0.5) end } }
	for _, p in POSES do
		table.insert(a, { p[1], function(c) c.serveur("poser", p[2], p[3], p[4], 2) end })
	end
	table.sort(a, function(x, y) return x[1] < y[1] end)
	scene("joue_tourelles", 11, { hud = true,
		prepare = function(c)
			c.masquer({ LanternePierre = true, Lanterne = true, Panneau = true, Torii = true }, -36, 36, 44, 130)
			c.demander("joueur", V(0, 19, 60))
			c.joueur(function(t)
				local x = math.sin(t * 0.8) * 2
				return CFrame.new(x - 3, c.sol(0, 52), 52) * CFrame.Angles(0, math.pi + math.cos(t * 0.8) * 0.5, 0)
			end, "EpeePetale", { course = true, cadence = 0.8 })
		end,
		actions = a,
		pas = function(c, t)
			game:GetService("Lighting").ExposureCompensation = 0.8 * math.clamp((t - 2.6) / 3, 0, 1)
			local venus = (if t >= 2.8 then 10 else 0) + (if t >= 4.8 then 10 else 0) + (if t >= 6.8 then 10 else 0)
			c.notes.reste = math.min(c.notes.reste or 30, 30 - math.max(0, venus - vivants()))
			interface(c, { nuit = t >= 2.4, jour = 1, reste = math.max(0, math.ceil(2.4 - t)), insectes = c.notes.reste, insectesTotal = 30 })
		end,
		cam = function(t, c)
			local p = if c.perso.vrai then c.perso.vrai.Position else V(0, 16, 46)
			return derriere(c, t, p, math.pi + math.sin(t * 0.6) * 0.08, 15, 12)
		end })
end
scene("joue_compagnon", 9, { hud = true,
	prepare = function(c)
		c.moi:SetAttribute("Style_compagnon", "comp_Kitsune")
		c.demander("joueur", V(0, 5, 200))
		c.joueur(function(t)
			local z = 204 - t * 15
			local y = c.sol(0, z)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.18 else y
			return CFrame.new(math.sin(t * 0.9) * 2.5, c.notes.y, z) * CFrame.Angles(0, -math.cos(t * 0.9) * 0.15, 0)
		end, "EpeePetale", { course = true, cadence = 1.15 })
	end,
	cam = function(t, c)
		local p = if c.perso.vrai then c.perso.vrai.Position else V(0, 4, 204)
		return derriere(c, t, p, math.sin(t * 0.7) * 0.28, 12.5, 3)
	end })

---------------------------------------------------------------- plans de loin, image large et droite (pour « SOON. »)
-- nom, durée, départ, arrivée, point visé, ouverture
local LOIN = {
	{ "carte", 3, V(-40, 235, 330), V(30, 225, 325), V(0, 0, 0), 54 },
	{ "carte2", 3, V(-300, 170, -150), V(-280, 165, -190), V(0, 10, 0), 54 },
	{ "arbre", 3, V(-14, 34, 205), V(8, 36, 185), V(0, 46, 0), 56 },
	{ "chemin", 4, V(0, 24, 206), V(0, 30, 122), V(0, 42, 0), 64 },
	{ "torii", 2, V(-34, 26, 112), V(-22, 24, 104), V(4, 32, 0), 58 },
	{ "pont", 2, V(152, 24, 120), V(138, 23, 113), V(40, 30, 30), 58 },
	{ "etang", 2, V(180, 38, 140), V(164, 36, 130), V(60, 22, 40), 58 },
	{ "ile", 2, V(-104, 34, 142), V(-114, 38, 128), V(-226, 66, 60), 58 },
	{ "cascade", 2, V(-128, 34, 112), V(-138, 36, 100), V(-228, 56, 62), 60 },
	{ "sanctuaire", 2, V(92, 34, 34), V(80, 32, 42), V(18, 32, -30), 56 },
	{ "foret", 2, V(96, 66, 236), V(80, 60, 222), V(-10, 34, 0), 54 },
	{ "derriere", 2, V(70, 64, -215), V(48, 60, -205), V(0, 40, 0), 56 },
	{ "sommet", 2.4, V(-10, 118, 26), V(8, 112, 34), V(0, 6, 230), 64 },
}
for _, p in LOIN do
	scene("loin_" .. p[1], p[2], { droit = true, chauffe = if p[1] == "carte2" then 14 else 4, prepare = function(c) if p[1] == "chemin" then c.masquer({ Panneau = true, Lanterne = true }, -40, 40, 90, 240) end end, cam = trajet({ { 0, p[3], p[5], p[6] }, { p[2], p[4], p[5], p[6] } }) })
end
scene("loin_nuit_tombe", 4.5, { droit = true, cam = trajet({ { 0, V(-40, 70, 240), V(0, 34, 0), 54 }, { 4.5, V(10, 62, 232), V(0, 36, 0), 54 } }),
	actions = { { 0.4, function(c) c.nuit(true) end } },
	pas = function(_, t) game:GetService("Lighting").ExposureCompensation = 0.8 * math.clamp((t - 1) / 2.4, 0, 1) end })
scene("loin_colonne", 3, { droit = true, expo = 0.9, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true }, -60, 60, 50, 250) colonne(c, 185, 11) end,
	cam = trajet({ { 0, V(62, 44, 226), V(0, 8, 140), 54 }, { 3, V(50, 40, 214), V(0, 10, 130), 54 } }) })
scene("loin_base", 3, { droit = true, prepare = function(c) fort(c, 3) end,
	cam = trajet({ { 0, V(-104, 74, 142), V(0, 20, 14), 52 }, { 3, V(-80, 68, 150), V(0, 20, 14), 52 } }) })
do
	local a = {}
	for n, p in TOUT do
		table.insert(a, { 0.2 + (n - 1) * 3 / #TOUT, function(c) c.serveur("poser", p[1], p[2], p[3], p[4]) end })
	end
	scene("loin_construit", 4, { droit = true, actions = a, cam = trajet({ { 0, V(84, 78, 132), V(0, 18, 14), 52 }, { 4, V(58, 72, 140), V(0, 18, 14), 52 } }) })
end
scene("loin_vague_ciel", 3, { droit = true, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250) bataille_loin(c) end, chauffe = 1, expo = 1.1, cam = trajet({ { 0, V(-56, 66, 150), V(0, 14, 82), 54 }, { 3, V(-36, 60, 154), V(0, 14, 82), 54 } }) })
scene("loin_vague_cote", 3, { droit = true, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250) bataille_loin(c) end, chauffe = 1, expo = 1.1, cam = trajet({ { 0, V(112, 46, 128), V(0, 18, 62), 52 }, { 3, V(98, 42, 136), V(0, 18, 62), 52 } }) })
scene("loin_vague_dos", 3, { droit = true, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250) bataille_loin(c) end, chauffe = 1, expo = 1.1, cam = trajet({ { 0, V(-10, 34, 176), V(0, 26, 50), 54 }, { 3, V(6, 32, 168), V(0, 28, 50), 54 } }) })
-- un géant marche vers l'arbre, le joueur minuscule l'attend
for n, b in { { "Shogun", 0 }, { "Colosse", 0 }, { "Ryu", 14 }, { "Reine", 14 }, { "Lucane", 0 }, { "Tisseuse", 0 } } do
	local x = if n % 2 == 0 then -1 else 1
	scene("loin_" .. b[1], 2.6, { droit = true, expo = 1.1,
		prepare = function(c)
			c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250)
			c.masquer(nil, if x > 0 then 7 else -115, if x > 0 then 115 else -7, 108, 225) -- rien entre la caméra et le géant
			c.nuit(true) c.passer(6)
			c.notes.boss = c.acteur(b[1], nil, { route = { V(0, 0, 190), V(0, 0, 70) }, avance = 34, altitude = b[2], allure = 8, vitesse = 1.05 })
			c.joueur(CFrame.new(0, c.sol(0, 108), 108) * FACE, "EpeePetale")
		end,
		cam = trajet({ { 0, V(94 * x, 35, 180), V(0, 24, 128), 54 }, { 2.6, V(82 * x, 32, 188), V(0, 25, 126), 54 } }) })
end
-- le joueur court vers l'arbre, puis se bat, vus de loin
scene("loin_course", 2.6, { droit = true,
	prepare = function(c)
		c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250)
		c.moi:SetAttribute("Style_compagnon", "comp_Kitsune")
		c.joueur(function(t)
			local y = c.sol(0, 180 - t * 20)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.18 else y
			return CFrame.new(0, c.notes.y, 180 - t * 20)
		end, "EpeePetale", { course = true, cadence = 1.25 })
	end,
	cam = trajet({ { 0, V(16, 21, 218), V(0, 10, 120), 56 }, { 2.6, V(11, 23, 174), V(0, 20, 66), 56 } }) })
scene("loin_combat", 5, { droit = true, expo = 1.1,
	prepare = function(c)
		c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250)
		c.masquer(nil, -80, -12, 104, 185)
		c.nuit(true)
		c.demander("joueur", V(0, 14, 92))
		c.demander("vague", { { "Fourmi", 14 }, { "Araignee", 4 }, { "Coccinelle", 6 }, { "Mante", 3 } }, 1, 106, 0.8)
		c.joueur(function(t)
			local z = 92 + t * 3.2
			local y = c.sol(0, z)
			c.notes.y = if c.notes.y then c.notes.y + (y - c.notes.y) * 0.15 else y
			return CFrame.new(math.sin(t * 1.1) * 3, c.notes.y, z) * CFrame.Angles(0, math.pi + math.sin(t * 1.9) * 0.4, 0)
		end, "FauxMante", { course = true, cadence = 0.8 })
		task.wait(1.6)
	end, chauffe = 0.6,
	pas = function(c, t)
		local n = math.floor((t - 0.2) / 0.6)
		if n >= 0 and n > (c.notes.coup or -1) then
			c.notes.coup = n
			c.frapper("FauxMante")
		end
		local m = math.floor((t - 0.46) / 0.6)
		if m >= 0 and m > (c.notes.touche or -1) and c.perso.vrai then
			c.notes.touche = m
			c.serveur("joueur", c.perso.vrai.Position + V(0, 3, 0))
			c.serveur("zone", (c.perso.vrai * CFrame.new(0, 2, -6)).Position, 11, 62)
		end
	end,
	cam = trajet({ { 0, V(-48, 30, 146), V(0, 18, 92), 54 }, { 5, V(-38, 27, 146), V(0, 18, 94), 54 } }) })
scene("loin_cendre", 5, { droit = true, chauffe = 3, prepare = function(c) c.H.vitesseCendre = 5 end,
	cam = trajet({ { 0, V(-90, 100, 236), V(0, 30, 0), 54 }, { 5, V(-50, 90, 230), V(0, 32, 0), 54 } }),
	pas = function(c, t) c.vie(1 - math.clamp((t - 0.4) / 3.8, 0, 1)) end })
scene("loin_renait", 4, { droit = true, chauffe = 3, prepare = function(c) c.H.vitesseCendre = 5 c.vie(0) c.passer(6) end,
	cam = trajet({ { 0, V(60, 60, 220), V(0, 38, 0), 54 }, { 4, V(30, 54, 212), V(0, 40, 0), 54 } }),
	pas = function(c, t) c.vie(math.clamp((t - 0.3) / 2.8, 0, 1)) end })
-- couchée, pour la vidéo verticale : un papillon géant passe devant l'arbre
scene("lent_phalene", 5, { expo = 0.8, prepare = function(c) c.masquer({ Panneau = true, Lanterne = true }, -30, 40, 100, 215) c.nuit(true) c.passer(6) c.notes.a = c.acteur("Phalene", CFrame.new(60, 74, 40), { anim = "Marche", vitesse = 1.1 }) end,
	pas = function(c, t) vol(c, c.notes.a, V(-34, 62, 112), V(32, 69, 100), t, 5) end,
	cam = trajet({ { 0, V(26, 30, 190), V(0, 56, 0), 54 }, { 5, V(18, 30, 166), V(0, 58, 0), 54 } }) })

---------------------------------------------------------------- deuxième série de plans larges
-- la map de nuit ; "lune", "petales" et "pluie" sont les nuits spéciales du jeu
for _, p in {
	{ "nuit_carte", V(30, 225, 325), V(-30, 215, 322), V(0, 0, 0), 54 },
	{ "nuit_arbre", V(10, 36, 200), V(-10, 35, 182), V(0, 46, 0), 56 },
	{ "nuit_pont", V(150, 25, 119), V(136, 24, 112), V(40, 30, 30), 58 },
	{ "nuit_foret", V(-90, 62, 232), V(-74, 58, 220), V(6, 34, 0), 54 },
	{ "nuit_ile", V(-106, 36, 140), V(-116, 40, 126), V(-226, 66, 60), 58 },
	{ "lune", V(-34, 44, 214), V(-20, 42, 200), V(0, 46, 0), 56, "lune" },
	{ "petales", V(54, 52, 216), V(40, 48, 204), V(0, 42, 0), 56, "petales" },
	{ "pluie", V(-60, 58, 220), V(-46, 54, 208), V(0, 38, 0), 56, "pluie" },
} do
	scene("large_" .. p[1], 3, { droit = true, expo = 0.9, chauffe = 3,
		prepare = function(c) c.nuit(true) if p[6] then c.special(p[6]) end c.passer(7) end,
		cam = trajet({ { 0, p[2], p[4], p[5] }, { 3, p[3], p[4], p[5] } }) })
end
-- grands mouvements de jour
scene("large_tour", 6, { droit = true, cam = orbite(V(0, 44, 0), 205, 195, 34, 28, 50, 128, 56, 6) })
scene("large_monte", 5, { droit = true, cam = trajet({ { 0, V(0, 26, 150), V(0, 44, 0), 60 }, { 2.5, V(18, 90, 215), V(0, 34, 0), 57 }, { 5, V(30, 190, 300), V(0, 8, 0), 54 } }) })
scene("large_descend", 5, { droit = true, cam = trajet({ { 0, V(-120, 170, 250), V(0, 10, 0), 54 }, { 2.5, V(-64, 80, 190), V(0, 34, 0), 57 }, { 5, V(-14, 30, 128), V(0, 46, 0), 60 } }) })
scene("large_traverse", 5, { droit = true, cam = trajet({ { 0, V(196, 52, 150), V(70, 24, 50), 58 }, { 5, V(112, 34, 96), V(20, 38, 10), 58 } }) })
-- gameplay de loin
scene("large_base_nuit", 3, { droit = true, prepare = bataille_loin, chauffe = 1, expo = 1.1, cam = trajet({ { 0, V(96, 88, 124), V(0, 14, 46), 52 }, { 3, V(78, 82, 134), V(0, 14, 46), 52 } }) })
scene("large_defile", 5, { droit = true,
	prepare = function(c)
		c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250)
		local r = c.chemin(1)
		for n, id in DEFILE do
			local f = c.Catalogue[id]
			local pas = f.anims.Marche.vitesse
			c.acteur(id, nil, { route = r, avance = 186 - (n - 1) * 8, allure = 14, altitude = if f.vole then 3.2 else 0, cote = (n % 3 - 1) * 4, vitesse = if pas then math.min(3, 14 / pas) else 1 })
		end
	end,
	cam = trajet({ { 0, V(58, 40, 214), V(0, 10, 138), 54 }, { 5, V(44, 36, 200), V(0, 12, 122), 54 } }) })
scene("large_recolte", 3.5, { droit = true,
	prepare = function(c)
		local y = c.sol(-40, 164)
		c.joueur(CFrame.lookAt(V(-40, y, 164), V(-46, y, 162)), "HachePierre")
		c.demander("joueur", V(-40, 3, 164))
	end,
	pas = function(c, t)
		local n = math.floor((t - 0.2) / 0.82)
		if n >= 0 and n > (c.notes.coup or -1) then
			c.notes.coup = n
			c.frapper("HachePierre")
		end
		local m = math.floor((t - 0.6) / 0.82)
		if m >= 0 and m > (c.notes.touche or -1) then
			c.notes.touche = m
			c.serveur("recolter", V(-46, 0, 162), 2)
		end
	end,
	cam = trajet({ { 0, V(-14, 24, 206), V(-44, 9, 160), 54 }, { 3.5, V(-20, 22, 200), V(-44, 10, 160), 54 } }) })
-- quatre géants marchent ensemble vers l'arbre
for n, k in { 1, -1 } do
	scene("large_geants" .. n, 3.5, { droit = true, expo = 1.1,
		prepare = function(c)
			c.masquer({ Panneau = true, Lanterne = true, LanternePierre = true }, -60, 60, 50, 250)
			if k == -1 then c.masquer(nil, 7, 115, 108, 235) else c.masquer(nil, -45, -7, 60, 125) end
			c.nuit(true) c.passer(6)
			for i, b in { { "Shogun", 0, 0, 40 }, { "Colosse", 0, -26, 16 }, { "Lucane", 0, 26, 14 }, { "Ryu", 22, 8, -14 } } do
				c.acteur(b[1], nil, { route = { V(b[3], 0, 200), V(b[3] * 0.6, 0, 60) }, avance = b[4], altitude = b[2], allure = 8, vitesse = 1 + i * 0.03 })
			end
			c.joueur(CFrame.new(0, c.sol(0, 100), 100) * FACE, "EpeePetale")
		end,
		cam = if k == 1 then trajet({ { 0, V(-34, 26, 58), V(0, 24, 150), 60 }, { 3.5, V(-24, 24, 64), V(0, 25, 146), 60 } })
			else trajet({ { 0, V(96, 52, 214), V(0, 22, 126), 56 }, { 3.5, V(82, 46, 218), V(0, 24, 116), 56 } }) })
end

---------------------------------------------------------------- « What 1 developer can create » (vidéo verticale)
-- le code-barres s'arrête à 127 scènes : celles-ci prennent la place de duels abandonnés
local function remplace(nom, nouveau, duree, t)
	for n, s in S do
		if s.nom == nom then
			t.nom, t.duree = nouveau, duree
			S[n] = t
			return
		end
	end
	error("pas de scène " .. nom)
end
local function doux(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- regarde droit vers -Z, plus ou moins vers le ciel
local function regard(pos, hauteur, cote)
	local a, b = math.rad(hauteur), math.rad(cote or 0)
	return pos + V(math.sin(b) * math.cos(a), math.sin(a), -math.cos(b) * math.cos(a)) * 50
end
local PLACE = V(0, 400, -4000) -- loin derrière la map, qui reste dans le dos de la caméra
local function bloc(parent, cf, taille, couleur, matiere)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.Size, p.CFrame, p.Color, p.Material = true, false, taille, cf, Color3.fromHex(couleur), matiere or Enum.Material.WoodPlanks
	p.TopSurface, p.BottomSurface, p.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, parent
	return p
end
local function caisse(parent, cf, l)
	bloc(parent, cf, V(l - 0.5, l - 0.5, l - 0.5), "#7a4526")
	local d, e = l / 2 - 0.3, 0.6
	for _, a in { -d, d } do
		for _, b in { -d, d } do
			bloc(parent, cf * CFrame.new(0, a, b), V(l, e, e), "#4c2815", Enum.Material.Wood)
			bloc(parent, cf * CFrame.new(a, b, 0), V(e, e, l - 0.02), "#4c2815", Enum.Material.Wood)
			bloc(parent, cf * CFrame.new(a, 0, b), V(e - 0.02, l - 0.02, e - 0.02), "#4c2815", Enum.Material.Wood)
		end
	end
	for q = 0, 3 do -- la planche en travers de chaque côté
		bloc(parent, cf * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(0, 0, d + 0.02) * CFrame.Angles(0, 0, math.rad(45)), V((l - 1) * 1.38, e, 0.4), "#5a301a", Enum.Material.Wood)
	end
end
remplace("duel_dos_Colosse", "dev_intro", 6.2, { chauffe = 6,
	prepare = function(c)
		local vieux = workspace:FindFirstChild("PlateauDev")
		if vieux then
			vieux:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = "PlateauDev"
		local s = bloc(m, CFrame.new(PLACE - V(0, 8, 0)), V(2048, 16, 2048), "#5b5b5b", Enum.Material.Plastic)
		local t = Instance.new("Texture")
		t.Texture, t.Face, t.StudsPerTileU, t.StudsPerTileV, t.Transparency, t.Color3 = "rbxassetid://6372755229", Enum.NormalId.Top, 8, 8, 0.8, Color3.new()
		t.Parent = s
		caisse(m, CFrame.new(PLACE + V(-2.9, 2.75, 0)) * CFrame.Angles(0, math.rad(4), 0), 5.5)
		caisse(m, CFrame.new(PLACE + V(2.9, 2.75, -0.3)) * CFrame.Angles(0, math.rad(-5), 0), 5.5)
		caisse(m, CFrame.new(PLACE + V(-0.6, 7.75, 0)) * CFrame.Angles(0, math.rad(9), 0), 4.5)
		m.Parent = workspace
		c.joueur(CFrame.new(PLACE + V(-0.4, 10, 1.7)) * CFrame.Angles(0, math.pi + math.rad(9), 0), nil, { assis = 0.45,
			gestes = function(t)
				-- il balance les jambes et regarde autour de lui, puis lève la tête vers le ciel
				local haut = doux((t - 3.3) / 0.7)
				return {
					Neck = CFrame.Angles(math.sin(t * 2.1) * 0.05 + haut * 0.42, math.sin(t * 1.25) * 0.4 * (1 - haut), 0),
					LeftKnee = CFrame.Angles(math.sin(t * 3.6) * 0.3, 0, 0),
					RightKnee = CFrame.Angles(math.sin(t * 3.6 + 2.6) * 0.3, 0, 0),
				}
			end })
	end,
	cam = function(t)
		local k = math.min(1, t / 4.2)
		local pos = PLACE + V(4.5 - 2.5 * k, 8, 27 - 6 * k)
		local but = PLACE + V(0.4, 9.6 - 0.5 * k, 0)
		local dir = (but - pos).Unit
		local monte = doux((t - 4) / 1.5)
		local h, a = math.deg(math.asin(dir.Y)), math.deg(math.atan2(dir.X, -dir.Z))
		return pos, regard(pos, h + (70 - h) * monte, a * (1 - monte)), 44
	end })
-- le même ciel, puis la caméra redescend sur la map
remplace("duel_face_Colosse", "dev_ciel", 3.6, { chauffe = 5,
	prepare = function(c) c.masquer({ Panneau = true }, -30, 30, 120, 260) end,
	cam = function(t)
		local d, k = doux((t - 0.25) / 1.5), doux(t / 4.4)
		local pos = V(0, 58, 262):Lerp(V(0, 34, 178), k)
		return pos, regard(pos, 70 - 76 * d), 44 + 10 * d
	end })
-- un grand vol : l'étang, le pont, l'arbre, puis l'île qui flotte
remplace("duel_haut_Colosse", "dev_voyage", 9, { chauffe = 5, cam = trajet({
	{ 0, V(196, 40, 150), V(70, 26, 50), 58 }, { 1.85, V(140, 24, 112), V(40, 32, 30), 58 }, { 3.5, V(84, 32, 82), V(0, 44, 0), 60 },
	{ 5.2, V(18, 42, 104), V(-20, 46, 0), 62 }, { 7.4, V(-66, 42, 118), V(-150, 52, 45), 60 }, { 9, V(-128, 38, 106), V(-230, 62, 60), 58 } }) })
-- trois géants par scène, un gros plan chacun : nom, altitude, hauteur visée, recul, hauteur de la caméra, angle
local GROS = {
	{ "duel_coups_Colosse", "dev_boss1", { { "Colosse", 0, 16, 67, 11, -16 }, { "Reine", 10, 18, 64, 13, 18 }, { "Lucane", 0, 11, 58, 10, -18 } } },
	{ "duel_sol_Colosse", "dev_boss2", { { "Phalene", 10, 16, 40, 11, 14 }, { "Ryu", 10, 19, 66, 12, -18 }, { "Shogun", 0, 20, 64, 9, 10 } } },
}
for _, g in GROS do
	local qui = g[3]
	remplace(g[1], g[2], 3.6, { chauffe = 4,
		prepare = function(c)
			c.masquer(nil, -48, 48, 108, 250)
			for n, b in qui do
				c.notes[n] = c.acteur(b[1], CFrame.new(0, if n == 1 then c.sol(0, 140) + b[2] else -70, 140) * FACE, { anim = "Repos" })
			end
		end,
		pas = function(c, t)
			local actif = math.min(3, math.floor(t / 1.2 + 1e-4) + 1)
			for n, b in qui do
				c.notes[n].cf = CFrame.new(0, if n == actif then c.sol(0, 140) + b[2] else -70, 140) * FACE
			end
			if c.notes.actif ~= actif then
				c.notes.actif = actif
				c.notes[actif].jouer(if qui[actif][1] == "Phalene" then "Attaque" else "Attaque2", 1, "Repos")
			end
		end,
		cam = function(t, c)
			local n = math.min(3, math.floor(t / 1.2 + 1e-4) + 1)
			local b, k = qui[n], t / 1.2 - (n - 1)
			local y = c.sol(0, 140)
			local a, r = math.rad(b[6] * (1 - 0.7 * k)), b[4] - 5 * k
			return V(math.sin(a) * r, y + b[5], 140 + math.cos(a) * r), V(0, y + b[3], 140), 52
		end })
end

return S
