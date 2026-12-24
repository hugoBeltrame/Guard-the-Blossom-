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

function Grille.case(p: Vector3): (number, number)
	return math.floor(p.X / CASE), math.floor(p.Z / CASE)
end

function Grille.cle(i: number, j: number): string
	return i .. "," .. j
end

-- Cases occupées par une pièce : une seule, ou trois en ligne pour le portail
function Grille.cases(id: string, i: number, j: number, tour: number): { { number } }
	if Catalogue[id].objet ~= "Portail" then
		return { { i, j } }
	end
	if tour % 2 == 0 then
		return { { i - 1, j }, { i, j }, { i + 1, j } }
	end
	return { { i, j - 1 }, { i, j }, { i, j + 1 } }
end

function Grille.centre(i: number, j: number): (number, number)
	return (i + 0.5) * CASE, (j + 0.5) * CASE
end

-- Peut-on construire ici ? Renvoie la hauteur, ou nil et la raison.
function Grille.libre(id: string, i: number, j: number, tour: number, occupe: (string) -> string?): (number?, string?)
	local y: number? = nil
	local tourelle = Catalogue[id].famille == "tourelles"
	for _, c in Grille.cases(id, i, j, tour) do
		local x, z = Grille.centre(c[1], c[2])
		local d = math.sqrt(x * x + z * z)
		if d < E.ZONE_MIN then
			return nil, "Trop près de l'arbre"
		elseif d > E.ZONE_MAX then
			return nil, "Trop loin de l'arbre"
		end
		local dessous = occupe(Grille.cle(c[1], c[2]))
		local plus = 0
		if dessous then
			if not (tourelle and dessous == "Socle") then
				return nil, "Il y a déjà quelque chose ici"
			end
			plus = E.collisions.Socle.Y
		end
		local h = Grille.sol(x, z)
		if not h or h < -0.5 then
			return nil, "Impossible de construire dans l'eau"
		end
		if y and math.abs(h + plus - y) > 2 then
			return nil, "Le sol n'est pas plat"
		end
		y = math.max(y or -math.huge, h + plus)
	end
	return y, nil
end

function Grille.cadre(i: number, j: number, y: number, tour: number): CFrame
	local x, z = Grille.centre(i, j)
	return CFrame.new(x, y, z) * CFrame.Angles(0, tour * math.pi / 2, 0)
end

return Grille
