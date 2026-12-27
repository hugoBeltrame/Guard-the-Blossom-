--!strict
-- La boutique : compagnons, titres et fleurs à montrer aux autres. Les skins d'armes et les box sont dans Skins.
-- Et les cadeaux du jour. Le serveur et les menus lisent la même liste.
local S = {}

export type Style = {
	id: string,
	famille: string, -- "compagnon", "titre" ou "fleur"
	nom: string,
	texte: string,
	prix: number?, -- nil : il sort d'une box
	tons: { string }, -- du plus foncé au plus clair ; pour un titre, la couleur du texte
	brille: boolean?,
	-- pour un compagnon : sa rareté, la distance où il va chercher le butin, les dégâts de sa griffe et les secondes entre deux coups
	modele: string?, rang: number?, flair: number?, griffe: number?, pause: number?,
}

S.familles = {
	{ id = "compagnon", nom = "ANIMAUX" },
	{ id = "titre", nom = "TITRES" },
	{ id = "fleur", nom = "FLEURS" },
}

S.liste = {
	{ id = "comp_Lapin", famille = "compagnon", nom = "Lapin", texte = "Il ne tient pas en place", tons = {}, modele = "Lapin", rang = 1, flair = 22, griffe = 12, pause = 2.5 },
	{ id = "comp_Grenouille", famille = "compagnon", nom = "Grenouille", texte = "Un nénuphar sur la tête", tons = {}, modele = "Grenouille", rang = 1, flair = 22, griffe = 12, pause = 2.5 },
	{ id = "comp_Herisson", famille = "compagnon", nom = "Hérisson", texte = "Un champignon a poussé dessus", tons = {}, modele = "Herisson", rang = 1, flair = 22, griffe = 12, pause = 2.5 },
	{ id = "comp_Renard", famille = "compagnon", nom = "Renard", texte = "Rusé, avec son foulard rouge", tons = {}, modele = "Renard", rang = 2, flair = 28, griffe = 20, pause = 2.2 },
	{ id = "comp_Ecureuil", famille = "compagnon", nom = "Écureuil", texte = "Il garde sa noisette", tons = {}, modele = "Ecureuil", rang = 2, flair = 28, griffe = 20, pause = 2.2 },
	{ id = "comp_PandaRoux", famille = "compagnon", nom = "Panda roux", texte = "Voyageur au grand chapeau", tons = {}, modele = "PandaRoux", rang = 3, flair = 36, griffe = 30, pause = 2 },
	{ id = "comp_Chouette", famille = "compagnon", nom = "Chouette", texte = "Elle veille toute la nuit", tons = {}, modele = "Chouette", rang = 3, flair = 36, griffe = 30, pause = 2 },
	{ id = "comp_Dragonnet", famille = "compagnon", nom = "Dragonnet", texte = "Un bébé dragon des cerisiers", tons = {}, modele = "Dragonnet", rang = 4, flair = 46, griffe = 45, pause = 1.8 },

	{ id = "titre_jardinier", famille = "titre", nom = "Petit jardinier", texte = "Écrit au-dessus de ta tête", prix = 100, tons = { "#b9e65a" } },
	{ id = "titre_fleurs", famille = "titre", nom = "Ami des fleurs", texte = "Écrit au-dessus de ta tête", prix = 150, tons = { "#ff9fe0" } },
	{ id = "titre_chasseur", famille = "titre", nom = "Chasseur d'insectes", texte = "Écrit au-dessus de ta tête", prix = 300, tons = { "#ff7a5c" } },
	{ id = "titre_batisseur", famille = "titre", nom = "Grand bâtisseur", texte = "Écrit au-dessus de ta tête", prix = 300, tons = { "#e6c07a" } },
	{ id = "titre_gardien", famille = "titre", nom = "Gardien du sakura", texte = "Écrit au-dessus de ta tête", prix = 700, tons = { "#c07bff" } },
	{ id = "titre_legende", famille = "titre", nom = "Légende vivante", texte = "Écrit au-dessus de ta tête", prix = 1500, tons = { "#ffd84a" } },

	{ id = "fleur_bleue", famille = "fleur", nom = "Fleur bleue", texte = "Tu ressors d'une fleur bleue", prix = 250, tons = { "#2f62c9", "#6fb4ff", "#d6f0ff" } },
	{ id = "fleur_nuit", famille = "fleur", nom = "Fleur de nuit", texte = "Tu ressors d'une fleur sombre", prix = 400, tons = { "#1f1540", "#4b2f9a", "#a98cff" } },
	{ id = "fleur_or", famille = "fleur", nom = "Fleur d'or", texte = "Tu ressors d'une fleur dorée", prix = 600, tons = { "#b97a1f", "#f6b93b", "#ffeeb0" } },
	{ id = "fleur_feu", famille = "fleur", nom = "Fleur de feu", texte = "Tu ressors d'une fleur ardente", prix = 800, tons = { "#97162a", "#ff5a2a", "#ffd84a" }, brille = true },
} :: { Style }

S.par = {} :: { [string]: Style }
for _, s in S.liste do
	S.par[s.id] = s
end

-- Ce qu'un joueur porte dans une famille, ou nil
function S.porte(j: Player, famille: string): Style?
	local id = j:GetAttribute("Style_" .. famille)
	return if type(id) == "string" then S.par[id] else nil
end

------------------------------------------------------------ cadeaux du jour
export type Cadeau = { pieces: number, box: string? }
-- Le jour 2 et le jour 7 sont les gros. Après le septième, on recommence.
S.cadeaux = {
	{ pieces = 50 },
	{ pieces = 300, box = "BoxLotus" },
	{ pieces = 80 },
	{ pieces = 100 },
	{ pieces = 120 },
	{ pieces = 150 },
	{ pieces = 1000, box = "BoxDragon" },
} :: { Cadeau }

-- Les anciennes traces de particules ont été retirées : leur prix est rendu une fois à ceux qui les avaient
S.RENDU = { trace_feuilles = 200, trace_bulles = 300, trace_lucioles = 400, trace_braises = 600, trace_etoiles = 900 } :: { [string]: number }

return S
