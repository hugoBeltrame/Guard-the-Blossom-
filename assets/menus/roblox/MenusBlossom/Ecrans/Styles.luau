--!strict
-- La boutique : box de skins et de compagnons, ce qu'on a gagné dedans, titres et fleurs.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Boites = require(M.Boites)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local Styles = require(M.Styles)
local UI = require(M.UI)
local Vestiaire = require(M.Vestiaire)
local Vignettes = require(M.Vignettes)
local C = UI.C

local ONGLETS = { { id = "box", nom = "BOX" }, { id = "skins", nom = "MES SKINS" } }
for _, f in Styles.familles do
	table.insert(ONGLETS, f)
end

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
		if famille == "box" or famille == "skins" then
			cartes[1] = if famille == "box" then Boites(page, menus) else Vestiaire(page, menus)
			return
		end
		page:ClearAllChildren()
		local i = 0
		for _, s in Styles.liste do
			if s.famille == famille then
				local carte = UI.cadre(page, (i % 4) * 101, (i // 4) * 82, 97, 78, nil, 2)
				i += 1
				UI.encart(carte, 0, 0, 97, 78, 1)
				-- doré autour de ce qu'on porte
				local tour = UI.cadre(carte, 0, 0, 97, 78, nil, 7)
				for _, r in { { 1, 0, 95, 2 }, { 1, 76, 95, 2 }, { 0, 1, 2, 76 }, { 95, 1, 2, 76 } } do
					UI.cadre(tour, r[1], r[2], r[3], r[4], C.or_)
				end
				local animal: { jouer: (string, string?) -> (), tourner: (number?) -> () }? = nil
				if s.modele then
					-- le compagnon en vrai ; tant qu'on ne l'a pas, seulement son ombre
					animal = Api.modele3d(UI.cadre(carte, 4, 3, 89, 42, nil, 5), s.modele, { anim = "Repos", face = -26, zoom = 1.15, ombre = not Etat.v.styles[s.id] })
				else
					Vignettes(carte, s, 48, if menus.tactile then 21 else 24, 5)
				end
				if s.famille ~= "titre" then
					UI.texte(carte, s.nom, 48, if menus.tactile then 45 else 47, if s.rang then Color3.fromHex(Skins.rangs[s.rang].couleur) else C.blanc, 6, "milieu", 6)
				end
				local h = if menus.tactile then 17 else 15
				local b = UI.bouton(carte, "0", 7, 73 - h - 3, 83, h, function()
					if s.modele and not Etat.v.styles[s.id] then
						montrer("box")
					else
						Api.actions.Style:emettre(s.id)
					end
				end, { style = "rose", z = 6, petales = false, taille = if s.modele and not Etat.v.styles[s.id] then 6 else 8 })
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
					elseif s.prix then
						b.texte(tostring(s.prix))
						b.actif(Etat.v.pieces >= s.prix)
					else
						b.texte("DANS LA BOX")
						b.style("or_")
					end
					if animal then
						animal.tourner(if porte then 0.2 else nil)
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

	for i, f in ONGLETS do
		onglets[f.id] = UI.bouton(c, f.nom, 10 + (i - 1) * 80.5, if menus.tactile then 30 else 32, 78, if menus.tactile then 18 else 14, function()
			montrer(f.id)
		end, { style = "violet", petales = false })
	end
	local function actualiser()
		solde.poser(tostring(Etat.v.pieces))
		for _, f in cartes do
			f()
		end
	end
	for _, cle in { "pieces", "styles", "porte" } do
		Etat.quand(c, cle, actualiser)
	end
	Etat.quand(c, "robux", function()
		if Etat.v.familleStyle == "box" then
			montrer("box")
		end
	end)
	montrer(Etat.v.familleStyle)
	UI.foyer = onglets[Etat.v.familleStyle].cadre
	actualiser()
	return p.fermer
end
