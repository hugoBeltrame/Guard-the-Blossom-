--!strict
-- Les deux pages de box de la boutique (skins, compagnons) : une box en 3D par carte, ses chances exactes, et son prix.
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Skins = require(M.Skins)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

-- Un modèle dans une case ; la couleur du fond dit la rareté
local function case(parent: Frame, x: number, y: number, l: number, h: number, rang: number): Frame
	local carte = UI.cadre(parent, x, y, l, h, nil, 2)
	UI.encart(carte, 0, 0, l, h, 1)
	UI.cadre(carte, 2, 2, l - 4, 2, hex(Skins.rangs[rang].couleur), 5)
	return carte
end

local function pied(page: Frame, menus: any, texte: string, retour: () -> ())
	for i, l in UI.couper(texte, 280, UI.SERRE) do
		UI.texte(page, l, 6, 137 + i * 8, C.rosePale, UI.SERRE, "gauche", 6)
	end
	UI.foyer = UI.bouton(page, "RETOUR", 292, 142, 100, if menus.tactile then 19 else 17, retour, { style = "violet", z = 6, petales = false }).cadre
end

-- Les seize armes d'un skin, en vrai
local function armes(page: Frame, menus: any, theme: string, chance: number, retour: () -> ())
	page:ClearAllChildren()
	local t: any = Skins.lot(theme)
	UI.texte(page, string.upper("Skin " .. t.nom), 200, 2, hex(Skins.rangs[t.rang].couleur), 8, "milieu", 6)
	for i, a in Skins.armes do
		local carte = case(page, (i - 1) % 8 * 50.3, 14 + (i - 1) // 8 * 62, 48, 60, t.rang)
		local vue = UI.cadre(carte, 2, 5, 44, 42, nil, 5)
		-- une arme par image : les seize d'un coup feraient saccader l'ouverture
		Anim.apres(vue, 0.03 * i, function()
			Api.modele3d(vue, a.id, { theme = theme, zoom = 1.1 })
		end)
		UI.texte(carte, a.nom, 24, 50, C.blanc, 6, "milieu", 6)
		Anim.surgir(carte, 0.015 * i)
	end
	pied(page, menus, `Chaque arme a la même chance : {Skins.pourcent(chance / #Skins.armes)}.`, retour)
end

-- Tout ce que la box peut donner, en 3D, avant de l'acheter : chaque chance est écrite, leur somme fait 100 %
local function details(page: Frame, menus: any, box: Skins.Box, retour: () -> ())
	page:ClearAllChildren()
	UI.texte(page, box.nom, 200, 2, C.or_, 8, "milieu", 6)
	local n = #box.chances
	local colonnes = if n > 6 then 4 elseif n > 3 then 3 else n
	local rangees = math.ceil(n / colonnes)
	local l, h = (400 - (colonnes - 1) * 4) / colonnes, (126 - (rangees - 1) * 3) / rangees
	-- à côté du modèle s'il y a la place, sinon dessous
	local cote = colonnes < 4
	for i, c in box.chances do
		local t: any = Skins.lot(c[1])
		local rang = Skins.rangs[t.rang]
		local carte = case(page, (i - 1) % colonnes * (l + 4), 14 + (i - 1) // colonnes * (h + 3), l, h, t.rang)
		local x, y = if cote then l * 0.44 else 6, if cote then h / 2 - 23 else h - 22
		local vue = UI.cadre(carte, 2, 5, if cote then x - 5 else l - 4, if cote then h - 8 else h - 28, nil, 5)
		UI.texte(carte, t.nom, x, y, hex(rang.couleur), if #t.nom > 9 then UI.SERRE else 8, "gauche", 6)
		local griffe = if box.compagnons then `Griffe {t.griffe}` else nil
		if cote then
			UI.texte(carte, c[2] .. " %", x, y + 12, C.blanc, 8, "gauche", 6)
			if griffe then
				UI.texte(carte, griffe, x, y + 25, C.rosePale, 6, "gauche", 6)
				UI.piece(carte, x + 4, y + 40, 6)
				UI.texte(carte, `+{rang.double}`, x + 11, y + 37, C.or_, UI.SERRE, "gauche", 6)
			else
				UI.piece(carte, l - 34, y + 16, 6)
				UI.texte(carte, `+{rang.double}`, l - 27, y + 13, C.or_, UI.SERRE, "gauche", 6)
			end
		else
			UI.texte(carte, c[2] .. " %", l - 6, 7, C.blanc, 8, "droite", 7)
			UI.texte(carte, griffe or "", x, y + 12, C.rosePale, UI.SERRE, "gauche", 6)
			UI.piece(carte, l - 32, y + 15, 6)
			UI.texte(carte, `+{rang.double}`, l - 25, y + 12, C.or_, UI.SERRE, "gauche", 6)
		end
		if box.compagnons then
			Api.modele3d(vue, t.modele, { anim = "Repos", face = -26, zoom = 1.3, plan = page })
		else
			-- les armes défilent ; le bouton les montre toutes
			local k = i * 3
			local function suivante()
				vue:ClearAllChildren()
				local place = UI.cadre(vue, 0, 0, vue.Size.X.Offset, vue.Size.Y.Offset)
				Api.modele3d(place, Skins.armes[k % #Skins.armes + 1].id, { theme = c[1], tourne = 0.12, plan = page })
				k += 1
				Anim.apres(place, #box.chances * 0.5, suivante)
			end
			-- chacune son tour : jamais deux armes neuves dans la même image
			Anim.apres(vue, 0.05 + (i - 1) * 0.5, suivante)
			UI.bouton(carte, "VOIR TOUT", x, y + 28, l - x - 6, if menus.tactile then 17 else 15, function()
				armes(page, menus, c[1], c[2], function()
					details(page, menus, box, retour)
				end)
			end, { style = "violet", z = 6, petales = false, taille = 6 })
		end
		Anim.surgir(carte, 0.03 * i)
	end
	pied(page, menus, if box.compagnons
		then "Il va chercher le butin et griffe les insectes. Déjà à toi ? Tu reçois les pièces."
		else "L'arme est tirée au hasard parmi les seize. Déjà à toi ? Tu reçois les pièces.", retour)
end

-- Remplit la page. Renvoie de quoi la mettre à jour.
local function boites(page: Frame, menus: any, compagnons: boolean): () -> ()
	page:ClearAllChildren()
	local cartes: { () -> () } = {}
	local liste = {}
	for _, b in Skins.box do
		-- une box payante interdite dans ce pays n'est pas montrée
		if (b.compagnons == true) == compagnons and (b.prix or Etat.v.robux[b.robux :: string]) then
			table.insert(liste, b)
		end
	end
	local pas = if #liste < 3 then 164 else 101
	local L = pas - 4
	local m = L // 2
	local x0 = (400 - #liste * pas + pas - L) / 2
	for i, b in liste do
		local rang = 1
		for _, c in b.chances do
			rang = math.max(rang, Skins.lot(c[1]).rang)
		end
		local carte = UI.cadre(page, x0 + (i - 1) * pas, 0, L, 160, nil, 2)
		UI.encart(carte, 0, 0, L, 160, 1)
		UI.cadre(carte, 2, 2, L - 4, 76, hex(if b.prix then "#2d1e55" else "#4a2470"), 5)
		local vue = UI.cadre(carte, 2, 2, L - 4, 76, nil, 6)
		Api.modele3d(vue, b.id, { anim = "Repos", plan = page })
		UI.texte(carte, string.sub(b.nom, 5), m, 83, C.blanc, 8, "milieu", 6)
		UI.texte(carte, b.texte, m, 94, hex(Skins.rangs[rang].couleur), 6, "milieu", 6)
		local h = if menus.tactile then 18 else 15
		UI.bouton(carte, "DÉTAILS", 6, 121 - h, L - 12, h, function()
			details(page, menus, b, function()
				boites(page, menus, compagnons)
			end)
		end, { style = "violet", z = 6, petales = false })
		local acheter = UI.bouton(carte, "0", 6, 127, L - 12, 24, function()
			if b.prix then
				Api.actions.OuvrirBox:emettre(b.id)
			else
				Api.actions.AcheterRobux:emettre(b.robux)
			end
		end, { style = if b.prix then "rose" else "or_", z = 6 })
		if b.prix then
			UI.piece(acheter.corps, m - 28, 12, 8)
			acheter.texte(tostring(b.prix))
			table.insert(cartes, function()
				acheter.actif(Etat.v.pieces >= (b.prix :: number))
			end)
		else
			local prix = Etat.v.robux[b.robux :: string]
			acheter.actif(prix > 0)
			acheter.texte(if prix > 0 then tostring(prix) else "BIENTÔT")
			if prix > 0 then
				UI.robux(acheter.corps, m - 6 + #tostring(prix) * 4 + 9, 12, 11, 8)
			end
		end
		if i == 1 then
			UI.foyer = acheter.cadre
		end
		Anim.surgir(carte, 0.05 * i)
	end
	local function actualiser()
		for _, f in cartes do
			f()
		end
	end
	actualiser()
	return actualiser
end

return boites
