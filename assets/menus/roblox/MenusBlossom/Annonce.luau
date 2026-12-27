--!strict
-- Le bandeau qui annonce le jour ou la nuit. Celui des boss est dans Boss.luau. Renvoie la durée en secondes.
local M = script.Parent
local Anim = require(M.Anim)
local Dessins = require(M.Dessins)
local Donnees = require(M.Donnees)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

local GENRES = {
	jour = { mot = "JOUR", sous = "Récolte et construis avant la nuit", bandes = { "#8b3ff0", "#e07ae0", "#ffb46a" }, astre = "soleil", grain = "petale" },
	nuit = { mot = "NUIT", sous = "Les insectes attaquent le sakura !", bandes = { "#0f0a33", "#231866", "#4d2a92" }, astre = "lune", grain = "luciole" },
} :: { [string]: any }

return function(parent: Instance, vl: number, vh: number, genre: string, numero: any, special: string?): number
	local g = table.clone(GENRES[genre])
	local nuit = if special then Donnees.speciales[special] else nil
	if nuit then
		g.sous, g.bandes, g.grain = `{nuit.nom} : {nuit.texte}`, nuit.bandes, nuit.grain
	end
	local HB, y0 = if genre == "nuit" then 102 else 78, math.floor(vh * 0.4)
	local HP = HB / 6
	local DUREE = 1.7
	local boite = UI.cadre(parent, 0, y0, vl, 0, nil, 60)
	boite.AnchorPoint = Vector2.new(0, 0.5)
	boite.ClipsDescendants = true
	boite.Name = "Annonce"
	local fond = UI.cadre(boite, 0, 0, vl, HB, nil, 1)
	for i = 1, 6 do
		local a, b = hex(g.bandes[1]), hex(g.bandes[2])
		local k = (i - 1) / 5
		local c = if k < 0.5 then a:Lerp(b, k * 2) else b:Lerp(hex(g.bandes[3]), k * 2 - 1)
		UI.cadre(fond, 0, (i - 1) * HP, vl, HP, c, 1)
	end
	for _, y in { 0, HB - 3 } do
		UI.cadre(fond, 0, y, vl, 3, C.or_, 9)
		UI.cadre(fond, 0, if y == 0 then 3 else y - 1, vl, 1, C.encre, 9)
	end
	local halo = UI.imageC(fond, "halo", vl / 2, HB / 2, 2, 2.6)
	local astre = UI.imageC(fond, g.astre, vl / 2, HB + 40, 3, 1.6)
	if nuit then
		astre.ImageColor3 = hex(nuit.couleur)
	end
	Anim.vers(astre, 0.6, { Position = UDim2.fromOffset(vl / 2, HB / 2 - 8) }, Anim.sortie, 0.05)
	Anim.boucle(halo, function(t)
		halo.ImageTransparency = 0.35 + math.sin(t * 4) * 0.15
		return false
	end)

	if genre ~= "jour" then
		-- les insectes traversent le bandeau
		local troupe = { "Fourmi", "Scarabee", "Frelon", "FourmiBraise", "Mante", "Luciole", "Fourmi", "ScarabeeCristal" }
		for i, nom in troupe do
			local im = UI.image(fond, "ins_" .. nom .. "_0", -60, 0, 7)
			local vol = nom == "Frelon" or nom == "Luciole"
			local f0 = 0
			Anim.boucle(im, function(t)
				local f = math.floor(t * 12 + i) % 6
				if f ~= f0 then
					f0 = f
					Dessins.poser(im, "ins_" .. nom .. "_" .. f)
				end
				im.Position = UDim2.fromOffset(-60 - i * 48 + t * (vl + 300) / 1.9, if vol then 4 + math.sin(t * 5 + i) * 6 else HB - 50)
				return false
			end)
		end
	end

	Anim.vers(boite, 0.2, { Size = UDim2.fromOffset(vl, HB) }, Anim.elan)
	UI.son(genre)

	local s = g.mot .. (if numero then " " .. numero else "")
	local total = 0
	for c in string.gmatch(s, ".") do
		total += if c == " " then 14 else Dessins.taille("titre_" .. c) * 2 - 2
	end
	local x, i = (vl - total) / 2, 0
	local yt = if genre == "nuit" then 30 else 28
	for c in string.gmatch(s, ".") do
		if c == " " then
			x += 14
		else
			i += 1
			local l = Dessins.taille("titre_" .. c) * 2
			local im = UI.imageC(fond, "titre_" .. c, x + l / 2, yt, 8 + i, 2)
			Anim.surgir(im, 0.08 + i * 0.03, 0.3, Anim.elan)
			local k = i
			Anim.boucle(im, function(t)
				im.Position = UDim2.fromOffset(im.Position.X.Offset, yt + math.sin(t * 5 - k * 0.7) * 2)
				return false
			end)
			x += l - 2
		end
	end
	local sous = UI.texte(fond, g.sous, vl / 2, (if genre == "nuit" then 53 else 55), C.blanc, 8, "milieu", 20)
	Anim.boucle(sous.cadre, function(t)
		local n = math.max(0, math.floor((t - 0.25) * 110))
		sous.label.MaxVisibleGraphemes = n
		sous.ombre.MaxVisibleGraphemes = n
		return n > 80
	end)
	Anim.apres(boite, 0.2, function()
		Particules.eclat(parent, vl / 2, y0, 30, g.grain, vl * 0.7, 62)
	end)
	Anim.apres(boite, DUREE, function()
		Anim.vers(boite, 0.2, { Size = UDim2.fromOffset(vl, 0) }, Anim.entree, 0, function()
			boite:Destroy()
		end)
	end)
	return DUREE + 0.5
end
