--!strict
-- Démarre le serveur : la même place sert de lobby (serveur public) et de partie (serveur privé réservé).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Reseau = require(RS.Jeu.Reseau)
local E = require(RS.Jeu.Equilibrage)
local Combat = require(script.Combat)
local Construction = require(script.Construction)
local Inventaire = require(script.Inventaire)
local Lobby = require(script.Lobby)
local Monde = require(script.Monde)
local Partie = require(script.Partie)

local prive = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local prets: { [Player]: boolean } = {}

Players.RespawnTime = 6
Monde.construire()
workspace:SetAttribute("Nuit", false)
workspace:SetAttribute("Vie", 1)

local function joueur(j: Player)
	local function corps(c: Model)
		local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			h.MaxHealth, h.Health = E.JOUEUR_PV, E.JOUEUR_PV
			h.WalkSpeed = 22
			h.UseJumpPower = false
			h.JumpHeight = 9
		end
	end
	j.CharacterAdded:Connect(corps)
	if j.Character then
		task.spawn(corps, j.Character)
	end
end
Players.PlayerAdded:Connect(joueur)
for _, j in Players:GetPlayers() do
	task.spawn(joueur, j)
end

Players.PlayerRemoving:Connect(function(j)
	Lobby.oublier(j)
	Inventaire.oublier(j)
	Combat.oublier(j)
	prets[j] = nil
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

Reseau.quand("Pret", limiter(2, function(j)
	prets[j] = true
	if Partie.active then
		Partie.accueillir(j)
	else
		Reseau.a(j, "Lobby", prive)
	end
end))
Reseau.quand("CreerGroupe", limiter(4, Lobby.creer))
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
Reseau.quand("Poser", limiter(8, enJeu(function(j, id, i, k, tour)
	local raison = Construction.poser(j, id, i, k, tour)
	if raison then
		Reseau.a(j, "Message", raison)
	end
end)))
Reseau.quand("Rejouer", limiter(2, function(j)
	Partie.rejouer(j)
end))
Reseau.quand("RetourLobby", limiter(2, function(j)
	if prive then
		local ok, erreur = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { j })
		if not ok then
			warn("Retour au lobby impossible : " .. tostring(erreur))
			Reseau.a(j, "Message", "Le retour a raté, réessaie !")
		end
	elseif Partie.active then
		-- dans Studio, tout se passe sur le même serveur
		Partie.arreter()
		Lobby.ouvrir()
		Reseau.tous("Lobby", false)
	end
end))

------------------------------------------------------------ départ
if prive then
	task.spawn(function()
		-- on attend tout le groupe, 40 secondes au plus
		local debut, attendus = os.clock(), 1
		while os.clock() - debut < 40 do
			local n = 0
			for j in prets do
				n += 1
				local info = j:GetJoinData().TeleportData
				if type(info) == "table" and type((info :: any).joueurs) == "number" then
					attendus = (info :: any).joueurs
				end
			end
			if n > 0 and n >= attendus then
				break
			end
			task.wait(0.5)
		end
		Partie.lancer()
	end)
else
	Lobby.surPlace = function()
		Lobby.fermer()
		Partie.lancer()
	end
	Lobby.ouvrir()
end

if RunService:IsStudio() then
	local essai = Instance.new("BindableFunction")
	essai.Name = "Essai"
	essai.OnInvoke = function(code: string, ...: any): any
		local o = Partie.essai()
		if code == "lancer" then
			(Lobby.surPlace :: () -> ())()
		elseif code == "etat" then
			return { v = o.v, arbre = o.Arbre.pv, vivants = #o.Insectes.vivants, trou = o.Inventaire.trou, noeuds = #o.Monde.noeuds, bilan = o.Inventaire.bilan }
		elseif code == "jour" then
			local duree = ...
			o.E.JOUR, o.E.PREMIER_JOUR = duree, duree
		elseif code == "tuer" then
			for _, x in table.clone(o.Insectes.vivants) do
				o.Insectes.blesser(x, 1e6)
			end
		elseif code == "insecte" then
			local id, chemin = ...
			o.Insectes.sortir(id, { chemin or 1 }, 1)
		elseif code == "donner" then
			local j, id, n = ...
			o.Inventaire.ajouter(j, id, n)
		elseif code == "blesser" then
			o.Arbre.blesser(...)
		end
		return true
	end
	essai.Parent = script
end

Partie.boucle()
