--!strict
-- Ce qu'on voit en se promenant dans le lobby : ses pièces et quelques boutons. Le groupe se lit au-dessus de son cercle.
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

	local h = if menus.tactile then 26 else 20 -- plus gros au doigt
	local liste = {
		{ "cadeau", "CADEAU DU JOUR", "or_", "ic_coeur" }, { "styles", "BOUTIQUE", "rose", "ic_couronne" }, { "boutique", "AMÉLIORATIONS", "violet", "ic_epee" },
		{ "carnet", "INSECTES", "violet", "ic_insecte" }, { "classement", "MEILLEURES NUITS", "violet", "ic_coche" },
	}
	local large = 154
	for _, b in liste do
		local t = menus.touche(b[1])
		large = math.max(large, ((utf8.len(b[2]) or 0) + (if t then #t + 3 else 0)) * 8 + 28)
	end
	for i, b in liste do
		local t = menus.touche(b[1])
		-- au doigt, deux colonnes : le bas à gauche est au pouce qui fait marcher
		local col, rang = if menus.tactile then (i - 1) // 3 else 0, if menus.tactile then (i - 1) % 3 else i - 1
		local bt = UI.bouton(cadre, if t then `{b[2]} ({t})` else b[2], x + col * (large + 8), y + 26 + rang * (h + 8), large, h, function()
			menus.ouvrir(b[1])
		end, { style = b[3], icone = b[4], z = 3 })
		if b[1] == "cadeau" then
			-- une pastille rouge saute tant qu'il attend
			local point = UI.cadre(bt.cadre, large - 6, -4, 12, 12, nil, 12)
			UI.bloc(point, 0, 0, 12, 12, C.encre, 1)
			UI.bloc(point, 1, 1, 10, 10, C.rouge, 2)
			UI.texte(point, "!", 6.5, 2, C.blanc, 8, "milieu", 3)
			Anim.boucle(point, function(tt)
				local info = Etat.v.cadeau
				point.Visible = info ~= nil and info.pret
				point.Position = UDim2.fromOffset(large - 6, -4 - math.abs(math.sin(tt * 4)) * 4)
				return false
			end)
		end
	end
end
