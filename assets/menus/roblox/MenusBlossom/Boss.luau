--!strict
--[[
L'arrivée d'un boss : une bande déchirée en travers de l'écran, son nom en lettres géantes et le vrai
modèle en 3D qui en sort. On voit le jeu derrière et rien ne bloque les commandes.
`phase` : la version courte, quand il se transforme. Renvoie la durée en secondes.
]]
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Chefs = require(M.Chefs)
local Dessins = require(M.Dessins)
local Etat = require(M.Etat)
local Lettres = require(M.Lettres)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

local PAS = 6 -- la bande est faite de tranches verticales : c'est ce qui la penche et la déchire
local PENTE = -0.13

type Tranche = { x: number, y: number, blanc: Frame, ombre: Frame, fond: Frame, image: ImageLabel, haut: number, dents: number }

return function(parent: Instance, vl: number, vh: number, id: string, phase: boolean?): number
	local chef = Chefs[id] or Chefs.Phalene
	local DUREE = if phase then 1.9 else 3.7
	local FIN = DUREE - 0.35
	local boite = UI.cadre(parent, 0, 0, vl, vh, nil, 60)
	boite.Name = "Boss"
	local k = vh / 270 -- les téléphones ont un écran plus bas
	local H = (if phase then 46 else 104) * k
	local yc = vh * (if phase then 0.36 else 0.56)

	------------------------------------------------------------ la bande
	local bande = UI.cadre(boite, 0, 0, vl, vh, nil, 1)
	local tranches: { Tranche } = {}
	local hasard = Random.new(#id * 7 + 3)
	local n = 0
	for x = -PAS, vl + PAS, PAS do
		n += 1
		-- la bande s'ouvre vers la droite, comme un éventail
		local haut = H * (0.86 + 0.3 * x / vl)
		local y = yc + (x - vl / 2) * PENTE
		local dents = (if n % 2 == 0 then 9 else 5) + hasard:NextNumber(0, 5)
		local ombre = UI.cadre(bande, x, y, PAS, 0, C.encre, 1)
		ombre.BackgroundTransparency = 0.45
		local blanc = UI.cadre(bande, x, y, PAS, 0, C.blanc, 2)
		local fond = UI.cadre(bande, x, y, PAS, 0, chef.sombre:Lerp(chef.vif, 0.25 + 0.35 * x / vl), 3)
		local image = UI.image(bande, "rayons_0", x, y, 4)
		image.ImageColor3 = chef.vif:Lerp(C.or_, 0.35)
		image.ImageTransparency = 0.35
		for _, f in { ombre, blanc, fond, image } :: { GuiObject } do
			f.AnchorPoint = Vector2.new(0, 0.5)
		end
		table.insert(tranches, { x = x, y = y, blanc = blanc, ombre = ombre, fond = fond, image = image, haut = haut, dents = dents })
	end
	local centre = { x = vl * 0.68, y = yc - vl * 0.18 * 0.13 }
	local dessin = -1
	Anim.boucle(bande, function(t)
		local d = math.floor(t * 5) % 2
		local ouvre, ferme = t < 0.65, t > FIN
		if not ouvre and not ferme and d == dessin then
			return false
		end
		dessin = d
		for _, s in tranches do
			local a = Anim.elan(math.clamp((t - s.x / vl * 0.22) / 0.3, 0, 1))
			if ferme then
				a = 1 - Anim.entree(math.clamp((t - FIN - s.x / vl * 0.1) / 0.24, 0, 1))
			end
			local h = math.max(0, math.floor(s.haut * a + 0.5))
			local bord = if h > 0 then s.dents * math.min(1, a) else 0
			s.fond.Size = UDim2.fromOffset(PAS, h)
			s.blanc.Size = UDim2.fromOffset(PAS, h + 2 * bord)
			s.ombre.Size = UDim2.fromOffset(PAS, h + 2 * bord)
			s.ombre.Position = UDim2.fromOffset(s.x, s.y + 7)
			-- chaque tranche montre son morceau du même dessin de rayons
			local e = 3
			local px, py = 120 + (s.x - centre.x) / e, 120 + (s.y - h / 2 - centre.y) / e
			local ok = h > 0 and px >= 0 and px + PAS / e <= 240
			s.image.Visible = ok
			if ok then
				local y0 = math.max(0, py)
				Dessins.morceau(s.image, "rayons_" .. d, px, y0, PAS / e, math.clamp(h / e, 1, 240 - y0))
				s.image.Size = UDim2.fromOffset(PAS, h)
			end
		end
		return false
	end)

	------------------------------------------------------------ des éclaboussures à ses couleurs
	local function eclabousser(x: number, y: number, combien: number, loin: number)
		for i = 1, combien do
			local a, r = hasard:NextNumber(0, 6.28), hasard:NextNumber(0.35, 1) * loin
			local c = hasard:NextInteger(3, 11) * k
			local f = UI.cadre(boite, x, y, c, c, if i % 3 == 0 then chef.clair else chef.vif, 3)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			Anim.vers(f, 0.4, { Position = UDim2.fromOffset(x + math.cos(a) * r * 1.5, y + math.sin(a) * r * 0.7) }, Anim.sortie, 0.3)
			Anim.vers(f, 0.3, { Size = UDim2.fromOffset(0, 0) }, Anim.entree, FIN - 0.3 + i * 0.01)
		end
	end

	------------------------------------------------------------ le boss, en vrai
	if not phase then
		local cote = math.min(vh * 1.18, vl * 0.62)
		local x, y = vl * chef.x, yc - vl * 0.23 * 0.13 - 16 * k - chef.y * vh
		local cadre = UI.cadre(boite, vl + cote, y + 30, cote, cote, nil, 5)
		cadre.AnchorPoint = Vector2.new(0.5, 0.5)
		local modele = Api.modele3d(cadre, id, { anim = "Repos", face = -26, zoom = chef.zoom, contours = if vh * 1.9 > vl then 8 else 4 })
		Anim.vers(cadre, 0.4, { Position = UDim2.fromOffset(x, y) }, Anim.elan, 0.18)
		Anim.apres(boite, 0.5, function()
			modele.jouer("Attaque", "Repos")
		end)
		Anim.apres(boite, FIN - 0.05, function()
			Anim.vers(cadre, 0.3, { Position = UDim2.fromOffset(vl + cote, y + 20) }, Anim.entree)
		end)
		eclabousser(x, y + 20 * k, 16, 120 * k)
	end

	------------------------------------------------------------ son nom
	local bas = if phase then "PHASE 2" else chef.bas
	local large = vl * (if phase then 0.3 else 0.57)
	local p = math.floor(math.min(large / Lettres.largeur(bas), (if phase then 5 else 8) * k) * 2) / 2
	local lb, hb = Lettres.largeur(bas) * p, 7 * p
	local nom = UI.cadre(boite, if phase then vl / 2 else vl * 0.05 + lb / 2, yc + (if phase then 0 else 22 * k), lb, hb, nil, 8)
	nom.AnchorPoint = Vector2.new(0.5, 0.5)
	nom.Rotation = if phase then -5 else -7
	eclabousser(nom.Position.X.Offset, nom.Position.Y.Offset, if phase then 14 else 12, 90 * k)
	local debut = 0.28
	if not phase then
		local q = math.max(2, math.floor(p * 0.45 * 2) / 2)
		for i, c in Lettres.ecrire(nom, chef.haut, 0, -7 * q - 17 * k, q, C.blanc, chef.clair, 3) do
			for _, f in c do
				Anim.surgir(f, 0.2 + i * 0.025, 0.25)
			end
		end
	end
	local lettres = Lettres.ecrire(nom, bas, 0, 0, p, chef.clair, chef.vif, 2)
	for i, c in lettres do
		-- chaque lettre tombe de très haut et s'écrase sur la bande
		for _, f in c do
			local s = Instance.new("UIScale")
			s.Scale = 0
			s.Parent = f
			Anim.apres(boite, debut + i * 0.05, function()
				s.Scale = 1.9
				Anim.vers(s, 0.2, { Scale = 1 }, Anim.entree)
			end)
			if phase then
				Anim.apres(boite, FIN - 0.05, function()
					Anim.vers(s, 0.2, { Scale = 0 }, Anim.entree)
				end)
			end
		end
	end
	local pose = debut + 0.22 + #lettres * 0.05
	Anim.vers(nom, 0.28, { Position = UDim2.fromOffset(if phase then vl / 2 else -lb, nom.Position.Y.Offset + (if phase then 0 else 30)) }, Anim.entree, FIN - 0.05)

	------------------------------------------------------------ le ruban
	local sous = if phase then `{chef.haut} {chef.bas}` else chef.sous
	local lr = (utf8.len(sous) or 0) * 8 + 22
	local ruban = UI.cadre(boite, if phase then vl / 2 + 20 else vl * 0.05 + lr / 2 + 14, yc + (if phase then hb / 2 + 13 * k else 22 * k + hb / 2 + 15 * k), lr, 16, nil, 9)
	ruban.AnchorPoint = Vector2.new(0.5, 0.5)
	ruban.Rotation = -7
	UI.cadre(ruban, -2, -2, lr + 4, 20, C.blanc, 1)
	UI.cadre(ruban, 0, 0, lr, 16, chef.sombre:Lerp(C.encre, 0.25), 2)
	UI.cadre(ruban, 0, 0, lr, 2, chef.vif, 3)
	UI.texte(ruban, sous, lr / 2, 5, C.blanc, 8, "milieu", 4)
	Anim.surgir(ruban, pose, 0.25)
	Anim.vers(ruban, 0.28, { Position = UDim2.fromOffset(if phase then vl / 2 + 20 else -lr, ruban.Position.Y.Offset + (if phase then -8 else 30)) }, Anim.entree, FIN)
	Anim.apres(boite, FIN + 0.12, function()
		ruban.Visible = not phase
	end)

	------------------------------------------------------------ le choc
	UI.son(if phase then "phase" else "boss")
	Anim.apres(boite, pose, function()
		if Etat.v.reglages.secousses then
			Anim.secouer(boite, if phase then 3 else 6, 0.4)
		end
		Particules.eclat(boite, nom.Position.X.Offset, nom.Position.Y.Offset, 26, "braise", 130 * k, 10)
	end)
	Anim.apres(boite, DUREE, function()
		boite:Destroy()
	end)
	return DUREE
end
