--!strict
-- Le marchand de passage : trois échanges, des ressources contre une rareté. Chacun ne se fait qu'une fois par visite.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

local GENRES = { arme = "#ff9a8a", bonus = "#b9e65a", lot = "#6fb4ff" } :: { [string]: string }

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 430, 200, "MARCHAND DE PASSAGE")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local m = Etat.v.marchand
	if not m then
		return p.fermer
	end

	-- lui, à gauche, et ce qu'il raconte
	local coin = UI.encart(c, 10, 34, 98, 158, 2)
	UI.cadre(coin, 2, 2, 94, 112, hex("#2f5a9a"), 5)
	local vue = Api.modele3d(UI.cadre(coin, 0, 0, 98, 116, nil, 6), "Marchand", { anim = "Repos", face = -20, zoom = 1.15 })
	Anim.apres(c, 0.4, function()
		vue.jouer("Salut", "Repos")
	end)
	UI.paragraphe(coin, "Je repars à la tombée de la nuit !", 49, 122, 88, C.or_, 6, "milieu")

	local cartes: { () -> () } = {}
	for i, id in m.offres do
		local o = Donnees.offre[id]
		local L = 100
		local carte = UI.cadre(c, 114 + (i - 1) * 104, 34, L, 158, nil, 3)
		UI.encart(carte, 0, 0, L, 158, 1)
		UI.cadre(carte, 2, 2, L - 4, 46, hex("#38276a"), 5)
		UI.cadre(carte, 2, 48, L - 4, 2, hex(GENRES[o.genre]), 6)
		local im = UI.objet(carte, o.image, L / 2, 26, 36, 7)
		Anim.boucle(im, function(t)
			im.Position = UDim2.fromOffset(L / 2, 26 + math.sin(t * 2.2 + i) * 2)
			return false
		end)
		UI.texte(carte, o.nom, L / 2, 56, hex(GENRES[o.genre]), UI.tient(o.nom, L - 6), "milieu", 6)
		UI.paragraphe(carte, o.texte, L / 2, 68, L - 10, C.blanc, UI.SERRE, "milieu", true)
		-- ce qu'il demande
		local prix: { { id: string, n: number, texte: UI.Texte } } = {}
		local n = 0
		for _, r in Donnees.ordre do
			local combien = o.cout[r]
			if combien then
				UI.objet(carte, "obj_" .. r, 16, 104 + n * 15, 14, 6)
				table.insert(prix, { id = r, n = combien, texte = UI.texte(carte, "", 28, 100 + n * 15, C.blanc, 8, "gauche", 6) })
				n += 1
			end
		end
		local h = if menus.tactile then 21 else 18
		local b = UI.bouton(carte, "ÉCHANGER", 6, 152 - h - 3, L - 12, h, function()
			Api.actions.Echanger:emettre(i)
		end, { style = "vert", z = 6, petales = false })
		local avant = m.pris[i] == true
		table.insert(cartes, function()
			local etat = Etat.v.marchand
			if not etat then
				return
			end
			local fait = etat.pris[i] == true
			local assez = true
			for _, x in prix do
				local ai = Etat.dispo(x.id)
				assez = assez and ai >= x.n
				x.texte.poser(`{math.min(ai, 999)}/{x.n}`)
				x.texte.couleur(if fait then C.mauve elseif ai >= x.n then C.blanc else hex("#ff8a8a"))
			end
			b.texte(if fait then "ÉCHANGÉ" else "ÉCHANGER")
			b.actif(assez and not fait)
			if fait and not avant then
				avant = true
				Anim.pulser(carte, 0.15)
				Particules.eclat(carte, L / 2, 26, 26, "petale", 70)
				vue.jouer("Vente", "Repos")
			end
		end)
		if i == 1 then
			UI.foyer = b.cadre
		end
		Anim.surgir(carte, 0.15 + 0.07 * i)
	end
	local function actualiser()
		for _, f in cartes do
			f()
		end
	end
	for _, cle in { "sac", "trou" } do
		Etat.quand(c, cle, actualiser)
	end
	Etat.quand(c, "marchand", function(etat)
		if etat then
			actualiser()
		else
			menus.fermer() -- la nuit tombe, il s'en va
		end
	end)
	actualiser()
	return p.fermer
end
