--!strict
-- La grille de construction, partagée par l'aperçu du joueur et la vérification du serveur.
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

-- Où se pose une pièce :
--   "bord"  : murs et portes, sur le bord d'une case. Deux murs à angle droit se rejoignent au coin.
--   "coin"  : piliers, à la rencontre des bords.
--   "case"  : tourelles, pièges, socles et escaliers, au milieu d'une case.
local BORDS = { Mur = true, Muret = true, Meurtriere = true, MurPorte = true, Portail = true, Rempart = true } :: { [string]: boolean }
function Grille.genre(id: string): "bord" | "coin" | "case"
	local objet = Catalogue[id].objet
	return if BORDS[objet] then "bord" elseif objet == "Pilier" then "coin" else "case"
end

export type Place = { cle: string, x: number, z: number }

-- Les places prises par une pièce : une seule, ou trois en ligne pour le portail.
-- Un bord de tour pair suit l'axe X (le côté -Z de la case i, j) ; de tour impair, il suit l'axe Z (son côté -X).
function Grille.places(id: string, i: number, j: number, tour: number): { Place }
	local genre = Grille.genre(id)
	if genre == "case" then
		return { { cle = `s,{i},{j}`, x = (i + 0.5) * CASE, z = (j + 0.5) * CASE } }
	elseif genre == "coin" then
		return { { cle = `c,{i},{j}`, x = i * CASE, z = j * CASE } }
	end
	local droit = tour % 2 == 0
	local res: { Place } = {}
	for n = if Catalogue[id].objet == "Portail" then -1 else 0, if Catalogue[id].objet == "Portail" then 1 else 0 do
		if droit then
			table.insert(res, { cle = `x,{i + n},{j}`, x = (i + n + 0.5) * CASE, z = j * CASE })
		else
			table.insert(res, { cle = `z,{i},{j + n}`, x = i * CASE, z = (j + n + 0.5) * CASE })
		end
	end
	return res
end

-- La place la plus proche d'un point du sol. `pivot` est le nombre de quarts de tour demandés par le joueur.
function Grille.viser(id: string, p: Vector3, pivot: number): (number, number, number)
	local genre = Grille.genre(id)
	local i, j = Grille.case(p)
	if genre == "case" then
		return i, j, pivot % 4
	elseif genre == "coin" then
		return math.round(p.X / CASE), math.round(p.Z / CASE), pivot % 4
	end
	-- le bord le plus proche décide du sens ; R retourne la pièce
	local u, v = p.X / CASE - i, p.Z / CASE - j
	local face = pivot % 2 * 2
	if math.min(v, 1 - v) <= math.min(u, 1 - u) then
		return i, if v < 0.5 then j else j + 1, face
	end
	return if u < 0.5 then i else i + 1, j, 1 + face
end

-- Hauteur du sol sous une place. Un mur au bord d'une marche part du bas.
function Grille.hauteur(genre: string, place: Place, tour: number): number?
	if genre ~= "bord" then
		return Grille.sol(place.x, place.z)
	end
	local dx, dz = if tour % 2 == 0 then 0 else 1.6, if tour % 2 == 0 then 1.6 else 0
	local bas: number? = nil
	for s = -1, 1, 2 do
		local h = Grille.sol(place.x + dx * s, place.z + dz * s)
		if h and h > -0.5 then
			bas = math.min(bas or h, h)
		end
	end
	return bas
end

-- Une boîte invisible sert à sentir le décor : arbres, rochers, portiques, pagodes...
local sonde: Part? = nil
local decor = OverlapParams.new()
decor.FilterType = Enum.RaycastFilterType.Include
local function encombre(id: string, cf: CFrame): boolean
	local map = workspace:FindFirstChild("Map")
	if not map then
		return false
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
	-- on ignore ce qui dépasse à peine du sol (feuilles tombées, dalles) et ce qu'on ne fait que frôler
	local t = E.collisions[Catalogue[id].objet] or Vector3.new(6, 5, 6)
	p.Size = Vector3.new(t.X - 0.8, math.clamp(t.Y - 1.5, 2, 6), math.max(1, t.Z - 0.8))
	p.CFrame = cf * CFrame.new(0, 1.5 + p.Size.Y / 2, 0)
	decor.FilterDescendantsInstances = { map :: Instance }
	for _, q in workspace:GetPartsInPart(p, decor) do
		-- un arbre coupé ne compte plus ; les boîtes du sol non plus
		if q.CanCollide and q.Name ~= "Sol" then
			return true
		end
	end
	return false
end

-- Peut-on construire ici ? Renvoie la hauteur, ou nil et la raison.
function Grille.libre(id: string, i: number, j: number, tour: number, occupe: (string) -> string?): (number?, string?)
	local y: number? = nil
	local tourelle, genre = Catalogue[id].famille == "tourelles", Grille.genre(id)
	for _, place in Grille.places(id, i, j, tour) do
		local d = math.sqrt(place.x * place.x + place.z * place.z)
		if d < E.ZONE_MIN then
			return nil, "Trop près de l'arbre"
		elseif d > E.ZONE_MAX then
			return nil, "Trop loin de l'arbre"
		end
		local dessous = occupe(place.cle)
		local plus = 0
		if dessous then
			if not (tourelle and dessous == "Socle") then
				return nil, "Il y a déjà quelque chose ici"
			end
			plus = E.collisions.Socle.Y
		end
		local h = Grille.hauteur(genre, place, tour)
		if not h or h < -0.5 then
			return nil, "Impossible de construire dans l'eau"
		end
		if y and math.abs(h + plus - y) > 2 then
			return nil, "Le sol n'est pas plat"
		end
		y = math.max(y or -math.huge, h + plus)
	end
	if y and encombre(id, Grille.cadre(id, i, j, y, tour)) then
		return nil, "Le décor gêne ici"
	end
	return y, nil
end

function Grille.cadre(id: string, i: number, j: number, y: number, tour: number): CFrame
	local places = Grille.places(id, i, j, tour)
	local milieu = places[(#places + 1) // 2]
	return CFrame.new(milieu.x, y, milieu.z) * CFrame.Angles(0, tour * math.pi / 2, 0)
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
