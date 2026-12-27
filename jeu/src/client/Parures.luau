--!strict
-- Ce que les joueurs montrent aux autres : le titre au-dessus de leur tête.
-- Les compagnons sont dans Compagnons, les skins des armes sont dans Armes, la couleur de la fleur dans Mort.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Parures = {}
local dossier = Instance.new("Folder")
dossier.Name = "Parures"
dossier.Parent = workspace

type Parure = { corps: Model, titre: string, panneau: BillboardGui }
local parures: { [Player]: Parure } = {}

local function enlever(j: Player)
	local p = parures[j]
	if p then
		p.panneau:Destroy()
		parures[j] = nil
	end
end

local function mettre(j: Player, corps: Model, r: BasePart, titre: any)
	local tete = corps:FindFirstChild("Head") :: BasePart?
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace = UDim2.fromScale(9, 0.85), Vector3.new(0, 3.1, 0)
	g.LightInfluence, g.MaxDistance, g.Adornee = 0, 90, tete or r
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.Font, l.TextScaled, l.Text = Enum.Font.Arcade, true, titre.nom
	l.TextColor3, l.TextStrokeColor3, l.TextStrokeTransparency = Color3.fromHex(titre.tons[1]), Color3.fromHex("#1a0f2e"), 0
	l.Parent = g
	g.Parent = dossier
	parures[j] = { corps = corps, titre = titre.id, panneau = g }
end

function Parures.avancer()
	for _, j in Players:GetPlayers() do
		local corps = j.Character
		local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		local visible = r ~= nil and h ~= nil and h.Health > 0 and not (corps :: Model):GetAttribute("Cache")
		local titre = S.porte(j, "titre")
		local p = parures[j]
		if p and (not visible or p.corps ~= corps or p.titre ~= (titre and titre.id)) then
			enlever(j)
			p = nil :: any
		end
		if visible and not p and titre then
			mettre(j, corps :: Model, r :: BasePart, titre)
		end
	end
	for j in parures do
		if not j.Parent then
			enlever(j)
		end
	end
end

return Parures
