--!strict
-- Un double du personnage, animé avec les poses faites dans Blender (assets/joueur).
-- Le vrai corps est caché pendant ce temps : on peut le faire tomber et tourner sans jamais toucher à la physique.
local RunService = game:GetService("RunService")
local Modeles = require(script.Parent.Modeles)

local Pantin = {}
Pantin.__index = Pantin

type Lien = { nom: string, parent: number, piece: BasePart, c0: CFrame, c1: CFrame } -- parent 0 : la racine
export type Pantin = typeof(setmetatable({} :: {
	modele: Model,
	liens: { Lien },
	depart: { [string]: CFrame }, -- la pose du vrai corps au moment de la copie
	extras: { { piece: BasePart, hote: BasePart, decale: CFrame } }, -- cheveux, chapeaux
	hauteur: number, -- de ses pieds au centre de la racine
	echelle: number,
}, Pantin))

-- dans l'ordre : chaque pièce vient après celle qui la porte
local ARTICULATIONS = {
	{ "LowerTorso", "HumanoidRootPart", "Root" }, { "UpperTorso", "LowerTorso", "Waist" }, { "Head", "UpperTorso", "Neck" },
	{ "RightUpperArm", "UpperTorso", "RightShoulder" }, { "RightLowerArm", "RightUpperArm", "RightElbow" }, { "RightHand", "RightLowerArm", "RightWrist" },
	{ "LeftUpperArm", "UpperTorso", "LeftShoulder" }, { "LeftLowerArm", "LeftUpperArm", "LeftElbow" }, { "LeftHand", "LeftLowerArm", "LeftWrist" },
	{ "RightUpperLeg", "LowerTorso", "RightHip" }, { "RightLowerLeg", "RightUpperLeg", "RightKnee" }, { "RightFoot", "RightLowerLeg", "RightAnkle" },
	{ "LeftUpperLeg", "LowerTorso", "LeftHip" }, { "LeftLowerLeg", "LeftUpperLeg", "LeftKnee" }, { "LeftFoot", "LeftLowerLeg", "LeftAnkle" },
}
local BASSIN = 2.2 -- hauteur du bassin du mannequin de Blender, en studs

-- L'Humanoid du double rend son torse solide : il éjecterait le vrai joueur, qui est au même endroit.
-- On le remet traversé à chaque image, juste avant la physique.
local actifs: { [Pantin]: boolean } = {}
RunService.Stepped:Connect(function()
	for p in actifs do
		for _, l in p.liens do
			l.piece.CanCollide = false
		end
	end
end)

local function liens(corps: Model): { Lien }?
	local res: { Lien }, rang = {}, { HumanoidRootPart = 0 } :: { [string]: number }
	for i, a in ARTICULATIONS do
		local piece, parent = corps:FindFirstChild(a[1]) :: BasePart?, corps:FindFirstChild(a[2]) :: BasePart?
		local nom = a[3] .. "RigAttachment"
		local a0, a1 = parent and parent:FindFirstChild(nom) :: Attachment?, piece and piece:FindFirstChild(nom) :: Attachment?
		if not piece or not a0 or not a1 then
			return nil
		end
		res[i] = { nom = a[1], parent = rang[a[2]], piece = piece, c0 = a0.CFrame, c1 = a1.CFrame }
		rang[a[1]] = i
	end
	return res
end

-- La pose du moment, articulation par articulation
local function lire(corps: Model, l: { Lien }): { [string]: CFrame }
	local racine = corps:FindFirstChild("HumanoidRootPart") :: BasePart
	local res = {}
	for _, x in l do
		local porteur = if x.parent == 0 then racine else l[x.parent].piece
		res[x.nom] = (porteur.CFrame * x.c0):Inverse() * x.piece.CFrame * x.c1
	end
	return res
end

-- nil si ce n'est pas un corps R15 complet
function Pantin.creer(corps: Model, parent: Instance): Pantin?
	corps.Archivable = true
	local m = corps:Clone()
	local l = if m then liens(m) else nil
	local h = m and m:FindFirstChildOfClass("Humanoid")
	local racine = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not m or not l or not h or not racine then
		return nil
	end
	local membres: { [Instance]: boolean } = { [racine] = true }
	for _, x in l do
		membres[x.piece] = true
	end
	-- à quelle pièce du corps chaque accessoire est-il attaché ?
	local hotes: { [Instance]: BasePart } = {}
	for _, d in m:GetDescendants() do
		local j = d :: any
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			local a, b = j.Part0, j.Part1
			if a and b and membres[a] ~= membres[b] then
				if membres[a] then
					hotes[b] = a
				else
					hotes[a] = b
				end
			end
		end
	end
	local hauteur = h.HipHeight + racine.Size.Y / 2
	local self: Pantin = setmetatable({
		modele = m, liens = l, depart = lire(m, l), extras = {}, hauteur = hauteur, echelle = (hauteur + l[1].c0.Y) / BASSIN,
	}, Pantin) :: any
	local tete = m:FindFirstChild("Head") :: BasePart
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.LocalTransparencyModifier = 0
			if not membres[d] then
				local hote = hotes[d] or tete
				table.insert(self.extras, { piece = d, hote = hote, decale = hote.CFrame:ToObjectSpace(d.CFrame) })
			end
		elseif d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("WeldConstraint") or d:IsA("ParticleEmitter")
			or d:IsA("Trail") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	-- on garde l'Humanoid : c'est lui qui habille le corps
	h.EvaluateStateMachine = false
	h.RequiresNeck, h.BreakJointsOnDeath = false, false
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m.Name = "Double"
	m:SetAttribute("Cache", nil)
	m.Parent = parent
	actifs[self] = true
	return self
end

-- `sol` : sous ses pieds, tourné comme lui. `depuis` : une autre pose, mélangée selon `part` (1 : elle seule).
function Pantin.poser(self: Pantin, sol: CFrame, anim: string, t: number, depuis: { [string]: CFrame }?, part: number?)
	local pose = Modeles.pose("Corps", anim, t)
	local racine = sol * CFrame.new(0, self.hauteur, 0)
	local cadres: { CFrame }, pieces: { BasePart } = {}, {}
	for i, l in self.liens do
		local cf = pose[l.nom] or CFrame.identity
		if i == 1 then
			cf = CFrame.new(cf.Position * self.echelle) * cf.Rotation
		end
		if depuis and part and part > 0 then
			cf = cf:Lerp(depuis[l.nom], part)
		end
		cadres[i] = (if l.parent == 0 then racine else cadres[l.parent]) * l.c0 * cf * l.c1:Inverse()
		pieces[i] = l.piece
	end
	local n = #cadres
	for i, e in self.extras do
		local hote = CFrame.identity
		for k = 1, n do
			if pieces[k] == e.hote then
				hote = cadres[k]
			end
		end
		cadres[n + i], pieces[n + i] = hote * e.decale, e.piece
	end
	workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

-- La pose actuelle d'un vrai corps, pour finir l'animation exactement comme lui
function Pantin.lire(corps: Model): { [string]: CFrame }?
	local l = liens(corps)
	return if l and corps:FindFirstChild("HumanoidRootPart") then lire(corps, l) else nil
end

function Pantin.pieces(self: Pantin): { BasePart }
	local res = {}
	for _, l in self.liens do
		table.insert(res, l.piece)
	end
	return res
end

function Pantin.detruire(self: Pantin)
	actifs[self] = nil
	self.modele:Destroy()
end

return Pantin
