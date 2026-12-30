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
local O: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Offres)
local Droits = require(script.Parent.Droits)

local Progres = {}
Progres.decalage = 0 -- pour les essais dans Studio : avance de quelques jours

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

-- A-t-il acheté cet article en Robux ?
function Progres.possede(j: Player, article: string): boolean
	return (Memoire.profil(j).credits[article] or 0) > 0
end

local function aujourdhui(): number
	return os.time() // 86400 + Progres.decalage
end

-- Temps de jeu du jour, en secondes, et combien de cadeaux il a déjà pris
local function presence(j: Player): { s: number, pris: number }?
	if not Memoire.sur(j) then
		return nil
	end
	local jour, p = aujourdhui(), Memoire.profil(j).presence
	if p.jour < jour then
		p = { jour = jour, depart = Memoire.temps(j), pris = 0 }
		Memoire.changer(j, { presence = p })
	end
	return { s = math.max(0, Memoire.temps(j) - p.depart), pris = p.pris }
end

function Progres.envoyer(j: Player)
	local p = Memoire.profil(j)
	Reseau.a(j, "Etat", "pieces", p.pieces)
	Reseau.a(j, "Etat", "niveaux", p.niveaux)
	Reseau.a(j, "Etat", "decouverts", p.insectes)
	Reseau.a(j, "Etat", "styles", p.styles)
	Reseau.a(j, "Etat", "doubles", p.doubles)
	Reseau.a(j, "Etat", "presence", presence(j))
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
	local deux = p.porte.compagnon2
	j:SetAttribute("Style_compagnon2", if deux and p.styles[deux] and Progres.possede(j, "Compagnon2") then deux else nil)
	j:SetAttribute("Vip", Progres.possede(j, "VIP") or nil)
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
		local porte: { [string]: string } = {}
		if p.porte[s.famille] == id then
			porte[s.famille] = ""
		elseif s.famille == "compagnon" and p.porte.compagnon2 == id then
			porte.compagnon2 = ""
		elseif s.famille == "compagnon" and Progres.possede(j, "Compagnon2") and p.styles[p.porte.compagnon or ""] then
			-- le premier est déjà là : celui-ci est le deuxième
			porte.compagnon2 = id
		else
			porte[s.famille] = id
		end
		Memoire.changer(j, { porte = porte })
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

-- Combien il en a
function Progres.nombre(j: Player, id: string): number
	local p = Memoire.profil(j)
	return (if p.styles[id] then 1 else 0) + (p.doubles[id] or 0)
end

-- Ce qu'il faut changer dans son profil quand il perd et reçoit ces objets ; un même objet peut y être plusieurs fois
function Progres.mouvement(j: Player, perd: { string }, recoit: { string }): any
	local p = Memoire.profil(j)
	local d: { [string]: number } = {}
	for _, id in perd do
		d[id] = (d[id] or 0) - 1
	end
	for _, id in recoit do
		d[id] = (d[id] or 0) + 1
	end
	local styles: { [string]: boolean }, doubles: { [string]: number }, porte: { [string]: string } = {}, {}, {}
	for id, n in d do
		local total = math.max(0, Progres.nombre(j, id) + n)
		if (total > 0) ~= (p.styles[id] == true) then
			styles[id] = total > 0
		end
		local plus = math.max(0, total - 1) - (p.doubles[id] or 0)
		if plus ~= 0 then
			doubles[id] = plus
		end
		if total == 0 then
			-- on ne porte plus ce qu'on n'a plus
			for famille, porteId in p.porte do
				local arme = string.match(famille, "^skin_(%a+)$")
				if porteId ~= "" and (if arme then K.id(porteId, arme) else porteId) == id then
					porte[famille] = ""
				end
			end
		end
	end
	return { styles = styles, doubles = doubles, porte = porte }
end

-- Rend un objet contre des pièces
function Progres.recycler(j: Player, id: any, n: any)
	local o = if type(id) == "string" then K.objet(id) else nil
	local valeur = if o then K.valeur(o) else nil
	if not valeur or type(n) ~= "number" or n ~= n or not Memoire.sur(j) then
		return
	end
	n = math.clamp(math.floor(n), 1, 100)
	if Progres.nombre(j, id) < n then
		return
	end
	local change = Progres.mouvement(j, table.create(n, id), {})
	change.pieces = valeur * n
	Memoire.changer(j, change)
	Progres.envoyer(j)
	Reseau.a(j, "Bravo")
	task.spawn(Memoire.sauver, j)
end

-- Tire un skin ou un compagnon et le donne. Sans arme, c'est un compagnon : il suit aussitôt le joueur.
-- Déjà à lui, il s'ajoute aux autres : le troisième résultat dit alors combien il en a. `plus` : ce qui change en même temps.
function Progres.tirer(j: Player, box: any, plus: any?): (string, string?, number?)
	local theme, arme = K.tirer(box, alea)
	local id = if arme then K.id(theme, arme) else theme
	local avant = Progres.nombre(j, id)
	local change = if plus then table.clone(plus) else {}
	for cle, valeur in Progres.mouvement(j, {}, { id }) do
		change[cle] = valeur
	end
	if avant == 0 and not arme then
		change.porte = { compagnon = id }
	end
	Memoire.changer(j, change)
	return theme, arme, if avant > 0 then avant + 1 else nil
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
	if not Droits.hasard(j) then
		Reseau.a(j, "Message", "Les box ne sont pas en vente dans ton pays. Les cadeaux en offrent !")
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
-- Une box offerte : elle s'ouvre à l'écran après `delai` secondes
local function boiteOfferte(j: Player, box: string, delai: number)
	local theme, arme, double = Progres.tirer(j, K.parBox[box])
	task.delay(delai, function()
		if j.Parent then
			Reseau.a(j, "Box", box, theme, arme, double)
			Progres.envoyer(j)
		end
	end)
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
		boiteOfferte(j, c.box, 2) -- d'abord le cadeau à l'écran, puis la box
	end
	task.spawn(Memoire.sauver, j)
end

-- Donne un lot connu d'avance ; `plus` : ce qui change en même temps
local function donnerLot(j: Player, lot: any, plus: any)
	local change = table.clone(plus)
	if lot.objet then
		local m = Progres.mouvement(j, {}, { lot.objet })
		change.doubles = m.doubles
		change.styles = change.styles or {}
		for id, a in m.styles do
			change.styles[id] = a
		end
	end
	change.pieces = (change.pieces or 0) + (lot.pieces or 0)
	Memoire.changer(j, change)
	if lot.box then
		boiteOfferte(j, lot.box, 0.8)
	end
	Progres.envoyer(j)
	task.spawn(Memoire.sauver, j)
end

-- Les cadeaux de temps de jeu, l'un après l'autre
function Progres.prendreTemps(j: Player)
	local e = presence(j)
	local suivant = if e then O.temps[e.pris + 1] else nil
	if not e or not suivant or e.s < suivant.minutes * 60 then
		return
	end
	local p = Memoire.profil(j).presence
	donnerLot(j, suivant.lot, { presence = { jour = p.jour, depart = p.depart, pris = e.pris + 1 } })
	Reseau.a(j, "Lot", suivant.lot)
end

------------------------------------------------------------ passe de saison
local POINTS = O.saison.id .. "_points"
function Progres.saison(j: Player, n: number)
	if n > 0 and Memoire.sur(j) then
		local avant = O.niveau(Memoire.profil(j).credits[POINTS] or 0)
		Memoire.changer(j, { credits = { [POINTS] = n } })
		local apres = O.niveau(Memoire.profil(j).credits[POINTS])
		if apres > avant then
			Reseau.a(j, "Message", `Passe de saison : niveau {apres} atteint !`)
		end
	end
end

-- Le lot du niveau `n`, sur la ligne offerte ou sur celle de la passe
function Progres.prendrePasse(j: Player, n: any, prime: any)
	if type(n) ~= "number" or not Memoire.sur(j) then
		return
	end
	prime = prime == true
	local lot = (if prime then O.saison.prime else O.saison.libre)[n]
	local p = Memoire.profil(j)
	if not lot or n > O.niveau(p.credits[POINTS] or 0) or p.styles[O.marque(prime, n)] or prime and not Progres.possede(j, O.saison.passe) then
		return
	end
	donnerLot(j, lot, { styles = { [O.marque(prime, n)] = true } })
	Reseau.a(j, "Lot", lot)
end

------------------------------------------------------------ articles en Robux
-- Ce qu'un article donne tout de suite. `recu` : le reçu Roblox, gardé en même temps. Renvoie ce qu'on montre.
function Progres.article(j: Player, nom: string, recu: { [string]: boolean })
	local a = O.article[nom]
	if nom == "PackDepart" then
		local change = Progres.mouvement(j, {}, O.PACK.objets)
		change.pieces, change.credits, change.achats = O.PACK.pieces, { [nom] = 1 }, recu
		Memoire.changer(j, change)
	elseif nom == "VIP" then
		local styles = {}
		for _, arme in K.armes do
			styles[K.id("Royal", arme.id)] = true
		end
		Memoire.changer(j, { styles = styles, credits = { [nom] = 1 }, achats = recu })
	elseif a and a.pieces then
		Memoire.changer(j, { pieces = a.pieces, achats = recu })
	else
		Memoire.changer(j, { credits = { [nom] = if nom == "Boost" then O.BOOST else 1 }, achats = recu })
	end
	Progres.envoyer(j)
	Reseau.a(j, "Merci", nom)
end

-- Le boost ne passe que pendant une partie (voir Partie.boucle)
function Progres.user(j: Player, dt: number)
	local reste = Memoire.profil(j).credits.Boost or 0
	if reste > 0 then
		Memoire.changer(j, { credits = { Boost = -math.min(reste, dt) } })
		Reseau.a(j, "Etat", "credits", Memoire.profil(j).credits)
	end
end

-- Multiplie les pièces gagnées en jouant
local function part(j: Player, booste: boolean): number
	return (1 + Progres.bonus(j, "pieces") + (if Progres.possede(j, "VIP") then O.VIP_PIECES else 0))
		* (if Progres.possede(j, "PiecesDouble") then 2 else 1) * (if booste then 2 else 1)
end
local boostees: { [string]: boolean } = {} -- « joueur_nuit » : le boost marchait à la fin de cette nuit
local function auBoost(j: Player): boolean
	return (Memoire.profil(j).credits.Boost or 0) > 0
end

-- Une nuit vient d'être survécue
function Progres.nuitFinie(n: number, mode: string)
	for _, j in Players:GetPlayers() do
		boostees[`{j.UserId}_{n}`] = auBoost(j) or nil
		Progres.saison(j, O.saison.nuit[mode] or 0)
		Progres.envoyer(j)
	end
end

-- Une espèce tuée pour la première fois : chaque joueur de la partie la découvre
function Progres.decouvrir(id: string)
	local d = insectes[id]
	if not d then
		return
	end
	for _, j in Players:GetPlayers() do
		if Memoire.sur(j) and not Memoire.profil(j).insectes[id] then
			local n = math.floor(A.decouverte(d) * part(j, auBoost(j)) + 0.5)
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
	table.clear(boostees)
	table.clear(gagnes)
end

-- Un joueur arrivé en route n'est payé que pour les nuits passées avec le groupe
function Progres.arriver(j: Player, nuits: number)
	payees[j.UserId] = payees[j.UserId] or nuits
end

-- Paie les nuits survécues, une seule fois chacune ; gagner rapporte plus dans une difficulté élevée (`rang`). Renvoie les pièces données.
function Progres.payer(j: Player, nuits: number, victoire: boolean, rang: number, mode: string?): number
	local deja = payees[j.UserId]
	if not deja then
		return 0
	end
	local n = 0
	for k = deja + 1, nuits do
		n += A.nuit(k) * part(j, boostees[`{j.UserId}_{k}`] == true)
	end
	payees[j.UserId] = math.max(deja, nuits)
	if victoire and not gagnes[j.UserId] then
		gagnes[j.UserId] = true
		n += A.VICTOIRE * rang * part(j, auBoost(j))
		Progres.saison(j, O.saison.victoire[mode or "facile"] or 0)
	end
	n = math.floor(n + 0.5)
	if n > 0 then
		Memoire.changer(j, { pieces = n })
		Progres.envoyer(j)
	end
	return n
end

return Progres
