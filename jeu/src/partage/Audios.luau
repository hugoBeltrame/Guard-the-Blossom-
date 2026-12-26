--!strict
-- Tous les sons du jeu. Pour changer un son, remplace son identifiant ici.
--   { identifiant, volume, départ en secondes (pour sauter un silence au début), silence à la fin }
-- Une ligne vide ("") est silencieuse. Ce sont des audios gratuits de la boutique Roblox.
export type Audio = { any }

return {
	-- APM Music
	musiques = {
		lobby = { "rbxassetid://1845945167", 0.75, 0.5, 3.8 }, -- Kyoto Sanzen In
		jour = { "rbxassetid://1838864485", 0.5, 0.6, 4.6 }, -- Motoi
		nuit = { "rbxassetid://9046674761", 0.38, 1.1, 4.3 }, -- Taiko Thunderstorm, Underscore
		boss = { "rbxassetid://9038214603", 0.36, 0.3, 9.1 }, -- Gekido
		victoire = { "rbxassetid://1848140427", 0.5, 0.3 }, -- The Victory
		defaite = { "rbxassetid://1848015457", 0.7, 0.3 }, -- Accepting Defeat
	},
	-- Pro Sound Effects ; les oiseaux et les grillons sont enregistrés très bas, d'où leur volume
	ambiances = {
		jour_oiseaux = { "rbxassetid://9116971175", 6 },
		nuit_grillons = { "rbxassetid://9117114470", 4 },
		cascade = { "rbxassetid://9120550276", 0.8 },
		pluie = { "rbxassetid://9120550276", 0.6 }, -- la cascade, de plus loin
		vent_mort = { "rbxassetid://9114625552", 0.4 },
		bourdonnement = { "rbxassetid://9112882157", 1.6 },
		grouillement = { "rbxassetid://9113983657", 0.35, 0.49 },
	},
	-- Pro Sound Effects aussi. Les enregistrements ont des niveaux très différents :
	-- chaque volume ramène le sien à la force voulue (un survol tout bas, un cri de boss très fort)
	bruitages = {
		bois = { "rbxassetid://9120808574", 0.87 },
		pierre = { "rbxassetid://9125869797", 2 },
		feuille = { "rbxassetid://9114518245", 0.84, 0.2 },
		corde = { "rbxassetid://9118718610", 3.3 },
		arbre_tombe = { "rbxassetid://9120258937", 1.22, 0.5 },
		roche_brisee = { "rbxassetid://9125869159", 4 },
		ramasser = { "rbxassetid://9126073026", 1.3, 0.13 },
		lame = { "rbxassetid://9119749145", 0.45 },
		lourd = { "rbxassetid://9120728815", 0.73, 0.11 },
		lance = { "rbxassetid://9125495506", 2.99 },
		fouet = { "rbxassetid://9113611449", 2.11 },
		arc = { "rbxassetid://9113166206", 3.48, 0.9 },
		arbalete = { "rbxassetid://9114004212", 1.8, 0.35 },
		fronde = { "rbxassetid://9119215650", 1.88, 0.28 },
		canon = { "rbxassetid://9114361853", 2.6 },
		sort = { "rbxassetid://9125648149", 1.58 },
		bombe_jet = { "rbxassetid://9120728883", 0.64, 0.11 },
		bouclier = { "rbxassetid://9119072674", 0.76 },
		eventail = { "rbxassetid://9113840464", 3.27, 0.3 },
		souffle = { "rbxassetid://9113840464", 1.6, 0.3 }, -- les tourelles à vent et à pollen
		insecte_touche = { "rbxassetid://9119559518", 1.6, 0.14 },
		insecte_mort = { "rbxassetid://9119560180", 2.65 },
		insecte_sort = { "rbxassetid://9118675389", 3, 0.6 },
		boss_cri = { "rbxassetid://9113980319", 3.42 },
		boss_rage = { "rbxassetid://9113980507", 1.68, 0.17 },
		arbre_touche = { "rbxassetid://9113225979", 0.77 },
		joueur_touche = { "rbxassetid://9117969687", 0.3 },
		bloque = { "rbxassetid://9119072660", 0.58 },
		explosion = { "rbxassetid://9114362114", 2.2 },
		explosion_feu = { "rbxassetid://9114446852", 2.04 },
		onde = { "rbxassetid://9125402735", 1.24 },
		rayon = { "rbxassetid://9114277757", 3.65 },
		soin = { "rbxassetid://9126073318", 1.3, 0.11 },
		gel = { "rbxassetid://9125611419", 0.35, 0.28 },
		poser = { "rbxassetid://9120888980", 0.57 },
		casse_bois = { "rbxassetid://9120804993", 1.81, 0.13 },
		casse_pierre = { "rbxassetid://9118586709", 2.27, 0.39 },
		porte_ouvre = { "rbxassetid://9120839581", 6, 0.46 },
		porte_ferme = { "rbxassetid://9120848691", 1.21, 0.16 },
		piege = { "rbxassetid://9125626478", 3.31, 0.11 },
		tourelle_tir = { "rbxassetid://9120972321", 1.4 },
		survol = { "rbxassetid://9120917861", 0.76 },
		clic = { "rbxassetid://9119717523", 1.3 },
		ouvrir = { "rbxassetid://9118835420", 5.5, 0.18 },
		fermer = { "rbxassetid://9118835637", 2.16 },
		fabriquer = { "rbxassetid://9126073011", 3.37, 0.3 },
		jeter = { "rbxassetid://9117940443", 3.8 },
		impossible = { "rbxassetid://9120917978", 1.68 },
		annonce_jour = { "rbxassetid://9125597663", 1.66, 0.23 },
		annonce_nuit = { "rbxassetid://9114630316", 1.89 },
		compte = { "rbxassetid://9120917604", 1.25 },
		depart = { "rbxassetid://9114630421", 1.22 },
		feuillage = { "rbxassetid://9116258312", 0.24, 0.96 },
	},
} :: { [string]: { [string]: Audio } }
