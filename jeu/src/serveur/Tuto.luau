--!strict
-- La partie guidée, lancée d'office la première fois : une étape à la fois, puis une toute petite nuit.
-- Rien ne peut la bloquer : on ne demande que ce qui sert, ce qui manque arrive tout seul, et PASSER saute l'étape.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Reseau = require(RS.Jeu.Reseau)
local Donnees: any = require(game:GetService("StarterPlayer").StarterPlayerScripts.MenusBlossom.Donnees)
local Construction = require(script.Parent.Construction)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Memoire = require(script.Parent.Memoire)
local Monde = require(script.Parent.Monde)
local Partie = require(script.Parent.Partie)

local BANDEAU = 3.4 -- secondes que dure « TUTO TERMINÉ »
local Tuto = { fin = nil :: ((Player, number?) -> ())? }
local nuitDemandee = false

type Etape = {
	titre: string, texte: string?, icone: string,
	guide: { string }, -- ce que l'écran éclaire (voir MenusBlossom/Guidage)
	but: ((Player) -> Vector3?)?, -- là où pointe la flèche
	compte: (Player) -> (number, number), -- fait, à faire
	aide: ((Player) -> ())?, -- appelée sans arrêt : donne ce qui manque pour finir l'étape
	passer: ((Player) -> ())?, -- ce qu'on reçoit quand on saute l'étape
	nuit: boolean?, -- montre le bouton « NUIT »
}

-- Le plus proche arbre, rocher ou buisson encore plein
local function proche(tag: string): (Player) -> Vector3?
	return function(j)
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local choix, mieux = nil, math.huge
		if r then
			for _, n in Monde.noeuds do
				local d = (n.pos - r.Position).Magnitude
				if n.tag == tag and n.coups > 0 and d < mieux then
					choix, mieux = n.pos, d
				end
			end
		end
		return choix
	end
end
-- Ce que coûte l'épée, du bois brut aux planches : on ne fait jamais récolter plus
local EPEE = Donnees.recettes.EpeePetale.cout
local PLANCHE = Donnees.recettes.planche
local BOIS = math.ceil(EPEE.planche / PLANCHE.donne) * PLANCHE.cout.bois
local PIERRE = EPEE.pierre

local function dispo(j: Player, id: string): number
	return Inventaire.compte(j, id) + (Inventaire.trou[id] or 0)
end
local function epee(j: Player): boolean
	return Inventaire.compte(j, "EpeePetale") > 0
end
-- Complète le sac du joueur jusqu'à `n`
local function completer(j: Player, id: string, n: number)
	local manque = n - dispo(j, id)
	if manque > 0 then
		Inventaire.ajouter(j, id, manque)
	end
end
-- Le trou a toujours de quoi payer cette construction
local function payer(id: string): (Player) -> ()
	return function(_)
		local don: { [string]: number } = {}
		for m, n in Donnees.recettes[id].cout do
			local manque = n - (Inventaire.trou[m] or 0)
			if manque > 0 then
				don[m] = manque
			end
		end
		if next(don) then
			Inventaire.offrir(don)
		end
	end
end
-- Une ressource à récolter ; l'avoir déjà transformée compte aussi
local function recolte(id: string, n: number): (Player) -> (number, number)
	return function(j)
		return if epee(j) or dispo(j, "planche") >= EPEE.planche and id == "bois" then n else dispo(j, id), n
	end
end

local function laTable(): Vector3
	return Monde.table
end

-- L'endroit du chemin des insectes à cette distance de l'arbre
local function surChemin(distance: number): Vector3
	local choix, mieux = Vector3.zero, math.huge
	for _, p in Monde.chemins[1] do
		local e = math.abs((p * Vector3.new(1, 0, 1)).Magnitude - distance)
		if e < mieux then
			choix, mieux = p, e
		end
	end
	return choix
end

local VAGUE = { "Fourmi", "Fourmi", "Fourmi", "Chenille", "Fourmi", "Fourmi" }
local VAGUE_MAX = 75 -- secondes : ensuite, les derniers insectes s'en vont

local ETAPES: { Etape } = {
	{
		titre = "COUPE DU BOIS", texte = "@frapper", icone = "obj_bois", guide = { "outil", "HachePierre" },
		but = proche("Bois"), compte = recolte("bois", BOIS),
	},
	{
		titre = "CASSE DE LA PIERRE", texte = "@frapper", icone = "obj_pierre", guide = { "outil", "PiochePierre" },
		but = proche("Pierre"), compte = recolte("pierre", PIERRE),
	},
	{
		titre = "FAIS DES PLANCHES", texte = "VA À LA TABLE", icone = "obj_planche", guide = { "fabriquer", "planche", "materiaux" },
		but = laTable,
		compte = function(j)
			return if epee(j) then EPEE.planche else dispo(j, "planche"), EPEE.planche
		end,
		aide = function(j)
			completer(j, "bois", math.ceil((EPEE.planche - dispo(j, "planche")) / PLANCHE.donne) * PLANCHE.cout.bois)
		end,
	},
	{
		titre = "FAIS UNE ÉPÉE", texte = "VA À LA TABLE", icone = "ars_EpeePetale", guide = { "fabriquer", "EpeePetale", "armes" },
		but = laTable,
		compte = function(j)
			return Inventaire.compte(j, "EpeePetale"), 1
		end,
		aide = function(j)
			if not epee(j) then
				for m, n in EPEE do
					completer(j, m, n)
				end
			end
		end,
		passer = function(j)
			Inventaire.ajouter(j, "EpeePetale", 1)
		end,
	},
	{
		titre = "REMPLIS LE TROU", texte = "VA AU TROU", icone = "ic_trou", guide = { "trou" },
		but = function()
			return Monde.trou
		end,
		compte = function(j)
			local n = 0
			for _, k in Inventaire.trou do
				n += k
			end
			return math.min(n, 1), 1
		end,
		aide = function(j)
			-- toujours quelque chose à y jeter
			completer(j, "bois", 10)
		end,
	},
	{
		titre = "POSE UN MUR", icone = "ars_MurBois", guide = { "construire", "MurBois", "murs" },
		but = function()
			return surChemin(70) -- en travers de leur chemin
		end,
		aide = payer("MurBois"),
		compte = function()
			return Construction.faits.murs, 1
		end,
	},
	{
		titre = "POSE UNE TOURELLE", icone = "ars_CracheGraines", guide = { "construire", "CracheGraines", "tourelles" },
		aide = payer("CracheGraines"),
		compte = function()
			return Construction.faits.tourelles, 1
		end,
	},
	{
		titre = "LANCE LA NUIT", icone = "lune", guide = { "nuit" }, nuit = true,
		compte = function()
			return if nuitDemandee then 1 else 0, 1
		end,
	},
}

-- Le bouton PASSER : l'étape `n` est sautée (le numéro évite de sauter la suivante avec un clic en retard)
local sautee = 0
function Tuto.passer(n: any)
	if type(n) == "number" then
		sautee = n
	end
end

function Tuto.demanderNuit()
	nuitDemandee = true
end

local function montrer(e: { [string]: any }?)
	Partie.dire("tuto", e)
end

local function vague(moi: number): boolean
	Partie.dire("insectesTotal", #VAGUE)
	Partie.dire("insectes", #VAGUE)
	Partie.dire("nuit", true)
	workspace:SetAttribute("Nuit", true)
	Reseau.tous("Annonce", "nuit", 1)
	local battus = -1
	local function consigne(n: number)
		if n ~= battus then
			battus = n
			montrer({ n = #ETAPES + 1, total = #ETAPES + 1, titre = "DÉFENDS L'ARBRE", texte = "FRAPPE LES INSECTES", icone = "ic_insecte",
				guide = if n < #VAGUE then { "outil", "EpeePetale" } else nil, compte = `{n}/{#VAGUE}` })
		end
	end
	consigne(0)
	-- ils partent de la moitié du chemin : c'est une nuit en accéléré
	local long = Monde.chemins[1]
	local chemin = table.move(long, math.ceil(#long * 0.6), #long, 1, {})
	Partie.dire("terriers", { long })
	task.wait(3)
	for i, id in VAGUE do
		if sautee == #ETAPES + 1 or not Partie.encore(moi) then
			break
		end
		-- les derniers sont plus solides : la tourelle ne fait pas tout, le joueur donne des coups d'épée
		Insectes.creer(id, chemin, if i > 3 then 1.5 else 0.7)
		task.wait(1.2)
		consigne(i - #Insectes.vivants)
	end
	local debut = os.clock()
	while #Insectes.vivants > 0 and os.clock() - debut < VAGUE_MAX and sautee ~= #ETAPES + 1 do
		task.wait(0.3)
		if not Partie.encore(moi) then
			return false
		end
		consigne(#VAGUE - #Insectes.vivants)
	end
	Insectes.vider()
	return true
end

function Tuto.derouler(moi: number)
	nuitDemandee, sautee = false, 0
	Partie.dire("jour", 1)
	task.wait(1)
	for i, e in ETAPES do
		local vu, mieux = "", 0
		while Partie.encore(moi) do
			local j = Players:GetPlayers()[1]
			if not j then
				return
			end
			if sautee == i then
				if e.passer then
					e.passer(j)
				end
				break
			end
			if e.aide then
				e.aide(j)
			end
			-- ce qui a été fait reste fait, même dépensé entre-temps
			local fait, total = e.compte(j)
			mieux = math.max(mieux, math.min(fait, total))
			fait = mieux
			local but = if e.but then e.but(j) else nil
			-- encore loin de ce qu'il faut frapper : on dit de suivre le chemin de pétales
			local c = j.Character
			local loin = e.texte == "@frapper" and but ~= nil and c ~= nil and ((c:GetPivot().Position - but) * Vector3.new(1, 0, 1)).Magnitude > 16
			local texte = if loin then "SUIS LES PÉTALES" else e.texte
			local cle = `{fait} {but} {texte}`
			if cle ~= vu then
				vu = cle
				montrer({ n = i, total = #ETAPES + 1, titre = e.titre, texte = texte, icone = e.icone, guide = e.guide, compte = `{fait}/{total}`, but = but, nuit = e.nuit })
			end
			if fait >= total then
				Reseau.tous("Bravo")
				task.wait(0.5)
				break
			end
			task.wait(0.3)
		end
		if not Partie.encore(moi) then
			return
		end
	end
	local gagne = vague(moi)
	if not Partie.encore(moi) then
		return
	end
	montrer(nil)
	Partie.dire("terriers", nil)
	if gagne then
		workspace:SetAttribute("Nuit", false)
		Partie.dire("nuit", false)
		-- le jour se lève, le bandeau passe, et on rentre dès qu'il a fini
		task.wait(1)
		Reseau.tous("Annonce", "tuto")
	end
	for _, j in Players:GetPlayers() do
		task.spawn(function()
			-- pendant le bandeau, on garde tout et on demande déjà le voyage
			local debut = os.clock()
			Memoire.finirTuto(j)
			if Tuto.fin then
				Tuto.fin(j, if gagne then math.max(0, BANDEAU - (os.clock() - debut)) else 0)
			end
		end)
	end
end

return Tuto
