--!strict
-- Le mode construction : on choisit une pièce en bas, puis on clique sur une case au sol.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local vl, vh = menus.vl, menus.vh
	local mb = menus.marges.b
	local cadre = UI.cadre(parent, 0, 0, vl, vh, nil, 5)

	local bandeau = UI.cadre(cadre, vl / 2, -30, 250, 18, nil, 4)
	bandeau.AnchorPoint = Vector2.new(0.5, 0)
	UI.encart(bandeau, 0, 0, 250, 18, 1)
	local consigne = UI.texte(bandeau, "", 125, 6, C.or_, 6, "milieu", 6)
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

	local familles = Donnees.construire
	local COTE = 36
	local lg = math.floor((vl - 226) / (COTE + 2)) * (COTE + 2)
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
	local boutonAmeliorer: UI.Bouton

	-- le prix, avec ce qu'il y a dans le trou ; vert quand on peut payer
	local function prix(cout: { [string]: number })
		couts:ClearAllChildren()
		local x = 0
		for i = #Donnees.ordre, 1, -1 do
			local m = Donnees.ordre[i]
			local n = cout[m]
			if n then
				local a = Etat.v.trou[m] or 0
				local s = a .. "/" .. n
				local l = #s * 6 + 21
				UI.imageC(couts, "obj_" .. m, x - l + 9, 7, 2)
				UI.texte(couts, s, x - l + 19, 5, if a >= n then Color3.fromHex("#b8ff7a") else Color3.fromHex("#ff8a8a"), 6, "gauche", 3)
				x -= l + 5
			end
		end
	end

	local function montrer()
		local ameliore = Etat.v.outil == "ameliorer"
		for k, v in cases do
			v.choisir(not ameliore and k == Etat.v.piece)
		end
		boutonAmeliorer.style(if ameliore then "or_" else "violet")
		if not ameliore then
			consigne.poser("Clique sur une case pour poser")
			nom.poser(Donnees.recettes[Etat.v.piece].nom)
			prix(Donnees.recettes[Etat.v.piece].cout)
			return
		end
		consigne.poser("Clique sur une construction")
		local cible = Etat.v.cible
		local suite = if cible then Donnees.suite[cible] else nil
		if suite then
			nom.poser(Donnees.recettes[suite].nom)
			prix(Donnees.coutAmelioration(suite))
		else
			nom.poser(if cible then "Déjà au maximum" else "Améliorer")
			prix({})
		end
	end

	boutonAmeliorer = UI.bouton(bas, "AMÉLIORER", vl - 128, 12, 118, 24, function()
		Etat.changer("outil", if Etat.v.outil == "ameliorer" then "poser" else "ameliorer")
	end, { style = "violet", icone = "ic_marteau", z = 6, petales = false })
	UI.repere("ameliorer", boutonAmeliorer.cadre)
	UI.bouton(bas, "", vl - 128, 44, 56, 20, function()
		Api.actions.Tourner:emettre()
	end, { style = "violet", icone = "ic_tourner", z = 6 })
	local quitter = UI.bouton(bas, "", vl - 66, 44, 56, 20, function()
		Api.actions.QuitterConstruction:emettre()
		menus.fermer()
	end, { style = "rouge", icone = "ic_croix", z = 6 })
	UI.repere("quitterConstruction", quitter.cadre)

	local onglets: { any } = {}
	local function famille(n: number, garde: boolean?)
		for i, o in onglets do
			o.style(if i == n then "or_" else "violet")
		end
		Etat.v.familleConstruire = familles[n].id
		fen:ClearAllChildren()
		table.clear(cases)
		local liste = familles[n].liste
		for i, r in liste do
			local k = UI.case(fen, (i - 1) * (COTE + 2) + 1, 3, COTE, function()
				Etat.changer("piece", r.id)
				Etat.changer("outil", "poser")
				Api.actions.ChoisirPiece:emettre(r.id)
			end)
			UI.objet(k.contenu, r.image, COTE / 2, COTE / 2, 32)
			cases[r.id] = k
			UI.repere("piece_" .. r.id, k.bouton)
			if i < 14 then
				Anim.surgir(k.bouton, (if garde then 0.3 else 0) + i * 0.03)
			end
		end
		fen.CanvasSize = UDim2.fromOffset(#liste * (COTE + 2), 0)
		fen.CanvasPosition = Vector2.zero
		if not cases[Etat.v.piece] then
			Etat.changer("piece", liste[1].id)
		end
		montrer()
	end
	for i, f in familles do
		onglets[i] = UI.bouton(bas, "", 8 + (i - 1) * 27, 24, 24, 34, function()
			famille(i)
		end, { style = "violet", icone = f.icone, z = 6, petales = false })
		UI.repere("construire_" .. f.id, onglets[i].cadre)
	end
	for _, cle in { "piece", "trou", "outil", "cible" } do
		Etat.quand(cadre, cle, montrer)
	end
	Etat.changer("outil", "poser")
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
