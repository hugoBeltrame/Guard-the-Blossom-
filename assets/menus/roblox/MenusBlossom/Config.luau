--!strict
-- Les réglages que tu peux changer sans toucher au reste.
return {
	-- true : les menus tournent tout seuls avec de fausses données, pour les essayer dans Studio.
	-- false : ils attendent les vraies données du jeu, envoyées avec le module Api.
	demo = false,

	-- Vide : les dessins sont fabriqués par le jeu (EditableImage), il n'y a rien à envoyer.
	-- Sinon : les identifiants de atlas_1.png et atlas_2.png une fois envoyés sur Roblox,
	-- par exemple { "rbxassetid://123", "rbxassetid://456" }.
	atlas = {} :: { string },

	-- Sons : mets un identifiant "rbxassetid://..." pour activer un son. Vide = silencieux.
	sons = {
		survol = "",
		clic = "",
		ouvrir = "",
		fabriquer = "",
		nuit = "",
		victoire = "",
		defaite = "",
	} :: { [string]: string },

	touches = {
		sac = Enum.KeyCode.E,
		lieu = Enum.KeyCode.F, -- la table ou le trou, selon ce qui est le plus près
		construction = Enum.KeyCode.B,
		boutique = Enum.KeyCode.U, -- améliorations permanentes
		pause = Enum.KeyCode.P,
		tourner = Enum.KeyCode.R,
		ameliorer = Enum.KeyCode.V, -- dans le mode construction
		nuit = Enum.KeyCode.N, -- passe le jour
	} :: { [string]: Enum.KeyCode },

	joueursMin = 1,
	joueursMax = 6,
	vaguesPourGagner = 10,
}
