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

	-- le groupe est complet : les cinq secondes avant le départ, en grand
	local compte = UI.cadre(cadre, vl / 2, menus.marges.h + 40, 150, 58, nil, 8)
	compte.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.encart(compte, 0, 0, 150, 58, 1)
	UI.texte(compte, "LA PARTIE COMMENCE", 75, 8, C.rosePale, 6, "milieu", 6)
	local chiffre = UI.texte(compte, "5", 75, 19, C.or_, 24, "milieu", 6)
	local reste = UI.cadre(compte, 8, 49, 134, 3, C.or_, 6)
	local function departChange(n: number?)
		compte.Visible = n ~= nil
		if n then
			chiffre.poser(tostring(n))
			Anim.pulser(compte, 0.18)
			UI.son("clic")
			reste.Size = UDim2.fromOffset(134 * n / 5, 3)
			Anim.vers(reste, 1, { Size = UDim2.fromOffset(134 * (n - 1) / 5, 3) }, Anim.lineaire)
		end
	end
	Etat.quand(cadre, "depart", departChange)
	departChange(Etat.v.depart)

	-- de petites images et leur nom : on voit le lobby, pas les boutons
	local cote = if menus.tactile then 25 else 18
	local liste = {
		{ "cadeau", "CADEAUX", "or_", "ic_coeur" }, { "styles", "BOUTIQUE", "rose", "ic_couronne" }, { "passe", "PASSE", "rose", "fleur_petite" },
		{ "inventaire", if menus.tactile then "OBJETS" else "INVENTAIRE", "vert", "ic_sac" }, { "boutique", if menus.tactile then "AMÉLIO." else "AMÉLIORER", "violet", "ic_marteau" },
		{ "atelier", "ARSENAL", "violet", "ic_epee" }, { "carnet", "INSECTES", "violet", "ic_insecte" }, { "echange", if menus.tactile then "ÉCHANGE" else "ÉCHANGER", "vert", "ic_joueur" },
	}
	for i, b in liste do
		-- au doigt, deux rangées : le bas à gauche est au pouce qui fait marcher
		local col, rang = if menus.tactile then (i - 1) % 4 else 0, if menus.tactile then (i - 1) // 4 else i - 1
		local bx, by = x + col * (if menus.tactile then 62 else 58) + (if menus.tactile then 14 else 0), y + 23 + rang * (cote + (if menus.tactile then 14 else 7))
		local function ouvrir()
			local info = Etat.v.cadeau
			-- rien au cadeau du jour, mais du temps de jeu à prendre : on ouvre directement la bonne page
			menus.ouvrir(if b[1] == "cadeau" and not (info and info.pret) and menus.tempsPret() then "temps" else b[1])
		end
		local bt = UI.bouton(cadre, "", bx, by, cote, cote, ouvrir, { style = b[3], icone = b[4], z = 3, petales = false })
		local t = menus.touche(b[1])
		local nom = if t then `{b[2]} ({t})` else b[2]
		if menus.tactile then
			UI.texte(cadre, nom, bx + cote / 2, by + cote + 5, C.blanc, 6, "milieu", 3)
		else
			UI.texte(cadre, nom, bx + cote + 5, by + cote / 2 - 2, C.blanc, 6, "gauche", 3)
		end
		if b[1] == "cadeau" or b[1] == "echange" or b[1] == "passe" then
			-- une pastille rouge saute tant qu'un cadeau ou une demande attend
			local point = UI.cadre(bt.cadre, cote - 5, -4, 9, 9, nil, 12)
			UI.bloc(point, 0, 0, 9, 9, C.encre, 1)
			UI.bloc(point, 1, 1, 7, 7, C.rouge, 2)
			UI.texte(point, "!", 5, 2, C.blanc, 6, "milieu", 3)
			Anim.boucle(point, function(tt)
				if b[1] == "cadeau" then
					local info = Etat.v.cadeau
					point.Visible = info ~= nil and info.pret or menus.tempsPret()
				elseif b[1] == "passe" then
					point.Visible = menus.passePrete()
				else
					point.Visible = Etat.v.troc ~= nil and Etat.v.troc.etat == "invite"
				end
				point.Position = UDim2.fromOffset(cote - 5, -4 - math.abs(math.sin(tt * 4)) * 3)
				return false
			end)
		end
	end
end
