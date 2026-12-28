--!strict
-- La partie guidée, lancée d'office la première fois : une étape à la fois, puis une toute petite nuit. Le temps ne presse pas et on ne peut pas perdre.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Reseau = require(RS.Jeu.Reseau)
local Construction = require(script.Parent.Construction)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Memoire = require(script.Parent.Memoire)
local Monde = require(script.Parent.Monde)
local Partie = require(script.Parent.Partie)
local Progres = require(script.Parent.Progres)

local Tuto = { fin = nil :: ((Player) -> ())? }
local nuitDemandee = false

type Etape = {
	titre: string, texte: string?, icone: string,
	guide: { string }, -- ce que l'écran éclaire (voir MenusBlossom/Guidage)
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
local vue = false -- le joueur est allé voir d'où vient la vague

local VAGUE = { "Fourmi", "Fourmi", "Fourmi", "Chenille", "Fourmi", "Fourmi" }

local ETAPES: { Etape } = {
	{
		titre = "COUPE DU BOIS", texte = "@frapper", icone = "obj_bois", guide = { "outil", "HachePierre" },
		but = proche("Bois"), compte = sac("bois", 12),
	},
	{
		titre = "CASSE DE LA PIERRE", texte = "@frapper", icone = "obj_pierre", guide = { "outil", "PiochePierre" },
		but = proche("Pierre"), compte = sac("pierre", 6),
	},
	{
		titre = "COUPE UN BUISSON", texte = "@frapper", icone = "obj_feuille", guide = { "outil", "HachePierre" },
		but = proche("Feuille"), compte = sac("feuille", 8),
	},
	{
		titre = "COUPE DU CHANVRE", texte = "@frapper", icone = "obj_corde", guide = { "outil", "HachePierre" },
		but = proche("Corde"), compte = sac("corde", 4),
	},
	{
		titre = "FAIS DES PLANCHES", texte = "VA À LA TABLE", icone = "obj_planche", guide = { "fabriquer", "planche", "materiaux" },
		but = laTable, compte = sac("planche", 2),
	},
	{
		titre = "FAIS UNE ÉPÉE", texte = "VA À LA TABLE", icone = "ars_EpeePetale", guide = { "fabriquer", "EpeePetale", "armes" },
		but = laTable, compte = sac("EpeePetale", 1),
	},
	{
		titre = "REMPLIS LE TROU", texte = "VA AU TROU", icone = "ic_trou", guide = { "trou" },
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
		titre = "D'OÙ VIENT LA VAGUE ?", texte = "SUIS LA FLÈCHE", icone = "ic_insecte", guide = { "regarder" },
		avant = function()
			vue = false
			Partie.dire("terriers", { Monde.chemins[1] })
			Reseau.tous("Message", "La colonne rouge :\nle terrier des insectes.\nLes flèches rouges : leur chemin.", 9)
		end,
		but = function()
			return surChemin(105)
		end,
		compte = function(j)
			local c = j.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and ((r.Position - surChemin(105)) * Vector3.new(1, 0, 1)).Magnitude < 22 then
				vue = true
			end
			return if vue then 1 else 0, 1
		end,
	},
	{
		titre = "POSE TROIS MURS", icone = "ars_MurBois", guide = { "construire", "MurBois", "murs" },
		but = function()
			return surChemin(85) -- en travers de leur chemin
		end,
		avant = function()
			Inventaire.offrir({ bois = 40, feuille = 40, corde = 12, pierretaillee = 10 })
		end,
		compte = function()
			return Construction.faits.murs, 3
		end,
	},
	{
		titre = "POSE UNE TOURELLE", icone = "ars_CracheGraines", guide = { "construire", "CracheGraines", "tourelles" },
		compte = function()
			return Construction.faits.tourelles, 1
		end,
	},
	{
		titre = "AMÉLIORE UN MUR", icone = "ic_marteau", guide = { "ameliorer" },
		compte = function()
			return Construction.faits.ameliorations, 1
		end,
	},
	{
		titre = "PASSE LE JOUR", icone = "lune", guide = { "nuit" }, nuit = true,
		compte = function()
			return if nuitDemandee then 1 else 0, 1
		end,
	},
}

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
	montrer({ n = #ETAPES + 1, total = #ETAPES + 1, titre = "DÉFENDS L'ARBRE", texte = "FRAPPE LES INSECTES", icone = "ic_insecte", guide = { "outil", "EpeePetale" } })
	-- ils partent de la moitié du chemin : c'est une nuit en accéléré
	local long = Monde.chemins[1]
	local chemin = table.move(long, math.ceil(#long * 0.6), #long, 1, {})
	Partie.dire("terriers", { long })
	task.wait(3)
	for _, id in VAGUE do
		Insectes.creer(id, chemin, 0.7)
		task.wait(1.2)
	end
	while #Insectes.vivants > 0 do
		task.wait(0.3)
		if not Partie.encore(moi) then
			return false
		end
	end
	return true
end

function Tuto.derouler(moi: number)
	nuitDemandee = false
	Partie.dire("jour", 1)
	task.wait(1)
	for i, e in ETAPES do
		if e.avant then
			e.avant()
		end
		local vu = ""
		while Partie.encore(moi) do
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
				montrer({ n = i, total = #ETAPES + 1, titre = e.titre, texte = e.texte, icone = e.icone, guide = e.guide, compte = `{fait}/{total}`, but = but, nuit = e.nuit })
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
		Reseau.tous("Annonce", "tuto")
		task.wait(4)
		-- le joueur vient de comprendre le jeu : c'est le moment de lui montrer ses cadeaux des sept jours
		local j = Players:GetPlayers()[1]
		if j and Memoire.sur(j) and Progres.cadeau(j).pret then
			Reseau.a(j, "Ouvrir", "cadeau")
			local debut = os.clock()
			while j.Parent and Progres.cadeau(j).pret and os.clock() - debut < 20 do
				task.wait(0.2)
			end
			task.wait(2.5)
		end
	end
	for _, j in Players:GetPlayers() do
		Memoire.finirTuto(j)
		if Tuto.fin then
			Tuto.fin(j)
		end
	end
end

return Tuto
