--!strict
-- Montre un skin, un compagnon ou une fleur en vrai, dans n'importe quel cadre ; et les petites pastilles des fiches.
local M = script.Parent
local Api = require(M.Api)
local Offres = require(M.Offres)
local Skins = require(M.Skins)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

local V = {}

-- le fond de chaque rareté, du haut vers le bas
V.FONDS = {
	{ "#24503a", "#2f6a44", "#3f8650", "#5aa45c" },
	{ "#1f3a7a", "#294f9c", "#376bbf", "#5490d8" },
	{ "#3c1f74", "#532c98", "#7040ba", "#9360d4" },
	{ "#5a2a12", "#86421a", "#b86422", "#e29234" },
} :: { { string } }

function V.decor(ou: Instance, l: number, h: number, rang: number)
	local b = V.FONDS[rang]
	local pas = math.ceil(h / #b)
	for i, c in b do
		local y = (i - 1) * pas
		UI.cadre(ou, 0, y, l, math.min(pas, h - y), hex(c), 1)
	end
end

function V.modele(place: Frame, page: Instance, o: Skins.Objet, options: any?)
	local r: any = if options then table.clone(options) else {}
	r.plan = page
	if o.genre == "skin" then
		r.theme = o.theme
		return Api.modele3d(place, o.arme :: string, r)
	elseif o.genre == "compagnon" then
		r.anim, r.face, r.zoom = "Repos", -26, r.zoom or 1.2
		return Api.modele3d(place, o.style.modele, r)
	end
	-- la grande fleur, ouverte et vue d'un peu haut : c'est d'elle qu'on ressort
	r.fige, r.tourne, r.face, r.haut, r.zoom = { "Eclosion", 2.2 }, 0.05, -24, 0.9, 1.45
	r.teinte = { id = o.id, tons = o.style.tons, selon = { ["#d768c4"] = 1, ["#ff9fe0"] = 2, ["#ffd0f3"] = 3 } }
	return Api.modele3d(place, "Fleur", r)
end

function V.pastille(ou: Instance, s: string, x: number, y: number, couleur: string, z: number): number
	local l = (utf8.len(s) or 0) * 6 + 7
	UI.cadre(ou, x, y, l, 11, C.encre, z)
	UI.cadre(ou, x + 1, y + 1, l - 2, 9, hex(couleur), z)
	UI.texte(ou, s, x + l / 2 + 0.5, y + 2, C.blanc, 6, "milieu", z + 1)
	return l + 3
end

-- Un lot connu d'avance (voir Offres) : des pièces, une box ou un objet
function V.lot(place: Frame, page: Instance, lot: Offres.Lot, l: number, h: number)
	if lot.objet then
		V.modele(UI.cadre(place, 1, 1, l - 2, h - 2, nil, 5), page, Skins.objet(lot.objet) :: Skins.Objet)
	elseif lot.box then
		Api.modele3d(UI.cadre(place, 1, 1, l - 2, h - 2, nil, 5), lot.box, { anim = "Repos", plan = page })
	else
		local n = math.clamp((lot.pieces or 0) // 90 + 1, 1, 3)
		for k = 1, n do
			UI.piece(place, l / 2 - (n - 1) * 3.5 + (k - 1) * 7, h / 2 - 4 - (k % 2) * 4, 5 + k)
		end
		UI.texte(place, "+" .. (lot.pieces or 0), l / 2, h / 2 + 5, C.or_, UI.SERRE, "milieu", 9)
	end
end

return V
