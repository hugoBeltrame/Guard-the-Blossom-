--!strict
-- La flèche du tuto : elle saute au-dessus du but, et une traînée de pétales y mène depuis le joueur, par un chemin où l'on peut marcher.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")

local Guide = {}
local but: Vector3? = nil
local trajet: { Vector3 } = {} -- les points du chemin, vide si on n'en a pas trouvé
local ROSE = Color3.fromHex("#ff8cf0")

local dossier = Instance.new("Folder")
dossier.Name = "Guide"
local pieces: { Part } = {}
local function piece(taille: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, ROSE, taille
	p.Parent = dossier
	return p
end
-- une flèche en pixels, pointe en bas
for i, l in { 1, 3, 5, 2, 2 } do
	pieces[i] = piece(Vector3.new(l, 1, 1))
end
local points: { Part } = {}
for i = 1, 14 do
	points[i] = piece(Vector3.one * 0.5)
end

local function racine(): BasePart?
	local c = Players.LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Le but est souvent au milieu d'un tronc ou d'une table : on cherche un endroit libre à côté, d'abord du nôtre
local function chercher(de: Vector3, a: Vector3): { Vector3 }
	local e = (de - a) * Vector3.new(1, 0, 1)
	local cote = if e.Magnitude > 0.1 then e.Unit else Vector3.zAxis
	for _, angle in { 0, 60, -60, 120, -120, 180 } do
		local chemin = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			chemin:ComputeAsync(de, a + CFrame.Angles(0, math.rad(angle), 0) * cote * 7 + Vector3.new(0, 2, 0))
		end)
		if ok and chemin.Status == Enum.PathStatus.Success then
			local t = {}
			for i, w in chemin:GetWaypoints() do
				t[i] = w.Position + Vector3.new(0, 1.5, 0)
			end
			return t
		end
	end
	return {}
end
task.spawn(function()
	while true do
		local b, r = but, racine()
		if b and r and (b - r.Position).Magnitude > 12 then
			local t = chercher(r.Position, b)
			if but == b then
				trajet = t
			end
		end
		task.wait(1)
	end
end)

function Guide.montrer(p: Vector3?)
	if p ~= but then
		trajet = {}
	end
	but = p
	dossier.Parent = if p then workspace else nil
end

function Guide.avancer(t: number)
	local b, r = but, racine()
	if not b then
		return
	end
	local haut = 13 + math.sin(t * 5) * 1.2
	for i, p in pieces do
		p.CFrame = CFrame.new(b + Vector3.new(0, haut + i, 0)) * CFrame.Angles(0, t * 1.5, 0)
	end
	if not r then
		return
	end
	local de = r.Position - Vector3.new(0, 1.5, 0)
	local loin = (b - r.Position).Magnitude
	-- on reprend le chemin au point le plus proche de nous
	local suite = { de }
	local proche, mieux = 0, math.huge
	for i, p in trajet do
		local d = (p - de).Magnitude
		if d < mieux then
			proche, mieux = i, d
		end
	end
	for i = proche + 1, #trajet do
		table.insert(suite, trajet[i])
	end
	if #suite == 1 then
		suite[2] = b + Vector3.new(0, 2, 0)
	end
	local total = 0
	for i = 2, #suite do
		total += (suite[i] - suite[i - 1]).Magnitude
	end
	local long = math.min(total, 34)
	for i, p in points do
		local d = ((i + t * 2.2) % #points) / #points * long
		local reste, k = d, 1
		while k < #suite - 1 and reste > (suite[k + 1] - suite[k]).Magnitude do
			reste -= (suite[k + 1] - suite[k]).Magnitude
			k += 1
		end
		local v = suite[k + 1] - suite[k]
		local pos = if v.Magnitude > 0.01 then suite[k] + v.Unit * math.min(reste, v.Magnitude) else suite[k]
		p.CFrame = CFrame.new(pos) * CFrame.Angles(t, t + i, 0)
		p.Transparency = if loin < 10 then 1 else 0.15 + 0.85 * (d / 34) ^ 2
	end
end

return Guide
