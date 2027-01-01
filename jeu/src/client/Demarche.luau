--!strict
-- La démarche des personnages : se tenir debout, marcher, courir, sauter, retomber.
-- Les mouvements sont posés dans Blender (assets/joueur/src/deplacements.py) et rangés dans Pas ; ici, on les mélange selon la vitesse.
-- Rien à publier sur Roblox. Gestes pose ensuite l'arme et les coups par-dessus.
local Players = game:GetService("Players")
local Pas = require(script.Parent.Pas)

local Demarche = {}

export type Allure = {
	phase: number, -- avancée du pas, de 0 à 1 ; 0 : le talon droit touche le sol
	temps: number,
	vitesse: number, -- lissée, pour une jambe de 2 studs
	marche: number, -- 0 : debout ; 1 : il avance
	course: number, -- 0 : il marche ; 1 : il court
	angle: number, -- où il va par rapport à son regard : 0 devant ; les hanches tournent vers là
	sens: number, -- -1 : il recule, le pas se joue à l'envers
	air: number, -- 0 : au sol ; 1 : en l'air
	monte: number, -- 1 : il monte ; -1 : il tombe
	elance: number, -- 1 : saut en courant ; 0 : saut sur place
	miroir: boolean, -- quelle jambe mène le saut
	choc: number, -- ce que les jambes plient à l'atterrissage, en part de leur longueur
	vchoc: number,
	vire: number, -- il se penche dans les virages
	pousse: number, -- il se penche quand il démarre, et se redresse quand il freine
	coup: number, -- 1 pendant une attaque : le bas du corps s'ancre
}
export type Angles = { [string]: { number } } -- x, y, z en radians ; « Bassin » : son décalage, en longueurs de jambe

function Demarche.neuve(): Allure
	return { phase = 0, temps = math.random() * 8, vitesse = 0, marche = 0, course = 0, angle = 0, sens = 1, air = 0, monte = 0, elance = 0, miroir = false,
		choc = 0, vchoc = 0, vire = 0, pousse = 0, coup = 0 }
end

local sin, max, min, abs, clamp = math.sin, math.max, math.min, math.abs, math.clamp
local OS = { "Bassin", "LowerTorso", "UpperTorso", "Head", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
	"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand" }
local EN_FACE: { [string]: string } = {}
for _, os in OS do
	EN_FACE[os] = if string.find(os, "^Right") then "Left" .. string.sub(os, 6) elseif string.find(os, "^Left") then "Right" .. string.sub(os, 5) else os
end

local JAMBES: { [string]: boolean } = { RightUpperLeg = true, RightLowerLeg = true, RightFoot = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true }

-- La part du pas où un pied reste au sol : longue en marchant, courte en courant
local function appui(course: number): number
	return Pas.Marche.appui + (Pas.Course.appui - Pas.Marche.appui) * course
end

-- Le chemin du pied qui se pose à la phase `depart` : son avance, sa garde au sol (en longueurs de jambe) et son angle.
-- Posé, il recule avec le sol. Marche et course se mélangent toujours pied posé avec pied posé.
function Demarche.pied(a: Allure, depart: number): (number, number, number)
	local p, long = (a.phase - depart) % 1, appui(a.course)
	local q = if p < long then p / long / 2 else 0.5 + (p - long) / (1 - long) / 2
	local function lire(clip: any): (number, number, number)
		local n: number, t: { number } = clip.images, clip.Pied
		local k = min(math.floor(q * n), n - 1)
		local f, i, j = q * n - k, k * 3, (k + 1) % n * 3
		return t[i + 1] + (t[j + 1] - t[i + 1]) * f, t[i + 2] + (t[j + 2] - t[i + 2]) * f, t[i + 3] + (t[j + 3] - t[i + 3]) * f
	end
	local x1, h1, t1 = lire(Pas.Marche)
	local x2, h2, t2 = lire(Pas.Course)
	local c, m = a.course, a.marche / 1000
	-- debout, les deux pieds restent à plat, l'un un peu devant l'autre
	return (x1 + (x2 - x1) * c) * m + (if depart == 0 then 0.06 else -0.05) * (1 - a.marche), (h1 + (h2 - h1) * c) * m, (t1 + (t2 - t1) * c) * m
end

-- Ce que chaque pied porte du corps, droite puis gauche : de 0 (en l'air) à 1. En marchant, l'un passe le relais à l'autre.
function Demarche.porte(a: Allure): (number, number)
	local long = appui(a.course)
	local function un(depart: number): number
		local p = (a.phase - depart) % 1
		local x = clamp(min(p, long - p) / 0.1, 0, 1)
		return x * x * (3 - 2 * x)
	end
	return un(0), un(0.5)
end

-- Ajoute à `r` la pose du mouvement à l'instant `u`, avec ce poids. `boucle` : la dernière image rejoint la première.
-- `jambes` : le poids des jambes ; au sol elles n'en ont pas, elles suivent le chemin des pieds (voir poserJambes).
local function ajouter(r: Angles, clip: any, u: number, poids: number, boucle: boolean, miroir: boolean?, jambes: number?)
	if poids <= 0.001 and (jambes or 0) <= 0.001 then
		return
	end
	local n: number = clip.images
	local x = if boucle then u % 1 * n else clamp(u, 0, 1) * (n - 1)
	local k = min(math.floor(x), n - 1)
	local f = x - k
	local a, b = k * 3, (if boucle then (k + 1) % n else min(k + 1, n - 1)) * 3
	for _, os in OS do
		local force = if JAMBES[os] then jambes or 0 else poids
		if force <= 0 then
			continue
		end
		local t: { number } = clip[if miroir then EN_FACE[os] else os]
		local q = r[os]
		local cote = if miroir then -1 else 1 -- dans un miroir, seul le balancement d'avant en arrière garde son sens
		local p = force / 1000
		q[1] += (t[a + 1] + (t[b + 1] - t[a + 1]) * f) * p * (if os == "Bassin" then cote else 1)
		q[2] += (t[a + 2] + (t[b + 2] - t[a + 2]) * f) * p * (if os == "Bassin" then 1 else cote)
		q[3] += (t[a + 3] + (t[b + 3] - t[a + 3]) * f) * p * cote
	end
end

-- Les angles de chaque articulation. X positif : la jambe ou le bras part devant, le buste part en arrière.
function Demarche.angles(a: Allure): Angles
	local r: Angles = {}
	for _, os in OS do
		r[os] = { 0, 0, 0 }
	end
	local sol = 1 - a.air
	local marche = a.marche * sol
	ajouter(r, Pas.Repos, a.temps / 8, (1 - a.marche) * sol, true)
	ajouter(r, Pas.Marche, a.phase, marche * (1 - a.course), true)
	ajouter(r, Pas.Course, a.phase, marche * a.course, true)
	local u = (1 - a.monte) / 2
	ajouter(r, Pas.Saut, u, a.air * (1 - a.elance), false, a.miroir, 1 - a.elance)
	ajouter(r, Pas.SautCourse, u, a.air * a.elance, false, a.miroir, a.elance)

	-- il va de côté : les hanches et les jambes tournent vers là, le buste et la tête regardent devant
	local tour = -a.angle * a.marche
	r.LowerTorso[2] += tour
	r.UpperTorso[2] -= tour * 0.72
	r.Head[2] -= tour * 0.28
	if a.sens < 0 then
		-- à reculons, on ne se penche pas en avant
		r.UpperTorso[1] += 0.16 * marche
		r.Head[1] -= 0.1 * marche
	end

	-- démarrer, freiner, tourner : tout le corps se penche depuis les pieds, la tête reste droite
	local penche, vire = a.pousse * sol, a.vire * sol
	r.LowerTorso[1] -= penche * 0.5
	r.UpperTorso[1] -= penche * 0.6
	r.Head[1] += penche * 0.8
	r.LowerTorso[3] += vire * 0.7
	r.UpperTorso[3] += vire * 0.5
	r.Head[3] -= vire * 0.9
	for _, cote in { "Right", "Left" } do
		r[cote .. "UpperLeg"][1] += penche * 0.5
	end

	-- plier les jambes sans que les pieds quittent le sol
	local plie = clamp(a.choc + 0.05 * a.coup * (1 - a.marche), 0, 0.42) * (0.35 + 0.65 * sol)
	if plie > 0.001 then
		local h = math.acos(1 - plie)
		r.Bassin[2] -= plie
		r.LowerTorso[1] -= h * 0.22
		r.UpperTorso[1] -= h * 0.3
		r.Head[1] += h * 0.35
		for i, cote in { "Right", "Left" } do
			local s = if i == 1 then 1 else -1
			r[cote .. "UpperLeg"][1] += h * 1.22
			r[cote .. "LowerLeg"][1] -= h * 2
			r[cote .. "Foot"][1] += h
			r[cote .. "UpperArm"][1] -= h * 0.35
			r[cote .. "UpperArm"][3] += s * h * 0.45
			r[cote .. "LowerArm"][1] += h * 0.3
		end
	end
	-- pendant la chute, les bras cherchent l'équilibre
	local chute = max(0, -a.monte - 0.3) * a.air
	r.RightUpperArm[1] += 0.25 * sin(a.temps * 12) * chute
	r.LeftUpperArm[1] += 0.25 * sin(a.temps * 12 + 2.2) * chute
	return r
end

-- Combien de pas complets par seconde : le pied d'appui recule aussi vite que le sol, il ne patine pas.
-- En courant, le pas s'allonge (on vole d'un pied à l'autre) au lieu de mouliner.
local function cadence(v: number, course: number): number
	local pas = (Pas.Marche.foulee + (Pas.Course.foulee - Pas.Marche.foulee) * course) / appui(course) * 2
	return min(3, v / pas)
end

-- Fait avancer l'allure. `v` : la vitesse dans le repère du corps (x à droite, z derrière) ; `taille` : 1 pour une jambe de 2 studs.
function Demarche.avancer(a: Allure, dt: number, v: Vector3, auSol: boolean, tourne: number, taille: number, coup: boolean)
	local function vers(x: number, but: number, vite: number): number
		return x + (but - x) * (1 - math.exp(-vite * dt))
	end
	local plat = math.sqrt(v.X * v.X + v.Z * v.Z)
	a.temps += dt
	local avant = a.vitesse
	a.vitesse = vers(a.vitesse, plat / taille, 14)
	a.marche = vers(a.marche, clamp(plat / taille / 4, 0, 1), if plat > 1 then 14 else 9)
	a.course = vers(a.course, clamp((plat / taille - 5) / 13, 0, 1), 9)
	if plat > 1 then
		local but = math.atan2(v.X, -v.Z)
		-- plus d'un quart de tour : il recule, et les hanches tournent de l'autre côté
		if abs(but) > (if a.sens < 0 then 1.7 else 2) then
			a.sens = -1
			but -= math.sign(but) * math.pi
		else
			a.sens = 1
		end
		a.angle = vers(a.angle, clamp(but, -1.25, 1.25), 12)
	else
		a.angle = vers(a.angle, 0, 8)
	end
	if auSol then
		a.phase = (a.phase + cadence(a.vitesse, a.course) * a.sens * dt) % 1
	end
	a.pousse = vers(a.pousse, if auSol then clamp((a.vitesse - avant) / max(dt, 1 / 240) * 0.0035, -0.2, 0.22) * (if a.sens < 0 then -1 else 1) else 0, 7)

	if not auSol and a.air < 0.15 then
		a.elance = clamp((a.vitesse - 5) / 9, 0, 1)
		a.miroir = a.phase > 0.25 and a.phase < 0.75 -- la jambe qui passait devant mène le saut
	end
	if auSol and a.air > 0.6 and v.Y <= 1 then
		a.vchoc += clamp(-a.monte, 0.3, 1) * (if a.vitesse > 8 then 2.4 else 4.2) -- le choc plie les jambes, un ressort les redresse
		a.phase = if a.miroir then 0.5 else 0 -- il repart sur le pied qui touche
	end
	a.air = vers(a.air, if auSol then 0 else 1, if auSol then 20 else 16)
	a.monte = if auSol then vers(a.monte, a.monte * 0.9, 12) else vers(a.monte, clamp(v.Y / 42, -1, 1), 16)
	a.vchoc += (-a.choc * 170 - a.vchoc * 17) * dt
	a.choc = clamp(a.choc + a.vchoc * dt, -0.02, 0.42)
	a.vire = vers(a.vire, clamp(tourne * 0.035, -0.2, 0.2) * min(1, a.vitesse / 14), 8)
	a.coup = vers(a.coup, if coup then 1 else 0, 14)
end

local suivis: { [Model]: { allure: Allure, relu: number, libre: boolean, sol: boolean, depuis: number, ecart: number } } = {}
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

-- Les deux bouts d'une articulation : sur la pièce du dessus, et sur celle du dessous
local function bouts(art: any): (CFrame?, CFrame?)
	if art:IsA("Motor6D") then
		return art.C0, art.C1
	end
	local a, b = art.Attachment0, art.Attachment1
	return if a then a.CFrame else nil, if b then b.CFrame else nil
end

-- Un os de la jambe vu de côté : sa longueur, et l'angle qu'il fait avec sa pièce
local function os2(haut: CFrame, bas: CFrame): (number, number)
	local d = bas.Position - haut.Position
	return math.sqrt(d.Y * d.Y + d.Z * d.Z), math.atan2(-d.Z, -d.Y)
end

-- Plie les vraies jambes de ce corps pour que ses pieds suivent leur chemin sur le sol (à la hauteur `sol` sous la racine).
-- Le bassin descend s'il le faut pour qu'un pied posé reste posé. En l'air, les jambes reprennent la pose du saut.
function Demarche.poserJambes(art: (string) -> any, tailles: (string) -> Vector3, poses: { [string]: CFrame }, sol: number, jambe: number, a: Allure)
	local bassin = art("LowerTorso")
	if not bassin then
		return
	end
	local b0, b1 = bouts(bassin)
	if not b0 or not b1 then
		return
	end
	local tronc = b0 * poses.LowerTorso * b1:Inverse()
	local libre = max(0, (a.air - 0.35) / 0.65) ^ 2 -- dès qu'il touche, les pieds retrouvent vite le sol
	local cap = CFrame.Angles(0, -a.angle * a.marche, 0)
	local portes = { Demarche.porte(a) }
	local liste: { any } = {}
	local descend = 0
	for i, cote in { "Right", "Left" } do
		local ah, ag, ac = art(cote .. "UpperLeg"), art(cote .. "LowerLeg"), art(cote .. "Foot")
		if not ah or not ag or not ac then
			return
		end
		local h0, h1 = bouts(ah)
		local g0, g1 = bouts(ag)
		local c0, c1 = bouts(ac)
		if not h0 or not h1 or not g0 or not g1 or not c0 or not c1 then
			return
		end
		local cuisse, biaisCuisse = os2(h1, g0)
		local tibia, biaisTibia = os2(g1, c0)
		local demi = tailles(cote .. "Foot") / 2
		local talon, pointe, haut = max(0.05, demi.Z - c1.Z), max(0.05, demi.Z + c1.Z), demi.Y + c1.Y
		local x, h, angle = Demarche.pied(a, if i == 1 then 0 else 0.5)
		x, h = x * jambe, h * jambe
		-- le pied roule sur son talon, puis sur sa pointe, sans glisser
		local t = abs(angle)
		local s, c = sin(t), math.cos(t)
		local avance, monte
		if angle >= 0 then
			avance, monte = x - talon + talon * c - haut * s, h + talon * s + haut * c
		else
			avance, monte = x + pointe - pointe * c + haut * s, h + pointe * s + haut * c
		end
		local hanche = (tronc * h0).Position
		local cheville = cap * Vector3.new(h0.X * (0.95 - 0.35 * a.course * a.marche), 0, -avance) + Vector3.new(0, sol + monte, 0)
		local long = (cuisse + tibia) * 0.995
		local e = (cheville - hanche) * Vector3.new(1, 0, 1)
		local porte = portes[i] * a.marche + 1 - a.marche
		descend = max(descend, (hanche.Y - cheville.Y - math.sqrt(max(0.04, long * long - e:Dot(e)))) * porte)
		liste[i] = { cote = cote, h0 = h0, h1 = h1, g0 = g0, g1 = g1, c0 = c0, c1 = c1, cuisse = cuisse, tibia = tibia, bc = biaisCuisse, bt = biaisTibia,
			cheville = cheville, angle = angle, long = long }
	end
	local baisse = CFrame.new(0, -min(descend, 0.5 * jambe) * (1 - a.air), 0)
	poses.LowerTorso = baisse * poses.LowerTorso
	tronc = baisse * tronc
	for i, l in liste do
		local depart = tronc * l.h0
		local d = l.cheville - depart.Position
		local long = clamp(d.Magnitude, abs(l.cuisse - l.tibia) + 0.05, l.long)
		local vers = d.Unit
		local droite = vers:Cross(cap.LookVector).Unit
		-- le triangle hanche, genou, cheville : le genou part devant
		local ouvre = math.acos(clamp((l.cuisse ^ 2 + long ^ 2 - l.tibia ^ 2) / (2 * l.cuisse * long), -1, 1))
		local plie = math.pi - math.acos(clamp((l.cuisse ^ 2 + l.tibia ^ 2 - long ^ 2) / (2 * l.cuisse * l.tibia), -1, 1))
		local plan = CFrame.fromMatrix(Vector3.zero, droite, -vers)
		local cuisse = plan * CFrame.Angles(ouvre - l.bc, 0, 0)
		local tibia = plan * CFrame.Angles(ouvre - plie - l.bt, 0, 0)
		local pied = cap * CFrame.Angles(0, (if i == 1 then -1 else 1) * 0.07 * (1 - a.course), 0) * CFrame.Angles(l.angle, 0, 0)
		local function poser(nom: string, haut: CFrame, monde: CFrame, bas: CFrame)
			poses[nom] = (haut.Rotation:Inverse() * monde * bas.Rotation):Lerp(poses[nom], libre)
		end
		poser(l.cote .. "UpperLeg", depart, cuisse, l.h1)
		poser(l.cote .. "LowerLeg", cuisse * l.g0, tibia, l.g1)
		poser(l.cote .. "Foot", tibia * l.c0, pied, l.c1)
	end
end

-- Le balancement de l'arme tenue : le bras suit le pas, en plus calme, au lieu de rester figé
function Demarche.elan(corps: Model): CFrame
	local s = suivis[corps]
	if not s then
		return CFrame.identity
	end
	local a = s.allure
	local pas = a.marche * (1 - a.air)
	local tau = math.pi * 2
	local k = 0.1 + 0.12 * a.course
	return CFrame.Angles(
		-k * math.cos(tau * (a.phase - 0.88)) * pas + 0.03 * sin(a.temps * 2.36 - 0.8) * (1 - pas) + 0.25 * a.air * a.monte - 0.5 * a.choc,
		0.06 * math.cos(tau * (a.phase - 0.35)) * pas,
		0.045 * math.cos(2 * tau * (a.phase - 0.1)) * pas * (0.4 + 0.6 * a.course)
	)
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
			s = { allure = Demarche.neuve(), relu = 0, libre = true, sol = true, depuis = 0, ecart = 0 }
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
		local touche = workspace:Raycast(r.Position, Vector3.new(0, -(r.Size.Y / 2 + jambe + 0.9), 0), rayon)
		local sol = touche ~= nil
		-- le corps descend un peu à l'atterrissage et monte par à-coups dans un escalier : les pieds suivent le vrai sol, en douceur
		local ecart = if touche then clamp(touche.Position.Y - r.Position.Y + r.Size.Y / 2 + jambe, -0.3, 0.6) else 0
		s.ecart += (ecart - s.ecart) * (1 - math.exp(-(if s.allure.air > 0.3 then 60 else 25) * dt))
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
		local poses: { [string]: CFrame } = {}
		for nom, x in pose do
			if nom ~= "Bassin" then
				poses[nom] = CFrame.Angles(x[1], x[2], x[3])
			end
		end
		poses.LowerTorso = CFrame.new(pose.Bassin[1] * jambe, pose.Bassin[2] * jambe, 0) * poses.LowerTorso
		Demarche.poserJambes(function(nom)
			return articulation(corps, nom)
		end, function(nom)
			local p = corps:FindFirstChild(nom) :: BasePart?
			return if p then p.Size else Vector3.one
		end, poses, -r.Size.Y / 2 - jambe + s.ecart, jambe, s.allure)
		for nom, cf in poses do
			local art = articulation(corps, nom)
			if art then
				art.Transform = cf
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
