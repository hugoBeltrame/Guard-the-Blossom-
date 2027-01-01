--!strict
-- La table d'assemblage. Ouvert avec "voir" depuis le titre ou le lobby, il sert de catalogue de l'arsenal.
-- À gauche des cartes, à droite la fiche de l'objet choisi avec ses vrais chiffres (Api.arsenal).
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local SousMenu = require(M.SousMenu)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

-- le décor derrière chaque genre d'objet, du haut vers le bas, puis le bord de sa carte
local GENRES = {
	melee = { nom = "MÊLÉE", bord = "#d8485a", fond = { "#3c1636", "#5a1f42", "#7c2c4c", "#a04254" } },
	distance = { nom = "DISTANCE", bord = "#4f86d8", fond = { "#1f2f6e", "#2b4a92", "#3a66b4", "#5688cf" } },
	magie = { nom = "MAGIE", bord = "#a86ae8", fond = { "#2c1a66", "#432688", "#5e37a8", "#8052c8" } },
	bombe = { nom = "BOMBE", bord = "#f08a3a", fond = { "#4a2320", "#74381f", "#a05424", "#c97a30" } },
	soutien = { nom = "SOUTIEN", bord = "#5ab86a", fond = { "#173f48", "#1f5a58", "#2c7866", "#479a74" } },
	sol = { nom = "VISE LE SOL", bord = "#5aa04a", fond = { "#22484c", "#2c6058", "#3a7a62", "#529a70" } },
	air = { nom = "VISE LE CIEL", bord = "#4f86d8", fond = { "#2b4a92", "#3a63b4", "#4f83cf", "#74a9e2" } },
	piege = { nom = "PIÈGE", bord = "#c98a3a", fond = { "#3a2a24", "#574030", "#76583a", "#997646" } },
	mur = { nom = "MUR", bord = "#8f88b8", fond = { "#2a2850", "#3b3968", "#504e82", "#6c6a9c" } },
	materiau = { nom = "MATÉRIAU", bord = "#6a5ab8", fond = { "#2a1f5a", "#332769", "#3d3079", "#483a8a" } },
} :: { [string]: { nom: string, bord: string, fond: { string } } }

local function decor(ou: Instance, l: number, h: number, genre: string)
	local b = GENRES[genre].fond
	local pas = math.ceil(h / #b)
	for i, c in b do
		local y = (i - 1) * pas
		UI.cadre(ou, 0, y, l, math.min(pas, h - y), hex(c), 1)
	end
end

local function pastille(ou: Instance, s: string, x: number, y: number, couleur: string, z: number): number
	local l = (utf8.len(s) or 0) * 6 + 7
	UI.cadre(ou, x, y, l, 11, C.encre, z)
	UI.cadre(ou, x + 1, y + 1, l - 2, 9, hex(couleur), z)
	UI.texte(ou, s, x + l / 2 + 0.5, y + 2, C.blanc, 6, "milieu", z + 1)
	return l + 3
end

-- Les armes, murs, tourelles et pièges ont leur vrai modèle ; les matériaux gardent leur dessin
local function image(parent: Frame, r: Donnees.Recette, max: number, options: any)
	if r.objet then
		UI.objet(parent, r.image, parent.Size.X.Offset / 2, parent.Size.Y.Offset / 2, max)
	else
		Api.modele3d(parent, r.id, options)
	end
end

return function(parent: Frame, menus: any, arg: any)
	local voir = arg == "voir" or Api.base() ~= "jeu"
	-- dans le lobby, c'est une page de l'index, à côté des créatures
	local lobby = Api.base() == nil
	local p = UI.panneau(parent, menus.vl, menus.vh, 424, 220, if lobby then "INDEX" elseif voir then "L'ARSENAL" else "TABLE D'ASSEMBLAGE")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	if lobby then
		SousMenu.poser(c, menus, "index", "atelier")
	end
	local doigt = menus.tactile

	local familles: { Donnees.Famille } = {}
	for _, id in if voir then { "armes", "tourelles", "pieges", "murs" } else { "materiaux", "armes" } do
		-- murs, tourelles et pièges se posent avec le mode construction : ils ne sont pas à la table
		for _, f in Donnees.familles do
			if f.id == id then
				table.insert(familles, f)
			end
		end
	end

	local LC, HC, PAR = 64, 60, 3
	local yl = if doigt then 53 else 49
	local liste, hauteur = UI.liste(c, 12, yl, PAR * (LC + 3), 212 - yl)
	local fiche = UI.encart(c, 228, 33, 184, 179, 3)
	type Carte = { bouton: TextButton, choisir: (boolean) -> (), actualiser: () -> () }
	local cartes: { [string]: Carte } = {}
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
		Particules.eclat(fiche, 92, 36, 14, "petale", 40)
		Anim.pulser(im, 0.35)
		local plus = UI.texte(fiche, "+" .. r.donne, 146, 26, C.or_, 16, "milieu", 13)
		Anim.vers(plus.cadre, 0.6, { Position = UDim2.fromOffset(146, 6) }, Anim.sortie, 0, function()
			plus.cadre:Destroy()
		end)
	end

	local function montrer(r: Donnees.Recette)
		courant = r
		Etat.v.atelier.recette = r.id
		for id, k in cartes do
			k.choisir(id == r.id)
		end
		fiche:ClearAllChildren()
		local info: any = Api.arsenal(r.id)
		local genre = GENRES[info.genre] or GENRES.materiau

		-- la scène : l'objet tourne sur son socle
		local LS, HS = 178, 64
		local fen = UI.cadre(fiche, 3, 3, LS, HS, nil, 1)
		fen.ClipsDescendants = true
		decor(fen, LS, HS, info.genre)
		UI.imageC(fen, "halo", LS / 2, 30, 2, 1.3)
		UI.cadre(fen, LS / 2 - 36, HS - 9, 72, 9, C.encre, 3)
		UI.cadre(fen, LS / 2 - 35, HS - 8, 70, 8, hex(genre.bord), 3)
		UI.cadre(fen, LS / 2 - 35, HS - 8, 70, 2, C.blanc, 3).BackgroundTransparency = 0.6
		local im = UI.cadre(fen, LS / 2, 30, LS - 40, 58, nil, 5)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		image(im, r, 40, { tourne = 0.14, zoom = 1.12 })
		Anim.surgir(im)
		Anim.boucle(im, function(t)
			im.Position = UDim2.fromOffset(LS / 2, 29 + math.sin(t * 2.4) * 1.5)
			return false
		end)
		Particules.pluie(fen, LS, HS - 8, "luciole", 4, 6)

		UI.texte(fiche, r.nom, 92, 71, C.or_, if (utf8.len(r.nom) or 0) > 20 then 6 else 8, "milieu")
		local mots: { { string } } = { { genre.nom, genre.bord } }
		for _, m in info.mots do
			table.insert(mots, m)
		end
		local lt = -3
		for _, m in mots do
			lt += (utf8.len(m[1]) or 0) * 6 + 10
		end
		local x = 92 - lt / 2
		for _, m in mots do
			x += pastille(fiche, m[1], x, 82, m[2], 2)
		end

		-- ses vrais chiffres, sur huit crans
		for i, s in info.stats do
			local y = 88 + i * 10
			UI.texte(fiche, s.nom, 9, y, C.mauve, 6)
			local plein = math.clamp(math.round(s.part * 8), 1, 8)
			for k = 1, 8 do
				local cran = UI.cadre(fiche, 62 + (k - 1) * 7, y, 6, 6, if k <= plein then hex(s.couleur) else C.nuit2, 2)
				if k <= plein then
					Anim.surgir(cran, 0.03 * k)
				end
			end
			UI.texte(fiche, s.texte, 177, y, C.blanc, 6, "droite")
		end
		if #info.stats == 0 then
			UI.paragraphe(fiche, r.texte, 92, 104, 168, C.blanc, 6, "milieu", true)
		end

		local couts: { [string]: any } = {}
		local n = 0
		for _, id in Donnees.ordre do
			if r.cout[id] then
				n += 1
			end
		end
		local i = 0
		for _, id in Donnees.ordre do
			local besoin = r.cout[id]
			if besoin then
				local boite = UI.cadre(fiche, 92 + (i - (n - 1) / 2) * 52, if voir then 147 else 146, 50, 18, nil, 5)
				boite.AnchorPoint = Vector2.new(0.5, 0.5)
				UI.imageC(boite, "obj_" .. id, 11, 9, 2)
				couts[id] = { besoin = besoin, tx = UI.texte(boite, "", 21, 6, C.blanc, 6, "gauche", 3) }
				Anim.surgir(boite, 0.08 + i * 0.06)
				i += 1
			end
		end
		local bouton: UI.Bouton? = nil
		if voir then
			if #info.stats > 0 then
				UI.paragraphe(fiche, r.texte, 92, 158, 172, C.mauve, 6, "milieu", true)
			end
		else
			bouton = UI.bouton(fiche, "FABRIQUER", if doigt then 14 else 32, 156, if doigt then 156 else 120, if doigt then 20 else 18, function()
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
				q.tx.couleur(if voir then C.blanc elseif a >= q.besoin then hex("#b8ff7a") else hex("#ff8a8a"))
			end
			if bouton then
				bouton.actif(possible(r))
			end
		end
		actualiserFiche()
	end

	local onglets: { UI.Bouton } = {}
	local function ouvrirFamille(n: number)
		local f = familles[n]
		for i, o in onglets do
			o.style(if i == n then "or_" else "violet")
		end
		Etat.v.atelier.famille = f.id
		liste:ClearAllChildren()
		table.clear(cartes)
		for i, r in f.liste do
			local info: any = Api.arsenal(r.id)
			local bordure = hex((GENRES[info.genre] or GENRES.materiau).bord)
			local b = Instance.new("TextButton")
			b.Name, b.Text, b.AutoButtonColor = "Carte", "", false
			b.BackgroundTransparency, b.BorderSizePixel = 1, 0
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Position = UDim2.fromOffset((i - 1) % PAR * (LC + 3) + LC / 2 + 1, (i - 1) // PAR * (HC + 3) + HC / 2 + 1)
			b.Size = UDim2.fromOffset(LC, HC)
			b.ZIndex = 2
			b.Parent = liste
			local _, bord = UI.bloc(b, 0, 0, LC, HC, bordure, 1)
			local fen = UI.cadre(b, 2, 2, LC - 4, HC - 4, nil, 2)
			fen.ClipsDescendants = true
			decor(fen, LC - 4, HC - 4, info.genre)
			local place = UI.cadre(fen, 2, if info.court then 4 else 2, LC - 8, HC - 8, nil, 5)
			-- un par image : tous d'un coup bloqueraient l'ouverture
			Anim.apres(place, 0.02 * i, function()
				image(place, r, 38, { zoom = 1.05 })
			end)
			if info.court then
				-- le chiffre qui compte, sans ouvrir la fiche
				pastille(fen, info.court, 1, HC - 16, "#1c1440", 7)
			end
			-- plus sombre tant qu'il manque quelque chose pour la fabriquer
			local manque = UI.cadre(fen, 0, 0, LC - 4, HC - 4, C.encre, 6)
			manque.BackgroundTransparency = 0.5
			manque.Visible = false
			local function survol()
				Anim.vers(b, 0.12, { Size = UDim2.fromOffset(LC + 2, HC + 2) }, Anim.elan)
			end
			local function repos()
				Anim.vers(b, 0.12, { Size = UDim2.fromOffset(LC, HC) })
			end
			b.MouseEnter:Connect(survol)
			b.SelectionGained:Connect(survol)
			b.MouseLeave:Connect(repos)
			b.SelectionLost:Connect(repos)
			b.Activated:Connect(function()
				UI.son("clic")
				montrer(r)
			end)
			local carte: Carte = {
				bouton = b,
				choisir = function(oui: boolean)
					bord(if oui then C.or_ else bordure)
				end,
				actualiser = function()
					manque.Visible = not voir and not possible(r)
				end,
			}
			cartes[r.id] = carte
			carte.actualiser()
			UI.repere("recette_" .. r.id, b)
			if i <= 9 then
				Anim.surgir(b, 0.04 * i)
			end
		end
		hauteur(math.ceil(#f.liste / PAR) * (HC + 3) + 1)
		montrer(f.liste[1])
	end
	local xo = 12
	for i, f in familles do
		local l = (utf8.len(f.nom) or 0) * (if doigt then 7 else 6) + 10
		onglets[i] = UI.bouton(c, string.upper(f.nom), xo, if doigt then 32 else 33, l, if doigt then 18 else 13, function()
			ouvrirFamille(i)
		end, { style = "violet", taille = 6, petales = false })
		UI.repere("famille_" .. f.id, onglets[i].cadre)
		xo += l + 3
	end
	ouvrirFamille(1)
	menus.onglet = function(d: number): GuiObject
		local n = 1
		for i, f in familles do
			n = if f.id == Etat.v.atelier.famille then i else n
		end
		n = (n - 1 + d) % #familles + 1
		ouvrirFamille(n)
		return onglets[n].cadre
	end
	UI.foyer = cartes[familles[1].liste[1].id].bouton
	-- ce qui est dans le trou sert aussi à fabriquer
	for _, cle in { "sac", "trou" } do
		Etat.quand(c, cle, function()
			if courant then
				actualiserFiche()
			end
			for _, k in cartes do
				k.actualiser()
			end
		end)
	end
	return p.fermer
end
