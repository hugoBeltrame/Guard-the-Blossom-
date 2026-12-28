-- Côté serveur : ce que les scènes demandent au vrai jeu (constructions, vagues, boss).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Serveur = game:GetService("ServerScriptService"):WaitForChild("Serveur")
local ordre = Instance.new("RemoteEvent")
ordre.Name = "OrdreTournage"
ordre.Parent = RS
local demande = Instance.new("RemoteFunction")
demande.Name = "DemandeTournage"
demande.Parent = RS
local essai = Serveur:WaitForChild("Essai", 60)
local Partie = require(Serveur.Partie)
local Construction = require(Serveur.Construction)
local Insectes = require(Serveur.Insectes)
local Inventaire = require(Serveur.Inventaire)
local Monde = require(Serveur.Monde)
local E = require(RS.Jeu.Equilibrage)
local PLAT = Vector3.new(1, 0, 1)
E.MAX_PIECES = 400

local function riche()
	local plein = {}
	for _, id in { "bois", "pierre", "feuille", "corde", "carapace", "dard", "aile", "lueur", "planche", "pierretaillee", "toile", "essence" } do
		plein[id] = 99999
	end
	Inventaire.trou = {}
	Inventaire.offrir(plein)
end
-- le personnage ne prend pas de coups pendant une scène
local function proteger(j)
	local c = j.Character
	if c and not c:FindFirstChild("ProtectionTournage") then
		local f = Instance.new("ForceField")
		f.Name, f.Visible, f.Parent = "ProtectionTournage", false, c
	end
end
local O = {}
function O.partie(j)
	if not Partie.active then
		essai:Invoke("jour", 1e7)
		essai:Invoke("lancer", "facile")
		task.wait(5)
	end
	return true
end
function O.vider(j)
	proteger(j)
	if Partie.active then
		Insectes.vider()
		Construction.vider()
		Partie.essai().v.nuit = false
		Insectes.special = nil
		workspace.Butin:ClearAllChildren()
		Partie.essai().Arbre.neuf()
		riche()
	end
	return true
end
function O.nuit(j, oui)
	Partie.essai().v.nuit = oui -- les tourelles ne tirent que la nuit
	return true
end
function O.poser(j, id, i, k, tour)
	return Construction.poser(j, id, i, k, tour or 0)
end
-- plusieurs pièces d'un coup : { {id, i, k, tour}, ... }
function O.poserTout(j, liste)
	local rates = {}
	for _, p in liste do
		local r = Construction.poser(j, p[1], p[2], p[3], p[4] or 0)
		if r then
			table.insert(rates, `{p[1]} {p[2]},{p[3]} : {r}`)
		end
	end
	return rates
end
-- améliore tout ce qui est à moins de `rayon` du point
function O.ameliorer(j, x, z, rayon, famille)
	for _, b in workspace.Constructions:GetChildren() do
		if b:IsA("BasePart") and ((b.Position - Vector3.new(x, 0, z)) * PLAT).Magnitude < rayon then
			local f = require(RS.Jeu.Catalogue)[b:GetAttribute("Modele")]
			if not famille or f.famille == famille then
				Construction.ameliorer(j, b)
			end
		end
	end
	return true
end
-- des insectes déjà en route : { {id, nombre}, ... }, terrier, distance à l'arbre au départ
function O.vague(j, liste, terrier, loin, force)
	local n = 0
	for _, l in liste do
		for _ = 1, l[2] do
			n += 1
			local fiche = require(RS.Jeu.Catalogue)[l[1]]
			local route = (if fiche.boss and not fiche.vole then Monde.gros else Monde.chemins)[terrier]
			local d, reste = loin + (n % 9) * 6 + math.random() * 6, {}
			for _, p in route do
				if (p * PLAT).Magnitude < d then
					table.insert(reste, p)
				end
			end
			if #reste >= 2 then
				local v = Insectes.creer(l[1], reste, force or 1)
				v.pos += Vector3.new(math.random(-10, 10), 0, math.random(-4, 4))
			end
		end
	end
	return n
end
function O.boss(j, id, terrier, loin)
	O.vague(j, { { id, 1 } }, terrier, loin, 1)
	return true
end
function O.blesserTout(j, part)
	for _, v in table.clone(Insectes.vivants) do
		Insectes.blesser(v, v.max * part)
	end
	return true
end
function O.zone(j, pos, rayon, degats)
	Insectes.zone(pos, rayon, degats)
	return true
end
function O.joueur(j, pos)
	proteger(j)
	local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	if r then
		r.Anchored = true
		r.CFrame = CFrame.new(pos)
		j.Character:FindFirstChildOfClass("Humanoid").Health = 1e6
	end
	return true
end
-- un coup sur l'arbre ou le rocher le plus proche
function O.recolter(j, pos, force)
	local mieux, loin = nil, math.huge
	for _, n in Monde.noeuds do
		local d = ((n.pos - pos) * PLAT).Magnitude
		if n.coups > 0 and d < loin then
			mieux, loin = n, d
		end
	end
	if mieux then
		Monde.recolter(j, mieux, force)
	end
	return loin
end
local function executer(j, nom, ...)
	local f = O[nom]
	if not f then
		return "ordre inconnu " .. tostring(nom)
	end
	local ok, r = pcall(f, j, ...)
	if not ok then
		warn("[plateau] " .. nom .. " : " .. tostring(r))
	end
	return r
end
ordre.OnServerEvent:Connect(executer)
demande.OnServerInvoke = executer
