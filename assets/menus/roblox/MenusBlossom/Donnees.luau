--!strict
-- Noms, textes et recettes affichés dans les menus.
-- Les identifiants sont ceux de assets/arsenal et assets/insectes. Les recettes et le butin sont
-- à régler ici ; la vie, les dégâts et les nuits sont dans jeu/src/partage/Equilibrage.luau.
export type Recette = { id: string, nom: string, image: string, texte: string, cout: { [string]: number }, donne: number, objet: boolean? }
export type Famille = { id: string, nom: string, icone: string, liste: { Recette } }

local D = {}

D.objets = {
	bois = { nom = "Bois", texte = "Coupe les arbres de la map." },
	pierre = { nom = "Pierre", texte = "Casse les rochers avec une pioche." },
	feuille = { nom = "Feuille", texte = "Secoue les buissons." },
	corde = { nom = "Corde", texte = "Tire sur les lianes." },
	carapace = { nom = "Carapace", texte = "Tombe des scarabées et des fourmis." },
	dard = { nom = "Dard", texte = "Tombe des frelons." },
	aile = { nom = "Aile", texte = "Tombe des insectes volants." },
	lueur = { nom = "Lueur", texte = "Tombe des lucioles." },
	planche = { nom = "Planche", texte = "Du bois scié, solide et droit." },
	pierretaillee = { nom = "Pierre taillée", texte = "La base des murs solides." },
	toile = { nom = "Toile de pétales", texte = "Légère mais très résistante." },
	essence = { nom = "Essence de sakura", texte = "La magie du grand arbre." },
} :: { [string]: { nom: string, texte: string } }

D.ordre = { "bois", "pierre", "feuille", "corde", "carapace", "dard", "aile", "lueur", "planche", "pierretaillee", "toile", "essence" }
D.base = { "bois", "pierre", "feuille", "corde" }

local function r(id: string, nom: string, texte: string, cout: { [string]: number }): Recette
	return { id = id, nom = nom, image = "ars_" .. id, texte = texte, cout = cout, donne = 1 }
end
local function m(id: string, donne: number, cout: { [string]: number }): Recette
	local o = D.objets[id]
	return { id = id, nom = o.nom, image = "obj_" .. id, texte = o.texte, cout = cout, donne = donne, objet = true }
end

D.familles = {
	{ id = "materiaux", nom = "Matériaux", icone = "obj_planche", liste = {
		m("planche", 2, { bois = 3 }),
		m("pierretaillee", 2, { pierre = 3 }),
		m("toile", 1, { feuille = 4, corde = 1 }),
		m("essence", 1, { lueur = 2, aile = 1 }),
	} },
	{ id = "armes", nom = "Armes", icone = "ic_epee", liste = {
		r("EpeePetale", "Épée pétale", "Une lame rose, rapide et légère.", { planche = 3, pierre = 5 }),
		r("EpeeGrandSakura", "Épée du sakura", "Forgée avec la magie de l'arbre.", { planche = 5, essence = 3 }),
		r("HachePierre", "Hache de pierre", "Coupe le bois plus vite.", { bois = 4, pierre = 3 }),
		r("HacheCristal", "Hache de cristal", "Un seul coup par arbre.", { planche = 4, essence = 1 }),
		r("PiochePierre", "Pioche de pierre", "Casse les rochers.", { bois = 4, pierre = 3 }),
		r("PiocheJade", "Pioche de jade", "Les rochers n'ont qu'à bien se tenir.", { planche = 4, carapace = 3 }),
		r("MasseTronc", "Masse tronc", "Lente, mais elle fait très mal.", { bois = 16, corde = 3 }),
		r("MasseBraise", "Masse de braise", "Elle brûle ce qu'elle écrase.", { planche = 8, lueur = 4 }),
		r("LanceBambou", "Lance bambou", "Touche de loin, en ligne droite.", { bois = 8, corde = 1 }),
		r("LanceFrelon", "Lance frelon", "Un dard au bout d'une lance.", { planche = 4, dard = 4 }),
		r("FauxMante", "Faux de mante", "Fauche plusieurs insectes d'un coup.", { planche = 4, carapace = 4 }),
		r("FauxOrchidee", "Faux orchidée", "Large, élégante, redoutable.", { planche = 5, essence = 3 }),
		r("DagueDard", "Dagues dard", "Deux dagues, deux fois plus de coups.", { dard = 3, corde = 3 }),
		r("DagueVenin", "Dagues venin", "Le poison finit le travail.", { dard = 5, essence = 1 }),
		r("BouclierScarabee", "Bouclier scarabée", "Bloque les coups de face.", { carapace = 5, corde = 3 }),
		r("BouclierCristal", "Bouclier cristal", "Presque incassable.", { carapace = 8, essence = 3 }),
		r("SceptreFleur", "Sceptre fleur", "Lance des sorts de pétales.", { planche = 4, toile = 3 }),
		r("SceptreCristal", "Sceptre cristal", "Des sorts plus grands et plus forts.", { planche = 5, essence = 4 }),
		r("ArcBranche", "Arc branche", "Simple et précis.", { bois = 8, corde = 4 }),
		r("ArcFleuri", "Arc fleuri", "Ses flèches laissent des pétales.", { planche = 5, toile = 3 }),
		r("ArbaleteBambou", "Arbalète bambou", "Perce les grosses carapaces.", { planche = 5, corde = 5 }),
		r("ArbaleteViolette", "Arbalète violette", "Recharge en un clin d'oeil.", { planche = 7, dard = 4 }),
		r("FrondeFourche", "Fronde", "Des cailloux, encore des cailloux.", { bois = 4, corde = 3 }),
		r("FrondeDoree", "Fronde dorée", "Ses cailloux rebondissent.", { planche = 3, lueur = 3 }),
		r("CanonGraines", "Canon à graines", "Une grosse graine qui explose.", { planche = 7, feuille = 11 }),
		r("CanonBraise", "Canon braise", "Une graine en feu, c'est mieux.", { planche = 8, lueur = 5 }),
		r("BombeLuciole", "Bombe luciole", "Éblouit tout un groupe.", { lueur = 3, corde = 1 }),
		r("BombeToxique", "Bombe toxique", "Un nuage qui ronge.", { lueur = 3, dard = 3 }),
		r("FouetLiane", "Fouet liane", "Attrape les insectes volants.", { corde = 8, feuille = 5 }),
		r("FouetRose", "Fouet rose", "Des épines partout.", { corde = 11, toile = 1 }),
		r("EventailPetale", "Éventail pétale", "Repousse d'un coup de vent.", { bois = 8, toile = 4 }),
		r("EventailTempete", "Éventail tempête", "Une vraie tornade de pétales.", { toile = 7, essence = 4 }),
	} },
	{ id = "murs", nom = "Murs", icone = "ic_mur", liste = {} },
	{ id = "tourelles", nom = "Tourelles", icone = "ars_Tournesol", liste = {
		r("Baliste", "Baliste", "Un carreau énorme vers le ciel.", { planche = 12, corde = 9 }),
		r("BalisteRoyale", "Baliste royale", "Traverse tout un vol d'insectes.", { planche = 18, dard = 8 }),
		r("BalisteFaucon", "Baliste du faucon", "Ses ailes portent le carreau plus loin.", { planche = 26, dard = 12, essence = 4 }),
		r("BalisteDragon", "Baliste dragon", "Un carreau de feu à travers tout le vol.", { planche = 36, carapace = 16, essence = 10 }),
		r("Catapulte", "Catapulte", "Des rochers sur les groupes.", { planche = 12, pierre = 18 }),
		r("CatapulteBraise", "Catapulte braise", "Des rochers en feu.", { planche = 15, lueur = 9 }),
		r("CatapulteOni", "Catapulte de l'oni", "Un démon jette des boulets à pointes.", { planche = 24, lueur = 14, essence = 3 }),
		r("CatapulteVolcan", "Catapulte volcan", "Un morceau de volcan sur la tête.", { planche = 34, lueur = 22, essence = 9 }),
		r("Tournesol", "Tournesol", "Un rayon de soleil brûlant.", { feuille = 24, lueur = 3 }),
		r("TournesolRose", "Tournesol rose", "Son rayon touche aussi la nuit.", { feuille = 30, essence = 3 }),
		r("TournesolImperial", "Tournesol impérial", "Une couronne d'or qui brûle plus fort.", { feuille = 44, lueur = 10, essence = 5 }),
		r("TournesolLevant", "Soleil levant", "Le soleil lui-même garde le chemin.", { feuille = 60, lueur = 18, essence = 11 }),
		r("MortierChampignon", "Mortier champignon", "Des spores qui explosent.", { bois = 15, feuille = 18 }),
		r("MortierLunaire", "Mortier lunaire", "Des spores qui ralentissent.", { planche = 12, essence = 3 }),
		r("MortierRoyal", "Mortier royal", "Deux chapeaux, deux fois plus de spores.", { planche = 20, pierretaillee = 12, essence = 5 }),
		r("MortierCeleste", "Mortier céleste", "Il fait tomber la nuit sur les insectes.", { planche = 28, pierretaillee = 20, essence = 11 }),
		r("CracheGraines", "Crache-graines", "Trois graines à la suite.", { feuille = 21, corde = 5 }),
		r("CracheOrchidee", "Crache-orchidée", "Trois graines empoisonnées.", { feuille = 27, dard = 6 }),
		r("CracheTriple", "Trio doré", "Trois bouches, trois fois plus de venin.", { feuille = 42, dard = 10, essence = 3 }),
		r("CracheHydre", "Hydre en fleurs", "Coupe une tête, il en reste trois.", { feuille = 58, dard = 16, essence = 9 }),
		r("TotemLucioles", "Totem lucioles", "Ses lucioles chassent les volants.", { planche = 6, lueur = 6 }),
		r("TotemToxique", "Totem toxique", "Ses lucioles empoisonnent.", { planche = 8, lueur = 9 }),
		r("TotemHibou", "Totem hibou", "Il voit tout, surtout la nuit.", { planche = 14, lueur = 15, aile = 6 }),
		r("TotemPhenix", "Totem phénix", "Ses lucioles sont des flammes.", { planche = 22, lueur = 24, essence = 9 }),
		r("Ruche", "Ruche", "Ses abeilles chassent dans le ciel.", { bois = 18, feuille = 15 }),
		r("RucheRoyale", "Ruche royale", "Toute une armée d'abeilles.", { planche = 12, dard = 9 }),
		r("RucheFrelon", "Ruche du frelon", "Des gardes en armure noire.", { planche = 20, dard = 14, essence = 3 }),
		r("RucheImperiale", "Palais des abeilles", "Trois étages de colère.", { planche = 30, dard = 20, essence = 9 }),
		r("CristalSakura", "Cristal sakura", "Un éclair qui saute de vol en vol.", { pierretaillee = 9, essence = 3 }),
		r("CristalGivre", "Cristal givre", "Gèle les insectes en plein vol.", { pierretaillee = 12, essence = 5 }),
		r("CristalOrage", "Cristal d'orage", "L'éclair saute encore plus loin.", { pierretaillee = 20, lueur = 10, essence = 8 }),
		r("CristalCeleste", "Cristal céleste", "Personne ne reste en vol.", { pierretaillee = 30, aile = 12, essence = 14 }),
		r("Dionee", "Dionée", "Elle croque ce qui passe.", { feuille = 30, carapace = 3 }),
		r("DioneeVorace", "Dionée vorace", "Elle a encore plus faim.", { feuille = 39, carapace = 8 }),
		r("DioneeCornue", "Dionée cornue", "Des cornes, et toujours faim.", { feuille = 54, carapace = 14, essence = 3 }),
		r("DioneeDragon", "Dionée dragon", "Elle ne mâche même plus.", { feuille = 72, carapace = 22, essence = 10 }),
		r("MoulinPetales", "Moulin à pétales", "Repousse les volants avec le vent.", { planche = 9, toile = 5 }),
		r("MoulinTempete", "Moulin tempête", "Plus personne ne vole droit.", { planche = 12, toile = 8 }),
		r("MoulinPagode", "Moulin pagode", "Ses voiles tranchent le vent.", { planche = 20, toile = 12, essence = 3 }),
		r("MoulinTyphon", "Moulin du typhon", "Le ciel entier recule.", { planche = 30, toile = 18, essence = 9 }),
		r("LotusSoigneur", "Lotus soigneur", "Soigne l'arbre et les murs.", { toile = 5, essence = 3 }),
		r("LotusSacre", "Lotus sacré", "Un soin bien plus puissant.", { toile = 8, essence = 8 }),
		r("LotusKoi", "Lotus de la carpe", "La carpe porte bonheur aux murs.", { toile = 12, feuille = 30, essence = 11 }),
		r("LotusLune", "Lotus de la lune", "L'arbre guérit au clair de lune.", { toile = 18, feuille = 45, essence = 17 }),
		r("PommeDePin", "Pomme de pin", "Six écailles en rafale.", { bois = 21, corde = 6 }),
		r("PommeDeBraise", "Pomme de braise", "Six écailles brûlantes.", { planche = 12, lueur = 8 }),
		r("PommeSamourai", "Pomme samouraï", "Six écailles en acier.", { planche = 20, lueur = 12, carapace = 8 }),
		r("PommeTonnerre", "Pomme du tonnerre", "Ses tambours grondent à chaque tir.", { planche = 30, lueur = 20, essence = 9 }),
	} },
	{ id = "pieges", nom = "Pièges", icone = "ars_PicsBambou", liste = {
		r("PicsBambou", "Pics bambou", "Ils sortent sous les pattes.", { bois = 8 }),
		r("PicsViolets", "Pics violets", "Trempés dans le venin.", { bois = 10, dard = 2 }),
		r("MachoireVerte", "Mâchoire verte", "Clac ! Elle se referme.", { feuille = 10, carapace = 1 }),
		r("MachoireViolette", "Mâchoire violette", "Clac ! En plus fort.", { feuille = 12, carapace = 3 }),
		r("Ronces", "Ronces", "Ralentissent tout le monde.", { feuille = 8, corde = 3 }),
		r("RoncesRoses", "Ronces roses", "Ralentissent et piquent.", { feuille = 12, toile = 1 }),
		r("TroncBalancier", "Tronc balancier", "Il balaie tout le chemin.", { bois = 16, corde = 6 }),
		r("TroncBraise", "Tronc de braise", "Pareil, mais en feu.", { planche = 8, lueur = 3 }),
		r("ChampignonRebond", "Champi rebond", "Renvoie les insectes en l'air.", { feuille = 12 }),
		r("RebondLunaire", "Rebond lunaire", "Encore plus haut.", { feuille = 14, essence = 1 }),
		r("FlaqueMiel", "Flaque de miel", "Ça colle, ça colle.", { feuille = 6, lueur = 1 }),
		r("FlaqueSeve", "Flaque de sève", "Ça colle et ça soigne l'arbre.", { feuille = 8, essence = 1 }),
	} },
} :: { Famille }

-- Les murs existent tous en trois matières
do
	local pieces = {
		{ "Mur", "Mur", "Le classique.", 1 }, { "Muret", "Muret", "On tire par-dessus.", 0.5 },
		{ "Meurtriere", "Meurtrière", "Un volet pour viser à l'abri.", 1.25 }, { "MurPorte", "Mur avec porte", "Pour entrer et sortir.", 1.25 },
		{ "Portail", "Grand portail", "Une entrée de temple.", 3 }, { "Pilier", "Pilier", "Pour les coins.", 0.5 },
		{ "Rempart", "Rempart", "On marche dessus.", 1.75 }, { "Escalier", "Escalier", "Pour monter au rempart.", 1 },
		{ "Socle", "Socle", "Surélève une tourelle.", 1 },
	} :: { { any } }
	local matieres = {
		{ "Bois", "bois", "bois", 8 }, { "Pierre", "pierre", "pierretaillee", 6 }, { "Sakura", "sakura", "planche", 6 },
	} :: { { any } }
	for _, p in pieces do
		for _, mat in matieres do
			local cout: { [string]: number } = { [mat[3]] = math.ceil(mat[4] * p[4]) }
			if mat[1] == "Sakura" then
				cout.essence = math.ceil(p[4])
			end
			table.insert(D.familles[3].liste, r(p[1] .. mat[1], p[2] .. " " .. mat[2], p[3], cout))
		end
	end
end

D.recettes = {} :: { [string]: Recette }
for _, f in D.familles do
	for _, x in f.liste do
		D.recettes[x.id] = x
	end
end

-- Les murs, tourelles et pièges se posent en version de base, puis s'améliorent sur place
D.suite = {} :: { [string]: string } -- version suivante
D.rang = {} :: { [string]: number } -- les tourelles : 1, 2 ou 3 pour chaque amélioration
D.construire = {} :: { Famille } -- ce que montre le mode construction
for n = 3, 5 do
	local f = D.familles[n]
	local rangs = if f.id == "murs" then 3 elseif f.id == "tourelles" then 4 else 2
	local bases: { Recette } = {}
	for i, x in f.liste do
		if i % rangs == 1 then
			table.insert(bases, x)
		elseif f.id == "tourelles" then
			D.rang[x.id] = (i - 1) % rangs
			x.image = bases[#bases].image -- le dessin de secours est celui de la base
		end
		if i % rangs ~= 0 then
			D.suite[x.id] = f.liste[i + 1].id
		end
	end
	table.insert(D.construire, { id = f.id, nom = f.nom, icone = f.icone, liste = bases })
end

-- Ce que vise chaque tourelle : les insectes au sol, ou ceux qui volent. Il faut des deux pour tenir la nuit.
D.vise = {} :: { [string]: string }
local function viser(id: string?, quoi: string)
	while id do
		D.vise[id] = quoi
		id = D.suite[id]
	end
end
for _, id in { "CracheGraines", "PommeDePin", "Catapulte", "MortierChampignon", "Tournesol", "Dionee" } do
	viser(id, "sol")
end
for _, id in { "Ruche", "TotemLucioles", "Baliste", "CristalSakura", "MoulinPetales" } do
	viser(id, "air")
end

-- Améliorer coûte moins cher que la recette complète : la version de base est déjà payée
D.PART_AMELIORATION = 0.7
function D.coutAmelioration(id: string): { [string]: number }
	local cout: { [string]: number } = {}
	for m, n in D.recettes[id].cout do
		cout[m] = math.ceil(n * D.PART_AMELIORATION)
	end
	return cout
end

-- Image et nom d'un objet du sac, qu'il soit une ressource ou un objet fabriqué
function D.fiche(id: string): (string, string, string)
	local o = D.objets[id]
	if o then
		return "obj_" .. id, o.nom, o.texte
	end
	local x = D.recettes[id]
	if x then
		return x.image, x.nom, x.texte
	end
	return "ic_sac", id, ""
end

-- Dans l'ordre des nuits : l'insecte de base puis sa version forte, et les boss à la fin
D.insectes = {
	{ id = "Fourmi", nom = "Fourmi", vole = false, texte = "Petite, mais jamais seule.", butin = { "carapace" } },
	{ id = "FourmiBraise", nom = "Fourmi braise", vole = false, fort = true, texte = "Plus solide, et toujours en bande.", butin = { "carapace" } },
	{ id = "Chenille", nom = "Chenille", vole = false, texte = "Lente et dodue, elle encaisse bien.", butin = { "toile", "feuille" } },
	{ id = "ChenilleEpineuse", nom = "Chenille épineuse", vole = false, fort = true, texte = "Hérissée de piquants, elle avance sans peur.", butin = { "toile", "feuille" } },
	{ id = "Coccinelle", nom = "Coccinelle", vole = false, texte = "Mignonne, jusqu'à ce qu'elle morde.", butin = { "carapace" } },
	{ id = "CoccinelleDoree", nom = "Coccinelle dorée", vole = false, fort = true, texte = "Sa coque dorée arrête bien des coups.", butin = { "carapace" } },
	{ id = "Frelon", nom = "Frelon", vole = true, texte = "Il passe au-dessus de tes murs.", butin = { "dard", "aile" } },
	{ id = "FrelonRoyal", nom = "Frelon royal", vole = true, fort = true, texte = "Le garde du corps de la reine.", butin = { "dard", "aile" } },
	{ id = "Scarabee", nom = "Scarabée", vole = false, texte = "Blindé, il fonce sur les murs.", butin = { "carapace" } },
	{ id = "ScarabeeCristal", nom = "Scarabée cristal", vole = false, fort = true, texte = "Une forteresse sur six pattes.", butin = { "carapace" } },
	{ id = "Luciole", nom = "Luciole", vole = true, texte = "Si elle brille fort, recule !", butin = { "lueur", "aile" } },
	{ id = "LucioleToxique", nom = "Luciole toxique", vole = true, fort = true, texte = "Son explosion est encore plus violente.", butin = { "lueur", "aile" } },
	{ id = "Araignee", nom = "Araignée", vole = false, texte = "Rapide, elle adore courir après toi.", butin = { "corde", "carapace" } },
	{ id = "AraigneeVeuve", nom = "Veuve rouge", vole = false, fort = true, texte = "Le sablier rouge n'annonce rien de bon.", butin = { "corde", "carapace" } },
	{ id = "Moustique", nom = "Moustique", vole = true, texte = "Il te repère de très loin.", butin = { "aile", "dard" } },
	{ id = "MoustiqueToxique", nom = "Moustique toxique", vole = true, fort = true, texte = "Un vrombissement vert dans la nuit.", butin = { "aile", "dard" } },
	{ id = "Sauterelle", nom = "Sauterelle", vole = false, texte = "Toujours pressée d'arriver à l'arbre.", butin = { "corde", "carapace" } },
	{ id = "SauterelleCriquet", nom = "Criquet", vole = false, fort = true, texte = "Un nuage de criquets, un arbre en moins.", butin = { "corde", "carapace" } },
	{ id = "Mante", nom = "Mante", vole = false, texte = "Deux coups de faux très rapides.", butin = { "carapace", "essence" } },
	{ id = "ManteOrchidee", nom = "Mante orchidée", vole = false, fort = true, texte = "Cachée dans les fleurs.", butin = { "carapace", "essence" } },
	{ id = "Libellule", nom = "Libellule", vole = true, texte = "La plus rapide de toute la forêt.", butin = { "aile" } },
	{ id = "LibelluleFeu", nom = "Libellule de feu", vole = true, fort = true, texte = "Tu vois sa traînée, jamais son départ.", butin = { "aile" } },
	{ id = "Scorpion", nom = "Scorpion", vole = false, texte = "Son dard empoisonne.", butin = { "dard", "carapace" } },
	{ id = "ScorpionJade", nom = "Scorpion de jade", vole = false, fort = true, texte = "Beau comme un bijou, bien plus dangereux.", butin = { "dard", "carapace" } },
	{ id = "Bombardier", nom = "Bombardier", vole = false, texte = "Il tire de loin, derrière les autres.", butin = { "lueur", "carapace" } },
	{ id = "BombardierAcide", nom = "Bombardier acide", vole = false, fort = true, texte = "Ses jets d'acide rongent les murs.", butin = { "lueur", "carapace" } },
	{ id = "Bousier", nom = "Bousier", vole = false, texte = "Sa boule écrase tout sur son passage.", butin = { "carapace", "pierre" } },
	{ id = "BousierMagma", nom = "Bousier de magma", vole = false, fort = true, texte = "Sa boule est une pierre en fusion.", butin = { "carapace", "pierre" } },
	{ id = "MillePattes", nom = "Mille-pattes", vole = false, texte = "Long, solide et très pressé.", butin = { "carapace", "corde" } },
	{ id = "MillePattesSpectral", nom = "Mille-pattes spectral", vole = false, fort = true, texte = "On dit qu'il revient d'une autre nuit.", butin = { "carapace", "corde" } },
	{ id = "Cloporte", nom = "Cloporte", vole = false, mode = "normal", texte = "Il se met en boule et roule sur tes murs.", butin = { "carapace", "pierre" } },
	{ id = "CloporteObsidienne", nom = "Cloporte d'obsidienne", vole = false, fort = true, mode = "normal", texte = "Une boule de lave refroidie, dure comme la roche.", butin = { "carapace", "pierre" } },
	{ id = "PerceOreille", nom = "Perce-oreille", vole = false, mode = "normal", texte = "Sa pince passe par-dessus sa tête.", butin = { "carapace", "corde" } },
	{ id = "PerceOreilleRoyal", nom = "Perce-oreille royal", vole = false, fort = true, mode = "normal", texte = "Il a déjà choisi ton oreille.", butin = { "carapace", "corde" } },
	{ id = "Cigale", nom = "Cigale", vole = true, mode = "normal", texte = "Son chant fait mal, même de loin.", butin = { "aile", "lueur" } },
	{ id = "CigaleDoree", nom = "Cigale dorée", vole = true, fort = true, mode = "normal", texte = "Une seule note, et les tourelles tremblent.", butin = { "aile", "lueur" } },
	{ id = "Guepe", nom = "Guêpe", vole = true, mode = "difficile", texte = "Trois coups de dard à la suite.", butin = { "dard", "aile" } },
	{ id = "GuepeRonin", nom = "Guêpe rônin", vole = true, fort = true, mode = "difficile", texte = "Elle n'a plus de reine, seulement une lame.", butin = { "dard", "aile" } },
	{ id = "Phasme", nom = "Phasme", vole = false, mode = "difficile", texte = "Tu croyais que c'était un arbre ?", butin = { "bois", "feuille" } },
	{ id = "PhasmeFantome", nom = "Phasme fantôme", vole = false, fort = true, mode = "difficile", texte = "Une branche blanche qui marche dans la nuit.", butin = { "bois", "feuille" } },
	{ id = "Punaise", nom = "Punaise", vole = false, mode = "difficile", texte = "Retiens ta respiration.", butin = { "carapace", "toile" } },
	{ id = "PunaiseVenin", nom = "Punaise venin", vole = false, fort = true, mode = "difficile", texte = "Son nuage vert reste longtemps dans les poumons.", butin = { "carapace", "toile" } },
	{ id = "Phalene", nom = "Phalène géante", vole = true, boss = true, texte = "Ses ailes cachent la lune.", butin = { "aile", "essence" } },
	{ id = "PhaleneSang", nom = "Phalène de sang", vole = true, boss = true, fort = true, texte = "Quand la lune devient rouge...", butin = { "aile", "essence" } },
	{ id = "Tisseuse", nom = "Tisseuse", vole = false, boss = true, texte = "Sa toile bloque tes tourelles.", butin = { "corde", "essence", "toile" } },
	{ id = "Shogun", nom = "Shogun mante", vole = false, boss = true, texte = "Un guerrier en armure. Il ne recule jamais.", butin = { "carapace", "essence" } },
	{ id = "Reine", nom = "Reine de la ruche", vole = true, boss = true, texte = "Elle appelle ses frelons au combat.", butin = { "dard", "lueur", "essence" } },
	{ id = "VerLotus", nom = "Ver-lotus", vole = false, boss = true, texte = "Une fleur géante qui a très faim.", butin = { "essence", "feuille" } },
	{ id = "Colosse", nom = "Colosse des racines", vole = false, boss = true, texte = "Une colline qui marche.", butin = { "carapace", "essence" } },
	{ id = "Lucane", nom = "Lucane daimyo", vole = false, boss = true, mode = "normal", texte = "Un seigneur, son étendard et deux lames géantes.", butin = { "carapace", "essence" } },
	{ id = "Ryu", nom = "Ryu, libellule-dragon", vole = true, boss = true, mode = "difficile", texte = "Le tout dernier gardien. Personne ne l'a encore battu.", butin = { "aile", "essence" } },
} :: { { id: string, nom: string, vole: boolean, fort: boolean?, boss: boolean?, mode: string?, texte: string, butin: { string } } }

-- `mode` d'un insecte : la difficulté où on commence à le croiser ; sans rien, il est là dès la facile

-- Les difficultés, dans l'ordre où elles se débloquent. Leurs nuits sont dans Equilibrage.modes.
D.modes = {
	{ id = "facile", nom = "FACILE", nuits = "10 NUITS", style = "vert" },
	{ id = "normal", nom = "NORMALE", nuits = "20 NUITS", style = "orange" },
	{ id = "difficile", nom = "DIFFICILE", nuits = "30 NUITS", style = "rouge" },
	{ id = "sansFin", nom = "SANS FIN", nuits = "RECORD", style = "or_" },
} :: { { id: string, nom: string, nuits: string, style: string } }
D.mode = {} :: { [string]: { id: string, nom: string, nuits: string, style: string } }
for _, x in D.modes do
	D.mode[x.id] = x
end
-- Nombre de difficultés finies qu'il faut pour ouvrir celle-ci
function D.verrou(mode: string): number
	return if mode == "normal" then 1 elseif mode == "difficile" then 2 else 0
end

-- Les échanges du marchand de passage : à chaque visite, il en propose un de chaque genre.
-- `donne` : ce qu'on reçoit ; `bonus` : un effet, dont les chiffres sont dans serveur/Marchand.
export type Offre = { id: string, genre: string, nom: string, texte: string, image: string, cout: { [string]: number }, donne: { [string]: number }?, bonus: string? }
D.troc = {
	{ id = "sakura", genre = "arme", nom = "Épée du sakura", texte = "La lame la plus fine de la forêt.", image = "ars_EpeeGrandSakura", cout = { carapace = 8, corde = 14 }, donne = { EpeeGrandSakura = 1 } },
	{ id = "orchidee", genre = "arme", nom = "Faux orchidée", texte = "Large, élégante, redoutable.", image = "ars_FauxOrchidee", cout = { carapace = 8, feuille = 40 }, donne = { FauxOrchidee = 1 } },
	{ id = "violette", genre = "arme", nom = "Arbalète violette", texte = "Traverse trois insectes d'un coup.", image = "ars_ArbaleteViolette", cout = { bois = 50, corde = 16 }, donne = { ArbaleteViolette = 1 } },
	{ id = "cristal", genre = "arme", nom = "Sceptre cristal", texte = "Des sorts plus grands et plus forts.", image = "ars_SceptreCristal", cout = { pierre = 50, feuille = 30 }, donne = { SceptreCristal = 1 } },
	{ id = "bombes", genre = "arme", nom = "Sac de bombes", texte = "Six bombes toxiques prêtes à lancer.", image = "ars_BombeToxique", cout = { pierre = 25, corde = 8 }, donne = { BombeToxique = 6 } },

	{ id = "the", genre = "bonus", nom = "Thé du courage", texte = "+30 % de dégâts avec tes armes jusqu'au matin.", image = "obj_feuille", cout = { feuille = 30, corde = 6 }, bonus = "courage" },
	{ id = "sandales", genre = "bonus", nom = "Sandales du vent", texte = "Tu cours 25 % plus vite jusqu'au matin.", image = "ic_joueur", cout = { corde = 12, bois = 15 }, bonus = "vent" },
	{ id = "seve", genre = "bonus", nom = "Sève dorée", texte = "Le sakura retrouve 30 % de sa vie.", image = "mini_sakura", cout = { bois = 45, feuille = 25 }, bonus = "arbre" },
	{ id = "outils", genre = "bonus", nom = "Vieux outils", texte = "Toutes les constructions sont réparées.", image = "ic_marteau", cout = { bois = 30, pierre = 30 }, bonus = "reparer" },

	{ id = "essences", genre = "lot", nom = "Fiole d'essence", texte = "Trois essences de sakura.", image = "obj_essence", cout = { bois = 40, feuille = 25 }, donne = { essence = 3 } },
	{ id = "lueurs", genre = "lot", nom = "Bocal de lueurs", texte = "Huit lueurs qui bougent encore.", image = "obj_lueur", cout = { feuille = 35, corde = 6 }, donne = { lueur = 8 } },
	{ id = "toiles", genre = "lot", nom = "Rouleau de toile", texte = "Six toiles de pétales bien pliées.", image = "obj_toile", cout = { pierre = 25, corde = 10 }, donne = { toile = 6 } },
	{ id = "dards", genre = "lot", nom = "Carquois de dards", texte = "Huit dards. Attention aux doigts.", image = "obj_dard", cout = { pierre = 40 }, donne = { dard = 8 } },
} :: { Offre }
D.offre = {} :: { [string]: Offre }
for _, o in D.troc do
	D.offre[o.id] = o
end

-- Les nuits spéciales, annoncées dès le matin
D.speciales = {
	lune = { nom = "Lune de sang", titre = "LUNE DE SANG", texte = "Insectes plus rapides, butin doublé !", couleur = "#ff5a5a", bandes = { "#1c0410", "#5c0f24", "#b3202e" }, grain = "braise" },
	brume = { nom = "Nuit de brume", titre = "DANS LA BRUME", texte = "Tes tourelles voient moins loin.", couleur = "#c4c9ec", bandes = { "#1f2338", "#4a5078", "#8f93b8" }, grain = "cendre" },
	pluie = { nom = "Nuit de pluie", titre = "SOUS LA PLUIE", texte = "Le feu s'éteint, les volants ralentissent.", couleur = "#8fc4ff", bandes = { "#0a1430", "#1d3a6e", "#3f78b8" }, grain = "luciole" },
	petales = { nom = "Nuit des pétales", titre = "PLUIE DE PÉTALES", texte = "Le sakura guérit toute la nuit.", couleur = "#ff9fe0", bandes = { "#3a1050", "#8a2690", "#e07ae0" }, grain = "petale" },
} :: { [string]: { nom: string, titre: string, texte: string, couleur: string, bandes: { string }, grain: string } }

return D
