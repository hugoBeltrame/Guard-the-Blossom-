--!strict
-- Un joueur qui meurt devient un tas de pixels ; celui qui revient sort du sol. Les coéquipiers sont en surbrillance.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Effets = require(script.Parent.Effets)
local Gestes = require(script.Parent.Gestes)
local Sons = require(script.Parent.Sons)

local Mort = {}
Mort.retours = {} :: { [Player]: number } -- l'heure du retour de ceux qui sont tombés

local dossier = Instance.new("Folder")
dossier.Name = "Pixels"
dossier.Parent = workspace

type Pixel = { part: Part, pos: Vector3, vitesse: Vector3, angles: Vector3, tour: Vector3, depart: number, sol: number, repos: boolean }
type Tas = { pixels: { Pixel }, t: number }
local tas: { [Player]: Tas } = {}

local COTE, MAX = 0.46, 240

local function enlever(j: Player)
	local x = tas[j]
	if x then
		for _, p in x.pixels do
			p.part:Destroy()
		end
		tas[j] = nil
	end
end

local function tomber(j: Player, corps: Model)
	enlever(j)
	local pixels: { Pixel } = {}
	local params = RaycastParams.new()
	local exclus: { Instance } = { dossier }
	for _, q in Players:GetPlayers() do
		if q.Character then
			table.insert(exclus, q.Character)
		end
	end
	params.FilterDescendantsInstances = exclus
	local haut = -math.huge
	for _, m in corps:GetDescendants() do
		if m:IsA("BasePart") and m.Name ~= "HumanoidRootPart" and m.Parent == corps then
			local n = Vector3.new(math.max(1, math.round(m.Size.X / COTE)), math.max(1, math.round(m.Size.Y / COTE)), math.max(1, math.round(m.Size.Z / COTE)))
			local pas = m.Size / n
			for x = 1, n.X do
				for y = 1, n.Y do
					for z = 1, n.Z do
						-- l'intérieur ne se voit pas
						local bord = x == 1 or x == n.X or y == 1 or y == n.Y or z == 1 or z == n.Z
						if bord and #pixels < MAX then
							local cf = m.CFrame * CFrame.new((x - 0.5) * pas.X - m.Size.X / 2, (y - 0.5) * pas.Y - m.Size.Y / 2, (z - 0.5) * pas.Z - m.Size.Z / 2)
							local p = Instance.new("Part")
							p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
							p.Material, p.Size, p.CFrame = Enum.Material.SmoothPlastic, pas, cf
							local ton = 0.8 + 0.3 * math.random()
							p.Color = Color3.new(math.min(1, m.Color.R * ton), math.min(1, m.Color.G * ton), math.min(1, m.Color.B * ton))
							p.Parent = dossier
							local r = workspace:Raycast(cf.Position + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), params)
							haut = math.max(haut, cf.Position.Y)
							table.insert(pixels, {
								part = p, pos = cf.Position, angles = Vector3.zero,
								vitesse = Vector3.new(math.random() - 0.5, 0.4 + math.random() * 0.6, math.random() - 0.5) * 9,
								tour = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8)),
								depart = 0, sol = (if r then r.Position.Y else cf.Position.Y - 60) + COTE / 2, repos = false,
							})
						end
					end
				end
			end
		end
	end
	-- la tête s'effrite la première, les pieds en dernier
	for _, p in pixels do
		p.depart = 0.25 + (haut - p.pos.Y) * 0.14 + math.random() * 0.12
	end
	for _, m in corps:GetDescendants() do
		if m:IsA("BasePart") or m:IsA("Decal") then
			m.Transparency = 1
		end
	end
	tas[j] = { pixels = pixels, t = 0 }
	local r = corps:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then
		Sons.jouer("casse_pierre", r.Position, 0.8)
	end
end

local function revenir(corps: Model)
	local r = corps:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local h = corps:WaitForChild("Humanoid", 10) :: Humanoid?
	if not r or not h then
		return
	end
	Gestes.sortir(corps)
	-- la terre se soulève tant qu'il monte
	for i = 1, 6 do
		task.delay(0.05 + i * 0.16, function()
			if r.Parent then
				local pied = r.Position - Vector3.new(0, h.HipHeight + r.Size.Y / 2 - 0.4, 0)
				Effets.eclats(pied, Color3.fromHex(if i % 2 == 0 then "#7a4a2c" else "#58b83a"), 7, 26)
				if i == 1 then
					Sons.jouer("casse_bois", pied, 0.7)
				elseif i == 6 then
					Effets.eclats(pied + Vector3.new(0, 2, 0), Color3.fromHex("#ff9fe0"), 16, 34, true)
					Sons.jouer("soin", pied)
				end
			end
		end)
	end
end

-- `surMort` : prévenu quand c'est nous
function Mort.commencer(surMort: () -> ())
	local function suivre(j: Player)
		local function corps(c: Model)
			enlever(j)
			Mort.retours[j] = nil
			task.spawn(revenir, c)
			local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
			if not h then
				return
			end
			h.BreakJointsOnDeath = false
			h.Died:Connect(function()
				if j.Character == c then
					Mort.retours[j] = os.clock() + E.RETOUR
					tomber(j, c)
					if j == Players.LocalPlayer then
						surMort()
					end
				end
			end)
		end
		j.CharacterAdded:Connect(corps)
		if j.Character then
			task.spawn(corps, j.Character)
		end
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
	Players.PlayerRemoving:Connect(function(j)
		enlever(j)
		Mort.retours[j] = nil
	end)
end

function Mort.avancer(dt: number)
	for j, x in tas do
		x.t += dt
		if x.t > E.RETOUR + 1 then
			enlever(j)
			continue
		end
		local fond = math.clamp((E.RETOUR - x.t) / 0.6, 0.02, 1) -- le tas s'enfonce juste avant le retour
		for _, p in x.pixels do
			if x.t < p.depart then
				continue
			end
			if not p.repos then
				p.vitesse -= Vector3.new(0, 62 * dt, 0)
				p.pos += p.vitesse * dt
				p.angles += p.tour * dt
				if p.pos.Y < p.sol then
					p.pos = Vector3.new(p.pos.X, p.sol, p.pos.Z)
					if math.abs(p.vitesse.Y) < 7 then
						p.repos = true
						p.angles = Vector3.new(0, p.angles.Y, 0)
					end
					p.vitesse = Vector3.new(p.vitesse.X * 0.5, -p.vitesse.Y * 0.32, p.vitesse.Z * 0.5)
				end
				p.part.CFrame = CFrame.new(p.pos) * CFrame.Angles(p.angles.X, p.angles.Y, p.angles.Z)
			end
			if fond < 1 then
				p.part.Size = Vector3.one * COTE * fond
			end
		end
	end
end

------------------------------------------------------------ coéquipiers
local lueurs: { [Player]: Highlight } = {}
function Mort.eclairer(enJeu: boolean)
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local voir = enJeu and j ~= Players.LocalPlayer and c ~= nil and h ~= nil and h.Health > 0
		local l = lueurs[j]
		if voir and not l then
			l = Instance.new("Highlight")
			l.FillColor, l.OutlineColor = Color3.fromHex("#ff9ff0"), Color3.fromHex("#ffe58a")
			l.FillTransparency, l.OutlineTransparency = 0.75, 0
			l.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- on les voit aussi derrière un mur
			l.Parent = dossier
			lueurs[j] = l
		end
		if l then
			l.Enabled = voir
			if voir then
				l.Adornee = c
			end
		end
	end
	for j, l in lueurs do
		if not j.Parent then
			l:Destroy()
			lueurs[j] = nil
		end
	end
end

return Mort
