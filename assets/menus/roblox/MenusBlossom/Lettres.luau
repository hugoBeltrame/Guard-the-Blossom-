--!strict
-- De grosses lettres en gros pixels, avec un contour sombre puis un contour blanc, comme un autocollant.
local UI = require(script.Parent.UI)

local Lettres = {}

local FORMES: { [string]: string } = {
	A = ".####./##..##/##..##/######/##..##/##..##/##..##",
	C = ".####./##..##/##..../##..../##..../##..##/.####.",
	D = "#####./##..##/##..##/##..##/##..##/##..##/#####.",
	E = "######/##..../##..../#####./##..../##..../######",
	G = ".####./##..##/##..../##.###/##..##/##..##/.####.",
	H = "##..##/##..##/##..##/######/##..##/##..##/##..##",
	I = "##/##/##/##/##/##/##",
	L = "##.../##.../##.../##.../##.../##.../#####",
	N = "##...##/###..##/####.##/##.####/##..###/##...##/##...##",
	O = ".####./##..##/##..##/##..##/##..##/##..##/.####.",
	P = "#####./##..##/##..##/#####./##..../##..../##....",
	R = "#####./##..##/##..##/#####./####../##.##./##..##",
	S = ".#####/##..../##..../.####./....##/....##/#####.",
	T = "######/..##../..##../..##../..##../..##../..##..",
	U = "##..##/##..##/##..##/##..##/##..##/##..##/.####.",
	V = "##..##/##..##/##..##/##..##/##..##/.####./..##..",
	B = "#####./##..##/##..##/#####./##..##/##..##/#####.",
	F = "######/##..../##..../#####./##..../##..../##....",
	J = "....##/....##/....##/....##/##..##/##..##/.####.",
	K = "##..##/##.##./####../###.../####../##.##./##..##",
	M = "##...##/###.###/#######/##.#.##/##...##/##...##/##...##",
	Q = ".####./##..##/##..##/##..##/##.###/##..##/.###.#",
	X = "##..##/##..##/.####./..##../.####./##..##/##..##",
	Y = "##..##/##..##/##..##/.####./..##../..##../..##..",
	Z = "######/....##/...##./..##../.##.../##..../######",
	["0"] = ".####./##..##/##..##/##..##/##..##/##..##/.####.",
	["1"] = "..##/.###/####/..##/..##/..##/..##",
	["2"] = ".####./##..##/....##/..###./.##.../##..../######",
	["3"] = "#####./....##/....##/.####./....##/....##/#####.",
	["4"] = "##..##/##..##/##..##/######/....##/....##/....##",
	["5"] = "######/##..../##..../#####./....##/....##/#####.",
	["6"] = ".####./##..../##..../#####./##..##/##..##/.####.",
	["7"] = "######/....##/....##/...##./..##../..##../..##..",
	["8"] = ".####./##..##/##..##/.####./##..##/##..##/.####.",
	["9"] = ".####./##..##/##..##/.#####/....##/....##/.####.",
}
local ECART = 1.9 -- vide entre deux lettres, en carrés : le contour sombre y tient sans toucher la voisine
local ACCENTS = { ["É"] = { "E", 3, 2 }, ["È"] = { "E", 1, 2 } } :: { [string]: { any } } -- lettre, début et largeur de l'accent

type Rect = { number } -- x, y, largeur, hauteur, en carrés
local rects: { [string]: { l: number, r: { Rect } } } = {}

-- Les carrés d'une lettre, regroupés en rectangles
local function forme(c: string): { l: number, r: { Rect } }
	local f = rects[c]
	if f then
		return f
	end
	local accent = ACCENTS[c]
	local lignes = string.split(FORMES[if accent then accent[1] else c], "/")
	local r: { Rect } = {}
	local avant: { [string]: Rect } = {}
	for y, ligne in lignes do
		local ici: { [string]: Rect } = {}
		for a, _, b in string.gmatch(ligne, "()(#+)()") do
			local cle = `{a}-{b}`
			local q = avant[cle]
			if q then
				q[4] += 1
			else
				q = { (a :: any) - 1, y - 1, (b :: any) - (a :: any), 1 }
				table.insert(r, q)
			end
			ici[cle] = q
		end
		avant = ici
	end
	if accent then
		table.insert(r, { accent[2], -2.2, accent[3], 1.4 })
	end
	f = { l = #lignes[1], r = r }
	rects[c] = f
	return f
end

-- Largeur du mot, en carrés
function Lettres.largeur(s: string): number
	local n = -ECART
	for _, code in utf8.codes(s) do
		n += if code == 32 then 3 else forme(utf8.char(code)).l + ECART
	end
	return n
end

--[[ Écrit `s` : (x, y) est le coin en haut à gauche, `p` la taille d'un carré.
Renvoie des cadres centrés, prêts pour Anim.surgir : pour chaque lettre, son contour blanc puis la lettre.
Tous les contours sont sous toutes les lettres, donc aucune ne mord sur sa voisine. ]]
function Lettres.ecrire(parent: Instance, s: string, x: number, y: number, p: number, haut: Color3, bas: Color3, z: number): { { Frame } }
	local res: { { Frame } } = {}
	local blanc, noir = math.max(1.5, p * 0.75), math.max(1, p * 0.42)
	for i, code in utf8.codes(s) do
		if code == 32 then
			x += 3 * p
			continue
		end
		local f = forme(utf8.char(code))
		local l, h = f.l * p, 7 * p
		local dessous = UI.cadre(parent, x + l / 2, y + h / 2, l, h, nil, z)
		local c = UI.cadre(parent, x + l / 2, y + h / 2, l, h, nil, z + 1)
		dessous.AnchorPoint, c.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
		for _, r in f.r do
			local rx, ry, rl, rh = r[1] * p, r[2] * p, r[3] * p, r[4] * p
			local e = blanc + noir
			UI.cadre(dessous, rx - e, ry - e, rl + 2 * e, rh + 2 * e + noir, UI.C.blanc, 1)
			UI.cadre(c, rx - noir, ry - noir, rl + 2 * noir, rh + 2 * noir + noir, UI.C.encre, 2)
			-- le dégradé, ligne par ligne
			for k = 0, math.ceil(r[4]) - 1 do
				local t = math.clamp((r[2] + k) / 6, 0, 1)
				UI.cadre(c, rx, ry + k * p, rl, math.min(p, rh - k * p) + 0.6, haut:Lerp(bas, t), 3)
			end
			if r[2] == 0 then
				UI.cadre(c, rx, ry, rl, math.max(1, p * 0.3), UI.C.blanc, 4)
			end
		end
		-- une fêlure, jamais au même endroit
		local r = f.r[1 + i % #f.r]
		if r[4] >= 2 then
			local n = p * 0.5
			for k = 0, 2 do
				UI.cadre(c, r[1] * p + (if k % 2 == 0 then n else 2 * n), (r[2] + 0.6) * p + k * n, n, n, UI.C.encre, 5)
			end
		end
		table.insert(res, { dessous, c })
		x += l + ECART * p
	end
	return res
end

return Lettres
