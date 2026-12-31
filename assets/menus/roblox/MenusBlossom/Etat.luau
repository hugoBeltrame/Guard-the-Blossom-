--!strict
-- Tout ce que les menus affichent. Le jeu change une valeur avec Etat.changer("jour", 3)
-- et les écrans ouverts se mettent à jour tout seuls, avec leur animation.
local Signal = require(script.Parent.Signal)

export type Joueur = { nom: string, perso: number, id: number? }

export type Equipier = { id: number, nom: string, vivant: boolean, pv: number, retour: number? }

local Etat = {}

Etat.v = {
	jour = 1,
	nuit = false,
	reste = nil :: number?, -- secondes avant la nuit
	equipe = {} :: { Equipier }, -- les joueurs de la partie
	temps = 0, -- avancée du jour ou de la nuit, de 0 à 1
	vie = 1, -- vie du sakura, de 0 à 1
	insectes = 0,
	insectesTotal = 0,
	sac = {} :: { [string]: number },
	trou = {} :: { [string]: number }, -- ressources déjà jetées, utilisables pour construire
	barre = {} :: { string }, -- objets de la barre rapide
	choix = 1,
	piece = "MurBois",
	outil = "poser", -- mode construction : "poser", "ameliorer" ou "supprimer"
	cible = nil :: string?, -- construction montrée avec les outils « améliorer » et « supprimer »
	poses = {} :: { [string]: { n: number, max: number } }, -- tourelles et pièges déjà posés, et combien on peut en avoir
	votes = nil :: { pour: number, total: number }?, -- joueurs qui veulent passer le jour
	tutoFait = nil :: boolean?, -- false : ce joueur n'a jamais fait le tuto
	tuto = nil :: any?, -- étape du tuto : { n, total, titre, texte, icone, compte, guide, nuit }
	groupe = nil :: { taille: number, joueurs: { Joueur }, amis: boolean?, mode: string? }?,
	depart = nil :: number?, -- compte à rebours du groupe
	bilan = { nuits = 0, insectes = 0, construits = 0, recoltes = 0, pieces = 0, record = nil :: number?, debloque = nil :: number? }, -- record : seulement en mode sans fin ; debloque : la difficulté qui vient de s'ouvrir
	pieces = 0,
	niveaux = {} :: { [string]: number }, -- améliorations permanentes achetées
	styles = {} :: { [string]: boolean }, -- styles et skins déjà à soi
	doubles = {} :: { [string]: number }, -- skins et compagnons en plus du premier
	presence = nil :: { s: number, pris: number }?, -- secondes de jeu aujourd'hui, et cadeaux de temps déjà pris
	hasard = true, -- faux : les box au hasard sont interdites dans ce pays
	chance = nil :: { s: number, par: string? }?, -- l'arbre est tombé : secondes pour lui offrir une seconde chance
	porte = {} :: { [string]: string }, -- famille -> style porté ; "skin_<arme>" -> thème
	familleStyle = "box", -- dernier onglet ouvert dans la boutique
	index = "atelier", -- dernière page ouverte dans l'index : "atelier" (l'arsenal) ou "carnet" (les créatures)
	familleInventaire = "tout", -- dernier onglet ouvert dans l'inventaire
	robux = {} :: { [string]: number }, -- produit -> prix ; 0 : pas encore en vente ; absent : interdit ici
	credits = {} :: { [string]: number }, -- déjà payés, pas encore utilisés
	cadeau = nil :: { jour: number, pret: boolean, attente: number }?, -- cadeau du jour ; attente : secondes avant demain
	record = 0, -- nuits tenues en mode sans fin
	fini = 0, -- difficultés terminées
	-- l'échange en cours : etat = "invite", "attend", "ouvert" ou "fini" ; nom et id de l'autre joueur ; les offres moi et lui = { objets, pieces, pret } ;
	-- deja : ce que l'autre a déjà ; compte : secondes avant la fin
	troc = nil :: any?,
	marchand = nil :: { offres: { string }, pris: { [number]: boolean } }?, -- le marchand de passage, quand il est là
	special = nil :: string?, -- nuit spéciale annoncée
	decouverts = {} :: { [string]: boolean }, -- insectes déjà tués au moins une fois
	famille = "tourelles", -- dernier onglet ouvert dans les améliorations
	atelier = { famille = "", recette = "" }, -- ce que montre la table d'assemblage
	familleConstruire = "", -- onglet ouvert dans le mode construction
	lieu = nil :: string?, -- "atelier", "trou" ou "marchand" quand le joueur est à côté
	reglages = { musique = 0.7, effets = 0.8, petales = 1, secousses = true },
}

local signaux: { [string]: Signal.Signal } = {}

local function signal(cle: string): Signal.Signal
	local s = signaux[cle]
	if not s then
		s = Signal.nouveau()
		signaux[cle] = s
	end
	return s
end

function Etat.changer(cle: string, valeur: any)
	local avant = (Etat.v :: any)[cle];
	(Etat.v :: any)[cle] = valeur
	signal(cle):emettre(valeur, avant)
end

-- Écoute une valeur tant que `inst` existe
function Etat.quand(inst: Instance, cle: string, fn: (any, any) -> ())
	local stop = signal(cle):quand(fn)
	inst.Destroying:Once(stop)
end

function Etat.compte(id: string): number
	return Etat.v.sac[id] or 0
end

-- Pour fabriquer, le sac et le trou comptent ensemble
function Etat.dispo(id: string): number
	return (Etat.v.sac[id] or 0) + (Etat.v.trou[id] or 0)
end

function Etat.ajouter(id: string, n: number)
	local sac = table.clone(Etat.v.sac)
	sac[id] = math.max(0, (sac[id] or 0) + n)
	if sac[id] == 0 then
		sac[id] = nil
	end
	Etat.changer("sac", sac)
end

return Etat
