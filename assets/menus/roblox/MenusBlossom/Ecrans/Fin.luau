--!strict
-- Victoire : le soleil se lève derrière l'arbre. Défaite : la cendre avance jusqu'à lui.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Dessins = require(M.Dessins)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Scene = require(M.Scene)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any, gagne: any)
	local vl, vh = menus.vl, menus.vh
	local cadre = UI.cadre(parent, 0, 0, vl, vh)
	local monde = UI.cadre(cadre, 0, 0, vl, vh, nil, 1)
	local scene = Scene(monde, vl, vh)
	scene.heure(1)
	local debut = if gagne then 1.6 else 4.2

	Anim.boucle(monde, function(t)
		if gagne then
			local f = math.clamp((t - 0.6) / 2.2, 0, 1)
			scene.heure(1 - Anim.doux(f))
			scene.aube(Anim.doux(f))
			return f >= 1
		end
		local f = math.clamp((t - 0.9) / 3.3, 0, 1)
		scene.mort(f)
		return f >= 1
	end)
	if gagne then
		local rayons = UI.imageC(scene.fond, "rayons_0", scene.milieu, 90, 3, 3)
		rayons.ImageTransparency = 1
		Anim.boucle(rayons, function(t)
			Dessins.poser(rayons, "rayons_" .. math.floor(t * 2.5) % 2)
			rayons.ImageTransparency = 1 - math.clamp((t - 1.4) / 0.8, 0, 1) * 0.75
			return false
		end)
		for i = 0, 6 do
			Anim.apres(cadre, 1.8 + i * 0.35, function()
				Particules.eclat(cadre, vl * (0.15 + 0.7 * ((i * 3) % 7) / 6), vh * (0.25 + (i % 3) * 0.1), 24, "petale", 20)
			end)
		end
	elseif Etat.v.reglages.secousses then
		Anim.apres(cadre, 0.8, function()
			Anim.secouer(monde, 4, 1.2)
		end)
		Anim.apres(cadre, 4, function()
			Anim.secouer(monde, 7, 0.6)
		end)
	end

	-- le titre, lettre par lettre
	local b = Etat.v.bilan
	local record = b.record -- mode sans fin
	local mot = if record then `NUIT {Etat.v.bilan.nuits + 1}` elseif gagne then "VICTOIRE" else "DÉFAITE"
	local total, lettres = 0, {}
	for _, code in utf8.codes(mot) do
		if code == 32 then
			total += 20
			table.insert(lettres, { nom = "", l = 22, h = 0 })
			continue
		end
		local nom = "titre_" .. utf8.char(code)
		local l, h = Dessins.taille(nom)
		table.insert(lettres, { nom = nom, l = l * 2, h = h * 2 })
		total += l * 2 - 2
	end
	local x = (vl - total) / 2
	if record then
		local n = Etat.v.bilan.nuits
		local t = UI.texte(cadre, if n > record then "NOUVEAU RECORD !" else `Ton record : {record} nuits tenues`, vl / 2, 84, if n > record then C.or_ else C.blanc, if n > record then 16 else 8, "milieu", 14)
		Anim.surgir(t.cadre, debut + 0.9)
		if n > record then
			for i = 0, 5 do
				Anim.apres(cadre, debut + 1 + i * 0.3, function()
					Particules.eclat(cadre, vl * (0.25 + 0.5 * ((i * 3) % 6) / 5), 80, 22, "petale", 30)
				end)
			end
		end
	end
	local ouverte = if b.debloque then Donnees.modes[b.debloque] else nil
	if ouverte then
		-- la victoire ouvre la difficulté suivante
		local sansFin = ouverte.id == "sansFin"
		local bande = UI.cadre(cadre, vl / 2 - 165, 76, 330, 40, C.nuit, 13)
		bande.BackgroundTransparency = 0.15
		Anim.surgir(bande, debut + 1)
		UI.texte(bande, if sansFin then "TU AS TOUT GAGNÉ !" else `DIFFICULTÉ {ouverte.nom}`, 165, 4, C.or_, 16, "milieu", 14)
		UI.texte(bande, if sansFin then "Il te reste les nuits sans fin" else `Débloquée ! {string.lower(ouverte.nuits)}, d'autres insectes`, 165, 25, C.blanc, 8, "milieu", 14)
		for i = 0, 4 do
			Anim.apres(cadre, debut + 1.1 + i * 0.3, function()
				Particules.eclat(cadre, vl * (0.25 + 0.5 * ((i * 3) % 5) / 4), 84, 22, "petale", 30)
			end)
		end
	end
	for i, k in lettres do
		if k.nom == "" then
			x += k.l - 2
			continue
		end
		local cx, cy = x + k.l / 2, 62 - k.h / 2
		local im = UI.imageC(cadre, k.nom, cx, -50, 10 + i, 2)
		if not gagne then
			im.ImageColor3 = Color3.fromHex("#c8b8d0")
		end
		local pose = false
		Anim.vers(im, 0.6, { Position = UDim2.fromOffset(cx, cy) }, Anim.rebond, debut + i * 0.08, function()
			pose = true
			Particules.eclat(cadre, cx, cy + k.h / 2, 7, if gagne then "petale" else "cendre", k.l)
		end)
		Anim.boucle(im, function(t)
			if pose then
				im.Position = UDim2.fromOffset(cx, cy + math.sin(t * 2.4 - i * 0.5) * (if gagne then 3 else 1))
			end
			return false
		end)
		x += k.l - 2
	end

	-- bilan de la partie
	local infos = {
		{ "ic_couronne", "Nuits", b.nuits }, { "ic_insecte", "Insectes", b.insectes },
		{ "ic_mur", "Construits", b.construits }, { "obj_bois", "Récoltes", b.recoltes },
		{ "piece", "Pièces", b.pieces or 0 },
	} :: { { any } }
	for i, s in infos do
		local bx = vl / 2 + (i - 3) * 92
		local boite = UI.cadre(cadre, bx, vh + 40, 88, 46, nil, 12)
		boite.AnchorPoint = Vector2.new(0.5, 0.5)
		UI.encart(boite, 0, 0, 88, 46, 1)
		if s[1] == "piece" then
			UI.piece(boite, 44, 2, 6)
		else
			UI.imageC(boite, s[1], 44, 1, 6)
		end
		UI.texte(boite, s[2], 44, 13, C.mauve, 8, "milieu", 6)
		local n = UI.texte(boite, (if s[1] == "piece" then "+0" else "0"), 44, 25, C.or_, 16, "milieu", 6)
		local delai = debut + 0.9 + i * 0.15
		Anim.vers(boite, 0.5, { Position = UDim2.fromOffset(bx, vh * 0.62) }, Anim.elan, delai)
		Anim.boucle(boite, function(t)
			local f = math.clamp((t - delai - 0.4) / 0.9, 0, 1)
			n.poser((if s[1] == "piece" then "+" else "") .. math.floor(s[3] * Anim.sortie(f) + 0.5))
			if f >= 1 then
				Anim.pulser(boite, 0.12)
				return true
			end
			return false
		end)
	end
	local y = vh - 46
	local ba = UI.bouton(cadre, "REJOUER", vl / 2 - 144, vh + 20, 134, 24, function()
		Api.actions.Rejouer:emettre()
	end, { style = "rose", icone = "ic_tourner", reflet = true, z = 13 })
	UI.foyer = ba.cadre
	local bb = UI.bouton(cadre, "LOBBY", vl / 2 + 10, vh + 20, 134, 24, function()
		Api.actions.RetourLobby:emettre()
		menus.titre()
	end, { style = "violet", icone = "ic_porte", z = 13 })
	Anim.vers(ba.cadre, 0.5, { Position = UDim2.fromOffset(vl / 2 - 144, y) }, Anim.elan, debut + 2)
	Anim.vers(bb.cadre, 0.5, { Position = UDim2.fromOffset(vl / 2 + 10, y) }, Anim.elan, debut + 2.1)
end
