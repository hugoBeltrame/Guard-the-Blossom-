--!strict
-- Tous les sons du jeu. Pour changer un son, remplace son identifiant ici.
--   { identifiant, volume (0 à 1), départ en secondes (pour sauter un silence au début) }
-- Une ligne vide ("") est silencieuse. Ce sont des audios gratuits de la boutique Roblox.
export type Audio = { any }

return {
	musiques = {},
	ambiances = {},
	bruitages = {},
} :: { [string]: { [string]: Audio } }
