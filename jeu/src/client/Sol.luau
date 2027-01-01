--!strict
-- Le sol sous un point, et la caméra qui ne passe jamais dessous.
-- Les collisions de la map et du lobby sont des pièces invisibles : la caméra de Roblox les traverse, on l'arrête nous-mêmes.
local Players = game:GetService("Players")

local Sol = {}

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude
rayon.RespectCanCollide = true
local relu = 0

-- Ni les joueurs, ni ce qui bouge
local function filtrer()
	if os.clock() < relu then
		return
	end
	relu = os.clock() + 0.5
	local ignore: { Instance } = {}
	for _, nom in { "Insectes", "VueInsectes", "Butin", "Compagnons", "Marchand" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(ignore, d)
		end
	end
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(ignore, j.Character)
		end
	end
	rayon.FilterDescendantsInstances = ignore
end

-- La hauteur du sol sous `p`, ou nil au-dessus du vide
function Sol.sous(p: Vector3, loin: number?): number?
	filtrer()
	local r = workspace:Raycast(p, Vector3.new(0, -(loin or 30), 0), rayon)
	return if r then r.Position.Y else nil
end

local MARGE = 0.7

-- À appeler à chaque image, après la caméra de Roblox : elle s'approche du joueur plutôt que de passer sous le sol
function Sol.camera(cam: Camera)
	if cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local vise, oeil = cam.Focus.Position, cam.CFrame.Position
	local trajet = oeil - vise
	local d = trajet.Magnitude
	if d < 1 then
		return
	end
	local k = 1
	-- jamais plus bas que le sol où se tient le joueur
	local sol = Sol.sous(vise, 60)
	if sol and oeil.Y < sol + MARGE and vise.Y > sol + MARGE then
		k = (vise.Y - sol - MARGE) / (vise.Y - oeil.Y)
	end
	-- ni derrière un sol plus haut que lui ; les murs, eux, ne comptent pas
	filtrer()
	local de, reste = vise, trajet * k
	for _ = 1, 4 do
		local r = workspace:Raycast(de, reste, rayon)
		if not r then
			break
		elseif r.Normal.Y > 0.5 then
			k = math.min(k, math.max(0, (r.Position - vise).Magnitude - MARGE) / d)
			break
		end
		local pas = trajet.Unit * 0.1
		reste -= r.Position - de + pas
		de = r.Position + pas
		if reste:Dot(trajet) <= 0 then
			break
		end
	end
	if k < 1 then
		cam.CFrame = cam.CFrame.Rotation + vise + trajet * math.max(k, 0.6 / d)
	end
end

return Sol
