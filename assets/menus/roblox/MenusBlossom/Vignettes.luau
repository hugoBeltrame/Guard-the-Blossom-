--!strict
-- Les petites images de la boutique, dessinées carré par carré avec les couleurs du style.
local M = script.Parent
local Anim = require(M.Anim)
local Styles = require(M.Styles)
local UI = require(M.UI)
local C = UI.C

-- un chiffre par carré : le numéro du ton ; un point : rien ; e : contour ; m : manche
local EPEE = {
	"...........ee",
	"..........e5e",
	".........e54e",
	"........e543e",
	".......e543e.",
	"......e543e..",
	".e...e543e...",
	"e4e.e543e....",
	"e34e543e.....",
	".e3443e......",
	"..e33ee......",
	".eme343e.....",
	"eme..e33e....",
	"ee....ee.....",
}
-- une arme garde toujours ses vraies couleurs, seuls les grains autour changent
local LAME = { "#6b3d22", "#c9781f", "#d768c4", "#ff9fe0", "#ffe3f8" }
local FLEUR = {
	".......eee.......",
	"......e333e......",
	".....e33333e.....",
	".....e32223e.....",
	"..eeee22222eeee..",
	".e3322222222233e.",
	"e332222111222233e",
	"e3322211o1122233e",
	"e332221ooo122233e",
	".e22221ooo12222e.",
	"..ee221111122ee..",
	"..e22221112222e..",
	"..e32222222223e..",
	"..e33222e22233e..",
	"...e3332e2333e...",
	"....eeee.eeee....",
	".................",
}

local function dessiner(parent: Instance, plan: { string }, tons: { string }, cote: number, z: number): Frame
	local l, h = #plan[1] * cote, #plan * cote
	local f = UI.cadre(parent, 0, 0, l, h, nil, z)
	for y, ligne in plan do
		local x = 1
		while x <= #ligne do
			local c = string.sub(ligne, x, x)
			local fin = x
			while string.sub(ligne, fin + 1, fin + 1) == c do
				fin += 1
			end
			if c ~= "." then
				local n = tonumber(c)
				local couleur = if n then Color3.fromHex(tons[math.min(n, #tons)]) elseif c == "m" then Color3.fromHex("#8c4f2b") elseif c == "o" then C.or_ else C.encre
				UI.cadre(f, (x - 1) * cote, (y - 1) * cote, (fin - x + 1) * cote, cote, couleur, 1)
			end
			x = fin + 1
		end
	end
	return f
end

-- Dessine le style, centré en (x, y), dans une place de 90 x 40 environ
return function(parent: Instance, s: Styles.Style, x: number, y: number, z: number): Frame
	local f = UI.cadre(parent, x, y, 90, 40, nil, z)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Name = "Vignette"
	if s.famille == "arme" or s.famille == "fleur" then
		local d = dessiner(f, if s.famille == "arme" then EPEE else FLEUR, if s.famille == "arme" then LAME else s.tons, if s.famille == "arme" then 2.5 else 2, 2)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		local phase = x * 0.05
		Anim.boucle(d, function(t)
			d.Position = UDim2.fromOffset(45, 20 + math.sin(t * 2.4 + phase) * 1.5)
			d.Rotation = math.sin(t * 1.6 + phase) * (if s.famille == "arme" then 5 else 9)
			return false
		end)
		if s.brille or s.famille == "arme" then
			-- des grains autour
			for i = 1, if s.famille == "arme" then 9 else 4 do
				local e = UI.cadre(f, 0, 0, if s.famille == "arme" then 4 else 2, if s.famille == "arme" then 4 else 2, Color3.fromHex(s.tons[if s.famille == "arme" then 3 + i % 2 else #s.tons - 1]), 3)
				Anim.boucle(e, function(t)
					local k = (t * 0.7 + i * 0.27) % 1
					e.Position = UDim2.fromOffset(45 + math.cos(i * 1.7 + math.floor(t * 0.7 + i * 0.27)) * (if s.famille == "arme" then 34 else 20), 34 - k * 30)
					e.BackgroundTransparency = math.abs(k - 0.5) * 2
					return false
				end)
			end
		end
	elseif s.famille == "trace" then
		UI.objet(f, "ic_joueur", 66, 20, 24, 4)
		for i = 1, 14 do
			local cote = 2 + i % 3
			local g = UI.cadre(f, 0, 0, cote, cote, Color3.fromHex(s.tons[1 + i % #s.tons]), 3)
			local monte = if s.id == "trace_petales" or s.id == "trace_feuilles" then 9 else -10
			Anim.boucle(g, function(t)
				local k = (t * 0.8 + i / 14) % 1
				g.Position = UDim2.fromOffset(58 - k * 50, 12 + (i * 7) % 17 + monte * k + math.sin(t * 5 + i) * 1.5)
				g.BackgroundTransparency = math.max(0, k * 1.5 - 0.5)
				return false
			end)
		end
	else
		local lignes = UI.couper(s.nom, 88, 8)
		for i, l in lignes do
			local t = UI.texte(f, l, 45, 20 - #lignes * 6 + (i - 1) * 12 + 2, Color3.fromHex(s.tons[1]), 8, "milieu", 3)
			Anim.boucle(t.cadre, function(tt)
				t.cadre.Position = UDim2.fromOffset(45, 20 - #lignes * 6 + (i - 1) * 12 + 2 + math.sin(tt * 2.4 + x * 0.05))
				return false
			end)
		end
	end
	return f
end
