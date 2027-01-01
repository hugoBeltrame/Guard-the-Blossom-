--!strict
-- Démarre le serveur : la même place sert de lobby (serveur public) et de partie (serveur privé réservé).
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Reseau = require(RS.Jeu.Reseau)
local E = require(RS.Jeu.Equilibrage)
local Achats = require(script.Achats)
local Chute = require(script.Chute)
local Combat = require(script.Combat)
local Construction = require(script.Construction)
local Droits = require(script.Droits)
local Inventaire = require(script.Inventaire)
local Lobby = require(script.Lobby)
local Marchand = require(script.Marchand)
local Memoire = require(script.Memoire)
local Monde = require(script.Monde)
local Partie = require(script.Partie)
local Progres = require(script.Progres)
local Tableaux = require(script.Tableaux)
local Troc = require(script.Troc)
local Tuto = require(script.Tuto)
local Voyage = require(script.Voyage)

Achats.chance = Partie.chance
local prive = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local prets: { [Player]: boolean } = {}

-- le serveur public ne sert que de lobby : la map n'y est pas ; dans Studio, tout est au même endroit
if prive or RunService:IsStudio() then
	Monde.construire()
	Monde.ouvrir(prive)
end
workspace:SetAttribute("Nuit", false)
workspace:SetAttribute("Vie", 1)

local function joueur(j: Player)
	local function corps(c: Model)
		local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			Progres.corps(j)
			h.Health = h.MaxHealth
			h.UseJumpPower = false
			h.JumpHeight = 9
			h.BreakJointsOnDeath = false
			h.Died:Connect(function()
				if j.Character == c then
					Chute.tomber(j, c)
				end
			end)
			if Partie.active then
				-- le temps de sortir de sa fleur, rien ne peut le blesser
				local garde = Instance.new("ForceField")
				garde.Visible = false
				garde.Parent = c
				Debris:AddItem(garde, E.PROTEGE)
			end
		end
	end
	j.CharacterAdded:Connect(function(c)
		Chute.oublier(j)
		corps(c)
	end)
	if j.Character then
		task.spawn(corps, j.Character)
	end
	if Memoire.attendre(j) then
		Progres.corps(j)
		Progres.rendre(j)
		Progres.envoyer(j)
	end
end
Players.PlayerAdded:Connect(joueur)
for _, j in Players:GetPlayers() do
	task.spawn(joueur, j)
end

Players.PlayerRemoving:Connect(function(j)
	prets[j] = nil
	Troc.quitter(j)
	Lobby.oublier(j)
	Partie.quitter(j)
	Inventaire.oublier(j)
	Combat.oublier(j)
	Chute.oublier(j)
	Memoire.oublier(j)
end)

------------------------------------------------------------ demandes des joueurs
-- Au plus `max` demandes par seconde et par joueur
local function limiter(max: number, fn: (Player, ...any) -> ()): (Player, ...any) -> ()
	local comptes: { [Player]: { t: number, n: number } } = setmetatable({}, { __mode = "k" }) :: any
	return function(j, ...)
		local c = comptes[j]
		if not c or os.clock() - c.t > 1 then
			c = { t = os.clock(), n = 0 }
			comptes[j] = c
		end
		c.n += 1
		if c.n <= max then
			fn(j, ...)
		end
	end
end
local function enJeu(fn: (Player, ...any) -> ()): (Player, ...any) -> ()
	return function(j, ...)
		if Partie.active and not Partie.finie and Inventaire.a(j) then
			fn(j, ...)
		end
	end
end
local function pres(j: Player, lieu: Vector3): boolean
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and ((r.Position - lieu) * Vector3.new(1, 0, 1)).Magnitude < 24
end

-- Le tuto se joue seul, sur son propre serveur
local function faireTuto(j: Player)
	if prive or Partie.active then
		return
	end
	Lobby.oublier(j)
	Troc.quitter(j)
	if RunService:IsStudio() then
		Lobby.fermer()
		Partie.lancer(Tuto.derouler)
		return
	end
	-- on garde le profil pendant le voyage, sans l'attendre
	task.spawn(Memoire.sauver, j)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ joueurs = 1, tuto = true })
	Voyage.partir({ j }, "Le tuto se prépare", options, 4, Lobby.revenir)
end

-- Jamais joué : on commence par le tuto, sans passer par le menu
local function premiereFois(j: Player): boolean
	if RunService:IsStudio() and (workspace:GetAttribute("SansTuto") or #Players:GetPlayers() > 1) then
		return false -- pour tester le lobby
	end
	return Memoire.sur(j) and not Memoire.tutoFait(j)
end

Reseau.quand("Pret", limiter(2, function(j)
	-- la partie a besoin des améliorations de tout le groupe
	if not Memoire.attendre(j) or not j.Parent then
		return
	end
	Progres.envoyer(j)
	Reseau.a(j, "Etat", "reglages", Memoire.profil(j).reglages)
	task.spawn(function()
		Reseau.a(j, "Etat", "hasard", Droits.hasard(j))
	end)
	prets[j] = true
	if Partie.active then
		Partie.accueillir(j)
	elseif not prive and premiereFois(j) then
		faireTuto(j)
	else
		Reseau.a(j, "Lobby", prive)
	end
end))
Reseau.quand("Reglage", limiter(10, function(j, nom, valeur)
	if nom == "secousses" then
		if type(valeur) ~= "boolean" then
			return
		end
	elseif nom ~= "musique" and nom ~= "effets" and nom ~= "petales" or type(valeur) ~= "number" or valeur ~= valeur or valeur < 0 or valeur > 1 then
		return
	end
	Memoire.changer(j, { reglages = { [nom] = valeur } })
end))
Reseau.quand("CreerGroupe", limiter(4, Lobby.creer))
Reseau.quand("Acheter", limiter(6, function(j, id)
	Progres.acheter(j, id)
	Construction.compter(j) -- peut-être une tourelle ou un piège de plus
end))
Reseau.quand("Style", limiter(6, Progres.style))
Reseau.quand("OuvrirBox", limiter(2, Progres.box))
Reseau.quand("Skin", limiter(6, Progres.skin))
Reseau.quand("AcheterRobux", limiter(2, Achats.demander))
Reseau.quand("PrendreCadeau", limiter(2, Progres.prendre))
Reseau.quand("PrendreTemps", limiter(2, Progres.prendreTemps))
Reseau.quand("PrendrePasse", limiter(5, Progres.prendrePasse))
Reseau.quand("Recycler", limiter(5, Progres.recycler))
Reseau.quand("Troc", limiter(12, Troc.demander))
Reseau.quand("QuitterGroupe", limiter(4, Lobby.quitter))
Reseau.quand("Frapper", limiter(12, enJeu(Combat.frapper)))
Reseau.quand("ChoisirCase", limiter(20, enJeu(function(j, n)
	if type(n) == "number" and n % 1 == 0 and n >= 1 and n <= E.CASES_BARRE then
		Inventaire.equiper(j, n)
	end
end)))
Reseau.quand("Fabriquer", limiter(10, enJeu(function(j, id)
	if pres(j, Monde.table) then
		Inventaire.fabriquer(j, id)
	else
		Reseau.a(j, "Message", "Va à la table d'assemblage")
	end
end)))
Reseau.quand("Jeter", limiter(20, enJeu(function(j, id, n)
	if pres(j, Monde.trou) then
		Inventaire.jeter(j, id, n)
	else
		Reseau.a(j, "Message", "Va au trou près de l'arbre")
	end
end)))
Reseau.quand("ToutJeter", limiter(4, enJeu(function(j)
	if pres(j, Monde.trou) then
		Inventaire.toutJeter(j)
	else
		Reseau.a(j, "Message", "Va au trou près de l'arbre")
	end
end)))
Reseau.quand("Lacher", limiter(10, enJeu(Partie.deposer)))
Reseau.quand("Echanger", limiter(4, enJeu(function(j, n)
	if pres(j, Monde.marchand) then
		Marchand.echanger(j, n)
	else
		Reseau.a(j, "Message", "Approche-toi du marchand")
	end
end)))
Reseau.quand("Ameliorer", limiter(8, enJeu(function(j, bloc)
	local raison = Construction.ameliorer(j, bloc)
	if raison then
		Reseau.a(j, "Message", raison)
	end
end)))
Reseau.quand("Supprimer", limiter(8, enJeu(function(j, bloc)
	local raison = Construction.supprimer(j, bloc)
	if raison then
		Reseau.a(j, "Message", raison)
	end
end)))
Reseau.quand("PasserJour", limiter(3, enJeu(function(j)
	if Partie.tuto then
		Tuto.demanderNuit()
	else
		Partie.passerJour(j)
	end
end)))
Reseau.quand("PasserEtape", limiter(3, enJeu(function(_, n)
	if Partie.tuto then
		Tuto.passer(n)
	end
end)))
-- « Je sais jouer » : on ne propose plus le tuto
Reseau.quand("TutoVu", limiter(1, function(j)
	Memoire.finirTuto(j)
end))
Reseau.quand("Poser", limiter(8, enJeu(function(j, id, i, k, tour)
	local raison = Construction.poser(j, id, i, k, tour)
	if raison then
		Reseau.a(j, "Message", raison)
	end
end)))
Reseau.quand("Rejouer", limiter(2, function(j)
	Partie.rejouer(j)
end))
-- `bandeau` : les secondes que « TUTO TERMINÉ » reste encore à l'écran
local function rentrer(j: Player, bandeau: number?)
	if prive then
		-- le lobby doit retrouver les pièces : on garde tout avant de partir
		Partie.quitter(j)
		if not bandeau then
			Reseau.a(j, "Attente", "Retour au lobby")
		end
		Memoire.sauver(j)
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ retour = true, apresTuto = bandeau ~= nil })
		local reste = 0
		if bandeau then
			-- Roblox met une seconde ou deux à changer de serveur : on part pendant la fin du bandeau
			reste = math.min(bandeau, 1.2)
			task.wait(bandeau - reste)
		end
		Voyage.partir({ j }, "Retour au lobby", options, 10, function()
			j:Kick("Le retour au lobby a raté. Tes pièces sont gardées : relance le jeu !")
		end, reste)
	elseif Partie.active then
		if bandeau then
			task.wait(bandeau)
		end
		-- dans Studio, tout se passe sur le même serveur
		Partie.arreter()
		Lobby.ouvrir()
		Reseau.tous("Lobby", false)
		for _, q in Players:GetPlayers() do
			task.spawn(q.LoadCharacterAsync, q)
		end
	end
end
Reseau.quand("RetourLobby", limiter(2, function(j)
	if Partie.tuto then
		Memoire.finirTuto(j) -- il a choisi de sortir du tuto : on ne le relance pas à l'arrivée
	end
	rentrer(j)
end))
Tuto.fin = rentrer

Reseau.quand("FaireTuto", limiter(1, faireTuto))

------------------------------------------------------------ départ
if prive then
	task.spawn(function()
		-- on attend tout le groupe, mais pas plus de 12 secondes après le premier arrivé : les autres rejoignent en route
		local debut, attendus, guide, mode = os.clock(), 1, false, "facile"
		local premier = math.huge
		while os.clock() - debut < 60 and os.clock() - premier < 12 do
			local n = 0
			for j in prets do
				n += 1
				local info = j:GetJoinData().TeleportData
				if type(info) == "table" and type((info :: any).joueurs) == "number" then
					attendus = (info :: any).joueurs
					guide = (info :: any).tuto == true
					local m = (info :: any).mode
					if type(m) == "string" and E.modes[m] then
						mode = m
					end
				end
			end
			if n > 0 then
				premier = math.min(premier, os.clock())
				if n >= attendus then
					break
				end
			end
			task.wait(0.1)
		end
		Partie.lancer(if guide then Tuto.derouler else nil, mode)
	end)
else
	Lobby.surPlace = function(mode: string)
		Lobby.fermer()
		Partie.lancer(nil, mode)
	end
	Lobby.ouvrir()
end

if RunService:IsStudio() then
	local essai = Instance.new("BindableFunction")
	essai.Name = "Essai"
	essai.OnInvoke = function(code: string, ...: any): any
		local o = Partie.essai()
		if code == "lancer" then
			-- (difficulté, première nuit)
			local mode, n = ...
			o.aller(n or 1);
			(Lobby.surPlace :: (string) -> ())(mode or "facile")
		elseif code == "fini" then
			-- (joueur, nombre de difficultés finies)
			local j, n = ...
			Memoire.changer(j, { fini = n })
			Progres.envoyer(j)
		elseif code == "marchand" then
			Marchand.arriver(o.v.jour)
		elseif code == "etat" then
			return { v = o.v, arbre = o.Arbre.pv, vivants = #o.Insectes.vivants, trou = o.Inventaire.trou, noeuds = #o.Monde.noeuds, bilan = o.Inventaire.bilan }
		elseif code == "jour" then
			local duree = ...
			o.E.JOUR, o.E.PREMIER_JOUR = duree, duree
		elseif code == "tuer" then
			-- (objet, effet) : avec quoi, pour voir chaque façon de mourir
			local objet, effet = ...
			for _, x in table.clone(o.Insectes.vivants) do
				o.Insectes.blesser(x, 1e6, effet, nil, if objet then { de = x.pos - x.dir * 4, objet = objet } else nil)
			end
		elseif code == "victoire" then
			o.finir(true)
		elseif code == "insecte" then
			local id, chemin = ...
			o.Insectes.sortir(id, { chemin or 1 }, 1)
		elseif code == "donner" then
			local j, id, n = ...
			o.Inventaire.ajouter(j, id, n)
		elseif code == "blesser" then
			o.Arbre.blesser(...)
		elseif code == "speciale" then
			o.speciale(...) -- "lune", "brume", "pluie" ou "petales"
		elseif code == "atterre" then
			-- un faux coéquipier à terre, à dix pas du joueur
			local j = ...
			Chute.essai((j.Character :: Model):GetPivot().Position + Vector3.new(10, -3, 0))
		elseif code == "style" then
			local j, id = ...
			Memoire.changer(j, { styles = { [id] = true } })
			Progres.style(j, id)
		elseif code == "skin" then
			-- (joueur, thème, arme) : le donne et le met
			local j, theme, arme = ...
			Memoire.changer(j, { styles = { [`skin_{theme}_{arme}`] = true } })
			Progres.skin(j, theme, arme)
		elseif code == "mourir" then
			local j = ...
			((j.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid).Health = 0
		elseif code == "demain" then
			-- (joueur, nombre de jours)
			local j, n = ...
			Progres.decalage += n or 1
			Progres.envoyer(j)
		elseif code == "tableaux" then
			-- (combien de faux noms, de 0 à 10)
			Tableaux.essai(...)
		elseif code == "temps" then
			-- (joueur, minutes) : comme s'il jouait depuis plus longtemps aujourd'hui
			local j, m = ...
			local p = Memoire.profil(j).presence
			p.depart -= m * 60
			Progres.envoyer(j)
		elseif code == "saison" then
			-- (joueur, points)
			local j, n = ...
			Progres.saison(j, n)
			Progres.envoyer(j)
		elseif code == "pieces" then
			local j, n = ...
			Memoire.changer(j, { pieces = n })
			Progres.envoyer(j)
		end
		return true
	end
	essai.Parent = script
end

Partie.boucle()
