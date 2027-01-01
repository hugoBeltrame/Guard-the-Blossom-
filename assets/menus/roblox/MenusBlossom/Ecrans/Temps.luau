--!strict
-- Les cadeaux de temps de jeu : plus on reste connecté dans la journée, plus on en ouvre.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Offres = require(M.Offres)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C
local hex = Color3.fromHex

return function(parent: Frame, menus: any)
	local L = 448
	local p = UI.panneau(parent, menus.vl, menus.vh, L, 196, "TEMPS DE JEU")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local LC, PAS, X0 = 56, 61, 13
	local N = #Offres.temps
	-- le chemin qui se remplit sous les cadeaux
	UI.cadre(c, X0 + LC / 2, 121, PAS * (N - 1), 8, C.encre, 3)
	local plein = UI.cadre(c, X0 + LC / 2 + 1, 122, 0, 6, C.vert, 4)
	local cases: { { cadre: Frame, voile: Frame, noeud: Frame, bord: (Color3) -> () } } = {}
	for i, t in Offres.temps do
		local x = X0 + (i - 1) * PAS
		local f = UI.cadre(c, x, 36, LC, 74, nil, 4)
		local _, bord = UI.bloc(f, 0, 0, LC, 74, C.violet, 1)
		local fen = UI.cadre(f, 2, 2, LC - 4, 70, nil, 2)
		fen.ClipsDescendants = true
		Vignette.decor(fen, LC - 4, 70, if t.lot.box then 4 else 2)
		UI.imageC(fen, "halo", (LC - 4) / 2, 32, 2, 0.9)
		Vignette.lot(UI.cadre(fen, 0, 4, LC - 4, 50, nil, 4), c, t.lot, LC - 4, 50)
		UI.cadre(fen, 0, 57, LC - 4, 13, C.encre, 6)
		local quoi = if t.lot.box then string.sub(Skins.parBox[t.lot.box].nom, 5) else "PIÈCES"
		UI.texte(fen, quoi, (LC - 4) / 2, 61, C.blanc, UI.tient(quoi, LC - 4), "milieu", 7)
		local voile = UI.cadre(f, 0, 0, LC, 74, nil, 12)
		local noir = UI.cadre(voile, 2, 2, LC - 4, 70, C.noir, 1)
		noir.BackgroundTransparency = 0.4
		UI.objet(voile, "ic_coche", LC / 2, 35, 22, 2)
		local noeud = UI.cadre(c, x + LC / 2 - 6, 119, 12, 12, C.encre, 5)
		UI.cadre(noeud, 2, 2, 8, 8, C.violet, 1).Name = "Coeur"
		UI.texte(c, t.minutes .. " MIN", x + LC / 2, 135, C.rosePale, 6, "milieu")
		cases[i] = { cadre = f, voile = voile, noeud = noeud, bord = bord }
		Anim.surgir(f, 0.05 * i)
	end

	local bas = UI.cadre(c, 0, 146, L, 46, nil, 6)
	local prendre = UI.bouton(bas, "PRENDRE", L / 2 - 80, 2, 160, 24, function()
		Api.actions.PrendreTemps:emettre()
	end, { style = "rose", taille = 16, reflet = true })
	UI.foyer = prendre.cadre
	local attente = UI.texte(bas, "", L / 2, 10, C.blanc, 8, "milieu")
	UI.texte(bas, "Le lobby et les parties comptent. Tout recommence demain.", L / 2, 32, C.mauve, 6, "milieu")

	local pris = -1
	local seconde = -1
	Anim.boucle(bas, function(t)
		local s = menus.presence()
		local e = Etat.v.presence
		if not s or not e then
			prendre.cadre.Visible = false
			attente.poser("Ton temps de jeu arrive...")
			return false
		end
		local suivant = Offres.temps[e.pris + 1]
		local pret = suivant ~= nil and s >= suivant.minutes * 60
		if e.pris ~= pris then
			if pris >= 0 and cases[e.pris] then
				-- le serveur vient de donner celui-ci : ça éclate
				local f = cases[e.pris].cadre
				Particules.eclat(c, f.Position.X.Offset + LC / 2, 72, 30, "petale", 80)
				Anim.pulser(f, 0.3)
			end
			pris = e.pris
			for i, k in cases do
				k.voile.Visible = i <= e.pris
				k.bord(if i == e.pris + 1 then C.or_ else C.violet)
			end
		end
		if math.floor(s) ~= seconde then
			seconde = math.floor(s)
			prendre.cadre.Visible = pret
			attente.cadre.Visible = not pret
			if suivant and not pret then
				local reste = math.ceil(suivant.minutes * 60 - s)
				attente.poser(string.format("Prochain cadeau dans %d:%02d", reste // 60, reste % 60))
			elseif not suivant then
				attente.poser("Tu as tout pris aujourd'hui, bravo !")
			end
			-- la barre va d'un cadeau à l'autre
			local k = 0
			for i, x in Offres.temps do
				local avant = if i > 1 then Offres.temps[i - 1].minutes * 60 else 0
				k += math.clamp((s - avant) / (x.minutes * 60 - avant), 0, 1)
				local coeur = cases[i].noeud:FindFirstChild("Coeur") :: Frame
				coeur.BackgroundColor3 = if s >= x.minutes * 60 then hex("#ffd84a") else C.violet
			end
			plein.Size = UDim2.fromOffset(math.clamp(k - 1, 0, N - 1) * PAS, 6)
		end
		if suivant then
			cases[e.pris + 1].cadre.Rotation = if pret then math.sin(t * 9) * 2.5 * math.max(0, math.sin(t * 2)) else 0
		end
		return false
	end)
	if Api.base() ~= "jeu" then
		UI.bouton(c, "DU JOUR", 12, 12, 66, if menus.tactile then 18 else 14, function()
			menus.ouvrir("cadeau")
		end, { style = "violet", taille = 6, petales = false })
	end
	return p.fermer
end
