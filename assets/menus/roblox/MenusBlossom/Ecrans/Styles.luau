--!strict
-- La boutique : box de skins et de compagnons, ce qu'on a gagné dedans, et fleurs.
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
local C = UI.C

-- Ce qu'on voit quand on tombe puis qu'on revient : le bouton pousse, éclot, et la grande fleur s'ouvre
local RETOUR = { { "Bouton", "Pousse", 1.2 }, { "Bouton", "Repos", 1.2 }, { "Bouton", "Eclot", 0.7 }, { "Fleur", "Eclosion", 2.8 } }

local ONGLETS = {
	{ id = "box", nom = "BOX", l = 46 }, { id = "skins", nom = "MES SKINS", l = 82 },
	{ id = "animaux", nom = "BOX ANIMAUX", l = 98 }, { id = "compagnon", nom = "MES ANIMAUX", l = 98 }, { id = "fleur", nom = "FLEURS", l = 60 },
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
		if famille ~= "compagnon" and famille ~= "fleur" then
			cartes[1] = if famille == "skins" then Vestiaire(page, menus) else Boites(page, menus, famille == "animaux")
			return
		end
		-- quinze animaux par page, ou quatre fleurs
		local animaux = famille == "compagnon"
		local colonnes, l, haut = if animaux then 5 else 4, if animaux then 78 else 97, if animaux then 51 else 160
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
				local animal: { jouer: (string, string?) -> (), tourner: (number?) -> () }? = nil
				if s.modele then
					-- le compagnon en vrai ; tant qu'on ne l'a pas, seulement son ombre
					animal = Api.modele3d(UI.cadre(carte, 4, 2, l - 8, if menus.tactile then 23 else 25, nil, 5), s.modele, { anim = "Repos", face = -26, zoom = 1.3, ombre = not Etat.v.styles[s.id], plan = page })
				else
					-- les mêmes fleurs que dans la partie, avec leurs couleurs et leur vraie animation
					UI.cadre(carte, 2, 2, l - 4, 114, Color3.fromHex("#2a1c55"), 4)
					UI.cadre(carte, 2, 102, l - 4, 14, Color3.fromHex("#3f9a2a"), 4)
					UI.cadre(carte, 2, 102, l - 4, 2, Color3.fromHex("#8be04a"), 5)
					local place = UI.cadre(carte, 3, 4, l - 6, 108, nil, 5)
					Anim.apres(place, 0.12 * i, function()
						Api.modele3d(place, "Bouton", {
							suite = RETOUR, face = -24, haut = 0.22, zoom = 1.15, plan = page,
							teinte = { id = s.id, tons = s.tons, selon = { ["#d768c4"] = 1, ["#ff9fe0"] = 2, ["#ffd0f3"] = 3 } },
						})
					end)
				end
				local h = if animaux then (if menus.tactile then 16 else 14) elseif menus.tactile then 17 else 15
				UI.texte(carte, s.nom, l / 2, if animaux then haut - h - 11 else 122, if s.rang then Color3.fromHex(Skins.rangs[s.rang].couleur) else C.blanc, if animaux then UI.SERRE else 6, "milieu", 6)
				local b = UI.bouton(carte, "0", 6, haut - h - (if animaux then 3 else 8), l - 12, h, function()
					if s.modele and not Etat.v.styles[s.id] then
						montrer("animaux")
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
						b.texte(if menus.tactile then "EN BOX" else "DANS LA BOX")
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
	for _, cle in { "pieces", "styles", "porte" } do
		Etat.quand(c, cle, actualiser)
	end
	Etat.quand(c, "robux", function()
		if Etat.v.familleStyle == "box" or Etat.v.familleStyle == "animaux" then
			montrer(Etat.v.familleStyle)
		end
	end)
	montrer(Etat.v.familleStyle)
	UI.foyer = onglets[Etat.v.familleStyle].cadre
	actualiser()
	return p.fermer
end
