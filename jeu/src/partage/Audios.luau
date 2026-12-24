--!strict
-- Tous les sons du jeu. Pour changer un son, remplace son identifiant ici.
--   { identifiant, volume, départ en secondes (pour sauter un silence au début), silence à la fin }
-- Une ligne vide ("") est silencieuse. Ce sont des audios gratuits de la boutique Roblox.
export type Audio = { any }

return {
	-- APM Music
	musiques = {
		lobby = { "rbxassetid://1845945167", 0.5, 0.5, 3.8 }, -- Kyoto Sanzen In
		jour = { "rbxassetid://1838864485", 0.5, 0.6, 4.6 }, -- Motoi
		nuit = { "rbxassetid://9046674761", 0.55, 1.1, 4.3 }, -- Taiko Thunderstorm, Underscore
		boss = { "rbxassetid://9038214603", 0.45, 0.3, 9.1 }, -- Gekido
		victoire = { "rbxassetid://1848140427", 0.6, 0.3 }, -- The Victory
		defaite = { "rbxassetid://1848015457", 0.7, 0.3 }, -- Accepting Defeat
	},
	-- Pro Sound Effects ; les oiseaux et les grillons sont enregistrés très bas, d'où leur volume
	ambiances = {
		jour_oiseaux = { "rbxassetid://9116971175", 2.5 },
		nuit_grillons = { "rbxassetid://9117114470", 3 },
		cascade = { "rbxassetid://9120550276", 0.6 },
		vent_mort = { "rbxassetid://9114625552", 0.4 },
		bourdonnement = { "rbxassetid://9112882157", 1.2 },
		feuillage = { "", 1 },
		grouillement = { "", 1 },
	},
	bruitages = {},
} :: { [string]: { [string]: Audio } }
