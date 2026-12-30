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
		supprimer = Enum.KeyCode.X, -- dans le mode construction
		nuit = Enum.KeyCode.N, -- passe le jour
		temps = Enum.KeyCode.H, -- cadeaux de temps de jeu
	} :: { [string]: Enum.KeyCode },

	-- dans le lobby, une touche par bouton
	touchesLobby = {
		cadeau = Enum.KeyCode.C,
		styles = Enum.KeyCode.B, -- la boutique
		boutique = Enum.KeyCode.U,
		carnet = Enum.KeyCode.N, -- pas I : Roblox s'en sert pour le zoom
		echange = Enum.KeyCode.G,
		inventaire = Enum.KeyCode.E,
		passe = Enum.KeyCode.P,
		atelier = Enum.KeyCode.J, -- l'arsenal
	} :: { [string]: Enum.KeyCode },

	-- À la manette. Le coup part avec la gâchette droite (RT), RB et LB changent d'outil ou de pièce.
	manette = {
		sac = Enum.KeyCode.DPadUp,
		lieu = Enum.KeyCode.ButtonX,
		construction = Enum.KeyCode.ButtonY,
		boutique = Enum.KeyCode.DPadLeft,
		pause = Enum.KeyCode.DPadRight,
		nuit = Enum.KeyCode.DPadDown,
		-- dans le lobby
		carnet = Enum.KeyCode.DPadRight,
		styles = Enum.KeyCode.DPadUp,
		cadeau = Enum.KeyCode.DPadDown,
		echange = Enum.KeyCode.ButtonX,
		inventaire = Enum.KeyCode.ButtonY,
		passe = Enum.KeyCode.ButtonR1,
		atelier = Enum.KeyCode.ButtonL1,
		fermer = Enum.KeyCode.ButtonB,
		valider = Enum.KeyCode.ButtonA,
		frapper = Enum.KeyCode.ButtonR2,
		suivant = Enum.KeyCode.ButtonR1,
		precedent = Enum.KeyCode.ButtonL1,
		-- dans le mode construction
		tourner = Enum.KeyCode.ButtonX,
		ameliorer = Enum.KeyCode.DPadUp,
		supprimer = Enum.KeyCode.DPadDown,
		familleSuivante = Enum.KeyCode.DPadRight,
		famillePrecedente = Enum.KeyCode.DPadLeft,
	} :: { [string]: Enum.KeyCode },

	joueursMin = 1,
	joueursMax = 6,
	vaguesPourGagner = 10,
}
