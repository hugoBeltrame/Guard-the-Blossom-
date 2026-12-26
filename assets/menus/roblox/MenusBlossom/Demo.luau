--!strict
-- Fausses données pour essayer les menus sans le reste du jeu (Config.demo = true).
local M = script.Parent
local A = require(M.Ameliorations)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)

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
			Api.annoncer(if jour % 5 == 0 then "boss" else "nuit", if jour % 5 == 0 then nil else jour)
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
	Etat.changer("decouverts", { Fourmi = true, Chenille = true, Frelon = true })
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
		for n = 3, 1, -1 do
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
	a.RetourLobby:quand(Demo.arreter)
end

return Demo
