--!strict
-- Les skins d'armes et les box. Le serveur et les menus lisent la même liste : les chances affichées sont les vraies.
-- Les modèles viennent de Blender (assets/skins). Un skin change l'allure d'une arme, jamais sa force.
local Styles = require(script.Parent.Styles)

local K = {}

export type Theme = { id: string, nom: string, rang: number, lie: string? } -- lie : ne s'échange pas et ne se recycle pas ; d'où il vient
export type Box = {
	id: string, nom: string, texte: string,
	prix: number?, -- en pièces
	robux: string?, -- ou en Robux : le nom du produit
	chances: { { any } }, -- { thème ou compagnon, pour cent } ; la somme fait toujours 100
	compagnons: boolean?, -- elle donne un animal, pas un skin d'arme
}

K.rangs = {
	{ nom = "COMMUN", couleur = "#b9e65a", double = 60 },
	{ nom = "RARE", couleur = "#6fb4ff", double = 120 },
	{ nom = "ÉPIQUE", couleur = "#c98aff", double = 250 },
	{ nom = "LÉGENDAIRE", couleur = "#ffc33a", double = 500 },
} -- double : pièces rendues quand on recycle un skin ou un compagnon

K.themes = {
	{ id = "Erable", nom = "Érable", rang = 1 }, { id = "Ocean", nom = "Océan", rang = 1 }, { id = "Miel", nom = "Miel", rang = 1 },
	{ id = "Givre", nom = "Givre", rang = 2 }, { id = "Etoile", nom = "Nuit étoilée", rang = 2 },
	{ id = "Lave", nom = "Lave", rang = 3 }, { id = "Cristal", nom = "Améthyste", rang = 3 },
	{ id = "Dragon", nom = "Dragon", rang = 4 }, { id = "Celeste", nom = "Céleste", rang = 4 }, { id = "Spectre", nom = "Spectre", rang = 4 },
	{ id = "Royal", nom = "Royal", rang = 4, lie = "VIP" }, { id = "Floraison", nom = "Floraison", rang = 4, lie = "PASSE" },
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
	{ id = "BoxBourgeon", nom = "BOX BOURGEON", texte = "Commun", prix = 250,
		chances = { { "Erable", 25 }, { "Ocean", 25 }, { "Miel", 25 }, { "Givre", 12 }, { "Etoile", 12 }, { "Dragon", 1 } } },
	{ id = "BoxLotus", nom = "BOX LOTUS", texte = "Rare et +", prix = 600,
		chances = { { "Givre", 32 }, { "Etoile", 32 }, { "Lave", 16 }, { "Cristal", 16 }, { "Dragon", 4 } } },
	{ id = "BoxDragon", nom = "BOX DRAGON", texte = "Épique et +", robux = "BoxDragon",
		chances = { { "Lave", 35 }, { "Cristal", 35 }, { "Dragon", 30 } } },
	{ id = "BoxCeleste", nom = "BOX CÉLESTE", texte = "Exclusif", robux = "BoxCeleste",
		chances = { { "Celeste", 50 }, { "Spectre", 50 } } },
	{ id = "BoxCompagnon", nom = "BOX COMPAGNON", texte = "Un animal qui t'aide", prix = 1000, compagnons = true,
		chances = { { "comp_Lapin", 20 }, { "comp_Grenouille", 20 }, { "comp_Herisson", 20 }, { "comp_Renard", 14 }, { "comp_Ecureuil", 14 },
			{ "comp_PandaRoux", 5 }, { "comp_Chouette", 5 }, { "comp_Dragonnet", 2 } } },
	{ id = "BoxPremium", nom = "BOX PREMIUM", texte = "Épiques et légendaires", robux = "BoxPremium", compagnons = true,
		chances = { { "comp_Axolotl", 21 }, { "comp_Carpe", 21 }, { "comp_Grue", 21 }, { "comp_Loup", 21 }, { "comp_Kitsune", 8 }, { "comp_Phenix", 8 } } },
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

-- Le nom et la rareté de ce qu'une box peut donner : un thème de skin ou un compagnon
function K.lot(id: string): { nom: string, rang: number }
	return K.theme[id] or Styles.par[id] :: any
end

-- Tout ce qui s'échange entre joueurs : un skin d'arme, un compagnon ou une fleur
export type Objet = { id: string, nom: string, rang: number, genre: string, theme: string?, arme: string?, style: any, lie: string? }
function K.objet(id: string): Objet?
	local theme, arme = string.match(id, "^skin_(%a+)_(%a+)$")
	if theme and arme then
		local t = K.theme[theme]
		return if t and K.arme[arme] then { id = id, nom = `{K.arme[arme]} {t.nom}`, rang = t.rang, genre = "skin", theme = theme, arme = arme, lie = t.lie } else nil
	end
	local s = Styles.par[id]
	return if s then { id = id, nom = s.nom, rang = s.rang or (if (s.prix or 0) >= 600 then 3 else 2), genre = s.famille, style = s } else nil
end
-- Tous, dans l'ordre où on les range : les plus rares d'abord
K.objets = {} :: { Objet }
for _, t in K.themes do
	for _, a in K.armes do
		table.insert(K.objets, K.objet(K.id(t.id, a.id)) :: Objet)
	end
end
for _, s in Styles.liste do
	table.insert(K.objets, K.objet(s.id) :: Objet)
end
do
	local place: { [string]: number } = {}
	for i, o in K.objets do
		place[o.id] = i
	end
	table.sort(K.objets, function(a: Objet, b: Objet)
		return if a.rang ~= b.rang then a.rang > b.rang else place[a.id] < place[b.id]
	end)
end

-- Pièces rendues par un objet recyclé ; rien pour ceux du VIP et de la passe
function K.valeur(o: Objet): number?
	if o.lie then
		return nil
	end
	return if o.style and o.style.prix then math.floor(o.style.prix * 0.3) else K.rangs[o.rang].double
end

-- Un tirage. Le thème (ou le compagnon) suit les chances affichées, puis chaque arme a la même chance.
function K.tirer(box: Box, alea: Random): (string, string?)
	local x = alea:NextNumber() * 100
	local theme = box.chances[#box.chances][1]
	for _, c in box.chances do
		x -= c[2]
		if x < 0 then
			theme = c[1]
			break
		end
	end
	return theme, if box.compagnons then nil else K.armes[alea:NextInteger(1, #K.armes)].id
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
