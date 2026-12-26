--!strict
-- Ce que le jeu retient d'un joueur d'une partie à l'autre : pièces, améliorations, insectes découverts, tuto.
-- On n'écrit jamais un profil entier : seulement ce qui a changé, ajouté à ce qui est déjà gardé.
-- Une lecture ratée ne peut donc rien effacer. Dans Studio, l'accès est souvent fermé : tout marche, mais rien n'est gardé.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Memoire = {}

type Profil = { pieces: number, niveaux: { [string]: number }, insectes: { [string]: boolean }, tuto: boolean }
type Fiche = {
	vu: Profil, -- ce que le jeu utilise
	reste: Profil, -- ce qui n'est pas encore gardé ; `pieces` et `niveaux` sont des ajouts
	change: boolean,
	lu: boolean?, -- nil : lecture en cours ; false : elle a raté
	ecrit: boolean,
}
local fiches: { [Player]: Fiche } = {}

local function vide(): Profil
	return { pieces = 0, niveaux = {}, insectes = {}, tuto = false }
end

local function coffre(): DataStore?
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("Joueurs")
	end)
	return if ok then res else nil
end

-- Ajoute `plus` à `p`, sur place : les constructions gardent un lien vers la table des niveaux
local function ajouter(p: Profil, plus: Profil)
	p.pieces += plus.pieces
	for id, n in plus.niveaux do
		p.niveaux[id] = (p.niveaux[id] or 0) + n
	end
	for id in plus.insectes do
		p.insectes[id] = true
	end
	p.tuto = p.tuto or plus.tuto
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
	end
	return p
end

function Memoire.charger(j: Player)
	if fiches[j] then
		return
	end
	local f: Fiche = { vu = vide(), reste = vide(), change = false, lu = nil, ecrit = false }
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

function Memoire.changer(j: Player, plus: { pieces: number?, niveaux: { [string]: number }?, insectes: { [string]: boolean }?, tuto: boolean? })
	local f = fiches[j]
	if f then
		local p: Profil = { pieces = plus.pieces or 0, niveaux = plus.niveaux or {}, insectes = plus.insectes or {}, tuto = plus.tuto == true }
		ajouter(f.vu, p)
		ajouter(f.reste, p)
		f.change = true
	end
end

-- Garde ce qui a changé ; attend que ce soit fait
local function garder(j: Player, f: Fiche)
	while f.ecrit do
		task.wait(0.1)
	end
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
	local ok, erreur = pcall(function()
		d:UpdateAsync("j" .. j.UserId, function(avant: any)
			local p = relire(avant)
			ajouter(p, envoi)
			return p, { j.UserId }
		end)
	end)
	if not ok then
		-- rien n'est perdu : on réessaiera avec la suite
		ajouter(f.reste, envoi)
		f.change = true
		if not RunService:IsStudio() then
			warn("Profil non gardé : " .. tostring(erreur))
		end
	end
	f.ecrit = false
end

function Memoire.sauver(j: Player)
	local f = fiches[j]
	if f then
		garder(j, f)
	end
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
		garder(j, f)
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
		for _, j in Players:GetPlayers() do
			task.spawn(Memoire.sauver, j)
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
