--!strict
-- Montre un modèle 3D dans un menu : une box animée, une arme avec son skin, ou un boss sur son bandeau.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)

local Vitrine = {}

export type Options = {
	theme: string?, -- le skin
	anim: string?, -- animation jouée ; sans elle, le modèle reste immobile
	ombre: boolean?, -- silhouette : pas encore à soi
	tourne: number?, -- tours par seconde
	zoom: number?,
	face: number?, -- angle en degrés, depuis l'avant du modèle
	contours: number?, -- un trait sombre puis un trait blanc autour : 4 ou 8 images de plus
}
type Lot = { pieces: { BasePart }, cadres: { CFrame } }
type Montre = {
	image: ViewportFrame, monde: WorldModel, camera: Camera, vue: Modeles.Vue, silhouettes: { WorldModel }, vues: { Modeles.Vue }, lot: Lot, options: Options,
	t: number, centre: Vector3, rayon: number, demi: Vector3, etroit: number, prete: boolean,
}
local montres: { [ViewportFrame]: Montre } = {}

local function viser(m: Montre)
	-- l'arme est vue de côté, la box presque de face, un peu de dessus
	local arme = Catalogue[m.vue.id].famille ~= "box"
	local face = m.options.face
	local a = (if face then math.rad(face) elseif arme then math.rad(-62) else math.rad(22)) + m.t * (m.options.tourne or 0) * math.pi * 2
	local loin = m.rayon / math.tan(math.rad(m.camera.FieldOfView / 2)) * 1.06 / (m.options.zoom or 1)
	local d = Vector3.new(math.sin(a), if face then 0.14 elseif arme then 0.18 else 0.42, -math.cos(a)).Unit
	if m.etroit < 1 then
		-- cadre plus haut que large : une arme longue ne doit pas être coupée sur les côtés
		local cote = Vector3.yAxis:Cross(d).Unit:Abs():Dot(m.demi)
		loin = math.max(loin, cote / (math.tan(math.rad(m.camera.FieldOfView / 2)) * m.etroit) * 1.12)
	end
	m.camera.CFrame = CFrame.lookAt(m.centre + d * loin, m.centre)
	m.image.LightDirection = -d - Vector3.yAxis + m.camera.CFrame.RightVector * 0.5 -- la lumière suit le regard
end

local function poser(m: Montre, dt: number)
	for i, v in m.vues do
		v:avancer(dt, m.lot)
		m.silhouettes[i]:BulkMoveTo(m.lot.pieces, m.lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(m.lot.pieces)
		table.clear(m.lot.cadres)
	end
	m.vue:avancer(dt, m.lot)
	m.monde:BulkMoveTo(m.lot.pieces, m.lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(m.lot.pieces)
	table.clear(m.lot.cadres)
end

-- Le même modèle d'une seule couleur, un peu décalé : plusieurs côte à côte dessinent un contour
local function silhouette(cadre: GuiObject, camera: Camera, id: string, dx: number, dy: number, couleur: Color3, z: number): (WorldModel, Modeles.Vue)
	local image = Instance.new("ViewportFrame")
	image.BackgroundTransparency, image.BorderSizePixel = 1, 0
	image.Size, image.Position, image.ZIndex = UDim2.fromScale(1, 1), UDim2.fromOffset(dx, dy), z
	image.Ambient, image.LightColor, image.ImageColor3 = Color3.new(1, 1, 1), Color3.new(1, 1, 1), couleur
	local monde = Instance.new("WorldModel")
	monde.Parent = image
	local vue = Modeles.creer(id, monde)
	vue:placer(CFrame.identity)
	for _, p in monde:GetDescendants() do
		if p:IsA("SurfaceAppearance") then
			p:Destroy()
		elseif p:IsA("BasePart") then
			p.Color, p.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
		end
	end
	image.CurrentCamera = camera
	image.Parent = cadre
	return monde, vue
end

-- Remplit `cadre`. Renvoie de quoi jouer une autre animation, ou le faire tourner.
function Vitrine.creer(cadre: GuiObject, id: string, options: Options?): { jouer: (string, string?) -> (), tourner: (number?) -> () }
	local o: Options = options or {}
	local image = Instance.new("ViewportFrame")
	image.BackgroundTransparency, image.BorderSizePixel = 1, 0
	image.Size, image.ZIndex = UDim2.fromScale(1, 1), 4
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
	local silhouettes: { WorldModel }, vues: { Modeles.Vue } = {}, {}
	for i = 1, o.contours or 0 do
		local blanc = i <= (o.contours or 0) / 2
		local a, r = math.rad(45 + (i - 1) * (if o.contours == 4 then 180 else 90)), if blanc then 5 else 2.6
		local w, v = silhouette(cadre, camera, id, math.cos(a) * r, math.sin(a) * r, if blanc then Color3.fromHex("#fff4ff") else Color3.fromHex("#1a0f2e"), if blanc then 2 else 3)
		silhouettes[i], vues[i] = w, v
		if o.anim then
			v:jouer(o.anim)
		end
	end
	local m: Montre = {
		image = image, monde = monde, camera = camera, vue = vue, silhouettes = silhouettes, vues = vues, lot = { pieces = {}, cadres = {} }, options = o,
		t = 0, centre = Vector3.zero, rayon = 1, demi = Vector3.one, etroit = 1, prete = false,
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
	m.centre, m.rayon, m.demi = (bas + haut) / 2, (haut - bas).Magnitude / 2, (haut - bas) / 2
	local taille = cadre.AbsoluteSize
	m.etroit = if taille.X > 0 and taille.Y > 0 then math.min(1, taille.X / taille.Y) else 1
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
			for _, v in vues do
				v:jouer(nom, 1, suite)
			end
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
