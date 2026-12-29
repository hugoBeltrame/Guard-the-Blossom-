--!strict
-- La grille de construction, partagée par l'aperçu du joueur et la vérification du serveur.
local CollectionService = game:GetService("CollectionService")
local E = require(script.Parent.Equilibrage)
local Catalogue = require(script.Parent.Catalogue)

local Grille = {}
local CASE = E.CASE

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include

-- Hauteur du sol de la map (sans les constructions), ou nil hors de la map
function Grille.sol(x: number, z: number): number?
	local map = workspace:FindFirstChild("Map")
	local sol = map and map:FindFirstChild("Collisions")
	if not sol then
		return nil
	end
	rayon.FilterDescendantsInstances = { sol :: Instance }
	local r = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -300, 0), rayon)
	return if r then r.Position.Y else nil
end

-- La case qui contient un point
function Grille.case(p: Vector3): (number, number)
	return math.floor(p.X / CASE), math.floor(p.Z / CASE)
end

-- Une case fait la taille d'un bloc de la map : 4 studs. Où se pose une pièce, à partir du coin (i, j) :
--   "bord"  : murs et portes, le long de deux blocs. Deux murs à angle droit se rejoignent au coin.
--   "coin"  : piliers, à la rencontre des bords.
--   "case"  : tourelles, pièges, socles et escaliers, sur un carré de deux blocs sur deux.
local BORDS = { Mur = true, Muret = true, Meurtriere = true, MurPorte = true, Portail = true, Rempart = true } :: { [string]: boolean }
function Grille.genre(id: string): "bord" | "coin" | "case"
	local objet = Catalogue[id].objet
	return if BORDS[objet] then "bord" elseif objet == "Pilier" then "coin" else "case"
end

-- Le portail dépasse de deux blocs de chaque côté
local function etendue(id: string): (number, number)
	if Catalogue[id].objet == "Portail" then
		return -2, 3
	end
	return 0, 1
end

-- Les places prises par une pièce. Un bord de tour pair suit l'axe X, de tour impair l'axe Z.
-- Un carré prend aussi ses lignes du milieu : on ne peut pas y faire passer un mur.
function Grille.places(id: string, i: number, j: number, tour: number): { string }
	local genre = Grille.genre(id)
	if genre == "case" then
		return {
			`s,{i},{j}`, `s,{i + 1},{j}`, `s,{i},{j + 1}`, `s,{i + 1},{j + 1}`,
			`x,{i},{j + 1}`, `x,{i + 1},{j + 1}`, `z,{i + 1},{j}`, `z,{i + 1},{j + 1}`, `c,{i + 1},{j + 1}`,
		}
	elseif genre == "coin" then
		return { `c,{i},{j}` }
	end
	local res = {}
	local de, a = etendue(id)
	for n = de, a do
		table.insert(res, if tour % 2 == 0 then `x,{i + n},{j}` else `z,{i},{j + n}`)
	end
	return res
end

-- Le milieu d'une pièce
function Grille.milieu(id: string, i: number, j: number, tour: number): (number, number)
	local genre = Grille.genre(id)
	if genre == "case" then
		return (i + 1) * CASE, (j + 1) * CASE
	elseif genre == "coin" then
		return i * CASE, j * CASE
	elseif tour % 2 == 0 then
		return (i + 1) * CASE, j * CASE
	end
	return i * CASE, (j + 1) * CASE
end

-- Les blocs de la map sous une pièce
function Grille.blocs(id: string, i: number, j: number, tour: number): { { number } }
	local genre = Grille.genre(id)
	if genre == "case" then
		return { { i, j }, { i + 1, j }, { i, j + 1 }, { i + 1, j + 1 } }
	elseif genre == "coin" then
		return { { i - 1, j - 1 }, { i, j - 1 }, { i - 1, j }, { i, j } }
	end
	local res = {}
	local de, a = etendue(id)
	for n = de, a do
		for cote = -1, 0 do
			table.insert(res, if tour % 2 == 0 then { i + n, j + cote } else { i + cote, j + n })
		end
	end
	return res
end

-- La place la plus proche d'un point du sol. `pivot` est le nombre de quarts de tour demandés par le joueur.
-- Un mur se met en travers du regard ; R le tourne.
function Grille.viser(id: string, p: Vector3, pivot: number, regard: Vector3): (number, number, number)
	local genre = Grille.genre(id)
	local x, z = p.X / CASE, p.Z / CASE
	if genre == "case" then
		return math.round(x) - 1, math.round(z) - 1, pivot % 4
	elseif genre == "coin" then
		return math.round(x), math.round(z), pivot % 4
	end
	local tour = (math.round(math.atan2(-regard.X, -regard.Z) / (math.pi / 2)) + pivot) % 4
	if tour % 2 == 0 then
		return math.round(x) - 1, math.round(z), tour
	end
	return math.round(x), math.round(z) - 1, tour
end

-- Hauteur du sol de chaque bloc, mesurée une seule fois : la map ne bouge pas
local sols: { [string]: number } = {}
function Grille.bloc(i: number, j: number): number
	local cle = i .. "," .. j
	local h = sols[cle] or Grille.sol((i + 0.5) * CASE, (j + 0.5) * CASE)
	if not h then
		return -math.huge
	end
	sols[cle] = h
	return h
end

-- La hauteur du pied d'une pièce, ou nil et la raison. Rien ne dépasse dans le vide ni dans l'eau.
function Grille.hauteur(id: string, i: number, j: number, tour: number): (number?, string?)
	local bas: number, haut: number = math.huge, -math.huge
	for _, b in Grille.blocs(id, i, j, tour) do
		local h: number = Grille.bloc(b[1], b[2])
		bas, haut = math.min(bas, h), math.max(haut, h)
	end
	if bas < -0.5 then
		return nil, if haut < -0.5 then "Impossible de construire dans l'eau" else "Ça dépasserait dans le vide"
	elseif haut - bas > (if Grille.genre(id) == "case" then 1.1 else CASE + 0.1) then
		-- un mur peut suivre une marche : il part du bas et s'enfonce dans le bloc du haut
		return nil, "Le sol n'est pas plat"
	end
	return bas, nil
end

-- Ce qu'on ne détruit jamais en construisant : l'arbre, les ressources, le trou, la table, les terriers et le pont
local GARDES = { "Sakura", "Bois", "Pierre", "Feuille", "Corde", "TrouRessources", "TableAssemblage", "Terrier", "Pont" }
local function garde(m: Instance): boolean
	for _, tag in GARDES do
		if CollectionService:HasTag(m, tag) then
			return true
		end
	end
	return false
end

-- Les fleurs se traversent et une ressource coupée aussi : on les retrouve par leur pied
type Pied = { modele: Instance, pos: Vector3, garde: boolean }
local pieds: { Pied } = {}
local vus = -math.huge
local function semis(): { Pied }
	if os.clock() - vus > 10 then
		vus = os.clock()
		pieds = {}
		for _, tag in { "Plante", "Mort", "Bois", "Pierre", "Feuille", "Corde" } do
			for _, m in CollectionService:GetTagged(tag) do
				local pos = m:GetAttribute("Pied") :: Vector3?
				if pos and pos.X * pos.X + pos.Z * pos.Z < (E.ZONE_MAX + 20) ^ 2 then
					table.insert(pieds, { modele = m, pos = pos, garde = tag ~= "Plante" and tag ~= "Mort" })
				end
			end
		end
	end
	return pieds
end

-- Une boîte invisible sert à sentir le décor : arbres, rochers, portiques, lanternes...
local sonde: Part? = nil
local decor = OverlapParams.new()
decor.FilterType = Enum.RaycastFilterType.Include
-- Renvoie vrai si quelque chose d'important gêne, et sinon les objets du décor à enlever
local function encombre(id: string, cf: CFrame): (boolean, { Instance })
	local map = workspace:FindFirstChild("Map")
	local aEnlever: { [Instance]: boolean }, liste: { Instance } = {}, {}
	if not map then
		return false, liste
	end
	local s = sonde
	if not s or not s.Parent then
		s = Instance.new("Part");
		(s :: Part).Name = "Sonde";
		(s :: Part).Anchored, (s :: Part).CanCollide, (s :: Part).CanQuery, (s :: Part).CanTouch, (s :: Part).Transparency = true, false, false, false, 1;
		(s :: Part).Parent = workspace
		sonde = s
	end
	local p = s :: Part
	-- on ignore ce qui dépasse à peine du sol (dalles) et ce qu'on ne fait que frôler
	local t = E.collisions[Catalogue[id].objet] or Vector3.new(6, 5, 6)
	p.Size = Vector3.new(t.X - 0.8, math.clamp(t.Y - 1.5, 2, 6), math.max(1, t.Z - 0.8))
	p.CFrame = cf * CFrame.new(0, 1.5 + p.Size.Y / 2, 0)
	decor.FilterDescendantsInstances = { map :: Instance }
	local function voir(m: Instance): boolean
		if garde(m) then
			return true
		elseif not aEnlever[m] then
			aEnlever[m] = true
			table.insert(liste, m)
		end
		return false
	end
	for _, q in workspace:GetPartsInPart(p, decor) do
		-- les boîtes du sol ne comptent pas
		if q.CanCollide and q.Name ~= "Sol" and q.Name ~= "Bord" then
			local m: Instance = q
			while m.Parent and m.Parent ~= map do
				m = m.Parent
			end
			if voir(m) then
				return true, {}
			end
		end
	end
	for _, f in semis() do
		if f.modele.Parent == map then
			local l = cf:PointToObjectSpace(f.pos)
			if math.abs(l.X) < t.X / 2 + 0.3 and math.abs(l.Z) < t.Z / 2 + 0.3 and l.Y > -3 and l.Y < 7 and voir(f.modele) then
				return true, {}
			end
		end
	end
	return false, liste
end

-- Peut-on construire ici ? Renvoie la hauteur, ou nil et la raison ; puis le décor qui laisse la place.
-- `occupe` donne ce qui est posé en haut d'une place, et la pièce elle-même.
-- Un trou d'une seule case se bouche aussi : le mur dépasse alors dans son voisin et ne prend que la place libre (quatrième résultat).
local BOUCHE = { Mur = true, Muret = true, Meurtriere = true, Rempart = true } :: { [string]: boolean }
function Grille.libre(id: string, i: number, j: number, tour: number, occupe: (string) -> (string?, any)): (number?, string?, { Instance }, string?)
	local x, z = Grille.milieu(id, i, j, tour)
	local d = math.sqrt(x * x + z * z)
	if d < E.ZONE_MIN then
		return nil, "Trop près de l'arbre", {}, nil
	elseif d > E.ZONE_MAX then
		return nil, "Trop loin de l'arbre", {}, nil
	end
	local tourelle = Catalogue[id].famille == "tourelles"
	local socle: any = nil
	local seule: string? = nil
	local cles = Grille.places(id, i, j, tour)
	if BOUCHE[Catalogue[id].objet] then
		local a, b = occupe(cles[1]), occupe(cles[2])
		local voisin = a or b
		if (a == nil) ~= (b == nil) and voisin and BORDS[voisin] and voisin ~= "MurPorte" then
			seule = if a then cles[2] else cles[1]
			cles = { seule :: string }
		end
	end
	for n, cle in cles do
		local dessous, piece = occupe(cle)
		if n == 1 and tourelle and dessous == "Socle" then
			socle = piece
		elseif dessous and not (socle ~= nil and piece == socle) or not dessous and socle ~= nil then
			return nil, "Il y a déjà quelque chose ici", {}, nil
		end
	end
	local y, raison = Grille.hauteur(id, i, j, tour)
	if not y then
		return nil, raison, {}, nil
	elseif socle ~= nil then
		return y + E.collisions.Socle.Y, nil, {}, nil
	end
	local gene, liste = encombre(id, Grille.cadre(id, i, j, y, tour, seule ~= nil))
	if gene then
		return nil, "Une ressource ou un lieu important gêne ici", {}, nil
	end
	return y, nil, liste, seule
end

-- Près d'un voisin, un mur glisse d'une case pour s'y coller ; il ne le chevauche que si le trou est vraiment trop petit
function Grille.coller(id: string, i: number, j: number, tour: number, occupe: (string) -> (string?, any)): (number, number)
	local _, _, _, seule = Grille.libre(id, i, j, tour, occupe)
	if seule then
		local pas = if seule == Grille.places(id, i, j, tour)[2] then 1 else -1
		local i2, j2 = if tour % 2 == 0 then i + pas else i, if tour % 2 == 0 then j else j + pas
		local y, _, _, encore = Grille.libre(id, i2, j2, tour, occupe)
		if y and not encore then
			return i2, j2
		end
	end
	return i, j
end

-- `bouche` : le mur entre un peu dans son voisin, on le décale à peine pour que leurs faces ne se battent pas
function Grille.cadre(id: string, i: number, j: number, y: number, tour: number, bouche: boolean?): CFrame
	local x, z = Grille.milieu(id, i, j, tour)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, tour * math.pi / 2, 0)
	return if bouche then cf * CFrame.new(0, -0.12, 0.14) else cf
end

-- Les cases touchées par une boîte, pour savoir ce qui barre la route aux insectes
function Grille.autour(p: Vector3, demiX: number, demiZ: number): { string }
	local res = {}
	for i = math.floor((p.X - demiX) / CASE), math.floor((p.X + demiX) / CASE) do
		for j = math.floor((p.Z - demiZ) / CASE), math.floor((p.Z + demiZ) / CASE) do
			table.insert(res, i .. "," .. j)
		end
	end
	return res
end

return Grille
