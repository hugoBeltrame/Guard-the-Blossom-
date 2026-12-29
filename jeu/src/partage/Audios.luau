--!strict
-- Tous les sons du jeu. Pour changer un son, remplace son identifiant ici.
--   { identifiant, volume, départ en secondes (pour sauter un silence au début), silence à la fin, durée maximale, vitesse }
-- Une ligne vide ("") est silencieuse. Ce sont des audios gratuits de la boutique Roblox.
export type Audio = { any }

return {
	-- APM Music. Plusieurs morceaux sous un même nom : ils se suivent, pour ne pas toujours entendre le même.
	musiques = {
		lobby = { { "rbxassetid://1845945167", 0.9, 0.5, 3.8 } }, -- Kyoto Sanzen In
		jour = {
			{ "rbxassetid://1838864485", 1.1, 0.6, 4.6 }, -- Motoi
			{ "rbxassetid://1838864483", 1.1, 0.6, 6.5 }, -- Sensei
			{ "rbxassetid://1838864418", 1.4, 0.2, 5.4 }, -- Fushigi
		},
		nuit = {
			-- de la même série que la musique du dernier boss
			{ "rbxassetid://1837768398", 0.9, 0, 0.8 }, -- Castle Level
			{ "rbxassetid://1843006318", 1, 0, 7.6 }, -- Night Ninja
			{ "rbxassetid://1837779395", 0.55, 0.3, 2 }, -- Stealth Warrior
		},
		-- la musique suit le boss vivant ; le dernier gardien a la sienne
		boss = {
			{ "rbxassetid://1837768494", 0.95, 0, 1.8 }, -- Battle Hero
			{ "rbxassetid://1837301451", 0.7, 0, 3 }, -- Epic Battle Simulator
			{ "rbxassetid://1847644836", 0.75, 0.2, 2.1 }, -- Ninja Fighter
		},
		bossFinal = { { "rbxassetid://1837768323", 1, 0.1, 2.2 } }, -- Final Boss
		victoire = { { "rbxassetid://1848140427", 1, 0.3 } }, -- The Victory
		defaite = { { "rbxassetid://1848015457", 1.2, 0.3 } }, -- Accepting Defeat
	} :: { [string]: { Audio } },
	-- Pro Sound Effects ; les oiseaux et les grillons sont enregistrés très bas, d'où leur volume
	ambiances = {
		jour_oiseaux = { "rbxassetid://9116971175", 6 },
		nuit_grillons = { "rbxassetid://9117114470", 4 },
		cascade = { "rbxassetid://9120550276", 0.8 },
		pluie = { "rbxassetid://9120550276", 0.6 }, -- la cascade, de plus loin
		vent_mort = { "rbxassetid://9114625552", 0.4 },
		bourdonnement = { "rbxassetid://9112882157", 1.6 },
		grouillement = { "rbxassetid://9113983657", 0.35, 0.49 },
	} :: { [string]: Audio },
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
		annonce_marchand = { "rbxassetid://9125597663", 1.5, 0.23, 0, 4, 1.15 },
		annonce_tuto = { "rbxassetid://1848140427", 0.9, 0.3, 0, 6 }, -- le début de la musique de victoire
		victoire_courte = { "rbxassetid://9125597663", 1.5, 0.23, 0, 2, 1.3 },
		vente = { "rbxassetid://9126073011", 2.6, 0.3 },
		compte = { "rbxassetid://9120917604", 1.25 },
		depart = { "rbxassetid://9114630421", 1.22 },
		feuillage = { "rbxassetid://9116258312", 0.24, 0.96 },
		boss_phase = { "rbxassetid://9120704346", 1.2, 0.11 },
		annonce_boss = { "rbxassetid://1842312832", 0.9, 0.04 },
		poser_pierre = { "rbxassetid://9125881620", 0.7, 0.92 },
		supprimer = { "rbxassetid://9120804993", 1.4, 0.13, 0, 2, 1.25 },
		-- le cri de chaque insecte : à son arrivée, et de temps en temps quand il est tout près
		cri_Fourmi = { "rbxassetid://9119531622", 7.3, 0.17, 0, 1.5 },
		cri_Chenille = { "rbxassetid://9119228445", 0.29, 0.06, 0, 1.5 },
		cri_Coccinelle = { "rbxassetid://9113979716", 6.1, 0.06, 0, 1.5 },
		cri_Luciole = { "rbxassetid://9113979716", 6.1, 0.06, 0, 1.5, 1.35 },
		cri_Frelon = { "rbxassetid://9113414621", 1.24, 0.21, 0, 1.6 },
		cri_Scarabee = { "rbxassetid://9114574288", 0.48, 0.26, 0, 2 },
		cri_Araignee = { "rbxassetid://9125475729", 2.7, 0.06, 0, 1.6 },
		cri_Moustique = { "rbxassetid://9113414362", 2.2, 0.19, 0, 1.3, 1.35 },
		cri_Sauterelle = { "rbxassetid://9114282698", 0.76, 0.26, 0, 1.6 },
		cri_Mante = { "rbxassetid://9113991080", 0.94, 0.04, 0, 1.6 },
		cri_Libellule = { "rbxassetid://9113414621", 1.24, 0.21, 0, 1.2, 1.5 },
		cri_Scorpion = { "rbxassetid://9125475724", 2.8, 0.06, 0, 1.8 },
		cri_Bombardier = { "rbxassetid://9114574427", 0.43, 0.3, 0, 2 },
		cri_Bousier = { "rbxassetid://9114574638", 0.5, 0.28, 0, 2.2, 0.9 },
		cri_MillePattes = { "rbxassetid://9125475729", 3, 0.06, 0, 2.2, 0.7 },
		cri_Phalene = { "rbxassetid://9125474863", 0.85, 0.43, 0, 5 },
		cri_Tisseuse = { "rbxassetid://9125478014", 2.5, 0.11, 0, 5 },
		cri_Shogun = { "rbxassetid://9125475148", 1.85, 0.04, 0, 5 },
		cri_Reine = { "rbxassetid://9113414508", 8.6, 0.09, 0, 4 },
		cri_VerLotus = { "rbxassetid://9113987603", 1.47, 0.6, 0, 5.5 },
		cri_Colosse = { "rbxassetid://9113980512", 2.2, 0.04, 0, 5.4 },
		cri_Cloporte = { "rbxassetid://9114574638", 0.5, 0.28, 0, 1.8, 1.2 },
		cri_PerceOreille = { "rbxassetid://9114574288", 0.48, 0.26, 0, 1.6, 1.3 },
		cri_Cigale = { "rbxassetid://9114282698", 0.9, 0.26, 0, 2.2, 1.25 },
		cri_Guepe = { "rbxassetid://9113414621", 1.24, 0.21, 0, 1.4, 1.2 },
		cri_Phasme = { "rbxassetid://9125475724", 2.8, 0.06, 0, 2, 0.75 },
		cri_Punaise = { "rbxassetid://9114574427", 0.43, 0.3, 0, 1.8, 0.8 },
		cri_Lucane = { "rbxassetid://9113980512", 2.2, 0.04, 0, 5, 1.15 },
		cri_Ryu = { "rbxassetid://9125474863", 0.95, 0.43, 0, 5, 0.8 },
		-- leurs attaques
		attaque_petit = { "rbxassetid://9114574294", 0.7, 0.23, 0, 1.5, 1.3 },
		attaque_gros = { "rbxassetid://9114574214", 0.75, 0.28, 0, 2, 0.85 },
		attaque_tir = { "rbxassetid://9113892365", 3, 0.02, 0, 1.5 },
		-- chaque tourelle a son bruit de tir (le nom du modèle, ou celui de sa première version)
		tour_Baliste = { "rbxassetid://9114001369", 1.16, 0.04, 0, 2 },
		tour_Catapulte = { "rbxassetid://17283613561", 0.61, 0.04, 0, 2.2 },
		tour_MortierChampignon = { "rbxassetid://9117848644", 0.65, 0.15, 0, 2, 0.7 },
		tour_CracheGraines = { "rbxassetid://9114810804", 2.3, 0.09, 0, 1.2 },
		tour_PommeDePin = { "rbxassetid://9113892365", 4.4, 0.02, 0, 1.2, 0.9 },
		tour_TotemLucioles = { "rbxassetid://9116395089", 9, 0.06, 0, 1.5 },
		tour_Ruche = { "rbxassetid://9113414329", 2.8, 0.28, 0, 1.4 },
		tour_CristalSakura = { "rbxassetid://9114277402", 1.55, 0.15, 0, 2 },
		tour_CristalGivre = { "rbxassetid://9114858583", 0.5, 0.11, 0, 1.4 },
		tour_Dionee = { "rbxassetid://9114574156", 1.27, 0.19, 0, 2 },
		-- et chaque piège le sien
		piege_MachoireVerte = { "rbxassetid://9119056442", 0.78, 0.02, 0, 2 },
		piege_TroncBalancier = { "rbxassetid://9120829478", 0.94, 0.06, 0, 1.8 },
		piege_ChampignonRebond = { "rbxassetid://9117848644", 0.68, 0.15, 0, 1.5, 1.15 },
		piege_FlaqueMiel = { "rbxassetid://9119473155", 1, 0.28, 0, 1.5 },
		piege_Ronces = { "rbxassetid://9114518245", 1.3, 0.2, 0, 1.5 },
	} :: { [string]: Audio },
}
