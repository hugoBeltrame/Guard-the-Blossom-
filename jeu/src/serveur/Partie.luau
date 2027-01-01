--!strict
-- Le déroulé d'une partie : jour, nuit, victoire ou défaite.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Construction = require(script.Parent.Construction)
local Compagnon = require(script.Parent.Compagnon)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Marchand = require(script.Parent.Marchand)
local Monde = require(script.Parent.Monde)
local Memoire = require(script.Parent.Memoire)
local Navigation = require(script.Parent.Navigation)
local Progres = require(script.Parent.Progres)

local Classement = require(script.Parent.Classement)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)
local O: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Offres)

local Partie = { active = false, finie = false, tuto = false, mode = "facile" } -- mode : voir Equilibrage.modes
local numero = 0 -- change à chaque partie, pour arrêter l'ancienne
local v = { jour = 1, nuit = false, temps = 0, insectes = 0, insectesTotal = 0 } :: { [string]: any }
local votes: { [Player]: boolean } = {}
local presses: { [Player]: boolean } = {} -- ceux qui veulent passer le jour
local saute = false
local speciales: { string } = {} -- l'ordre des nuits spéciales de cette partie
local prochaine: string? = nil -- pour les essais : impose la nuit spéciale
local premiere = 1 -- pour les essais : première nuit
local sursis: number? = nil -- l'arbre est tombé : tout s'arrête jusqu'à cet instant, le temps d'une seconde chance
local chanceUsee = false -- une seule par partie, pour toute l'équipe

local butins = Instance.new("Folder")
butins.Name = "Butin"
butins.Parent = workspace

local function dire(cle: string, valeur: any)
	v[cle] = valeur
	Reseau.tous("Etat", cle, valeur)
end

------------------------------------------------------------ butin
local function lacher(x: Insectes.Vivant, seul: boolean?)
	if not seul then
		Progres.decouvrir(x.fiche.id)
	end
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
			local sol = Navigation.pont(ou.X, ou.Z) or Grille.sol(ou.X, ou.Z) or 16
			p.Position = Vector3.new(ou.X, math.max(sol, 0) + 1.5, ou.Z)
			p:SetAttribute("Nombre", b[2] * x.butin)
			p.Parent = butins
		end
	end
end
Insectes.tue = lacher

-- Un joueur jette quelque chose de son sac : n'importe qui peut le ramasser.
-- Celui qui l'a jeté doit d'abord s'en éloigner, sinon ça reviendrait tout de suite dans son sac.
function Partie.deposer(j: Player, id: any, n: any)
	if type(id) ~= "string" or type(n) ~= "number" or n ~= n or not (Donnees.objets[id] or E.armes[id]) then
		return
	end
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	n = math.clamp(math.floor(n), 1, 1000)
	if not r or not Inventaire.retirer(j, id, n) then
		return
	end
	local devant = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	local vers = (if devant.Magnitude > 0.1 then devant.Unit else Vector3.zAxis) * 5
	local ou = r.Position + vers
	for _, p in butins:GetChildren() do
		-- on complète le petit tas déjà là
		if p:IsA("BasePart") and p.Name == id and p:GetAttribute("De") == j.UserId and ((p.Position - ou) * Vector3.new(1, 0, 1)).Magnitude < 6 then
			p:SetAttribute("Nombre", (p:GetAttribute("Nombre") :: number) + n)
			return
		end
	end
	-- à côté de ce qui est déjà par terre, pas dedans
	for _, angle in { 0, 0.5, -0.5, 1, -1, 1.5, -1.5 } do
		local essai = r.Position + CFrame.Angles(0, angle, 0) * vers
		local pris = false
		for _, q in butins:GetChildren() do
			pris = pris or q:IsA("BasePart") and ((q.Position - essai) * Vector3.new(1, 0, 1)).Magnitude < 2.2
		end
		if not pris then
			ou = essai
			break
		end
	end
	local p = Instance.new("Part")
	p.Name = id
	p.Size = Vector3.one * 1.2
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	local sol = Navigation.pont(ou.X, ou.Z) or Grille.sol(ou.X, ou.Z)
	if not sol or sol < -0.5 then
		-- pas dans l'eau ni dans le vide : à ses pieds
		ou = r.Position
		sol = Navigation.pont(ou.X, ou.Z) or Grille.sol(ou.X, ou.Z) or ou.Y - 3
	end
	p.Position = Vector3.new(ou.X, math.max(sol :: number, 0) + 1.5, ou.Z)
	p:SetAttribute("Nombre", n)
	p:SetAttribute("Jete", true)
	p:SetAttribute("De", j.UserId)
	p.Parent = butins
end

local function prendre(j: Player, p: BasePart)
	local n = p:GetAttribute("Nombre") :: number
	if not p:GetAttribute("Jete") then
		n = Progres.arrondir(n * (1 + Progres.bonus(j, "butin")))
	end
	Inventaire.ajouter(j, p.Name, n)
	Reseau.a(j, "Gain", p.Name, n)
	p:Destroy()
end

local function ramasser()
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and Inventaire.a(j) then
			local loin: BasePart?, mieux = nil, math.huge -- le butin le plus proche, hors de notre portée
			for _, p in butins:GetChildren() do
				if p:IsA("BasePart") then
					local d = (p.Position - r.Position).Magnitude
					local portee = 9 + Progres.bonus(j, "aimant")
					if p:GetAttribute("De") == j.UserId then
						if d > portee + 2 then
							p:SetAttribute("De", nil)
						end
					elseif d < portee then
						prendre(j, p)
					elseif d < mieux and not p:GetAttribute("Pris") and not p:GetAttribute("Jete") then
						loin, mieux = p, d
					end
				end
			end
			Compagnon.tic(j, r.Position, loin, mieux, prendre)
		end
	end
end

------------------------------------------------------------ déroulé
local function noterRecord(j: Player, nuits: number)
	if Partie.mode == "sansFin" and Memoire.sur(j) and nuits > Memoire.profil(j).record then
		Memoire.changer(j, { record = nuits })
		Progres.envoyer(j)
		task.spawn(Classement.noter, "nuits", j, nuits)
	end
end

-- Personne ne peut être blessé pendant quelques secondes
local function proteger(duree: number)
	for _, j in Players:GetPlayers() do
		local c = j.Character
		if c and c:FindFirstChildOfClass("Humanoid") then
			local garde = Instance.new("ForceField")
			garde.Visible = false
			garde.Parent = c
			task.delay(duree, garde.Destroy, garde)
		end
	end
end

local function finir(gagne: boolean)
	numero += 1
	Partie.finie = true
	dire("terriers", nil)
	dire("reste", nil)
	table.clear(votes)
	dire("special", nil)
	workspace:SetAttribute("Special", nil)
	Inventaire.bilan.nuits = if gagne then E.modes[Partie.mode].nuits else v.jour - 1
	for _, j in Players:GetPlayers() do
		local bilan: { [string]: number } = table.clone(Inventaire.bilan) :: any
		local mode = E.modes[Partie.mode]
		bilan.pieces = Progres.payer(j, Inventaire.bilan.nuits, gagne, mode.rang, Partie.mode)
		if gagne and Memoire.sur(j) and Memoire.profil(j).fini < mode.rang then
			-- la difficulté suivante s'ouvre
			bilan.debloque = mode.rang + 1
			Memoire.changer(j, { fini = mode.rang })
			Progres.envoyer(j)
		end
		if Partie.mode == "sansFin" then
			bilan.record = Memoire.profil(j).record
			noterRecord(j, bilan.nuits)
		end
		Reseau.a(j, "Etat", "bilan", bilan)
		task.spawn(Memoire.sauver, j)
	end
	Reseau.tous("Fin", gagne)
	workspace:SetAttribute("Nuit", false)
	if gagne then
		Insectes.vider()
	end
end

-- Les terriers de la prochaine nuit, choisis dès le matin pour que les joueurs sachent où construire
local prevus: { number } = {}
local function choisirTerriers(n: number)
	prevus = {}
	for i = 1, #Monde.chemins do
		table.insert(prevus, math.random(#prevus + 1), i)
	end
	for i = #prevus, E.plan(n, Partie.mode).terriers + 1, -1 do
		table.remove(prevus, i)
	end
	local chemins = {}
	for i, t in prevus do
		chemins[i] = Monde.chemins[t]
	end
	dire("terriers", chemins)
end

local function vedette(n: number): string
	return E.vedette(n, Partie.mode, function(id)
		return Catalogue[id].boss
	end)
end

local function jour(moi: number, n: number): boolean
	choisirTerriers(n)
	dire("jour", n)
	dire("nuit", false)
	dire("temps", 0)
	table.clear(presses)
	saute = false
	dire("votes", nil)
	workspace:SetAttribute("Nuit", false)
	Reseau.tous("Annonce", "jour", n)
	Marchand.matin(n)
	if n == 2 then
		-- les premiers volants : les tourelles SOL ne les voient pas
		task.delay(5, function()
			if moi == numero and not v.nuit then
				Reseau.tous("Message", "Ce soir, des insectes volent : pose aussi des tourelles AIR", 7)
			end
		end)
	end
	-- les joueurs préparent en silence le modèle du bandeau de ce soir
	Reseau.tous("Chauffe", { vedette(n) })
	-- on prévient dès le matin : on ne se prépare pas pareil
	dire("special", prochaine or E.special(n, speciales))
	prochaine = nil
	local duree = if n == 1 then E.PREMIER_JOUR else E.JOUR
	local debut = os.clock()
	local seconde = 0
	dire("reste", duree)
	while os.clock() - debut < duree and not saute do
		task.wait(0.2)
		if moi ~= numero then
			return false
		end
		if math.floor(os.clock() - debut) > seconde then
			seconde += 1
			dire("temps", math.min(1, (os.clock() - debut) / duree))
			dire("reste", math.max(0, duree - seconde))
		end
	end
	return true
end

-- Un joueur veut la nuit tout de suite ; à plusieurs, il en faut plus de la moitié
function Partie.passerJour(j: Player)
	if not Partie.active or Partie.finie or Partie.tuto or v.nuit then
		return
	end
	presses[j] = true
	local pour, total = 0, #Players:GetPlayers()
	for q in presses do
		if q.Parent then
			pour += 1
		end
	end
	if pour * 2 > total then
		saute = true
	else
		dire("votes", { pour = pour, total = math.floor(total / 2) + 1 })
		Reseau.tous("Message", j.DisplayName .. " veut passer le jour")
	end
end

local function nuit(moi: number, n: number, imposee: E.Plan?): boolean
	local plan = imposee or E.plan(n, Partie.mode)
	local special = if imposee then nil else v.special
	local joueurs = math.max(1, #Players:GetPlayers())
	local force = E.solidite(n, joueurs, Partie.mode)
	local file: { string } = {}
	for _, l in plan.liste do
		for _ = 1, if Catalogue[l[1]].boss then 1 else math.ceil(l[2] * E.nombre(joueurs)) do
			table.insert(file, l[1])
		end
	end
	-- mélange, mais le boss arrive aux deux tiers ; s'il y en a deux, ils sont bien séparés
	local ordre: { string }, chefs: { string } = {}, {}
	for _, id in file do
		if Catalogue[id].boss then
			table.insert(chefs, id)
		else
			table.insert(ordre, math.random(#ordre + 1), id)
		end
	end
	for i, id in chefs do
		table.insert(ordre, math.floor(#ordre * (if #chefs == 1 then 0.66 else 0.15 + 0.35 * i)) + 1, id)
	end

	dire("insectesTotal", #ordre)
	dire("insectes", #ordre)
	dire("temps", 0)
	dire("nuit", true)
	workspace:SetAttribute("Nuit", true)
	dire("reste", nil)
	Insectes.special = special
	workspace:SetAttribute("Special", special)
	Reseau.tous("Annonce", "nuit", n, special, vedette(n))
	Marchand.partir()
	-- ceux des boss de la nuit et du matin suivant se chargent maintenant, pour arriver tout prêts
	local bientot = table.clone(chefs)
	table.insert(bientot, "Soleil")
	if Marchand.vient(n + 1) then
		table.insert(bientot, "Marchand")
	end
	Reseau.tous("Chauffe", bientot)
	-- à la tombée de la nuit, ce qui a été récolté repousse
	Monde.repousser(Arbre.pv / Arbre.max)

	local terriers = prevus
	task.wait(4)
	local pause = plan.duree / #ordre
	for _, id in ordre do
		while #Insectes.vivants >= E.MAX_INSECTES or sursis do
			task.wait(0.5)
			if moi ~= numero then
				return false
			end
		end
		if moi ~= numero then
			return false
		end
		if Catalogue[id].boss then
			Reseau.tous("Annonce", "boss", id) -- le bandeau montre exactement ce boss-là
		end
		Insectes.sortir(id, terriers, force)
		if Catalogue[id].boss then
			proteger(5) -- la caméra de chacun est partie voir le boss (client/Cinema)
		end
		task.wait(pause)
	end
	-- la nuit ne finit que quand tous les insectes sont morts
	while #Insectes.vivants > 0 or sursis do
		task.wait(0.5)
		if moi ~= numero then
			return false
		end
	end
	if moi ~= numero then
		return false
	end
	Insectes.special = nil
	workspace:SetAttribute("Special", nil)
	return true
end

-- `guide` : la partie du tuto (voir Tuto.luau) remplace les nuits de `mode`
function Partie.lancer(guide: ((number) -> ())?, mode: string?)
	numero += 1
	local moi = numero
	Partie.active, Partie.finie, Partie.tuto, Partie.mode = true, false, guide ~= nil, mode or "facile"
	speciales = E.ordreSpecial()
	sursis, chanceUsee = nil, false
	dire("chance", nil)
	v.special = nil
	Insectes.special = nil
	workspace:SetAttribute("Special", nil)
	Monde.ouvrir(true)
	v.jour, v.nuit, v.temps, v.insectes, v.insectesTotal = 1, false, 0, 0, 0
	Insectes.vider()
	Construction.vider()
	butins:ClearAllChildren()
	Inventaire.vider()
	Marchand.vider()
	Progres.nouvellePartie()
	Arbre.max = math.floor(E.ARBRE * (1 + Progres.meilleur("vieArbre")))
	Arbre.neuf()
	Monde.repousser(1)
	for _, j in Players:GetPlayers() do
		Partie.accueillir(j)
		task.spawn(j.LoadCharacterAsync, j)
	end
	if guide then
		task.spawn(guide, moi)
		return
	end
	task.spawn(function()
		task.wait(3)
		local derniere = E.modes[Partie.mode].nuits
		for n = premiere, derniere do
			if moi ~= numero or not jour(moi, n) or not nuit(moi, n) then
				return
			end
			Progres.nuitFinie(n, Partie.mode)
			task.wait(2)
			if moi ~= numero then
				return
			end
			if n < derniere then
				Arbre.soigner(Arbre.max * (E.SOIN_MATIN + Progres.meilleur("soin")))
				Construction.reparer(math.min(1, E.REPARE_MATIN + Progres.meilleur("reparation")))
				Monde.repousser(Arbre.pv / Arbre.max)
			end
		end
		finir(true)
	end)
end

-- Un joueur s'en va avant la fin : il garde les pièces des nuits déjà passées
function Partie.quitter(j: Player)
	if Partie.active and not Partie.finie and not Partie.tuto then
		Progres.payer(j, v.jour - 1, false, 1)
		noterRecord(j, v.jour - 1)
	end
end

function Partie.arreter()
	for _, j in Players:GetPlayers() do
		Partie.quitter(j)
	end
	numero += 1
	Partie.active, Partie.finie, Partie.tuto = false, false, false
	sursis = nil
	dire("chance", nil)
	Monde.ouvrir(false)
	Marchand.vider()
	dire("tuto", nil)
	dire("votes", nil)
	dire("reste", nil)
	dire("terriers", nil)
	dire("special", nil)
	Insectes.special = nil
	workspace:SetAttribute("Special", nil)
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
		Inventaire.commencer(j, Partie.tuto)
	end
	if not Partie.tuto then
		Progres.arriver(j, v.jour - 1)
	end
	for cle, valeur in v do
		Reseau.a(j, "Etat", cle, valeur)
	end
	Reseau.a(j, "Etat", "vie", Arbre.pv / Arbre.max)
	Marchand.montrer(j)
	Construction.compter(j)
	Reseau.a(j, "Partie")
end

-- Pour le tuto : le serveur est-il toujours dans la même partie ?
function Partie.encore(moi: number): boolean
	return moi == numero
end
Partie.dire = dire
Partie.nuit = nuit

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
		Partie.lancer(nil, Partie.mode)
		return
	end
	Reseau.tous("Message", "Rejouer : " .. n .. "/" .. total)
	if n == 1 then
		local moi = numero
		task.delay(15, function()
			if moi == numero and Partie.finie then
				Partie.lancer(nil, Partie.mode)
			end
		end)
	end
end

Arbre.mort = function()
	if Partie.tuto then
		Arbre.neuf() -- on ne perd pas pendant le tuto
	elseif Partie.active and not Partie.finie then
		if chanceUsee then
			finir(false)
			return
		end
		-- tout se fige quelques secondes : l'équipe peut encore sauver le sakura
		local moi = numero
		sursis = os.clock() + O.CHANCE.attente
		dire("chance", { s = O.CHANCE.attente })
		task.spawn(function()
			while os.clock() < (sursis or 0) do
				task.wait(0.1)
			end
			if moi == numero and sursis then
				sursis = nil
				dire("chance", nil)
				finir(false)
			end
		end)
	end
end
Partie.chance = { -- Achats s'en sert (voir init)
	ouverte = function(): boolean
		return sursis ~= nil
	end,
	-- quelqu'un est en train de payer : on lui laisse le temps, une seule fois
	attendre = function(j: Player)
		if sursis and not (v.chance and v.chance.par) then
			sursis = os.clock() + O.CHANCE.achat
			dire("chance", { s = O.CHANCE.achat, par = j.DisplayName })
		end
	end,
	utiliser = function(j: Player): boolean
		if not sursis or not Progres.possede(j, "SecondeChance") then
			return false
		end
		Memoire.changer(j, { credits = { SecondeChance = -1 } })
		sursis, chanceUsee = nil, true
		dire("chance", nil)
		-- le sakura refleurit et souffle les insectes ; seuls les boss tiennent debout
		Arbre.ranimer(O.CHANCE.vie)
		Insectes.souffler()
		Reseau.tous("Renaissance", j.DisplayName)
		Progres.envoyer(j)
		return true
	end,
}

function Partie.boucle()
	local n = 0
	while true do
		local dt = task.wait(0.1)
		if Partie.active then
			n += 1
			if n % 100 == 0 and not Partie.finie and not Partie.tuto then
				for _, j in Players:GetPlayers() do
					Progres.user(j, 10)
				end
			end
			if sursis then
				continue
			end
			Insectes.tic(math.min(dt, 0.25))
			Construction.tic(v.nuit)
			if Insectes.special == "petales" then
				Arbre.soigner(Arbre.max * E.PETALES * dt)
			end
			if n % 3 == 0 then
				ramasser()
			end
		end
	end
end

-- Pour les tests dans Studio : saute la fin du jour ou tue la vague
function Partie.essai(): { [string]: any }
	return {
		speciale = function(id: string?) -- la prochaine nuit
			if v.nuit then
				prochaine = id
			else
				dire("special", id)
			end
		end,
		aller = function(n: number) -- la prochaine partie commence à cette nuit
			premiere = n
		end,
		finir = finir, v = v, Arbre = Arbre, Insectes = Insectes, Inventaire = Inventaire, Construction = Construction, Monde = Monde, E = E }
end

return Partie
