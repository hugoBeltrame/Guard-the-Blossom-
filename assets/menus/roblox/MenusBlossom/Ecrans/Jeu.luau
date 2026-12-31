--!strict
-- L'écran pendant la partie : vie du sakura, jour et nuit, ressources, barre rapide.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Config = require(M.Config)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Equipe = require(M.Equipe)
local Particules = require(M.Particules)
local SousMenu = require(M.SousMenu)
local UI = require(M.UI)
local UserInputService = game:GetService("UserInputService")
local C = UI.C
local hex = Color3.fromHex

return function(parent: Frame, menus: any)
	local vl, vh = menus.vl, menus.vh
	local doigt = menus.tactile -- sur téléphone : gros boutons, et un bouton pour frapper
	local mg, mh, md, mb = menus.marges.g, menus.marges.h, menus.marges.d, menus.marges.b
	local cadre = UI.cadre(parent, 0, 0, vl, vh)

	-- sur téléphone, les compteurs sont plus petits : l'écran est au jeu
	local function petit(f: Instance, k: number)
		if doigt then
			local e = Instance.new("UIScale")
			e.Scale = k
			e.Parent = f
		end
	end

	-- bord rouge quand l'arbre est touché
	local alerte = UI.cadre(cadre, 0, 0, vl, vh, nil, 1)
	local bords: { any } = {}
	for i = 0, 3 do
		local e = 4 - i
		for _, r in { { 0, i * 4, vl, 4 }, { 0, vh - 4 - i * 4, vl, 4 }, { i * 4, 0, 4, vh }, { vl - 4 - i * 4, 0, 4, vh } } do
			local f = UI.cadre(alerte, r[1], r[2], r[3], r[4], hex("#ff2a3a"))
			f.BackgroundTransparency = 1
			table.insert(bords, { f = f, e = e })
		end
	end
	local choc = 0
	Anim.boucle(alerte, function(t, dt)
		choc = math.max(0, choc - dt * 1.6)
		local faible = if Etat.v.vie < 0.3 then 0.25 + 0.2 * math.sin(t * 5) else 0
		local k = math.max(choc, faible)
		for _, b in bords do
			b.f.BackgroundTransparency = 1 - k * b.e / 5
		end
		return false
	end)

	------------------------------------------------------------ vie du sakura
	local vie = UI.cadre(cadre, mg + 5, -60, 170, 44, nil, 3)
	petit(vie, 0.75)
	Anim.vers(vie, 0.6, { Position = UDim2.fromOffset(mg + 5, mh + 4) }, Anim.elan, 0.1)
	local med = UI.cadre(vie, 20, 21, 40, 40, nil, 4)
	med.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.imageC(med, "halo_rose", 20, 20, 1, 0.75)
	UI.encart(med, 0, 0, 40, 40, 2)
	UI.image(med, "mini_sakura", 4, 4, 5)
	local fenMort = UI.cadre(med, 4, 4, 32, 0, nil, 6)
	fenMort.ClipsDescendants = true
	UI.image(fenMort, "mini_sakura_mort", 0, 0)
	UI.texte(vie, "SAKURA", 50, 5, C.rosePale, 8)
	local pct = UI.texte(vie, "100%", 154, 5, C.or_, 8, "droite")
	local barre = UI.encart(vie, 42, 16, 114, 14, 2)
	local segs: { any } = {}
	for i = 1, 18 do
		local s = UI.cadre(barre, 3 + (i - 1) * 6, 3, 5, 8, C.rose, 2)
		UI.cadre(s, 0, 0, 5, 2, C.rosePale, 2)
		UI.cadre(s, 0, 6, 5, 2, hex("#b34bc9"), 2)
		segs[i] = s
	end
	local nbSegs = 18
	Anim.boucle(barre, function(t)
		-- une vague de lumière parcourt la barre
		for i, s in segs do
			if i <= nbSegs then
				local k = math.max(0, math.sin(t * 3 - i * 0.35)) ^ 6
				s.BackgroundColor3 = C.rose:Lerp(C.blanc, k * 0.8)
			end
		end
		return false
	end)
	local function vieChange(v: number, avant: number?)
		pct.poser(math.ceil(v * 100) .. "%")
		pct.couleur(if v < 0.3 then hex("#ff5a5a") else C.or_)
		local n = math.ceil(v * 18)
		for i, s in segs do
			if i <= n then
				s.Visible = true
			elseif s.Visible then
				s.Visible = false
				local x = 3 + (i - 1) * 6
				-- le morceau perdu se décroche et tombe
				local m = UI.cadre(barre, x, 3, 5, 8, C.blanc, 8)
				local vx = math.random(-20, 20)
				Anim.boucle(m, function(t)
					m.Position = UDim2.fromOffset(x + vx * t, 3 - 40 * t + 170 * t * t)
					m.BackgroundTransparency = math.max(0, t * 1.6 - 0.6)
					if t > 1 then
						m:Destroy()
						return true
					end
					return false
				end)
			end
		end
		nbSegs = n
		Anim.vers(fenMort, 0.5, { Size = UDim2.fromOffset(32, math.floor(32 * (1 - v))) })
		if avant and v < avant then
			choc = 1
			Particules.eclat(med, 20, 20, 12, "petale", 30)
			if Etat.v.reglages.secousses then
				Anim.secouer(med, 3, 0.4)
			end
		elseif avant and v > avant then
			Anim.pulser(med, 0.2)
			Particules.eclat(med, 20, 30, 10, "luciole", 30)
		end
	end
	Etat.quand(cadre, "vie", vieChange)
	vieChange(Etat.v.vie)

	------------------------------------------------------------ jour et nuit
	local lc = 132
	local cad = UI.cadre(cadre, vl / 2, -50, lc, 46, nil, 3)
	cad.AnchorPoint = Vector2.new(0.5, 0)
	petit(cad, 0.8)
	Anim.vers(cad, 0.6, { Position = UDim2.fromOffset(vl / 2, 4) }, Anim.elan, 0.2)
	local piste = UI.encart(cad, 0, 0, lc, 30, 2)
	local ciel = UI.cadre(piste, 3, 3, lc - 6, 24, nil, 1)
	ciel.ClipsDescendants = true
	local bandes: { any } = {}
	for i = 1, 6 do
		bandes[i] = UI.cadre(ciel, 0, (i - 1) * 4, lc - 6, 4, C.violet, 1)
	end
	local JOUR = { hex("#5a2fd0"), hex("#8b3ff0"), hex("#b95cf0"), hex("#e07ae0"), hex("#ffa0b8"), hex("#ffc08a") }
	local NUIT = { hex("#0d0a2c"), hex("#17114a"), hex("#231866"), hex("#35207f"), hex("#4d2a92"), hex("#6a359c") }
	local etoiles: { any } = {}
	for i = 1, 9 do
		etoiles[i] = UI.cadre(ciel, (i * 37) % (lc - 8), (i * 11) % 15, 1, 1, C.blanc, 2)
	end
	local astreJ = UI.imageC(ciel, "soleil", 0, 0, 3, 0.4)
	local astreN = UI.imageC(ciel, "lune", 0, 0, 3, 0.4)
	-- collines au premier plan
	for x = 0, lc - 8, 4 do
		local hh = 3 + math.floor(2.5 * math.sin(x * 0.11) + 2.5)
		UI.cadre(ciel, x, 24 - hh, 4, hh, hex("#2f8a3a"), 4)
		UI.cadre(ciel, x, 24 - hh, 4, 1, hex("#8be04a"), 5)
	end
	UI.encart(cad, lc / 2 - 54, 29, 108, 14, 1)
	local titreJour = UI.texte(cad, "", lc / 2, 32, C.blanc, 8, "milieu", 8)
	local minuteur = UI.texte(cad, "", lc / 2 + 49, 32, C.or_, 8, "droite", 8)
	local k = if Etat.v.nuit then 1 else 0
	Anim.boucle(ciel, function(t, dt)
		k += ((if Etat.v.nuit then 1 else 0) - k) * math.min(1, dt * 2)
		for i, b in bandes do
			b.BackgroundColor3 = JOUR[i]:Lerp(NUIT[i], k)
		end
		for i, e in etoiles do
			e.BackgroundTransparency = 1 - k * (0.6 + 0.4 * math.sin(t * 3 + i))
		end
		local x = 6 + Etat.v.temps * (lc - 18)
		local y = 16 - math.sin(Etat.v.temps * math.pi) * 9
		astreJ.Position = UDim2.fromOffset(x, y + k * 30)
		astreN.Position = UDim2.fromOffset(x, y + (1 - k) * 30)
		return false
	end)
	local infoNuit = UI.cadre(cad, lc / 2, 51, 76, 14, nil, 1)
	infoNuit.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.encart(infoNuit, 0, 0, 76, 14, 1)
	UI.objet(infoNuit, "ic_insecte", 9, 7, 14, 6)
	local reste = UI.texte(infoNuit, "", 44, 3, hex("#ff9a9a"), 8, "milieu", 6)
	local function jourChange()
		local r = if Etat.v.nuit then nil else Etat.v.reste
		titreJour.poser((if Etat.v.nuit then "NUIT " else "JOUR ") .. Etat.v.jour)
		-- à côté, le temps qu'il reste avant la nuit
		titreJour.cadre.Position = UDim2.fromOffset(lc / 2 - (if r then 21 else 0), 32)
		minuteur.poser(if r then string.format("%d:%02d", r // 60, r % 60) else "")
		minuteur.couleur(if r and r <= 20 then hex("#ff5a5a") else C.or_)
		if r and r <= 20 then
			Anim.pulser(minuteur.cadre, 0.3)
		end
		infoNuit.Visible = Etat.v.nuit
	end
	-- le jour, un bouton pour lancer la nuit sans attendre
	local toucheNuit = menus.touche("nuit")
	local motNuit = if toucheNuit then `PASSER LE JOUR ({toucheNuit})` else "PASSER LE JOUR"
	local lp = if toucheNuit and #toucheNuit > 1 then 148 else 134
	local passer = UI.bouton(cad, motNuit, lc / 2 - lp / 2, 47, lp, if doigt then 22 else 16, function()
		Api.actions.PasserJour:emettre()
	end, { style = "violet", icone = "lune", taille = 6, z = 6, petales = false })
	UI.repere("nuit", passer.cadre)
	local function passerChange()
		local v = Etat.v.votes
		passer.cadre.Visible = not Etat.v.nuit and (Etat.v.tuto == nil or Etat.v.tuto.nuit == true)
		passer.texte(if v then `PASSER LE JOUR {v.pour}/{v.total}` else motNuit)
	end
	for _, cle in { "nuit", "votes", "tuto" } do
		Etat.quand(cadre, cle, passerChange)
	end
	passerChange()
	-- la nuit spéciale, annoncée dès le matin
	local ls = if doigt then 176 else 150
	local badge = UI.cadre(cad, lc / 2, 0, ls, 13, nil, 1)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	UI.encart(badge, 0, 0, ls, 13, 1)
	local motBadge = UI.texte(badge, "", ls / 2, 4, C.blanc, 6, "milieu", 6)
	local function badgeChange()
		local s = if Etat.v.special then Donnees.speciales[Etat.v.special] else nil
		badge.Visible = s ~= nil
		badge.Position = UDim2.fromOffset(lc / 2, if Etat.v.nuit then 61 elseif doigt then 75 else 69)
		if s then
			motBadge.poser((if Etat.v.nuit then "" else "Ce soir : ") .. s.nom)
			motBadge.couleur(hex(s.couleur):Lerp(C.blanc, 0.45))
		end
	end
	Etat.quand(cadre, "special", function()
		badgeChange()
		Anim.pulser(badge, 0.3)
	end)
	Etat.quand(cadre, "nuit", badgeChange)
	badgeChange()
	local function insectesChange(n: number, avant: number?)
		reste.poser(n .. "/" .. Etat.v.insectesTotal)
		if avant and n < avant then
			Anim.pulser(infoNuit, 0.15)
		end
	end
	Etat.quand(cadre, "jour", jourChange)
	Etat.quand(cadre, "reste", jourChange)
	Etat.quand(cadre, "nuit", function(v)
		jourChange()
		if v then
			Anim.surgir(infoNuit, 0.3)
		end
	end)
	Etat.quand(cadre, "insectes", insectesChange)
	jourChange()
	insectesChange(Etat.v.insectes)

	------------------------------------------------------------ joueurs et ressources
	-- les têtes et leur vie, juste au-dessus des ressources
	Equipe(cadre, vl - md - 5, mh + 4)
	local yr, pas = mh + 38, if doigt then 14 else 19
	local puces: { [string]: any } = {}
	for i, id in Donnees.base do
		local p = UI.cadre(cadre, vl + 70, yr + (i - 1) * pas, 58, 16, nil, 3)
		petit(p, 0.75)
		Anim.vers(p, 0.5, { Position = UDim2.fromOffset(vl - md - (if doigt then 48 else 63), yr + (i - 1) * pas) }, Anim.elan, 0.25 + i * 0.07)
		UI.encart(p, 6, 1, 52, 14, 1)
		local ic = UI.imageC(p, "obj_" .. id, 7, 8, 6)
		local tx = UI.texte(p, "0", 53, 4, C.blanc, 8, "droite", 6)
		puces[id] = { p = p, ic = ic, tx = tx, vu = Etat.compte(id) }
		tx.poser(tostring(Etat.compte(id)))
	end
	Etat.quand(cadre, "sac", function()
		for id, q in puces do
			local n = Etat.compte(id)
			if n ~= q.vu then
				local d = n - q.vu
				local de = q.vu
				q.vu = n
				Anim.pulser(q.ic, 0.5)
				-- le nombre défile
				Anim.boucle(q.p, function(t)
					local f = math.min(1, t / 0.4)
					q.tx.poser(tostring(math.floor(de + (n - de) * f + 0.5)))
					return f >= 1 or q.vu ~= n
				end)
				local plus = UI.texte(q.p, (if d > 0 then "+" else "") .. d, -4, 4, if d > 0 then hex("#b8ff7a") else hex("#ff8a8a"), 8, "droite", 9)
				Anim.vers(plus.cadre, 0.9, { Position = UDim2.fromOffset(-14, 4) }, Anim.sortie, 0, function()
					plus.cadre:Destroy()
				end)
			end
		end
	end)

	------------------------------------------------------------ barre rapide
	local N, COTE = 6, if doigt then 30 else 28
	local lb = N * (COTE + 2)
	local rapide = UI.cadre(cadre, vl / 2, vh + 10, lb, COTE, nil, 3)
	rapide.AnchorPoint = Vector2.new(0.5, 0)
	Anim.vers(rapide, 0.6, { Position = UDim2.fromOffset(vl / 2, vh - mb - COTE - 7) }, Anim.elan, 0.35)
	local cases: { any } = {}
	for i = 1, N do
		cases[i] = UI.case(rapide, (i - 1) * (COTE + 2) + 1, 0, COTE, function()
			Etat.changer("choix", i)
			Api.actions.ChoisirCase:emettre(i)
		end)
		UI.repere("case" .. i, cases[i].bouton)
		if menus.touche("case" .. i) == tostring(i) then
			UI.texte(cases[i].bouton, tostring(i), 3, 2, C.gris, 6, "gauche", 9)
		end
	end
	if menus.touche("precedent") then
		UI.texte(rapide, menus.touche("precedent"), -4, 11, C.blanc, 6, "droite", 9)
		UI.texte(rapide, menus.touche("suivant"), lb + 4, 11, C.blanc, 6, "gauche", 9)
	end
	local nomChoisi = UI.texte(rapide, "", lb / 2, -13, C.blanc, 8, "milieu", 9)
	local function remplir()
		for i, c in cases do
			for _, e in c.contenu:GetChildren() do
				e:Destroy()
			end
			local id = Etat.v.barre[i]
			if id then
				UI.objet(c.contenu, (Donnees.fiche(id)), COTE / 2, COTE / 2, COTE - 4)
			end
		end
	end
	local function choixChange(n: number, avant: number?)
		for i, c in cases do
			c.choisir(i == n)
		end
		local id = Etat.v.barre[n]
		local _, nom = Donnees.fiche(id or "")
		nomChoisi.poser(if id then nom else "")
		nomChoisi.label.TextTransparency = 0
		nomChoisi.ombre.TextTransparency = 0
		Anim.vers(nomChoisi.label, 0.5, { TextTransparency = 1 }, Anim.lineaire, 1.6)
		Anim.vers(nomChoisi.ombre, 0.5, { TextTransparency = 1 }, Anim.lineaire, 1.6)
		if avant and cases[n] then
			Anim.pulser(cases[n].bouton, 0.2)
		end
	end
	Etat.quand(cadre, "barre", remplir)
	Etat.quand(cadre, "choix", choixChange)
	remplir()
	choixChange(Etat.v.choix)

	------------------------------------------------------------ boutons
	local liste: { { string } } = {
		{ "ic_sac", "sac", "violet" }, -- la table et le trou ont leur bouton au milieu, quand on est à côté
		{ "ic_mur", "construction", "rose" }, { "ic_couronne", "boutique", "or_" }, { "ic_coeur", "temps", "rose" }, { "ic_rouage", "pause", "violet" },
	}
	-- au doigt, deux boutons seulement : construire, et un rouage qui déplie les autres
	local plies: { UI.Bouton } = {}
	local ouvert = false
	local function deplier(oui: boolean)
		ouvert = oui
		for i, bt in plies do
			bt.cadre.Visible = oui
			if oui then
				Anim.surgir(bt.cadre, 0.03 * i)
			end
		end
	end
	local yb = mh + 42
	if doigt then
		liste = { liste[2], liste[1], liste[3], liste[4], { "ic_porte", "pause", "violet" } }
		local rouage = UI.bouton(cadre, "", mg + 6 + 31, yb, 28, 26, function()
			deplier(not ouvert)
		end, { style = "violet", icone = "ic_rouage", z = 4, petales = false })
		SousMenu.pastille(rouage.cadre, 21, function()
			return not ouvert and menus.tempsPret()
		end)
	end
	for i, b in liste do
		local x, y = mg + 6, mh + 56 + (i - 1) * 27
		if doigt then
			x, y = mg + 6 + (if i == 1 then 0 else i * 31), yb
		end
		local bt = UI.bouton(cadre, "", if doigt then x else -40, y, if doigt then 28 else 22, if doigt then 26 else 20, function()
			deplier(false)
			menus.ouvrir(b[2])
		end, { style = b[3], icone = b[1], z = 4 } :: any)
		if doigt and i > 1 then
			bt.cadre.Visible = false
			table.insert(plies, bt)
		elseif not doigt then
			Anim.vers(bt.cadre, 0.5, { Position = UDim2.fromOffset(x, y) }, Anim.elan, 0.3 + i * 0.07)
		end
		UI.repere(b[2], bt.cadre)
		if b[2] == "temps" then
			SousMenu.pastille(bt.cadre, if doigt then 21 else 16, menus.tempsPret)
		end
		local touche = menus.touche(b[2])
		if touche then
			UI.texte(bt.cadre, touche, 28, 7, C.blanc, 6, "gauche", 6)
		end
	end

	-- à côté de la table ou du trou, une seule touche pour les deux
	local toucheLieu = menus.touche("lieu")
	local invite: UI.Bouton
	local li = if doigt then 124 else 160
	invite = UI.bouton(cadre, "", vl / 2 - li / 2, vh - mb - 74, li, if doigt then 22 else 18, function()
		menus.lieu()
	end, { style = "or_", z = 4, petales = false })
	UI.repere("lieu", invite.cadre)
	local texteInvite = UI.texte(invite.corps, "", li / 2, if doigt then 7 else 5, C.blanc, 8, "milieu", 8)
	local function lieuChange()
		local l = Etat.v.lieu
		invite.cadre.Visible = l ~= nil
		if l then
			texteInvite.poser((if toucheLieu then toucheLieu .. " : " else "") .. (if l == "trou" then "NOURRIR LE TROU" elseif l == "marchand" then "MARCHANDER" else "FABRIQUER"))
		end
	end
	Etat.quand(cadre, "lieu", lieuChange)
	lieuChange()

	-- le gros bouton pour frapper, à côté du saut : on le garde appuyé
	if doigt then
		local T = 50
		local coup = UI.bouton(cadre, "", menus.saut.x - T - 8, vh - mb - T - 12, T, T, function() end, { style = "rose", z = 4, petales = false })
		UI.repere("frapper", coup.cadre)
		local image = UI.cadre(coup.corps, 0, 0, T, T, nil, 8)
		local function arme()
			image:ClearAllChildren()
			local id = Etat.v.barre[Etat.v.choix]
			if id then
				UI.objet(image, (Donnees.fiche(id)), T / 2, T / 2, T - 10)
			else
				UI.imageC(image, "ic_epee", T / 2, T / 2, 1, 2)
			end
		end
		Etat.quand(cadre, "barre", arme)
		Etat.quand(cadre, "choix", arme)
		arme()
		local pouce: InputObject? = nil
		coup.cadre.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				pouce = input
				Api.maintenir(true)
			end
		end)
		local lache = UserInputService.InputEnded:Connect(function(input)
			if pouce and (input == pouce or input.UserInputType == Enum.UserInputType.MouseButton1) then
				pouce = nil
				Api.maintenir(false)
			end
		end)
		coup.cadre.Destroying:Once(function()
			lache:Disconnect()
			Api.maintenir(false)
		end)
	end

	-- petit objet qui vole du centre de l'écran vers son compteur
	menus.gain = function(id: string, n: number)
		local q = puces[id]
		local cx, cy = vl / 2 + math.random(-30, 30), vh * 0.6
		local fx, fy = vl - md - 56, yr + 8
		if q then
			fy = q.p.Position.Y.Offset + 8
		end
		local im = UI.imageC(cadre, (Donnees.fiche(id)), cx, cy, 20)
		Anim.boucle(im, function(t)
			local f = math.min(1, t / 0.6)
			local e = f * f
			im.Position = UDim2.fromOffset(cx + (fx - cx) * e, cy + (fy - cy) * e - math.sin(f * math.pi) * 40)
			if f >= 1 then
				im:Destroy()
				if Config.demo then
					Etat.ajouter(id, n) -- dans le vrai jeu, le serveur envoie le contenu du sac
				end
				return true
			end
			return false
		end)
	end
end
