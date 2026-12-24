--!strict
-- Le mode construction : l'écran reste libre, les pièces défilent en bas.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local vl, vh = menus.vl, menus.vh
	local mb = menus.marges.b
	local cadre = UI.cadre(parent, 0, 0, vl, vh, nil, 5)

	-- coins de visée qui respirent
	for i, s in { { 0, 0, "hg" }, { 1, 0, "hd" }, { 0, 1, "bg" }, { 1, 1, "bd" } } do
		local im = UI.imageC(cadre, "coin_" .. s[3], 0, 0, 2, 2)
		Anim.boucle(im, function(t)
			local e = 30 + math.sin(t * 3) * 3 + 60 * math.exp(-t * 6)
			im.Position = UDim2.fromOffset(vl / 2 + (s[1] :: number * 2 - 1) * e, vh * 0.42 + (s[2] :: number * 2 - 1) * e)
			return false
		end)
	end

	local bandeau = UI.cadre(cadre, vl / 2, -30, 190, 18, nil, 4)
	bandeau.AnchorPoint = Vector2.new(0.5, 0)
	UI.encart(bandeau, 0, 0, 190, 18, 1)
	UI.texte(bandeau, "MODE CONSTRUCTION", 95, 5, C.or_, 8, "milieu", 6)
	Anim.vers(bandeau, 0.45, { Position = UDim2.fromOffset(vl / 2, 52) }, Anim.elan)

	local HB = 74
	local bas = UI.cadre(cadre, 0, vh + 10, vl, HB + mb, nil, 4)
	bas.Active = true
	Anim.vers(bas, 0.45, { Position = UDim2.fromOffset(0, vh - HB - mb) }, Anim.elan)
	UI.cadre(bas, 0, 0, vl, HB + mb + 20, C.encre, 1)
	UI.cadre(bas, 0, 1, vl, 2, C.or_, 2)
	UI.cadre(bas, 0, 3, vl, HB + mb + 20, C.nuit, 2)
	for x = 0, vl, 8 do
		UI.cadre(bas, x, 3, 4, 2, C.nuit2, 3)
	end

	local familles = { Donnees.familles[3], Donnees.familles[4], Donnees.familles[5] }
	local COTE = 36
	local lg = math.floor((vl - 220) / (COTE + 2)) * (COTE + 2)
	local fen = Instance.new("ScrollingFrame")
	fen.BackgroundTransparency = 1
	fen.BorderSizePixel = 0
	fen.ScrollBarThickness = 0
	fen.ScrollingDirection = Enum.ScrollingDirection.X
	fen.Position = UDim2.fromOffset(92, 24)
	fen.Size = UDim2.fromOffset(lg, COTE + 6)
	fen.ZIndex = 5
	fen.Parent = bas
	local nom = UI.texte(bas, "", 94, 10, C.blanc, 8, "gauche", 6)
	local couts = UI.cadre(bas, 92 + lg, 6, 0, 18, nil, 6)

	local cases: { [string]: UI.Case } = {}
	local poser: UI.Bouton

	local function payable(r: Donnees.Recette): boolean
		for id, n in r.cout do
			if (Etat.v.trou[id] or 0) < n then
				return false
			end
		end
		return true
	end

	local function montrer(id: string)
		local r = Donnees.recettes[id]
		for k, v in cases do
			v.choisir(k == id)
		end
		nom.poser(r.nom)
		couts:ClearAllChildren()
		local x = 0
		for i = #Donnees.ordre, 1, -1 do
			local m = Donnees.ordre[i]
			local n = r.cout[m]
			if n then
				local a = Etat.v.trou[m] or 0
				local s = a .. "/" .. n
				local l = #s * 6 + 21
				UI.imageC(couts, "obj_" .. m, x - l + 9, 7, 2)
				UI.texte(couts, s, x - l + 19, 5, if a >= n then Color3.fromHex("#b8ff7a") else Color3.fromHex("#ff8a8a"), 6, "gauche", 3)
				x -= l + 5
			end
		end
		poser.actif(payable(r))
	end

	poser = UI.bouton(bas, "POSER", vl - 116, 12, 80, 24, function()
		local r = Donnees.recettes[Etat.v.piece]
		if payable(r) then
			Api.actions.Poser:emettre(r.id)
			Particules.eclat(cadre, vl / 2, vh * 0.42, 26, "feuille", 50)
			local im = UI.objet(cadre, r.image, vl / 2, vh * 0.42 - 60, 64, 3)
			Anim.vers(im, 0.4, { Position = UDim2.fromOffset(vl / 2, vh * 0.42) }, Anim.rebond, 0, function()
				Particules.eclat(cadre, vl / 2, vh * 0.42 + 24, 16, "cendre", 60)
				Anim.vers(im, 0.4, { ImageTransparency = 1 }, Anim.lineaire, 0.4, function()
					im:Destroy()
				end)
			end)
		end
	end, { style = "vert", icone = "ic_coche", reflet = true, z = 6 })
	UI.bouton(bas, "", vl - 116, 44, 36, 20, function()
		Api.actions.Tourner:emettre()
	end, { style = "violet", icone = "ic_tourner", z = 6 })
	UI.bouton(bas, "", vl - 72, 44, 36, 20, function()
		Api.actions.QuitterConstruction:emettre()
		menus.fermer()
	end, { style = "rouge", icone = "ic_croix", z = 6 })

	local onglets: { any } = {}
	local function famille(n: number, garde: boolean?)
		for i, o in onglets do
			o.style(if i == n then "or_" else "violet")
		end
		fen:ClearAllChildren()
		table.clear(cases)
		local liste = familles[n].liste
		for i, r in liste do
			local k = UI.case(fen, (i - 1) * (COTE + 2) + 1, 3, COTE, function()
				Etat.changer("piece", r.id)
				Api.actions.ChoisirPiece:emettre(r.id)
			end)
			UI.objet(k.contenu, r.image, COTE / 2, COTE / 2, 32)
			cases[r.id] = k
			if i < 14 then
				Anim.surgir(k.bouton, (if garde then 0.3 else 0) + i * 0.03)
			end
		end
		fen.CanvasSize = UDim2.fromOffset(#liste * (COTE + 2), 0)
		fen.CanvasPosition = Vector2.zero
		if not cases[Etat.v.piece] then
			Etat.changer("piece", liste[1].id)
		end
		montrer(Etat.v.piece)
	end
	for i, f in familles do
		onglets[i] = UI.bouton(bas, "", 8 + (i - 1) * 27, 24, 24, 34, function()
			famille(i)
		end, { style = "violet", icone = f.icone, z = 6, petales = false })
	end
	Etat.quand(cadre, "piece", montrer)
	Etat.quand(cadre, "trou", function()
		montrer(Etat.v.piece)
	end)
	local debut = 1
	for i, f in familles do
		for _, r in f.liste do
			if r.id == Etat.v.piece then
				debut = i
			end
		end
	end
	famille(debut, true)

	return function(fin: () -> ())
		Anim.vers(bandeau, 0.25, { Position = UDim2.fromOffset(vl / 2, -30) }, Anim.entree)
		Anim.vers(bas, 0.25, { Position = UDim2.fromOffset(0, vh + 10) }, Anim.entree, 0, fin)
	end
end
