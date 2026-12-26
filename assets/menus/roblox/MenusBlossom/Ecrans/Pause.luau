--!strict
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local UI = require(M.UI)

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 220, 186, "PAUSE")
	local choix = {
		{ "REPRENDRE", "rose", "ic_fleche", menus.fermer },
		{ "INSECTES", "violet", "ic_insecte", function() menus.ouvrir("carnet") end },
		{ "RÉGLAGES", "violet", "ic_rouage", function() menus.ouvrir("reglages") end },
		{ "QUITTER", "rouge", "ic_porte", function()
			Api.actions.RetourLobby:emettre()
			menus.titre()
		end },
	} :: { { any } }
	for i, c in choix do
		local y = 38 + (i - 1) * 35
		local b = UI.bouton(p.contenu, c[1], -170, y, 156, 24, c[4], { style = c[2], icone = c[3], reflet = i == 1 })
		if i == 1 then
			UI.foyer = b.cadre
		end
		Anim.vers(b.cadre, 0.45, { Position = UDim2.fromOffset(32, y) }, Anim.elan, 0.4 + i * 0.07)
	end
	return p.fermer
end
