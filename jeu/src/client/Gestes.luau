--!strict
-- Les gestes d'attaque des personnages R15, lus dans les KeyframeSequence de assets/arsenal/gestes.
-- Ils sont joués en bougeant les articulations nous-mêmes : aucune animation à publier sur Roblox.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Gestes = {}

type Pose = { [string]: CFrame }
type Geste = { temps: { number }, poses: { Pose }, duree: number }
local gestes: { [string]: Geste } = {}
local actifs: { [Model]: { geste: Geste, t: number } } = {}
local tenues: { [Model]: Pose } = {} -- la pose des bras tant que l'arme est en main

local DEUX_MAINS = { Recolte = true, Lourd = true, Estoc = true, Faux = true, TirArbalete = true, TirCanon = true } :: { [string]: boolean }
local TENDU = { TirArc = true, TirFronde = true } :: { [string]: boolean }

local lire: (string) -> Geste?
function lire(nom: string): Geste?
	if gestes[nom] then
		return gestes[nom]
	end
	local seq = (RS :: any).Gestes:FindFirstChild("Geste_" .. nom)
	if not seq then
		return nil
	end
	local cles = {}
	for _, k in seq:GetDescendants() do
		if k:IsA("Keyframe") then
			table.insert(cles, k)
		end
	end
	table.sort(cles, function(a: Keyframe, b: Keyframe)
		return a.Time < b.Time
	end)
	local g: Geste = { temps = {}, poses = {}, duree = 0 }
	for i, k in cles do
		local pose = {}
		for _, p in k:GetDescendants() do
			if p:IsA("Pose") and p.Weight > 0 then
				pose[p.Name] = p.CFrame
			end
		end
		g.temps[i], g.poses[i] = k.Time, pose
		g.duree = k.Time
	end
	-- Sur un corps en blocs, la main gauche ne peut pas rejoindre la droite : le bras passerait à travers le torse.
	-- Pour les armes à deux mains, il garde l'animation de marche ; pour l'arc et la fronde, il se tend devant pendant le tir.
	local modele = if TENDU[nom] then lire("Sort") else nil
	if modele or DEUX_MAINS[nom] then
		local tendu: Pose = if modele then modele.poses[math.ceil(#modele.poses * 0.55)] else {}
		for _, pose in g.poses do
			for _, piece in { "LeftUpperArm", "LeftLowerArm", "LeftHand" } do
				pose[piece] = tendu[piece]
			end
		end
	end
	gestes[nom] = g
	return g
end

function Gestes.jouer(corps: Model, nom: string)
	local g = lire(nom)
	if g and #g.temps > 1 then
		actifs[corps] = { geste = g, t = 0 }
	end
end

-- L'articulation qui porte une pièce du corps : Motor6D, ou AnimationConstraint sur les nouveaux avatars
local function articulation(corps: Model, piece: string): any
	local p = corps:FindFirstChild(piece)
	if not p then
		return nil
	end
	return p:FindFirstChildOfClass("Motor6D") or p:FindFirstChildOfClass("AnimationConstraint")
end

-- Sans ça, l'arme suit le balancement des bras de l'animation de marche et part dans tous les sens.
-- Chaque geste commence par la prise en main de son arme : on garde cette pose entre deux coups.
local LIBRE = CFrame.Angles(math.rad(69), math.rad(57), math.rad(-19)) -- bras gauche qui ne tient rien
function Gestes.tenir(corps: Model, nom: string?)
	local g = if nom then lire(nom) else nil
	local debut = g and g.poses[1]
	if not debut then
		tenues[corps] = nil
		return
	end
	local pose: Pose = { RightUpperArm = debut.RightUpperArm, RightLowerArm = debut.RightLowerArm, RightHand = debut.RightHand }
	local gauche = debut.LeftUpperArm
	if gauche and not TENDU[nom :: string] and select(2, (LIBRE:Inverse() * gauche):ToAxisAngle()) > 0.3 then
		pose.LeftUpperArm, pose.LeftLowerArm, pose.LeftHand = gauche, debut.LeftLowerArm, debut.LeftHand
	end
	tenues[corps] = pose
end

-- Le personnage sort du sol : seule son image monte, son corps physique est déjà en place.
-- Sans le faire tourner : sur les nouveaux avatars, ça ferait aussi tourner le corps physique
local SORTIE = 1.1
local sorties: { [Model]: number } = {}
function Gestes.sortir(corps: Model)
	sorties[corps] = 0
end

-- Après l'animation de marche, avant la physique : on remplace le haut du corps
RunService.Stepped:Connect(function(_, dt)
	for corps, t in sorties do
		t += dt
		sorties[corps] = if t < SORTIE and corps.Parent then t else nil :: any
		local art = articulation(corps, "LowerTorso")
		if art and t < SORTIE then
			local k = 1 - (1 - t / SORTIE) ^ 3
			art.Transform = CFrame.new(0, -7 * (1 - k), 0)
		end
	end
	for corps, pose in tenues do
		if not corps.Parent then
			tenues[corps] = nil
			continue
		end
		for nom, cf in pose do
			local art = articulation(corps, nom)
			if art then
				art.Transform = cf
			end
		end
	end
	for corps, a in actifs do
		a.t += dt
		local g = a.geste
		if a.t >= g.duree or not corps.Parent then
			actifs[corps] = nil
			continue
		end
		local k = 1
		while k < #g.temps - 1 and g.temps[k + 1] <= a.t do
			k += 1
		end
		local f = math.clamp((a.t - g.temps[k]) / (g.temps[k + 1] - g.temps[k]), 0, 1)
		local poids = math.min(1, a.t / 0.06, (g.duree - a.t) / 0.12)
		for nom, cf in g.poses[k] do
			local art = articulation(corps, nom)
			if art then
				local fin = g.poses[k + 1][nom] or cf
				art.Transform = art.Transform:Lerp(cf:Lerp(fin, f), poids)
			end
		end
	end
end)

return Gestes
