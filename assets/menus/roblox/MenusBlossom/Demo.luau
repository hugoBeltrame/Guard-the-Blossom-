--!strict
-- Fausses données pour essayer les menus sans le reste du jeu (Config.demo = true).
local M = script.Parent
local A = require(M.Ameliorations)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Skins = require(M.Skins)
local Styles = require(M.Styles)

local Demo = {}

local AMIS = { "Toi", "Mika", "Lou", "Sacha", "Noa", "Charlie" }
local partie = 0 -- numéro de la partie en cours, pour arrêter l'ancienne

function Demo.remplir()
	partie += 1
	Etat.changer("jour", 1)
	Etat.changer("nuit", false)
	Etat.changer("temps", 0)
	Etat.changer("vie", 1)
	Etat.changer("insectes", 0)
	Etat.changer("sac", {
		bois = 64, pierre = 48, feuille = 52, corde = 23, carapace = 9, dard = 5, aile = 6, lueur = 7,
		planche = 14, pierretaillee = 10, toile = 3, essence = 2, HachePierre = 1, PiochePierre = 1, EpeePetale = 1, ArcBranche = 1, BombeLuciole = 4,
	})
	Etat.changer("trou", { bois = 40, pierretaillee = 12, planche = 10 })
	Etat.changer("barre", { "HachePierre", "PiochePierre", "EpeePetale", "ArcBranche", "BombeLuciole" })
	Etat.changer("choix", 1)
	Etat.changer("bilan", { nuits = 10, insectes = 248, construits = 57, recoltes = 913, pieces = 525 })
	Etat.changer("lieu", "atelier")
end

-- Une journée raccourcie qui tourne en boucle
function Demo.partie()
	Demo.remplir()
	local moi = partie
	local function pause(t: number): boolean
		task.wait(t)
		return partie == moi
	end
	task.spawn(function()
		if not pause(1.6) then
			return
		end
		for jour = 1, 10 do
			Etat.changer("jour", jour)
			Etat.changer("nuit", false)
			Api.annoncer("jour", jour)
			for i = 1, 30 do
				if not pause(0.7) then
					return
				end
				Etat.changer("temps", i / 30)
				if i % 3 == 0 then
					Api.gain(Donnees.base[1 + (i // 3) % 4], 2 + i % 4)
				end
			end
			Etat.changer("insectesTotal", 10 + jour * 2)
			Etat.changer("insectes", 10 + jour * 2)
			Etat.changer("temps", 0)
			Etat.changer("nuit", true)
			Api.annoncer(if jour % 5 == 0 then "boss" else "nuit", if jour % 5 == 0 then "Tisseuse" else jour)
			for i = 1, 24 do
				if not pause(0.8) then
					return
				end
				Etat.changer("temps", i / 24)
				if i > 4 then
					Etat.changer("insectes", math.max(0, math.floor((10 + jour * 2) * (1 - (i - 4) / 20))))
				end
				if i % 6 == 0 then
					Etat.changer("vie", math.max(0.05, Etat.v.vie - 0.07))
				end
			end
			Etat.changer("vie", math.min(1, Etat.v.vie + 0.12))
		end
		Api.fin(true)
	end)
end

function Demo.arreter()
	partie += 1
end

function Demo.lancer()
	Demo.remplir()
	Etat.changer("pieces", 600)
	Etat.changer("cadeau", { jour = 2, pret = true, attente = 30000 })
	Etat.changer("robux", { Respawn = 39, BoxDragon = 49, BoxCeleste = 99, BoxPremium = 99, VIP = 249, PackDepart = 79, PiecesDouble = 349, Compagnon2 = 199, Pieces500 = 49, Pieces1500 = 129, Pieces4000 = 299, Boost = 39, SecondeChance = 49, Passe1 = 199 })
	Etat.changer("styles", { comp_Renard = true, comp_Lapin = true, skin_Erable_EpeePetale = true, skin_Lave_EpeePetale = true, skin_Floraison_EpeePetale = true, skin_Givre_ArcBranche = true, skin_Dragon_MasseTronc = true, fleur_or = true })
	Etat.changer("doubles", { skin_Lave_EpeePetale = 2, comp_Lapin = 1 })
	Etat.changer("presence", { s = 1260, pris = 1 })
	Etat.changer("credits", { s1_points = 330, VIP = 1, Boost = 900 })
	Etat.changer("porte", { compagnon = "comp_Renard", skin_EpeePetale = "Lave" })
	Etat.changer("record", 13)
	Etat.changer("fini", 1)
	Etat.changer("marchand", { offres = { "orchidee", "the", "essences" }, pris = {} })
	Etat.changer("decouverts", { Fourmi = true, FourmiBraise = true, Chenille = true, Frelon = true, Scarabee = true, Luciole = true, Mante = true, Phalene = true, Tisseuse = true, Shogun = true })
	Etat.changer("poses", { tourelles = { n = 7, max = 12 }, pieges = { n = 8, max = 8 } })
	local a = Api.actions
	a.Acheter:quand(function(id: string)
		local n = A.niveau(Etat.v.niveaux, id)
		local prix = A.prix(id, n)
		if prix and Etat.v.pieces >= prix then
			local niveaux = table.clone(Etat.v.niveaux)
			niveaux[id] = n + 1
			Etat.changer("niveaux", niveaux)
			Etat.changer("pieces", Etat.v.pieces - prix)
		end
	end)
	a.Style:quand(function(id: string)
		local s = Styles.par[id]
		local porte = table.clone(Etat.v.porte)
		if Etat.v.styles[id] then
			porte[s.famille] = if porte[s.famille] == id then "" else id
		elseif s.prix and Etat.v.pieces >= s.prix then
			local styles = table.clone(Etat.v.styles)
			styles[id] = true
			porte[s.famille] = id
			Etat.changer("pieces", Etat.v.pieces - s.prix)
			Etat.changer("styles", styles)
		end
		Etat.changer("porte", porte)
	end)
	local function tirer(id: string)
		local theme, arme = Skins.tirer(Skins.parBox[id], Random.new())
		local styles = table.clone(Etat.v.styles)
		styles[if arme then Skins.id(theme, arme) else theme] = true
		Etat.changer("styles", styles)
		Api.box(id, theme, arme)
	end
	a.OuvrirBox:quand(function(id: string)
		Etat.changer("pieces", Etat.v.pieces - (Skins.parBox[id].prix or 0))
		tirer(id)
	end)
	a.AcheterRobux:quand(function(id: string)
		if id == "Respawn" then
			Api.mort(nil)
		else
			tirer(id)
		end
	end)
	a.Echanger:quand(function(n: number)
		local m = Etat.v.marchand
		if m then
			for id, k in Donnees.offre[m.offres[n]].cout do
				Etat.ajouter(id, -k)
			end
			local pris = table.clone(m.pris)
			pris[n] = true
			Etat.changer("marchand", { offres = m.offres, pris = pris })
		end
	end)
	a.Skin:quand(function(theme: string, arme: string)
		local porte = table.clone(Etat.v.porte)
		porte["skin_" .. arme] = if porte["skin_" .. arme] == theme then "" else theme
		Etat.changer("porte", porte)
	end)
	a.PrendreCadeau:quand(function()
		local c = Etat.v.cadeau
		if c and c.pret then
			Etat.changer("pieces", Etat.v.pieces + Styles.cadeaux[c.jour].pieces)
			Etat.changer("cadeau", { jour = c.jour % #Styles.cadeaux + 1, pret = false, attente = 30000 })
			Api.cadeau(c.jour, Styles.cadeaux[c.jour].pieces)
		end
	end)
	local groupe = 0
	a.CreerGroupe:quand(function(taille: number)
		groupe += 1
		local moi = groupe
		local joueurs = {}
		for i = 1, taille do
			table.insert(joueurs, { nom = AMIS[i], perso = i })
			Etat.changer("groupe", { taille = taille, joueurs = table.clone(joueurs) })
			task.wait(if i < taille then 0.8 else 0.9)
			if moi ~= groupe then
				return
			end
		end
		for n = 5, 1, -1 do
			Etat.changer("depart", n)
			task.wait(1)
			if moi ~= groupe then
				return
			end
		end
		Etat.changer("depart", nil)
		Etat.changer("groupe", nil)
		Api.partie()
		Demo.partie()
	end)
	a.QuitterGroupe:quand(function()
		groupe += 1
		Etat.changer("depart", nil)
		Etat.changer("groupe", nil)
	end)
	a.Fabriquer:quand(function(id: string)
		local r = Donnees.recettes[id]
		for m, n in r.cout do
			Etat.ajouter(m, -n)
		end
		Etat.ajouter(id, r.donne)
	end)
	a.Jeter:quand(function(id: string, n: number)
		Etat.ajouter(id, -n)
		local trou = table.clone(Etat.v.trou)
		trou[id] = (trou[id] or 0) + n
		Etat.changer("trou", trou)
	end)
	a.ToutJeter:quand(function()
		local trou, sac = table.clone(Etat.v.trou), table.clone(Etat.v.sac)
		for _, id in Donnees.ordre do
			trou[id] = (trou[id] or 0) + (sac[id] or 0)
			sac[id] = nil :: any
		end
		Etat.changer("trou", trou)
		Etat.changer("sac", sac)
	end)
	a.Rejouer:quand(function()
		Api.partie()
		Demo.partie()
	end)
	a.RetourLobby:quand(function()
		Demo.arreter()
		Api.titre()
	end)
end

return Demo
