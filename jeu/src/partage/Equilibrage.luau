--!strict
-- Tous les chiffres du jeu : c'est ici qu'on règle la difficulté.
local E = {}

E.JOUR = 120 -- secondes pour récolter et construire : il faut se presser
E.PREMIER_JOUR = 150
E.NUITS = 10 -- nuits de la difficulté facile ; celles des autres sont dans E.modes
E.ARBRE = 4000 -- vie du grand sakura
E.SOIN_MATIN = 0.15 -- part de sa vie que l'arbre retrouve chaque matin
E.REPARE_MATIN = 0.35 -- part des dégâts réparée sur les constructions
E.JOUEUR_PV = 100
E.JOUEUR_VITESSE = 22
E.RETOUR = 15 -- secondes entre la mort et le retour ; un coéquipier ou le bouton de respawn font revenir plus vite
E.RETOUR_LOBBY = 3 -- hors d'une partie, inutile d'attendre
E.RELEVER = { rayon = 8, duree = 3, vie = 0.6 } -- rester près de sa fleur, pendant ce temps ; il revient avec cette part de sa vie
E.PROTEGE = 3 -- secondes sans pouvoir être blessé, le temps de sortir de la fleur
E.DEPART = { HachePierre = 1, PiochePierre = 1, bois = 10, pierre = 6 }
E.REPRISE = 0.6 -- part de tout ce qui a été payé, rendue quand on supprime une construction
E.CASES_BARRE = 6

-- Plus on est nombreux, plus il y a d'insectes et plus ils sont solides
function E.nombre(joueurs: number): number
	return 0.7 + 0.35 * joueurs
end
function E.solidite(nuit: number, joueurs: number, mode: string): number
	local m, plus = E.modes[mode], math.max(0, nuit - 10)
	local k = m.base + m.force * (nuit - 1) + m.fort * plus
	if mode == "sansFin" then
		-- chaque nuit après la dixième compte beaucoup plus
		k += 0.1 * plus + 0.012 * plus * plus
	end
	return k * (0.85 + 0.15 * joueurs)
end

------------------------------------------------------------ récolte
-- tag de la map -> ressource, nombre de coups, gain par coup
E.recolte = {
	Bois = { id = "bois", coups = 6, gain = 3 },
	Pierre = { id = "pierre", coups = 6, gain = 3 },
	Feuille = { id = "feuille", coups = 4, gain = 4 },
	Corde = { id = "corde", coups = 4, gain = 2 },
} :: { [string]: { id: string, coups: number, gain: number } }

------------------------------------------------------------ armes
export type Arme = {
	genre: "coup" | "tir" | "bombe" | "sort" | "bouclier" | "vent",
	degats: number,
	portee: number,
	angle: number?, -- demi-angle des coups, en degrés
	bois: number?, -- multiplie la récolte
	pierre: number?,
	perce: number?, -- nombre d'insectes traversés
	zone: number?, -- rayon de l'explosion
	vitesse: number?, -- studs par seconde du projectile
	effet: string?, -- feu, poison, gel, eblouir
	anti_air: number?, -- multiplie les dégâts sur les insectes volants
	couleur: string?,
	recul: number?,
}
E.armes = {
	EpeePetale = { genre = "coup", degats = 26, portee = 11, angle = 60 },
	EpeeGrandSakura = { genre = "coup", degats = 58, portee = 12, angle = 65 },
	HachePierre = { genre = "coup", degats = 14, portee = 9, angle = 45, bois = 2 },
	HacheCristal = { genre = "coup", degats = 30, portee = 9, angle = 45, bois = 6 },
	PiochePierre = { genre = "coup", degats = 14, portee = 9, angle = 45, pierre = 2 },
	PiocheJade = { genre = "coup", degats = 28, portee = 9, angle = 45, pierre = 6 },
	MasseTronc = { genre = "coup", degats = 55, portee = 10, angle = 70, recul = 5 },
	MasseBraise = { genre = "coup", degats = 80, portee = 10, angle = 70, recul = 5, effet = "feu" },
	LanceBambou = { genre = "coup", degats = 30, portee = 15, angle = 22 },
	LanceFrelon = { genre = "coup", degats = 55, portee = 16, angle = 22, anti_air = 1.5 },
	FauxMante = { genre = "coup", degats = 36, portee = 13, angle = 95 },
	FauxOrchidee = { genre = "coup", degats = 62, portee = 14, angle = 105 },
	DagueDard = { genre = "coup", degats = 18, portee = 8, angle = 50 },
	DagueVenin = { genre = "coup", degats = 26, portee = 8, angle = 50, effet = "poison" },
	BouclierScarabee = { genre = "bouclier", degats = 10, portee = 8, angle = 60, recul = 8 },
	BouclierCristal = { genre = "bouclier", degats = 24, portee = 8, angle = 60, recul = 12 },
	SceptreFleur = { genre = "sort", degats = 34, portee = 70, zone = 7, vitesse = 70, couleur = "#ff9fe0" },
	SceptreCristal = { genre = "sort", degats = 62, portee = 80, zone = 10, vitesse = 80, couleur = "#6ff2ff" },
	ArcBranche = { genre = "tir", degats = 34, portee = 100, vitesse = 150, couleur = "#e2b07a" },
	ArcFleuri = { genre = "tir", degats = 58, portee = 120, vitesse = 170, couleur = "#ff9fe0" },
	ArbaleteBambou = { genre = "tir", degats = 55, portee = 110, vitesse = 180, perce = 2, couleur = "#8fcf3c" },
	ArbaleteViolette = { genre = "tir", degats = 80, portee = 130, vitesse = 200, perce = 3, couleur = "#c07bff" },
	FrondeFourche = { genre = "tir", degats = 22, portee = 75, vitesse = 110, couleur = "#8f88a8" },
	FrondeDoree = { genre = "tir", degats = 38, portee = 85, vitesse = 120, perce = 3, couleur = "#ffd84a" },
	CanonGraines = { genre = "tir", degats = 50, portee = 80, vitesse = 90, zone = 8, couleur = "#7ad13a" },
	CanonBraise = { genre = "tir", degats = 75, portee = 85, vitesse = 95, zone = 9, effet = "feu", couleur = "#ff7a2a" },
	BombeLuciole = { genre = "bombe", degats = 90, portee = 55, vitesse = 50, zone = 14, effet = "eblouir", couleur = "#ffd84a" },
	BombeToxique = { genre = "bombe", degats = 60, portee = 55, vitesse = 50, zone = 15, effet = "poison", couleur = "#a8ff4a" },
	FouetLiane = { genre = "coup", degats = 30, portee = 18, angle = 30, anti_air = 2 },
	FouetRose = { genre = "coup", degats = 50, portee = 19, angle = 35, anti_air = 2 },
	EventailPetale = { genre = "vent", degats = 16, portee = 20, angle = 50, recul = 16 },
	EventailTempete = { genre = "vent", degats = 34, portee = 26, angle = 60, recul = 26 },
} :: { [string]: Arme }

------------------------------------------------------------ constructions
E.murs = { Bois = 260, Pierre = 620, Sakura = 1250 } -- vie d'un mur simple
E.solidites = {
	Mur = 1, Muret = 0.7, Meurtriere = 0.9, MurPorte = 0.9, Portail = 2.2, Pilier = 0.8, Rempart = 1.5, Escalier = 0.7, Socle = 1.1,
} :: { [string]: number }
-- boîte de collision (largeur, hauteur, profondeur) ; nil = on passe à travers
E.collisions = {
	Mur = Vector3.new(8, 8.8, 2.4), Muret = Vector3.new(8, 4.4, 2.4), Meurtriere = Vector3.new(8, 8.8, 2.4),
	MurPorte = Vector3.new(8, 9.6, 2.4), Portail = Vector3.new(24, 16, 3), Pilier = Vector3.new(3.2, 12.4, 3.2),
	Rempart = Vector3.new(8, 8, 5.2), Escalier = Vector3.new(8, 8, 8), Socle = Vector3.new(8, 4.8, 8),
	tourelle = Vector3.new(5, 6, 5),
} :: { [string]: Vector3 }
E.portes = { MurPorte = true, Portail = true } :: { [string]: boolean }
E.CASE = 4 -- la grille : une case par bloc de la map
E.ZONE_MIN, E.ZONE_MAX = 16, 150 -- distance à l'arbre où l'on peut construire
E.MAX_PIECES = 150
E.LIMITES = { tourelles = 8, pieges = 6 } :: { [string]: number } -- par joueur ; les améliorations permanentes en ajoutent

export type Tourelle = {
	genre: "tir" | "zone" | "rayon" | "chaine" | "croque" | "vent" | "soin",
	pv: number,
	degats: number,
	portee: number,
	pause: number, -- secondes entre deux tirs
	zone: number?,
	perce: number?,
	effet: string?,
	vitesse: number?,
	couleur: string?,
	recul: number?,
	sauts: number?,
}
-- sol ou air : ce que vise chaque tourelle est dans MenusBlossom/Donnees (D.vise)
E.tourelles = {
	Baliste = { genre = "tir", pv = 320, degats = 71, portee = 76, pause = 3.2, vitesse = 160, perce = 1, couleur = "#e2b07a" },
	BalisteRoyale = { genre = "tir", pv = 480, degats = 136, portee = 90, pause = 2.8, vitesse = 190, perce = 4, couleur = "#ffd84a" },
	Catapulte = { genre = "zone", pv = 340, degats = 56, portee = 81, pause = 4.5, vitesse = 45, zone = 11, couleur = "#8f88a8" },
	CatapulteBraise = { genre = "zone", pv = 460, degats = 93, portee = 86, pause = 4.2, vitesse = 48, zone = 13, effet = "feu", couleur = "#ff7a2a" },
	Tournesol = { genre = "rayon", pv = 260, degats = 26, portee = 50, pause = 1.8, effet = "feu", couleur = "#ffd84a" },
	TournesolRose = { genre = "rayon", pv = 380, degats = 56, portee = 56, pause = 1.6, effet = "feu", couleur = "#ff8cf0" },
	MortierChampignon = { genre = "zone", pv = 320, degats = 41, portee = 68, pause = 3.4, vitesse = 42, zone = 10, couleur = "#e23b3b" },
	MortierLunaire = { genre = "zone", pv = 440, degats = 74, portee = 74, pause = 3.2, vitesse = 45, zone = 12, effet = "gel", couleur = "#c07bff" },
	CracheGraines = { genre = "tir", pv = 260, degats = 12, portee = 50, pause = 1.6, vitesse = 110, couleur = "#7ad13a" },
	CracheOrchidee = { genre = "tir", pv = 380, degats = 22, portee = 54, pause = 1.5, vitesse = 120, effet = "poison", couleur = "#c07bff" },
	TotemLucioles = { genre = "tir", pv = 300, degats = 24, portee = 45, pause = 1.7, vitesse = 70, couleur = "#ffd84a" },
	TotemToxique = { genre = "tir", pv = 420, degats = 39, portee = 50, pause = 1.6, vitesse = 75, effet = "poison", couleur = "#a8ff4a" },
	Ruche = { genre = "tir", pv = 340, degats = 28, portee = 54, pause = 1.9, vitesse = 60, couleur = "#ffb01f" },
	RucheRoyale = { genre = "tir", pv = 480, degats = 61, portee = 61, pause = 1.7, vitesse = 65, perce = 2, couleur = "#f6b93b" },
	CristalSakura = { genre = "chaine", pv = 360, degats = 32, portee = 52, pause = 2.2, sauts = 4, couleur = "#ff8cf0" },
	CristalGivre = { genre = "chaine", pv = 480, degats = 45, portee = 56, pause = 2.4, sauts = 4, effet = "gel", couleur = "#6ff2ff" },
	Dionee = { genre = "croque", pv = 460, degats = 98, portee = 13, pause = 2.6 },
	DioneeVorace = { genre = "croque", pv = 680, degats = 234, portee = 15, pause = 2.4 },
	MoulinPetales = { genre = "vent", pv = 340, degats = 8, portee = 31, pause = 3, recul = 14, couleur = "#ff9fe0" },
	MoulinTempete = { genre = "vent", pv = 480, degats = 22, portee = 38, pause = 2.8, recul = 22, couleur = "#ffd0f3" },
	LotusSoigneur = { genre = "soin", pv = 280, degats = 16, portee = 54, pause = 4, couleur = "#ff9fe0" },
	LotusSacre = { genre = "soin", pv = 420, degats = 49, portee = 68, pause = 4, couleur = "#ffd84a" },
	PommeDePin = { genre = "tir", pv = 320, degats = 11, portee = 54, pause = 2.4, vitesse = 130, couleur = "#8c4f2b" },
	PommeDeBraise = { genre = "tir", pv = 440, degats = 22, portee = 59, pause = 2.3, vitesse = 140, effet = "feu", couleur = "#ff7a2a" },
} :: { [string]: Tourelle }

export type Piege = { degats: number, pause: number, usages: number, effet: string?, recul: number?, soin: number? }
E.pieges = {
	PicsBambou = { degats = 14, pause = 1.6, usages = 14 },
	PicsViolets = { degats = 24, pause = 1.5, usages = 20, effet = "poison" },
	MachoireVerte = { degats = 80, pause = 4, usages = 16 },
	MachoireViolette = { degats = 140, pause = 3.6, usages = 22 },
	Ronces = { degats = 5, pause = 1.2, usages = 55, effet = "gel" },
	RoncesRoses = { degats = 14, pause = 1.2, usages = 70, effet = "gel" },
	TroncBalancier = { degats = 26, pause = 3, usages = 12, recul = 10 },
	TroncBraise = { degats = 48, pause = 2.8, usages = 18, recul = 10, effet = "feu" },
	ChampignonRebond = { degats = 7, pause = 2.2, usages = 26, recul = 24 },
	RebondLunaire = { degats = 16, pause = 2, usages = 34, recul = 34 },
	FlaqueMiel = { degats = 2, pause = 1, usages = 70, effet = "gel" },
	FlaqueSeve = { degats = 3, pause = 1, usages = 85, effet = "gel", soin = 6 },
} :: { [string]: Piege }

------------------------------------------------------------ insectes
export type Insecte = {
	pv: number, -- vie
	degats: number, -- par coup
	allure: number, -- studs par seconde
	butin: { { any } }, -- { ressource, nombre, chance }
	chasse: number?, -- distance à laquelle il préfère attaquer un joueur
	explose: number?, -- rayon : il meurt en attaquant
	tir: number?, -- portée s'il attaque de loin
	effet: string?, -- état donné aux joueurs touchés
}
E.insectes = {
	Fourmi = { pv = 55, degats = 10, allure = 12.1, butin = { { "carapace", 1, 0.5 } } },
	Chenille = { pv = 115, degats = 13, allure = 7.7, butin = { { "toile", 1, 0.25 }, { "feuille", 2, 0.6 } } },
	Coccinelle = { pv = 95, degats = 13, allure = 11, butin = { { "carapace", 1, 0.6 } } },
	Frelon = { pv = 65, degats = 14, allure = 15.4, chasse = 24, butin = { { "dard", 1, 0.6 }, { "aile", 1, 0.5 } } },
	Scarabee = { pv = 310, degats = 31, allure = 8.8, butin = { { "carapace", 2, 1 } } },
	Luciole = { pv = 60, degats = 72, allure = 12.1, explose = 12, butin = { { "lueur", 2, 0.9 }, { "aile", 1, 0.4 } } },
	Araignee = { pv = 155, degats = 20, allure = 14.3, chasse = 20, butin = { { "corde", 2, 0.7 }, { "carapace", 1, 0.4 } } },
	Moustique = { pv = 55, degats = 9, allure = 18.7, chasse = 45, butin = { { "aile", 1, 0.6 }, { "dard", 1, 0.3 } } },
	Sauterelle = { pv = 130, degats = 21, allure = 18.7, butin = { { "corde", 1, 0.5 }, { "carapace", 1, 0.5 } } },
	Mante = { pv = 250, degats = 23, allure = 14.3, chasse = 26, butin = { { "carapace", 1, 1 }, { "essence", 1, 0.2 } } },
	Libellule = { pv = 115, degats = 21, allure = 22, butin = { { "aile", 2, 0.8 } } },
	Scorpion = { pv = 350, degats = 26, allure = 11, chasse = 18, effet = "poison", butin = { { "dard", 2, 0.8 }, { "carapace", 1, 0.8 } } },
	Bombardier = { pv = 205, degats = 31, allure = 11, tir = 32, butin = { { "lueur", 1, 0.8 }, { "carapace", 1, 0.6 } } },
	Bousier = { pv = 480, degats = 49, allure = 11, butin = { { "carapace", 2, 1 }, { "pierre", 6, 0.8 } } },
	MillePattes = { pv = 515, degats = 34, allure = 15.4, butin = { { "carapace", 3, 1 }, { "corde", 2, 0.7 } } },
	-- difficulté normale
	Cloporte = { pv = 170, degats = 18, allure = 11, butin = { { "carapace", 1, 0.8 }, { "pierre", 2, 0.4 } } },
	PerceOreille = { pv = 125, degats = 22, allure = 14.3, chasse = 18, butin = { { "carapace", 1, 0.6 }, { "corde", 1, 0.4 } } },
	Cigale = { pv = 120, degats = 20, allure = 12.1, tir = 30, butin = { { "aile", 1, 0.8 }, { "lueur", 1, 0.4 } } },
	-- difficulté difficile
	Guepe = { pv = 125, degats = 24, allure = 18.7, chasse = 34, butin = { { "dard", 1, 0.8 }, { "aile", 1, 0.5 } } },
	Phasme = { pv = 330, degats = 30, allure = 13.2, butin = { { "bois", 4, 0.9 }, { "feuille", 3, 0.7 } } },
	Punaise = { pv = 210, degats = 22, allure = 12.1, chasse = 20, effet = "poison", butin = { { "carapace", 1, 0.8 }, { "toile", 1, 0.3 } } },
	Phalene = { pv = 2565, degats = 58, allure = 12.1, butin = { { "aile", 6, 1 }, { "essence", 3, 1 } } },
	Tisseuse = { pv = 4860, degats = 78, allure = 14.3, butin = { { "corde", 14, 1 }, { "essence", 4, 1 }, { "toile", 4, 1 } } },
	Shogun = { pv = 6750, degats = 91, allure = 14.3, butin = { { "carapace", 10, 1 }, { "essence", 5, 1 } } },
	Reine = { pv = 5670, degats = 58, allure = 13.2, butin = { { "dard", 12, 1 }, { "lueur", 8, 1 }, { "essence", 6, 1 } } },
	VerLotus = { pv = 9450, degats = 110, allure = 11, butin = { { "essence", 8, 1 }, { "feuille", 30, 1 } } },
	Colosse = { pv = 11475, degats = 124, allure = 9.9, butin = { { "carapace", 20, 1 }, { "essence", 12, 1 } } },
	Lucane = { pv = 13000, degats = 130, allure = 11, butin = { { "carapace", 20, 1 }, { "essence", 14, 1 } } },
	Ryu = { pv = 16500, degats = 140, allure = 12.1, butin = { { "aile", 20, 1 }, { "essence", 20, 1 } } },
} :: { [string]: Insecte }
E.ELITE = { pv = 2, degats = 1.4, allure = 1.1, butin = 2 } -- les variantes, par rapport à l'insecte de base
E.COUP_MAX = 55 -- un insecte ne peut pas enlever plus de vie que ça à un joueur en un seul coup
-- Les boss sous la moitié de leur vie. Pendant leur transformation, ils encaissent presque tout.
E.FURIE = { degats = 1.4, allure = 1.3, vitesse = 0.62, armure = 0.2 } -- vitesse : celle de l'animation

-- Chaque nuit : { modèle, nombre }. De nouvelles espèces ou variantes à chaque fois.
E.nuits = {
	{ terriers = 1, duree = 25, liste = { { "Fourmi", 12 }, { "Chenille", 4 } } },
	{ terriers = 2, duree = 35, liste = { { "Fourmi", 16 }, { "Coccinelle", 8 }, { "Frelon", 7 } } },
	{ terriers = 2, duree = 42, liste = { { "Fourmi", 13 }, { "Scarabee", 9 }, { "Luciole", 6 }, { "Frelon", 7 } } },
	{ terriers = 3, duree = 48, liste = { { "FourmiBraise", 6 }, { "Araignee", 6 }, { "Moustique", 5 }, { "Chenille", 5 }, { "Phalene", 1 } } },
	{ terriers = 3, duree = 50, liste = { { "Araignee", 7 }, { "Sauterelle", 7 }, { "CoccinelleDoree", 5 }, { "Luciole", 5 }, { "Tisseuse", 1 } } },
	{ terriers = 4, duree = 55, liste = { { "Mante", 7 }, { "Libellule", 6 }, { "ChenilleEpineuse", 6 }, { "ScarabeeCristal", 4 }, { "FrelonRoyal", 5 } } },
	{ terriers = 4, duree = 60, liste = { { "Scorpion", 5 }, { "Bombardier", 5 }, { "AraigneeVeuve", 5 }, { "MoustiqueToxique", 6 }, { "Shogun", 1 } } },
	{ terriers = 5, duree = 62, liste = { { "Bousier", 5 }, { "ManteOrchidee", 5 }, { "SauterelleCriquet", 6 }, { "LucioleToxique", 4 }, { "Frelon", 5 }, { "Reine", 1 } } },
	{ terriers = 6, duree = 65, liste = { { "MillePattes", 4 }, { "ScorpionJade", 4 }, { "LibelluleFeu", 5 }, { "BombardierAcide", 4 }, { "VerLotus", 1 } } },
	{ terriers = 6, duree = 75, liste = { { "MillePattesSpectral", 3 }, { "BousierMagma", 3 }, { "ManteOrchidee", 4 }, { "FourmiBraise", 10 }, { "PhaleneSang", 1 }, { "Colosse", 1 } } },
} :: { { terriers: number, duree: number, liste: { { any } } } }

------------------------------------------------------------ difficultés
-- On commence par la facile. Finir une difficulté débloque la suivante, avec de nouveaux insectes.
-- `force` : solidité ajoutée à chaque nuit ; `fort` : en plus, à partir de la onzième. Les noms sont dans MenusBlossom/Donnees.
export type Plan = { terriers: number, duree: number, liste: { { any } } }
export type Mode = { rang: number, nuits: number, plans: { Plan }, base: number, force: number, fort: number }
E.modes = {
	facile = { rang = 1, nuits = E.NUITS, plans = E.nuits, base = 1, force = 0.02, fort = 0 },
	normal = { rang = 2, nuits = 20, base = 1.05, force = 0.015, fort = 0.005, plans = {
		{ terriers = 1, duree = 25, liste = { { "Fourmi", 14 }, { "Chenille", 5 } } },
		{ terriers = 2, duree = 35, liste = { { "Cloporte", 6 }, { "Fourmi", 12 }, { "Frelon", 6 } } },
		{ terriers = 2, duree = 42, liste = { { "Cloporte", 8 }, { "Coccinelle", 9 }, { "Luciole", 6 }, { "Scarabee", 6 } } },
		{ terriers = 3, duree = 48, liste = { { "PerceOreille", 8 }, { "FourmiBraise", 7 }, { "Frelon", 8 }, { "Phalene", 1 } } },
		{ terriers = 3, duree = 50, liste = { { "PerceOreille", 9 }, { "Araignee", 9 }, { "Sauterelle", 8 }, { "CoccinelleDoree", 6 } } },
		{ terriers = 4, duree = 55, liste = { { "Cigale", 6 }, { "Mante", 8 }, { "Cloporte", 10 }, { "Moustique", 8 } } },
		{ terriers = 4, duree = 58, liste = { { "Cigale", 8 }, { "ScarabeeCristal", 5 }, { "Libellule", 8 }, { "ChenilleEpineuse", 6 }, { "Tisseuse", 1 } } },
		{ terriers = 4, duree = 60, liste = { { "Scorpion", 6 }, { "Bombardier", 6 }, { "PerceOreille", 12 }, { "FrelonRoyal", 6 } } },
		{ terriers = 5, duree = 62, liste = { { "CloporteObsidienne", 6 }, { "Bousier", 6 }, { "Cigale", 8 }, { "AraigneeVeuve", 6 } } },
		{ terriers = 5, duree = 66, liste = { { "ManteOrchidee", 6 }, { "MoustiqueToxique", 8 }, { "SauterelleCriquet", 8 }, { "Shogun", 1 } } },
		{ terriers = 5, duree = 64, liste = { { "CloporteObsidienne", 8 }, { "PerceOreille", 13 }, { "LucioleToxique", 6 }, { "Libellule", 9 } } },
		{ terriers = 5, duree = 66, liste = { { "PerceOreilleRoyal", 6 }, { "MillePattes", 5 }, { "Cigale", 10 }, { "FourmiBraise", 13 } } },
		{ terriers = 6, duree = 68, liste = { { "ScorpionJade", 4 }, { "BombardierAcide", 4 }, { "FrelonRoyal", 6 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 68, liste = { { "CigaleDoree", 6 }, { "CloporteObsidienne", 8 }, { "ManteOrchidee", 6 }, { "SauterelleCriquet", 8 } } },
		{ terriers = 6, duree = 70, liste = { { "PerceOreilleRoyal", 8 }, { "BousierMagma", 3 }, { "LibelluleFeu", 7 }, { "AraigneeVeuve", 8 } } },
		{ terriers = 6, duree = 72, liste = { { "MillePattes", 5 }, { "CigaleDoree", 6 }, { "MoustiqueToxique", 8 }, { "VerLotus", 1 } } },
		{ terriers = 6, duree = 72, liste = { { "MillePattesSpectral", 3 }, { "CloporteObsidienne", 8 }, { "ScorpionJade", 5 }, { "LucioleToxique", 6 } } },
		{ terriers = 6, duree = 74, liste = { { "BousierMagma", 4 }, { "PerceOreilleRoyal", 7 }, { "CigaleDoree", 6 }, { "PhaleneSang", 1 } } },
		{ terriers = 6, duree = 75, liste = { { "MillePattesSpectral", 4 }, { "ManteOrchidee", 8 }, { "BombardierAcide", 6 }, { "LibelluleFeu", 8 } } },
		{ terriers = 6, duree = 85, liste = { { "CloporteObsidienne", 8 }, { "PerceOreilleRoyal", 8 }, { "CigaleDoree", 6 }, { "Colosse", 1 }, { "Lucane", 1 } } },
	} },
	difficile = { rang = 3, nuits = 30, base = 1.05, force = 0.01, fort = 0, plans = {
		{ terriers = 2, duree = 28, liste = { { "Fourmi", 14 }, { "Cloporte", 5 } } },
		{ terriers = 2, duree = 36, liste = { { "Guepe", 5 }, { "Fourmi", 12 }, { "Chenille", 6 } } },
		{ terriers = 3, duree = 42, liste = { { "Guepe", 7 }, { "Cloporte", 9 }, { "PerceOreille", 7 } } },
		{ terriers = 3, duree = 48, liste = { { "Phasme", 5 }, { "Coccinelle", 10 }, { "Frelon", 9 }, { "Phalene", 1 } } },
		{ terriers = 3, duree = 50, liste = { { "Phasme", 6 }, { "Araignee", 10 }, { "Luciole", 8 }, { "PerceOreille", 9 } } },
		{ terriers = 4, duree = 54, liste = { { "Punaise", 8 }, { "Cigale", 8 }, { "Sauterelle", 10 }, { "Moustique", 9 } } },
		{ terriers = 4, duree = 58, liste = { { "Punaise", 9 }, { "Guepe", 10 }, { "ScarabeeCristal", 5 }, { "Tisseuse", 1 } } },
		{ terriers = 4, duree = 60, liste = { { "Mante", 10 }, { "Phasme", 8 }, { "Cigale", 9 }, { "FourmiBraise", 10 } } },
		{ terriers = 5, duree = 62, liste = { { "Scorpion", 8 }, { "Guepe", 12 }, { "CloporteObsidienne", 6 }, { "Moustique", 10 } } },
		{ terriers = 5, duree = 66, liste = { { "Punaise", 12 }, { "Bombardier", 8 }, { "Libellule", 10 }, { "Shogun", 1 } } },
		{ terriers = 5, duree = 66, liste = { { "GuepeRonin", 6 }, { "PerceOreilleRoyal", 6 }, { "ChenilleEpineuse", 10 }, { "Cigale", 10 } } },
		{ terriers = 5, duree = 66, liste = { { "Bousier", 8 }, { "Phasme", 10 }, { "AraigneeVeuve", 9 }, { "LucioleToxique", 6 } } },
		{ terriers = 6, duree = 68, liste = { { "GuepeRonin", 5 }, { "ManteOrchidee", 5 }, { "Punaise", 9 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 68, liste = { { "PhasmeFantome", 5 }, { "CigaleDoree", 7 }, { "SauterelleCriquet", 9 }, { "CoccinelleDoree", 9 } } },
		{ terriers = 6, duree = 70, liste = { { "MillePattes", 7 }, { "PhasmeFantome", 6 }, { "MoustiqueToxique", 10 }, { "FrelonRoyal", 9 } } },
		{ terriers = 6, duree = 72, liste = { { "PunaiseVenin", 6 }, { "CloporteObsidienne", 8 }, { "LibelluleFeu", 7 }, { "VerLotus", 1 } } },
		{ terriers = 6, duree = 72, liste = { { "PunaiseVenin", 7 }, { "GuepeRonin", 8 }, { "ScorpionJade", 6 }, { "BombardierAcide", 6 } } },
		{ terriers = 6, duree = 74, liste = { { "BousierMagma", 4 }, { "PhasmeFantome", 5 }, { "PerceOreilleRoyal", 8 }, { "CigaleDoree", 7 } } },
		{ terriers = 6, duree = 76, liste = { { "MillePattesSpectral", 4 }, { "GuepeRonin", 9 }, { "PunaiseVenin", 7 }, { "PhaleneSang", 1 } } },
		{ terriers = 6, duree = 78, liste = { { "ManteOrchidee", 9 }, { "PhasmeFantome", 7 }, { "LucioleToxique", 8 }, { "Colosse", 1 } } },
		{ terriers = 6, duree = 76, liste = { { "PunaiseVenin", 9 }, { "Guepe", 14 }, { "CloporteObsidienne", 10 }, { "LibelluleFeu", 9 } } },
		{ terriers = 6, duree = 80, liste = { { "GuepeRonin", 9 }, { "BousierMagma", 5 }, { "CigaleDoree", 9 }, { "Lucane", 1 } } },
		{ terriers = 6, duree = 78, liste = { { "PhasmeFantome", 8 }, { "ScorpionJade", 8 }, { "SauterelleCriquet", 11 }, { "MoustiqueToxique", 10 } } },
		{ terriers = 6, duree = 78, liste = { { "MillePattesSpectral", 5 }, { "PunaiseVenin", 8 }, { "GuepeRonin", 8 }, { "BombardierAcide", 6 } } },
		{ terriers = 6, duree = 84, liste = { { "PerceOreilleRoyal", 10 }, { "AraigneeVeuve", 10 }, { "Shogun", 1 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 80, liste = { { "CigaleDoree", 10 }, { "PhasmeFantome", 8 }, { "BousierMagma", 5 }, { "LucioleToxique", 8 } } },
		{ terriers = 6, duree = 80, liste = { { "GuepeRonin", 11 }, { "PunaiseVenin", 9 }, { "ManteOrchidee", 9 }, { "FrelonRoyal", 9 } } },
		{ terriers = 6, duree = 88, liste = { { "CloporteObsidienne", 10 }, { "LibelluleFeu", 9 }, { "VerLotus", 1 }, { "Colosse", 1 } } },
		{ terriers = 6, duree = 84, liste = { { "PhasmeFantome", 6 }, { "MillePattesSpectral", 4 }, { "PunaiseVenin", 7 }, { "ScorpionJade", 6 } } },
		{ terriers = 6, duree = 95, liste = { { "GuepeRonin", 10 }, { "PunaiseVenin", 8 }, { "PhasmeFantome", 7 }, { "Lucane", 1 }, { "Ryu", 1 } } },
	} },
	-- ouvert à tous : après la dixième nuit, les nuits 6 à 10 reviennent, toujours plus dures
	sansFin = { rang = 1, nuits = math.huge, plans = E.nuits, base = 1, force = 0.02, fort = 0 },
} :: { [string]: Mode }

-- Le plan de la nuit `n` ; quand il n'y en a plus (mode sans fin), les cinq derniers reviennent avec plus d'insectes
function E.plan(n: number, mode: string): Plan
	local plans = E.modes[mode].plans
	if plans[n] then
		return plans[n]
	end
	local plus = n - #plans
	local base = plans[#plans - 4 + (plus - 1) % 5]
	local liste = {}
	for i, l in base.liste do
		liste[i] = { l[1], math.ceil(l[2] * math.min(2.5, 1 + 0.08 * plus)) }
	end
	return { terriers = 6, duree = base.duree, liste = liste }
end

-- L'insecte montré sur le bandeau de la nuit : un nouveau s'il y en a un, sinon le premier de la liste. Jamais un boss : c'est la surprise.
function E.vedette(n: number, mode: string, boss: (string) -> boolean): string
	local plan, vus = E.plan(n, mode), {}
	for k = 1, math.min(n - 1, #E.modes[mode].plans) do
		for _, l in E.modes[mode].plans[k].liste do
			vus[l[1]] = true
		end
	end
	for _, l in plan.liste do
		if not vus[l[1]] and not boss(l[1]) then
			return l[1]
		end
	end
	return plan.liste[1][1]
end

------------------------------------------------------------ nuits spéciales
-- Elles tombent les nuits 3, 5, 7 et 9, une fois chacune, dans le désordre ; en mode sans fin, ça continue une nuit sur deux.
-- Leur nom et leur texte sont dans MenusBlossom/Donnees.
E.speciales = { "lune", "brume", "pluie", "petales" }
E.PETALES = 0.004 -- part de sa vie que l'arbre retrouve chaque seconde pendant la nuit des pétales
function E.ordreSpecial(): { string }
	local ordre: { string } = {}
	for _, id in E.speciales do
		table.insert(ordre, math.random(#ordre + 1), id)
	end
	return ordre
end
function E.special(n: number, ordre: { string }): string?
	return if n >= 3 and n % 2 == 1 then ordre[((n - 3) // 2) % #ordre + 1] else nil
end

E.MAX_INSECTES = 45 -- vivants en même temps ; les autres attendent dans les terriers

return E
