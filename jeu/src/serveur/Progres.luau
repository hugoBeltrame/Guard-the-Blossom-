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

local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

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
		h.WalkSpeed = E.JOUEUR_VITESSE * (1 + Progres.bonus(j, "vitesse")) * (1 + (j:GetAttribute("Vent") :: number? or 0)) -- Vent : les sandales du marchand
	end
end

function Progres.envoyer(j: Player)
	local p = Memoire.profil(j)
	Reseau.a(j, "Etat", "pieces", p.pieces)
	Reseau.a(j, "Etat", "niveaux", p.niveaux)
	Reseau.a(j, "Etat", "decouverts", p.insectes)
	Reseau.a(j, "Etat", "styles", p.styles)
	Reseau.a(j, "Etat", "porte", p.porte)
	Reseau.a(j, "Etat", "credits", p.credits)
	Reseau.a(j, "Etat", "record", p.record)
	Reseau.a(j, "Etat", "fini", p.fini)
	Reseau.a(j, "Etat", "cadeau", if Memoire.sur(j) then Progres.cadeau(j) else nil)
	-- ce qu'il porte se voit chez tout le monde
	for _, f in S.familles do
		local id = p.porte[f.id]
		j:SetAttribute("Style_" .. f.id, if id and p.styles[id] then id else nil)
	end
	for _, a in K.armes do
		local theme = p.porte["skin_" .. a.id]
		j:SetAttribute("Skin_" .. a.id, if theme and p.styles[K.id(theme, a.id)] then theme else nil)
	end
end

-- Ce qui a été retiré de la boutique : on rend son prix, une seule fois
function Progres.rendre(j: Player)
	local p = Memoire.profil(j)
	local total, rendus = 0, {}
	for id, prix in S.RENDU do
		-- « traces_rendues » : l'ancienne marque, commune à toutes les traces
		local fait = p.styles["rendu_" .. id] or string.find(id, "^trace_") and p.styles.traces_rendues
		if p.styles[id] and not fait then
			total += prix
			rendus["rendu_" .. id] = true
		end
	end
	if total > 0 and Memoire.sur(j) then
		Memoire.changer(j, { pieces = total, styles = rendus })
		Reseau.a(j, "Message", `Les traces et les titres ont quitté la boutique : {total} pièces te sont rendues`)
	end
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

------------------------------------------------------------ styles
-- Un clic achète le style et l'enfile ; un autre clic l'enlève ou le remet
function Progres.style(j: Player, id: any)
	local s = if type(id) == "string" then S.par[id] else nil
	if not s then
		return
	end
	if not Memoire.sur(j) then
		Reseau.a(j, "Message", "Tes pièces ne sont pas encore chargées")
		return
	end
	local p = Memoire.profil(j)
	if p.styles[id] then
		Memoire.changer(j, { porte = { [s.famille] = if p.porte[s.famille] == id then "" else id } })
	elseif not s.prix then
		Reseau.a(j, "Message", "Il se cache dans la box Compagnon")
		return
	elseif p.pieces < s.prix then
		Reseau.a(j, "Message", "Il te manque " .. s.prix - p.pieces .. " pièces")
		return
	else
		Memoire.changer(j, { pieces = -s.prix, styles = { [id] = true }, porte = { [s.famille] = id } })
		Reseau.a(j, "Bravo")
	end
	Progres.envoyer(j)
end

------------------------------------------------------------ box de skins et de compagnons
local alea = Random.new()

-- Tire un skin ou un compagnon et le donne. Sans arme, c'est un compagnon : il suit aussitôt le joueur.
-- Un double devient des pièces. `plus` : ce qui change en même temps.
function Progres.tirer(j: Player, box: any, plus: any?): (string, string?, number?)
	local theme, arme = K.tirer(box, alea)
	local id = if arme then K.id(theme, arme) else theme
	local double: number? = if Memoire.profil(j).styles[id] then K.rangs[K.lot(theme).rang].double else nil
	local change = if plus then table.clone(plus) else {}
	if double then
		change.pieces = (change.pieces or 0) + double
	else
		change.styles = { [id] = true }
		if not arme then
			change.porte = { compagnon = id }
		end
	end
	Memoire.changer(j, change)
	return theme, arme, double
end

-- Ouvre une box payée en pièces
function Progres.box(j: Player, id: any)
	local box = if type(id) == "string" then K.parBox[id] else nil
	if not box or not box.prix then
		return
	end
	if not Memoire.sur(j) then
		Reseau.a(j, "Message", "Tes pièces ne sont pas encore chargées")
		return
	end
	local manque = box.prix - Memoire.profil(j).pieces
	if manque > 0 then
		Reseau.a(j, "Message", "Il te manque " .. manque .. " pièces")
		return
	end
	local theme, arme, double = Progres.tirer(j, box, { pieces = -box.prix })
	Reseau.a(j, "Box", box.id, theme, arme, double)
	Progres.envoyer(j)
	task.spawn(Memoire.sauver, j)
end

-- Met un skin sur une arme, ou l'enlève s'il y est déjà
function Progres.skin(j: Player, theme: any, arme: any)
	if type(theme) ~= "string" or type(arme) ~= "string" or not K.theme[theme] or not K.arme[arme] or not Memoire.sur(j) then
		return
	end
	local p = Memoire.profil(j)
	if p.styles[K.id(theme, arme)] then
		local cle = "skin_" .. arme
		Memoire.changer(j, { porte = { [cle] = if p.porte[cle] == theme then "" else theme } })
		Progres.envoyer(j)
	end
end

------------------------------------------------------------ cadeau du jour
Progres.decalage = 0 -- pour les essais dans Studio : avance de quelques jours
local function aujourdhui(): number
	return os.time() // 86400 + Progres.decalage
end

-- Un cadeau par jour. Sauter un jour ne fait rien perdre : la suite attend le joueur.
function Progres.cadeau(j: Player): { jour: number, pret: boolean, attente: number }
	local c = Memoire.profil(j).cadeau
	return { jour = c.n % #S.cadeaux + 1, pret = aujourdhui() > c.date, attente = 86400 - os.time() % 86400 }
end

function Progres.prendre(j: Player)
	if not Memoire.sur(j) then
		return
	end
	local info, p = Progres.cadeau(j), Memoire.profil(j)
	if not info.pret then
		return
	end
	local c = S.cadeaux[info.jour]
	Memoire.changer(j, { pieces = c.pieces, cadeau = { n = p.cadeau.n + 1, date = aujourdhui() } })
	Progres.envoyer(j)
	Reseau.a(j, "Cadeau", info.jour, c.pieces)
	if c.box then
		local theme, arme, double = Progres.tirer(j, K.parBox[c.box])
		-- d'abord les pièces du cadeau à l'écran, puis la box
		task.delay(2, function()
			if j.Parent then
				Reseau.a(j, "Box", c.box, theme, arme, double)
				Progres.envoyer(j)
			end
		end)
	end
	task.spawn(Memoire.sauver, j)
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

-- Paie les nuits survécues, une seule fois chacune ; gagner rapporte plus dans une difficulté élevée (`rang`). Renvoie les pièces données.
function Progres.payer(j: Player, nuits: number, victoire: boolean, rang: number): number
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
		n += A.VICTOIRE * rang
	end
	n = math.floor(n * (1 + Progres.bonus(j, "pieces")) + 0.5)
	if n > 0 then
		Memoire.changer(j, { pieces = n })
		Progres.envoyer(j)
	end
	return n
end

return Progres
