--!strict
-- Création du groupe dans la zone du lobby, puis salle d'attente et compte à rebours.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Config = require(M.Config)
local Dessins = require(M.Dessins)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 372, 206, "FORME TON GROUPE")
	local c = p.contenu
	local taille = 4

	UI.boutonFermer(p, function()
		if Etat.v.groupe then
			Api.actions.QuitterGroupe:emettre()
		end
		menus.fermer()
	end)

	-- une estrade par joueur
	local MAX = Config.joueursMax
	local pas = math.min(56, 344 / MAX)
	local x0 = 186 - pas * (MAX - 1) / 2
	local places: { any } = {}
	for i = 1, MAX do
		local x = x0 + (i - 1) * pas
		local f = UI.cadre(c, x, 82, 48, 74, nil, 3)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local lueur = UI.imageC(f, "halo_rose", 24, 36, 1, 0.7)
		lueur.Visible = false
		UI.bloc(f, 6, 58, 36, 8, C.encre, 2)
		UI.bloc(f, 7, 58, 34, 6, C.rouge, 3)
		UI.cadre(f, 8, 58, 32, 1, UI.C.orange, 4)
		local vide = UI.imageC(f, "perso_vide", 24, 43, 4)
		local perso = UI.imageC(f, "perso_0_0", 24, 43, 5)
		perso.Visible = false
		local nom = UI.texte(f, "", 24, 68, C.rosePale, 6, "milieu", 6)
		places[i] = { f = f, vide = vide, perso = perso, nom = nom, lueur = lueur, id = 0, pose = 0 }
		Anim.surgir(f, 0.55 + i * 0.06)
		Anim.boucle(f, function(t)
			local pl = places[i]
			if pl.id > 0 then
				local pose = math.floor(t * 2.4 + i * 0.3) % 2
				if pose ~= pl.pose then
					pl.pose = pose
					Dessins.poser(perso, "perso_" .. (pl.id - 1) .. "_" .. pose)
				end
			end
			vide.ImageTransparency = 0.25 + 0.25 * math.sin(t * 3 + i)
			return false
		end)
	end

	local function montrer(n: number)
		for i, pl in places do
			local ouvert = i <= n
			pl.f.Visible = ouvert
			-- les places ouvertes restent centrées
			local x = 186 + (i - (n + 1) / 2) * pas
			if ouvert then
				Anim.vers(pl.f, 0.3, { Position = UDim2.fromOffset(x, 82) }, Anim.elan)
			end
		end
	end

	-- étape 1 : le nombre de joueurs
	local e1 = UI.cadre(c, 0, 122, 372, 80, nil, 4)
	UI.texte(e1, "Combien de joueurs ?", 186, 0, C.blanc, 8, "milieu")
	local compte = UI.cadre(e1, 186, 26, 44, 24, nil, 3)
	compte.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.encart(compte, 0, 0, 44, 24, 1)
	local chiffre = UI.texte(compte, tostring(taille), 22, 4, C.or_, 16, "milieu", 5)
	local function regler(d: number)
		local n = math.clamp(taille + d, Config.joueursMin, Config.joueursMax)
		if n == taille then
			Anim.secouer(compte, 2, 0.25)
			return
		end
		taille = n
		chiffre.poser(tostring(n))
		Anim.pulser(compte, 0.35)
		montrer(n)
	end
	UI.bouton(e1, "", 132, 15, 24, 20, function() regler(-1) end, { style = "violet", icone = "ic_flecheg" })
	UI.bouton(e1, "", 216, 15, 24, 20, function() regler(1) end, { style = "violet", icone = "ic_fleche" })
	UI.bouton(e1, "CRÉER LE GROUPE", 101, 46, 170, 22, function()
		Api.actions.CreerGroupe:emettre(taille)
	end, { style = "rose", reflet = true })

	-- étape 2 : l'attente
	local e2 = UI.cadre(c, 0, 122, 372, 80, nil, 4)
	e2.Visible = false
	local attente = UI.texte(e2, "", 186, 2, C.blanc, 8, "milieu")
	local jauge = UI.encart(e2, 86, 18, 200, 12, 2)
	local plein = UI.cadre(jauge, 3, 3, 0, 6, C.rose, 2)
	UI.cadre(plein, 0, 0, 0, 1, C.rosePale, 3).Size = UDim2.new(1, 0, 0, 1)
	UI.bouton(e2, "QUITTER", 131, 42, 110, 20, function()
		Api.actions.QuitterGroupe:emettre()
	end, { style = "rouge" })

	local texteAttente = ""
	Anim.boucle(attente.cadre, function(t)
		attente.poser(texteAttente .. string.rep(".", math.floor(t * 3) % 4))
		return false
	end)

	local function actualiser()
		local g = Etat.v.groupe
		e1.Visible = g == nil
		e2.Visible = g ~= nil
		if not g then
			montrer(taille)
		else
			taille = g.taille
			chiffre.poser(tostring(taille))
			montrer(taille)
			texteAttente = (if #g.joueurs < g.taille then "En attente " else "C'est parti ! ") .. #g.joueurs .. "/" .. g.taille
			Anim.vers(plein, 0.4, { Size = UDim2.fromOffset(194 * #g.joueurs / g.taille, 6) }, Anim.elan)
		end
		for i, pl in places do
			local j = g and g.joueurs[i]
			if j and pl.id == 0 then
				pl.id = 1 + (j.perso - 1) % 6
				Dessins.poser(pl.perso, "perso_" .. (pl.id - 1) .. "_0")
				pl.nom.poser(string.sub(j.nom, 1, 8))
				pl.vide.Visible = false
				pl.perso.Visible = true
				pl.lueur.Visible = true
				-- le joueur tombe du ciel sur son estrade
				pl.perso.Position = UDim2.fromOffset(24, -50)
				Anim.vers(pl.perso, 0.5, { Position = UDim2.fromOffset(24, 43) }, Anim.rebond)
				Anim.apres(pl.f, 0.2, function()
					Particules.eclat(pl.f, 24, 56, 14, "petale", 30)
				end)
			elseif not j and pl.id > 0 then
				pl.id = 0
				pl.nom.poser("")
				pl.vide.Visible = true
				pl.perso.Visible = false
				pl.lueur.Visible = false
			end
		end
	end
	Etat.quand(c, "groupe", actualiser)
	actualiser()

	-- 3, 2, 1 en énorme par-dessus tout
	Etat.quand(c, "depart", function(n)
		if n then
			local s = tostring(n)
			local l = Dessins.taille("titre_" .. string.sub(s, 1, 1))
			local boite = UI.cadre(p.racine, 186, 92, l * 5, 100, nil, 30)
			boite.AnchorPoint = Vector2.new(0.5, 0.5)
			UI.imageC(boite, "halo_rose", l * 2.5, 50, 1, 2)
			UI.imageC(boite, "titre_" .. string.sub(s, 1, 1), l * 2.5, 50, 2, 4)
			Anim.surgir(boite, 0, 0.35)
			Particules.eclat(p.racine, 186, 92, 24, "petale", 60, 31)
			Anim.secouer(p.racine, if Etat.v.reglages.secousses then 3 else 0, 0.3)
			Anim.apres(boite, 0.85, function()
				boite:Destroy()
			end)
		end
	end)
	return p.fermer
end
