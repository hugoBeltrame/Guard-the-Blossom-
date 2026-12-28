--!strict
-- Le sac : tout ce que le joueur transporte.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 344, 204, "TON SAC")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)

	local COTE, COLS, LIGNES = 32, 6, 4
	local fiche = UI.encart(c, 226, 34, 106, 150, 3)
	local grille = UI.cadre(c, 14, 34, 210, 150, nil, 3)
	local ordre: { string } = {}
	local cases: { [number]: UI.Case } = {}
	local nombres: { [number]: UI.Texte } = {}
	local choisi: string? = nil
	local combien: UI.Texte

	local function montrer(id: string)
		choisi = id
		for i, k in cases do
			k.choisir(ordre[i] == id)
		end
		fiche:ClearAllChildren()
		local image, nom, texte = Donnees.fiche(id)
		local halo = UI.imageC(fiche, "halo_rose", 53, 34, 1, 0.8)
		local im = UI.objet(fiche, image, 53, 34, 54, 3)
		Anim.surgir(im)
		Anim.boucle(im, function(t)
			im.Position = UDim2.fromOffset(53, 34 + math.sin(t * 2.5) * 2)
			halo.ImageTransparency = 0.2 + 0.2 * math.sin(t * 2.5)
			return false
		end)
		local y = 66
		y += UI.paragraphe(fiche, nom, 53, y, 100, C.or_, 8, "milieu", true)
		combien = UI.texte(fiche, "x" .. Etat.compte(id), 53, y, C.blanc, 8, "milieu")
		UI.paragraphe(fiche, texte, 53, y + 13, 98, C.mauve, 6, "milieu")
		-- jeter par terre : un coéquipier peut ramasser
		local h = if menus.tactile then 21 else 16
		UI.bouton(fiche, "JETER 1", 4, 147 - h, 56, h, function()
			Api.actions.Lacher:emettre(id, 1)
		end, { style = "rouge", taille = 6, z = 8 })
		UI.bouton(fiche, "TOUT", 62, 147 - h, 40, h, function()
			Api.actions.Lacher:emettre(id, Etat.compte(id))
		end, { style = "rouge", taille = 6, z = 8 })
	end
	local function rien()
		choisi = nil
		fiche:ClearAllChildren()
		UI.paragraphe(fiche, "Ton sac est vide. Va récolter !", 53, 60, 96, C.mauve, 8, "milieu")
	end

	for i = 1, COLS * LIGNES do
		local x, y = (i - 1) % COLS, (i - 1) // COLS
		local k = UI.case(grille, x * (COTE + 2), y * (COTE + 5), COTE, function()
			if ordre[i] then
				montrer(ordre[i])
			end
		end)
		cases[i] = k
		nombres[i] = UI.texte(k.bouton, "", COTE - 2, COTE - 9, C.blanc, 6, "droite", 9)
		Anim.surgir(k.bouton, 0.45 + (x + y) * 0.035, 0.3)
	end

	UI.foyer = cases[1].bouton

	local function remplir()
		table.clear(ordre)
		for _, id in Donnees.ordre do
			if Etat.compte(id) > 0 then
				table.insert(ordre, id)
			end
		end
		for _, f in Donnees.familles do
			for _, r in f.liste do
				if not r.objet and Etat.compte(r.id) > 0 then
					table.insert(ordre, r.id)
				end
			end
		end
		for i, k in cases do
			k.contenu:ClearAllChildren()
			local id = ordre[i]
			nombres[i].poser(if id then tostring(Etat.compte(id)) else "")
			if id then
				UI.objet(k.contenu, (Donnees.fiche(id)), COTE / 2, COTE / 2 - 1, COTE - 4)
			end
		end
	end
	remplir()
	if ordre[1] then
		montrer(ordre[1])
	else
		rien()
	end
	Etat.quand(c, "sac", function()
		remplir()
		if choisi and Etat.compte(choisi) > 0 then
			for i, k in cases do
				k.choisir(ordre[i] == choisi)
			end
			combien.poser("x" .. Etat.compte(choisi))
		elseif ordre[1] then
			montrer(ordre[1])
		else
			rien()
		end
	end)
	return p.fermer
end
