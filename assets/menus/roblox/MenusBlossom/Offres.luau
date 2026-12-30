--!strict
-- Ce qui se gagne avec le temps, et ce qui se paie en Robux. Le serveur et les menus lisent la même liste.
-- Rien ici ne rend une arme ou une tourelle plus forte.
local O = {}

export type Lot = { pieces: number?, box: string?, objet: string? } -- objet : un skin ou un compagnon (voir Skins.objet)

------------------------------------------------------------ temps de jeu
-- Chaque jour, en restant connecté (lobby et parties comptent). Tout repart à zéro le lendemain.
O.temps = {
	{ minutes = 5, lot = { pieces = 40 } },
	{ minutes = 10, lot = { pieces = 60 } },
	{ minutes = 20, lot = { pieces = 100 } },
	{ minutes = 30, lot = { box = "BoxBourgeon" } },
	{ minutes = 45, lot = { pieces = 150 } },
	{ minutes = 60, lot = { pieces = 200 } },
	{ minutes = 90, lot = { box = "BoxLotus" } },
} :: { { minutes: number, lot: Lot } }

------------------------------------------------------------ articles en Robux
-- `unique` : on ne l'achète qu'une fois, il est à soi pour toujours. Les prix sont dans jeu/src/partage/Produits.
O.VIP_PIECES = 0.2 -- pièces en plus par partie
O.BOOST = 1800 -- secondes de pièces x2 ; elles ne passent que pendant les parties
O.CHANCE = { vie = 0.5, attente = 15, achat = 45 } -- seconde chance du sakura : sa vie, secondes pour se décider, et le temps de payer
O.PACK = { pieces = 500, objets = { "skin_Givre_EpeePetale", "comp_Renard" } }

export type Article = { id: string, nom: string, unique: boolean?, pieces: number?, lignes: { string }, couleur: string, icone: string }
O.articles = {
	{ id = "VIP", nom = "VIP", unique = true, couleur = "#f2bd3c", icone = "ic_couronne", lignes = { "Tag doré dans le chat", "Skin Royal pour les 16 armes", "+20 % de pièces par partie" } },
	{ id = "PackDepart", nom = "PACK DE DÉPART", unique = true, couleur = "#8fdc5a", icone = "ic_sac", lignes = { "Skin Épée Givre", "Compagnon Renard", "500 pièces" } },
	{ id = "PiecesDouble", nom = "PIÈCES X2", unique = true, couleur = "#ff9d3c", icone = "piece", lignes = { "Deux fois plus de pièces", "à chaque partie,", "pour toujours" } },
	{ id = "Compagnon2", nom = "2e COMPAGNON", unique = true, couleur = "#ff7ab8", icone = "ic_coeur", lignes = { "Deux animaux te suivent", "en même temps,", "pour toujours" } },
	{ id = "Pieces500", nom = "500 PIÈCES", pieces = 500, couleur = "#6ad0ff", icone = "piece", lignes = { "Une poignée de pièces" } },
	{ id = "Pieces1500", nom = "1 500 PIÈCES", pieces = 1500, couleur = "#6ad0ff", icone = "piece", lignes = { "Un bon sac de pièces" } },
	{ id = "Pieces4000", nom = "4 000 PIÈCES", pieces = 4000, couleur = "#6ad0ff", icone = "piece", lignes = { "Tout un coffre" } },
	{ id = "Boost", nom = "BOOST X2", couleur = "#ff9d3c", icone = "ic_eclair", lignes = { "30 min de pièces x2", "Le temps ne passe qu'en partie" } },
} :: { Article }
O.article = {} :: { [string]: Article }
for _, a in O.articles do
	O.article[a.id] = a
end

------------------------------------------------------------ passe de saison
-- On gagne des points en jouant. La ligne du haut est offerte à tous, celle du bas à ceux qui ont la passe.
-- Pour une nouvelle saison : change `id`, le nom et les lots, et crée un nouveau produit `passe`.
O.saison = {
	id = "s1", nom = "SAISON 1 : FLORAISON", passe = "Passe1", pas = 50, -- points par niveau
	nuit = { facile = 10, normal = 12, difficile = 15, sansFin = 10 } :: { [string]: number },
	victoire = { facile = 50, normal = 80, difficile = 120, sansFin = 0 } :: { [string]: number },
	libre = {
		{ pieces = 40 }, { pieces = 40 }, { pieces = 60 }, { pieces = 60 }, { box = "BoxBourgeon" },
		{ pieces = 60 }, { pieces = 80 }, { pieces = 80 }, { pieces = 80 }, { box = "BoxBourgeon" },
		{ pieces = 100 }, { pieces = 100 }, { pieces = 100 }, { pieces = 120 }, { box = "BoxLotus" },
		{ pieces = 120 }, { pieces = 150 }, { pieces = 150 }, { pieces = 200 }, { box = "BoxCompagnon" },
	},
	-- que des lots connus d'avance : rien au hasard dans ce qui se paie
	prime = {
		{ objet = "skin_Floraison_EpeePetale" }, { pieces = 150 }, { objet = "skin_Floraison_HachePierre" }, { pieces = 150 }, { objet = "comp_Ecureuil" },
		{ pieces = 200 }, { objet = "skin_Floraison_PiochePierre" }, { pieces = 200 }, { objet = "skin_Floraison_LanceBambou" }, { objet = "comp_Chouette" },
		{ pieces = 250 }, { objet = "skin_Floraison_ArcBranche" }, { pieces = 250 }, { objet = "skin_Floraison_FauxMante" }, { pieces = 300 },
		{ objet = "skin_Floraison_EventailPetale" }, { pieces = 300 }, { objet = "skin_Floraison_SceptreFleur" }, { pieces = 500 }, { objet = "skin_Floraison_MasseTronc" },
	},
} :: { id: string, nom: string, passe: string, pas: number, nuit: { [string]: number }, victoire: { [string]: number }, libre: { Lot }, prime: { Lot } }

function O.niveau(points: number): number
	return math.min(#O.saison.libre, points // O.saison.pas)
end
-- la marque d'un lot déjà pris, gardée avec les styles du joueur
function O.marque(prime: boolean, n: number): string
	return `{O.saison.id}_{if prime then "p" else "l"}{n}`
end

return O
