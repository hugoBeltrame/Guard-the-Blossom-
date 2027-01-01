--!strict
-- Les insectes de la nuit. Le serveur ne déplace qu'une pièce invisible par insecte ;
-- chaque joueur dessine le modèle animé par-dessus (client/Insectes).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Monde = require(script.Parent.Monde)
local Navigation = require(script.Parent.Navigation)

local Insectes = {}

export type Vivant = {
	piece: Part,
	fiche: Catalogue.Fiche,
	stats: E.Insecte,
	pos: Vector3, -- au sol, ou à l'altitude de vol
	dir: Vector3,
	pv: number, max: number,
	degats: number, allure: number,
	chemin: { Vector3 }, etape: number, decale: Vector3,
	rayon: number,
	occupe: number, -- ne bouge plus avant cet instant
	coups: number,
	etat: string,
	mort: boolean,
	furie: boolean,
	transforme: number, -- pendant sa transformation, un boss encaisse presque tout
	effets: { [string]: { fin: number, tic: number, force: number } },
	recul: Vector3,
	ancre: number, -- résistance au recul, de 0 à 0,85 ; elle s'en va en quelques secondes
	pousse: number, -- dernière fois qu'on l'a repoussé
	butin: number,
}
-- Ce qui frappe : d'où vient le coup, et avec quel objet du catalogue. L'insecte réagit et meurt selon les deux.
export type Coup = { de: Vector3, objet: string }
Insectes.vivants = {} :: { Vivant }
Insectes.special = nil :: string? -- la nuit spéciale en cours (voir Equilibrage.speciales)
-- branchés par les autres modules, pour éviter qu'ils ne se demandent les uns les autres
Insectes.obstacle = nil :: ((Vector3, Vector3, number) -> any)? -- construction qui bloque le passage
Insectes.casser = nil :: ((any, number, Vivant?) -> ())?
Insectes.casserZone = nil :: ((Vector3, number, number) -> ())?
Insectes.etourdir = nil :: ((Vector3, number, number) -> ())?
Insectes.tue = nil :: ((Vivant, boolean?) -> ())? -- vrai si l'insecte s'est fait exploser tout seul

local dossier = Instance.new("Folder")
dossier.Name = "Insectes"
dossier.Parent = workspace

local PLAT = Vector3.new(1, 0, 1)
local numero = 0

local function etat(v: Vivant, nom: string, vitesse: number?)
	v.etat = nom
	numero += 1
	v.piece:SetAttribute("Allure", vitesse or 1)
	v.piece:SetAttribute("Etat", nom .. ":" .. numero)
end

local function altitude(v: Vivant): number
	return if v.fiche.vole then (if v.fiche.boss then 10 else 5) + v.rayon * 0.4 else 0
end

local function placer(v: Vivant)
	v.piece.CFrame = CFrame.lookAlong(v.pos, v.dir)
end

local function gros(v: Vivant): boolean
	return v.rayon >= Navigation.LARGE
end

-- Pousse un insecte sans le faire tomber à l'eau ni entrer dans un rocher
local function pousser(v: Vivant, pas: Vector3)
	local p = v.pos + pas * PLAT
	if v.fiche.vole or Navigation.permis(p.X, p.Z)
		or (not Navigation.permis(v.pos.X, v.pos.Z) and not Navigation.mouille(p.X, p.Z)) then
		v.pos = p
	end
end

function Insectes.creer(id: string, chemin: { Vector3 }, force: number): Vivant
	local fiche = Catalogue[id]
	local s = E.insectes[fiche.objet]
	local elite = fiche.rang == 2
	local pv = s.pv * (if elite then E.ELITE.pv else 1) * force
	local rayon = math.clamp(math.min(fiche.taille.X, fiche.taille.Z) / 2, 2, 11)
	local piece = Instance.new("Part")
	piece.Name = id
	piece.Size = Vector3.one
	piece.Transparency = 1
	piece.Anchored, piece.CanCollide, piece.CanQuery, piece.CanTouch = true, false, false, false
	local cote = (math.random() - 0.5) * math.max(2, 9 - rayon)
	local v: Vivant = {
		piece = piece, fiche = fiche, stats = s, pos = chemin[1], dir = Vector3.zAxis,
		pv = pv, max = pv,
		degats = s.degats * (if elite then E.ELITE.degats else 1),
		allure = s.allure * (if elite then E.ELITE.allure else 1) * (0.92 + math.random() * 0.16)
			* (if Insectes.special == "lune" then 1.2 elseif Insectes.special == "pluie" and fiche.vole then 0.7 else 1),
		chemin = chemin, etape = 2, decale = Vector3.new(cote, 0, cote), rayon = rayon,
		occupe = 0, coups = 0, etat = "", mort = false, furie = false, transforme = 0, effets = {}, recul = Vector3.zero, ancre = 0, pousse = 0,
		butin = (if elite then E.ELITE.butin else 1) * (if Insectes.special == "lune" then 2 elseif Insectes.special == "brume" then 1.5 else 1),
	}
	v.pos += Vector3.new(0, altitude(v), 0)
	v.dir = ((chemin[2] - chemin[1]) * PLAT).Unit
	piece:SetAttribute("Modele", id)
	piece:SetAttribute("Pv", 1)
	etat(v, "Apparition")
	v.occupe = os.clock() + fiche.anims.Apparition.duree
	placer(v)
	piece.Parent = dossier
	table.insert(Insectes.vivants, v)
	return v
end

function Insectes.vider()
	for _, v in Insectes.vivants do
		v.mort = true
	end
	table.clear(Insectes.vivants)
	dossier:ClearAllChildren()
end

local function enlever(v: Vivant)
	local i = table.find(Insectes.vivants, v)
	if i then
		table.remove(Insectes.vivants, i)
	end
end

-- `genre` : la façon de mourir (voir E.mort) ; `dir` : vers où le coup pousse
function Insectes.mourir(v: Vivant, seul: boolean?, genre: string?, dir: Vector3?)
	if v.mort then
		return
	end
	v.mort = true
	enlever(v)
	local nom = "Mort" .. (if v.effets.gel then "Gel" else genre or "")
	if nom == "MortPerce" and dir and dir:Dot(v.dir) > 0.3 then
		nom = "MortPerceDos"
	end
	if v.fiche.boss or not v.fiche.anims[nom] then
		nom = "Mort" -- chaque boss a la sienne
	end
	v.piece:SetAttribute("Coup", dir)
	etat(v, nom)
	task.delay(v.fiche.anims[nom].duree + 0.6, v.piece.Destroy, v.piece)
	if Insectes.tue then
		Insectes.tue(v, seul)
	end
end

function Insectes.blesser(v: Vivant, n: number, effet: string?, recul: Vector3?, coup: Coup?)
	if v.mort then
		return
	end
	if v.effets.gel then
		n *= 1.15
	end
	if os.clock() < v.transforme then
		n *= E.FURIE.armure
	end
	v.pv -= n
	local dir: Vector3? = nil
	if coup then
		local e = (v.pos - coup.de) * PLAT
		dir = if e.Magnitude > 0.1 then e.Unit else -v.dir
	end
	v.piece:SetAttribute("Coup", dir) -- rien quand c'est le feu ou le poison qui continue : il ne sursaute pas
	v.piece:SetAttribute("Pv", math.max(0, v.pv / v.max))
	Reseau.effet("Degats", v.pos + Vector3.new(0, v.fiche.taille.Y, 0), math.ceil(n))
	if recul then
		-- repoussé plusieurs fois de suite, il s'accroche au sol : on ne peut plus tenir une vague à distance sans fin
		local t = os.clock()
		v.ancre = math.max(0, v.ancre - (t - v.pousse) * 0.22)
		v.pousse = t
		v.recul += recul * (if v.fiche.boss then 0.08 else 4 / (2 + v.rayon)) * (1 - v.ancre)
		v.ancre = math.min(0.85, v.ancre + 0.4)
	end
	if effet == "feu" and Insectes.special == "pluie" then
		effet = nil -- la pluie éteint le feu
	end
	if effet then
		local duree = ({ feu = 4, poison = 6, gel = 3, eblouir = 3 } :: { [string]: number })[effet] or 0
		if v.fiche.boss then
			duree *= 0.4
		end
		v.effets[effet] = { fin = os.clock() + duree, tic = os.clock() + 0.5, force = math.max(4, n * 0.12) }
		v.piece:SetAttribute("Effet", effet)
	end
	if v.pv <= 0 then
		Insectes.mourir(v, nil, E.mort(if coup then coup.objet else nil, effet), dir)
	elseif v.fiche.boss and not v.furie and v.pv < v.max / 2 and v.fiche.anims.Rage then
		-- le boss passe en furie : animation, puis son autre modèle
		v.furie = true
		v.degats *= E.FURIE.degats
		v.allure *= E.FURIE.allure
		local rage: any = v.fiche.anims.Rage
		v.transforme = os.clock() + rage.duree / E.FURIE.vitesse
		v.occupe = v.transforme
		etat(v, "Rage", E.FURIE.vitesse)
		-- le changement de forme se cache dans l'éclat de lumière (voir client/Furie)
		task.delay((rage.bascule or 1) / E.FURIE.vitesse, function()
			if not v.mort then
				v.piece:SetAttribute("Modele", v.fiche.modeles[2])
			end
		end)
	end
end

-- `vise` : "sol", "air", ou rien pour tout le monde
local function convient(v: Vivant, vise: string?): boolean
	return vise == nil or (vise == "air") == (v.fiche.vole == true)
end
Insectes.convient = convient

function Insectes.zone(centre: Vector3, rayon: number, degats: number, effet: string?, vise: string?, objet: string?)
	local coup = if objet then { de = centre, objet = objet } else nil
	for _, v in table.clone(Insectes.vivants) do
		if convient(v, vise) then
			local d = (v.pos - centre).Magnitude - v.rayon
			if d < rayon then
				Insectes.blesser(v, degats * (1 - 0.5 * math.clamp(d / rayon, 0, 1)), effet, nil, coup)
			end
		end
	end
end

-- La seconde chance du sakura : tout ce qui est petit s'envole, les boss perdent un quart de leur vie
function Insectes.souffler()
	for _, v in table.clone(Insectes.vivants) do
		if v.fiche.boss then
			Insectes.blesser(v, v.max * 0.25)
		else
			Insectes.mourir(v, nil, "Vent", (v.pos * PLAT).Unit)
		end
	end
end

function Insectes.proche(p: Vector3, portee: number, vise: string?, sauf: { [Vivant]: boolean }?): Vivant?
	local choix, mieux = nil, portee
	for _, v in Insectes.vivants do
		if v.etat ~= "Apparition" and convient(v, vise) and not (sauf and sauf[v]) then
			local d = (v.pos - p).Magnitude - v.rayon
			if d < mieux then
				choix, mieux = v, d
			end
		end
	end
	return choix
end

local function joueurProche(p: Vector3, portee: number): (Humanoid?, Vector3?)
	local choix, ou, mieux = nil, nil, portee
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if h and r and h.Health > 0 then
			local d = ((r.Position - p) * Vector3.new(1, 0.6, 1)).Magnitude
			if d < mieux then
				choix, ou, mieux = h, r.Position, d
			end
		end
	end
	return choix, ou
end

local function frapperJoueur(v: Vivant, h: Humanoid, n: number, ou: Vector3)
	local j = Players:GetPlayerFromCharacter(h.Parent :: Model)
	-- le bouclier bloque les coups de face
	local garde = j and j:GetAttribute("Garde")
	if type(garde) == "number" and garde > os.clock() then
		local r = (h.Parent :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and ((v.pos - ou) * PLAT).Unit:Dot(r.CFrame.LookVector) > 0.1 then
			Reseau.effet("Bloque", ou)
			return
		end
	end
	h:TakeDamage(math.min(n, E.COUP_MAX))
	if v.stats.effet == "poison" then
		task.spawn(function()
			for _ = 1, 4 do
				task.wait(1)
				if h.Health > 0 then
					h:TakeDamage(3)
				end
			end
		end)
	end
end

-- Lance l'attaque sur une cible ; les dégâts tombent au moment où l'animation touche
local function attaquer(v: Vivant, cible: string, quoi: any, ou: Vector3)
	v.coups += 1
	local special = v.fiche.anims.Attaque2 ~= nil and v.coups % 3 == 0
	local nom = if special then "Attaque2" else "Attaque"
	local a = v.fiche.anims[nom]
	local plat = (ou - v.pos) * PLAT
	if plat.Magnitude > 0.1 then
		v.dir = plat.Unit
	end
	placer(v)
	etat(v, nom)
	v.occupe = os.clock() + a.duree + (if v.stats.tir then 0.8 else 0.15)
	local impacts = a.impacts or { a.duree / 2 }
	for _, t in impacts do
		task.delay(t, function()
			if v.mort then
				return
			end
			local n = v.degats / #impacts * (if special then 1.4 else 1)
			if v.stats.explose then
				Reseau.effet("Explosion", v.pos, v.stats.explose, if v.fiche.rang == 2 then "#a8ff4a" else "#ffd84a")
				if (v.pos * PLAT).Magnitude < Arbre.RAYON + v.stats.explose then
					Arbre.blesser(n)
				end
				if Insectes.casserZone then
					Insectes.casserZone(v.pos, v.stats.explose, n)
				end
				local h, p = joueurProche(v.pos, v.stats.explose)
				if h and p then
					frapperJoueur(v, h, n * 0.6, p)
				end
				Insectes.mourir(v, true, "Explose")
				return
			end
			if v.stats.tir then
				Reseau.effet("Tir", v.pos + Vector3.new(0, 2, 0), ou, 0.25, if v.fiche.rang == 2 then "#a8ff4a" else "#ffb01f", 1.4)
			end
			if cible == "arbre" then
				Arbre.blesser(n)
				Reseau.effet("CoupArbre", ou)
			elseif cible == "piece" and Insectes.casser then
				Insectes.casser(quoi, n, v)
			elseif cible == "joueur" then
				local h = quoi :: Humanoid
				local r = h.Parent and (h.Parent :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and h.Health > 0 and ((r.Position - v.pos) * PLAT).Magnitude < v.rayon + 8 then
					frapperJoueur(v, h, n, r.Position)
				end
			end
			if special then
				Reseau.effet("Onde", v.pos * PLAT + Vector3.new(0, (Navigation.pont(v.pos.X, v.pos.Z) or Grille.sol(v.pos.X, v.pos.Z) or 16) + 0.5, 0), 24)
				if Insectes.casserZone then
					Insectes.casserZone(v.pos, 24, n * 0.5)
				end
				if v.fiche.objet == "Tisseuse" and Insectes.etourdir then
					Insectes.etourdir(v.pos, 45, 5) -- la toile bloque les tourelles
				end
				for _, j in Players:GetPlayers() do
					local c = j.Character
					local h = c and c:FindFirstChildOfClass("Humanoid")
					local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
					if h and r and ((r.Position - v.pos) * PLAT).Magnitude < 24 then
						frapperJoueur(v, h, math.min(40, n * 0.45), r.Position)
					end
				end
			end
		end)
	end
	if special and v.fiche.objet == "Reine" then
		task.delay(1.5, function()
			for _ = 1, 3 do
				if not v.mort and #Insectes.vivants < E.MAX_INSECTES then
					local p = v.pos + Vector3.new(math.random(-12, 12), 0, math.random(-12, 12))
					local reste = { p * PLAT + Vector3.new(0, 16, 0), Vector3.new(0, 16, 0) }
					Insectes.creer("Frelon", reste, v.max / E.insectes.Reine.pv)
				end
			end
		end)
	end
end

local function effets(v: Vivant, t: number): number
	local lent = 1
	for nom, e in v.effets do
		if t > e.fin then
			v.effets[nom] = nil
			if next(v.effets) == nil then
				v.piece:SetAttribute("Effet", nil)
			end
		else
			if nom == "gel" then
				lent = if v.fiche.boss then 0.75 else 0.45
			elseif nom == "eblouir" then
				lent = 0
			elseif t >= e.tic then
				e.tic = t + 0.5
				local meurt = v.pv <= e.force
				Insectes.blesser(v, e.force, if meurt then nom else nil)
				if v.mort then
					return 0
				end
			end
		end
	end
	return lent
end

local function avancer(v: Vivant, t: number, dt: number)
	local lent = effets(v, t)
	if v.mort then
		return
	end
	if v.recul.Magnitude > 0.05 then
		local pas = v.recul * math.min(1, dt * 7)
		v.recul -= pas
		pousser(v, pas)
		placer(v)
	end
	if t < v.occupe or lent == 0 then
		return
	end

	-- un joueur trop près des chasseurs devient leur cible
	local chasse = v.stats.chasse or (if v.fiche.boss then 0 else 7)
	local h, ou = joueurProche(v.pos, chasse + v.rayon)
	local portee = v.rayon + 3.5
	local but: Vector3
	local ecart = if ou then (ou - v.pos) * PLAT else Vector3.zero
	if h and ou and ecart.Magnitude < portee + 1 then
		attaquer(v, "joueur", h, ou)
		return
	end
	-- on ne poursuit pas un joueur à travers l'eau ou un rocher : on continue sur le chemin
	if ou and (v.fiche.vole or Navigation.droit(v.pos, v.pos + ecart.Unit * (ecart.Magnitude - portee))) then
		but = ou
	else
		local loin = (v.pos * PLAT).Magnitude
		local tir = v.stats.tir or 0
		if loin < Arbre.RAYON + math.max(portee, tir) then
			attaquer(v, "arbre", nil, (v.pos * PLAT).Unit * (Arbre.RAYON - 1) + Vector3.new(0, 20, 0))
			return
		end
		if v.fiche.vole then
			but = Vector3.new(0, 16, 0)
		else
			local n = #v.chemin
			while v.etape < n and ((v.chemin[v.etape] + v.decale - v.pos) * PLAT).Magnitude < 5 + v.rayon * 0.5 do
				v.etape += 1
			end
			-- après une poursuite ou un recul, on reprend le chemin sans revenir en arrière
			local reste = Navigation.reste(v.pos, gros(v)) + 6
			while v.etape < n and v.etape > 2 and Navigation.reste(v.chemin[v.etape], gros(v)) > reste do
				v.etape += 1
			end
			-- chacun marche un peu à côté du chemin, sauf s'il n'y a pas la place
			local point = v.chemin[v.etape]
			but = if (point * PLAT).Magnitude > 30 then point + v.decale else point
			if not Navigation.droit(v.pos, but) then
				but = point
				if v.etape > 2 and not Navigation.droit(v.pos, but) then
					but = Navigation.vers(v.pos, gros(v)) or point -- rejeté loin du chemin : on contourne
				end
			end
		end
	end

	local vers = (but - v.pos) * PLAT
	if vers.Magnitude < 0.1 then
		return
	end
	local dir = vers.Unit
	if not v.fiche.vole and Insectes.obstacle then
		local mur = Insectes.obstacle(v.pos, dir, v.rayon + 3)
		if mur then
			attaquer(v, "piece", mur, mur.pos)
			return
		end
	end
	local pas = v.allure * lent
	v.dir = (v.dir:Lerp(dir, math.min(1, dt * 6)) * PLAT).Unit
	local p = v.pos + dir * math.min(vers.Magnitude, pas * dt)
	if not v.fiche.vole and v.etape > 2 and not Navigation.permis(p.X, p.Z) and Navigation.permis(v.pos.X, v.pos.Z) then
		-- au ras d'un obstacle, on glisse le long
		local x, z = Vector3.new(p.X, p.Y, v.pos.Z), Vector3.new(v.pos.X, p.Y, p.Z)
		local glisse = if Navigation.permis(x.X, x.Z) then x elseif Navigation.permis(z.X, z.Z) then z else p
		if (glisse - v.pos).Magnitude > pas * dt * 0.3 then -- jamais coincé
			p = glisse
		end
	end
	local sol = Grille.sol(p.X, p.Z)
	local pont = Navigation.pont(p.X, p.Z)
	if sol and pont then
		sol = math.max(sol, pont)
	end
	if sol then
		local y = (if v.fiche.vole then math.max(sol, 4) else sol) + altitude(v)
		p = Vector3.new(p.X, v.pos.Y + (y - v.pos.Y) * math.min(1, dt * 8), p.Z)
	end
	v.pos = p
	if v.etat ~= "Marche" then
		local vitesse = v.fiche.anims.Marche.vitesse
		etat(v, "Marche", if vitesse then math.clamp(v.allure / vitesse, 0.6, 3) else 1)
	end
	placer(v)
end

function Insectes.tic(dt: number)
	local t = os.clock()
	for _, v in table.clone(Insectes.vivants) do
		if not v.mort then
			avancer(v, t, dt)
		end
	end
	-- on ne se marche pas dessus
	local l = Insectes.vivants
	for a = 1, #l do
		for b = a + 1, #l do
			local d = (l[a].pos - l[b].pos) * PLAT
			local m = (l[a].rayon + l[b].rayon) * 0.6
			local e = d.Magnitude
			if e < m and e > 0.01 and l[a].fiche.vole == l[b].fiche.vole then
				local pousse = d / e * (m - e) * math.min(1, dt * 2)
				if not l[a].fiche.boss then
					pousser(l[a], pousse)
				end
				if not l[b].fiche.boss then
					pousser(l[b], -pousse)
				end
			end
		end
	end
end

-- Un boss est trop gros pour son terrier : il sort de terre devant l'entrée, là où on le voit
local function devant(chemin: { Vector3 }, loin: number): { Vector3 }
	for i = 1, #chemin - 1 do
		local pas = chemin[i + 1] - chemin[i]
		local d = (pas * PLAT).Magnitude
		if d > loin then
			local p = chemin[i] + pas * (loin / d)
			local res = { Vector3.new(p.X, Navigation.pont(p.X, p.Z) or Grille.sol(p.X, p.Z) or p.Y, p.Z) }
			table.move(chemin, i + 1, #chemin, 2, res)
			return res
		end
		loin -= d
	end
	return chemin
end

-- Un terrier éloigné et ouvert cette nuit
function Insectes.sortir(id: string, terriers: { number }, force: number)
	local fiche = Catalogue[id]
	local large = not fiche.vole and math.min(fiche.taille.X, fiche.taille.Z) / 2 >= Navigation.LARGE
	local chemin = (if large then Monde.gros else Monde.chemins)[terriers[math.random(#terriers)]]
	if fiche.boss then
		chemin = devant(chemin, 20 + fiche.taille.Z / 2)
	end
	return Insectes.creer(id, chemin, force)
end

return Insectes
