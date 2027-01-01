--!strict
-- La boutique : box de skins et de compagnons, fleurs, et articles en Robux. Ce qu'on a gagné est dans l'inventaire.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Boites = require(M.Boites)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Premium = require(M.Premium)
local Skins = require(M.Skins)
local Styles = require(M.Styles)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C

local ONGLETS = {
	{ id = "box", nom = "BOX DE SKINS", l = 104 }, { id = "animaux", nom = "BOX ANIMAUX", l = 104 }, { id = "fleur", nom = "FLEURS", l = 72 }, { id = "premium", nom = "ROBUX", l = 72 },
}

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 420, 222, "BOUTIQUE")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	UI.piece(c, 22, 19, 4)
	local solde = UI.texte(c, "", 30, 15, C.or_, 8)
	local page = UI.cadre(c, 10, 53, 400, 164, nil, 3)
	local onglets: { [string]: UI.Bouton } = {}
	local cartes: { () -> () } = {}

	local montrer: (string) -> ()
	function montrer(famille: string)
		Etat.v.familleStyle = famille
		for id, b in onglets do
			b.style(if id == famille then "or_" else "violet")
		end
		table.clear(cartes)
		if famille ~= "fleur" then
			cartes[1] = if famille == "premium" then Premium(page, menus) else Boites(page, menus, famille == "animaux")
			return
		end
		local colonnes, l, haut = 4, 97, 160
		page:ClearAllChildren()
		local i = 0
		for _, s in Styles.liste do
			if s.famille == famille then
				local carte = UI.cadre(page, (i % colonnes) * (400 + 3) / colonnes, (i // colonnes) * (haut + 2.5), l, haut, nil, 2)
				i += 1
				UI.encart(carte, 0, 0, l, haut, 1)
				-- doré autour de ce qu'on porte
				local tour = UI.cadre(carte, 0, 0, l, haut, nil, 7)
				for _, r in { { 1, 0, l - 2, 2 }, { 1, haut - 2, l - 2, 2 }, { 0, 1, 2, haut - 2 }, { l - 2, 1, 2, haut - 2 } } do
					UI.cadre(tour, r[1], r[2], r[3], r[4], C.or_)
				end
				-- la même grande fleur que dans la partie, avec ses couleurs, grande ouverte
				local o = Skins.objet(s.id) :: Skins.Objet
				local fond = UI.cadre(carte, 2, 2, l - 4, 114, nil, 4)
				Vignette.decor(fond, l - 4, 114, o.rang)
				UI.imageC(fond, "halo", (l - 4) / 2, 57, 2, 1.5)
				local place = UI.cadre(carte, 4, 8, l - 8, 102, nil, 5)
				Anim.apres(place, 0.12 * i, function()
					Vignette.modele(place, page, o)
				end)
				local h = if menus.tactile then 17 else 15
				UI.texte(carte, s.nom, l / 2, 122, C.blanc, 6, "milieu", 6)
				local b = UI.bouton(carte, "0", 6, haut - h - 8, l - 12, h, function()
					Api.actions.Style:emettre(s.id)
				end, { style = "rose", z = 6, petales = false })
				local piece = UI.piece(b.corps, 13, h / 2, 8)
				local avant = Etat.v.styles[s.id] == true
				table.insert(cartes, function()
					local a, porte = Etat.v.styles[s.id] == true, Etat.v.porte[s.famille] == s.id
					tour.Visible = porte
					piece.Visible = not a and s.prix ~= nil
					if a then
						b.texte(if porte then "ENLEVER" else "PORTER")
						b.actif(true)
						b.style(if porte then "violet" else "vert")
					else
						b.texte(tostring(s.prix))
						b.actif(Etat.v.pieces >= (s.prix or 0))
					end
					if a and not avant then
						Anim.pulser(carte, 0.2)
						Particules.eclat(carte, 48, 24, 20, "petale", 60)
					end
					avant = a
				end)
				Anim.surgir(carte, 0.04 * i)
			end
		end
		for _, f in cartes do
			f()
		end
	end

	local x = 10
	for _, f in ONGLETS do
		local gauche = x
		x += f.l + 4
		onglets[f.id] = UI.bouton(c, f.nom, gauche, if menus.tactile then 30 else 32, f.l, if menus.tactile then 18 else 14, function()
			montrer(f.id)
		end, { style = "violet", petales = false })
	end
	menus.onglet = function(d: number): GuiObject
		local n = 1
		for i, f in ONGLETS do
			n = if f.id == Etat.v.familleStyle then i else n
		end
		local id = ONGLETS[(n - 1 + d) % #ONGLETS + 1].id
		montrer(id)
		return onglets[id].cadre
	end
	local function actualiser()
		solde.poser(tostring(Etat.v.pieces))
		for _, f in cartes do
			f()
		end
	end
	for _, cle in { "pieces", "styles", "porte", "credits" } do
		Etat.quand(c, cle, actualiser)
	end
	for _, cle in { "robux", "hasard" } do
		Etat.quand(c, cle, function()
			if Etat.v.familleStyle ~= "fleur" then
				montrer(Etat.v.familleStyle)
			end
		end)
	end
	montrer(Etat.v.familleStyle)
	UI.foyer = onglets[Etat.v.familleStyle].cadre
	actualiser()
	return p.fermer
end
