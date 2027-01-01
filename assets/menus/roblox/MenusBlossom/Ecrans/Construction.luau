--!strict
-- Le mode construction : on choisit une pièce en bas, puis on montre une case au sol.
local M = script.Parent.Parent
local A = require(M.Ameliorations)
local Anim = require(M.Anim)
local Appareil = require(M.Appareil)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local vl, vh = menus.vl, menus.vh
	local mb, mg, md = menus.marges.b, menus.marges.g, menus.marges.d
	local doigt = menus.tactile
	local manette = Appareil.mode == "manette"
	local cadre = UI.cadre(parent, 0, 0, vl, vh, nil, 5)

	local LB = if manette then 340 else 250
	local bandeau = UI.cadre(cadre, vl / 2, -30, LB, 18, nil, 4)
	bandeau.AnchorPoint = Vector2.new(0.5, 0)
	UI.encart(bandeau, 0, 0, LB, 18, 1)
	local consigne = UI.texte(bandeau, "", LB / 2, 6, C.or_, 6, "milieu", 6)
	Anim.vers(bandeau, 0.45, { Position = UDim2.fromOffset(vl / 2, 52) }, Anim.elan)

	local HB = 84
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
	local lg = math.floor((vl - mg - md - 288) / (COTE + 2)) * (COTE + 2)
	local fen = Instance.new("ScrollingFrame")
	fen.BackgroundTransparency = 1
	fen.BorderSizePixel = 0
	fen.ScrollBarThickness = 0
	fen.ScrollingDirection = Enum.ScrollingDirection.X
	fen.Position = UDim2.fromOffset(mg + 92, 24)
	fen.Size = UDim2.fromOffset(lg, COTE + 6)
	fen.ZIndex = 5
	fen.Selectable = false
	fen.Parent = bas
	local suivre = UI.glissiere(fen, bas, mg + 92, 68, lg, if doigt then 13 else 11, true)
	local nom = UI.texte(bas, "", mg + 94, 10, C.blanc, 8, "gauche", 6)
	-- ce que vise la tourelle montrée : SOL ou AIR
	local VISE = { sol = { "SOL", "#7a4a1e" }, air = { "AIR", "#2a64b8" } } :: { [string]: { string } }
	local function etiquette(ou: Instance, id: string, x: number, y: number, z: number)
		local v = VISE[Donnees.vise[id] or ""]
		if v then
			UI.cadre(ou, x, y, 22, 9, C.encre, z)
			UI.cadre(ou, x + 1, y + 1, 20, 7, Color3.fromHex(v[2]), z)
			UI.texte(ou, v[1], x + 11.5, y + 1, C.blanc, 6, "milieu", z + 1)
		end
	end
	-- « 5/8 » : combien on en a posé, et combien on peut en avoir
	local compteur = UI.cadre(cadre, mg + 8, vh - HB - mb - 20, 102, 16, nil, 5)
	UI.encart(compteur, 0, 0, 102, 16, 1)
	local compte = UI.texte(compteur, "", 51, 5, C.blanc, 6, "milieu", 6)
	local couts = UI.cadre(bas, mg + 92 + lg, 6, 0, 18, nil, 6)

	local cases: { [string]: UI.Case } = {}
	local boutonAmeliorer: UI.Bouton
	local boutonSupprimer: UI.Bouton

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
		local outil = Etat.v.outil
		local pose = outil == "poser"
		local place = Etat.v.poses[Etat.v.familleConstruire]
		compteur.Visible = place ~= nil
		if place then
			compte.poser(`{if Etat.v.familleConstruire == "pieges" then "Pièges" else "Tourelles"} {place.n}/{place.max}`)
			compte.couleur(if place.n < place.max then C.blanc else Color3.fromHex("#ff8a8a"))
		end
		for k, v in cases do
			v.choisir(pose and k == Etat.v.piece)
		end
		boutonAmeliorer.style(if outil == "ameliorer" then "or_" else "violet")
		boutonSupprimer.style(if outil == "supprimer" then "or_" else "rouge")
		if pose then
			consigne.poser(if manette
				then `{menus.touche("frapper")} poser   {menus.touche("precedent")} {menus.touche("suivant")} pièce   {menus.touche("tourner")} tourner   {menus.touche("fermer")} quitter`
				elseif doigt then "Touche une case pour poser"
				else "Clique sur une case pour poser")
			nom.poser(Donnees.recettes[Etat.v.piece].nom)
			prix(Donnees.recettes[Etat.v.piece].cout)
			return
		end
		consigne.poser(if manette
			then `{menus.touche("frapper")} {if outil == "supprimer" then "supprimer" else "améliorer"}   {menus.touche(outil)} poser   {menus.touche("fermer")} quitter`
			elseif doigt then "Touche une construction"
			else "Clique sur une construction")
		local cible = Etat.v.cible
		if outil == "supprimer" then
			-- la touche ou le clic démonte, et le trou récupère 60 % du prix
			nom.poser(if cible then Donnees.recettes[cible].nom else `Supprimer : {math.floor(60 + A.valeur(Etat.v.niveaux, "reprise") * 100 + 0.5)}% rendus`)
			prix({})
			return
		end
		local suite = if cible then Donnees.suite[cible] else nil
		if suite then
			nom.poser(Donnees.recettes[suite].nom)
			if Donnees.rang[suite] then
				consigne.poser(`Amélioration {Donnees.rang[suite]} sur 3`)
			end
			prix(Donnees.coutAmelioration(suite))
		else
			nom.poser(if cible then "Déjà au maximum" else "Améliorer")
			prix({})
		end
	end

	local droite = vl - md - 128
	boutonAmeliorer = UI.bouton(bas, "AMÉLIORER", droite, if doigt then 9 else 12, 118, if doigt then 26 else 24, function()
		Etat.changer("outil", if Etat.v.outil == "ameliorer" then "poser" else "ameliorer")
	end, { style = "violet", icone = "ic_marteau", z = 6, petales = false })
	UI.repere("ameliorer", boutonAmeliorer.cadre)
	local y2, h1, h2 = if doigt then 40 else 43, if doigt then 27 else 24, if doigt then 28 else 24
	boutonSupprimer = UI.bouton(bas, "SUPPRIMER", droite, y2, 118, h2, function()
		Etat.changer("outil", if Etat.v.outil == "supprimer" then "poser" else "supprimer")
	end, { style = "rouge", z = 6, petales = false })
	-- une petite poubelle
	local bac = UI.cadre(boutonSupprimer.corps, 9, h2 / 2 - 6, 10, 12, nil, 8)
	UI.cadre(bac, 3, 0, 4, 2, C.blanc)
	UI.cadre(bac, 0, 2, 10, 2, C.blanc)
	UI.cadre(bac, 1, 5, 8, 7, C.blanc)
	UI.cadre(bac, 3, 6, 1, 5, C.rouge, 2)
	UI.cadre(bac, 6, 6, 1, 5, C.rouge, 2)
	UI.bouton(bas, "", droite - 62, if doigt then 9 else 12, 56, h1, function()
		Api.actions.Tourner:emettre()
	end, { style = "violet", icone = "ic_tourner", z = 6 })
	local quitter = UI.bouton(bas, "", droite - 62, y2, 56, h2, function()
		Api.actions.QuitterConstruction:emettre()
		menus.fermer()
	end, { style = "rouge", icone = "ic_croix", z = 6 })
	UI.repere("quitterConstruction", quitter.cadre)
	if doigt then
		-- la pièce reste où l'on a touché : on avance et on repose sans viser de nouveau
		local ok = UI.bouton(cadre, "OK", vl - md - 74, vh - HB - mb - 46, 64, 34, function()
			Api.construire()
		end, { style = "vert", icone = "ic_coche", taille = 16, z = 6, petales = false })
		UI.repere("poser", ok.cadre)
		-- la barre cache le bouton de saut de Roblox : en voici un autre
		local saut = UI.bouton(cadre, "", vl - md - 116, vh - HB - mb - 46, 36, 34, function()
			Api.sauter()
		end, { style = "violet", z = 6, petales = false })
		UI.imageC(saut.corps, "ic_fleche", 18, 17, 8).Rotation = -90
	elseif manette then
		UI.texte(bas, menus.touche("ameliorer"), droite + 114, 6, C.mauve, 6, "droite", 8)
		UI.texte(bas, menus.touche("tourner"), droite - 10, 6, C.mauve, 6, "droite", 8)
		UI.texte(bas, menus.touche("supprimer"), droite + 114, 68, C.mauve, 6, "droite", 8)
		UI.texte(bas, "< FLÈCHES >", mg + 8, 12, C.mauve, 6, "gauche", 6)
	end

	local onglets: { any } = {}
	local ici = 1
	local function famille(n: number, garde: boolean?)
		ici = n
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
			etiquette(k.contenu, r.id, COTE - 24, COTE - 11, 6)
			cases[r.id] = k
			UI.repere("piece_" .. r.id, k.bouton)
			if i < 14 then
				Anim.surgir(k.bouton, (if garde then 0.3 else 0) + i * 0.03)
			end
		end
		fen.CanvasSize = UDim2.fromOffset(#liste * (COTE + 2), 0)
		fen.CanvasPosition = Vector2.zero
		suivre()
		if not cases[Etat.v.piece] then
			Etat.changer("piece", liste[1].id)
		end
		montrer()
	end
	for i, f in familles do
		onglets[i] = UI.bouton(bas, "", mg + 8 + (i - 1) * 27, 24, 24, 34, function()
			famille(i)
		end, { style = "violet", icone = f.icone, z = 6, petales = false })
		UI.repere("construire_" .. f.id, onglets[i].cadre)
	end
	for _, cle in { "piece", "trou", "outil", "cible", "poses" } do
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

	-- à la manette : RB et LB passent d'une pièce à l'autre, les flèches changent de famille
	menus.pieceSuivante = function(d: number)
		local liste = familles[ici].liste
		local n = 1
		for i, r in liste do
			if r.id == Etat.v.piece then
				n = (i - 1 + d) % #liste + 1
			end
		end
		Etat.changer("piece", liste[n].id)
		Etat.changer("outil", "poser")
		Api.actions.ChoisirPiece:emettre(liste[n].id)
		-- CanvasPosition est en vrais pixels
		fen.CanvasPosition = Vector2.new(math.max(0, (n - 0.5) * (COTE + 2) - lg / 2) * menus.echelle, 0)
	end
	menus.familleSuivante = function(d: number)
		famille((ici - 1 + d) % #familles + 1)
		Etat.changer("outil", "poser")
	end

	return function(fin: () -> ())
		Anim.vers(bandeau, 0.25, { Position = UDim2.fromOffset(vl / 2, -30) }, Anim.entree)
		Anim.vers(bas, 0.25, { Position = UDim2.fromOffset(0, vh + 10) }, Anim.entree, 0, fin)
	end
end
