--!strict
-- La table d'assemblage. Ouvert avec "voir" depuis le titre, il sert de catalogue de l'arsenal.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Dessins = require(M.Dessins)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

-- Les armes, murs, tourelles et pièges ont leur vrai modèle ; les matériaux gardent leur dessin
local function image(parent: Frame, r: Donnees.Recette, cote: number, anime: boolean?)
	if r.objet then
		UI.objet(parent, r.image, cote / 2, cote / 2, cote)
	else
		Api.modele3d(parent, r.id, { tourne = if anime then 0.12 else nil, zoom = 1.08 })
	end
end

return function(parent: Frame, menus: any, arg: any)
	local voir = arg == "voir"
	local p = UI.panneau(parent, menus.vl, menus.vh, 400, 214, if voir then "L'ARSENAL" else "TABLE D'ASSEMBLAGE")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)

	local familles: { Donnees.Famille } = {}
	for _, f in Donnees.familles do
		-- murs, tourelles et pièges se posent avec le mode construction : ils ne sont pas à la table
		if if voir then f.id ~= "materiaux" else (f.id == "materiaux" or f.id == "armes") then
			table.insert(familles, f)
		end
	end

	local COTE, COLS = 34, 5
	local titre = UI.texte(c, "", 46, 34, C.rosePale, 8, "gauche", 5)
	local grille, hauteur = UI.liste(c, 44, 47, COLS * (COTE + 2) + 2, 154)
	local fiche = UI.encart(c, 238, 34, 150, 168, 3)
	local cases: { [string]: UI.Case } = {}
	local courant: Donnees.Recette? = nil
	local actualiserFiche = function() end

	local function possible(r: Donnees.Recette): boolean
		for id, n in r.cout do
			if Etat.dispo(id) < n then
				return false
			end
		end
		return true
	end

	-- tout de suite : l'objet est demandé au premier clic, on peut en fabriquer plusieurs à la suite
	local dernier = 0
	local function fabriquer(r: Donnees.Recette, im: GuiObject)
		if os.clock() - dernier < 0.1 then
			return -- un clic qui rebondit
		end
		dernier = os.clock()
		Api.actions.Fabriquer:emettre(r.id)
		UI.son("fabriquer")
		Particules.eclat(fiche, 75, 40, 14, "petale", 40)
		Anim.pulser(im, 0.35)
		local plus = UI.texte(fiche, "+" .. r.donne, 118, 26, C.or_, 16, "milieu", 13)
		Anim.vers(plus.cadre, 0.6, { Position = UDim2.fromOffset(118, 6) }, Anim.sortie, 0, function()
			plus.cadre:Destroy()
		end)
	end

	local function montrer(r: Donnees.Recette)
		courant = r
		Etat.v.atelier.recette = r.id
		for id, k in cases do
			k.choisir(id == r.id)
		end
		fiche:ClearAllChildren()
		local fen = UI.cadre(fiche, 3, 3, 144, 74, nil, 1)
		fen.ClipsDescendants = true
		local rayons = UI.imageC(fen, "rayons_0", 72, 36, 1, 0.75)
		Anim.boucle(rayons, function(t)
			Dessins.poser(rayons, "rayons_" .. math.floor(t * 3) % 2)
			rayons.ImageTransparency = 0.45
			return false
		end)
		UI.bloc(fiche, 45, 68, 60, 7, UI.C.encre, 2)
		UI.bloc(fiche, 46, 68, 58, 5, C.rouge, 3)
		local im = UI.cadre(fiche, 75, 37, 72, 64, nil, 5)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		image(im, r, 64, true)
		Anim.surgir(im)
		Anim.boucle(im, function(t)
			im.Position = UDim2.fromOffset(75, 37 + math.sin(t * 2.4) * 2)
			return false
		end)
		local y = 78
		y += UI.paragraphe(fiche, r.nom, 75, y, 142, C.or_, 8, "milieu", true)
		UI.paragraphe(fiche, r.texte, 75, y, 140, C.mauve, 6, "milieu")

		local couts: { [string]: any } = {}
		local n = 0
		for _, id in Donnees.ordre do
			if r.cout[id] then
				n += 1
			end
		end
		local i = 0
		local yc = if voir then 140 else 131
		for _, id in Donnees.ordre do
			local besoin = r.cout[id]
			if besoin then
				local x = 75 + (i - (n - 1) / 2) * 48
				local boite = UI.cadre(fiche, x, yc, 46, 18, nil, 5)
				boite.AnchorPoint = Vector2.new(0.5, 0.5)
				UI.imageC(boite, "obj_" .. id, 10, 9, 2)
				couts[id] = { besoin = besoin, tx = UI.texte(boite, "", 20, 6, C.blanc, 6, "gauche", 3) }
				Anim.surgir(boite, 0.08 + i * 0.06)
				i += 1
			end
		end
		local bouton: UI.Bouton? = nil
		if not voir then
			bouton = UI.bouton(fiche, "FABRIQUER", if menus.tactile then 10 else 20, if menus.tactile then 140 else 143, if menus.tactile then 130 else 110, if menus.tactile then 21 else 17, function()
				if possible(r) then
					fabriquer(r, im)
				end
			end, { style = "rose", reflet = true, z = 6 })
			UI.repere("fabriquer", bouton.cadre)
		end
		actualiserFiche = function()
			for id, q in couts do
				local a = Etat.dispo(id)
				q.tx.poser(if voir then "x" .. q.besoin else a .. "/" .. q.besoin)
				q.tx.couleur(if voir then C.blanc elseif a >= q.besoin then Color3.fromHex("#b8ff7a") else Color3.fromHex("#ff8a8a"))
			end
			if bouton then
				bouton.actif(possible(r))
			end
		end
		actualiserFiche()
	end

	local onglets: { any } = {}
	local function ouvrirFamille(n: number, debut: boolean?)
		local f = familles[n]
		for i, o in onglets do
			o.style(if i == n then "or_" else "violet")
			Anim.vers(o.cadre, 0.2, { Position = UDim2.fromOffset(if i == n then 14 else 9, 32 + (i - 1) * 32) }, Anim.elan)
		end
		Etat.v.atelier.famille = f.id
		titre.poser(f.nom)
		grille:ClearAllChildren()
		table.clear(cases)
		for i, r in f.liste do
			local x, y = (i - 1) % COLS, (i - 1) // COLS
			local k = UI.case(grille, 1 + x * (COTE + 2), 2 + y * (COTE + 2), COTE, function()
				montrer(r)
			end)
			local place = UI.cadre(k.contenu, 2, 2, COTE - 4, COTE - 4, nil, 2)
			Anim.apres(place, 0.02 * i, function()
				image(place, r, COTE - 4)
			end)
			cases[r.id] = k
			UI.repere("recette_" .. r.id, k.bouton)
			if y < 5 then
				Anim.surgir(k.bouton, (if debut then 0.45 else 0) + (x + y) * 0.03, 0.28)
			end
		end
		hauteur(math.ceil(#f.liste / COLS) * (COTE + 2) + 4)
		montrer(f.liste[1])
	end
	for i, f in familles do
		onglets[i] = UI.bouton(c, "", 9, 32 + (i - 1) * 32, 26, 24, function()
			ouvrirFamille(i)
		end, { style = "violet", icone = f.icone, z = 5, petales = false })
		UI.repere("famille_" .. f.id, onglets[i].cadre)
	end
	ouvrirFamille(1, true)
	menus.onglet = function(d: number): GuiObject
		local n = 1
		for i, f in familles do
			n = if f.id == Etat.v.atelier.famille then i else n
		end
		n = (n - 1 + d) % #familles + 1
		ouvrirFamille(n)
		return onglets[n].cadre
	end
	UI.foyer = cases[familles[1].liste[1].id].bouton
	-- ce qui est dans le trou sert aussi à fabriquer
	for _, cle in { "sac", "trou" } do
		Etat.quand(c, cle, function()
			if courant then
				actualiserFiche()
			end
		end)
	end
	return p.fermer
end
