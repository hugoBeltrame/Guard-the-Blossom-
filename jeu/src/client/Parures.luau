--!strict
-- Ce que les joueurs montrent aux autres : la trace derrière eux et le titre au-dessus de leur tête.
-- Les effets des armes sont dans Armes, la couleur de la fleur dans Mort.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Parures = {}
local dossier = Instance.new("Folder")
dossier.Name = "Parures"
dossier.Parent = workspace

type Parure = { corps: Model, trace: string?, titre: string?, grains: ParticleEmitter?, ruban: Trail?, attaches: { Attachment }, panneau: BillboardGui? }
local parures: { [Player]: Parure } = {}

-- par trace : débit en marchant, vitesse, poids (négatif : ça monte), taille
local TRACES = {
	trace_petales = { 16, 2, -5, 0.45 }, trace_feuilles = { 14, 2, -7, 0.5 }, trace_bulles = { 14, 1, 5, 0.4 },
	trace_lucioles = { 12, 2, 1.5, 0.32 }, trace_braises = { 26, 3, 7, 0.42 }, trace_etoiles = { 22, 2, 0, 0.5 },
} :: { [string]: { number } }

local function enlever(j: Player)
	local p = parures[j]
	if p then
		if p.grains then
			p.grains:Destroy()
		end
		if p.ruban then
			p.ruban:Destroy()
		end
		if p.panneau then
			p.panneau:Destroy()
		end
		for _, a in p.attaches do
			a:Destroy()
		end
		parures[j] = nil
	end
end

local function mettre(j: Player, corps: Model, r: BasePart, trace: any, titre: any)
	local p: Parure = { corps = corps, trace = trace and trace.id, titre = titre and titre.id, grains = nil, ruban = nil, attaches = {}, panneau = nil }
	parures[j] = p
	if trace then
		local t = TRACES[trace.id]
		local bas, haut = Instance.new("Attachment"), Instance.new("Attachment")
		bas.Position, haut.Position = Vector3.new(0, -2.4, 0.6), Vector3.new(0, 0.4, 0.6)
		bas.Parent, haut.Parent = r, r
		p.attaches = { bas, haut }
		local couleurs = ColorSequence.new(Color3.fromHex(trace.tons[1]), Color3.fromHex(trace.tons[2]))
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color, e.Rate = couleurs, 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, t[4]), NumberSequenceKeypoint.new(1, t[4] * 0.3) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.8, 1.6), NumberRange.new(t[2] * 0.5, t[2]), Vector2.new(180, 180)
		e.Acceleration, e.Rotation, e.RotSpeed = Vector3.new(0, t[3], 0), NumberRange.new(0, 360), NumberRange.new(-160, 160)
		e.LightEmission, e.LightInfluence = 0, 1 -- jamais fluo
		e.Parent = bas
		p.grains = e
		if trace.brille then
			local l = Instance.new("Trail")
			l.Attachment0, l.Attachment1 = bas, haut
			l.Color, l.Lifetime = couleurs, 0.45
			l.Transparency = NumberSequence.new(0.65, 1)
			l.LightEmission, l.LightInfluence, l.FaceCamera = 0, 1, true
			l.Parent = r
			p.ruban = l
		end
	end
	if titre then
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
		p.panneau = g
	end
end

function Parures.avancer()
	for _, j in Players:GetPlayers() do
		local corps = j.Character
		local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		local visible = r ~= nil and h ~= nil and h.Health > 0 and not (corps :: Model):GetAttribute("Cache")
		local trace, titre = S.porte(j, "trace"), S.porte(j, "titre")
		local p = parures[j]
		if p and (not visible or p.corps ~= corps or p.trace ~= (trace and trace.id) or p.titre ~= (titre and titre.id)) then
			enlever(j)
			p = nil :: any
		end
		if visible and not p and (trace or titre) then
			mettre(j, corps :: Model, r :: BasePart, trace, titre)
			p = parures[j]
		end
		if p and p.grains then
			-- seulement quand il bouge
			local allure = ((r :: BasePart).AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			p.grains.Rate = if allure > 3 then TRACES[p.trace :: string][1] else 2
		end
	end
	for j in parures do
		if not j.Parent then
			enlever(j)
		end
	end
end

return Parures
