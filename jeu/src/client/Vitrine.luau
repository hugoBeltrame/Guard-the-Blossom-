--!strict
-- Montre un modèle 3D dans un menu : une box animée, une arme avec son skin, ou un boss sur son bandeau.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)

local Vitrine = {}

export type Options = {
	theme: string?, -- le skin
	anim: string?, -- animation jouée ; sans elle, le modèle reste immobile
	ombre: boolean?, -- silhouette : pas encore à soi
	nuance: Color3?, -- couleur de cette silhouette
	tourne: number?, -- tours par seconde
	zoom: number?,
	face: number?, -- angle en degrés, depuis l'avant du modèle
	contours: number?, -- un trait sombre puis un trait blanc autour : 4 ou 8 images de plus
	haut: number?, -- hauteur du regard quand `face` est donné
	fige: { any }?, -- { animation, seconde } : arrêté sur cet instant, par exemple une fleur grande ouverte
	teinte: any?, -- les couleurs d'une fleur de la boutique
	-- plusieurs modèles qui se suivent en boucle : { modèle, animation, secondes }. Le premier donne `id`, le plus grand le cadrage.
	suite: { { any } }?,
	-- Plusieurs modèles animés dans la même page : Roblox redessine les petites images une par une, et elles saccadent.
	-- Avec `plan`, tous ceux de cette page sont dessinés ensemble dans une seule grande image, posée par-dessus.
	plan: GuiObject?,
}
type Contour = { vue: Modeles.Vue, dx: number, dy: number, k: number } -- décalage en pixels ; k : combien de fois plus loin que le modèle
type Lot = { pieces: { BasePart }, cadres: { CFrame } }
type Montre = {
	image: ViewportFrame, monde: WorldModel, camera: Camera, vue: Modeles.Vue, contours: { Contour }, lot: Lot, options: Options,
	t: number, centre: Vector3, rayon: number, demi: Vector3, etroit: number, prete: boolean,
}
local montres: { [ViewportFrame]: Montre } = {}
type Modele = {
	cadre: GuiObject, options: Options, vues: { [string]: Modeles.Vue }, scene: number, reste: number, montre: string,
	t: number, centre: Vector3, rayon: number, demi: Vector3,
}
type Plan = { image: ViewportFrame, monde: WorldModel, modeles: { [GuiObject]: Modele }, lot: Lot }
local plans: { [GuiObject]: Plan } = {}
local OUVERTURE = 8 -- très serré : un modèle au bord de la page n'est pas déformé
local LOIN = CFrame.new(0, 0, 5000) -- derrière la caméra

-- D'où on regarde un modèle : l'arme de côté, la box presque de face et d'un peu plus haut, le reste de trois quarts
local function regard(id: string, o: Options, t: number): Vector3
	local famille = Catalogue[id].famille
	local arme = famille == "armes"
	local face = o.face
	local a = (if face then math.rad(face) elseif arme then math.rad(-62) elseif famille == "box" then math.rad(22) else math.rad(-30)) + t * (o.tourne or 0) * math.pi * 2
	return Vector3.new(math.sin(a), o.haut or (if face then 0.14 elseif arme then 0.18 else 0.42), -math.cos(a)).Unit
end

-- La boîte autour de toutes les pièces : le modèle entier doit tenir dans l'image
local function mesurer(monde: Instance): (Vector3, Vector3)
	local bas: Vector3, haut: Vector3 = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in monde:GetDescendants() do
		if p:IsA("BasePart") then
			local c = p.CFrame
			local d = (c.RightVector * p.Size.X):Abs() + (c.UpVector * p.Size.Y):Abs() + (c.LookVector * p.Size.Z):Abs()
			bas, haut = bas:Min(p.Position - d / 2) :: Vector3, haut:Max(p.Position + d / 2) :: Vector3
		end
	end
	return (bas + haut) / 2, (haut - bas) / 2
end

local function viser(m: Montre)
	local loin = m.rayon / math.tan(math.rad(m.camera.FieldOfView / 2)) * 1.06 / (m.options.zoom or 1)
	local d = regard(m.vue.id, m.options, m.t)
	if m.etroit < 1 then
		-- cadre plus haut que large : une arme longue ne doit pas être coupée sur les côtés
		local cote = Vector3.yAxis:Cross(d).Unit:Abs():Dot(m.demi)
		loin = math.max(loin, cote / (math.tan(math.rad(m.camera.FieldOfView / 2)) * m.etroit) * 1.12)
	end
	m.camera.CFrame = CFrame.lookAt(m.centre + d * loin, m.centre)
	-- plus loin et plus grand d'autant : vu d'ici, le contour a exactement la taille du modèle
	local pixel = 2 * loin * math.tan(math.rad(m.camera.FieldOfView / 2)) / math.max(1, m.image.AbsoluteSize.Y)
	for _, c in m.contours do
		local ecart = (m.camera.CFrame.RightVector * c.dx - m.camera.CFrame.UpVector * c.dy) * pixel
		c.vue:placer(CFrame.new(m.camera.CFrame.Position:Lerp(ecart, c.k)))
	end
	m.image.LightDirection = -d - Vector3.yAxis + m.camera.CFrame.RightVector * 0.5 -- la lumière suit le regard
end

local function poser(m: Montre, dt: number)
	for _, c in m.contours do
		c.vue:avancer(dt, m.lot)
	end
	m.vue:avancer(dt, m.lot)
	m.monde:BulkMoveTo(m.lot.pieces, m.lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(m.lot.pieces)
	table.clear(m.lot.cadres)
end

------------------------------------------------------------ plusieurs modèles dans une seule image
local function planDe(page: GuiObject): Plan
	local x = plans[page]
	if x and x.image.Parent == page then
		return x
	end
	local image = Instance.new("ViewportFrame")
	image.Name = "Plan"
	image.BackgroundTransparency, image.BorderSizePixel = 1, 0
	image.Size, image.ZIndex, image.Active = UDim2.fromScale(1, 1), 8, false
	image.Ambient, image.LightColor = Color3.fromRGB(170, 165, 185), Color3.fromRGB(255, 246, 230)
	image.LightDirection = Vector3.new(0.5, -1, -1)
	local monde = Instance.new("WorldModel")
	monde.Parent = image
	local camera = Instance.new("Camera")
	camera.FieldOfView, camera.CFrame = OUVERTURE, CFrame.identity
	camera.Parent = image
	image.CurrentCamera = camera
	image.Parent = page
	local n: Plan = { image = image, monde = monde, modeles = {}, lot = { pieces = {}, cadres = {} } }
	plans[page] = n
	image.Destroying:Once(function()
		if plans[page] == n then
			plans[page] = nil
		end
	end)
	return n
end

local function avancerPlan(x: Plan, dt: number)
	local image, lot = x.image, x.lot
	local origine, taille = image.AbsolutePosition, image.AbsoluteSize
	if taille.Y < 1 then
		return
	end
	local parPixel = math.tan(math.rad(OUVERTURE / 2)) * 2 / taille.Y
	for _, m in x.modeles do
		local o = m.options
		m.t += dt
		local suite = o.suite
		if suite then
			m.reste -= dt
			if m.reste <= 0 then
				m.scene = m.scene % #suite + 1
				local s = suite[m.scene]
				if s[1] ~= m.montre then
					m.vues[m.montre]:placer(LOIN)
					m.vues[m.montre]:avancer(0, lot)
				end
				m.montre, m.reste = s[1], s[3]
				local v = m.vues[s[1]]
				v.nom = "" -- la même animation peut repartir du début
				v:jouer(s[2])
				v.fondu = 1
			end
		end
		local vue = m.vues[m.montre]
		local ou, place = m.cadre.AbsolutePosition - origine, m.cadre.AbsoluteSize
		if place.X < 2 or place.Y < 2 then
			vue:placer(LOIN) -- la carte est en train d'apparaître
		else
			local d = regard(vue.id, o, m.t)
			local cote = Vector3.yAxis:Cross(d).Unit:Abs():Dot(m.demi)
			local loin = math.max(m.rayon * 1.06 / (place.Y / 2 * parPixel), cote * 1.12 / (place.X / 2 * parPixel)) / (o.zoom or 1)
			local milieu = ou + place / 2 - taille / 2
			vue:placer(CFrame.new(milieu.X * parPixel * loin, -milieu.Y * parPixel * loin, 0) * CFrame.lookAt(m.centre + d * loin, m.centre):Inverse())
		end
		vue:avancer(dt, lot)
	end
	x.monde:BulkMoveTo(lot.pieces, lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(lot.pieces)
	table.clear(lot.cadres)
end

local function creerDansPlan(cadre: GuiObject, id: string, o: Options): { jouer: (string, string?) -> (), tourner: (number?) -> () }
	local x = planDe(o.plan :: GuiObject)
	local suite = o.suite
	local m: Modele = {
		cadre = cadre, options = o, vues = {}, scene = 0, reste = 0, montre = id,
		t = 0, centre = Vector3.zero, rayon = 1, demi = Vector3.one,
	}
	local grand = 0
	for _, s in suite or { { id, o.anim, 1 } } do
		if not m.vues[s[1]] then
			-- on le mesure à part, puis il rejoint les autres
			local atelier = Instance.new("WorldModel")
			local vue = Modeles.creer(s[1], atelier, o.teinte, o.theme)
			vue:placer(CFrame.identity)
			if o.fige then
				vue:regler(o.fige[1], o.fige[2])
			elseif s[2] then
				vue:jouer(s[2])
			end
			local lot: Lot = { pieces = {}, cadres = {} }
			vue:avancer(if suite then s[3] / 2 else 1, lot)
			atelier:BulkMoveTo(lot.pieces, lot.cadres, Enum.BulkMoveMode.FireCFrameChanged)
			local centre, demi = mesurer(atelier)
			if demi.Magnitude > grand then
				grand = demi.Magnitude
				m.centre, m.rayon, m.demi = centre, grand, demi
			end
			vue:placer(LOIN)
			vue:avancer(0, lot)
			vue.dossier.Parent = x.monde
			atelier:Destroy()
			m.vues[s[1]] = vue
		end
	end
	x.modeles[cadre] = m
	cadre.Destroying:Once(function()
		x.modeles[cadre] = nil
		for _, v in m.vues do
			v:detruire()
		end
	end)
	return {
		jouer = function(nom: string, apres: string?)
			m.vues[m.montre]:jouer(nom, 1, apres)
		end,
		tourner = function(tours: number?)
			o.tourne = tours
		end,
	}
end

-- Le même modèle d'une seule couleur, un peu décalé et caché derrière le vrai : plusieurs dessinent un contour.
-- Tous sont dans la même image. Dans des images séparées, Roblox les redessinait à tour de rôle : le contour
-- noir prenait du retard et passait devant le modèle animé.
local function silhouette(monde: WorldModel, id: string, couleur: Color3, dx: number, dy: number, k: number): Contour
	local vue = Modeles.creer(id, monde)
	vue:grandir(k)
	for _, p in vue.dossier:GetDescendants() do
		if p:IsA("SurfaceAppearance") then
			p:Destroy()
		elseif p:IsA("BasePart") then
			p.Color, p.Material = couleur, Enum.Material.SmoothPlastic
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
		end
	end
	return { vue = vue, dx = dx, dy = dy, k = k }
end

-- Remplit `cadre`. Renvoie de quoi jouer une autre animation, ou le faire tourner.
function Vitrine.creer(cadre: GuiObject, id: string, options: Options?): { jouer: (string, string?) -> (), tourner: (number?) -> () }
	local o: Options = options or {}
	if o.plan and not o.ombre then
		return creerDansPlan(cadre, id, o)
	end
	local image = Instance.new("ViewportFrame")
	image.BackgroundTransparency, image.BorderSizePixel = 1, 0
	image.Size, image.ZIndex = UDim2.fromScale(1, 1), 4
	image.Ambient, image.LightColor = Color3.fromRGB(170, 165, 185), Color3.fromRGB(255, 246, 230)
	if o.ombre then
		image.ImageColor3 = o.nuance or Color3.fromRGB(110, 92, 160)
	end
	local monde = Instance.new("WorldModel")
	monde.Parent = image
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.Parent = image
	image.CurrentCamera = camera
	local vue = Modeles.creer(id, monde, o.teinte, o.theme)
	local m: Montre = {
		image = image, monde = monde, camera = camera, vue = vue, contours = {}, lot = { pieces = {}, cadres = {} }, options = o,
		t = 0, centre = Vector3.zero, rayon = 1, demi = Vector3.one, etroit = 1, prete = false,
	}
	vue:placer(CFrame.identity)
	if o.fige then
		vue:regler(o.fige[1], o.fige[2])
	elseif o.anim then
		vue:jouer(o.anim)
	end
	poser(m, 1)
	m.centre, m.demi = mesurer(monde)
	m.rayon = m.demi.Magnitude
	local taille = cadre.AbsoluteSize
	m.etroit = if taille.X > 0 and taille.Y > 0 then math.min(1, taille.X / taille.Y) else 1
	image.Parent = cadre
	for i = 1, o.contours or 0 do
		local n = o.contours :: number
		local blanc = i <= n / 2
		local a, r = math.rad(45 + (i - 1) * (if n == 4 then 180 else 90)), if blanc then 5 else 2.6
		local e = 5 / (o.zoom or 1) -- distance de la caméra, en rayons du modèle
		local k = (e + 1) / (e - 1) -- assez loin pour que rien du contour ne traverse le modèle
		local c = silhouette(monde, id, if blanc then Color3.fromHex("#fff4ff") else Color3.fromHex("#1a0f2e"), math.cos(a) * r, math.sin(a) * r, if blanc then k * k else k)
		if o.anim then
			c.vue:jouer(o.anim)
		end
		m.contours[i] = c
	end
	viser(m)
	if #m.contours > 0 then
		poser(m, 0)
	end
	montres[image] = m
	image.Destroying:Once(function()
		montres[image] = nil
	end)
	return {
		jouer = function(nom: string, suite: string?)
			o.anim = nom
			vue:jouer(nom, 1, suite)
			for _, c in m.contours do
				c.vue:jouer(nom, 1, suite)
			end
		end,
		tourner = function(tours: number?)
			o.tourne = tours
		end,
	}
end

function Vitrine.avancer(dt: number)
	for _, m in montres do
		-- immobile, ou seulement une ombre : rien à redessiner
		if m.options.anim and not m.options.ombre then
			poser(m, dt)
		end
		if m.options.tourne then
			m.t += dt
			viser(m)
		end
	end
	for _, x in plans do
		avancerPlan(x, dt)
	end
end

return Vitrine
