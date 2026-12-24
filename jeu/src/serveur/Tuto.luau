--!strict
-- La partie guidée : une étape à la fois, puis une toute petite nuit. Le temps ne presse pas et on ne peut pas perdre.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Reseau = require(RS.Jeu.Reseau)
local Construction = require(script.Parent.Construction)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Memoire = require(script.Parent.Memoire)
local Monde = require(script.Parent.Monde)
local Partie = require(script.Parent.Partie)

local Tuto = { fin = nil :: ((Player) -> ())? }
local passe, nuitDemandee = false, false

type Etape = {
	titre: string, texte: string,
	but: ((Player) -> Vector3?)?, -- là où pointe la flèche
	compte: (Player) -> (number, number), -- fait, à faire
	avant: (() -> ())?,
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
local function sac(id: string, n: number): (Player) -> (number, number)
	return function(j)
		return Inventaire.compte(j, id), n
	end
end

local VAGUE = { "Fourmi", "Fourmi", "Fourmi", "Chenille", "Fourmi", "Fourmi" }

local ETAPES: { Etape } = {
	{
		titre = "COUPE DU BOIS", texte = "Suis la flèche jusqu'à un arbre et garde le clic gauche enfoncé.",
		but = proche("Bois"), compte = sac("bois", 12),
	},
	{
		titre = "CASSE UN ROCHER", texte = "Prends la pioche avec la touche 2, puis frappe un rocher.",
		but = proche("Pierre"), compte = sac("pierre", 6),
	},
	{
		titre = "RAMASSE DES FEUILLES", texte = "Frappe un buisson. Les lianes, elles, donnent de la corde.",
		but = proche("Feuille"), compte = sac("feuille", 8),
	},
	{
		titre = "FABRIQUE UNE ÉPÉE", texte = "À la table, appuie sur F. Fabrique des planches, puis l'épée pétale.",
		but = function()
			return Monde.table
		end,
		compte = sac("EpeePetale", 1),
	},
	{
		titre = "NOURRIS L'ARBRE", texte = "Au trou des racines, appuie sur G puis sur TOUT POSER. Le trou paie tes constructions.",
		but = function()
			return Monde.trou
		end,
		compte = function()
			local n = 0
			for _, k in Inventaire.trou do
				n += k
			end
			return math.min(n, 1), 1
		end,
	},
	{
		titre = "POSE TROIS MURS", texte = "Appuie sur B, choisis le mur et clique sur le bord des cases. L'arbre t'offre de quoi bâtir.",
		avant = function()
			Inventaire.offrir({ bois = 40, feuille = 40, corde = 12, pierretaillee = 10 })
		end,
		compte = function()
			return Construction.faits.murs, 3
		end,
	},
	{
		titre = "POSE UNE TOURELLE", texte = "Toujours avec B, ouvre l'onglet du tournesol, choisis le Crache-graines et pose-le.",
		compte = function()
			return Construction.faits.tourelles, 1
		end,
	},
	{
		titre = "AMÉLIORE UN MUR", texte = "Appuie sur AMÉLIORER, ou sur V, puis clique sur un de tes murs.",
		compte = function()
			return Construction.faits.ameliorations, 1
		end,
	},
	{
		titre = "LANCE LA NUIT", texte = "Quand tu es prêt, le bouton NUIT en haut, ou la touche N, passe le reste du jour.",
		nuit = true,
		compte = function()
			return if nuitDemandee then 1 else 0, 1
		end,
	},
}

function Tuto.passer()
	passe = true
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
	montrer({ n = #ETAPES + 1, total = #ETAPES + 1, titre = "PROTÈGE LE SAKURA", texte = "Les insectes arrivent. Prends l'épée avec la touche 3 et frappe-les avec le clic gauche !" })
	task.wait(3)
	for _, id in VAGUE do
		-- ils partent de la moitié du chemin : c'est une nuit en accéléré
		local chemin = Monde.chemins[1]
		Insectes.creer(id, table.move(chemin, math.ceil(#chemin * 0.6), #chemin, 1, {}), 0.7)
		task.wait(1.2)
	end
	while #Insectes.vivants > 0 do
		task.wait(0.3)
		if passe or not Partie.encore(moi) then
			return false
		end
	end
	return true
end

function Tuto.derouler(moi: number)
	passe, nuitDemandee = false, false
	Partie.dire("jour", 1)
	task.wait(1)
	for i, e in ETAPES do
		if e.avant then
			e.avant()
		end
		local vu = ""
		while Partie.encore(moi) and not passe do
			local j = Players:GetPlayers()[1]
			if not j then
				return
			end
			local fait, total = e.compte(j)
			fait = math.min(fait, total)
			local but = if e.but then e.but(j) else nil
			local cle = `{fait} {but}`
			if cle ~= vu then
				vu = cle
				montrer({ n = i, total = #ETAPES + 1, titre = e.titre, texte = e.texte, compte = `{fait}/{total}`, but = but, nuit = e.nuit })
			end
			if fait >= total then
				Reseau.tous("Bravo")
				task.wait(0.8)
				break
			end
			task.wait(0.3)
		end
		if not Partie.encore(moi) then
			return
		end
		if passe then
			break
		end
	end
	local gagne = not passe and vague(moi)
	if not Partie.encore(moi) then
		return
	end
	montrer(nil)
	if gagne then
		workspace:SetAttribute("Nuit", false)
		Partie.dire("nuit", false)
		Reseau.tous("Bravo")
		Reseau.tous("Message", "Bravo, tu sais jouer ! Retour au lobby...")
		task.wait(5)
	end
	for _, j in Players:GetPlayers() do
		Memoire.finirTuto(j)
		if Tuto.fin then
			Tuto.fin(j)
		end
	end
end

return Tuto
