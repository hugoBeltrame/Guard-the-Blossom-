--!strict
-- Les échanges entre deux joueurs du lobby : skins, compagnons, fleurs et pièces.
-- Le serveur garde les deux offres. Rien ne change de main avant que les deux aient dit PRÊT, et toucher à une offre annule les deux PRÊT.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Reseau = require(RS.Jeu.Reseau)
local Memoire = require(script.Parent.Memoire)
local Progres = require(script.Parent.Progres)
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

local Troc = { ouvert = false } -- ouvert : on est dans le lobby
Troc.MAX = 6 -- objets par offre
local PATIENCE = 30 -- secondes pour répondre à une demande

type Offre = { objets: { string }, pieces: number, pret: boolean }
type Echange = { joueurs: { Player }, offres: { [Player]: Offre }, compte: number?, tour: number }
local trocs: { [Player]: Echange } = {}
local recues: { [Player]: { de: Player } } = {} -- demande en attente de réponse
local envoyees: { [Player]: Player } = {}
local refus: { [string]: number } = {}

local function autre(t: Echange, j: Player): Player
	return if t.joueurs[1] == j then t.joueurs[2] else t.joueurs[1]
end

local function dire(j: Player)
	if not j.Parent then
		return
	end
	local e: any = nil
	local t = trocs[j]
	if t then
		local lui = autre(t, j)
		-- ce que l'autre a déjà ne peut pas lui être donné
		local deja = {}
		for id in Memoire.profil(lui).styles do
			if K.objet(id) then
				deja[id] = true
			end
		end
		e = { etat = "ouvert", nom = lui.DisplayName, id = lui.UserId, moi = t.offres[j], lui = t.offres[lui], deja = deja, compte = t.compte }
	elseif recues[j] then
		e = { etat = "invite", nom = recues[j].de.DisplayName, id = recues[j].de.UserId }
	elseif envoyees[j] then
		e = { etat = "attend", nom = envoyees[j].DisplayName, id = envoyees[j].UserId }
	end
	Reseau.a(j, "Etat", "troc", e)
end
local function direAuxDeux(t: Echange)
	for _, j in t.joueurs do
		dire(j)
	end
end

-- Roblox interdit l'échange d'objets payants à certains joueurs. Sans réponse, on refuse.
local permis: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function peut(j: Player): boolean
	if permis[j] == nil then
		local ok, res = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(j)
		end)
		if not ok then
			return false
		end
		permis[j] = (res :: any).IsPaidItemTradingAllowed == true
	end
	return permis[j]
end

local function libre(j: Player): boolean
	return j.Parent ~= nil and not trocs[j] and not recues[j] and not envoyees[j]
end

local function oublierDemande(cible: Player)
	local d = recues[cible]
	if d then
		recues[cible] = nil
		envoyees[d.de] = nil
		dire(cible)
		dire(d.de)
	end
end

-- Arrête tout ce que ce joueur a en cours
function Troc.quitter(j: Player)
	local t = trocs[j]
	if t then
		t.tour += 1
		local lui = autre(t, j)
		trocs[j], trocs[lui] = nil, nil
		dire(j)
		dire(lui)
		if lui.Parent then
			Reseau.a(lui, "Message", `{j.DisplayName} a arrêté l'échange`)
		end
	end
	if envoyees[j] then
		oublierDemande(envoyees[j])
	end
	local d = recues[j]
	if d then
		refus[`{d.de.UserId}_{j.UserId}`] = os.clock()
		Reseau.a(d.de, "Message", `{j.DisplayName} ne veut pas échanger`)
		oublierDemande(j)
	end
end

local function commencer(a: Player, b: Player)
	local t: Echange = { joueurs = { a, b }, offres = {}, compte = nil, tour = 0 }
	for _, j in t.joueurs do
		t.offres[j] = { objets = {}, pieces = 0, pret = false }
		trocs[j] = t
	end
	direAuxDeux(t)
end

local function accepter(j: Player)
	local d = recues[j]
	if d then
		recues[j], envoyees[d.de] = nil, nil
		commencer(d.de, j)
	end
end

local function inviter(j: Player, id: any)
	local cible = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
	if not cible or cible == j then
		return
	end
	if recues[j] and recues[j].de == cible then
		accepter(j) -- chacun a demandé à l'autre
		return
	elseif not libre(j) then
		return
	elseif not libre(cible) then
		Reseau.a(j, "Message", `{cible.DisplayName} est déjà en train d'échanger`)
		return
	elseif os.clock() - (refus[`{j.UserId}_{cible.UserId}`] or -99) < 20 then
		Reseau.a(j, "Message", "Attends un peu avant de redemander")
		return
	elseif not Memoire.sur(j) or not Memoire.sur(cible) then
		Reseau.a(j, "Message", "Vos objets ne sont pas encore chargés")
		return
	elseif not peut(j) then
		Reseau.a(j, "Message", "Roblox n'autorise pas les échanges sur ton compte")
		return
	elseif not peut(cible) then
		Reseau.a(j, "Message", `{cible.DisplayName} ne peut pas faire d'échange`)
		return
	end
	-- la réponse de Roblox a pu prendre du temps
	if not Troc.ouvert or not libre(j) or not libre(cible) then
		return
	end
	local d = { de = j }
	recues[cible], envoyees[j] = d, cible
	dire(j)
	dire(cible)
	task.delay(PATIENCE, function()
		if recues[cible] == d then
			oublierDemande(cible)
			if j.Parent then
				Reseau.a(j, "Message", `{cible.DisplayName} n'a pas répondu`)
			end
		end
	end)
end

-- Une offre a changé : plus personne n'est prêt
local function changer(t: Echange)
	t.tour += 1
	t.compte = nil
	for _, o in t.offres do
		o.pret = false
	end
	direAuxDeux(t)
end

-- Peut-il vraiment donner tout ça à l'autre, maintenant ?
local function valable(j: Player, lui: Player, o: Offre): boolean
	if not Memoire.sur(j) or Memoire.profil(j).pieces < o.pieces then
		return false
	end
	for _, id in o.objets do
		if not Memoire.profil(j).styles[id] or Memoire.profil(lui).styles[id] then
			return false
		end
	end
	return true
end

local function conclure(t: Echange)
	local a, b = t.joueurs[1], t.joueurs[2]
	local oa, ob = t.offres[a], t.offres[b]
	trocs[a], trocs[b] = nil, nil
	if not a.Parent or not b.Parent or not valable(a, b, oa) or not valable(b, a, ob) then
		for _, j in t.joueurs do
			dire(j)
			Reseau.a(j, "Message", "L'échange a été annulé")
		end
		return
	end
	for _, j in t.joueurs do
		local donne, recoit = t.offres[j], t.offres[autre(t, j)]
		local styles: { [string]: boolean }, porte: { [string]: string } = {}, {}
		for _, id in donne.objets do
			styles[id] = false
			-- on ne porte plus ce qu'on vient de donner
			local o = K.objet(id)
			local cle = if o.genre == "skin" then "skin_" .. o.arme else o.genre
			if Memoire.profil(j).porte[cle] == (if o.genre == "skin" then o.theme else id) then
				porte[cle] = ""
			end
		end
		for _, id in recoit.objets do
			styles[id] = true
		end
		Memoire.changer(j, { pieces = recoit.pieces - donne.pieces, styles = styles, porte = porte })
	end
	for _, j in t.joueurs do
		local recoit = t.offres[autre(t, j)]
		Progres.envoyer(j)
		Reseau.a(j, "Etat", "troc", { etat = "fini", nom = autre(t, j).DisplayName, id = autre(t, j).UserId, objets = recoit.objets, pieces = recoit.pieces })
		Reseau.a(j, "Bravo")
		task.spawn(Memoire.sauver, j)
	end
end

local function pret(j: Player, t: Echange, oui: boolean)
	local moi, lui = t.offres[j], t.offres[autre(t, j)]
	if oui and #moi.objets + #lui.objets + moi.pieces + lui.pieces == 0 then
		Reseau.a(j, "Message", "Mettez d'abord quelque chose à échanger")
		return
	end
	moi.pret = oui
	t.tour += 1
	t.compte = nil
	if not (moi.pret and lui.pret) then
		direAuxDeux(t)
		return
	end
	-- trois secondes pour changer d'avis
	local tour = t.tour
	task.spawn(function()
		for n = 3, 1, -1 do
			t.compte = n
			direAuxDeux(t)
			task.wait(1)
			if t.tour ~= tour or trocs[j] ~= t then
				return
			end
		end
		conclure(t)
	end)
end

function Troc.demander(j: Player, quoi: any, arg: any, oui: any)
	if not Troc.ouvert then
		return
	end
	local t = trocs[j]
	if quoi == "inviter" then
		inviter(j, arg)
	elseif quoi == "accepter" then
		accepter(j)
	elseif quoi == "annuler" then
		Troc.quitter(j)
	elseif not t then
		return
	elseif quoi == "objet" and type(arg) == "string" and K.objet(arg) then
		local lui = autre(t, j)
		local o = t.offres[j]
		local i = table.find(o.objets, arg)
		if oui ~= true then
			if i then
				table.remove(o.objets, i)
				changer(t)
			end
		elseif i or not Memoire.profil(j).styles[arg] then
			return
		elseif Memoire.profil(lui).styles[arg] then
			Reseau.a(j, "Message", `{lui.DisplayName} l'a déjà`)
		elseif #o.objets >= Troc.MAX then
			Reseau.a(j, "Message", `{Troc.MAX} objets au plus`)
		else
			table.insert(o.objets, arg)
			changer(t)
		end
	elseif quoi == "pieces" and type(arg) == "number" and arg == arg then
		local n = math.clamp(math.floor(arg), 0, math.max(0, Memoire.profil(j).pieces))
		if n ~= t.offres[j].pieces then
			t.offres[j].pieces = n
			changer(t)
		end
	elseif quoi == "pret" then
		pret(j, t, arg == true)
	end
end

function Troc.fermer()
	Troc.ouvert = false
	for _, j in Players:GetPlayers() do
		Troc.quitter(j)
	end
end

return Troc
