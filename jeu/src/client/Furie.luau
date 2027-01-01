--!strict
--[[
Un boss change de phase : il se soulève en tremblant, des éclats tournent autour de lui et l'enferment
dans un cocon, puis tout explose dans un éclair et sa forme enragée en sort.
Le serveur joue l'animation Rage et change l'attribut Modele au milieu ; ici on ne fait que l'habiller.
]]
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Menus = script.Parent.Parent:WaitForChild("MenusBlossom")
local Chefs: any = require(Menus:WaitForChild("Chefs"))
local Etat: any = require(Menus:WaitForChild("Etat"))
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)

local Furie = {}

type Eclat = { p: Part, a: number, h: number, r: number, retard: number, taille: number, tour: Vector3 }
export type Scene = {
	t: number, duree: number, -- temps écoulé, et moment prévu du changement de forme
	eclats: { Eclat }, rayon: number, haut: number,
	apres: number?, -- temps depuis l'explosion
	chef: any,
}
local dossier = Instance.new("Folder")
dossier.Name = "Furie"
dossier.Parent = workspace

local secousse = 0
function Furie.secouer(ou: Vector3, force: number)
	local cam = workspace.CurrentCamera
	local d = (cam.CFrame.Position - ou).Magnitude
	secousse = math.max(secousse, force * math.clamp(1.3 - d / 190, 0, 1))
end

-- `duree` : secondes avant que le modèle change
function Furie.lancer(objet: string, taille: Vector3, duree: number, pos: Vector3): Scene
	local chef = Chefs[objet]
	local rayon = math.clamp(math.max(taille.X, taille.Z) * 0.42, 7, 21)
	local eclats: { Eclat } = {}
	local couleurs = { chef.vif, chef.sombre, chef.clair, chef.vif }
	for i = 1, 72 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, couleurs[1 + i % 4], Vector3.one * 0.1
		p.Parent = dossier
		-- répartis sur une bulle, sans trou
		local h = 1 - 2 * (i - 0.5) / 72
		eclats[i] = { p = p, a = i * 2.39996, h = h, r = math.sqrt(1 - h * h), retard = math.random() * 0.45,
			taille = rayon * (0.34 + math.random() * 0.16), tour = Vector3.new(math.random(), math.random(), math.random()) * 6 }
	end
	Sons.jouer("boss_phase", pos, 1, 600)
	return { t = 0, duree = duree, eclats = eclats, rayon = rayon, haut = math.max(taille.Y, 14), apres = nil, chef = chef }
end

-- Fait avancer la scène autour de `cf`. Renvoie le décalage à donner au modèle, ou rien quand c'est fini.
function Furie.avancer(s: Scene, vue: Modeles.Vue, cf: CFrame, dt: number): CFrame?
	s.t += dt
	local apres = s.apres
	if apres then
		-- la nouvelle forme sort de l'éclair, puis garde un instant ses couleurs
		apres += dt
		s.apres = apres
		if apres > 1.1 then
			vue:teinter(nil, 1)
			return nil
		end
		vue:teinter(Color3.new(1, 1, 1):Lerp(s.chef.vif, math.clamp(apres * 2.5, 0, 1)), math.clamp(apres / 1.1, 0, 1))
		return CFrame.new(0, 4 * math.max(0, 1 - apres * 3) ^ 2, 0)
	end
	local k = math.clamp(s.t / s.duree, 0, 1)
	local milieu = cf.Position + Vector3.new(0, s.haut * 0.5, 0)
	local lot: { BasePart }, cadres: { CFrame } = {}, {}
	for _, e in s.eclats do
		-- ils montent du sol en tournant de plus en plus vite et se referment sur lui
		local f = math.clamp((k - e.retard) / 0.5, 0, 1)
		local serre = f * f * (3 - 2 * f)
		local a = e.a + s.t * (2 + 5 * k) * (1 - 0.6 * serre)
		local loin = s.rayon * (2.3 - 1.3 * serre)
		local y = -s.haut * 0.5 * (1 - serre) + e.h * s.haut * 0.62 * serre
		local r = loin * (e.r * serre + (1 - serre))
		e.p.Size = Vector3.one * math.max(0.1, e.taille * math.min(1, f * 1.6 + 0.12))
		table.insert(lot, e.p)
		table.insert(cadres, CFrame.new(milieu + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)) * CFrame.Angles(e.tour.X + a, e.tour.Y + a, e.tour.Z * (1 - serre)))
	end
	workspace:BulkMoveTo(lot, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	vue:teinter(s.chef.vif:Lerp(Color3.new(1, 1, 1), k), 1 - 0.75 * k * k)
	Furie.secouer(milieu, 0.12 + 0.35 * k)
	local x = 0.35 * k * math.sin(s.t * 60)
	return CFrame.new(x, 4 * k * k, 0) * CFrame.Angles(0, 0, math.rad(2.5) * k * math.sin(s.t * 47))
end

-- Le cocon éclate : à appeler quand le modèle vient de changer
function Furie.eclater(s: Scene, pos: Vector3)
	s.apres = 0
	local milieu = pos + Vector3.new(0, s.haut * 0.5, 0)
	for _, e in s.eclats do
		-- les morceaux partent dans tous les sens, puis fondent
		local dir = (e.p.Position - milieu)
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.yAxis
		local loin = e.p.Position + dir * s.rayon * (1.6 + math.random() * 1.6) + Vector3.new(0, math.random() * 6 - 4, 0)
		TweenService:Create(e.p, TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(loin) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Size = Vector3.one * 0.05,
		}):Play()
		task.delay(0.82, e.p.Destroy, e.p)
	end
	table.clear(s.eclats)
	local function forme(classe: Enum.PartType, taille: Vector3, cf: CFrame, couleur: Color3, but: Vector3, duree: number)
		local p = Instance.new("Part")
		p.Shape = classe
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size, p.CFrame, p.Transparency = Enum.Material.SmoothPlastic, couleur, taille, cf, 0.15
		p.Parent = dossier
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = but, Transparency = 1 }):Play()
		task.delay(duree + 0.05, p.Destroy, p)
	end
	-- une boule de lumière et deux ondes au sol
	forme(Enum.PartType.Ball, Vector3.one * s.rayon, CFrame.new(milieu), Color3.new(1, 1, 1), Vector3.one * s.rayon * 4.5, 0.5)
	local plat = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	forme(Enum.PartType.Cylinder, Vector3.new(1.4, 4, 4), plat, s.chef.vif, Vector3.new(0.2, s.rayon * 7, s.rayon * 7), 0.8)
	forme(Enum.PartType.Cylinder, Vector3.new(2, 4, 4), plat, s.chef.clair, Vector3.new(0.2, s.rayon * 4.5, s.rayon * 4.5), 0.55)
	Effets.eclats(milieu, s.chef.vif, 18, 70)
	-- l'image entière blanchit un instant, pour ceux qui sont assez près
	if (workspace.CurrentCamera.CFrame.Position - milieu).Magnitude < 160 then
		local flash = Instance.new("ColorCorrectionEffect")
		flash.Brightness = 0.35
		flash.Parent = Lighting
		TweenService:Create(flash, TweenInfo.new(0.45), { Brightness = 0 }):Play()
		task.delay(0.5, flash.Destroy, flash)
	end
	Furie.secouer(milieu, 1.6)
	Sons.jouer("explosion", milieu, 1.3, 600)
end

-- Le boss a disparu en pleine scène
function Furie.oublier(s: Scene)
	for _, e in s.eclats do
		e.p:Destroy()
	end
	table.clear(s.eclats)
end

-- La caméra tremble (réglable dans les menus). À appeler après tout le reste.
function Furie.camera(dt: number)
	if secousse < 0.01 then
		return
	end
	if Etat.v.reglages.secousses then
		local t = os.clock()
		local cam = workspace.CurrentCamera
		cam.CFrame *= CFrame.new(math.sin(t * 71) * secousse * 0.5, math.cos(t * 59) * secousse * 0.5, 0) * CFrame.Angles(0, 0, math.rad(secousse) * math.sin(t * 53) * 0.6)
	end
	secousse *= math.exp(-dt * 4.5)
end

return Furie
