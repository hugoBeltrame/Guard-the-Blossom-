--!strict
-- Dessine et anime les murs, tourelles et pièges ; montre les cases et l'aperçu du mode construction.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Catalogue = require(RS.Jeu.Catalogue)
local E = require(RS.Jeu.Equilibrage)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)

local Constructions = {}
type Suivi = { bloc: BasePart, vue: Modeles.Vue, famille: string, dort: boolean, attente: number, cible: Vector3?, lacet: number, tangage: number, places: { string }, poses: number? }
local suivis: { [BasePart]: Suivi } = {}
local dossier = Instance.new("Folder")
dossier.Name = "VueConstructions"
dossier.Parent = workspace

-- Dans un angle droit, un petit pilier bouche le coin entre les deux murs
local coins: { [string]: { id: string, vue: Modeles.Vue } } = {}
local COINS_BAS = { Muret = 7 } :: { [string]: number } -- pilier enfoncé derrière les murets
local function refaireCoins()
	local murs: { [string]: Suivi } = {}
	local pris: { [string]: boolean } = {}
	for _, s in suivis do
		if s.vue.nom ~= "Destruction" then
			local bord = Grille.genre(s.vue.id) == "bord"
			for _, cle in s.places do
				murs[cle] = if bord then s else murs[cle]
				pris[cle] = true
			end
		end
	end
	local voulus: { [string]: { id: string, cf: CFrame } } = {}
	for cle, s in murs do
		local sens, a, b = string.match(cle, "^(%a),(%-?%d+),(%-?%d+)$")
		if sens == "x" then
			local i, j = tonumber(a) :: number, tonumber(b) :: number
			for bout = 0, 1 do
				local haut, bas = murs[`z,{i + bout},{j - 1}`], murs[`z,{i + bout},{j}`]
				local suite = murs[`x,{i + (if bout == 0 then -1 else 1)},{j}`]
				local autre = haut or bas
				-- un vrai coin : deux murs seulement, à angle droit
				if autre and not (haut and bas) and not suite and not pris[`c,{i + bout},{j}`] then
					local f, g = Catalogue[s.vue.id], Catalogue[autre.vue.id]
					local bois = if f.rang < g.rang then f else g
					local y = math.min(s.vue.racine.Y, autre.vue.racine.Y)
					local creux = math.max(COINS_BAS[f.objet] or 0, COINS_BAS[g.objet] or 0)
					voulus[`{i + bout},{j}`] = {
						id = Catalogue.PilierBois.modeles[bois.rang],
						cf = CFrame.new((i + bout) * E.CASE, y - creux, j * E.CASE),
					}
				end
			end
		end
	end
	for cle, c in coins do
		local v = voulus[cle]
		if not v or v.id ~= c.id or (v.cf.Position - c.vue.racine.Position).Magnitude > 0.1 then
			c.vue:detruire()
			coins[cle] = nil
		end
	end
	for cle, v in voulus do
		if not coins[cle] then
			local vue = Modeles.creer(v.id, dossier)
			vue:placer(v.cf)
			vue:avancer(0)
			coins[cle] = { id = v.id, vue = vue }
		end
	end
end

local BRUITS = { Ouvrir = "porte_ouvre", Fermer = "porte_ferme", Demontage = "supprimer" } :: { [string]: string }

-- le vent, le pollen et le rayon font déjà leur bruit avec leur effet
local MUETTES = { MoulinPetales = true, LotusSoigneur = true, Tournesol = true } :: { [string]: boolean }

local function abimer(s: Suivi)
	local pv = s.bloc:GetAttribute("Pv") :: number
	s.vue:teinter(if pv < 0.35 then Color3.fromHex("#ff3a3a") else nil, 0.75)
end

-- Une tourelle s'assemble bloc par bloc, du socle jusqu'en haut. Ensuite seulement on met son vrai modèle.
local function assembler(s: Suivi, id: string, pied: CFrame, duree: number)
	s.vue = Modeles.creer(id, dossier, nil, nil, true)
	s.vue:placer(pied)
	s.vue:jouer("Repos")
	s.vue:monter(duree)
	s.poses = 0
end

local dernierBruit = 0
local function avancerMontage(s: Suivi)
	local m = s.vue.montage
	if m then
		-- chaque groupe qui se cale fait un petit bruit, sans mitrailler
		if m.poses > (s.poses or 0) then
			s.poses = m.poses
			if os.clock() > dernierBruit + 0.09 then
				dernierBruit = os.clock()
				Sons.jouer("poser", s.bloc.Position, 0.35)
			end
		end
		return
	end
	local vieux = s.vue
	s.poses = nil
	s.vue = Modeles.creer(vieux.id, dossier)
	s.vue:placer(vieux.racine)
	s.vue:jouer(vieux.nom, vieux.vitesse, vieux.suite)
	s.vue.t, s.vue.fondu, s.vue.fini, s.vue.force = vieux.t, 1, vieux.fini, vieux.force
	s.vue:avancer(0)
	vieux:detruire()
	abimer(s)
	Effets.eclats(vieux.racine.Position + Vector3.new(0, 1, 0), Color3.fromHex("#e6c07a"), 10, 24)
	Sons.jouer("fabriquer", s.bloc.Position, 0.7)
end

local function suivre(bloc: BasePart)
	local id = bloc:GetAttribute("Modele") :: string
	local pied = bloc:GetAttribute("Pied") :: CFrame
	local famille = Catalogue[id].famille
	local boucle = if famille == "murs" then nil else "Repos"
	local s: Suivi = { bloc = bloc, vue = Modeles.creer(id, dossier), famille = famille, dort = false, attente = 0, cible = nil, lacet = 0, tangage = 0, places = {} }
	suivis[bloc] = s
	s.vue:placer(pied)
	if famille == "tourelles" and bloc:GetAttribute("Etat") == nil then
		s.vue:detruire()
		assembler(s, id, pied, 1.15)
	else
		s.vue:jouer("Construction", 1, boucle)
	end
	s.places = string.split(bloc:GetAttribute("Places") :: string, ";")
	refaireCoins()
	Effets.eclats(pied.Position + Vector3.new(0, 1, 0), Color3.fromHex("#e6c07a"), 12, 26)
	Sons.jouer(if string.find(id, "Pierre") then "poser_pierre" else "poser", pied.Position)
	bloc:GetAttributeChangedSignal("Etat"):Connect(function()
		local nom = string.split(bloc:GetAttribute("Etat") :: string, ":")[1]
		s.dort = false
		s.cible = bloc:GetAttribute("Cible") :: Vector3?
		local bruit = BRUITS[nom]
		local objet = Catalogue[s.vue.id].objet
		if nom == "Tir" and not MUETTES[objet] then
			bruit = Sons.choisir("tour_" .. s.vue.id, "tour_" .. objet, "tourelle_tir")
		elseif nom == "Declenche" then
			bruit = Sons.choisir("piege_" .. objet, "piege")
		end
		local demonte = nom == "Demontage"
		if demonte then
			nom = "Destruction"
		end
		if not demonte and (nom == "Destruction" or nom == "Touche") then
			bruit = if string.find(s.vue.id, "Pierre") then "casse_pierre" else "casse_bois"
		end
		if bruit then
			Sons.jouer(bruit, pied.Position, if nom == "Touche" then 0.45 else 1)
		end
		-- une porte ouverte le reste quand elle est touchée
		if nom == "Touche" and (s.vue.nom == "Ouvrir" or s.vue.nom == "Construction" and not s.vue.fini) then
			return
		end
		s.vue:jouer(nom, 1, if nom == "Destruction" then nil else boucle)
		if nom == "Destruction" then
			refaireCoins()
			Effets.eclats(bloc.Position, Color3.fromHex(if demonte then "#ffd84a" else "#8f88a8"), 14, 34)
		end
	end)
	bloc:GetAttributeChangedSignal("Pv"):Connect(function()
		abimer(s)
	end)
	bloc:GetAttributeChangedSignal("Modele"):Connect(function()
		-- améliorée : le nouveau modèle se monte à la place de l'ancien
		local vieux = s.vue
		if famille == "tourelles" then
			assembler(s, bloc:GetAttribute("Modele") :: string, pied, 1.4)
			s.vue.force = vieux.force
		else
			s.vue = Modeles.creer(bloc:GetAttribute("Modele") :: string, dossier)
			s.vue:placer(pied)
			s.vue:jouer("Construction", 1, boucle)
		end
		s.dort = false
		vieux:detruire()
		abimer(s)
		refaireCoins()
		Effets.eclats(pied.Position + Vector3.new(0, 3, 0), Color3.fromHex("#ffd84a"), 22, 34)
		Sons.jouer("fabriquer", pied.Position)
	end)
end

function Constructions.commencer()
	local source = workspace:WaitForChild("Constructions")
	source.ChildAdded:Connect(function(b)
		suivre(b :: BasePart)
	end)
	for _, b in source:GetChildren() do
		suivre(b :: BasePart)
	end
	source.ChildRemoved:Connect(function(b)
		local s = suivis[b :: BasePart]
		if s then
			s.vue:detruire()
			suivis[b :: BasePart] = nil
			refaireCoins()
		end
	end)
end

function Constructions.avancer(dt: number, camera: CFrame)
	for bloc, s in suivis do
		if s.dort then
			continue
		end
		s.attente += dt
		local d = (bloc.Position - camera.Position).Magnitude
		if s.attente < (if s.famille ~= "murs" and s.vue.nom == "Repos" and not s.poses and d > 90 then 0.2 else 0) then
			continue
		end
		if s.cible then
			local rel = (s.vue.racine :: CFrame):PointToObjectSpace(s.cible)
			local but = math.atan2(-rel.X, -rel.Z)
			local ecart = (but - s.lacet + math.pi) % (2 * math.pi) - math.pi
			s.lacet += ecart * math.min(1, s.attente * 9)
			s.tangage += (math.clamp(math.atan2(rel.Y - 5, Vector2.new(rel.X, rel.Z).Magnitude), -0.6, 0.6) - s.tangage) * math.min(1, s.attente * 9)
			s.vue:tourner("Tourelle", CFrame.Angles(0, s.lacet, 0))
			s.vue:tourner("Canon", CFrame.Angles(s.tangage, 0, 0))
		end
		s.vue:avancer(s.attente)
		s.attente = 0
		if s.poses then
			avancerMontage(s)
		end
		-- un mur posé ne bouge plus : on arrête de le calculer
		if s.famille == "murs" and s.vue.fini then
			s.dort = true
		end
	end
end

------------------------------------------------------------ mode construction
type Visee = { i: number, k: number, tour: number, ok: boolean, raison: string? }
local actif, outil, piece, pivot = false, "", "", 0
local apercu: Modeles.Vue? = nil
local visee: Visee? = nil
local survolee: Suivi? = nil -- la construction montrée avec les outils « améliorer » et « supprimer »

local VERT, ROUGE, OR = Color3.fromHex("#7dff6a"), Color3.fromHex("#ff3a3a"), Color3.fromHex("#ffd84a")

-- Ce qui est posé en haut de chaque place
type Prise = { objet: string, suivi: Suivi }
local function occupation(): { [string]: Prise }
	local res: { [string]: Prise }, hauts: { [string]: number } = {}, {}
	for bloc, s in suivis do
		if bloc.Parent and s.vue.nom ~= "Destruction" then
			local y = s.vue.racine.Y
			for _, cle in s.places do
				if y > (hauts[cle] or -math.huge) then
					res[cle], hauts[cle] = { objet = Catalogue[s.vue.id].objet, suivi = s }, y
				end
			end
		end
	end
	return res
end

-- Les carrés au sol autour du joueur : un par bloc de la map, exactement dessus
local RAYON = 8
local carres: { Part } = {}
local plateau = Instance.new("Folder")
plateau.Name = "Cases"
local dernierPlateau = 0
local BLANC, ORANGE = Color3.fromHex("#fff6fb"), Color3.fromHex("#ff9a5a")
local function dessinerCases(prises: { [string]: Prise })
	local corps = Players.LocalPlayer.Character
	local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return
	end
	-- les blocs sous la pièce montrée
	local dessous: { [string]: boolean } = {}
	local v = visee
	if v and piece ~= "" then
		for _, b in Grille.blocs(piece, v.i, v.k, v.tour) do
			dessous[b[1] .. "," .. b[2]] = true
		end
	end
	local ci, cj = Grille.case(r.Position)
	local n = 0
	for i = ci - RAYON, ci + RAYON do
		for j = cj - RAYON, cj + RAYON do
			n += 1
			local p = carres[n]
			if not p then
				p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Size, p.Material = Vector3.new(E.CASE - 0.4, 0.12, E.CASE - 0.4), Enum.Material.SmoothPlastic
				p.Parent = plateau
				carres[n] = p
			end
			local cle = i .. "," .. j
			local x, z = (i + 0.5) * E.CASE, (j + 0.5) * E.CASE
			local y = Grille.bloc(i, j)
			local d = math.sqrt(x * x + z * z)
			if y < -0.5 or d < E.ZONE_MIN or d > E.ZONE_MAX or (i - ci) ^ 2 + (j - cj) ^ 2 > RAYON * RAYON + 2 then
				p.Transparency = 1
				continue
			end
			local pris = prises["s," .. cle]
			local socle = pris ~= nil and pris.objet == "Socle" and piece ~= "" and Catalogue[piece].famille == "tourelles"
			local bon = not pris or socle
			local montre = dessous[cle] and v ~= nil
			p.Color = if montre then (if (v :: Visee).ok then VERT else ROUGE) elseif bon then BLANC else ORANGE
			p.Transparency = if montre then 0.35 elseif bon then 0.68 else 0.55
			local pos = Vector3.new(x, y + (if socle then E.collisions.Socle.Y else 0) + 0.14, z)
			if p.Position ~= pos then
				p.Position = pos
			end
		end
	end
end

local function ranger()
	if apercu then
		apercu:detruire()
		apercu = nil
	end
	if survolee then
		abimer(survolee)
		survolee = nil
	end
	visee = nil
end

-- `quel` : "poser", "ameliorer" ou "supprimer"
function Constructions.mode(oui: boolean, id: string?, quel: string?)
	local neuf = quel or "poser"
	local voulu = if oui and neuf == "poser" and id then id else ""
	if oui == actif and neuf == outil and voulu == piece then
		return
	end
	ranger()
	actif, outil, piece = oui, neuf, voulu
	plateau.Parent = if oui then dossier else nil
	dernierPlateau = 0
	if piece ~= "" then
		apercu = Modeles.creer(piece, dossier)
		if Catalogue[piece].famille ~= "murs" then
			(apercu :: Modeles.Vue):jouer("Repos")
		end
	end
end

function Constructions.pivoter()
	pivot = (pivot + 1) % 4
end

-- La construction sous le curseur, avec les outils « améliorer » et « supprimer »
function Constructions.cible(): (BasePart?, string?)
	local s = survolee
	return if s then s.bloc else nil, if s then s.vue.id else nil
end

-- Le rayon tombe souvent sur une boîte rangée dans le bloc : on remonte jusqu'à la construction
local function touchee(p: Instance): Suivi?
	local q: Instance? = p
	while q and q ~= workspace do
		local s = suivis[q :: BasePart]
		if s then
			return s
		end
		q = q.Parent
	end
	return nil
end
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include

-- (x, y) : le point de l'écran sous la souris ou le doigt
-- `depuis` et `vers` : sans souris, où est le joueur et où il regarde
function Constructions.viser(dt: number, x: number, y: number, depuis: Vector3?, vers: Vector3?)
	local cam = workspace.CurrentCamera
	local map = workspace:FindFirstChild("Map")
	local col = map and map:FindFirstChild("Collisions")
	if not actif or not col then
		return
	end
	local prises = occupation()
	dernierPlateau -= dt
	if dernierPlateau <= 0 then
		dernierPlateau = 0.15
		dessinerCases(prises)
	end
	local rayon = cam:ViewportPointToRay(x, y)

	if outil ~= "poser" then
		local s = nil
		if depuis and vers then
			-- la construction la plus proche devant le joueur : un mur est trop mince pour le viser au centre
			local mieux = math.huge
			for bloc, suivi in suivis do
				local e = (bloc.Position - depuis) * Vector3.new(1, 0, 1)
				local d = e.Magnitude
				local face = if d > 2 then e.Unit:Dot(vers) else 1
				if d < 18 and face > 0.4 and d * (2 - face) < mieux then
					s, mieux = suivi, d * (2 - face)
				end
			end
		else
			filtre.FilterDescendantsInstances = { workspace:FindFirstChild("Constructions") :: Instance }
			local r = workspace:Raycast(rayon.Origin, rayon.Direction * 200, filtre)
			s = if r then touchee(r.Instance) else nil
		end
		if s ~= survolee then
			if survolee then
				abimer(survolee)
			end
			survolee = s
		end
		if s then
			local f = Catalogue[s.vue.id]
			s.vue:teinter(if outil == "supprimer" then ROUGE elseif f.modeles[f.rang + 1] then OR else Color3.new(1, 1, 1), if outil == "supprimer" then 0.45 else 0.6)
		end
		return
	end

	local v = apercu
	if not v then
		return
	end
	-- on vise le sol à travers les murs ; seuls les socles comptent, pour poser une tourelle dessus
	local sols2: { Instance } = { col :: Instance }
	if Catalogue[piece].famille == "tourelles" then
		for bloc, s in suivis do
			if Catalogue[s.vue.id].objet == "Socle" then
				table.insert(sols2, bloc)
			end
		end
	end
	filtre.FilterDescendantsInstances = sols2
	local r = workspace:Raycast(rayon.Origin, rayon.Direction * 200, filtre)
	if not r then
		return
	end
	local p = r.Position - r.Normal * 0.05
	local i, k, tour = Grille.viser(piece, p, pivot, cam.CFrame.LookVector)
	local socle = touchee(r.Instance)
	if socle then
		-- une tourelle se centre toute seule sur le socle
		local a, b = string.match(socle.places[1], "^s,(%-?%d+),(%-?%d+)$")
		i, k = tonumber(a) or i, tonumber(b) or k
	end
	local function occupe(cle: string): (string?, any)
		local q = prises[cle]
		if q then
			return q.objet, q.suivi
		end
		return nil, nil
	end
	i, k = Grille.coller(piece, i, k, tour, occupe)
	local h, raison, _, seule = Grille.libre(piece, i, k, tour, occupe)
	visee = { i = i, k = k, tour = tour, ok = h ~= nil, raison = raison }
	local cf = Grille.cadre(piece, i, k, h or Grille.hauteur(piece, i, k, tour) or r.Position.Y, tour, seule ~= nil)
	v:placer(if (v.racine.Position - cf.Position).Magnitude > 60 then cf else v.racine:Lerp(cf, math.min(1, dt * 22)))
	v:avancer(dt)
	v:teinter(if h then VERT else ROUGE, 0.55)
end

-- Pose la pièce choisie, ou améliore ou supprime celle qu'on montre. Renvoie un message si c'est impossible.
function Constructions.agir(): string?
	if outil ~= "poser" then
		local bloc = Constructions.cible()
		if not bloc then
			return "Montre une construction"
		end
		Reseau.demander(if outil == "supprimer" then "Supprimer" else "Ameliorer", bloc)
		return nil
	end
	local d = visee
	if not d then
		return "Montre une case au sol"
	end
	if not d.ok then
		return d.raison
	end
	Reseau.demander("Poser", piece, d.i, d.k, d.tour)
	return nil
end

return Constructions
