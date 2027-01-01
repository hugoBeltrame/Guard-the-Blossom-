--!strict
-- L'inventaire du lobby : tous ses skins, ses animaux et ses fleurs, avec le nombre de chacun.
-- À droite, l'objet choisi : on l'équipe, ou on le recycle contre des pièces.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
local Api = require(M.Api)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local SousMenu = require(M.SousMenu)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C
local hex = Color3.fromHex

local FILTRES = { { "tout", "TOUT" }, { "skin", "SKINS" }, { "compagnon", "ANIMAUX" }, { "fleur", "FLEURS" } }

local function nombre(id: string): number
	return (if Etat.v.styles[id] then 1 else 0) + (Etat.v.doubles[id] or 0)
end
local function porte(o: Skins.Objet): boolean
	local p = Etat.v.porte
	if o.genre == "skin" then
		return p["skin_" .. (o.arme :: string)] == o.theme
	end
	return p[o.genre] == o.id or o.genre == "compagnon" and p.compagnon2 == o.id and (Etat.v.credits.Compagnon2 or 0) > 0
end

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 424, 220, "INVENTAIRE")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local doigt = menus.tactile
	SousMenu.poser(c, menus, "inventaire", "inventaire")
	UI.piece(c, 312, 17, 4)
	local solde = UI.texte(c, "", 320, 13, C.or_, 8)

	local LC, HC, PAR = 64, 60, 3
	local yl = if doigt then 53 else 49
	local liste, hauteur = UI.liste(c, 12, yl, PAR * (LC + 3), 212 - yl)
	local fiche = UI.encart(c, 228, 33, 184, 179, 3)
	type Carte = { objet: Skins.Objet, bouton: TextButton, actualiser: () -> () }
	local cartes: { Carte } = {}
	local filtre: string = Etat.v.familleInventaire
	local choix: string? = nil
	local montre = "" -- ce que la fiche dessine en ce moment

	local montrer: (Skins.Objet?) -> ()
	local function vide(texte: string)
		fiche:ClearAllChildren()
		montre = ""
		UI.paragraphe(fiche, texte, 92, 62, 160, C.mauve, 8, "milieu", true)
		UI.foyer = UI.bouton(fiche, "BOUTIQUE", 42, 146, 100, 20, function()
			menus.ouvrir("styles")
		end, { style = "or_", petales = false }).cadre
	end

	function montrer(o: Skins.Objet?)
		choix = if o then o.id else nil
		for _, k in cartes do
			k.actualiser()
		end
		if not o then
			vide(if filtre == "compagnon" then "Tu n'as pas encore d'animal. Il s'en cache dans les box de la boutique !"
				elseif filtre == "fleur" then "Tu n'as pas encore de fleur. Elles sont dans la boutique !"
				else "Rien ici pour l'instant. Ouvre des box dans la boutique !")
			return
		end
		local n, equipe = nombre(o.id), porte(o)
		local cle = `{o.id} {n} {equipe}`
		if cle == montre then
			return
		end
		local meme = string.match(montre, "^%S+") == o.id
		montre = cle
		fiche:ClearAllChildren()
		local rang = Skins.rangs[o.rang]
		local LS, HS = 178, 88
		local fen = UI.cadre(fiche, 3, 3, LS, HS, nil, 1)
		fen.ClipsDescendants = true
		Vignette.decor(fen, LS, HS, o.rang)
		UI.imageC(fen, "halo", LS / 2, 40, 2, 1.5)
		UI.cadre(fen, LS / 2 - 41, HS - 10, 82, 10, C.encre, 3)
		UI.cadre(fen, LS / 2 - 40, HS - 9, 80, 9, hex(rang.couleur), 3)
		UI.cadre(fen, LS / 2 - 40, HS - 9, 80, 2, C.blanc, 3).BackgroundTransparency = 0.5
		local im = UI.cadre(fen, LS / 2, 40, LS - 30, 78, nil, 5)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		local vue = Vignette.modele(im, fiche, o, if o.genre == "skin" then { tourne = 0.14, zoom = 1.1 } else { zoom = 1.35 })
		if not meme then
			Anim.surgir(im)
			if o.genre == "compagnon" then
				vue.jouer("Joie", "Repos")
			end
		end
		Particules.pluie(fen, LS, HS - 10, "petale", 4, 6)
		if n > 1 then
			local x = UI.texte(fen, "x" .. n, LS - 8, 7, C.or_, 16, "droite", 8)
			Anim.surgir(x.cadre, 0.1)
		end

		UI.texte(fiche, o.nom, 92, 95, hex(rang.couleur), 8, "milieu")
		local mots = { { rang.nom, ({ "#4c8a2a", "#2a64b8", "#7a3cc0", "#b8701a" })[o.rang] } }
		if o.lie then
			table.insert(mots, { "EXCLUSIF " .. o.lie, "#b3283c" })
		end
		local lt = -3
		for _, m in mots do
			lt += (utf8.len(m[1]) or 0) * 6 + 10
		end
		local x = 92 - lt / 2
		for _, m in mots do
			x += Vignette.pastille(fiche, m[1], x, 106, m[2], 2)
		end
		if o.genre == "compagnon" then
			UI.texte(fiche, `Griffe {o.style.griffe}   Butin à {o.style.flair} pas`, 92, 122, C.mauve, 6, "milieu")
		else
			UI.texte(fiche, if o.genre == "fleur" then "Tu ressors d'une fleur" else "Juste pour le style", 92, 122, C.mauve, 6, "milieu")
		end

		local h = if doigt then 20 else 17
		local mettre = UI.bouton(fiche, if equipe then "ENLEVER" else "ÉQUIPER", 14, 133, 156, h, function()
			if o.genre == "skin" then
				Api.actions.Skin:emettre(o.theme, o.arme)
			else
				Api.actions.Style:emettre(o.id)
			end
		end, { style = if equipe then "violet" else "vert", petales = false, reflet = not equipe })
		local valeur = Skins.valeur(o)
		local y = 133 + h + 4
		if not valeur then
			UI.texte(fiche, "Il est lié à toi pour toujours", 92, y + 6, C.mauve, 6, "milieu")
			return
		end
		-- recycler : un seul d'abord ; le dernier demande une confirmation
		local function recycler(quoi: string, bx: number, l: number, combien: number)
			local sur = combien < n
			local b: UI.Bouton
			b = UI.bouton(fiche, quoi, bx, y, l, h, function()
				if not sur then
					sur = true
					b.texte("SÛR ?")
					b.style("rouge")
					return
				end
				Api.actions.Recycler:emettre(o.id, combien)
				Particules.eclat(fiche, bx + l / 2, y, 14, "petale", 40)
				b.actif(false)
			end, { style = "orange", taille = UI.tient(quoi, l - 4), petales = false })
		end
		if n > 1 then
			recycler(`RECYCLER +{valeur}`, 6, 84, 1)
			recycler(`DOUBLES +{valeur * (n - 1)}`, 93, 85, n - 1)
		else
			recycler(`RECYCLER : +{valeur} PIÈCES`, 14, 156, 1)
		end
		if meme then
			UI.foyer = mettre.cadre
		end
	end

	local function remplir()
		liste:ClearAllChildren()
		table.clear(cartes)
		local miens: { Skins.Objet } = {}
		for _, o in Skins.objets do
			if Etat.v.styles[o.id] and (filtre == "tout" or o.genre == filtre) then
				table.insert(miens, o)
			end
		end
		-- ce qu'on porte d'abord ; ensuite, les plus rares
		local rangs: { [string]: number } = {}
		for i, o in miens do
			rangs[o.id] = i - (if porte(o) then 1000 else 0)
		end
		table.sort(miens, function(a: Skins.Objet, b: Skins.Objet)
			return rangs[a.id] < rangs[b.id]
		end)
		for i, o in miens do
			local couleur = hex(Skins.rangs[o.rang].couleur)
			local b = Instance.new("TextButton")
			b.Name, b.Text, b.AutoButtonColor = "Carte", "", false
			b.BackgroundTransparency, b.BorderSizePixel = 1, 0
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Position = UDim2.fromOffset((i - 1) % PAR * (LC + 3) + LC / 2 + 1, (i - 1) // PAR * (HC + 3) + HC / 2 + 1)
			b.Size = UDim2.fromOffset(LC, HC)
			b.ZIndex = 2
			b.Parent = liste
			local _, bord = UI.bloc(b, 0, 0, LC, HC, couleur, 1)
			local fen = UI.cadre(b, 2, 2, LC - 4, HC - 4, nil, 2)
			fen.ClipsDescendants = true
			Vignette.decor(fen, LC - 4, HC - 4, o.rang)
			local place = UI.cadre(fen, 2, 2, LC - 8, HC - 8, nil, 5)
			-- un par image, et seulement les premiers tout de suite
			Anim.apres(place, 0.025 * i, function()
				Vignette.modele(place, liste, o)
			end)
			local n = UI.texte(fen, "", LC - 7, HC - 14, C.or_, 8, "droite", 8)
			local coche = UI.cadre(fen, 1, 1, 0, 0, nil, 8)
			UI.objet(coche, "ic_coche", 7, 7, 12, 8)
			local carte: Carte = {
				objet = o, bouton = b,
				actualiser = function()
					local k = nombre(o.id)
					n.poser(if k > 1 then "x" .. k else "")
					coche.Visible = porte(o)
					bord(if choix == o.id then C.or_ else couleur)
				end,
			}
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
				montrer(o)
			end)
			table.insert(cartes, carte)
			if i <= 9 then
				Anim.surgir(b, 0.03 * i)
			end
		end
		hauteur(math.ceil(#miens / PAR) * (HC + 3) + 1)
		local garde: Skins.Objet? = miens[1]
		for _, o in miens do
			if o.id == choix then
				garde = o
			end
		end
		if cartes[1] then
			UI.foyer = cartes[1].bouton
		end
		montre = ""
		montrer(garde)
	end

	local onglets: { [string]: UI.Bouton } = {}
	local function filtrer(quoi: string)
		filtre = quoi
		Etat.v.familleInventaire = quoi
		for id, b in onglets do
			b.style(if id == quoi then "or_" else "violet")
		end
		remplir()
	end
	for i, f in FILTRES do
		onglets[f[1]] = UI.bouton(c, f[2], 12 + ({ 0, 40, 86, 144 })[i], if doigt then 32 else 33, ({ 38, 44, 56, 50 })[i], if doigt then 18 else 13, function()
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
	-- plusieurs valeurs arrivent ensemble : on ne redessine qu'une fois
	local attend = false
	local function actualiser()
		if attend then
			return
		end
		attend = true
		task.defer(function()
			attend = false
			if not c.Parent then
				return
			end
			solde.poser(tostring(Etat.v.pieces))
			local n = 0
			for _, o in Skins.objets do
				if Etat.v.styles[o.id] and (filtre == "tout" or o.genre == filtre) then
					n += 1
				end
			end
			if n ~= #cartes then
				remplir()
				return
			end
			for _, k in cartes do
				if k.objet.id == choix then
					montrer(k.objet)
					break
				end
			end
		end)
	end
	for _, cle in { "pieces", "styles", "doubles", "porte" } do
		Etat.quand(c, cle, actualiser)
	end
	solde.poser(tostring(Etat.v.pieces))
	filtrer(filtre)
	return p.fermer
end
