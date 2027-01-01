--!strict
-- Le carnet des insectes : à gauche des cartes à collectionner, à droite la fiche de celui qu'on choisit.
local M = script.Parent.Parent
local A = require(M.Ameliorations)
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local SousMenu = require(M.SousMenu)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

type Genre = "sol" | "air" | "boss"
local function genre(d: any): Genre
	return if d.boss then "boss" elseif d.vole then "air" else "sol"
end
-- le décor derrière chacun, du haut vers le bas, puis le sol et son herbe
local FONDS = {
	sol = { "#2c5a5a", "#34706a", "#3f8872", "#54a079" },
	air = { "#2b4a92", "#3a63b4", "#4f83cf", "#74a9e2" },
	boss = { "#3c1030", "#651a3c", "#922a42", "#c04a48" },
	inconnu = { "#2a1f5a", "#332769", "#3d3079", "#483a8a" },
} :: { [string]: { string } }
local SOLS = {
	sol = { "#2f7a3a", "#6fd33f" }, air = { "#dfeeff", "#ffffff" }, boss = { "#4a1a2c", "#8a3040" }, inconnu = { "#231950", "#5a48a6" },
} :: { [string]: { string } }
local BORDS = { sol = "#5aa04a", air = "#4f86d8", boss = "#d8485a" } :: { [string]: string }

local FILTRES = { { "tous", "TOUS" }, { "sol", "AU SOL" }, { "air", "VOLANTS" }, { "boss", "BOSS" } }
local STATS = { { "vie", "VIE", "#ff6a7a" }, { "degats", "FORCE", "#ffb347" }, { "allure", "VITESSE", "#6ad0ff" } }

local function decor(ou: Instance, l: number, h: number, quel: string, sol: number)
	local b = FONDS[quel]
	local pas = math.ceil(h / #b)
	for i, c in b do
		local y = (i - 1) * pas
		UI.cadre(ou, 0, y, l, math.min(pas, h - y), hex(c), 1)
	end
	if quel ~= "air" then
		UI.cadre(ou, 0, h - sol, l, sol, hex(SOLS[quel][1]), 2)
		UI.cadre(ou, 0, h - sol, l, 2, hex(SOLS[quel][2]), 2)
	end
end

return function(parent: Frame, menus: any)
	-- dans le lobby, c'est une page de l'index, à côté de l'arsenal ; depuis l'écran titre, il s'ouvre seul
	local lobby = Api.base() == nil
	local p = UI.panneau(parent, menus.vl, menus.vh, 424, 220, if lobby then "INDEX" else "CRÉATURES")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local doigt = menus.tactile

	-- combien on en a découvert
	local xc = 300
	local compte = UI.texte(c, "", xc, 13, C.or_, 8)
	UI.cadre(c, xc - 1, 23, 74, 5, C.encre, 2)
	local jauge = UI.cadre(c, xc, 24, 0, 3, C.vert, 3)
	if lobby then
		SousMenu.poser(c, menus, "index", "carnet")
	end

	local LC, HC, PAR = 64, 60, 3
	local yl = if doigt then 53 else 49
	local liste, hauteur = UI.liste(c, 12, yl, PAR * (LC + 3), 212 - yl)
	local fiche = UI.encart(c, 228, 33, 184, 179, 3)
	type Carte = { n: number, bouton: TextButton, choisir: (boolean) -> (), montrer: () -> () }
	local cartes: { Carte } = {}
	local choix = 1
	local filtre = "tous"

	local function pastille(ou: Instance, s: string, x: number, y: number, couleur: string, z: number): number
		local l = (utf8.len(s) or 0) * 6 + 7
		UI.cadre(ou, x, y, l, 11, C.encre, z)
		UI.cadre(ou, x + 1, y + 1, l - 2, 9, hex(couleur), z)
		UI.texte(ou, s, x + l / 2 + 0.5, y + 2, C.blanc, 6, "milieu", z + 1)
		return l + 3
	end

	local function montrer(n: number)
		local d = Donnees.insectes[n]
		local g = genre(d)
		local connu = Etat.v.decouverts[d.id] == true
		choix = n
		for _, k in cartes do
			k.choisir(k.n == n)
		end
		fiche:ClearAllChildren()

		-- la scène
		local LS, HS = 178, 92
		local fen = UI.cadre(fiche, 3, 3, LS, HS, nil, 1)
		fen.ClipsDescendants = true
		decor(fen, LS, HS, if connu then g else "inconnu", 18)
		UI.imageC(fen, if g == "boss" then "halo_rose" else "halo", LS / 2, 44, 2, 1.5)
		local bouge: { any } = {}
		if connu then
			for i = 1, 9 do
				-- l'herbe défile sous les pattes, les nuages sous les ailes
				bouge[i] = if g == "air"
					then UI.cadre(fen, 0, 12 + (i * 29) % 66, 14 + i % 3 * 6, 3, hex(if i % 2 == 0 then "#cfe4ff" else "#a9cbf2"), 2)
					else UI.cadre(fen, 0, HS - 14 + (i * 5) % 11, 6, 2, hex(if g == "boss" then "#7a2a3a" elseif i % 2 == 0 then "#4fae3a" else "#245f30"), 3)
			end
		end
		local y0 = if d.vole then 44 else 49
		if not d.vole then
			local ombre = UI.cadre(fen, LS / 2, HS - 13, 62, 4, hex("#0f1f1c"), 3)
			ombre.AnchorPoint = Vector2.new(0.5, 0)
			ombre.BackgroundTransparency = 0.5
		end
		local im = UI.cadre(fen, LS / 2, y0, LS, 84, nil, 5)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		Api.modele3d(im, d.id, if connu then { anim = "Marche", face = 38, haut = 0.26, zoom = 1.5 } else { ombre = true, nuance = hex("#5c4a9c"), face = 38, haut = 0.26, zoom = 1.5 })
		if connu then
			Anim.boucle(im, function(t)
				im.Position = UDim2.fromOffset(LS / 2, y0 + (if d.vole then math.sin(t * 2.6) * 4 else 0))
				for i, q in bouge do
					local y = q.Position.Y.Offset
					q.Position = UDim2.fromOffset((i * 47 - t * (if g == "air" then 60 else 42)) % (LS + 40) - 24, y)
				end
				return false
			end)
			Particules.pluie(fen, LS, HS - 10, if d.boss then "braise" else "luciole", 5, 6)
		else
			UI.texte(fen, "?", LS / 2, 28, C.mauve, 32, "milieu", 7)
		end

		UI.texte(fiche, if connu then d.nom else "???", 92, 99, if d.boss and connu then hex("#ff9a9a") else C.or_, 8, "milieu")
		-- ce qu'il est
		local mots: { { string } } = { if d.vole then { "VOLE", "#2a64b8" } else { "AU SOL", "#7a4a1e" } }
		if d.boss then
			table.insert(mots, { "BOSS", "#b3283c" })
		end
		if d.fort then
			table.insert(mots, { "FORT", "#8a4fd0" })
		end
		local lt = -3
		for _, m in mots do
			lt += #m[1] * 6 + 10
		end
		local x = 92 - lt / 2
		for _, m in mots do
			x += pastille(fiche, m[1], x, 111, m[2], 2)
		end

		if not connu then
			UI.paragraphe(fiche, if d.mode then `Tue-le une première fois : il arrive en difficulté {string.lower(Donnees.mode[d.mode].nom)}.` else "Tue cet insecte une première fois pour le découvrir.", 92, 128, 172, C.blanc, 6, "milieu")
			UI.texte(fiche, "Récompense", if doigt then 36 else 46, if doigt then 163 else 160, C.mauve, 6)
			UI.piece(fiche, 116, if doigt then 166 else 163, 4)
			UI.texte(fiche, "+" .. A.decouverte(d), 124, if doigt then 162 else 159, C.or_, 8)
			return
		end
		-- vie, force et vitesse, sur huit crans
		local stats: any = Api.insecte(d.id)
		for i, s in STATS do
			local y = 116 + i * 10
			UI.texte(fiche, s[2], 10, y, C.mauve, 6)
			local plein = math.clamp(math.round((stats[s[1]] or 0) * 8), 1, 8)
			for k = 1, 8 do
				local cran = UI.cadre(fiche, (if menus.tactile then 63 else 58) + (k - 1) * 7, y, 6, 6, if k <= plein then hex(s[3]) else C.nuit2, 2)
				if k <= plein then
					Anim.surgir(cran, 0.05 * k)
				end
			end
		end
		-- ce qu'il laisse tomber
		UI.texte(fiche, "BUTIN", 147, 126, C.mauve, 6, "milieu")
		for i, id in d.butin do
			local b = UI.imageC(fiche, "obj_" .. id, 147 + (i - (#d.butin + 1) / 2) * 20, 143, 4)
			Anim.surgir(b, 0.15 + i * 0.08)
		end
		UI.paragraphe(fiche, d.texte, 92, 158, 172, C.blanc, 6, "milieu")
	end

	local function remplir()
		liste:ClearAllChildren()
		table.clear(cartes)
		local n = 0
		for i, d in Donnees.insectes do
			local g = genre(d)
			if filtre ~= "tous" and filtre ~= g then
				continue
			end
			local x, y = n % PAR, n // PAR
			n += 1
			local b = Instance.new("TextButton")
			b.Name, b.Text, b.AutoButtonColor = "Carte", "", false
			b.BackgroundTransparency, b.BorderSizePixel = 1, 0
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Position = UDim2.fromOffset(x * (LC + 3) + LC / 2 + 1, y * (HC + 3) + HC / 2 + 1)
			b.Size = UDim2.fromOffset(LC, HC)
			b.ZIndex = 2
			b.Parent = liste
			local _, bord = UI.bloc(b, 0, 0, LC, HC, hex(BORDS[g]), 1)
			local fen = UI.cadre(b, 2, 2, LC - 4, HC - 4, nil, 2)
			fen.ClipsDescendants = true
			local pose = false
			local carte: Carte = {
				n = i, bouton = b,
				choisir = function(oui: boolean)
					bord(if oui then C.or_ elseif Etat.v.decouverts[d.id] then hex(BORDS[g]) else C.violet)
				end,
				montrer = function() end,
			}
			carte.montrer = function()
				local connu = Etat.v.decouverts[d.id] == true
				if pose == connu and fen:FindFirstChild("Cadre3d") then
					return
				end
				pose = connu
				fen:ClearAllChildren()
				decor(fen, LC - 4, HC - 4, if connu then g else "inconnu", 11)
				local im = UI.cadre(fen, 0, if d.vole then 1 else 4, LC - 4, HC - 8, nil, 5)
				im.Name = "Cadre3d"
				if connu and d.fort then
					pastille(fen, "FORT", 1, 1, "#8a4fd0", 6)
				elseif connu and d.boss then
					UI.imageC(fen, "ic_couronne", 10, 9, 6, 0.75)
				end
				if not connu then
					UI.texte(fen, "?", LC - 13, HC - 17, C.mauve, 8, "gauche", 7)
				end
				-- un par image : les cinquante d'un coup bloqueraient l'ouverture
				Anim.apres(im, 0.02 * n, function()
					Api.modele3d(im, d.id, { face = 34, haut = 0.28, zoom = 1.45, ombre = not connu, nuance = hex("#4c3c88") })
				end)
			end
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
				montrer(i)
			end)
			table.insert(cartes, carte)
			carte.montrer()
			if n <= 9 then
				Anim.surgir(b, 0.05 * n)
			end
		end
		hauteur(math.ceil(n / PAR) * (HC + 3) + 1)
	end

	local onglets: { [string]: UI.Bouton } = {}
	local function filtrer(quoi: string)
		filtre = quoi
		for id, b in onglets do
			b.style(if id == quoi then "or_" else "violet")
		end
		remplir()
		-- la fiche montre un insecte de cette page
		local garde = cartes[1].n
		for _, k in cartes do
			garde = if k.n == choix then choix else garde
		end
		montrer(garde)
	end
	for i, f in FILTRES do
		onglets[f[1]] = UI.bouton(c, f[2], 12 + ({ 0, 42, 98, 156 })[i], if doigt then 32 else 33, ({ 40, 54, 56, 50 })[i], if doigt then 18 else 13, function()
			filtrer(f[1])
		end, { style = "violet", taille = 6, petales = false })
	end
	menus.onglet = function(d: number): GuiObject
		local n = 1
		for i, f in FILTRES do
			n = if f[1] == filtre then i else n
		end
		local id = FILTRES[(n - 1 + d) % #FILTRES + 1][1]
		filtrer(id)
		return onglets[id].cadre
	end
	local function actualiser()
		local n = 0
		for _, d in Donnees.insectes do
			if Etat.v.decouverts[d.id] then
				n += 1
			end
		end
		compte.poser(n .. "/" .. #Donnees.insectes)
		jauge.Size = UDim2.fromOffset(72 * n / #Donnees.insectes, 3)
		for _, k in cartes do
			k.montrer()
		end
		montrer(choix)
	end
	filtrer("tous")
	UI.foyer = cartes[1].bouton
	Etat.quand(c, "decouverts", actualiser)
	actualiser()
	return p.fermer
end
