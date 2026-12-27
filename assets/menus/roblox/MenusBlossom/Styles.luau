--!strict
-- La boutique : des styles à montrer aux autres. Ils ne rendent pas plus fort.
-- Et les cadeaux du jour. Le serveur et les menus lisent la même liste.
local S = {}

export type Style = {
	id: string,
	famille: string, -- "arme", "trace", "titre" ou "fleur"
	nom: string,
	texte: string,
	prix: number?, -- nil : on ne l'achète pas, on le gagne
	cadeau: number?, -- jour où il est offert
	tons: { string }, -- du plus foncé au plus clair ; pour un titre, la couleur du texte
	brille: boolean?,
}

S.familles = {
	{ id = "arme", nom = "ARMES" },
	{ id = "trace", nom = "TRACES" },
	{ id = "titre", nom = "TITRES" },
	{ id = "fleur", nom = "FLEURS" },
}

-- Un style d'arme ajoute de petits effets autour d'elle : ses textures ne changent jamais.
S.liste = {
	{ id = "arme_sakura", famille = "arme", nom = "Sakura", texte = "Des pétales tombent de ton arme", prix = 250, tons = { "#8a2690", "#d768c4", "#ff9fe0", "#ffd0f3", "#ffffff" } },
	{ id = "arme_or", famille = "arme", nom = "Éclat d'or", texte = "Une poussière d'or autour d'elle", prix = 350, tons = { "#7a3f0c", "#c9781f", "#f6b93b", "#ffe58a", "#fff6cf" } },
	{ id = "arme_givre", famille = "arme", nom = "Givre", texte = "De petits flocons autour d'elle", prix = 400, tons = { "#1d3f7a", "#3f8fd8", "#8fd8ff", "#dff8ff", "#ffffff" } },
	{ id = "arme_ombre", famille = "arme", nom = "Ombre", texte = "Une fumée sombre la suit", prix = 500, tons = { "#0d0714", "#1f1530", "#3a2a58", "#6a49a0", "#b48cff" } },
	{ id = "arme_lave", famille = "arme", nom = "Lave", texte = "Des braises montent de ton arme", prix = 700, tons = { "#2a0d12", "#5c1414", "#c9361a", "#ff7a2a", "#ffd84a" }, brille = true },
	{ id = "arme_galaxie", famille = "arme", nom = "Galaxie", texte = "Des étoiles tournent autour", prix = 1000, tons = { "#140b3a", "#3a1f8a", "#7a3fe0", "#e06cff", "#ffffff" }, brille = true },
	{ id = "arme_soleil", famille = "arme", nom = "Soleil levant", texte = "La lumière des jardiniers fidèles", cadeau = 7, tons = { "#d9481f", "#ff9d3c", "#ffd84a", "#fff1a8", "#ffffff" }, brille = true },

	{ id = "trace_petales", famille = "trace", nom = "Pétales", texte = "Des pétales suivent tes pas", cadeau = 2, tons = { "#ff9fe0", "#ffd0f3" } },
	{ id = "trace_feuilles", famille = "trace", nom = "Feuilles", texte = "La forêt court avec toi", prix = 200, tons = { "#58b83a", "#b9e65a" } },
	{ id = "trace_bulles", famille = "trace", nom = "Rosée", texte = "Des gouttes qui s'envolent", prix = 300, tons = { "#6ff2ff", "#ffffff" } },
	{ id = "trace_lucioles", famille = "trace", nom = "Lucioles", texte = "Des lumières dans la nuit", prix = 400, tons = { "#a8ff4a", "#ffe58a" }, brille = true },
	{ id = "trace_braises", famille = "trace", nom = "Braises", texte = "Le sol fume derrière toi", prix = 600, tons = { "#ff5a2a", "#ffd84a" }, brille = true },
	{ id = "trace_etoiles", famille = "trace", nom = "Étoiles", texte = "Une vraie comète", prix = 900, tons = { "#c07bff", "#ffffff" }, brille = true },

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
export type Cadeau = { pieces: number, style: string? }
-- Le jour 2 et le jour 7 sont les gros. Après le septième, on recommence.
S.cadeaux = {
	{ pieces = 50 },
	{ pieces = 300, style = "trace_petales" },
	{ pieces = 80 },
	{ pieces = 100 },
	{ pieces = 120 },
	{ pieces = 150 },
	{ pieces = 1000, style = "arme_soleil" },
} :: { Cadeau }
S.DEJA = 200 -- pièces en plus quand on a déjà le style offert

return S
