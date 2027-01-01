--!strict
-- Pendant que la partie se prépare : un grand sakura, et une phrase.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any, phrase: any)
	local vl, vh = menus.vl, menus.vh
	local cadre = UI.cadre(parent, 0, 0, vl, vh, C.nuit, 1)
	cadre.Active = true
	Particules.pluie(cadre, vl, vh, "petale", 26, 3)
	UI.imageC(cadre, "halo_rose", vl / 2, vh * 0.4, 2, 2)
	local arbre = UI.imageC(cadre, "mini_sakura", vl / 2, vh * 0.4, 4, 2)
	Anim.boucle(arbre, function(t)
		arbre.Position = UDim2.fromOffset(vl / 2, vh * 0.4 + math.sin(t * 2) * 3)
		return false
	end)
	local texte = tostring(phrase)
	local t = UI.texte(cadre, texte, vl / 2, vh * 0.66, C.or_, 8, "milieu", 5)
	Anim.boucle(t.cadre, function(tt)
		t.poser(texte .. string.rep(".", math.floor(tt * 3) % 4))
		return false
	end)
end
