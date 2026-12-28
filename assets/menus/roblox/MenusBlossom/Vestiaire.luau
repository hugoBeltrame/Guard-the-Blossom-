--!strict
-- La page « mes skins » : on choisit une arme, et on voit ses dix skins en 3D. Ceux qu'on n'a pas restent dans l'ombre.
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Skins = require(M.Skins)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

-- Remplit la page. Renvoie de quoi la mettre à jour.
return function(page: Frame, menus: any): () -> ()
	page:ClearAllChildren()
	local grille = UI.cadre(page, 0, 0, 400, 164, nil, 2)
	local titre = UI.texte(page, "", 200, 5, C.blanc, 8, "milieu", 4)
	local cartes: { () -> () } = {}

	local function montrer()
		local arme = Etat.v.armeSkin
		grille:ClearAllChildren()
		table.clear(cartes)
		for i, t in Skins.themes do
			local id = Skins.id(t.id, arme)
			local rang = Skins.rangs[t.rang]
			local carte = UI.cadre(grille, (i - 1) % 5 * 80 + 1, 21 + (i - 1) // 5 * 72, 78, 70, nil, 2)
			UI.encart(carte, 0, 0, 78, 70, 1)
			-- doré autour de celui qu'on porte
			local tour = UI.cadre(carte, 0, 0, 78, 70, nil, 9)
			for _, r in { { 1, 0, 76, 2 }, { 1, 68, 76, 2 }, { 0, 1, 2, 68 }, { 76, 1, 2, 68 } } do
				UI.cadre(tour, r[1], r[2], r[3], r[4], C.or_)
			end
			UI.texte(carte, t.nom, 39, 40, hex(rang.couleur), if #t.nom > 10 then UI.SERRE else 6, "milieu", 6)
			local h = if menus.tactile then 16 else 14
			local b = UI.bouton(carte, "À TROUVER", 5, 66 - h - 2, 68, h, function()
				Api.actions.Skin:emettre(t.id, arme)
			end, { style = "vert", z = 6, petales = false, taille = if Etat.v.styles[id] then 8 else 6 })
			local place = UI.cadre(carte, 4, 4, 70, 34, nil, 5)
			local vue: { tourner: (number?) -> () }? = nil
			Anim.apres(place, 0.03 * i, function()
				local v = Api.modele3d(place, arme, { theme = t.id, ombre = not Etat.v.styles[id] })
				v.tourner(if Etat.v.porte["skin_" .. arme] == t.id then 0.2 else nil)
				vue = v
			end)
			table.insert(cartes, function()
				local a, porte = Etat.v.styles[id] == true, Etat.v.porte["skin_" .. arme] == t.id
				tour.Visible = porte
				if vue then
					vue.tourner(if porte then 0.2 else nil)
				end
				b.actif(a)
				if a then
					b.texte(if porte then "ENLEVER" else "PORTER")
					b.style(if porte then "violet" else "vert")
				end
			end)
			Anim.surgir(carte, 0.02 * i)
		end
	end
	local function actualiser()
		local n = 0
		for _, t in Skins.themes do
			if Etat.v.styles[Skins.id(t.id, Etat.v.armeSkin)] then
				n += 1
			end
		end
		titre.poser(`{string.upper(Skins.arme[Etat.v.armeSkin])}  {n}/{#Skins.themes}`)
		for _, f in cartes do
			f()
		end
	end
	local function changer(d: number)
		local i = 1
		for k, a in Skins.armes do
			if a.id == Etat.v.armeSkin then
				i = k
			end
		end
		Etat.v.armeSkin = Skins.armes[(i - 1 + d) % #Skins.armes + 1].id
		montrer()
		actualiser()
	end
	UI.bouton(page, "", 90, 0, 40, 15, function()
		changer(-1)
	end, { style = "rose", icone = "ic_flecheg", z = 5, petales = false })
	UI.foyer = UI.bouton(page, "", 270, 0, 40, 15, function()
		changer(1)
	end, { style = "rose", icone = "ic_fleche", z = 5, petales = false }).cadre
	montrer()
	actualiser()
	return actualiser
end
