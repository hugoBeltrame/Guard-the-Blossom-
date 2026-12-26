--!strict
-- Les améliorations permanentes, achetées avec les pièces, et les pièces qu'on gagne.
-- Le serveur et les menus lisent la même liste : un chiffre changé ici change partout.
local A = {}

export type Amelioration = {
	id: string, famille: string, nom: string, texte: string,
	max: number, -- nombre de niveaux
	prix: number, -- prix du premier niveau
	pas: number, -- ce que chaque niveau ajoute
	unite: string, -- "%" ou le mot affiché après le nombre
}

A.familles = {
	{ id = "tourelles", nom = "TOURELLES" },
	{ id = "defenses", nom = "DÉFENSES" },
	{ id = "recolte", nom = "RÉCOLTE" },
	{ id = "joueur", nom = "JOUEUR" },
	{ id = "arbre", nom = "SAKURA" },
}

A.liste = {
	{ id = "cadence", famille = "tourelles", nom = "Tir rapide", texte = "Tes tourelles tirent plus vite.", max = 10, prix = 40, pas = 0.04, unite = "%" },
	{ id = "degatsTourelle", famille = "tourelles", nom = "Graines lourdes", texte = "Tes tourelles font plus de dégâts.", max = 10, prix = 40, pas = 0.04, unite = "%" },
	{ id = "portee", famille = "tourelles", nom = "Œil de lynx", texte = "Tes tourelles voient plus loin.", max = 8, prix = 35, pas = 0.03, unite = "%" },
	{ id = "vieTourelle", famille = "tourelles", nom = "Tiges solides", texte = "Tes tourelles encaissent mieux.", max = 8, prix = 25, pas = 0.1, unite = "%" },

	{ id = "murs", famille = "defenses", nom = "Murs épais", texte = "Tes murs et portes tiennent plus longtemps.", max = 10, prix = 30, pas = 0.06, unite = "%" },
	{ id = "recharge", famille = "defenses", nom = "Pièges vifs", texte = "Tes pièges se rechargent plus vite.", max = 8, prix = 25, pas = 0.08, unite = "%" },
	{ id = "degatsPiege", famille = "defenses", nom = "Pièges cruels", texte = "Tes pièges font plus de dégâts.", max = 8, prix = 30, pas = 0.08, unite = "%" },
	{ id = "usures", famille = "defenses", nom = "Pièges durables", texte = "Tes pièges servent plus de fois.", max = 6, prix = 20, pas = 0.12, unite = "%" },

	{ id = "vitesseRecolte", famille = "recolte", nom = "Bras agiles", texte = "Tu récoltes plus vite.", max = 10, prix = 25, pas = 0.1, unite = "%" },
	{ id = "gain", famille = "recolte", nom = "Belle récolte", texte = "Chaque coup donne plus de ressources.", max = 10, prix = 35, pas = 0.05, unite = "%" },
	{ id = "butin", famille = "recolte", nom = "Main chanceuse", texte = "Les insectes te laissent plus de butin.", max = 8, prix = 30, pas = 0.08, unite = "%" },
	{ id = "aimant", famille = "recolte", nom = "Aimant", texte = "Tu ramasses le butin de plus loin.", max = 5, prix = 20, pas = 2, unite = "pas" },
	{ id = "depart", famille = "recolte", nom = "Sac garni", texte = "Bois, pierre et feuilles dès le départ.", max = 6, prix = 25, pas = 5, unite = "" },

	{ id = "degatsArme", famille = "joueur", nom = "Lames aiguisées", texte = "Tes armes font plus de dégâts.", max = 10, prix = 30, pas = 0.05, unite = "%" },
	{ id = "vitesse", famille = "joueur", nom = "Pieds légers", texte = "Tu cours plus vite.", max = 6, prix = 35, pas = 0.03, unite = "%" },
	{ id = "vie", famille = "joueur", nom = "Grand cœur", texte = "Tu as plus de vie.", max = 10, prix = 25, pas = 10, unite = "vie" },
	{ id = "pieces", famille = "joueur", nom = "Bourse pleine", texte = "Tu gagnes plus de pièces en fin de partie.", max = 8, prix = 50, pas = 0.05, unite = "%" },

	{ id = "vieArbre", famille = "arbre", nom = "Écorce ancienne", texte = "Le sakura a plus de vie, dès la partie suivante.", max = 10, prix = 40, pas = 0.05, unite = "%" },
	{ id = "soin", famille = "arbre", nom = "Rosée du matin", texte = "Le sakura guérit mieux chaque matin.", max = 6, prix = 35, pas = 0.03, unite = "%" },
	{ id = "reparation", famille = "arbre", nom = "Racines aidantes", texte = "Tes constructions se réparent mieux le matin.", max = 5, prix = 25, pas = 0.08, unite = "%" },
} :: { Amelioration }

A.par = {} :: { [string]: Amelioration }
for _, a in A.liste do
	A.par[a.id] = a
end

export type Niveaux = { [string]: number }

function A.niveau(niveaux: Niveaux?, id: string): number
	return math.clamp(niveaux and niveaux[id] or 0, 0, A.par[id].max)
end

-- Ce que l'amélioration ajoute en tout : 0.12 pour « +12 % »
function A.valeur(niveaux: Niveaux?, id: string): number
	return A.niveau(niveaux, id) * A.par[id].pas
end

-- Prix pour passer du niveau `n` au suivant, ou nil au maximum
function A.prix(id: string, n: number): number?
	local a = A.par[id]
	return if n >= a.max then nil else math.floor(a.prix * 1.35 ^ n / 5 + 0.5) * 5
end

function A.effet(id: string, n: number): string
	local a = A.par[id]
	return if a.unite == "%" then `+{math.floor(a.pas * n * 100 + 0.5)}%` else `+{a.pas * n}{if a.unite == "" then "" else " " .. a.unite}`
end

------------------------------------------------------------ pièces gagnées
A.VICTOIRE = 150
-- Survivre à la nuit `n` rapporte de plus en plus
function A.nuit(n: number): number
	return 10 + 5 * n
end
-- Premier insecte tué de chaque espèce
function A.decouverte(fiche: { boss: boolean?, fort: boolean? }): number
	return if fiche.boss then 50 elseif fiche.fort then 20 else 10
end

return A
