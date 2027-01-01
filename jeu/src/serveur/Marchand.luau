--!strict
-- Le marchand de passage : il arrive certains matins, propose trois échanges et repart à la tombée de la nuit.
-- Ses échanges sont dans MenusBlossom/Donnees.troc. Chaque joueur le dessine lui-même (client/Marchand).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Construction = require(script.Parent.Construction)
local Inventaire = require(script.Parent.Inventaire)
local Monde = require(script.Parent.Monde)
local Progres = require(script.Parent.Progres)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

local Marchand = {}
local offres: { string }? = nil -- nil : il n'est pas là
local pris: { [Player]: { [number]: boolean } } = {}

-- Il passe les jours 2, 5, 8, 11...
function Marchand.vient(jour: number): boolean
	return jour % 3 == 2
end

function Marchand.montrer(j: Player)
	Reseau.a(j, "Etat", "marchand", if offres then { offres = offres, pris = pris[j] or {}, pos = Monde.marchand } else nil)
end

local function montrerTous()
	for _, j in Players:GetPlayers() do
		Marchand.montrer(j)
	end
end

function Marchand.arriver(jour: number)
	-- une arme, un coup de pouce et un lot de ressources, au hasard
	local par: { [string]: { string } } = {}
	for _, o in Donnees.troc do
		par[o.genre] = par[o.genre] or {}
		table.insert(par[o.genre], o.id)
	end
	local choix = {}
	for _, genre in { "arme", "bonus", "lot" } do
		table.insert(choix, par[genre][math.random(#par[genre])])
	end
	offres = choix
	table.clear(pris)
	montrerTous()
	Reseau.tous("Annonce", "marchand", jour)
end

function Marchand.partir()
	if offres then
		offres = nil
		table.clear(pris)
		montrerTous()
	end
end

-- Le thé et les sandales ne durent que jusqu'au matin
local function oublierBonus()
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("Courage") or j:GetAttribute("Vent") then
			j:SetAttribute("Courage", nil)
			j:SetAttribute("Vent", nil)
			Progres.corps(j)
		end
	end
end

function Marchand.matin(jour: number)
	oublierBonus()
	if Marchand.vient(jour) then
		Marchand.arriver(jour)
	end
end

function Marchand.vider()
	Marchand.partir()
	oublierBonus()
end

function Marchand.echanger(j: Player, n: any)
	local id = if offres and type(n) == "number" then offres[n] else nil
	if not id then
		return
	end
	local fait = pris[j] or {}
	pris[j] = fait
	if fait[n] then
		return
	end
	local o = Donnees.offre[id]
	if not Inventaire.depenser(j, o.cout) then
		Reseau.a(j, "Message", "Il te manque des ressources")
		return
	end
	fait[n] = true
	for objet, nombre in o.donne or {} do
		Inventaire.ajouter(j, objet, nombre)
		Reseau.a(j, "Gain", objet, nombre)
	end
	if o.bonus == "courage" then
		j:SetAttribute("Courage", 0.3)
	elseif o.bonus == "vent" then
		j:SetAttribute("Vent", 0.25)
		Progres.corps(j)
	elseif o.bonus == "arbre" then
		Arbre.soigner(Arbre.max * 0.3)
	elseif o.bonus == "reparer" then
		Construction.reparer(1)
	end
	Marchand.montrer(j)
	Reseau.a(j, "Bravo")
	Reseau.effet("Vente")
end

return Marchand
