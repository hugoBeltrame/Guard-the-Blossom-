--!strict
-- Le sac de chaque joueur, sa barre rapide, la fabrication, et le trou commun où l'on jette les ressources.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local E = require(RS.Jeu.Equilibrage)
local Reseau = require(RS.Jeu.Reseau)
local Progres = require(script.Parent.Progres)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

local Inventaire = {}

type Fiche = { sac: { [string]: number }, barre: { string }, choix: number }
local fiches: { [Player]: Fiche } = {}
Inventaire.trou = {} :: { [string]: number }
Inventaire.bilan = { nuits = 0, insectes = 0, construits = 0, recoltes = 0 }

local function envoyer(j: Player)
	local f = fiches[j]
	if f then
		Reseau.a(j, "Etat", "sac", f.sac)
		Reseau.a(j, "Etat", "barre", f.barre)
	end
end

function Inventaire.equiper(j: Player, n: number?)
	local f = fiches[j]
	if not f then
		return
	end
	if n then
		f.choix = n
	end
	j:SetAttribute("Arme", f.barre[f.choix] or "")
end

-- Une arme fabriquée prend une case libre, sinon celle de sa version de base, sinon la dernière
local function ranger(f: Fiche, id: string)
	if table.find(f.barre, id) then
		return
	end
	if #f.barre < E.CASES_BARRE then
		table.insert(f.barre, id)
		return
	end
	local Catalogue = require(RS.Jeu.Catalogue)
	for i, autre in f.barre do
		if Catalogue[autre].objet == Catalogue[id].objet then
			f.barre[i] = id
			return
		end
	end
	f.barre[E.CASES_BARRE] = id
end

function Inventaire.ajouter(j: Player, id: string, n: number)
	local f = fiches[j]
	if not f then
		return
	end
	f.sac[id] = (f.sac[id] or 0) + n
	if E.armes[id] then
		ranger(f, id)
	end
	envoyer(j)
	Inventaire.equiper(j)
end

function Inventaire.compte(j: Player, id: string): number
	local f = fiches[j]
	return f and f.sac[id] or 0
end

function Inventaire.retirer(j: Player, id: string, n: number): boolean
	local f = fiches[j]
	if not f or (f.sac[id] or 0) < n then
		return false
	end
	f.sac[id] -= n
	if f.sac[id] <= 0 then
		f.sac[id] = nil :: any
		local place = table.find(f.barre, id)
		if place then
			table.remove(f.barre, place)
		end
	end
	envoyer(j)
	Inventaire.equiper(j)
	return true
end

-- Prend dans le sac, puis dans le trou ce qui manque. Renvoie faux, sans rien prendre, s'il n'y a pas assez.
function Inventaire.depenser(j: Player, cout: { [string]: number }): boolean
	local f = fiches[j]
	if not f then
		return false
	end
	for m, n in cout do
		if (f.sac[m] or 0) + (Inventaire.trou[m] or 0) < n then
			return false
		end
	end
	for m, n in cout do
		local pris = math.min(n, f.sac[m] or 0)
		if pris > 0 then
			f.sac[m] -= pris
			if f.sac[m] <= 0 then
				f.sac[m] = nil :: any
			end
		end
		if n > pris then
			Inventaire.trou[m] -= n - pris
		end
	end
	envoyer(j)
	Reseau.tous("Etat", "trou", Inventaire.trou)
	return true
end

function Inventaire.fabriquer(j: Player, id: any)
	local r = if type(id) == "string" then Donnees.recettes[id] else nil
	local f = fiches[j]
	-- les constructions se paient avec le trou, elles ne vont pas dans le sac
	if r and f and (r.objet or E.armes[id]) and Inventaire.depenser(j, r.cout) then
		Inventaire.ajouter(j, id, r.donne)
	end
end

function Inventaire.jeter(j: Player, id: any, n: any)
	if type(id) ~= "string" or type(n) ~= "number" or n ~= n or not Donnees.objets[id] then
		return
	end
	n = math.clamp(math.floor(n), 1, 1000)
	if Inventaire.retirer(j, id, n) then
		Inventaire.trou[id] = (Inventaire.trou[id] or 0) + n
		Reseau.tous("Etat", "trou", Inventaire.trou)
	end
end

-- Tout ce qui sert à construire part dans le trou d'un coup ; les armes restent dans le sac
function Inventaire.toutJeter(j: Player)
	local f = fiches[j]
	if not f then
		return
	end
	for id in Donnees.objets do
		local n = f.sac[id]
		if n and n > 0 then
			Inventaire.trou[id] = (Inventaire.trou[id] or 0) + n
			f.sac[id] = nil :: any
		end
	end
	envoyer(j)
	Reseau.tous("Etat", "trou", Inventaire.trou)
end

-- Remplit le trou (cadeau du tuto, construction démontée)
function Inventaire.offrir(quoi: { [string]: number })
	for id, n in quoi do
		Inventaire.trou[id] = (Inventaire.trou[id] or 0) + n
	end
	Reseau.tous("Etat", "trou", Inventaire.trou)
end

-- Paie une construction, ou son amélioration, avec le contenu du trou. Renvoie ce qui a été payé, ou rien.
function Inventaire.payer(id: string, amelioration: boolean?): { [string]: number }?
	local r = Donnees.recettes[id]
	if not r then
		return nil
	end
	local cout: { [string]: number } = if amelioration then Donnees.coutAmelioration(id) else r.cout
	for m, n in cout do
		if (Inventaire.trou[m] or 0) < n then
			return nil
		end
	end
	for m, n in cout do
		Inventaire.trou[m] -= n
	end
	Reseau.tous("Etat", "trou", Inventaire.trou)
	return cout
end

-- `vide` : sans les premières ressources
function Inventaire.commencer(j: Player, vide: boolean?)
	local f: Fiche = { sac = {}, barre = {}, choix = 1 }
	fiches[j] = f
	for id, n in E.DEPART :: { [string]: number } do
		if not vide or E.armes[id] then
			f.sac[id] = n
		end
	end
	local plus = Progres.bonus(j, "depart")
	if plus > 0 and not vide then
		for _, id in { "bois", "pierre", "feuille" } do
			f.sac[id] = (f.sac[id] or 0) + plus
		end
	end
	for _, id in { "HachePierre", "PiochePierre" } do
		if f.sac[id] then
			ranger(f, id)
		end
	end
	envoyer(j)
	Reseau.a(j, "Etat", "trou", Inventaire.trou)
	Inventaire.equiper(j, 1)
end

function Inventaire.a(j: Player): boolean
	return fiches[j] ~= nil
end

function Inventaire.vider()
	-- on repose son arme : elle ne suit pas dans le lobby
	for _, j in Players:GetPlayers() do
		j:SetAttribute("Arme", nil)
	end
	table.clear(fiches)
	Inventaire.trou = {}
	Inventaire.bilan = { nuits = 0, insectes = 0, construits = 0, recoltes = 0 }
end

function Inventaire.oublier(j: Player)
	fiches[j] = nil
end

return Inventaire
