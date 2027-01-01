--!strict
-- Le cadeau du jour : sept cases, un gros lot le jour 2 et le jour 7. Un jour manqué ne fait rien perdre.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local Styles = require(M.Styles)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

return function(parent: Frame, menus: any)
	local L = 448
	local p = UI.panneau(parent, menus.vl, menus.vh, L, 196, "CADEAU DU JOUR")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	-- l'autre page : les cadeaux de temps de jeu
	local temps = UI.bouton(c, "TEMPS DE JEU", 12, 12, 94, if menus.tactile then 18 else 14, function()
		menus.ouvrir("temps")
	end, { style = "vert", taille = 6, petales = false })
	Anim.boucle(temps.cadre, function(t)
		temps.cadre.Rotation = if menus.tempsPret() then math.sin(t * 9) * 3 * math.max(0, math.sin(t * 2)) else 0
		return false
	end)
	local info = Etat.v.cadeau
	local cases: { Frame } = {}
	local x = 11
	local pris: { Frame } = {}
	local centres: { Vector2 } = {}
	local places: { Vector2 } = {}
	for i, lot in Styles.cadeaux do
		local gros = lot.box ~= nil
		local l, h = if gros then 94 else 43, if gros then 98 else 78
		local y = 38 + (98 - h) / 2
		local f = UI.cadre(c, x, y, l, h, nil, if gros then 5 else 4)
		cases[i], centres[i] = f, Vector2.new(x + l / 2, y + h / 2)
		if gros then
			-- les gros lots rayonnent
			local halo = UI.imageC(f, "halo_rose", l / 2, h / 2, 0, 1.5)
			Anim.boucle(halo, function(t)
				halo.ImageTransparency = 0.35 + math.sin(t * 3 + i) * 0.2
				return false
			end)
		end
		UI.encart(f, 0, 0, l, h, 1)
		if gros then
			-- un fond bien à eux, traversé par un reflet
			local tons = if i == 2 then { "#7a2a9c", "#b03cc0", "#e25fd0" } else { "#a8371a", "#dc6a1c", "#f5a52e" }
			local fond = UI.cadre(f, 2, 2, l - 4, h - 4, hex(tons[1]), 4)
			fond.ClipsDescendants = true
			UI.cadre(fond, 0, 32, l - 4, h - 36, hex(tons[2]), 1)
			UI.cadre(fond, 0, 62, l - 4, h - 66, hex(tons[3]), 1)
			for k, large in { 14, 5 } do
				local reflet = UI.cadre(fond, 0, -20, large, h + 40, C.blanc, 2)
				reflet.BackgroundTransparency, reflet.Rotation = 0.72, 18
				Anim.boucle(reflet, function(t)
					reflet.Position = UDim2.fromOffset(-40 + (t * 70 + i * 30) % 220 + k * 16, -20)
					return false
				end)
			end
		end
		UI.cadre(f, 2, 2, l - 4, 13, hex(if gros then "#2c1238" else "#38276a"), 5)
		UI.texte(f, (if gros then "JOUR " else "J") .. i, l / 2, 5, if gros then C.blanc else C.mauve, 8, "milieu", 6)
		if gros then
			Api.modele3d(UI.cadre(f, 4, 16, l - 8, 44, nil, 6), lot.box :: string, { anim = "Repos" })
			UI.texte(f, Skins.parBox[lot.box :: string].nom, l / 2, 64, C.blanc, UI.tient(Skins.parBox[lot.box :: string].nom, l - 4), "milieu", 6)
			local mot = UI.texte(f, "GROS LOT !", l / 2, 80, C.or_, 8, "milieu", 6)
			Anim.boucle(mot.cadre, function(t)
				mot.cadre.Position = UDim2.fromOffset(l / 2, 80 - math.abs(math.sin(t * 3 + i)) * 3)
				return false
			end)
		else
			for k = 0, math.min(2, lot.pieces // 60) do
				UI.piece(f, l / 2 - 6 + k * 6, 40 - (k % 2) * 6, 6 + k)
			end
			UI.texte(f, "+" .. lot.pieces, l / 2, 58, C.or_, 8, "milieu", 6)
		end
		-- déjà pris : la case s'éteint
		local voile = UI.cadre(f, 0, 0, l, h, nil, 9)
		local noir = UI.cadre(voile, 2, 2, l - 4, h - 4, C.noir, 1)
		noir.BackgroundTransparency = 0.4
		UI.objet(voile, "ic_coche", l / 2, h / 2, 22, 2)
		pris[i] = voile
		Anim.surgir(f, 0.35 + i * 0.05)
		places[i] = Vector2.new(f.Position.X.Offset, f.Position.Y.Offset)
		x += l + 4
	end

	local bas = UI.cadre(c, 0, 140, L, 50, nil, 6)
	UI.texte(bas, "Un jour manqué ? Rien n'est perdu, la suite t'attend.", L / 2, 36, C.mauve, 6, "milieu")
	local prendre = UI.bouton(bas, "PRENDRE", L / 2 - 80, 4, 160, 24, function()
		Api.actions.PrendreCadeau:emettre()
	end, { style = "rose", taille = 16, reflet = true })
	UI.foyer = prendre.cadre
	local attente = UI.texte(bas, "", L / 2, 12, C.blanc, 8, "milieu")
	local recu = os.clock()
	local function actualiser()
		info = Etat.v.cadeau
		recu = os.clock()
		for i, v in pris do
			-- le tour vient de se finir : on montre les sept cases cochées jusqu'à demain
			local fini = info ~= nil and not info.pret and info.jour == 1
			v.Visible = info ~= nil and (i < info.jour or fini)
		end
		prendre.cadre.Visible = info ~= nil and info.pret
		attente.cadre.Visible = info == nil or not info.pret
	end
	Etat.quand(c, "cadeau", actualiser)
	actualiser()
	Anim.boucle(bas, function(t)
		if not info then
			attente.poser("Ton cadeau arrive...")
		elseif not info.pret then
			local s = math.max(0, math.floor(info.attente - (os.clock() - recu)))
			attente.poser(string.format("Prochain cadeau dans %02d:%02d:%02d", s // 3600, s // 60 % 60, s % 60))
		else
			-- la case du jour appelle le clic
			for i, f in cases do
				if t <= 1.2 or i ~= info.jour then
					f.Rotation = 0
				elseif Styles.cadeaux[i].box then
					-- une case penchée ne coupe plus ses reflets : les gros lots sautillent
					f.Position = UDim2.fromOffset(places[i].X, places[i].Y - math.abs(math.sin(t * 6)) * 4 * math.max(0, math.sin(t * 2)))
				else
					f.Rotation = math.sin(t * 9) * 2.5 * math.max(0, math.sin(t * 2))
				end
			end
		end
		return false
	end)

	-- le serveur l'a donné : ça éclate
	menus.cadeau = function(jour: number, pieces: number)
		local f = cases[jour]
		if not f or not f.Parent then
			return
		end
		f.Rotation = 0
		Anim.pulser(f, 0.35)
		local cx, cy = centres[jour].X, centres[jour].Y
		for n = 0, 2 do
			Anim.apres(c, n * 0.18, function()
				Particules.eclat(c, cx, cy, if jour == 2 or jour == 7 then 40 else 18, "petale", 90)
			end)
		end
		local bande = UI.cadre(c, 0, 82, L, 28, C.encre, 29)
		bande.BackgroundTransparency = 0.15
		Anim.vers(bande, 0.4, { BackgroundTransparency = 1 }, Anim.lineaire, 1.3, function()
			bande:Destroy()
		end)
		local box = Styles.cadeaux[jour].box
		local plus = UI.texte(c, if box then Skins.parBox[box].nom .. " !" else `+{pieces} PIÈCES !`, L / 2, 96, C.or_, 16, "milieu", 30)
		Anim.surgir(plus.cadre, 0, 0.4)
		Anim.vers(plus.cadre, 1.4, { Position = UDim2.fromOffset(L / 2, 90) }, Anim.sortie, 0.3, function()
			plus.cadre:Destroy()
		end)
	end
	return p.fermer
end
