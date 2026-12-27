--!strict
-- Les dix meilleurs du mode sans fin.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C
local MEDAILLES = { C.or_, Color3.fromHex("#d6dcf0"), Color3.fromHex("#e09a5c") }

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 300, 214, "MEILLEUR RUN")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	UI.texte(c, "Mode sans fin", 150, 28, C.rosePale, 6, "milieu")
	local page = UI.cadre(c, 14, 40, 272, 146, nil, 3)
	local function montrer()
		page:ClearAllChildren()
		local liste = Etat.v.classement
		if not liste or #liste == 0 then
			UI.texte(page, if liste == nil then "On compte les nuits..." elseif liste == false then "Le classement ne répond pas" else "Personne encore : à toi !", 136, 64, C.blanc, 8, "milieu")
			return
		end
		for i, l in liste do
			local ligne = UI.cadre(page, 0, (i - 1) * 14.6, 272, 13, if i % 2 == 1 then C.nuit2 else nil, 2)
			local couleur = MEDAILLES[i] or C.blanc
			UI.texte(ligne, tostring(i), 14, 3, couleur, 8, "milieu", 3)
			UI.texte(ligne, string.sub(l.nom, 1, 20), 28, 3, couleur, 8, "gauche", 3)
			UI.texte(ligne, tostring(l.nuits), 264, 3, couleur, 8, "droite", 3)
			Anim.surgir(ligne, 0.03 * i)
		end
	end
	Etat.quand(c, "classement", montrer)
	montrer()
	UI.texte(c, if Etat.v.record > 0 then `Ton meilleur run : {Etat.v.record} nuits` else "Tu n'as pas encore fait de run", 150, 194, C.or_, 8, "milieu")
	Api.actions.Classement:emettre()
	return p.fermer
end
