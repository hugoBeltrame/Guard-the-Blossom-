--!strict
-- Un arbre plie à chaque coup de hache, puis bascule et tombe pour de vrai. Un rocher tremble, puis se fend en deux.
-- Entre deux coups ils rétrécissent un peu. Le serveur met à jour deux attributs du modèle : Reste (de 1 à 0) et Epuise.
-- La map n'est jamais bougée : on cache l'objet et on anime son double.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)

local Recolte = {}
local PETIT = 0.72 -- taille juste avant le dernier coup
local LOIN = 190 -- plus loin que ça, personne ne voit les doubles

type Suivi = { k: number, but: number, choc: number, epuise: boolean }
local suivis: { [Instance]: Suivi } = {} -- seulement ceux qui bougent en ce moment
local tailles: { [Instance]: number } = {}
local restes: { [Instance]: number } = {}
local caches: { [Instance]: boolean } = {} -- ceux qu'on ne voit plus, jusqu'à ce qu'ils repoussent
local MapBuilder: any

local function voiler(m: Instance, oui: boolean)
	for _, p in m:GetDescendants() do
		-- pas Transparency : c'est la cendre qui la règle
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if oui then 1 else 0
			p.CastShadow = not oui and p.Name ~= "Hitbox"
		end
	end
end

local function cacher(m: Instance, oui: boolean)
	caches[m] = if oui then true else nil
	voiler(m, oui)
end

------------------------------------------------------------ les doubles
type Morceau = { p: BasePart, loc: CFrame, taille: Vector3, haut: number, feuille: boolean, cote: number }
type Double = {
	genre: string, -- "coup", "chute" ou "fend"
	tag: string,
	dossier: Model,
	morceaux: { Morceau },
	pied: CFrame, -- au sol, tourné comme l'objet
	axe: Vector3, -- il penche autour de cet axe, à l'opposé du joueur
	angle: number, vitesse: number,
	t: number,
	k: number, -- échelle de l'objet quand on l'a copié
	haut: number, large: number,
	pose: number?, -- depuis quand il est par terre
}
local doubles: { [Instance]: Double } = {}
local dossier = Instance.new("Folder")
dossier.Name = "Recoltes"
dossier.Parent = workspace

local COULEURS = { Bois = "#a9653a", Pierre = "#b1abc7" } :: { [string]: string }

local function oublier(m: Instance)
	local d = doubles[m]
	if d then
		d.dossier:Destroy()
		doubles[m] = nil
	end
end

-- Le joueur le plus proche est celui qui frappe : l'arbre penche de l'autre côté
local function fuite(pos: Vector3): Vector3
	local mieux, dir = 40, Vector3.new(math.sin(pos.X), 0, math.cos(pos.X))
	for _, j in Players:GetPlayers() do
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local e = (pos - r.Position) * Vector3.new(1, 0, 1)
			if e.Magnitude > 0.3 and e.Magnitude < mieux then
				mieux, dir = e.Magnitude, e.Unit
			end
		end
	end
	return dir
end

local function doubler(m: Instance, tag: string, genre: string, k: number): Double?
	local pos = m:GetAttribute("Pied") :: Vector3?
	if not pos or (workspace.CurrentCamera.CFrame.Position - pos).Magnitude > LOIN then
		return nil
	end
	oublier(m)
	local d: Double = {
		genre = genre, tag = tag, dossier = Instance.new("Model"), morceaux = {}, pied = CFrame.new(pos),
		axe = Vector3.yAxis:Cross(fuite(pos)), angle = 0, vitesse = 0, t = 0, k = k, haut = 1, large = 1, pose = nil,
	}
	local vus: { BasePart } = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Hitbox" and p.Transparency < 0.95 then
			table.insert(vus, p)
		end
	end
	if #vus == 0 then
		return nil
	end
	local repos = vus[1]:GetAttribute("Repos") :: CFrame?
	d.pied = CFrame.new(pos) * (repos or vus[1].CFrame).Rotation
	for cote = if genre == "fend" then -1 else 0, if genre == "fend" then 1 else 0, 2 do
		for _, p in vus do
			local c = p:Clone()
			for _, t in CollectionService:GetTags(c) do
				CollectionService:RemoveTag(c, t) -- sinon le vent de la map le bougerait aussi
			end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			c.LocalTransparencyModifier = 0
			local loc = d.pied:ToObjectSpace(p.CFrame)
			d.haut = math.max(d.haut, loc.Y + p.Size.Y / 2)
			d.large = math.max(d.large, math.abs(loc.X) + p.Size.X / 2)
			table.insert(d.morceaux, { p = c, loc = loc, taille = p.Size, haut = loc.Y, feuille = p:GetAttribute("Role") == "feuille", cote = cote })
			c.Parent = d.dossier
		end
	end
	d.dossier.Name = m.Name
	d.dossier.Parent = dossier
	doubles[m] = d
	voiler(m, true)
	return d
end

-- Pose tout le double : `e` est sa taille, `bas` l'enfonce dans le sol
local function poser(d: Double, e: number, bas: number)
	local pieces: { BasePart }, cadres: { CFrame } = {}, {}
	local sol = CFrame.new(d.pied.Position - Vector3.new(0, bas, 0))
	for i, x in d.morceaux do
		x.p.Size = x.taille * e
		local loc = x.loc.Rotation + x.loc.Position * e
		-- la tête de l'arbre plie plus que son pied ; en tombant, les feuilles traînent un peu derrière
		local a = if d.genre == "coup" then d.angle * (0.75 + 0.6 * x.haut / d.haut)
			elseif x.feuille then d.angle - math.clamp(d.vitesse * 0.05, -0.05, 0.14)
			else d.angle
		pieces[i] = x.p
		cadres[i] = sol * CFrame.fromAxisAngle(d.axe, a) * d.pied.Rotation * loc
	end
	workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Les deux moitiés du rocher : chacune bascule sur son bord
local function poserMoities(d: Double, e: number, ecart: number)
	local pieces: { BasePart }, cadres: { CFrame } = {}, {}
	for i, x in d.morceaux do
		x.p.Size = Vector3.new(x.taille.X * 0.5, x.taille.Y, x.taille.Z) * e
		local l = x.loc.Position
		local loc = CFrame.new((l.X * 0.5 + x.cote * d.large * 0.5) * e, l.Y * e, l.Z * e) * x.loc.Rotation
		local bord = CFrame.new(x.cote * d.large * 0.9 * e, 0, 0)
		pieces[i] = x.p
		cadres[i] = d.pied * CFrame.new(x.cote * ecart, 0, 0) * bord * CFrame.Angles(0, 0, -x.cote * d.angle) * bord:Inverse() * loc
	end
	workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

local ELAN = { Bois = 1.5, Pierre = 0.5, Feuille = 3, Corde = 3 } :: { [string]: number }

local function coup(m: Instance, tag: string, k: number)
	local d = doubles[m] or doubler(m, tag, "coup", k)
	if d and d.genre == "coup" then
		d.axe = Vector3.yAxis:Cross(fuite(d.pied.Position))
		d.vitesse += ELAN[tag] or 1
	end
end

local function dernier(m: Instance, tag: string, k: number): boolean
	if tag ~= "Bois" and tag ~= "Pierre" then
		return false
	end
	local avant = doubles[m]
	local angle = if avant then avant.angle else 0
	oublier(m)
	voiler(m, false) -- la copie doit partir d'un objet visible
	local d = doubler(m, tag, if tag == "Bois" then "chute" else "fend", k)
	if d then
		d.angle = math.max(0.03, angle)
		d.vitesse = if tag == "Bois" then 0.45 else 0
	end
	return d ~= nil
end

local function atterrir(d: Double)
	local dir = CFrame.fromAxisAngle(d.axe, math.pi / 2).UpVector
	local pos = d.pied.Position
	Sons.jouer("casse_bois", pos + dir * d.haut * 0.5, 1.2)
	for i = 1, 5 do
		local ou = pos + dir * d.haut * i / 5 + Vector3.new(0, 1, 0)
		Effets.eclats(ou, Color3.fromHex(if i < 3 then "#a9653a" else "#e6c07a"), 3, 20)
	end
	for _, x in d.morceaux do
		if x.feuille then
			Effets.eclats(pos + dir * x.haut + Vector3.new(0, 2, 0), x.p.Color, 5, 26)
		end
	end
end

local function avancerDouble(m: Instance, d: Double, dt: number)
	d.t += dt
	local e = (tailles[m] or 1) / d.k
	if d.genre == "coup" then
		-- un ressort : il plie, revient, et s'arrête
		local w = if d.tag == "Pierre" then 26 else 15
		for _ = 1, 2 do
			local h = dt / 2
			d.vitesse += (-w * w * d.angle - 7 * d.vitesse) * h
			d.angle += d.vitesse * h
		end
		if d.t > 0.25 and math.abs(d.angle) < 0.004 and math.abs(d.vitesse) < 0.06 and math.abs(e * d.k - (if suivis[m] then suivis[m].but else e * d.k)) < 0.01 then
			oublier(m)
			voiler(m, false)
			return
		end
		poser(d, e, 0)
		return
	end
	if d.genre == "chute" then
		local fin = math.rad(87)
		local pose = d.pose
		if not pose or pose < 0.5 then
			d.vitesse += (9.5 * math.sin(math.max(0.06, d.angle)) + 0.4) * dt
			d.angle += d.vitesse * dt
			if d.angle >= fin then
				d.angle = fin
				if not pose then
					d.pose = 0
					atterrir(d)
				end
				d.vitesse = if d.vitesse > 0.7 then -d.vitesse * 0.22 else 0
			end
		end
		if d.pose then
			d.pose += dt
		end
		-- couché, il reste un instant, puis la terre le reprend
		local f = math.clamp(((d.pose or 0) - 0.65) / 0.5, 0, 1)
		if f >= 1 then
			oublier(m)
			return
		end
		poser(d, 1 - 0.9 * f * f, 1.5 * f)
		return
	end
	-- le rocher : une fente s'ouvre, puis les deux moitiés s'écartent et basculent
	local ouvre = math.clamp(d.t / 0.16, 0, 1)
	if d.t > 0.16 and not d.pose then
		d.vitesse += (11 * math.sin(math.max(0.08, d.angle)) + 1) * dt
		d.angle += d.vitesse * dt
		if d.angle > 0.95 then
			d.pose = 0
			Sons.jouer("casse_pierre", d.pied.Position, 0.9)
			for cote = -1, 1, 2 do
				Effets.eclats(d.pied * Vector3.new(cote * d.large * 1.2, 1.5, 0), Color3.fromHex(COULEURS.Pierre), 8, 24)
			end
		end
	end
	if d.pose then
		d.pose += dt
	end
	local f = math.clamp((d.pose or 0) / 0.35, 0, 1)
	if f >= 1 then
		oublier(m)
		return
	end
	local tremble = if d.t < 0.16 then 0.12 * math.sin(d.t * 90) else 0
	poserMoities(d, 1 - 0.95 * f, 0.3 * ouvre + tremble)
end

------------------------------------------------------------ suivre les objets de la map
function Recolte.commencer(mb: any)
	MapBuilder = mb
	for _, tag in { "Bois", "Pierre", "Feuille", "Corde" } do
		for _, m in CollectionService:GetTagged(tag) do
			local function maj(direct: boolean?)
				local epuise = m:GetAttribute("Epuise") == true
				local reste = (m:GetAttribute("Reste") or 1) :: number
				local avant = restes[m] or 1
				restes[m] = reste
				local s = suivis[m] or { k = tailles[m] or 1, but = 1, choc = 0, epuise = caches[m] == true }
				if epuise then
					if not direct and not s.epuise and dernier(m, tag, s.k) then
						s.k = 0.06 -- son double tombe à sa place
						caches[m] = true
					end
					s.but = 0.06
				else
					if caches[m] or s.epuise then
						-- il repousse : on le voit grandir
						oublier(m)
						s.k = math.min(s.k, 0.15)
						cacher(m, false)
					elseif reste < avant and not direct then
						coup(m, tag, s.k)
					elseif reste > avant and doubles[m] then
						oublier(m)
						voiler(m, false)
					end
					s.but = PETIT + (1 - PETIT) * reste
					s.choc = if reste < 1 then 1 else 0
				end
				s.epuise = epuise
				if direct then
					s.k = s.but
				end
				suivis[m] = s
			end
			m:GetAttributeChangedSignal("Epuise"):Connect(function()
				maj()
			end)
			m:GetAttributeChangedSignal("Reste"):Connect(function()
				maj()
			end)
			if m:GetAttribute("Epuise") or (m:GetAttribute("Reste") or 1) ~= 1 then
				maj(true)
			end
		end
	end
end

function Recolte.avancer(dt: number)
	for m, s in suivis do
		s.k += (s.but - s.k) * math.min(1, dt * (if s.epuise then 11 else 9))
		s.choc = math.max(0, s.choc - dt * 3.5)
		local fini = math.abs(s.k - s.but) < 0.006 and s.choc == 0
		if fini then
			s.k = s.but
			suivis[m] = nil
			if s.epuise then
				cacher(m, true)
			end
		end
		tailles[m] = s.k
		if MapBuilder.Echelle then
			-- un petit tassement au moment du coup
			MapBuilder.Echelle(m, s.k * (1 - 0.05 * math.sin(s.choc * math.pi)))
		end
	end
	for m, d in doubles do
		avancerDouble(m, d, dt)
	end
end

return Recolte
