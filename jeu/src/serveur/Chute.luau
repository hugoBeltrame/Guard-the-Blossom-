--!strict
-- Un joueur est tombé : sa fleur garde sa place et pousse jusqu'à son retour.
-- Un coéquipier qui reste à côté de la fleur le ramène plus vite, là où il est tombé.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Partie = require(script.Parent.Partie)

local Chute = {}

type Tombe = { joueur: Player?, repere: Part, retour: number, releve: number, pos: Vector3? }
local tombes: { Tombe } = {}
-- Les joueurs lisent tout ici (client/Mort) : Id, Nom, Debut et Retour (heures du serveur), Aide, Releve (0 à 1), Par
local dossier = Instance.new("Folder")
dossier.Name = "Tombes"
dossier.Parent = workspace

-- C'est nous qui ramenons les joueurs, pas Roblox
Players.RespawnTime = 1e6

local function vivant(j: Player): Vector3?
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if h and r and h.Health > 0 then r.Position else nil
end

local function debout(sauf: Player?): boolean
	for _, j in Players:GetPlayers() do
		if j ~= sauf and vivant(j) then
			return true
		end
	end
	return false
end

local function creer(j: Player?, nom: string, id: number, pos: Vector3?): Tombe
	local maintenant = workspace:GetServerTimeNow()
	local duree = if Partie.active and not Partie.finie then E.RETOUR else E.RETOUR_LOBBY
	local p = Instance.new("Part")
	p.Name = nom
	p.Size, p.Transparency = Vector3.one, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Position = pos or Vector3.new(0, -400, 0)
	p:SetAttribute("Id", id)
	p:SetAttribute("Nom", nom)
	p:SetAttribute("Debut", maintenant)
	p:SetAttribute("Retour", maintenant + duree)
	p.Parent = dossier
	local t: Tombe = { joueur = j, repere = p, retour = maintenant + duree, releve = 0, pos = pos }
	table.insert(tombes, t)
	return t
end

local function enlever(t: Tombe)
	local i = table.find(tombes, t)
	if i then
		table.remove(tombes, i)
	end
	t.repere:Destroy()
end

function Chute.oublier(j: Player)
	for _, t in table.clone(tombes) do
		if t.joueur == j then
			enlever(t)
		end
	end
end

function Chute.tomber(j: Player, c: Model)
	Chute.oublier(j)
	local r = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos: Vector3? = nil
	if r then
		r.Anchored = true -- le corps reste en place : chez les joueurs, un double joue la chute (client/Mort)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { c }
		local sol = workspace:Raycast(r.Position + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), params)
		local y = if sol then sol.Position.Y else Grille.sol(r.Position.X, r.Position.Z)
		-- tombé dans le vide : personne ne peut aller le chercher
		pos = if y then Vector3.new(r.Position.X, y, r.Position.Z) else nil
	end
	creer(j, j.DisplayName, j.UserId, pos)
end

-- Pour les essais dans Studio : un faux coéquipier à terre
function Chute.essai(pos: Vector3)
	creer(nil, "Mika", 1, pos)
end

local function ramener(t: Tombe, par: Player?)
	enlever(t)
	local j = t.joueur
	if par then
		Reseau.tous("Message", `{par.DisplayName} a relevé {t.repere:GetAttribute("Nom")} !`)
	end
	if not j or not j.Parent then
		return
	end
	local ok, erreur = pcall(j.LoadCharacterAsync, j)
	if not ok then
		warn("Retour impossible : " .. tostring(erreur))
		if j.Parent and not vivant(j) then
			task.wait(1)
			pcall(j.LoadCharacterAsync, j)
		end
	end
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if par and t.pos and c and h then
		c:PivotTo(CFrame.new(t.pos + Vector3.new(0, 3.2, 0)) * c:GetPivot().Rotation)
		h.Health = h.MaxHealth * E.RELEVER.vie
	end
end

function Chute.aTerre(j: Player): boolean
	for _, t in tombes do
		if t.joueur == j then
			return true
		end
	end
	return false
end

-- Il a payé pour ne pas attendre
function Chute.revenir(j: Player)
	for _, t in table.clone(tombes) do
		if t.joueur == j then
			task.spawn(ramener, t, nil)
		end
	end
end

function Chute.avancer(dt: number)
	local maintenant = workspace:GetServerTimeNow()
	for _, t in table.clone(tombes) do
		local aide: Player? = nil
		-- quelqu'un peut-il encore venir le chercher ?
		local possible = t.pos ~= nil and Partie.active and not Partie.finie and debout(t.joueur)
		if t.repere:GetAttribute("Aide") ~= possible then
			t.repere:SetAttribute("Aide", possible)
		end
		if t.pos and possible then
			for _, j in Players:GetPlayers() do
				local p = if j ~= t.joueur then vivant(j) else nil
				if p and ((p - t.pos) * Vector3.new(1, 0, 1)).Magnitude < E.RELEVER.rayon and math.abs(p.Y - t.pos.Y) < 9 then
					aide = j
				end
			end
		end
		local avant = t.releve
		t.releve = math.clamp(avant + (if aide then dt / E.RELEVER.duree else -dt / 2), 0, 1)
		if t.releve ~= avant then
			t.repere:SetAttribute("Releve", t.releve)
		end
		local par = if aide then aide.DisplayName else nil
		if t.repere:GetAttribute("Par") ~= par then
			t.repere:SetAttribute("Par", par)
		end
		if aide and t.releve >= 1 then
			task.spawn(ramener, t, aide)
		elseif maintenant >= t.retour then
			task.spawn(ramener, t, nil)
		end
	end
end

task.spawn(function()
	while true do
		Chute.avancer(task.wait(0.1))
	end
end)

return Chute
