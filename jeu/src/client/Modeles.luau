--!strict
--[[
Montre et anime un modèle de l'arsenal ou un insecte.

	local v = Modeles.creer("Fourmi", dossier)
	v:placer(cframe) ; v:jouer("Marche", 1.5) ; v:avancer(dt) ; v:detruire()
	Modeles.dessiner()      -- une fois par image, après tous les avancer()
	Modeles.creer("EpeePetale", dossier, nil, "Lave") -- la même arme avec un skin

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

-- Un style de la boutique : `tons` du plus foncé au plus clair remplacent les couleurs du modèle.
-- `selon` : couleur d'origine -> numéro du ton ; les autres couleurs ne changent pas.
export type Teinte = { id: string, tons: { string }, selon: { [string]: number }? }

local function clarte(c: Color3): number
	return 0.3 * c.R + 0.55 * c.G + 0.15 * c.B
end

local function teindre(g: Gabarit, t: Teinte): Gabarit
	local n: Gabarit = { pieces = {}, os = g.os, decale = g.decale }
	local mini, maxi = 1, 0
	for _, p in g.pieces do
		mini, maxi = math.min(mini, clarte(p.Color)), math.max(maxi, clarte(p.Color))
	end
	for i, p in g.pieces do
		local c = p:Clone() :: Part
		local k: number? = nil -- place dans les tons, de 1 au dernier
		if t.selon then
			k = t.selon["#" .. p.Color:ToHex()]
		else
			k = 1 + (clarte(p.Color) - mini) / math.max(0.01, maxi - mini) * (#t.tons - 1)
		end
		if k then
			local bas = math.clamp(math.floor(k), 1, #t.tons)
			local haut = math.min(bas + 1, #t.tons)
			c.Color = Color3.fromHex(t.tons[bas]):Lerp(Color3.fromHex(t.tons[haut]), k - bas)
		end
		n.pieces[i] = c
	end
	return n
end

-- Les skins d'une arme (assets/skins) : d'autres pièces sur les mêmes os, chargées quand on en a besoin
local function skinDe(objet: string, theme: string): any?
	local d = (RS :: any).Modeles:FindFirstChild("skins")
	local m = d and d:FindFirstChild(objet)
	return if m then (require :: any)(m)[theme] else nil
end

-- Les Parts d'un modèle, fabriquées une fois puis copiées
local function gabarit(id: string, s: Source, teinte: Teinte?, skin: any?, cle: string?): Gabarit
	if teinte then
		local cle = id .. "|" .. teinte.id
		if not gabarits[cle] then
			gabarits[cle] = teindre(gabarit(id, s), teinte)
		end
		return gabarits[cle]
	end
	local nom = cle or id
	if gabarits[nom] then
		return gabarits[nom]
	end
	local m = skin or s.modeles[id]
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
		p.Material = Enum.Material.SmoothPlastic -- jamais de Neon : son halo est trop fluo
		p.CastShadow = p.Size.Magnitude > 1.2
		g.pieces[i + 1] = p
		g.os[i + 1] = buffer.readu8(b, o)
		g.decale[i + 1] = CFrame.new(Vector3.new(buffer.readi16(b, o + 2), buffer.readi16(b, o + 4), buffer.readi16(b, o + 6)) / 200)
	end
	gabarits[nom] = g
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

-- La pose d'une animation à l'instant `t`, os par os : sert à animer le corps du joueur
function Modeles.pose(id: string, nom: string, t: number): { [string]: CFrame }
	local f = Catalogue[id]
	local s = charger(f.objet, f.famille)
	local a = s.anims[nom]
	local p, temps = poses(a), a.temps
	t = math.clamp(t, 0, a.duree)
	local k = 1
	while k < #temps - 1 and temps[k + 1] <= t do
		k += 1
	end
	local x = math.clamp((t - temps[k]) / (temps[k + 1] - temps[k]), 0, 1)
	local res = {}
	for i, piste in a.pistes do
		res[s.os[piste[1]][1]] = p[k][i]:Lerp(p[k + 1][i], x)
	end
	return res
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
	echelle: number,
	surplus: { anim: Anim, t: number }?, -- un sursaut joué par-dessus l'animation en cours
	montage: Montage?,
}, Vue))

-- Un modèle qui s'assemble : ses blocs arrivent par groupes, du bas vers le haut
type Montage = {
	t: number, duree: number, poses: number, -- groupes déjà en place
	groupes: { { centre: Vector3, de: Vector3, tour: Vector3, depart: number, pose: boolean } }?,
	qui: { number }, -- groupe de chaque bloc
}

-- `blocs` : toujours fait de Parts, même si le vrai maillage est là
function Modeles.creer(id: string, parent: Instance, teinte: Teinte?, theme: string?, blocs: boolean?): Vue
	local f = Catalogue[id]
	local s = charger(f.objet, f.famille)
	local dossier = Instance.new("Model")
	dossier.Name = id
	local self: Vue = setmetatable({
		id = id, source = s, dossier = dossier, pieces = {}, os = {}, decale = {}, peau = nil, bones = {}, tours = {}, peauDecale = CFrame.identity,
		racine = CFrame.identity, locaux = table.create(#s.os, CFrame.identity), monde = table.create(#s.os, CFrame.identity),
		force = {}, anim = nil, nom = "", t = 0, vitesse = 1, fondu = 1, suite = nil, fini = false, echelle = 1,
		surplus = nil, montage = nil,
	}, Vue) :: any
	local skin = if theme then skinDe(f.objet, theme) else nil
	local maillages = RS:FindFirstChild("Maillages")
	local source = maillages and maillages:FindFirstChild(id)
	-- un maillage a ses couleurs peintes : avec un style ou un skin, on prend toujours les Parts
	if not blocs and not teinte and not skin and source and source:IsA("MeshPart") then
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
		-- le skin est le même pour les deux niveaux de l'arme
		local g = gabarit(id, s, teinte, skin, if skin then `{f.objet}|{theme}` else nil)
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

-- Agrandit tout le modèle, os compris. Une seule fois, juste après l'avoir créé.
function Vue.grandir(self: Vue, k: number)
	self.echelle = k
	self.dossier:ScaleTo(k)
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

-- Montre un instant précis d'une animation, sans la laisser avancer toute seule
function Vue.regler(self: Vue, nom: string, t: number)
	if self.nom ~= nom then
		self:jouer(nom, 0)
	end
	self.vitesse, self.t, self.fini = 0, t, false
end

-- Tourne un os en plus de l'animation (tourelles qui visent)
function Vue.tourner(self: Vue, os: string, cf: CFrame)
	local i = self.source.noms[os]
	if i then
		self.force[i] = cf
	end
end

-- Joue une animation courte par-dessus celle en cours : l'insecte sursaute sans cesser de marcher
function Vue.sursauter(self: Vue, nom: string)
	local a = self.source.anims[nom]
	local avant = self.surplus
	if a and not (avant and avant.t < 0.14) then
		self.surplus = { anim = a, t = 0 }
	end
end

local ARRIVE = 0.3 -- secondes de vol d'un groupe de blocs
function Vue.monter(self: Vue, duree: number)
	self.montage = { t = 0, duree = duree, poses = 0, groupes = nil, qui = {} }
end

-- Range les blocs en groupes : même os, même étage, même côté
local function grouper(self: Vue, m: Montage)
	local cles: { [string]: number } = {}
	local groupes, nombre, haut = {}, {}, 0.1
	for i in self.pieces do
		local p = self.racine:PointToObjectSpace((self.monde[self.os[i]] * self.decale[i]).Position)
		local tranche = math.max(1, self.pieces[i].Size.Magnitude * 0.6)
		local cle = `{self.os[i]},{p.Y // 1.5},{p.X // 2.5},{p.Z // 2.5},{if tranche > 3 then i else 0}`
		local g = cles[cle]
		if not g then
			g = #groupes + 1
			cles[cle] = g
			groupes[g], nombre[g] = { centre = Vector3.zero, de = Vector3.zero, tour = Vector3.zero, depart = 0, pose = false }, 0
		end
		groupes[g].centre += p
		nombre[g] += 1
		m.qui[i] = g
	end
	local ordre = {}
	for g, x in groupes do
		x.centre /= nombre[g]
		haut = math.max(haut, x.centre.Y)
		ordre[g] = g
	end
	table.sort(ordre, function(a, b)
		return groupes[a].centre.Y < groupes[b].centre.Y
	end)
	for rang, g in ordre do
		local x = groupes[g]
		local cote = x.centre * Vector3.new(1, 0, 1)
		cote = if cote.Magnitude > 0.3 then cote.Unit else Vector3.new(math.sin(rang * 2.4), 0, math.cos(rang * 2.4))
		x.depart = (m.duree - ARRIVE) * (rang - 1) / math.max(1, #ordre - 1)
		x.de = cote * (2.5 + 1.5 * (rang % 3)) + Vector3.new(0, 4 + rang % 4, 0)
		x.tour = Vector3.new(math.sin(rang * 1.7), math.sin(rang * 2.9), math.sin(rang * 0.8)) * 2
	end
	m.groupes = groupes
end

-- Où est le bloc `i` pendant l'assemblage, à la place de `cf`
local function enVol(self: Vue, m: Montage, i: number, cf: CFrame): CFrame
	local x = (m.groupes :: any)[m.qui[i]]
	local u = (m.t - x.depart) / ARRIVE
	if u <= 0 then
		return self.racine * CFrame.new(0, -400, 0) -- pas encore sorti du sac
	elseif u >= 1 then
		return cf
	end
	-- il dépasse un tout petit peu sa place avant de s'y caler
	local r = 1 - u
	local reste = r * r * (2.7 * r - 1.7)
	local l = self.racine:ToObjectSpace(cf)
	return self.racine * CFrame.new(x.centre + x.de * reste) * CFrame.Angles(x.tour.X * reste, x.tour.Y * reste, x.tour.Z * reste) * CFrame.new(-x.centre) * l
end

-- Position d'un os dans le monde
function Vue.ou(self: Vue, os: string): CFrame
	local i = self.source.noms[os]
	return if i then self.monde[i] else self.racine
end

-- `lot` : pour un modèle montré dans un menu, ses pièces vont dans ces deux listes au lieu de celles du monde
function Vue.avancer(self: Vue, dt: number, lot: { pieces: { BasePart }, cadres: { CFrame } }?)
	local lotPieces = if lot then lot.pieces else lotPieces
	local lotCadres = if lot then lot.cadres else lotCadres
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
	local saut: { [number]: CFrame }? = nil
	local surplus = self.surplus
	if surplus then
		surplus.t += dt
		local b = surplus.anim
		if surplus.t >= b.duree then
			self.surplus = nil
		else
			local p, temps = poses(b), b.temps
			local k = 1
			while k < #temps - 1 and temps[k + 1] <= surplus.t do
				k += 1
			end
			local f = math.clamp((surplus.t - temps[k]) / (temps[k + 1] - temps[k]), 0, 1)
			local ajoute = {}
			for i, piste in b.pistes do
				-- les pattes et les ailes continuent ce qu'elles faisaient
				local nom = s.os[piste[1]][1]
				if string.sub(nom, 1, 5) ~= "Patte" and string.sub(nom, 1, 4) ~= "Aile" then
					ajoute[piste[1]] = p[k][i]:Lerp(p[k + 1][i], f)
				end
			end
			saut = ajoute
		end
	end
	local peau, k = self.peau, self.echelle
	local monde, parent, repos, locaux, force = self.monde, s.parent, s.repos, self.locaux, self.force
	for i = 1, #parent do
		local l = locaux[i]
		if saut and saut[i] then
			l *= saut[i]
		end
		if force[i] then
			l = force[i] * l
		end
		monde[i] = (if parent[i] > 0 then monde[parent[i]] else self.racine) * repos[i] * l
		if peau and self.bones[i] then
			local q = self.tours[i]
			local tour = q:Inverse() * l * q
			self.bones[i].Transform = if k == 1 then tour else tour.Rotation + tour.Position * k
		end
	end
	if peau then
		table.insert(lotPieces, peau)
		table.insert(lotCadres, self.racine * (self.peauDecale.Rotation + self.peauDecale.Position * k))
	else
		local os, decale = self.os, self.decale
		local m = self.montage
		if m then
			if not m.groupes then
				grouper(self, m)
			end
			m.t += dt
			for _, x in m.groupes :: any do
				if not x.pose and m.t >= x.depart + ARRIVE * 0.8 then
					x.pose = true
					m.poses += 1
				end
			end
			if m.t >= m.duree then
				self.montage, m = nil, nil
			end
		end
		for i, piece in self.pieces do
			table.insert(lotPieces, piece)
			local cf = monde[os[i]] * decale[i]
			if k ~= 1 then
				local l = self.racine:ToObjectSpace(cf)
				cf = self.racine * (l.Rotation + l.Position * k)
			end
			if m then
				cf = enVol(self, m, i, cf)
			end
			table.insert(lotCadres, cf)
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
