--!strict
-- Deux écrans rangés sous le même bouton : les deux onglets en haut à gauche passent de l'un à l'autre.
local M = script.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
local UI = require(M.UI)

local GROUPES = {
	index = { { "atelier", "ARSENAL" }, { "carnet", "CRÉATURES" } },
	inventaire = { { "inventaire", "OBJETS" }, { "echange", "ÉCHANGE" } },
} :: { [string]: { { string } } }

local SousMenu = {}

local function invite(): boolean
	return Etat.v.troc ~= nil and Etat.v.troc.etat == "invite"
end
SousMenu.invite = invite

-- L'écran à ouvrir pour ce bouton : le dernier vu de l'index, ou l'échange si quelqu'un attend une réponse
function SousMenu.page(nom: string): string
	if nom == "index" then
		return Etat.v.index
	elseif nom == "inventaire" and invite() then
		return "echange"
	end
	return nom
end

-- L'écran `ouvert` est-il rangé sous le bouton `nom` ?
function SousMenu.contient(nom: string, ouvert: string): boolean
	for _, e in GROUPES[nom] or {} do
		if e[1] == ouvert then
			return true
		end
	end
	return nom == ouvert
end

function SousMenu.poser(c: Instance, menus: any, groupe: string, actuel: string)
	if groupe == "index" then
		Etat.v.index = actuel
	end
	local x = 12
	for _, e in GROUPES[groupe] do
		local l = (utf8.len(e[2]) or 0) * 6 + 10
		local b = UI.bouton(c, e[2], x, if menus.tactile then 8 else 10, l, if menus.tactile then 19 else 14, function()
			if e[1] ~= actuel then
				menus.fermer(true)
				menus.ouvrir(e[1])
			end
		end, { style = if e[1] == actuel then "rose" else "violet", taille = 6, petales = false, z = 6 })
		if e[1] == "echange" and actuel ~= "echange" then
			SousMenu.pastille(b.cadre, l - 5, invite)
		end
		x += l + 3
	end
end

-- La pastille rouge qui saute tant que quelque chose attend
function SousMenu.pastille(parent: Instance, x: number, attend: () -> boolean)
	local C = UI.C
	local point = UI.cadre(parent, x, -4, 9, 9, nil, 12)
	UI.bloc(point, 0, 0, 9, 9, C.encre, 1)
	UI.bloc(point, 1, 1, 7, 7, C.rouge, 2)
	UI.texte(point, "!", 5, 2, C.blanc, 6, "milieu", 3)
	Anim.boucle(point, function(t)
		point.Visible = attend()
		point.Position = UDim2.fromOffset(x, -4 - math.abs(math.sin(t * 4)) * 3)
		return false
	end)
end

return SousMenu
