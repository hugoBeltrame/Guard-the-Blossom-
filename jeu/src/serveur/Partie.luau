--!strict
-- Le déroulé d'une partie : jour, nuit, victoire ou défaite.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Construction = require(script.Parent.Construction)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Monde = require(script.Parent.Monde)

local Partie = { active = false, finie = false }
local numero = 0 -- change à chaque partie, pour arrêter l'ancienne
local v = { jour = 1, nuit = false, temps = 0, insectes = 0, insectesTotal = 0 } :: { [string]: any }
local votes: { [Player]: boolean } = {}

local butins = Instance.new("Folder")
butins.Name = "Butin"
butins.Parent = workspace

local function dire(cle: string, valeur: any)
	v[cle] = valeur
	Reseau.tous("Etat", cle, valeur)
end

------------------------------------------------------------ butin
local function lacher(x: Insectes.Vivant)
	Inventaire.bilan.insectes += 1
	dire("insectes", math.max(0, v.insectes - 1))
	for _, b in x.stats.butin do
		if math.random() <= b[3] then
			local p = Instance.new("Part")
			p.Name = b[1]
			p.Size = Vector3.one * 1.2
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
			local a = math.random() * 6.28
			local ou = x.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(1, math.ceil(x.rayon) + 2)
			local sol = require(RS.Jeu.Grille).sol(ou.X, ou.Z) or 16
			p.Position = Vector3.new(ou.X, math.max(sol, 0) + 1.5, ou.Z)
			p:SetAttribute("Nombre", b[2] * x.butin)
			p.Parent = butins
		end
	end
end
Insectes.tue = lacher

local function ramasser()
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and Inventaire.a(j) then
			for _, p in butins:GetChildren() do
				if p:IsA("BasePart") and (p.Position - r.Position).Magnitude < 9 then
					local n = p:GetAttribute("Nombre") :: number
					Inventaire.ajouter(j, p.Name, n)
					Reseau.a(j, "Gain", p.Name, n)
					p:Destroy()
				end
			end
		end
	end
end

------------------------------------------------------------ déroulé
local function finir(gagne: boolean)
	numero += 1
	Partie.finie = true
	table.clear(votes)
	Inventaire.bilan.nuits = if gagne then E.NUITS else v.jour - 1
	Reseau.tous("Etat", "bilan", Inventaire.bilan)
	Reseau.tous("Fin", gagne)
	workspace:SetAttribute("Nuit", false)
	if gagne then
		Insectes.vider()
	end
end

local function jour(moi: number, n: number): boolean
	dire("jour", n)
	dire("nuit", false)
	dire("temps", 0)
	workspace:SetAttribute("Nuit", false)
	Reseau.tous("Annonce", "jour", n)
	local duree = if n == 1 then E.PREMIER_JOUR else E.JOUR
	local debut = os.clock()
	while os.clock() - debut < duree do
		task.wait(1)
		if moi ~= numero then
			return false
		end
		dire("temps", math.min(1, (os.clock() - debut) / duree))
	end
	return true
end

local function nuit(moi: number, n: number): boolean
	local plan = E.nuits[n]
	local joueurs = math.max(1, #Players:GetPlayers())
	local force = E.solidite(n, joueurs)
	local file: { string } = {}
	for _, l in plan.liste do
		local boss = Catalogue[l[1]].boss or Catalogue[l[1]].objet == "Phalene"
		for _ = 1, if boss then 1 else math.ceil(l[2] * E.nombre(joueurs)) do
			table.insert(file, l[1])
		end
	end
	-- mélange, mais les boss arrivent aux deux tiers
	local ordre: { string }, chefs: { string } = {}, {}
	for _, id in file do
		if Catalogue[id].boss or Catalogue[id].objet == "Phalene" then
			table.insert(chefs, id)
		else
			table.insert(ordre, math.random(#ordre + 1), id)
		end
	end
	for _, id in chefs do
		table.insert(ordre, math.floor(#ordre * 0.66) + 1, id)
	end

	dire("insectesTotal", #ordre)
	dire("insectes", #ordre)
	dire("temps", 0)
	dire("nuit", true)
	workspace:SetAttribute("Nuit", true)
	Reseau.tous("Annonce", "nuit", n)

	local terriers = {}
	for i = 1, #Monde.chemins do
		table.insert(terriers, math.random(#terriers + 1), i)
	end
	for i = #terriers, plan.terriers + 1, -1 do
		table.remove(terriers, i)
	end
	task.wait(4)
	local pause = plan.duree / #ordre
	for _, id in ordre do
		while #Insectes.vivants >= E.MAX_INSECTES do
			task.wait(0.5)
			if moi ~= numero then
				return false
			end
		end
		if moi ~= numero then
			return false
		end
		if E.noms[id] then
			Reseau.tous("Annonce", "boss", E.noms[id])
		end
		Insectes.sortir(id, terriers, force)
		task.wait(pause)
	end
	-- la nuit ne finit que quand tous les insectes sont morts
	while #Insectes.vivants > 0 do
		task.wait(0.5)
		if moi ~= numero then
			return false
		end
	end
	return moi == numero
end

function Partie.lancer()
	numero += 1
	local moi = numero
	Partie.active, Partie.finie = true, false
	Insectes.vider()
	Construction.vider()
	butins:ClearAllChildren()
	Inventaire.vider()
	Arbre.neuf()
	Monde.repousser(1)
	for _, j in Players:GetPlayers() do
		Partie.accueillir(j)
		task.spawn(j.LoadCharacterAsync, j)
	end
	task.spawn(function()
		task.wait(3)
		for n = 1, E.NUITS do
			if moi ~= numero or not jour(moi, n) or not nuit(moi, n) then
				return
			end
			task.wait(2)
			if moi ~= numero then
				return
			end
			if n < E.NUITS then
				Arbre.soigner(Arbre.max * E.SOIN_MATIN)
				Construction.reparer(E.REPARE_MATIN)
				Monde.repousser(Arbre.pv / Arbre.max)
			end
		end
		finir(true)
	end)
end

function Partie.arreter()
	numero += 1
	Partie.active, Partie.finie = false, false
	Insectes.vider()
	Construction.vider()
	butins:ClearAllChildren()
	Inventaire.vider()
	Arbre.neuf()
	Monde.repousser(1)
	workspace:SetAttribute("Nuit", false)
end

-- Un joueur entre dans la partie, au début ou en cours de route
function Partie.accueillir(j: Player)
	if not Inventaire.a(j) then
		Inventaire.commencer(j)
	end
	for cle, valeur in v do
		Reseau.a(j, "Etat", cle, valeur)
	end
	Reseau.a(j, "Etat", "vie", Arbre.pv / Arbre.max)
	Reseau.a(j, "Partie")
end

-- Tout le monde veut rejouer, ou bien un joueur le veut depuis 15 secondes
function Partie.rejouer(j: Player)
	if not Partie.finie then
		return
	end
	votes[j] = true
	local n = 0
	for q in votes do
		if q.Parent then
			n += 1
		end
	end
	local total = #Players:GetPlayers()
	if n >= total then
		Partie.lancer()
		return
	end
	Reseau.tous("Message", "Rejouer : " .. n .. "/" .. total)
	if n == 1 then
		local moi = numero
		task.delay(15, function()
			if moi == numero and Partie.finie then
				Partie.lancer()
			end
		end)
	end
end

Arbre.mort = function()
	if Partie.active and not Partie.finie then
		finir(false)
	end
end

function Partie.boucle()
	local n = 0
	while true do
		local dt = task.wait(0.1)
		if Partie.active then
			n += 1
			Insectes.tic(math.min(dt, 0.25))
			Construction.tic(v.nuit)
			if n % 3 == 0 then
				ramasser()
			end
		end
	end
end

-- Pour les tests dans Studio : saute la fin du jour ou tue la vague
function Partie.essai(): { [string]: any }
	return { v = v, Arbre = Arbre, Insectes = Insectes, Inventaire = Inventaire, Construction = Construction, Monde = Monde, E = E }
end

return Partie
