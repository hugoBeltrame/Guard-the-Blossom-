--!strict
-- Ce que le jeu retient d'un joueur d'une partie à l'autre : pièces, améliorations, insectes découverts, styles, skins, achats, cadeaux, record, temps de jeu, difficultés finies, tuto, réglages.
-- On n'écrit jamais un profil entier : seulement ce qui a changé, ajouté à ce qui est déjà gardé.
-- Une lecture ratée ne peut donc rien effacer. Dans Studio, l'accès est souvent fermé : tout marche, mais rien n'est gardé.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Classement = require(script.Parent.Classement)

local Memoire = {}

export type Profil = {
	pieces: number, niveaux: { [string]: number }, insectes: { [string]: boolean }, tuto: boolean,
	doubles: { [string]: number }, -- skins et compagnons en plus du premier
	presence: { jour: number, depart: number, pris: number }, -- cadeaux de temps de jeu : le jour, le temps total à son début, et ceux déjà pris
	styles: { [string]: boolean }, -- achetés ou gagnés ; dans `reste`, false : donné à un autre joueur
	porte: { [string]: string }, -- famille -> style porté, "" pour rien
	cadeau: { n: number, date: number }, -- cadeaux du jour déjà pris, et jour du dernier
	record: number, -- plus grand nombre de nuits en mode sans fin
	temps: number, -- secondes de jeu, lobby compris
	fini: number, -- difficultés terminées, dans l'ordre : 0 à 3
	credits: { [string]: number }, -- payés en Robux, pas encore utilisés
	achats: { [string]: boolean }, -- reçus Roblox déjà honorés : jamais deux fois le même
	reglages: { [string]: any }, -- musique, effets, petales (de 0 à 1) et secousses (oui ou non)
}
type Fiche = {
	vu: Profil, -- ce que le jeu utilise
	reste: Profil, -- ce qui n'est pas encore gardé ; `pieces`, `niveaux`, `temps` et `credits` sont des ajouts, le reste est une nouvelle valeur
	change: boolean,
	lu: boolean?, -- nil : lecture en cours ; false : elle a raté
	ecrit: boolean,
	depuis: number, -- le temps de jeu est compté jusqu'ici
	classe: number, -- dernière mise à jour du tableau du temps de jeu
}
local fiches: { [Player]: Fiche } = {}

local function vide(): Profil
	return { pieces = 0, niveaux = {}, insectes = {}, tuto = false, styles = {}, doubles = {}, presence = { jour = 0, depart = 0, pris = 0 }, porte = {}, cadeau = { n = 0, date = 0 }, record = 0, temps = 0, fini = 0, credits = {}, achats = {}, reglages = {} }
end

local function coffre(): DataStore?
	-- pendant un essai dans Studio, on ne touche jamais à la vraie sauvegarde du joueur
	if RunService:IsStudio() and workspace:GetAttribute("SansTuto") then
		return nil
	end
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("Joueurs")
	end)
	return if ok then res else nil
end

-- Ajoute `plus` à `p`, sur place : les constructions gardent un lien vers la table des niveaux.
-- `reste` : `p` est lui aussi une liste de changements, il doit se souvenir de ce qui a été donné (styles à `false`).
local function ajouter(p: Profil, plus: Profil, reste: boolean?)
	p.pieces += plus.pieces
	for id, n in plus.niveaux do
		p.niveaux[id] = (p.niveaux[id] or 0) + n
	end
	for id in plus.insectes do
		p.insectes[id] = true
	end
	p.tuto = p.tuto or plus.tuto
	for id, a in plus.styles do
		p.styles[id] = if a then true elseif reste then false else nil :: any
	end
	for id, n in plus.doubles do
		p.doubles[id] = (p.doubles[id] or 0) + n
		if p.doubles[id] == 0 then
			p.doubles[id] = nil
		end
	end
	if plus.presence.jour > p.presence.jour then
		p.presence = table.clone(plus.presence)
	elseif plus.presence.jour == p.presence.jour and plus.presence.jour > 0 then
		p.presence = { jour = p.presence.jour, depart = math.min(p.presence.depart, plus.presence.depart), pris = math.max(p.presence.pris, plus.presence.pris) }
	end
	for famille, id in plus.porte do
		p.porte[famille] = id
	end
	if plus.cadeau.date > p.cadeau.date then
		p.cadeau = plus.cadeau
	end
	p.record = math.max(p.record, plus.record)
	p.temps += plus.temps
	p.fini = math.max(p.fini, plus.fini)
	for id, n in plus.credits do
		p.credits[id] = (p.credits[id] or 0) + n
	end
	for recu in plus.achats do
		p.achats[recu] = true
	end
	for nom, valeur in plus.reglages do
		p.reglages[nom] = valeur
	end
end

local function relire(brut: any): Profil
	local p = vide()
	if type(brut) == "table" then
		p.pieces = if type(brut.pieces) == "number" then brut.pieces else 0
		p.tuto = brut.tuto == true
		if type(brut.niveaux) == "table" then
			for id, n in brut.niveaux do
				p.niveaux[id] = n
			end
		end
		if type(brut.insectes) == "table" then
			for id in brut.insectes do
				p.insectes[id] = true
			end
		end
		if type(brut.styles) == "table" then
			for id in brut.styles do
				p.styles[id] = true
			end
		end
		if type(brut.doubles) == "table" then
			for id, n in brut.doubles do
				p.doubles[id] = n
			end
		end
		local pr = brut.presence
		if type(pr) == "table" and type(pr.jour) == "number" and type(pr.depart) == "number" and type(pr.pris) == "number" then
			p.presence = { jour = pr.jour, depart = pr.depart, pris = pr.pris }
		end
		if type(brut.porte) == "table" then
			for famille, id in brut.porte do
				p.porte[famille] = id
			end
		end
		if type(brut.cadeau) == "table" and type(brut.cadeau.n) == "number" and type(brut.cadeau.date) == "number" then
			p.cadeau = { n = brut.cadeau.n, date = brut.cadeau.date }
		end
		p.record = if type(brut.record) == "number" then brut.record else 0
		p.temps = if type(brut.temps) == "number" then brut.temps else 0
		p.fini = if type(brut.fini) == "number" then brut.fini else 0
		if type(brut.credits) == "table" then
			for id, n in brut.credits do
				p.credits[id] = n
			end
		end
		if type(brut.achats) == "table" then
			for recu in brut.achats do
				p.achats[recu] = true
			end
		end
		if type(brut.reglages) == "table" then
			for nom, valeur in brut.reglages do
				p.reglages[nom] = valeur
			end
		end
	end
	return p
end

function Memoire.charger(j: Player)
	if fiches[j] then
		return
	end
	local f: Fiche = { vu = vide(), reste = vide(), change = false, lu = nil, ecrit = false, depuis = os.clock(), classe = os.clock() }
	fiches[j] = f
	local d = coffre()
	if d then
		for essai = 1, if RunService:IsStudio() then 1 else 4 do
			local ok, res = pcall(function()
				return d:GetAsync("j" .. j.UserId)
			end)
			if ok then
				ajouter(f.vu, relire(res))
				f.lu = true
				return
			end
			warn(`Lecture du profil ratée ({essai}) : {res}`)
			task.wait(essai)
		end
	end
	f.lu = false
end

-- Attend la fin de la lecture. Renvoie faux si le joueur est parti entre-temps.
function Memoire.attendre(j: Player): boolean
	if not fiches[j] and j.Parent then
		Memoire.charger(j)
	end
	while fiches[j] and fiches[j].lu == nil do
		task.wait(0.1)
	end
	return fiches[j] ~= nil
end

-- Le profil est-il sûr ? Sinon on ne laisse rien acheter : les vraies pièces sont inconnues.
function Memoire.sur(j: Player): boolean
	local f = fiches[j]
	return f ~= nil and (f.lu == true or (f.lu == false and RunService:IsStudio()))
end

function Memoire.profil(j: Player): Profil
	local f = fiches[j]
	return if f then f.vu else vide()
end

type Ajout = {
	pieces: number?, niveaux: { [string]: number }?, insectes: { [string]: boolean }?, tuto: boolean?,
	styles: { [string]: boolean }?, doubles: { [string]: number }?, presence: { jour: number, depart: number, pris: number }?, porte: { [string]: string }?, cadeau: { n: number, date: number }?, record: number?, fini: number?,
	credits: { [string]: number }?, achats: { [string]: boolean }?, reglages: { [string]: any }?,
}
function Memoire.changer(j: Player, plus: Ajout)
	local f = fiches[j]
	if f then
		local p: Profil = {
			pieces = plus.pieces or 0, niveaux = plus.niveaux or {}, insectes = plus.insectes or {}, tuto = plus.tuto == true,
			styles = plus.styles or {}, doubles = plus.doubles or {}, presence = plus.presence or { jour = 0, depart = 0, pris = 0 }, porte = plus.porte or {}, cadeau = plus.cadeau or { n = 0, date = 0 }, record = plus.record or 0, temps = 0, fini = plus.fini or 0,
			credits = plus.credits or {}, achats = plus.achats or {}, reglages = plus.reglages or {},
		}
		ajouter(f.vu, p)
		ajouter(f.reste, p, true)
		f.change = true
	end
end

-- Ajoute le temps passé depuis la dernière fois
local function pointer(f: Fiche)
	local n = math.floor(os.clock() - f.depuis)
	if f.lu and n >= 1 then
		f.depuis += n
		f.vu.temps += n
		f.reste.temps += n
		f.change = true
	end
end

-- Secondes de jeu, à l'instant
function Memoire.temps(j: Player): number
	local f = fiches[j]
	return if f and Memoire.sur(j) then f.vu.temps + math.floor(os.clock() - f.depuis) else 0
end

-- Garde ce qui a changé ; attend que ce soit fait
local function garder(j: Player, f: Fiche, part: boolean?)
	while f.ecrit do
		task.wait(0.1)
	end
	pointer(f)
	-- accès fermé dans Studio : inutile de réessayer sans fin
	if not f.change or (f.lu == false and RunService:IsStudio()) then
		return
	end
	local d = coffre()
	if not d then
		return
	end
	f.ecrit = true
	local envoi = f.reste
	f.reste, f.change = vide(), false
	local total = 0
	local ok, erreur = pcall(function()
		d:UpdateAsync("j" .. j.UserId, function(avant: any)
			local p = relire(avant)
			ajouter(p, envoi)
			total = p.temps
			return p, { j.UserId }
		end)
	end)
	if not ok then
		-- rien n'est perdu : on réessaiera avec la suite
		ajouter(envoi, f.reste, true) -- ce qui a changé entre-temps passe par-dessus
		f.reste = envoi
		f.change = true
		if not RunService:IsStudio() then
			warn("Profil non gardé : " .. tostring(erreur))
		end
	elseif part or os.clock() - f.classe > 180 then
		f.classe = os.clock()
		Classement.noter("temps", j, total)
	end
	f.ecrit = false
end

-- Renvoie vrai si tout est bien gardé
function Memoire.sauver(j: Player): boolean
	local f = fiches[j]
	if not f then
		return false
	end
	garder(j, f)
	return not f.change
end

function Memoire.tutoFait(j: Player): boolean
	return Memoire.attendre(j) and Memoire.profil(j).tuto
end

function Memoire.finirTuto(j: Player)
	if Memoire.attendre(j) and not Memoire.profil(j).tuto then
		Memoire.changer(j, { tuto = true })
		-- on attend la fin : le serveur du tuto ferme dès que le joueur le quitte
		Memoire.sauver(j)
	end
end

-- Le joueur s'en va : on insiste un peu
function Memoire.oublier(j: Player)
	local f = fiches[j]
	if not f then
		return
	end
	for essai = 1, if RunService:IsStudio() then 1 else 4 do
		garder(j, f, true)
		if not f.change then
			break
		end
		task.wait(essai)
	end
	fiches[j] = nil
end

task.spawn(function()
	while true do
		task.wait(20)
		for j, f in fiches do
			-- le temps de jeu seul ne s'écrit qu'une fois par minute
			if f.change or os.clock() - f.depuis > 60 then
				task.spawn(Memoire.sauver, j)
			end
		end
	end
end)

-- Le serveur s'arrête : on attend que tout le monde soit gardé
game:BindToClose(function()
	for j in fiches do
		task.spawn(Memoire.oublier, j)
	end
	local debut = os.clock()
	while next(fiches) and os.clock() - debut < 25 do
		task.wait(0.1)
	end
end)

return Memoire
