--!strict
-- Montre un modèle 3D dans un menu : une box animée, ou une arme avec son skin.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)

local Vitrine = {}

export type Options = {
	theme: string?, -- le skin
	anim: string?, -- animation jouée ; sans elle, le modèle reste immobile
	ombre: boolean?, -- silhouette : pas encore à soi
	tourne: number?, -- tours par seconde
	zoom: number?,
}
type Lot = { pieces: { BasePart }, cadres: { CFrame } }
type Montre = {
	image: ViewportFrame, monde: WorldModel, camera: Camera, vue: Modeles.Vue, lot: Lot, options: Options,
	t: number, centre: Vector3, rayon: number, prete: boolean,
}
local montres: { [ViewportFrame]: Montre } = {}

local function viser(m: Montre)
	-- l'arme est vue de côté, la box presque de face, un peu de dessus
	local arme = Catalogue[m.vue.id].famille ~= "box"
	local a = (if arme then math.rad(-62) else math.rad(22)) + m.t * (m.options.tourne or 0) * math.pi * 2
	local loin = m.rayon / math.tan(math.rad(m.camera.FieldOfView / 2)) * 1.06 / (m.options.zoom or 1)
	local d = Vector3.new(math.sin(a), if arme then 0.18 else 0.42, -math.cos(a)).Unit
	m.camera.CFrame = CFrame.lookAt(m.centre + d * loin, m.centre)
	m.image.LightDirection = -d - Vector3.yAxis + m.camera.CFrame.RightVector * 0.5 -- la lumière suit le regard
end

local function poser(m: Montre, dt: number)
	m.vue:avancer(dt, m.lot)
	m.monde:BulkMoveTo(m.lot.pieces, m.lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(m.lot.pieces)
	table.clear(m.lot.cadres)
end

-- Remplit `cadre`. Renvoie de quoi jouer une autre animation, ou le faire tourner.
function Vitrine.creer(cadre: GuiObject, id: string, options: Options?): { jouer: (string, string?) -> (), tourner: (number?) -> () }
	local o: Options = options or {}
	local image = Instance.new("ViewportFrame")
	image.BackgroundTransparency, image.BorderSizePixel = 1, 0
	image.Size, image.ZIndex = UDim2.fromScale(1, 1), 2
	image.Ambient, image.LightColor = Color3.fromRGB(170, 165, 185), Color3.fromRGB(255, 246, 230)
	if o.ombre then
		image.ImageColor3 = Color3.fromRGB(110, 92, 160)
	end
	local monde = Instance.new("WorldModel")
	monde.Parent = image
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.Parent = image
	image.CurrentCamera = camera
	local vue = Modeles.creer(id, monde, nil, o.theme)
	local m: Montre = {
		image = image, monde = monde, camera = camera, vue = vue, lot = { pieces = {}, cadres = {} }, options = o,
		t = 0, centre = Vector3.zero, rayon = 1, prete = false,
	}
	vue:placer(CFrame.identity)
	if o.anim then
		vue:jouer(o.anim)
	end
	poser(m, 1)
	-- mesure : le modèle entier doit tenir dans l'image
	local bas: Vector3, haut: Vector3 = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in monde:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.CFrame
			local d = (c.RightVector * p.Size.X):Abs() + (c.UpVector * p.Size.Y):Abs() + (c.LookVector * p.Size.Z):Abs()
			bas, haut = bas:Min(p.Position - d / 2) :: Vector3, haut:Max(p.Position + d / 2) :: Vector3
		end
	end
	m.centre, m.rayon = (bas + haut) / 2, (haut - bas).Magnitude / 2
	viser(m)
	image.Parent = cadre
	montres[image] = m
	image.Destroying:Once(function()
		montres[image] = nil
	end)
	return {
		jouer = function(nom: string, suite: string?)
			o.anim = nom
			vue:jouer(nom, 1, suite)
		end,
		tourner = function(tours: number?)
			o.tourne = tours
		end,
	}
end

function Vitrine.avancer(dt: number)
	for _, m in montres do
		-- immobile : rien à redessiner
		if m.options.anim then
			poser(m, dt)
		end
		if m.options.tourne then
			m.t += dt
			viser(m)
		end
	end
end

return Vitrine
