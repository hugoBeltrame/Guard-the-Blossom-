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
	local occupe = false
	local actualiserFiche = function() end

	local function possible(r: Donnees.Recette): boolean
		for id, n in r.cout do
			if Etat.dispo(id) < n then
				return false
			end
		end
		return true
	end

	-- le marteau frappe trois fois, puis l'objet apparaît
	local function fabriquer(r: Donnees.Recette, im: ImageLabel)
		occupe = true
		local marteau = UI.imageC(fiche, "ic_marteau", 108, 16, 12, 2)
		Anim.boucle(marteau, function(t)
			local coup = (t / 0.28) % 1
			marteau.Rotation = -50 + 95 * (if coup < 0.6 then coup / 0.6 else 1 - (coup - 0.6) / 0.4) ^ 2
			return t > 0.86
		end)
		for i = 1, 3 do
			Anim.apres(fiche, i * 0.28 - 0.1, function()
				UI.son("fabriquer")
				Particules.eclat(fiche, 75, 40, 9, "braise", 24)
				Anim.secouer(im, 3, 0.15)
				if Etat.v.reglages.secousses then
					Anim.secouer(p.racine, 1.5, 0.12)
				end
			end)
		end
		Anim.apres(fiche, 0.9, function()
			marteau:Destroy()
			occupe = false
			Api.actions.Fabriquer:emettre(r.id)
			local eclair = UI.cadre(fiche, 3, 3, 144, 162, C.blanc, 14)
			Anim.vers(eclair, 0.35, { BackgroundTransparency = 1 }, Anim.sortie, 0, function()
				eclair:Destroy()
			end)
			Particules.eclat(fiche, 75, 40, 26, "petale", 40)
			Anim.pulser(im, 0.7)
			actualiserFiche()
			local plus = UI.texte(fiche, "+" .. r.donne, 118, 26, C.or_, 16, "milieu", 13)
			Anim.vers(plus.cadre, 0.9, { Position = UDim2.fromOffset(118, 6) }, Anim.sortie, 0, function()
				plus.cadre:Destroy()
			end)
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
		local im = UI.objet(fiche, r.image, 75, 38, 64, 5)
		Anim.surgir(im)
		Anim.boucle(im, function(t)
			if not occupe then
				im.Position = UDim2.fromOffset(75, 37 + math.sin(t * 2.4) * 2)
			end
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
			bouton = UI.bouton(fiche, "FABRIQUER", 20, 143, 110, 17, function()
				if occupe then
					return
				end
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
				if not occupe then
					montrer(r)
				end
			end)
			UI.objet(k.contenu, r.image, COTE / 2, COTE / 2, 32)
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
			if not occupe then
				ouvrirFamille(i)
			end
		end, { style = "violet", icone = f.icone, z = 5, petales = false })
		UI.repere("famille_" .. f.id, onglets[i].cadre)
	end
	ouvrirFamille(1, true)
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
