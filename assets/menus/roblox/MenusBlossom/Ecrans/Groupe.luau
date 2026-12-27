--!strict
-- Création du groupe dans la zone du lobby : combien de joueurs, quelle difficulté, ouvert à tous ou aux amis.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Config = require(M.Config)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Places = require(M.Places)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 372, 218, "FORME TON GROUPE")
	local c = p.contenu
	local taille = 4

	UI.boutonFermer(p, menus.fermer)

	-- une estrade par place
	local montrer = Places(c, 186, 78, Config.joueursMax, 344, 3)

	-- étape 1 : le nombre de joueurs
	local e1 = UI.cadre(c, 0, 118, 372, 96, nil, 4)
	UI.texte(e1, "Joueurs", 20, 9, C.blanc, 8)
	local compte = UI.cadre(e1, 130, 13, 44, 24, nil, 3)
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
	UI.bouton(e1, "", 80, 2, 24, 20, function() regler(-1) end, { style = "violet", icone = "ic_flecheg" })
	UI.bouton(e1, "", 156, 2, 24, 20, function() regler(1) end, { style = "violet", icone = "ic_fleche" })
	-- la difficulté : finir l'une ouvre la suivante
	local mode = "facile"
	local modes: { [string]: { bouton: UI.Bouton, nuits: UI.Texte } } = {}
	local function choisir(id: string)
		mode = id
		for _, m in Donnees.modes do
			modes[m.id].bouton.style(if Etat.v.fini < Donnees.verrou(m.id) then "gris" elseif m.id == id then m.style else "violet")
			modes[m.id].nuits.couleur(if m.id == id then C.blanc else C.mauve)
		end
	end
	for i, m in Donnees.modes do
		local ouvert = Etat.v.fini >= Donnees.verrou(m.id)
		local b = UI.bouton(e1, m.nom, 14 + (i - 1) * 87, 30, 83, 28, function()
			choisir(m.id)
		end, { style = m.style, petales = ouvert })
		for _, x in b.corps:GetDescendants() do
			-- le nom remonte pour laisser la place au nombre de nuits
			if x.Name == "Texte" and x:IsA("Frame") then
				x.Position = UDim2.fromOffset(41, 4)
			end
		end
		b.actif(ouvert)
		modes[m.id] = { bouton = b, nuits = UI.texte(b.corps, if ouvert then m.nuits else "VERROUILLÉ", 41, 18, C.mauve, 6, "milieu", 6) }
	end
	-- on propose d'office la plus haute qu'on a ouverte
	choisir(if Etat.v.fini >= 2 then "difficile" elseif Etat.v.fini >= 1 then "normal" else "facile")
	-- qui peut entrer
	local amis = false
	local qui: UI.Bouton
	qui = UI.bouton(e1, "OUVERT À TOUS", 192, 2, 166, 20, function()
		amis = not amis
		qui.texte(if amis then "AMIS SEULEMENT" else "OUVERT À TOUS")
		qui.style(if amis then "or_" else "violet")
	end, { style = "violet", icone = "ic_joueur" })
	local creer = UI.bouton(e1, "CRÉER LE GROUPE", 91, 66, 190, 24, function()
		Api.actions.CreerGroupe:emettre(taille, amis, mode)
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
