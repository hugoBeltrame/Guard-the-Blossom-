--!strict
-- Le moteur d'animation : des mouvements (vers), des boucles et des secousses.
-- Tout s'arrête tout seul quand l'objet animé est détruit.
local RunService = game:GetService("RunService")

local Anim = {}

type Ease = (number) -> number

Anim.lineaire = function(x: number): number
	return x
end
Anim.sortie = function(x: number): number
	return 1 - (1 - x) ^ 3
end
Anim.entree = function(x: number): number
	return x ^ 3
end
Anim.doux = function(x: number): number
	return x * x * (3 - 2 * x)
end
Anim.elan = function(x: number): number -- dépasse puis revient
	local c = 1.9
	return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2
end
Anim.elastique = function(x: number): number
	if x <= 0 or x >= 1 then
		return math.clamp(x, 0, 1)
	end
	return 2 ^ (-9 * x) * math.sin((x * 9 - 0.75) * 2 * math.pi / 3) + 1
end
Anim.rebond = function(x: number): number
	local n, d = 7.5625, 2.75
	if x < 1 / d then
		return n * x * x
	elseif x < 2 / d then
		x -= 1.5 / d
		return n * x * x + 0.75
	elseif x < 2.5 / d then
		x -= 2.25 / d
		return n * x * x + 0.9375
	end
	x -= 2.625 / d
	return n * x * x + 0.984375
end

type Tache = { inst: Instance, fn: (number, number) -> boolean?, t: number }
local taches: { Tache } = {}

RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	local liste = taches
	taches = {}
	for _, x in liste do
		if x.inst.Parent then
			x.t += dt
			if not x.fn(x.t, dt) then
				table.insert(taches, x)
			end
		end
	end
end)

-- Appelle fn(temps, dt) à chaque image. Renvoyer true arrête la boucle.
function Anim.boucle(inst: Instance, fn: (number, number) -> boolean?)
	table.insert(taches, { inst = inst, fn = fn, t = 0 })
end

function Anim.apres(inst: Instance, delai: number, fn: () -> ())
	Anim.boucle(inst, function(t)
		if t >= delai then
			fn()
			return true
		end
		return false
	end)
end

local function melange(a: any, b: any, f: number): any
	if type(a) == "number" then
		return a + (b - a) * f
	end
	return a:Lerp(b, f)
end

local dernier = setmetatable({}, { __mode = "k" }) :: { [Instance]: { [string]: {} } }

-- Amène les propriétés de `inst` vers `cible`. Un nouveau mouvement remplace l'ancien.
function Anim.vers(inst: Instance, duree: number, cible: { [string]: any }, ease: Ease?, delai: number?, fin: (() -> ())?)
	local e: Ease = ease or Anim.sortie
	local attente = delai or 0
	local jeton = {}
	local props = dernier[inst] or {}
	dernier[inst] = props
	for p in cible do
		props[p] = jeton
	end
	local depart: { [string]: any }? = nil
	Anim.boucle(inst, function(t)
		if t < attente then
			return false
		end
		local d = depart
		if not d then
			d = {}
			for p in cible do
				d[p] = (inst :: any)[p]
			end
			depart = d
		end
		local f = duree > 0 and math.min(1, (t - attente) / duree) or 1
		local k = e(f)
		for p, v in cible do
			if props[p] == jeton then
				(inst :: any)[p] = if f >= 1 then v else melange((d :: any)[p], v, k)
			end
		end
		if f >= 1 then
			if fin then
				fin()
			end
			return true
		end
		return false
	end)
end

-- Fait apparaître un objet centré (AnchorPoint au milieu) en grossissant
function Anim.surgir(inst: GuiObject, delai: number?, duree: number?, ease: Ease?)
	local s = inst:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Scale = 0
	s.Parent = inst
	Anim.vers(s, duree or 0.35, { Scale = 1 }, ease or Anim.elan, delai)
end

-- Petit coup de zoom sur un objet centré
function Anim.pulser(inst: GuiObject, force: number?)
	local s = inst:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Scale = 1 + (force or 0.3)
	s.Parent = inst
	Anim.vers(s, 0.4, { Scale = 1 }, Anim.elan)
end

function Anim.secouer(inst: GuiObject, force: number, duree: number?)
	local base = inst.Position
	local d = duree or 0.35
	Anim.boucle(inst, function(t)
		if t >= d then
			inst.Position = base
			return true
		end
		local k = force * (1 - t / d)
		inst.Position = base + UDim2.fromOffset(math.sin(t * 70) * k, math.cos(t * 55) * k * 0.6)
		return false
	end)
end

return Anim
