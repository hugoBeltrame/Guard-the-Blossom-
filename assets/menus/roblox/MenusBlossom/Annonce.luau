--!strict
-- Ce que dit chaque grand bandeau : le jour, la nuit, un boss, sa deuxième phase, le marchand. Le dessin est dans Bandeau.
-- Renvoie la durée en secondes.
local M = script.Parent
local Bandeau = require(M.Bandeau)
local Chefs = require(M.Chefs)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local hex = Color3.fromHex

local function fiche(id: string): any
	for _, d in Donnees.insectes do
		if d.id == id then
			return d
		end
	end
	return nil
end

-- `n` : le numéro du jour ou de la nuit, ou le nom du boss ; `vedette` : l'insecte montré sur le bandeau de la nuit
return function(parent: Instance, vl: number, vh: number, genre: string, n: any, special: string?, vedette: string?): number
	local f: any -- une Bandeau.Fiche
	if genre == "jour" then
		f = {
			bas = `JOUR {n}`, sous = "Récolte et construis avant la nuit",
			clair = hex("#fff3c4"), vif = hex("#ffb02e"), sombre = hex("#c4501f"),
			modele = "Soleil", zoom = 1.08, x = 0.8, y = -0.02, duree = 2.3, epais = 88, son = "jour", grain = "petale",
		}
	elseif genre == "nuit" then
		f = {
			bas = `NUIT {n}`, sous = "Les insectes attaquent le sakura !",
			clair = hex("#e6dcff"), vif = hex("#7a5cff"), sombre = hex("#1a1250"),
			modele = vedette or "Lune", geste = "Attaque", zoom = 1.3, x = 0.77, y = 0, duree = 2.3, epais = 88, son = "nuit", grain = "luciole",
		}
		local d = if vedette then fiche(vedette) else nil
		if d and not Etat.v.decouverts[d.id] then
			f.sous = `Nouvel insecte : {d.nom}`
		end
		local s = if special then Donnees.speciales[special] else nil
		if s then
			f.haut, f.sous, f.grain = s.titre, s.texte, s.grain
			f.vif, f.sombre = hex(s.bandes[3]), hex(s.bandes[1]):Lerp(hex(s.bandes[2]), 0.5)
			f.clair = hex(s.couleur):Lerp(Color3.new(1, 1, 1), 0.6)
			f.duree, f.epais = 2.7, 100
		end
	elseif genre == "tuto" then
		f = {
			haut = "TUTO", bas = "TERMINÉ", sous = "Tu sais tout : à toi de protéger le sakura !",
			clair = hex("#fff0fa"), vif = hex("#ff6fc4"), sombre = hex("#8a1f6a"),
			modele = "Soleil", zoom = 1.08, x = 0.83, y = -0.02, duree = 3.2, epais = 100, son = "tuto", grain = "petale",
		}
	elseif genre == "marchand" then
		f = {
			haut = "LE", bas = "MARCHAND", sous = "Il échange tes ressources contre des raretés",
			clair = hex("#ffeeb0"), vif = hex("#e8483c"), sombre = hex("#1d3f78"),
			modele = "Marchand", geste = "Salut", zoom = 1.08, x = 0.83, y = 0, duree = 3, epais = 100, son = "marchand", grain = "petale",
		}
	else
		local c = Chefs[n] or Chefs.Phalene
		f = {
			haut = if genre == "phase" then nil else c.haut, bas = c.bas, sous = c.sous, clair = c.clair, vif = c.vif, sombre = c.sombre,
			modele = if genre == "phase" then nil else n, geste = "Attaque", zoom = c.zoom, x = c.x, y = c.y, duree = 3.7, epais = 104, son = "boss", grain = "braise",
		}
		if genre == "phase" then
			f.bas, f.sous = "PHASE 2", `{c.haut} {c.bas}`
			f.duree, f.epais, f.son = 1.9, 46, "phase"
		end
	end
	return Bandeau(parent, vl, vh, f)
end
