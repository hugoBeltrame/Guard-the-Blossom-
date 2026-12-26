--!strict
-- Pièces, améliorations permanentes et découvertes : le serveur vérifie tout, les menus ne font que demander.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local E = require(RS.Jeu.Equilibrage)
local Reseau = require(RS.Jeu.Reseau)
local Memoire = require(script.Parent.Memoire)
local A: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Ameliorations)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

local Progres = {}

local insectes: { [string]: any } = {}
for _, d in Donnees.insectes do
	insectes[d.id] = d
end

-- La table des niveaux d'un joueur : elle reste à jour, et valable même après son départ
function Progres.niveaux(j: Player): { [string]: number }
	return Memoire.profil(j).niveaux
end

function Progres.valeur(niveaux: { [string]: number }?, id: string): number
	return A.valeur(niveaux, id)
end

function Progres.bonus(j: Player, id: string): number
	return A.valeur(Progres.niveaux(j), id)
end

-- Pour ce qui est commun à tous (l'arbre) : le meilleur niveau du groupe, sans cumul
function Progres.meilleur(id: string): number
	local m = 0
	for _, j in Players:GetPlayers() do
		m = math.max(m, Progres.bonus(j, id))
	end
	return m
end

-- 3,4 devient 3 ou 4 au hasard, et 3,4 en moyenne : les petits bonus comptent aussi
function Progres.arrondir(x: number): number
	return math.floor(x + math.random())
end

-- Vie et vitesse du personnage
function Progres.corps(j: Player)
	local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
	if h then
		local max = E.JOUEUR_PV + Progres.bonus(j, "vie")
		local plus = max - h.MaxHealth
		h.MaxHealth = max
		if h.Health > 0 and plus > 0 then
			h.Health = math.min(max, h.Health + plus)
		end
		h.WalkSpeed = E.JOUEUR_VITESSE * (1 + Progres.bonus(j, "vitesse"))
	end
end

function Progres.envoyer(j: Player)
	local p = Memoire.profil(j)
	Reseau.a(j, "Etat", "pieces", p.pieces)
	Reseau.a(j, "Etat", "niveaux", p.niveaux)
	Reseau.a(j, "Etat", "decouverts", p.insectes)
end

function Progres.acheter(j: Player, id: any)
	if type(id) ~= "string" or not A.par[id] then
		return
	end
	if not Memoire.sur(j) then
		Reseau.a(j, "Message", "Tes pièces ne sont pas encore chargées")
		return
	end
	local p = Memoire.profil(j)
	local prix = A.prix(id, A.niveau(p.niveaux, id))
	if not prix then
		return
	end
	if p.pieces < prix then
		Reseau.a(j, "Message", "Il te manque " .. prix - p.pieces .. " pièces")
		return
	end
	Memoire.changer(j, { pieces = -prix, niveaux = { [id] = 1 } })
	Progres.corps(j)
	Progres.envoyer(j)
	Reseau.a(j, "Bravo")
end

-- Une espèce tuée pour la première fois : chaque joueur de la partie la découvre
function Progres.decouvrir(id: string)
	local d = insectes[id]
	if not d then
		return
	end
	for _, j in Players:GetPlayers() do
		if Memoire.sur(j) and not Memoire.profil(j).insectes[id] then
			local n = A.decouverte(d)
			Memoire.changer(j, { pieces = n, insectes = { [id] = true } })
			Progres.envoyer(j)
			Reseau.a(j, "Decouverte", id, n)
		end
	end
end

------------------------------------------------------------ fin de partie
local payees: { [number]: number } = {} -- joueur -> dernière nuit déjà payée
local gagnes: { [number]: boolean } = {}

function Progres.nouvellePartie()
	table.clear(payees)
	table.clear(gagnes)
end

-- Un joueur arrivé en route n'est payé que pour les nuits passées avec le groupe
function Progres.arriver(j: Player, nuits: number)
	payees[j.UserId] = payees[j.UserId] or nuits
end

-- Paie les nuits survécues, une seule fois chacune. Renvoie les pièces données.
function Progres.payer(j: Player, nuits: number, victoire: boolean): number
	local deja = payees[j.UserId]
	if not deja then
		return 0
	end
	local n = 0
	for k = deja + 1, nuits do
		n += A.nuit(k)
	end
	payees[j.UserId] = math.max(deja, nuits)
	if victoire and not gagnes[j.UserId] then
		gagnes[j.UserId] = true
		n += A.VICTOIRE
	end
	n = math.floor(n * (1 + Progres.bonus(j, "pieces")) + 0.5)
	if n > 0 then
		Memoire.changer(j, { pieces = n })
		Progres.envoyer(j)
	end
	return n
end

return Progres
