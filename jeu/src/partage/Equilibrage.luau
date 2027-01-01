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
	return 0.55 + 0.5 * joueurs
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
	cibles: number?, -- insectes touchés à pleine force par un même coup ; les autres prennent bien moins
}
E.COUP_LARGE = 0.35 -- part des dégâts au-delà de `cibles`
E.armes = {
	EpeePetale = { genre = "coup", degats = 22, portee = 11, angle = 60, cibles = 3 },
	EpeeGrandSakura = { genre = "coup", degats = 42, portee = 12, angle = 65, cibles = 4 },
	HachePierre = { genre = "coup", degats = 14, portee = 9, angle = 45, bois = 2, cibles = 2 },
	HacheCristal = { genre = "coup", degats = 24, portee = 9, angle = 45, bois = 6, cibles = 2 },
	PiochePierre = { genre = "coup", degats = 14, portee = 9, angle = 45, pierre = 2, cibles = 2 },
	PiocheJade = { genre = "coup", degats = 24, portee = 9, angle = 45, pierre = 6, cibles = 2 },
	MasseTronc = { genre = "coup", degats = 48, portee = 10, angle = 70, recul = 5, cibles = 4 },
	MasseBraise = { genre = "coup", degats = 66, portee = 10, angle = 70, recul = 5, effet = "feu", cibles = 4 },
	LanceBambou = { genre = "coup", degats = 24, portee = 15, angle = 22, cibles = 2 },
	LanceFrelon = { genre = "coup", degats = 40, portee = 16, angle = 22, anti_air = 1.5, cibles = 3 },
	FauxMante = { genre = "coup", degats = 30, portee = 13, angle = 95, cibles = 5 },
	FauxOrchidee = { genre = "coup", degats = 46, portee = 14, angle = 105, cibles = 6 },
	DagueDard = { genre = "coup", degats = 17, portee = 8, angle = 50, cibles = 2 },
	DagueVenin = { genre = "coup", degats = 22, portee = 8, angle = 50, effet = "poison", cibles = 2 },
	BouclierScarabee = { genre = "bouclier", degats = 10, portee = 8, angle = 60, recul = 8, cibles = 3 },
	BouclierCristal = { genre = "bouclier", degats = 20, portee = 8, angle = 60, recul = 12, cibles = 3 },
	SceptreFleur = { genre = "sort", degats = 28, portee = 70, zone = 7, vitesse = 70, couleur = "#ff9fe0" },
	SceptreCristal = { genre = "sort", degats = 46, portee = 80, zone = 9, vitesse = 80, couleur = "#6ff2ff" },
	ArcBranche = { genre = "tir", degats = 32, portee = 100, vitesse = 150, couleur = "#e2b07a" },
	ArcFleuri = { genre = "tir", degats = 52, portee = 120, vitesse = 170, couleur = "#ff9fe0" },
	ArbaleteBambou = { genre = "tir", degats = 48, portee = 110, vitesse = 180, perce = 2, couleur = "#8fcf3c" },
	ArbaleteViolette = { genre = "tir", degats = 66, portee = 130, vitesse = 200, perce = 3, couleur = "#c07bff" },
	FrondeFourche = { genre = "tir", degats = 22, portee = 75, vitesse = 110, couleur = "#8f88a8" },
	FrondeDoree = { genre = "tir", degats = 32, portee = 85, vitesse = 120, perce = 3, couleur = "#ffd84a" },
	CanonGraines = { genre = "tir", degats = 36, portee = 80, vitesse = 90, zone = 7, couleur = "#7ad13a" },
	CanonBraise = { genre = "tir", degats = 50, portee = 85, vitesse = 95, zone = 8, effet = "feu", couleur = "#ff7a2a" },
	BombeLuciole = { genre = "bombe", degats = 70, portee = 55, vitesse = 50, zone = 12, effet = "eblouir", couleur = "#ffd84a" },
	BombeToxique = { genre = "bombe", degats = 48, portee = 55, vitesse = 50, zone = 13, effet = "poison", couleur = "#a8ff4a" },
	FouetLiane = { genre = "coup", degats = 27, portee = 18, angle = 30, anti_air = 2, cibles = 3 },
	FouetRose = { genre = "coup", degats = 42, portee = 19, angle = 35, anti_air = 2, cibles = 3 },
	EventailPetale = { genre = "vent", degats = 9, portee = 14, angle = 40, recul = 11, cibles = 4 },
	EventailTempete = { genre = "vent", degats = 18, portee = 18, angle = 45, recul = 16, cibles = 5 },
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
E.LIMITES = { tourelles = 12, pieges = 8 } :: { [string]: number } -- par joueur ; les améliorations permanentes en ajoutent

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
-- quatre rangs : la base, puis trois améliorations sur place
-- sol ou air : ce que vise chaque tourelle est dans MenusBlossom/Donnees (D.vise)
E.tourelles = {
	Baliste = { genre = "tir", pv = 320, degats = 117, portee = 76, pause = 3.2, vitesse = 160, perce = 1, couleur = "#e2b07a" },
	BalisteRoyale = { genre = "tir", pv = 480, degats = 224, portee = 90, pause = 2.8, vitesse = 190, perce = 4, couleur = "#ffd84a" },
	BalisteFaucon = { genre = "tir", pv = 650, degats = 318, portee = 95, pause = 2.66, vitesse = 190, perce = 5, couleur = "#c2f3fb" },
	BalisteDragon = { genre = "tir", pv = 860, degats = 448, portee = 101, pause = 2.52, vitesse = 190, perce = 6, couleur = "#ff7a2a", effet = "feu" },
	Catapulte = { genre = "zone", pv = 340, degats = 92, portee = 81, pause = 4.5, vitesse = 45, zone = 11, couleur = "#8f88a8" },
	CatapulteBraise = { genre = "zone", pv = 460, degats = 154, portee = 86, pause = 4.2, vitesse = 48, zone = 13, effet = "feu", couleur = "#ff7a2a" },
	CatapulteOni = { genre = "zone", pv = 620, degats = 219, portee = 91, pause = 3.99, vitesse = 48, zone = 14.5, effet = "feu", couleur = "#ff7a2a" },
	CatapulteVolcan = { genre = "zone", pv = 830, degats = 308, portee = 96, pause = 3.78, vitesse = 48, zone = 16, effet = "feu", couleur = "#ff7a2a" },
	Tournesol = { genre = "rayon", pv = 260, degats = 43, portee = 50, pause = 1.8, effet = "feu", couleur = "#ffd84a" },
	TournesolRose = { genre = "rayon", pv = 380, degats = 92, portee = 56, pause = 1.6, effet = "feu", couleur = "#ff8cf0" },
	TournesolImperial = { genre = "rayon", pv = 510, degats = 131, portee = 59, pause = 1.52, effet = "feu", couleur = "#ffd84a" },
	TournesolLevant = { genre = "rayon", pv = 680, degats = 184, portee = 63, pause = 1.44, effet = "feu", couleur = "#ff9a3a" },
	MortierChampignon = { genre = "zone", pv = 320, degats = 68, portee = 68, pause = 3.4, vitesse = 42, zone = 10, couleur = "#e23b3b" },
	MortierLunaire = { genre = "zone", pv = 440, degats = 122, portee = 74, pause = 3.2, vitesse = 45, zone = 12, effet = "gel", couleur = "#c07bff" },
	MortierRoyal = { genre = "zone", pv = 590, degats = 173, portee = 78, pause = 3.04, vitesse = 45, zone = 13.5, effet = "gel", couleur = "#ff8a5a" },
	MortierCeleste = { genre = "zone", pv = 790, degats = 244, portee = 83, pause = 2.88, vitesse = 45, zone = 15, effet = "gel", couleur = "#6ff2ff" },
	CracheGraines = { genre = "tir", pv = 260, degats = 17, portee = 50, pause = 1.6, vitesse = 110, couleur = "#7ad13a" },
	CracheOrchidee = { genre = "tir", pv = 380, degats = 31, portee = 54, pause = 1.5, vitesse = 120, effet = "poison", couleur = "#c07bff" },
	CracheTriple = { genre = "tir", pv = 510, degats = 44, portee = 57, pause = 1.42, vitesse = 120, effet = "poison", couleur = "#ffd84a" },
	CracheHydre = { genre = "tir", pv = 680, degats = 62, portee = 60, pause = 1.35, vitesse = 120, effet = "poison", couleur = "#6ff2ff" },
	TotemLucioles = { genre = "tir", pv = 300, degats = 40, portee = 45, pause = 1.7, vitesse = 70, couleur = "#ffd84a" },
	TotemToxique = { genre = "tir", pv = 420, degats = 64, portee = 50, pause = 1.6, vitesse = 75, effet = "poison", couleur = "#a8ff4a" },
	TotemHibou = { genre = "tir", pv = 570, degats = 91, portee = 53, pause = 1.52, vitesse = 75, effet = "poison", couleur = "#ffb24a" },
	TotemPhenix = { genre = "tir", pv = 760, degats = 128, portee = 56, pause = 1.44, vitesse = 75, effet = "feu", couleur = "#ff7a2a" },
	Ruche = { genre = "tir", pv = 340, degats = 46, portee = 54, pause = 1.9, vitesse = 60, couleur = "#ffb01f" },
	RucheRoyale = { genre = "tir", pv = 480, degats = 100, portee = 61, pause = 1.7, vitesse = 65, perce = 2, couleur = "#f6b93b" },
	RucheFrelon = { genre = "tir", pv = 650, degats = 142, portee = 65, pause = 1.61, vitesse = 65, perce = 3, couleur = "#f6b93b" },
	RucheImperiale = { genre = "tir", pv = 860, degats = 200, portee = 68, pause = 1.53, vitesse = 65, perce = 4, couleur = "#f6b93b" },
	CristalSakura = { genre = "chaine", pv = 360, degats = 53, portee = 52, pause = 2.2, sauts = 4, couleur = "#ff8cf0" },
	CristalGivre = { genre = "chaine", pv = 480, degats = 74, portee = 56, pause = 2.4, sauts = 4, effet = "gel", couleur = "#6ff2ff" },
	CristalOrage = { genre = "chaine", pv = 650, degats = 105, portee = 59, pause = 2.28, sauts = 5, effet = "gel", couleur = "#ffe36b" },
	CristalCeleste = { genre = "chaine", pv = 860, degats = 148, portee = 63, pause = 2.16, sauts = 6, effet = "gel", couleur = "#ff9fe0" },
	Dionee = { genre = "croque", pv = 460, degats = 162, portee = 13, pause = 2.6 },
	DioneeVorace = { genre = "croque", pv = 680, degats = 386, portee = 15, pause = 2.4 },
	DioneeCornue = { genre = "croque", pv = 920, degats = 548, portee = 16, pause = 2.28 },
	DioneeDragon = { genre = "croque", pv = 1220, degats = 772, portee = 17, pause = 2.16 },
	MoulinPetales = { genre = "vent", pv = 340, degats = 13, portee = 31, pause = 3, recul = 14, couleur = "#ff9fe0" },
	MoulinTempete = { genre = "vent", pv = 480, degats = 36, portee = 38, pause = 2.8, recul = 22, couleur = "#ffd0f3" },
	MoulinPagode = { genre = "vent", pv = 650, degats = 51, portee = 40, pause = 2.66, recul = 26, couleur = "#f4f0fb" },
	MoulinTyphon = { genre = "vent", pv = 860, degats = 72, portee = 43, pause = 2.52, recul = 30, couleur = "#8fe6f5" },
	LotusSoigneur = { genre = "soin", pv = 280, degats = 26, portee = 54, pause = 4, couleur = "#ff9fe0" },
	LotusSacre = { genre = "soin", pv = 420, degats = 78, portee = 68, pause = 4, couleur = "#ffd84a" },
	LotusKoi = { genre = "soin", pv = 570, degats = 111, portee = 72, pause = 3.8, couleur = "#ffd84a" },
	LotusLune = { genre = "soin", pv = 760, degats = 156, portee = 76, pause = 3.6, couleur = "#ffd84a" },
	PommeDePin = { genre = "tir", pv = 320, degats = 15, portee = 54, pause = 2.4, vitesse = 130, couleur = "#8c4f2b" },
	PommeDeBraise = { genre = "tir", pv = 440, degats = 31, portee = 59, pause = 2.3, vitesse = 140, effet = "feu", couleur = "#ff7a2a" },
	PommeSamourai = { genre = "tir", pv = 590, degats = 44, portee = 63, pause = 2.18, vitesse = 140, effet = "feu", couleur = "#bac4e0" },
	PommeTonnerre = { genre = "tir", pv = 790, degats = 62, portee = 66, pause = 2.07, vitesse = 140, effet = "feu", couleur = "#ffe36b" },
} :: { [string]: Tourelle }

export type Piege = { degats: number, pause: number, usages: number, effet: string?, recul: number?, soin: number? }
E.pieges = {
	PicsBambou = { degats = 25, pause = 1.6, usages = 14 },
	PicsViolets = { degats = 43, pause = 1.5, usages = 20, effet = "poison" },
	MachoireVerte = { degats = 144, pause = 4, usages = 16 },
	MachoireViolette = { degats = 252, pause = 3.6, usages = 22 },
	Ronces = { degats = 9, pause = 1.2, usages = 55, effet = "gel" },
	RoncesRoses = { degats = 25, pause = 1.2, usages = 70, effet = "gel" },
	TroncBalancier = { degats = 47, pause = 3, usages = 12, recul = 10 },
	TroncBraise = { degats = 86, pause = 2.8, usages = 18, recul = 10, effet = "feu" },
	ChampignonRebond = { degats = 13, pause = 2.2, usages = 26, recul = 24 },
	RebondLunaire = { degats = 29, pause = 2, usages = 34, recul = 34 },
	FlaqueMiel = { degats = 4, pause = 1, usages = 70, effet = "gel" },
	FlaqueSeve = { degats = 5, pause = 1, usages = 85, effet = "gel", soin = 6 },
} :: { [string]: Piege }

-- Comment meurt un insecte selon ce qui le touche (animations Mort... faites dans Blender, assets/insectes/src/morts.py)
local MORTS = {
	EpeePetale = "Coupe", HachePierre = "Coupe", FauxMante = "Coupe", DagueDard = "Coupe", FouetLiane = "Coupe",
	PiochePierre = "Ecrase", MasseTronc = "Ecrase", BouclierScarabee = "Ecrase",
	LanceBambou = "Perce", ArcBranche = "Perce", ArbaleteBambou = "Perce", FrondeFourche = "Perce",
	SceptreFleur = "Explose", CanonGraines = "Explose", BombeLuciole = "Explose", EventailPetale = "Vent",
	Baliste = "Perce", CracheGraines = "Perce", PommeDePin = "Perce", TotemLucioles = "Explose", Ruche = "Poison",
	Catapulte = "Ecrase", MortierChampignon = "Explose", Tournesol = "Feu", CristalSakura = "Gel", Dionee = "Coupe", MoulinPetales = "Vent",
	PicsBambou = "Perce", MachoireVerte = "Coupe", Ronces = "Coupe", TroncBalancier = "Ecrase", ChampignonRebond = "Vent", FlaqueMiel = "Poison",
} :: { [string]: string }
local PAR_EFFET = { feu = "Feu", gel = "Gel", poison = "Poison" } :: { [string]: string }
-- `objet` : l'arme, la tourelle ou le piège ; une flèche empoisonnée ou enflammée tue par son effet
function E.mort(objet: string?, effet: string?): string
	local m = if objet then MORTS[objet] else nil
	local e = if effet then PAR_EFFET[effet] else nil
	if e and (not m or m == "Perce" or e == "Gel") then
		return e
	end
	return m or "Coupe"
end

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
	Fourmi = { pv = 47, degats = 13, allure = 15.1, butin = { { "carapace", 1, 0.5 } } },
	Chenille = { pv = 98, degats = 17, allure = 9.6, butin = { { "toile", 1, 0.25 }, { "feuille", 2, 0.6 } } },
	Coccinelle = { pv = 81, degats = 17, allure = 13.8, butin = { { "carapace", 1, 0.6 } } },
	Frelon = { pv = 55, degats = 18, allure = 19.2, chasse = 24, butin = { { "dard", 1, 0.6 }, { "aile", 1, 0.5 } } },
	Scarabee = { pv = 264, degats = 40, allure = 11, butin = { { "carapace", 2, 1 } } },
	Luciole = { pv = 51, degats = 94, allure = 15.1, explose = 12, butin = { { "lueur", 2, 0.9 }, { "aile", 1, 0.4 } } },
	Araignee = { pv = 132, degats = 26, allure = 17.9, chasse = 20, butin = { { "corde", 2, 0.7 }, { "carapace", 1, 0.4 } } },
	Moustique = { pv = 47, degats = 12, allure = 23.4, chasse = 45, butin = { { "aile", 1, 0.6 }, { "dard", 1, 0.3 } } },
	Sauterelle = { pv = 110, degats = 27, allure = 23.4, butin = { { "corde", 1, 0.5 }, { "carapace", 1, 0.5 } } },
	Mante = { pv = 212, degats = 30, allure = 17.9, chasse = 26, butin = { { "carapace", 1, 1 }, { "essence", 1, 0.2 } } },
	Libellule = { pv = 98, degats = 27, allure = 27.5, butin = { { "aile", 2, 0.8 } } },
	Scorpion = { pv = 298, degats = 34, allure = 13.8, chasse = 18, effet = "poison", butin = { { "dard", 2, 0.8 }, { "carapace", 1, 0.8 } } },
	Bombardier = { pv = 174, degats = 40, allure = 13.8, tir = 32, butin = { { "lueur", 1, 0.8 }, { "carapace", 1, 0.6 } } },
	Bousier = { pv = 408, degats = 64, allure = 13.8, butin = { { "carapace", 2, 1 }, { "pierre", 6, 0.8 } } },
	MillePattes = { pv = 438, degats = 44, allure = 19.2, butin = { { "carapace", 3, 1 }, { "corde", 2, 0.7 } } },
	-- difficulté normale
	Cloporte = { pv = 144, degats = 23, allure = 13.8, butin = { { "carapace", 1, 0.8 }, { "pierre", 2, 0.4 } } },
	PerceOreille = { pv = 106, degats = 29, allure = 17.9, chasse = 18, butin = { { "carapace", 1, 0.6 }, { "corde", 1, 0.4 } } },
	Cigale = { pv = 102, degats = 26, allure = 15.1, tir = 30, butin = { { "aile", 1, 0.8 }, { "lueur", 1, 0.4 } } },
	-- difficulté difficile
	Guepe = { pv = 106, degats = 31, allure = 23.4, chasse = 34, butin = { { "dard", 1, 0.8 }, { "aile", 1, 0.5 } } },
	Phasme = { pv = 280, degats = 39, allure = 16.5, butin = { { "bois", 4, 0.9 }, { "feuille", 3, 0.7 } } },
	Punaise = { pv = 178, degats = 29, allure = 15.1, chasse = 20, effet = "poison", butin = { { "carapace", 1, 0.8 }, { "toile", 1, 0.3 } } },
	Phalene = { pv = 2565, degats = 68, allure = 15.1, butin = { { "aile", 6, 1 }, { "essence", 3, 1 } } },
	Tisseuse = { pv = 4860, degats = 91, allure = 17.9, butin = { { "corde", 14, 1 }, { "essence", 4, 1 }, { "toile", 4, 1 } } },
	Shogun = { pv = 6750, degats = 92, allure = 17.9, butin = { { "carapace", 10, 1 }, { "essence", 5, 1 } } },
	Reine = { pv = 5670, degats = 68, allure = 16.5, butin = { { "dard", 12, 1 }, { "lueur", 8, 1 }, { "essence", 6, 1 } } },
	VerLotus = { pv = 9450, degats = 129, allure = 13.8, butin = { { "essence", 8, 1 }, { "feuille", 30, 1 } } },
	Colosse = { pv = 11475, degats = 145, allure = 12.4, butin = { { "carapace", 20, 1 }, { "essence", 12, 1 } } },
	Lucane = { pv = 13000, degats = 152, allure = 13.8, butin = { { "carapace", 20, 1 }, { "essence", 14, 1 } } },
	Ryu = { pv = 16500, degats = 164, allure = 15.1, butin = { { "aile", 20, 1 }, { "essence", 20, 1 } } },
} :: { [string]: Insecte }
E.ELITE = { pv = 2, degats = 1.4, allure = 1.1, butin = 2 } -- les variantes, par rapport à l'insecte de base
E.COUP_MAX = 55 -- un insecte ne peut pas enlever plus de vie que ça à un joueur en un seul coup
-- Les boss sous la moitié de leur vie. Pendant leur transformation, ils encaissent presque tout.
E.FURIE = { degats = 1.4, allure = 1.3, vitesse = 0.62, armure = 0.2 } -- vitesse : celle de l'animation

-- Chaque nuit : { modèle, nombre }. De nouvelles espèces ou variantes à chaque fois.
E.nuits = {
	{ terriers = 1, duree = 38, liste = { { "Fourmi", 21 }, { "Chenille", 7 } } },
	{ terriers = 2, duree = 52, liste = { { "Fourmi", 28 }, { "Coccinelle", 14 }, { "Frelon", 13 } } },
	{ terriers = 2, duree = 63, liste = { { "Fourmi", 23 }, { "Scarabee", 16 }, { "Luciole", 10 }, { "Frelon", 13 } } },
	{ terriers = 3, duree = 72, liste = { { "FourmiBraise", 13 }, { "Araignee", 13 }, { "Moustique", 11 }, { "Chenille", 11 }, { "Phalene", 1 } } },
	{ terriers = 3, duree = 75, liste = { { "Araignee", 15 }, { "Sauterelle", 15 }, { "CoccinelleDoree", 11 }, { "Luciole", 11 }, { "Tisseuse", 1 } } },
	{ terriers = 4, duree = 82, liste = { { "Mante", 15 }, { "Libellule", 13 }, { "ChenilleEpineuse", 13 }, { "ScarabeeCristal", 8 }, { "FrelonRoyal", 11 } } },
	{ terriers = 4, duree = 90, liste = { { "Scorpion", 11 }, { "Bombardier", 11 }, { "AraigneeVeuve", 11 }, { "MoustiqueToxique", 13 }, { "Shogun", 1 } } },
	{ terriers = 5, duree = 93, liste = { { "Bousier", 11 }, { "ManteOrchidee", 11 }, { "SauterelleCriquet", 13 }, { "LucioleToxique", 8 }, { "Frelon", 11 }, { "Reine", 1 } } },
	{ terriers = 6, duree = 98, liste = { { "MillePattes", 11 }, { "ScorpionJade", 11 }, { "LibelluleFeu", 15 }, { "BombardierAcide", 11 }, { "VerLotus", 1 } } },
	{ terriers = 6, duree = 112, liste = { { "MillePattesSpectral", 9 }, { "BousierMagma", 9 }, { "ManteOrchidee", 11 }, { "FourmiBraise", 28 }, { "PhaleneSang", 1 }, { "Colosse", 1 } } },
} :: { { terriers: number, duree: number, liste: { { any } } } }

------------------------------------------------------------ difficultés
-- On commence par la facile. Finir une difficulté débloque la suivante, avec de nouveaux insectes.
-- `force` : solidité ajoutée à chaque nuit ; `fort` : en plus, à partir de la onzième. Les noms sont dans MenusBlossom/Donnees.
export type Plan = { terriers: number, duree: number, liste: { { any } } }
export type Mode = { rang: number, nuits: number, plans: { Plan }, base: number, force: number, fort: number }
E.modes = {
	facile = { rang = 1, nuits = E.NUITS, plans = E.nuits, base = 0.95, force = 0.1, fort = 0 },
	normal = { rang = 2, nuits = 20, base = 1.1, force = 0.08, fort = 0.005, plans = {
		{ terriers = 1, duree = 38, liste = { { "Fourmi", 24 }, { "Chenille", 9 } } },
		{ terriers = 2, duree = 52, liste = { { "Cloporte", 10 }, { "Fourmi", 21 }, { "Frelon", 10 } } },
		{ terriers = 2, duree = 63, liste = { { "Cloporte", 14 }, { "Coccinelle", 16 }, { "Luciole", 10 }, { "Scarabee", 10 } } },
		{ terriers = 3, duree = 72, liste = { { "PerceOreille", 17 }, { "FourmiBraise", 15 }, { "Frelon", 17 }, { "Phalene", 1 } } },
		{ terriers = 3, duree = 75, liste = { { "PerceOreille", 20 }, { "Araignee", 20 }, { "Sauterelle", 17 }, { "CoccinelleDoree", 13 } } },
		{ terriers = 4, duree = 82, liste = { { "Cigale", 13 }, { "Mante", 17 }, { "Cloporte", 21 }, { "Moustique", 17 } } },
		{ terriers = 4, duree = 87, liste = { { "Cigale", 17 }, { "ScarabeeCristal", 11 }, { "Libellule", 17 }, { "ChenilleEpineuse", 13 }, { "Tisseuse", 1 } } },
		{ terriers = 4, duree = 90, liste = { { "Scorpion", 13 }, { "Bombardier", 13 }, { "PerceOreille", 25 }, { "FrelonRoyal", 13 } } },
		{ terriers = 5, duree = 93, liste = { { "CloporteObsidienne", 13 }, { "Bousier", 13 }, { "Cigale", 17 }, { "AraigneeVeuve", 13 } } },
		{ terriers = 5, duree = 99, liste = { { "ManteOrchidee", 13 }, { "MoustiqueToxique", 17 }, { "SauterelleCriquet", 17 }, { "Shogun", 1 } } },
		{ terriers = 5, duree = 96, liste = { { "CloporteObsidienne", 17 }, { "PerceOreille", 28 }, { "LucioleToxique", 13 }, { "Libellule", 20 } } },
		{ terriers = 5, duree = 99, liste = { { "PerceOreilleRoyal", 13 }, { "MillePattes", 11 }, { "Cigale", 21 }, { "FourmiBraise", 28 } } },
		{ terriers = 6, duree = 102, liste = { { "ScorpionJade", 8 }, { "BombardierAcide", 8 }, { "FrelonRoyal", 13 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 102, liste = { { "CigaleDoree", 13 }, { "CloporteObsidienne", 17 }, { "ManteOrchidee", 13 }, { "SauterelleCriquet", 17 } } },
		{ terriers = 6, duree = 105, liste = { { "PerceOreilleRoyal", 17 }, { "BousierMagma", 7 }, { "LibelluleFeu", 15 }, { "AraigneeVeuve", 17 } } },
		{ terriers = 6, duree = 108, liste = { { "MillePattes", 11 }, { "CigaleDoree", 13 }, { "MoustiqueToxique", 17 }, { "VerLotus", 1 } } },
		{ terriers = 6, duree = 108, liste = { { "MillePattesSpectral", 7 }, { "CloporteObsidienne", 17 }, { "ScorpionJade", 11 }, { "LucioleToxique", 13 } } },
		{ terriers = 6, duree = 111, liste = { { "BousierMagma", 8 }, { "PerceOreilleRoyal", 15 }, { "CigaleDoree", 13 }, { "PhaleneSang", 1 } } },
		{ terriers = 6, duree = 112, liste = { { "MillePattesSpectral", 8 }, { "ManteOrchidee", 17 }, { "BombardierAcide", 13 }, { "LibelluleFeu", 17 } } },
		{ terriers = 6, duree = 128, liste = { { "CloporteObsidienne", 17 }, { "PerceOreilleRoyal", 17 }, { "CigaleDoree", 13 }, { "Colosse", 1 }, { "Lucane", 1 } } },
	} },
	difficile = { rang = 3, nuits = 30, base = 1.2, force = 0.06, fort = 0, plans = {
		{ terriers = 2, duree = 42, liste = { { "Fourmi", 24 }, { "Cloporte", 9 } } },
		{ terriers = 2, duree = 54, liste = { { "Guepe", 9 }, { "Fourmi", 21 }, { "Chenille", 10 } } },
		{ terriers = 3, duree = 63, liste = { { "Guepe", 13 }, { "Cloporte", 16 }, { "PerceOreille", 13 } } },
		{ terriers = 3, duree = 72, liste = { { "Phasme", 11 }, { "Coccinelle", 21 }, { "Frelon", 20 }, { "Phalene", 1 } } },
		{ terriers = 3, duree = 75, liste = { { "Phasme", 13 }, { "Araignee", 21 }, { "Luciole", 17 }, { "PerceOreille", 20 } } },
		{ terriers = 4, duree = 81, liste = { { "Punaise", 17 }, { "Cigale", 17 }, { "Sauterelle", 21 }, { "Moustique", 20 } } },
		{ terriers = 4, duree = 87, liste = { { "Punaise", 20 }, { "Guepe", 21 }, { "ScarabeeCristal", 11 }, { "Tisseuse", 1 } } },
		{ terriers = 4, duree = 90, liste = { { "Mante", 21 }, { "Phasme", 17 }, { "Cigale", 20 }, { "FourmiBraise", 21 } } },
		{ terriers = 5, duree = 93, liste = { { "Scorpion", 17 }, { "Guepe", 25 }, { "CloporteObsidienne", 13 }, { "Moustique", 21 } } },
		{ terriers = 5, duree = 99, liste = { { "Punaise", 25 }, { "Bombardier", 17 }, { "Libellule", 21 }, { "Shogun", 1 } } },
		{ terriers = 5, duree = 99, liste = { { "GuepeRonin", 13 }, { "PerceOreilleRoyal", 13 }, { "ChenilleEpineuse", 21 }, { "Cigale", 21 } } },
		{ terriers = 5, duree = 99, liste = { { "Bousier", 17 }, { "Phasme", 21 }, { "AraigneeVeuve", 20 }, { "LucioleToxique", 13 } } },
		{ terriers = 6, duree = 102, liste = { { "GuepeRonin", 11 }, { "ManteOrchidee", 11 }, { "Punaise", 20 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 102, liste = { { "PhasmeFantome", 11 }, { "CigaleDoree", 15 }, { "SauterelleCriquet", 20 }, { "CoccinelleDoree", 20 } } },
		{ terriers = 6, duree = 105, liste = { { "MillePattes", 15 }, { "PhasmeFantome", 13 }, { "MoustiqueToxique", 21 }, { "FrelonRoyal", 20 } } },
		{ terriers = 6, duree = 108, liste = { { "PunaiseVenin", 13 }, { "CloporteObsidienne", 17 }, { "LibelluleFeu", 15 }, { "VerLotus", 1 } } },
		{ terriers = 6, duree = 108, liste = { { "PunaiseVenin", 15 }, { "GuepeRonin", 17 }, { "ScorpionJade", 13 }, { "BombardierAcide", 13 } } },
		{ terriers = 6, duree = 111, liste = { { "BousierMagma", 8 }, { "PhasmeFantome", 11 }, { "PerceOreilleRoyal", 17 }, { "CigaleDoree", 15 } } },
		{ terriers = 6, duree = 114, liste = { { "MillePattesSpectral", 8 }, { "GuepeRonin", 20 }, { "PunaiseVenin", 15 }, { "PhaleneSang", 1 } } },
		{ terriers = 6, duree = 117, liste = { { "ManteOrchidee", 20 }, { "PhasmeFantome", 15 }, { "LucioleToxique", 17 }, { "Colosse", 1 } } },
		{ terriers = 6, duree = 114, liste = { { "PunaiseVenin", 20 }, { "Guepe", 29 }, { "CloporteObsidienne", 21 }, { "LibelluleFeu", 20 } } },
		{ terriers = 6, duree = 120, liste = { { "GuepeRonin", 20 }, { "BousierMagma", 11 }, { "CigaleDoree", 20 }, { "Lucane", 1 } } },
		{ terriers = 6, duree = 117, liste = { { "PhasmeFantome", 17 }, { "ScorpionJade", 17 }, { "SauterelleCriquet", 24 }, { "MoustiqueToxique", 21 } } },
		{ terriers = 6, duree = 117, liste = { { "MillePattesSpectral", 11 }, { "PunaiseVenin", 17 }, { "GuepeRonin", 17 }, { "BombardierAcide", 13 } } },
		{ terriers = 6, duree = 126, liste = { { "PerceOreilleRoyal", 21 }, { "AraigneeVeuve", 21 }, { "Shogun", 1 }, { "Reine", 1 } } },
		{ terriers = 6, duree = 120, liste = { { "CigaleDoree", 21 }, { "PhasmeFantome", 17 }, { "BousierMagma", 11 }, { "LucioleToxique", 17 } } },
		{ terriers = 6, duree = 120, liste = { { "GuepeRonin", 24 }, { "PunaiseVenin", 20 }, { "ManteOrchidee", 20 }, { "FrelonRoyal", 20 } } },
		{ terriers = 6, duree = 132, liste = { { "CloporteObsidienne", 21 }, { "LibelluleFeu", 20 }, { "VerLotus", 1 }, { "Colosse", 1 } } },
		{ terriers = 6, duree = 126, liste = { { "PhasmeFantome", 13 }, { "MillePattesSpectral", 8 }, { "PunaiseVenin", 15 }, { "ScorpionJade", 13 } } },
		{ terriers = 6, duree = 142, liste = { { "GuepeRonin", 21 }, { "PunaiseVenin", 17 }, { "PhasmeFantome", 15 }, { "Lucane", 1 }, { "Ryu", 1 } } },
	} },
	-- ouvert à tous : après la dixième nuit, les nuits 6 à 10 reviennent, toujours plus dures
	sansFin = { rang = 1, nuits = math.huge, plans = E.nuits, base = 0.95, force = 0.1, fort = 0 },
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

E.MAX_INSECTES = 55 -- vivants en même temps ; les autres attendent dans les terriers

return E
