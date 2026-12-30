--!strict
-- Les chiffres montrés dans l'arsenal et à la table : dégâts, vitesse d'attaque, portée... lus dans Equilibrage, donc toujours justes.
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Catalogue = require(RS.Jeu.Catalogue)
local E = require(RS.Jeu.Equilibrage)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

export type Stat = { nom: string, texte: string, part: number, couleur: string }
export type Fiche = { genre: string, mots: { { string } }, stats: { Stat }, court: string? }

local ROUGE, OR, BLEU, VERT = "#ff6a7a", "#ffc53a", "#6ad0ff", "#8fdc5a"
local EFFETS = { feu = { "FEU", "#c8481e" }, poison = { "POISON", "#4a8a2a" }, gel = { "GEL", "#2a7ab8" }, eblouir = { "ÉBLOUIT", "#b8902a" } } :: { [string]: { string } }
local GENRES = { coup = "melee", tir = "distance", sort = "magie", bombe = "bombe", bouclier = "soutien", vent = "soutien" } :: { [string]: string }

local function part(x: number, bas: number, haut: number): number
	return math.clamp(math.log(math.max(x, bas) / bas) / math.log(haut / bas), 0.05, 1)
end
local function virgule(x: number): string
	return (string.gsub(string.format("%.1f", x), "%.", ","))
end
local function cadence(parSeconde: number, haut: number): Stat
	return { nom = "VITESSE", texte = virgule(parSeconde) .. "/s", part = parSeconde / haut, couleur = OR }
end

return function(id: string): Fiche
	local mots: { { string } } = {}
	local stats: { Stat } = {}
	local a, t, p = E.armes[id], E.tourelles[id], E.pieges[id]
	local effet = (a or t or p or {} :: any).effet
	if effet then
		table.insert(mots, EFFETS[effet])
	end
	if a then
		local action = Catalogue[id].anims.Action
		local coups = if action.impacts then #action.impacts else 1
		if a.anti_air then
			table.insert(mots, { "ANTI-VOL", "#2a64b8" })
		end
		stats[1] = { nom = "DÉGÂTS", texte = if coups > 1 then `{a.degats} x{coups}` else tostring(a.degats), part = part(a.degats * coups, 6, 75), couleur = ROUGE }
		stats[2] = cadence(1 / (action.duree * 0.92), 2)
		stats[3] = { nom = "PORTÉE", texte = tostring(a.portee), part = part(a.portee, 5, 130), couleur = BLEU }
		-- combien d'insectes un coup atteint
		stats[4] = if a.zone then { nom = "ZONE", texte = tostring(a.zone), part = a.zone / 14, couleur = VERT }
			else { nom = "TOUCHE", texte = tostring(a.cibles or a.perce or 1), part = (a.cibles or a.perce or 1) / 7, couleur = VERT }
		return { genre = GENRES[a.genre], mots = mots, stats = stats, court = tostring(a.degats * coups) }
	elseif t then
		local soin = t.genre == "soin"
		stats[1] = { nom = if soin then "SOIN" else "DÉGÂTS", texte = tostring(t.degats), part = part(t.degats, 8, 600), couleur = if soin then VERT else ROUGE }
		stats[2] = cadence(1 / t.pause, 0.8)
		stats[3] = { nom = "PORTÉE", texte = tostring(t.portee), part = part(t.portee, 8, 110), couleur = BLEU }
		stats[4] = { nom = "VIE", texte = tostring(t.pv), part = part(t.pv, 120, 1200), couleur = VERT }
		return { genre = Donnees.vise[id] or "soutien", mots = mots, stats = stats, court = tostring(t.degats) }
	elseif p then
		stats[1] = { nom = "DÉGÂTS", texte = tostring(p.degats), part = part(p.degats, 3, 260), couleur = ROUGE }
		stats[2] = cadence(1 / p.pause, 1)
		stats[3] = { nom = "USAGES", texte = tostring(p.usages), part = part(p.usages, 8, 90), couleur = VERT }
		return { genre = "piege", mots = mots, stats = stats, court = tostring(p.degats) }
	end
	local f = Catalogue[id]
	local matiere = f and string.match(id, "Bois$") or f and string.match(id, "Pierre$") or f and string.match(id, "Sakura$")
	if matiere and E.solidites[f.objet] then
		local pv = math.floor((E.murs :: any)[matiere] * E.solidites[f.objet])
		stats[1] = { nom = "SOLIDITÉ", texte = tostring(pv), part = part(pv, 100, 2800), couleur = VERT }
		return { genre = "mur", mots = mots, stats = stats, court = tostring(pv) }
	end
	return { genre = "materiau", mots = mots, stats = stats }
end
