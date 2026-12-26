--!strict
-- Ce qu'on voit en se promenant dans le lobby : ses pièces, deux boutons, et le groupe qu'on a rejoint.
-- Pour le reste du jeu, il n'y a pas d'écran de base ici (Api.base() reste nil) : les cercles peuvent ouvrir leur panneau.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Dessins = require(M.Dessins)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Places = require(M.Places)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local vl, vh = menus.vl, menus.vh
	local x, y = menus.marges.g + 6, menus.marges.h + 6
	local cadre = UI.cadre(parent, 0, 0, vl, vh)

	local bourse = UI.cadre(cadre, x, y, 84, 18, nil, 3)
	UI.encart(bourse, 0, 0, 84, 18, 1)
	UI.piece(bourse, 11, 9, 6)
	local solde = UI.texte(bourse, tostring(Etat.v.pieces), 22, 5, C.or_, 8, "gauche", 6)
	Etat.quand(cadre, "pieces", function(n: number)
		solde.poser(tostring(n))
		Anim.pulser(bourse, 0.2)
	end)
	local touche = menus.touche("boutique")
	local h = if menus.tactile then 26 else 20 -- plus gros au doigt
	local large = if touche and #touche > 1 then 220 else 176
	UI.bouton(cadre, if touche then `AMÉLIORATIONS ({touche})` else "AMÉLIORATIONS", x, y + 26, large, h, function()
		menus.ouvrir("boutique")
	end, { style = "rose", icone = "ic_couronne", z = 3 })
	local toucheCarnet = menus.touche("carnet")
	UI.bouton(cadre, if toucheCarnet then `INSECTES ({toucheCarnet})` else "INSECTES", x, y + 34 + h, if toucheCarnet then 176 else 110, h, function()
		menus.ouvrir("carnet")
	end, { style = "violet", icone = "ic_insecte", z = 3 })

	-- le groupe, en haut : la photo de ceux qui sont là, les autres places en sombre
	local gauche = x + large + 8
	local salle = UI.cadre(cadre, vl / 2, y, 10, 112, nil, 3)
	salle.AnchorPoint = Vector2.new(0.5, 0)
	salle.Visible = false
	local taille = 0
	local montrer: (number, { Etat.Joueur }?) -> ()
	local compte: UI.Texte
	local function groupeChange()
		local g = Etat.v.groupe
		salle.Visible = g ~= nil
		if not g then
			taille = 0
			return
		end
		if g.taille ~= taille then
			taille = g.taille
			salle:ClearAllChildren()
			local L = math.clamp(g.taille * 54 + 16, 206, vl - gauche - 6)
			salle.Size = UDim2.fromOffset(L, 112)
			-- au milieu, ou juste à droite des boutons si l'écran est étroit
			salle.Position = UDim2.fromOffset(math.max(vl / 2, gauche + L / 2), y)
			UI.encart(salle, 0, 0, L, 112, 1)
			compte = UI.texte(salle, "", L / 2, 7, C.or_, 8, "milieu", 6)
			montrer = Places(salle, L / 2, 57, g.taille, L - 14, 5)
			UI.texte(salle, "Sors du cercle pour quitter", L / 2, 101, C.blanc, 6, "milieu", 6)
			Anim.surgir(salle, 0)
		end
		local n = #g.joueurs
		compte.poser(`{n} {if n > 1 then "JOUEURS" else "JOUEUR"} SUR {g.taille}`)
		montrer(g.taille, g.joueurs)
	end
	Etat.quand(cadre, "groupe", groupeChange)
	groupeChange()

	-- 3, 2, 1 en énorme par-dessus tout
	Etat.quand(cadre, "depart", function(n)
		if n then
			local s = "titre_" .. n
			local l = Dessins.taille(s)
			local boite = UI.cadre(cadre, vl / 2, vh * 0.45, l * 5, 100, nil, 30)
			boite.AnchorPoint = Vector2.new(0.5, 0.5)
			UI.imageC(boite, "halo_rose", l * 2.5, 50, 1, 2)
			UI.imageC(boite, s, l * 2.5, 50, 2, 4)
			Anim.surgir(boite, 0, 0.35)
			Particules.eclat(cadre, vl / 2, vh * 0.45, 24, "petale", 60, 31)
			Anim.apres(boite, 0.85, function()
				boite:Destroy()
			end)
		end
	end)
end
