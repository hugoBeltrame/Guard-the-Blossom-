--!strict
-- La démarche des personnages, calculée à chaque image : respirer, marcher, courir, sauter, retomber.
-- Elle remplace celle de Roblox sans publier d'animation. Gestes pose ensuite l'arme et les coups par-dessus.
local Players = game:GetService("Players")

local Demarche = {}

export type Allure = {
	phase: number, -- avancée du pas, en radians
	temps: number,
	course: number, -- 0 : arrêté ; 1 : pleine course
	avant: number, -- part du déplacement vers l'avant (-1 : il recule) et vers la droite
	cote: number,
	air: number, -- 0 : au sol ; 1 : en l'air
	monte: number, -- 1 : il monte ; -1 : il tombe
	choc: number, -- genoux qui plient à l'atterrissage
	vchoc: number,
	vire: number, -- il se penche dans les virages
	coup: number, -- 1 pendant une attaque : le bas du corps s'ancre
}
export type Angles = { [string]: { number } } -- x, y, z en radians ; « Bassin » : la hauteur, en longueurs de jambe

function Demarche.neuve(): Allure
	return { phase = 0, temps = math.random() * 10, course = 0, avant = 1, cote = 0, air = 0, monte = 0, choc = 0, vchoc = 0, vire = 0, coup = 0 }
end

local sin, cos, max, min = math.sin, math.cos, math.max, math.min

-- Les angles de chaque articulation. X positif : la jambe ou le bras part devant, le buste part en arrière.
function Demarche.angles(a: Allure): Angles
	local p, t, c, air = a.phase, a.temps, a.course, a.air
	local sol = 1 - air
	local pas = min(1, c * 2.2) * sol -- la marche s'installe vite, puis grandit
	local grand = pas * (0.42 + 0.42 * c)
	local s, k = sin(p), cos(p)
	local repos = (1 - pas) * sol
	local souffle = sin(t * 1.9)
	local balance = sin(t * 0.7)

	-- au repos les genoux restent souples ; à l'atterrissage ils plient
	local plie = 0.1 * repos + min(1.1, max(0, a.choc)) + 0.22 * a.coup * repos
	local r: Angles = {}

	local function jambe(cote: string, signe: number)
		local ss, kk = s * signe, k * signe
		local hanche = grand * ss * a.avant + 0.12 * c * pas + plie
		local travers = grand * 0.8 * ss * a.cote
		-- le genou se lève quand la jambe revient devant
		local genou = -(0.12 + 0.18 * c) * pas - (0.5 + 1.15 * c) * pas * max(0, cos((if signe > 0 then p else p + math.pi) + 0.45)) ^ 1.2 - 2 * plie
		local pied = plie + 0.32 * pas * max(0, -kk) * max(0, -ss) + 0.18 * pas * max(0, ss)
		-- en l'air : une jambe repliée en montant, les deux qui cherchent le sol en tombant
		local haut, bas = max(0, a.monte), max(0, -a.monte)
		local ah = if signe > 0 then 0.95 * haut + 0.42 * bas else -0.25 * haut + 0.05 * bas
		local ag = if signe > 0 then -1.35 * haut - 0.6 * bas else -0.55 * haut - 0.85 * bas
		local bat = 0.12 * sin(t * 11 + signe) * bas
		r[cote .. "UpperLeg"] = { hanche + (ah + bat) * air, 0, travers + signe * (0.05 * repos + 0.1 * air) }
		r[cote .. "LowerLeg"] = { genou + (ag - bat) * air, 0, 0 }
		r[cote .. "Foot"] = { pied - 0.35 * air, 0, -signe * 0.05 * repos }
	end
	jambe("Right", 1)
	jambe("Left", -1)

	-- le bassin monte entre deux pas et tourne avec la jambe qui avance ; le buste tourne à l'inverse
	local rebond = -0.05 * cos(2 * p) * pas * (0.45 + 0.75 * c)
	local penche = -(0.05 + 0.16 * c) * pas * a.avant
	r.Bassin = { rebond - 0.02 * c * pas - (1 - cos(plie)), 0, 0 }
	r.LowerTorso = { penche * 0.45 - 0.25 * min(1, a.choc) + 0.08 * air * a.monte, 0.13 * s * pas * a.avant, 0.035 * k * pas + a.vire * 0.55 + 0.012 * balance * repos }
	r.UpperTorso = {
		penche * 0.7 + 0.022 * souffle * repos - 0.3 * min(1, a.choc) + 0.03 * cos(2 * p + 0.6) * pas - 0.1 * max(0, -a.monte) * air,
		-0.27 * s * pas * a.avant + 0.02 * balance * repos,
		-0.05 * k * pas + a.vire * 0.45 - 0.012 * balance * repos,
	}
	-- la tête reste droite et regarde devant elle
	r.Head = {
		-penche * 0.95 + 0.02 * sin(t * 1.9 - 0.7) * repos + 0.35 * min(1, a.choc) - 0.03 * cos(2 * p + 0.2) * pas + 0.1 * a.monte * air,
		0.12 * s * pas * a.avant + 0.09 * sin(t * 0.43) * repos,
		0.02 * k * pas - a.vire * 0.7,
	}
	local function bras(cote: string, signe: number)
		-- le bras suit la jambe d'en face, un peu en retard
		local va = -sin(p - 0.25) * signe
		local haut, bas = max(0, a.monte), max(0, -a.monte)
		local epaule = (0.35 + 0.6 * c) * va * pas * a.avant + 0.1 * c * pas + 0.03 * sin(t * 1.9 - 0.5) * repos - 0.35 * min(1, a.choc)
		local ecart = signe * (0.1 * repos + 0.015 * souffle * repos + (0.1 + 0.08 * c) * pas + 0.5 * min(1, a.choc))
		local moulin = 0.18 * sin(t * 13 + signe * 1.4) * bas
		r[cote .. "UpperArm"] = { epaule + (0.5 * haut - 0.15 * bas + moulin) * air, 0, ecart + signe * (0.55 * haut + 1.15 * bas) * air }
		r[cote .. "LowerArm"] = { 0.16 * repos + pas * (0.3 + 1.05 * c + 0.28 * va) + (0.5 * haut + 0.35 * bas) * air + 0.4 * min(1, a.choc), 0, 0 }
		r[cote .. "Hand"] = { 0.08 * repos + 0.12 * pas * va, 0, 0 }
	end
	bras("Right", 1)
	bras("Left", -1)
	return r
end

-- Fait avancer l'allure. `v` : la vitesse dans le repère du corps (x à droite, z derrière) ; `taille` : longueur des jambes en studs.
function Demarche.avancer(a: Allure, dt: number, v: Vector3, auSol: boolean, tourne: number, taille: number, coup: boolean)
	local function vers(x: number, but: number, vite: number): number
		return x + (but - x) * (1 - math.exp(-vite * dt))
	end
	local plat = math.sqrt(v.X * v.X + v.Z * v.Z)
	a.temps += dt
	a.course = vers(a.course, math.clamp(plat / (9 * taille), 0, 1.15), 12)
	if plat > 1 then
		a.avant, a.cote = vers(a.avant, -v.Z / plat, 12), vers(a.cote, v.X / plat, 12)
	end
	-- un pas complet couvre plus de terrain quand on court
	a.phase = (a.phase + plat * dt / (taille * (2.2 + 2.1 * min(1, a.course))) * math.pi * 2 * 0.86) % (math.pi * 2)
	if auSol and a.air > 0.6 and v.Y <= 1 then
		a.vchoc += math.clamp(-a.monte, 0.25, 1) * 7 -- le choc plie les genoux, un ressort les redresse
	end
	a.air = vers(a.air, if auSol then 0 else 1, if auSol then 22 else 14)
	a.monte = vers(a.monte, if auSol then a.monte * 0.9 else math.clamp(v.Y / 28, -1, 1), 12)
	a.vchoc += (-a.choc * 190 - a.vchoc * 19) * dt
	a.choc = math.clamp(a.choc + a.vchoc * dt, -0.05, 0.9)
	a.vire = vers(a.vire, math.clamp(tourne * 0.045, -0.2, 0.2) * min(1, a.course), 8)
	a.coup = vers(a.coup, if coup then 1 else 0, 14)
end

local suivis: { [Model]: { allure: Allure, relu: number, libre: boolean, sol: boolean, depuis: number } } = {}
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude
rayon.RespectCanCollide = true
local ARRET = { -- ici, Roblox garde la main
	[Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Physics] = true, [Enum.HumanoidStateType.Ragdoll] = true,
} :: { [Enum.HumanoidStateType]: boolean }

local function articulation(corps: Model, piece: string): any
	local p = corps:FindFirstChild(piece)
	return if p then p:FindFirstChildOfClass("Motor6D") or p:FindFirstChildOfClass("AnimationConstraint") else nil
end

-- Le balancement de l'arme tenue : elle vit avec le pas au lieu de rester figée
function Demarche.elan(corps: Model): CFrame
	local s = suivis[corps]
	if not s then
		return CFrame.identity
	end
	local a = s.allure
	local pas = min(1, a.course * 2.2) * (1 - a.air)
	return CFrame.Angles(0.13 * sin(a.phase - 0.4) * pas + 0.035 * sin(a.temps * 1.9 - 0.4) + 0.3 * a.air * a.monte - 0.3 * a.choc, 0.05 * cos(a.phase) * pas, 0.05 * cos(2 * a.phase) * pas)
end

-- À appeler juste après les animations de Roblox. `frappe` : ce corps est en train de donner un coup.
function Demarche.poser(dt: number, frappe: (Model) -> boolean)
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	local corpsLa: { [Model]: boolean } = {}
	local liste: { Instance } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(liste, j.Character)
		end
	end
	for _, c in liste do
		local corps = c :: Model
		local r = corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = corps:FindFirstChildOfClass("Humanoid")
		if not r or not h or h.RigType ~= Enum.HumanoidRigType.R15 or h.Health <= 0 or (r.Position - oeil).Magnitude > 220 then
			continue
		end
		corpsLa[corps] = true
		local s = suivis[corps]
		if not s then
			s = { allure = Demarche.neuve(), relu = 0, libre = true, sol = true, depuis = 0 }
			suivis[corps] = s
		end
		local t = os.clock()
		if t > s.relu then
			s.relu = t + 0.2
			-- une danse ou une emote garde la main
			s.libre = not ARRET[h:GetState()]
			local animateur = h:FindFirstChildOfClass("Animator")
			for _, piste in if animateur then animateur:GetPlayingAnimationTracks() else {} do
				if piste.Priority.Value >= Enum.AnimationPriority.Action.Value and piste.Priority ~= Enum.AnimationPriority.Core and piste.WeightTarget > 0.1 then
					s.libre = false
				end
			end
		end
		if not s.libre then
			continue
		end
		local jambe = max(0.5, h.HipHeight)
		rayon.FilterDescendantsInstances = liste
		local sol = workspace:Raycast(r.Position, Vector3.new(0, -(r.Size.Y / 2 + jambe + 0.9), 0), rayon) ~= nil
		-- une marche d'escalier n'est pas un saut
		if sol ~= s.sol then
			s.depuis += dt
			if sol or s.depuis > 0.07 then
				s.sol, s.depuis = sol, 0
			end
		else
			s.depuis = 0
		end
		local v = r.CFrame:VectorToObjectSpace(r.AssemblyLinearVelocity)
		Demarche.avancer(s.allure, dt, v, s.sol, r.AssemblyAngularVelocity.Y, jambe / 2, frappe(corps))
		local pose = Demarche.angles(s.allure)
		for nom, x in pose do
			if nom ~= "Bassin" then
				local art = articulation(corps, nom)
				if art then
					local cf = CFrame.Angles(x[1], x[2], x[3])
					art.Transform = if nom == "LowerTorso" then CFrame.new(0, pose.Bassin[1] * jambe, 0) * cf else cf
				end
			end
		end
	end
	for corps in suivis do
		if not corpsLa[corps] then
			suivis[corps] = nil
		end
	end
end

return Demarche
