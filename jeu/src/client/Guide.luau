--!strict
-- La flèche du tuto : elle saute au-dessus du but, et une traînée de pétales y mène depuis le joueur.
local Players = game:GetService("Players")

local Guide = {}
local but: Vector3? = nil
local ROSE = Color3.fromHex("#ff8cf0")

local dossier = Instance.new("Folder")
dossier.Name = "Guide"
local pieces: { Part } = {}
local function piece(taille: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.Neon, ROSE, taille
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

function Guide.montrer(p: Vector3?)
	but = p
	dossier.Parent = if p then workspace else nil
end

function Guide.avancer(t: number)
	local b = but
	if not b then
		return
	end
	local haut = 13 + math.sin(t * 5) * 1.2
	for i, p in pieces do
		p.CFrame = CFrame.new(b + Vector3.new(0, haut + i, 0)) * CFrame.Angles(0, t * 1.5, 0)
	end
	local c = Players.LocalPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then
		local de = r.Position - Vector3.new(0, 1.5, 0)
		local e = b + Vector3.new(0, 2, 0) - de
		local long = math.min(e.Magnitude, 34)
		for i, p in points do
			local d = ((i + t * 2.2) % #points) / #points * long
			p.CFrame = CFrame.new(de + e.Unit * d) * CFrame.Angles(t, t + i, 0)
			p.Transparency = if e.Magnitude < 10 then 1 else 0.15 + 0.85 * (d / 34) ^ 2
		end
	end
end

return Guide
