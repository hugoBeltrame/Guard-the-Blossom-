--!strict
-- Propose la partie guidée : quelques minutes pour apprendre à récolter, construire et se défendre.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 300, 178, "APPRENDRE À JOUER")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	UI.paragraphe(c, "Une petite partie guidée, en accéléré : fabrique une épée, pose un mur et une tourelle, puis survis à une première nuit.", 150, 40, 250, C.blanc, 8, "milieu")
	for i, nom in { "obj_bois", "ic_marteau", "ic_trou", "ic_mur", "ic_insecte" } do
		local im = UI.objet(c, nom, 150 + (i - 3) * 40, 100, 24, 4)
		Anim.boucle(im, function(t)
			im.Position = UDim2.fromOffset(150 + (i - 3) * 40, 100 + math.sin(t * 2.4 - i * 0.6) * 3)
			return false
		end)
	end
	local parti = false
	UI.foyer = UI.bouton(c, "C'EST PARTI", 22, 128, 124, 26, function()
		if not parti then
			parti = true
			Api.actions.FaireTuto:emettre()
			menus.fermer()
		end
	end, { style = "rose", icone = "ic_fleche", reflet = true }).cadre
	UI.bouton(c, "JE SAIS JOUER", 154, 128, 124, 26, function()
		Etat.changer("tutoFait", true)
		menus.fermer()
		menus.lobby()
	end, { style = "violet" })
	return p.fermer
end
