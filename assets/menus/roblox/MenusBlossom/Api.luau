--!strict
--[[
Le seul module dont le reste du jeu a besoin.

	local Api = require(game.Players.LocalPlayer.PlayerScripts.MenusBlossom.Api)

	Api.ouvrir("groupe")            -- quand le joueur entre dans la zone du lobby
	Api.fermer()                    -- quand il en sort
	Api.partie()                    -- affiche l'écran de jeu
	Api.changer("vie", 0.8)         -- vie du sakura, de 0 à 1 (voir Etat pour toute la liste)
	Api.annoncer("nuit", 3)         -- "jour" et "nuit" avec un numéro, "boss" et "phase" avec le nom du modèle, "marchand"
	Api.fin(true)                   -- victoire (true) ou défaite (false)

	Api.actions.Fabriquer:quand(function(id) ... end)   -- ce que le joueur demande

Les menus demandent, le serveur décide : vérifie toujours les coûts côté serveur.
]]
local Etat = require(script.Parent.Etat)
local Signal = require(script.Parent.Signal)

local Api = {}

Api.changer = Etat.changer
Api.etat = Etat.v

Api.actions = {
	CreerGroupe = Signal.nouveau(), -- (nombre de joueurs, amis seulement, difficulté)
	Acheter = Signal.nouveau(), -- (amélioration)
	Style = Signal.nouveau(), -- (style) : achète, enfile ou enlève
	OuvrirBox = Signal.nouveau(), -- (box) : payée en pièces
	AcheterRobux = Signal.nouveau(), -- (produit) : une box ou "Respawn"
	Skin = Signal.nouveau(), -- (thème, arme) : le met ou l'enlève
	PrendreCadeau = Signal.nouveau(),
	PrendreTemps = Signal.nouveau(), -- le prochain cadeau de temps de jeu
	PrendrePasse = Signal.nouveau(), -- (niveau, ligne de la passe ?)
	Recycler = Signal.nouveau(), -- (objet, combien) : contre des pièces
	QuitterGroupe = Signal.nouveau(),
	LancerPartie = Signal.nouveau(),
	ChoisirCase = Signal.nouveau(), -- (numéro)
	Fabriquer = Signal.nouveau(), -- (identifiant)
	Jeter = Signal.nouveau(), -- (identifiant, nombre)
	ToutJeter = Signal.nouveau(),
	Lacher = Signal.nouveau(), -- (identifiant, nombre) : pose par terre ce qui est dans le sac
	ChoisirPiece = Signal.nouveau(), -- (identifiant)
	Tourner = Signal.nouveau(),
	Echanger = Signal.nouveau(), -- (numéro de l'offre du marchand)
	Troc = Signal.nouveau(), -- ("inviter", joueur), ("accepter"), ("annuler"), ("objet", identifiant, oui), ("pieces", nombre) ou ("pret", oui)
	PasserJour = Signal.nouveau(),
	PasserEtape = Signal.nouveau(), -- (numéro de l'étape du tuto à sauter)
	FaireTuto = Signal.nouveau(),
	QuitterConstruction = Signal.nouveau(),
	Rejouer = Signal.nouveau(),
	RetourLobby = Signal.nouveau(),
	Reglage = Signal.nouveau(), -- (nom, valeur)
}

-- Remplies par le script principal
Api.ouvrir = function(_nom: string, _arg: any?) end
Api.fermer = function() end
Api.titre = function() end
Api.partie = function() end
Api.attente = function(_phrase: string) end -- écran « la partie se prépare »
Api.lobby = function() end
Api.fin = function(_gagne: boolean) end
Api.annoncer = function(_genre: string, _n: any, _special: string?, _vedette: string?) end
Api.cadeau = function(_jour: number, _pieces: number) end -- le cadeau du jour est donné
Api.box = function(_box: string, _theme: string, _arme: string?, _double: number?) end -- une box s'ouvre ; sans arme, elle donne un compagnon ; double : pièces reçues à la place
Api.gain = function(_id: string, _n: number) end
Api.decouverte = function(_id: string, _pieces: number) end
Api.mort = function(_secondes: number?) end -- on est tombé : décompte avant le retour ; nil quand on revient
Api.releve = function(_par: string?, _k: number) end -- un coéquipier nous relève, de 0 à 1
Api.base = function(): string? return nil end -- écran du dessous : "titre", "jeu", "fin", ou nil dans le lobby
Api.calque = function(): string? return nil end -- panneau ouvert par-dessus, ou nil
Api.pret = false -- vrai quand les fonctions ci-dessus marchent

-- À remplacer par le jeu : le gros bouton « frapper » du téléphone est tenu (true) ou lâché (false)
Api.maintenir = function(_oui: boolean) end
-- À remplacer par le jeu : le bouton de saut, quand la barre de construction cache celui de Roblox
Api.sauter = function() end
-- À remplacer par le jeu : pose ou améliore, comme un clic en mode construction
Api.construire = function() end
-- À remplacer par le jeu : appelé quand on veut ouvrir la table ou le trou, loin des deux
Api.troploin = function() end
-- À remplacer par le jeu : montre un modèle 3D dans un cadre (voir client/Vitrine)
Api.modele3d = function(_cadre: GuiObject, _id: string, _options: any?): { jouer: (string, string?) -> (), tourner: (number?) -> () }
	return { jouer = function() end, tourner = function() end }
end
-- À remplacer par le jeu : la vie, la force et la vitesse d'un insecte, de 0 à 1
Api.insecte = function(_id: string): { [string]: number }
	return { vie = 0.4, degats = 0.3, allure = 0.6 }
end
-- À remplacer par le jeu : les chiffres d'une arme, d'une tourelle, d'un piège ou d'un mur (voir client/Fiches)
Api.arsenal = function(id: string): any
	local M = script.Parent
	for _, f in (require(M.Donnees) :: any).familles do
		for _, r in f.liste do
			if r.id == id then
				return if f.id == "materiaux" then { genre = "materiau", mots = {}, stats = {} }
					else { genre = ({ armes = "melee", tourelles = "sol", pieges = "piege", murs = "mur" } :: any)[f.id], mots = { { "POISON", "#4a8a2a" } }, court = "42", stats = {
						{ nom = "DÉGÂTS", texte = "42", part = 0.7, couleur = "#ff6a7a" }, { nom = "VITESSE", texte = "1,8/s", part = 0.9, couleur = "#ffc53a" },
						{ nom = "PORTÉE", texte = "12", part = 0.3, couleur = "#6ad0ff" }, { nom = "TOUCHE", texte = "4", part = 0.5, couleur = "#8fdc5a" },
					} }
			end
		end
	end
	return { genre = "materiau", mots = {}, stats = {} }
end
-- À remplacer par le jeu : dit si un panneau peut s'ouvrir maintenant
Api.peutOuvrir = function(_nom: string): boolean return true end

return Api
