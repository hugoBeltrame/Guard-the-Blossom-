--!strict
-- Les skins d'armes et les box. Le serveur et les menus lisent la même liste : les chances affichées sont les vraies.
-- Les modèles viennent de Blender (assets/skins). Un skin change l'allure d'une arme, jamais sa force.
local K = {}

export type Theme = { id: string, nom: string, rang: number }
export type Box = {
	id: string, nom: string, texte: string,
	prix: number?, -- en pièces
	robux: string?, -- ou en Robux : le nom du produit
	chances: { { any } }, -- { thème, pour cent } ; la somme fait toujours 100
}

K.rangs = {
	{ nom = "COMMUN", couleur = "#b9e65a", double = 60 },
	{ nom = "RARE", couleur = "#6fb4ff", double = 120 },
	{ nom = "ÉPIQUE", couleur = "#c98aff", double = 250 },
	{ nom = "LÉGENDAIRE", couleur = "#ffc33a", double = 500 },
} -- double : pièces données quand on a déjà le skin

K.themes = {
	{ id = "Erable", nom = "Érable", rang = 1 }, { id = "Ocean", nom = "Océan", rang = 1 }, { id = "Miel", nom = "Miel", rang = 1 },
	{ id = "Givre", nom = "Givre", rang = 2 }, { id = "Etoile", nom = "Nuit étoilée", rang = 2 },
	{ id = "Lave", nom = "Lave", rang = 3 }, { id = "Cristal", nom = "Améthyste", rang = 3 },
	{ id = "Dragon", nom = "Dragon", rang = 4 }, { id = "Celeste", nom = "Céleste", rang = 4 }, { id = "Spectre", nom = "Spectre", rang = 4 },
} :: { Theme }
K.theme = {} :: { [string]: Theme }
for _, t in K.themes do
	K.theme[t.id] = t
end

K.armes = {
	{ id = "EpeePetale", nom = "Épée" }, { id = "HachePierre", nom = "Hache" }, { id = "PiochePierre", nom = "Pioche" }, { id = "MasseTronc", nom = "Masse" },
	{ id = "LanceBambou", nom = "Lance" }, { id = "FauxMante", nom = "Faux" }, { id = "DagueDard", nom = "Dagues" }, { id = "BouclierScarabee", nom = "Bouclier" },
	{ id = "SceptreFleur", nom = "Sceptre" }, { id = "ArcBranche", nom = "Arc" }, { id = "ArbaleteBambou", nom = "Arbalète" }, { id = "FrondeFourche", nom = "Fronde" },
	{ id = "CanonGraines", nom = "Canon" }, { id = "BombeLuciole", nom = "Bombe" }, { id = "FouetLiane", nom = "Fouet" }, { id = "EventailPetale", nom = "Éventail" },
}
K.arme = {} :: { [string]: string }
for _, a in K.armes do
	K.arme[a.id] = a.nom
end

K.box = {
	{ id = "BoxBourgeon", nom = "BOX BOURGEON", texte = "Pour commencer", prix = 250,
		chances = { { "Erable", 25 }, { "Ocean", 25 }, { "Miel", 25 }, { "Givre", 12 }, { "Etoile", 12 }, { "Dragon", 1 } } },
	{ id = "BoxLotus", nom = "BOX LOTUS", texte = "Rare ou mieux", prix = 600,
		chances = { { "Givre", 32 }, { "Etoile", 32 }, { "Lave", 16 }, { "Cristal", 16 }, { "Dragon", 4 } } },
	{ id = "BoxDragon", nom = "BOX DRAGON", texte = "Épique ou mieux", robux = "BoxDragon",
		chances = { { "Lave", 35 }, { "Cristal", 35 }, { "Dragon", 30 } } },
	{ id = "BoxCeleste", nom = "BOX CÉLESTE", texte = "Exclusif", robux = "BoxCeleste",
		chances = { { "Celeste", 50 }, { "Spectre", 50 } } },
} :: { Box }
K.parBox = {} :: { [string]: Box }
for _, b in K.box do
	local total = 0
	for _, c in b.chances do
		total += c[2]
	end
	assert(total == 100, b.id .. " : les chances ne font pas 100")
	K.parBox[b.id] = b
end

function K.id(theme: string, arme: string): string
	return `skin_{theme}_{arme}`
end

-- Un tirage. Le thème suit les chances affichées, puis chaque arme a la même chance.
function K.tirer(box: Box, alea: Random): (string, string)
	local x = alea:NextNumber() * 100
	local theme = box.chances[#box.chances][1]
	for _, c in box.chances do
		x -= c[2]
		if x < 0 then
			theme = c[1]
			break
		end
	end
	return theme, K.armes[alea:NextInteger(1, #K.armes)].id
end

-- Le thème porté par un joueur sur cette arme, ou nil
function K.porte(j: Player, arme: string): string?
	local t = j:GetAttribute("Skin_" .. arme)
	return if type(t) == "string" and K.theme[t] then t else nil
end

-- « 1,5625 % »
function K.pourcent(x: number): string
	local s = string.gsub(string.gsub(string.format("%.4f", x), "0+$", ""), "%.$", "")
	return string.gsub(s, "%.", ",") .. " %"
end

return K
