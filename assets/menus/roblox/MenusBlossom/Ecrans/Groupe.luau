--!strict
-- Création du groupe dans la zone du lobby, ouvert à tous ou aux amis seulement.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Config = require(M.Config)
local Etat = require(M.Etat)
local Places = require(M.Places)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 372, 206, "FORME TON GROUPE")
	local c = p.contenu
	local taille = 4

	UI.boutonFermer(p, menus.fermer)

	-- une estrade par place
	local montrer = Places(c, 186, 84, Config.joueursMax, 344, 3)

	-- étape 1 : le nombre de joueurs
	local e1 = UI.cadre(c, 0, 122, 372, 80, nil, 4)
	UI.texte(e1, "Combien de joueurs ?", 186, 0, C.blanc, 8, "milieu")
	local compte = UI.cadre(e1, 186, 26, 44, 24, nil, 3)
	compte.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.encart(compte, 0, 0, 44, 24, 1)
	local chiffre = UI.texte(compte, tostring(taille), 22, 4, C.or_, 16, "milieu", 5)
	local function regler(d: number)
		local n = math.clamp(taille + d, Config.joueursMin, Config.joueursMax)
		if n == taille then
			Anim.secouer(compte, 2, 0.25)
			return
		end
		taille = n
		chiffre.poser(tostring(n))
		Anim.pulser(compte, 0.35)
		montrer(n)
	end
	UI.bouton(e1, "", 132, 15, 24, 20, function() regler(-1) end, { style = "violet", icone = "ic_flecheg" })
	UI.bouton(e1, "", 216, 15, 24, 20, function() regler(1) end, { style = "violet", icone = "ic_fleche" })
	-- dix nuits, ou jusqu'à ce que l'arbre tombe
	local sansFin = false
	local mode: UI.Bouton
	mode = UI.bouton(e1, "10 NUITS", 258, 15, 100, 20, function()
		sansFin = not sansFin
		mode.texte(if sansFin then "SANS FIN" else "10 NUITS")
		mode.style(if sansFin then "or_" else "violet")
	end, { style = "violet" })
	-- qui peut entrer
	local amis = false
	local qui: UI.Bouton
	qui = UI.bouton(e1, "OUVERT À TOUS", 14, 46, 166, 22, function()
		amis = not amis
		qui.texte(if amis then "AMIS SEULEMENT" else "OUVERT À TOUS")
		qui.style(if amis then "or_" else "violet")
	end, { style = "violet", icone = "ic_joueur" })
	local creer = UI.bouton(e1, "CRÉER LE GROUPE", 192, 46, 166, 22, function()
		Api.actions.CreerGroupe:emettre(taille, amis, sansFin)
	end, { style = "rose", reflet = true })
	UI.foyer = creer.cadre

	montrer(taille)

	-- le groupe est formé : la suite se lit au-dessus du cercle
	Etat.quand(c, "groupe", function(g)
		if g then
			menus.fermer()
		end
	end)
	return p.fermer
end
