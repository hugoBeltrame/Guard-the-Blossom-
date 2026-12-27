--!strict
-- Le carnet des insectes : chacun marche ou vole dans son petit décor de nuit.
local M = script.Parent.Parent
local A = require(M.Ameliorations)
local Anim = require(M.Anim)
local Api = require(M.Api)
local Dessins = require(M.Dessins)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 400, 214, "CARNET DES INSECTES")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local COTE = 36
	local liste, hauteur = UI.liste(c, 12, 34, 4 * (COTE + 2) + 2, 168)
	local fiche = UI.encart(c, 178, 34, 210, 168, 3)
	local cases: { any } = {}
	local choix = 1
	local compte = UI.texte(c, "", 14, 15, C.rosePale, 8)

	local function montrer(n: number)
		local d = Donnees.insectes[n]
		for i, k in cases do
			k.choisir(i == n)
		end
		choix = n
		fiche:ClearAllChildren()
		if not Etat.v.decouverts[d.id] then
			-- jamais tué : on ne montre rien de lui
			UI.cadre(fiche, 3, 3, 204, 98, hex("#17114a"), 1)
			local q = UI.texte(fiche, "?", 105, 26, C.mauve, 48, "milieu", 4)
			Anim.boucle(q.cadre, function(t)
				q.cadre.Position = UDim2.fromOffset(105, 26 + math.sin(t * 2.4) * 4)
				return false
			end)
			UI.texte(fiche, "???", 105, 108, C.or_, 8, "milieu")
			UI.paragraphe(fiche, if d.mode then `Tue-le une première fois : il arrive en difficulté {string.lower(Donnees.mode[d.mode].nom)}.` else "Tue cet insecte une première fois pour le découvrir.", 105, 123, 190, C.blanc, 6, "milieu")
			UI.texte(fiche, "Récompense", 58, 151, C.mauve, 6)
			UI.piece(fiche, 130, 154, 4)
			UI.texte(fiche, "+" .. A.decouverte(d), 138, 150, C.or_, 8)
			return
		end
		local fen = UI.cadre(fiche, 3, 3, 204, 98, nil, 1)
		fen.ClipsDescendants = true
		for i, h in { "#17114a", "#231866", "#35207f", "#5a2f9a", "#8a3fa0" } do
			UI.cadre(fen, 0, (i - 1) * 18, 204, 18, hex(h), 1)
		end
		UI.imageC(fen, "lune", 168, 24, 2)
		UI.imageC(fen, if d.boss then "halo_rose" else "halo", 100, 44, 2, 1.4)
		-- le sol défile sous les pattes
		local solF = UI.cadre(fen, 0, 82, 204, 16, hex("#2f7a3a"), 3)
		UI.cadre(solF, 0, 0, 204, 2, hex("#6fd33f"), 1)
		local touffes: { any } = {}
		for i = 1, 10 do
			touffes[i] = UI.cadre(solF, 0, 2 + (i * 5) % 11, 6, 2, if i % 2 == 0 then hex("#4fae3a") else hex("#245f30"), 2)
		end
		local cote = if d.boss then 144 else 96
		local y0 = if d.vole then 40 else 50
		local ombre = UI.cadre(fen, 100, 84, 56, 4, hex("#143a22"), 4)
		ombre.AnchorPoint = Vector2.new(0.5, 0)
		local dessin = Dessins.existe("ins_" .. d.id .. "_0")
		local im: GuiObject
		if dessin then
			im = UI.imageC(fen, "ins_" .. d.id .. "_0", -80, y0, 5, cote / 48)
		else
			-- les derniers insectes n'ont pas de dessin : on montre leur modèle
			im = UI.cadre(fen, -80, y0, cote, cote, nil, 5)
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			Api.modele3d(im, d.id, { anim = "Marche", face = 60, zoom = 1.1 })
		end
		local f0 = 0
		local x = -80
		Anim.boucle(im, function(t, dt)
			x += (100 - x) * math.min(1, dt * 5)
			local f = math.floor(t * (if d.vole then 16 else 11)) % 6
			if dessin and f ~= f0 then
				f0 = f
				Dessins.poser(im :: ImageLabel, "ins_" .. d.id .. "_" .. f)
			end
			im.Position = UDim2.fromOffset(x, y0 + (if d.vole then math.sin(t * 2.6) * 6 else 0))
			ombre.Position = UDim2.fromOffset(x, 84)
			for i, g in touffes do
				g.Position = UDim2.fromOffset((i * 47 - t * 46) % 220 - 10, 2 + (i * 5) % 11)
			end
			return false
		end)
		Particules.pluie(fen, 204, 80, "luciole", 6, 6)

		UI.texte(fiche, d.nom, 105, 108, if d.boss then hex("#ff8a8a") else C.or_, 8, "milieu")
		local infos = { if d.vole then "Vole" else "Marche" }
		if d.boss then
			table.insert(infos, "Boss")
		end
		if d.fort then
			table.insert(infos, "Version forte")
		end
		UI.texte(fiche, table.concat(infos, " - "), 105, 121, C.rosePale, 6, "milieu")
		UI.paragraphe(fiche, d.texte, 105, 132, 196, C.blanc, 6, "milieu")
		UI.texte(fiche, "Butin", 14, 152, C.mauve, 6)
		for i, id in d.butin do
			local b = UI.imageC(fiche, "obj_" .. id, 38 + i * 20, 154, 4)
			Anim.surgir(b, 0.2 + i * 0.1)
		end
	end

	for i, d in Donnees.insectes do
		local x, y = (i - 1) % 4, (i - 1) // 4
		local k: any = UI.case(liste, 1 + x * (COTE + 2), 2 + y * (COTE + 14), COTE, function()
			montrer(i)
		end)
		local dessin = Dessins.existe("ins_" .. d.id .. "_0")
		local im: GuiObject = if dessin then UI.objet(k.contenu, "ins_" .. d.id .. "_0", COTE / 2, COTE / 2, 36) else UI.cadre(k.contenu, 1, 1, COTE - 2, COTE - 2)
		local inconnu = UI.texte(k.contenu, "?", COTE / 2, COTE / 2 - 8, C.gris, 16, "milieu", 4)
		k.montrer = function()
			local connu = Etat.v.decouverts[d.id] == true
			im.Visible, inconnu.cadre.Visible = connu, not connu
			if connu and not dessin and #im:GetChildren() == 0 then
				Api.modele3d(im, d.id, { face = -26 })
			end
		end
		-- la vignette s'anime au survol
		local survol = false
		k.bouton.MouseEnter:Connect(function()
			if not dessin then
				return
			end
			survol = true
			Anim.boucle(im, function(t)
				Dessins.poser(im :: ImageLabel, "ins_" .. d.id .. "_" .. math.floor(t * 12) % 6)
				return not survol
			end)
		end)
		k.bouton.MouseLeave:Connect(function()
			survol = false
		end)
		if d.boss then
			UI.texte(liste, "BOSS", 1 + x * (COTE + 2) + COTE / 2, 4 + y * (COTE + 14) + COTE, hex("#ff8a8a"), 6, "milieu")
		end
		cases[i] = k
		Anim.surgir(k.bouton, 0.45 + (x + math.min(y, 4)) * 0.05)
	end
	UI.foyer = cases[1].bouton
	hauteur(math.ceil(#Donnees.insectes / 4) * (COTE + 14) + 2)
	local function actualiser()
		local n = 0
		for i, d in Donnees.insectes do
			cases[i].montrer()
			if Etat.v.decouverts[d.id] then
				n += 1
			end
		end
		compte.poser(n .. "/" .. #Donnees.insectes)
		montrer(choix)
	end
	Etat.quand(c, "decouverts", actualiser)
	actualiser()
	return p.fermer
end
