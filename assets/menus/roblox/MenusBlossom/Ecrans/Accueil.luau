--!strict
-- Ce qu'on voit en se promenant dans le lobby : ses pièces et deux boutons. Le groupe se lit au-dessus de son cercle.
-- Pour le reste du jeu, il n'y a pas d'écran de base ici (Api.base() reste nil) : les cercles peuvent ouvrir leur panneau.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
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
end
