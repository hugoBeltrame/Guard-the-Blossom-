--!strict
--[[
Montre et anime un modèle de l'arsenal ou un insecte.

	local v = Modeles.creer("Fourmi", dossier)
	v:placer(cframe) ; v:jouer("Marche", 1.5) ; v:avancer(dt) ; v:detruire()
	Modeles.dessiner()      -- une fois par image, après tous les avancer()

Si le vrai maillage est dans ReplicatedStorage.Maillages, il est utilisé ; sinon le modèle est fait de Parts.
Les animations sont les mêmes dans les deux cas : elles bougent les os nous-mêmes, rien à publier.
]]
local RS = game:GetService("ReplicatedStorage")
local EncodingService = game:GetService("EncodingService")
local Catalogue = require(RS.Jeu.Catalogue)
local Centres = require(RS.Modeles.Centres)

local Modeles = {}

type Anim = {
	duree: number, boucle: boolean, temps: { number },
	pistes: { { any } }, data: string, poses: { { CFrame } }?,
}
type Source = {
	os: { { any } },
	parent: { number },
	repos: { CFrame },
	noms: { [string]: number },
	modeles: { [string]: any },
	anims: { [string]: Anim },
}
type Gabarit = { pieces: { BasePart }, os: { number }, decale: { CFrame } }

local sources: { [string]: Source } = {}
local gabarits: { [string]: Gabarit } = {}

local function charger(objet: string, famille: string): Source
	local s = sources[objet]
	if s then
		return s
	end
	local brut = (require :: any)((RS :: any).Modeles[famille][objet])
	local parent, repos, noms = {}, {}, {}
	for i, o in brut.os do
		noms[o[1]] = i
		parent[i] = o[2]
		repos[i] = CFrame.new(o[3], o[4], o[5])
	end
	s = { os = brut.os, parent = parent, repos = repos, noms = noms, modeles = brut.modeles, anims = brut.anims }
	sources[objet] = s
	return s
end

local function octets(texte: string): buffer
	return EncodingService:Base64Decode(buffer.fromstring(texte))
end

local function poses(a: Anim): { { CFrame } }
	if a.poses then
		return a.poses
	end
	local b, o = octets(a.data), 0
	local function lire(): number
		local n = buffer.readi16(b, o)
		o += 2
		return n
	end
	local res: { { CFrame } } = table.create(#a.temps)
	for k = 1, #a.temps do
		local ligne: { CFrame } = table.create(#a.pistes)
		for i, piste in a.pistes do
			local cf = CFrame.identity
			if piste[2] then
				local x, y, z, w = lire(), lire(), lire(), lire()
				cf = CFrame.new(0, 0, 0, x, y, z, w)
			end
			if piste[3] then
				local x, y, z = lire(), lire(), lire()
				cf += Vector3.new(x, y, z) / 200
			end
			ligne[i] = cf
		end
		res[k] = ligne
	end
	a.poses = res
	return res
end

-- Les Parts d'un modèle, fabriquées une fois puis copiées
local function gabarit(id: string, s: Source): Gabarit
	if gabarits[id] then
		return gabarits[id]
	end
	local m = s.modeles[id]
	local b = octets(m.boites)
	local n = buffer.len(b) // 14
	local g: Gabarit = { pieces = {}, os = {}, decale = {} }
	for i = 0, n - 1 do
		local o = i * 14
		local c = m.couleurs[buffer.readu8(b, o + 1) + 1]
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = Vector3.new(buffer.readu16(b, o + 8), buffer.readu16(b, o + 10), buffer.readu16(b, o + 12)) / 200
		p.Color = Color3.fromHex(c[1])
		p.Material = if c[2] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CastShadow = p.Size.Magnitude > 1.2
		g.pieces[i + 1] = p
		g.os[i + 1] = buffer.readu8(b, o)
		g.decale[i + 1] = CFrame.new(Vector3.new(buffer.readi16(b, o + 2), buffer.readi16(b, o + 4), buffer.readi16(b, o + 6)) / 200)
	end
	gabarits[id] = g
	return g
end

-- Toutes les pièces à déplacer pendant cette image, envoyées en une seule fois
local lotPieces: { BasePart } = {}
local lotCadres: { CFrame } = {}
function Modeles.dessiner()
	if #lotPieces > 0 then
		workspace:BulkMoveTo(lotPieces, lotCadres, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(lotPieces)
		table.clear(lotCadres)
	end
end

local Vue = {}
Vue.__index = Vue

export type Vue = typeof(setmetatable({} :: {
	id: string,
	source: Source,
	dossier: Model,
	pieces: { BasePart },
	os: { number },
	decale: { CFrame },
	peau: MeshPart?,
	bones: { [number]: Bone },
	tours: { [number]: CFrame }, -- orientation de chaque os dans le maillage
	peauDecale: CFrame,
	racine: CFrame,
	locaux: { CFrame }, -- pose affichée, os par os
	monde: { CFrame },
	force: { [number]: CFrame }, -- rotations ajoutées par le jeu (viser)
	anim: Anim?,
	nom: string,
	t: number,
	vitesse: number,
	fondu: number,
	suite: string?,
	fini: boolean,
}, Vue))

function Modeles.creer(id: string, parent: Instance): Vue
	local f = Catalogue[id]
	local s = charger(f.objet, f.famille)
	local dossier = Instance.new("Model")
	dossier.Name = id
	local self: Vue = setmetatable({
		id = id, source = s, dossier = dossier, pieces = {}, os = {}, decale = {}, peau = nil, bones = {}, tours = {}, peauDecale = CFrame.identity,
		racine = CFrame.identity, locaux = table.create(#s.os, CFrame.identity), monde = table.create(#s.os, CFrame.identity),
		force = {}, anim = nil, nom = "", t = 0, vitesse = 1, fondu = 1, suite = nil, fini = false,
	}, Vue) :: any
	local maillages = RS:FindFirstChild("Maillages")
	local source = maillages and maillages:FindFirstChild(id)
	if source and source:IsA("MeshPart") then
		local peau = source:Clone()
		peau.Anchored, peau.CanCollide, peau.CanQuery, peau.CanTouch = true, false, false, false
		for _, b in peau:GetDescendants() do
			if b:IsA("Bone") then
				-- « Fourmi.Tete » : le nom du modèle devant rend chaque os unique dans les fichiers envoyés
				local i = s.noms[string.match(b.Name, "[%w_]+$") or ""]
				if i then
					self.bones[i] = b
					-- l'import tourne les os : il faut appliquer nos rotations dans leur repère à eux
					local q, haut = b.CFrame, b.Parent
					while haut and haut:IsA("Bone") do
						q, haut = haut.CFrame * q, haut.Parent
					end
					self.tours[i] = q.Rotation
				end
			end
		end
		self.peau = peau
		local c = Centres[id]
		self.peauDecale = CFrame.new(c[1], c[2], c[3])
		peau.Parent = dossier
	else
		local g = gabarit(id, s)
		self.os, self.decale = g.os, g.decale
		for i, p in g.pieces do
			local c = p:Clone()
			c.Parent = dossier
			self.pieces[i] = c
		end
	end
	dossier.Parent = parent
	return self
end

function Vue.placer(self: Vue, cf: CFrame)
	self.racine = cf
end

function Vue.jouer(self: Vue, nom: string, vitesse: number?, suite: string?)
	local a = self.source.anims[nom]
	if not a then
		return
	end
	self.vitesse = vitesse or 1
	self.suite = suite
	if self.nom == nom and a.boucle then
		return
	end
	self.anim, self.nom, self.t, self.fini = a, nom, 0, false
	self.fondu = 0
end

-- Tourne un os en plus de l'animation (tourelles qui visent)
function Vue.tourner(self: Vue, os: string, cf: CFrame)
	local i = self.source.noms[os]
	if i then
		self.force[i] = cf
	end
end

-- Position d'un os dans le monde
function Vue.ou(self: Vue, os: string): CFrame
	local i = self.source.noms[os]
	return if i then self.monde[i] else self.racine
end

function Vue.avancer(self: Vue, dt: number)
	local s, a = self.source, self.anim
	if a then
		self.t += dt * self.vitesse
		if self.t >= a.duree then
			if a.boucle then
				self.t %= a.duree
			else
				self.t = a.duree
				if not self.fini then
					self.fini = true
					if self.suite then
						self:jouer(self.suite)
						a = self.anim :: Anim
					end
				end
			end
		end
		local p, temps = poses(a), a.temps
		local k = 1
		while k < #temps - 1 and temps[k + 1] <= self.t do
			k += 1
		end
		local f = math.clamp((self.t - temps[k]) / (temps[k + 1] - temps[k]), 0, 1)
		local p1, p2 = p[k], p[k + 1]
		-- fondu entre deux animations, sauf quand le modèle doit apparaître d'un coup
		self.fondu = math.min(1, self.fondu + dt * 8)
		local brusque = self.fondu >= 1 or a.pistes == nil or self.nom == "Construction" or self.nom == "Apparition"
		local alpha = if brusque then 1 else 1 - (1 - self.fondu) ^ 2
		local vus = {}
		for i, piste in a.pistes do
			local os = piste[1]
			vus[os] = true
			local cf = p1[i]:Lerp(p2[i], f)
			self.locaux[os] = if alpha >= 1 then cf else self.locaux[os]:Lerp(cf, alpha)
		end
		for os = 1, #s.os do
			if not vus[os] then
				self.locaux[os] = if alpha >= 1 then CFrame.identity else self.locaux[os]:Lerp(CFrame.identity, alpha)
			end
		end
	end
	local peau = self.peau
	local monde, parent, repos, locaux, force = self.monde, s.parent, s.repos, self.locaux, self.force
	for i = 1, #parent do
		local l = locaux[i]
		if force[i] then
			l = force[i] * l
		end
		monde[i] = (if parent[i] > 0 then monde[parent[i]] else self.racine) * repos[i] * l
		if peau and self.bones[i] then
			local q = self.tours[i]
			self.bones[i].Transform = q:Inverse() * l * q
		end
	end
	if peau then
		table.insert(lotPieces, peau)
		table.insert(lotCadres, self.racine * self.peauDecale)
	else
		local os, decale = self.os, self.decale
		for i, piece in self.pieces do
			table.insert(lotPieces, piece)
			table.insert(lotCadres, monde[os[i]] * decale[i])
		end
	end
end

-- Teinte tout le modèle (aperçu de construction, insecte gelé)
function Vue.teinter(self: Vue, couleur: Color3?, transparence: number)
	local h = self.dossier:FindFirstChildOfClass("Highlight")
	if couleur and not h then
		h = Instance.new("Highlight")
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.OutlineTransparency = 0.3
		h.Parent = self.dossier
	end
	if h then
		h.Enabled = couleur ~= nil
		h.FillColor = couleur or h.FillColor
		h.OutlineColor = couleur or h.OutlineColor
		h.FillTransparency = transparence
	end
end

function Vue.detruire(self: Vue)
	self.dossier:Destroy()
end

return Modeles
