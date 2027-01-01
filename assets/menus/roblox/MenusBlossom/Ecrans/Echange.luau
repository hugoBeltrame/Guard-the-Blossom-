--!strict
-- Échanger avec un joueur du serveur : on choisit quelqu'un, chacun pose son offre, et tout change de main quand les deux sont prêts.
-- Le serveur décide de tout (serveur/Troc) ; ici, on montre Etat.v.troc.
local Players = game:GetService("Players")
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local SousMenu = require(M.SousMenu)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C
local hex = Color3.fromHex
local MAX, COLS, RANGEES, COTE = 6, 12, 2, 32 -- MAX : voir serveur/Troc

local function photo(parent: Instance, id: number, x: number, y: number, cote: number, z: number)
	local f = UI.cadre(parent, x, y, cote, cote, C.nuit2, z)
	UI.cadre(f, -1, -1, cote + 2, cote + 2, C.violet, 0)
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency, im.BorderSizePixel = 1, 0
	im.Size, im.ZIndex = UDim2.fromScale(1, 1), 2
	im.Image = `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150`
	im.Parent = f
end

local function modele(place: Frame, page: Frame, o: Skins.Objet)
	Vignette.modele(place, page, o, if o.genre == "compagnon" then { zoom = 1.1 } else nil)
end

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 436, 214, "ÉCHANGE")
	local c = p.contenu
	local page: Frame
	local etat = "" -- ce qui est dessiné en ce moment
	local majOffres: ((any) -> ())? = nil

	local function neuve(): Frame
		if page then
			page:Destroy()
		end
		majOffres = nil
		page = UI.cadre(c, 0, 0, 436, 214, nil, 3)
		return page
	end

	---------------------------------------------------------- 1. choisir quelqu'un
	local presents = ""
	local function liste()
		neuve()
		SousMenu.poser(page, menus, "inventaire", "echange")
		local autres = {}
		for _, j in Players:GetPlayers() do
			if j ~= Players.LocalPlayer then
				table.insert(autres, j)
			end
		end
		table.sort(autres, function(a: Player, b: Player)
			return string.lower(a.DisplayName) < string.lower(b.DisplayName)
		end)
		UI.texte(page, "Avec qui veux-tu échanger ?", 218, 30, C.rosePale, 8, "milieu")
		if #autres == 0 then
			UI.paragraphe(page, "Tu es seul dans ce lobby pour l'instant. Invite un ami, ou attends qu'un joueur arrive !", 218, 92, 300, C.blanc, 8, "milieu")
			return
		end
		local l, hauteur = UI.liste(page, 14, 44, 398, 156)
		for i, j in autres do
			local ligne = UI.cadre(l, (i - 1) % 2 * 200, (i - 1) // 2 * 32, 196, 30, nil, 2)
			UI.encart(ligne, 0, 0, 196, 30, 1)
			photo(ligne, j.UserId, 5, 4, 22, 5)
			UI.texte(ligne, string.sub(j.DisplayName, 1, 14), 33, 11, C.blanc, 6, "gauche", 5)
			local b = UI.bouton(ligne, "ÉCHANGER", 122, 6, 68, 16, function()
				Api.actions.Troc:emettre("inviter", j.UserId)
			end, { style = "vert", z = 6, taille = 6, petales = false })
			if i == 1 then
				UI.foyer = b.cadre
			end
			Anim.surgir(ligne, 0.03 * i)
		end
		hauteur(math.ceil(#autres / 2) * 32)
	end

	---------------------------------------------------------- 2. attendre une réponse, ou répondre
	local function demande(t: any)
		neuve()
		photo(page, t.id, 190, 46, 56, 4)
		local recue = t.etat == "invite"
		UI.texte(page, t.nom, 218, 114, C.or_, 8, "milieu")
		UI.texte(page, if recue then "veut échanger avec toi !" else "On attend sa réponse...", 218, 128, C.blanc, 8, "milieu")
		if recue then
			UI.foyer = UI.bouton(page, "ACCEPTER", 92, 156, 120, 24, function()
				Api.actions.Troc:emettre("accepter")
			end, { style = "vert", icone = "ic_coche", reflet = true }).cadre
			UI.bouton(page, "NON MERCI", 224, 156, 120, 24, function()
				Api.actions.Troc:emettre("annuler")
			end, { style = "violet" })
		else
			UI.foyer = UI.bouton(page, "ANNULER", 158, 156, 120, 24, function()
				Api.actions.Troc:emettre("annuler")
			end, { style = "violet" }).cadre
		end
	end

	---------------------------------------------------------- 3. les deux offres
	-- Six cases, des pièces et PRÊT
	local function offre(x: number, titre: string, mienne: boolean): (any) -> ()
		local f = UI.cadre(page, x, 28, 206, 70, nil, 2)
		UI.encart(f, 0, 0, 206, 70, 1)
		local vert = UI.cadre(f, 0, 0, 206, 70, nil, 9)
		for _, r in { { 1, 0, 204, 2 }, { 1, 68, 204, 2 }, { 0, 1, 2, 68 }, { 204, 1, 2, 68 } } do
			UI.cadre(vert, r[1], r[2], r[3], r[4], C.vert)
		end
		UI.texte(f, titre, 8, 6, C.or_, 6, "gauche", 6)
		local etatPret = UI.texte(f, "", 198, 6, C.vert, 6, "droite", 6)
		local poses: { string } = {}
		local cases: { { case: UI.Case, place: Frame? } } = {}
		for i = 1, MAX do
			cases[i] = {
				case = UI.case(f, 6 + (i - 1) * 33, 17, 30, if mienne then function()
					if poses[i] then
						Api.actions.Troc:emettre("objet", poses[i], false)
					end
				end else nil),
				place = nil,
			}
			cases[i].case.bouton.Selectable = false
			cases[i].case.bouton.ZIndex = 5
		end
		UI.piece(f, 14, 60, 6)
		local pieces = UI.texte(f, "0", 22, 56, C.or_, 8, "gauche", 6)
		if mienne then
			for i, n in { -100, -10, 10, 100 } do
				UI.bouton(f, if n > 0 then "+" .. n else tostring(n), 70 + (i - 1) * 33, if menus.tactile then 49 else 52, 31, if menus.tactile then 17 else 12, function()
					local t = Etat.v.troc
					if t and t.moi then
						Api.actions.Troc:emettre("pieces", t.moi.pieces + n)
					end
				end, { style = if n > 0 then "vert" else "gris", z = 6, taille = 6, petales = false })
			end
		end
		return function(o: any)
			vert.Visible = o.pret
			etatPret.poser(if o.pret then "PRÊT !" else "")
			pieces.poser(tostring(o.pieces))
			for i = 1, MAX do
				local id = o.objets[i]
				cases[i].case.bouton.Selectable = mienne and id ~= nil -- la manette saute les cases vides
				if poses[i] ~= id then
					local k = cases[i]
					if k.place then
						k.place:Destroy()
						k.place = nil
					end
					poses[i] = id
					local ob = if id then Skins.objet(id) else nil
					k.case.choisir(ob ~= nil)
					if ob then
						local place = UI.cadre(k.case.bouton, 1, 1, 28, 28, nil, 6)
						UI.cadre(place, 1, 26, 26, 2, hex(Skins.rangs[ob.rang].couleur), 7)
						local vue = UI.cadre(place, 1, 1, 26, 24, nil, 5)
						modele(vue, page, ob)
						Anim.pulser(k.case.bouton, 0.25)
						k.place = place
					end
				end
			end
		end
	end

	local numero = 1 -- page de mes objets
	local function ouvert(t: any)
		neuve()
		local mienne = offre(8, "TON OFFRE", true)
		local sienne = offre(222, "OFFRE DE " .. string.upper(string.sub(t.nom, 1, 14)), false)

		-- mes objets, les plus rares d'abord
		local miens: { Skins.Objet } = {}
		for _, o in Skins.objets do
			if Etat.v.styles[o.id] and not o.lie then
				table.insert(miens, o)
			end
		end
		local parPage = COLS * RANGEES
		local total = math.max(1, math.ceil(#miens / parPage))
		local titre = UI.texte(page, "", 12, 104, C.blanc, 6, "gauche")
		local nom = UI.texte(page, "", 218, 104, C.rosePale, 6, "milieu")
		local sac = UI.cadre(page, 10, 113, 416, 66, nil, 2)
		local cases: { { case: UI.Case, objet: Skins.Objet, voile: Frame, marque: UI.Texte, reste: UI.Texte } } = {}

		local function voiles(e: any)
			for _, k in cases do
				local mis = 0
				for _, id in e.moi.objets do
					mis += if id == k.objet.id then 1 else 0
				end
				local reste = 1 + (Etat.v.doubles[k.objet.id] or 0) - mis
				k.voile.Visible = reste <= 0
				k.marque.poser(if reste <= 0 then "MIS" else "")
				k.marque.couleur(C.vert)
				k.reste.poser(if reste > 1 then "x" .. reste else "")
			end
		end
		local function montrer()
			sac:ClearAllChildren()
			table.clear(cases)
			titre.poser(if #miens == 0 then "" else `TES OBJETS ({#miens})`)
			if #miens == 0 then
				UI.paragraphe(sac, "Tu n'as encore ni skin, ni animal, ni fleur : tu peux quand même proposer des pièces.", 208, 20, 340, C.mauve, 8, "milieu")
				return
			end
			for i = 1, parPage do
				local o = miens[(numero - 1) * parPage + i]
				if not o then
					break
				end
				local x, y = (i - 1) % COLS * (COTE + 2.8), (i - 1) // COLS * (COTE + 2)
				local k = UI.case(sac, x, y, COTE, function()
					local e = Etat.v.troc
					if e and e.moi then
						local mis = 0
						for _, id in e.moi.objets do
							mis += if id == o.id then 1 else 0
						end
						-- chaque clic en ajoute un ; quand ils y sont tous, il en retire un
						Api.actions.Troc:emettre("objet", o.id, mis <= (Etat.v.doubles[o.id] or 0))
					end
				end)
				local function lire()
					local e = Etat.v.troc
					nom.poser(if e and e.deja and e.deja[o.id] then o.nom .. " (il l'a déjà)" else o.nom)
					nom.couleur(hex(Skins.rangs[o.rang].couleur))
				end
				k.bouton.MouseEnter:Connect(lire)
				k.bouton.SelectionGained:Connect(lire)
				UI.cadre(k.bouton, 2, COTE - 4, COTE - 4, 2, hex(Skins.rangs[o.rang].couleur), 5)
				local vue = UI.cadre(k.bouton, 2, 2, COTE - 4, COTE - 7, nil, 5)
				-- l'un après l'autre : l'écran s'ouvre sans saccade
				Anim.apres(vue, 0.03 * i, function()
					modele(vue, sac, o)
				end)
				-- par-dessus l'image des modèles
				local voile = UI.cadre(sac, x + 1, y + 1, COTE - 2, COTE - 2, C.nuit, 10)
				voile.BackgroundTransparency = 0.35
				local marque = UI.texte(voile, "", COTE / 2 - 1, 12, C.gris, 6, "milieu", 2)
				local reste = UI.texte(sac, "", x + COTE - 3, y + 3, C.or_, 6, "droite", 11)
				table.insert(cases, { case = k, objet = o, voile = voile, marque = marque, reste = reste })
				if i == 1 then
					UI.foyer = k.bouton
				end
			end
			if Etat.v.troc and Etat.v.troc.moi then
				voiles(Etat.v.troc)
			end
		end
		numero = math.min(numero, total)
		if total > 1 then
			local g = if menus.tactile then 4 else 0 -- plus gros au doigt
			local n = UI.texte(page, `{numero}/{total}`, 392, 104, C.blanc, 6, "milieu")
			local function tourner(d: number)
				numero = (numero - 1 + d) % total + 1
				n.poser(`{numero}/{total}`)
				montrer()
			end
			UI.bouton(page, "", 354 - g, 100 - g / 2, 20 + g, 10 + g / 2, function()
				tourner(-1)
			end, { style = "rose", icone = "ic_flecheg", petales = false })
			UI.bouton(page, "", 406, 100 - g / 2, 20, 10 + g / 2, function()
				tourner(1)
			end, { style = "rose", icone = "ic_fleche", petales = false })
		end
		montrer()

		UI.bouton(page, "ANNULER", 10, 184, 100, 20, function()
			Api.actions.Troc:emettre("annuler")
		end, { style = "rouge", petales = false })
		local phrase = UI.texte(page, "", 218, 191, C.blanc, 6, "milieu")
		local pret = UI.bouton(page, "PRÊT", 326, 184, 100, 20, function()
			local e = Etat.v.troc
			if e and e.moi then
				Api.actions.Troc:emettre("pret", not e.moi.pret)
			end
		end, { style = "vert", icone = "ic_coche", reflet = true })
		if #miens == 0 then
			UI.foyer = pret.cadre
		end
		local compte: number? = nil
		majOffres = function(e: any)
			mienne(e.moi)
			sienne(e.lui)
			voiles(e)
			pret.texte(if e.moi.pret then "ATTENDS" else "PRÊT")
			pret.style(if e.moi.pret then "gris" else "vert")
			phrase.couleur(if e.compte then C.or_ else C.blanc)
			phrase.poser(if e.compte then `ÉCHANGE DANS {e.compte}...` elseif e.moi.pret then `On attend {string.sub(e.nom, 1, 12)}` elseif e.lui.pret then "À toi de dire PRÊT" else "Choisis ce que tu donnes")
			if e.compte and e.compte ~= compte then
				UI.son("compte")
				Anim.pulser(phrase.cadre, 0.3)
			end
			compte = e.compte
		end
	end

	---------------------------------------------------------- 4. c'est fait
	local function fini(t: any)
		neuve()
		UI.texte(page, "ÉCHANGE RÉUSSI !", 218, 38, C.or_, 16, "milieu")
		local n = #t.objets
		UI.texte(page, if n + t.pieces > 0 then `{t.nom} t'a donné :` else `{t.nom} te remercie !`, 218, 64, C.blanc, 8, "milieu")
		for i, id in t.objets do
			local o = Skins.objet(id) :: Skins.Objet
			local carte = UI.cadre(page, 218 + (i - (n + 1) / 2) * 68 - 32, 80, 64, 66, nil, 2)
			UI.encart(carte, 0, 0, 64, 66, 1)
			UI.cadre(carte, 2, 2, 60, 2, hex(Skins.rangs[o.rang].couleur), 5)
			modele(UI.cadre(carte, 4, 6, 56, 42, nil, 5), page, o)
			for k, mot in UI.couper(o.nom, 60, 6) do
				if k <= 2 then
					UI.texte(carte, mot, 32, 44 + k * 8 - (if #UI.couper(o.nom, 60, 6) == 1 then -3 else 0), hex(Skins.rangs[o.rang].couleur), 6, "milieu", 6)
				end
			end
			Anim.surgir(carte, 0.1 * i)
		end
		if t.pieces > 0 then
			UI.piece(page, 196, 158, 6)
			UI.texte(page, "+" .. t.pieces, 206, 154, C.or_, 8, "gauche")
		end
		Anim.apres(page, 0.2, function()
			Particules.eclat(page, 218, 100, 30, "petale", 90)
		end)
		UI.foyer = UI.bouton(page, "SUPER !", 158, 176, 120, 24, function()
			menus.fermer()
		end, { style = "rose", reflet = true }).cadre
	end

	----------------------------------------------------------
	local ferme = false
	local function dessiner()
		if ferme then
			return
		end
		local t = Etat.v.troc
		local cle = if t then `{t.etat} {t.id}` else "liste"
		if cle ~= etat then
			etat = cle
			if not t then
				liste()
			elseif t.etat == "ouvert" then
				ouvert(t)
			elseif t.etat == "fini" then
				fini(t)
			else
				demande(t)
			end
		end
		if t and majOffres then
			majOffres(t)
		end
	end
	Etat.quand(c, "troc", dessiner)
	dessiner()
	-- quelqu'un arrive ou s'en va pendant qu'on regarde la liste
	Anim.boucle(c, function()
		local tous = ""
		for _, j in Players:GetPlayers() do
			tous ..= j.UserId .. " "
		end
		if tous ~= presents then
			local premier = presents == ""
			presents = tous
			if not premier and etat == "liste" then
				liste()
			end
		end
		return false
	end)

	-- fermer l'écran, c'est arrêter l'échange
	local function arreter()
		local t = Etat.v.troc
		if t then
			if t.etat ~= "fini" then
				Api.actions.Troc:emettre("annuler")
			end
			Etat.changer("troc", nil)
		end
	end
	UI.boutonFermer(p, menus.fermer)
	return function(apres: () -> ())
		ferme = true
		arreter()
		p.fermer(apres)
	end
end
