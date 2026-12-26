--!strict
-- Création du groupe dans la zone du lobby, ouvert à tous ou aux amis seulement.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Config = require(M.Config)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 372, 206, "FORME TON GROUPE")
	local c = p.contenu
	local taille = 4

	UI.boutonFermer(p, menus.fermer)

	-- une estrade par joueur
	local MAX = Config.joueursMax
	local pas = math.min(56, 344 / MAX)
	local x0 = 186 - pas * (MAX - 1) / 2
	local places: { Frame } = {}
	for i = 1, MAX do
		local f = UI.cadre(c, x0 + (i - 1) * pas, 82, 48, 74, nil, 3)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		UI.bloc(f, 6, 58, 36, 8, C.encre, 2)
		UI.bloc(f, 7, 58, 34, 6, C.rouge, 3)
		UI.cadre(f, 8, 58, 32, 1, C.orange, 4)
		local vide = UI.imageC(f, "perso_vide", 24, 43, 4)
		places[i] = f
		Anim.surgir(f, 0.55 + i * 0.06)
		Anim.boucle(f, function(tt)
			vide.ImageTransparency = 0.25 + 0.25 * math.sin(tt * 3 + i)
			return false
		end)
	end

	local function montrer(n: number)
		for i, f in places do
			local ouvert = i <= n
			f.Visible = ouvert
			-- les places ouvertes restent centrées
			local x = 186 + (i - (n + 1) / 2) * pas
			if ouvert then
				Anim.vers(f, 0.3, { Position = UDim2.fromOffset(x, 82) }, Anim.elan)
			end
		end
	end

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
	-- qui peut entrer
	local amis = false
	local qui: UI.Bouton
	qui = UI.bouton(e1, "OUVERT À TOUS", 14, 46, 166, 22, function()
		amis = not amis
		qui.texte(if amis then "AMIS SEULEMENT" else "OUVERT À TOUS")
		qui.style(if amis then "or_" else "violet")
	end, { style = "violet", icone = "ic_joueur" })
	UI.bouton(e1, "CRÉER LE GROUPE", 192, 46, 166, 22, function()
		Api.actions.CreerGroupe:emettre(taille, amis)
	end, { style = "rose", reflet = true })

	montrer(taille)

	-- le groupe est formé : la suite se lit au-dessus du cercle
	Etat.quand(c, "groupe", function(g)
		if g then
			menus.fermer()
		end
	end)
	return p.fermer
end
