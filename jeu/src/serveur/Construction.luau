--!strict
-- Murs, portes, tourelles et pièges : pose sur la grille, dégâts, tirs.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Hitbox: { [string]: { { any } } } = require(RS.Jeu.Hitbox) :: any
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Monde = require(script.Parent.Monde)
local Progres = require(script.Parent.Progres)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

local Construction = { faits = { murs = 0, tourelles = 0, pieges = 0, ameliorations = 0 } :: { [string]: number } }

export type Piece = {
	id: string, fiche: Catalogue.Fiche,
	bloc: BasePart, -- repère pour le dessin côté client et pour les insectes ; ses enfants portent la collision
	pos: Vector3, pv: number, max: number,
	places: { string }, -- places prises sur la grille (voir Grille.places)
	cases: { string }, -- cases touchées, pour arrêter les insectes
	tourelle: E.Tourelle?, piege: E.Piege?,
	pret: number, usages: number, ouverte: boolean,
	etourdie: number,
	niveaux: { [string]: number }, -- améliorations de celui qui l'a posée
	de: number, -- celui qui l'a posée
	paye: { [string]: number }, -- tout ce qu'elle a coûté, pour en rendre une partie
}
local pieces: { Piece } = {}
local places: { [string]: { Piece } } = {} -- du bas vers le haut
local voisines: { [string]: { Piece } } = {} -- pièces qui touchent chaque case

local dossier = Instance.new("Folder")
dossier.Name = "Constructions"
dossier.Parent = workspace

local PLAT = Vector3.new(1, 0, 1)

-- Chacun a droit à un nombre de tourelles et de pièges ; les améliorations en ajoutent
local LIMITE = { tourelles = "limiteTourelle", pieges = "limitePiege" } :: { [string]: string }
local function posees(j: Player, famille: string): (number, number)
	local n = 0
	for _, p in pieces do
		if p.de == j.UserId and p.fiche.famille == famille then
			n += 1
		end
	end
	return n, E.LIMITES[famille] + Progres.bonus(j, LIMITE[famille])
end
function Construction.compter(j: Player)
	local r = {}
	for famille in LIMITE do
		local n, max = posees(j, famille)
		r[famille] = { n = n, max = max }
	end
	Reseau.a(j, "Etat", "poses", r)
end

local function occupe(cle: string): (string?, any)
	local l = places[cle]
	local p = l and l[#l]
	return if p then p.fiche.objet else nil, p
end

-- Le décor enlevé par une construction revient à la partie suivante
local enleves: { { modele: Instance, parent: Instance } } = {}
local function degager(decor: { Instance })
	local lieux = {}
	for _, m in decor do
		local parent = m.Parent
		if parent then
			table.insert(lieux, m:GetAttribute("Pied") or Vector3.zero)
			table.insert(enleves, { modele = m, parent = parent })
			m.Parent = nil
		end
	end
	if #lieux > 0 then
		Reseau.effet("Degage", lieux)
	end
end

local function vieDe(fiche: Catalogue.Fiche, niveaux: { [string]: number }): number
	if fiche.famille == "murs" then
		local matiere = string.sub(fiche.id, #fiche.objet + 1)
		return (E.murs :: any)[matiere] * E.solidites[fiche.objet] * (1 + Progres.valeur(niveaux, "murs"))
	elseif fiche.famille == "tourelles" then
		return E.tourelles[fiche.id].pv * (1 + Progres.valeur(niveaux, "vieTourelle"))
	end
	return 1
end

-- La tourelle avec les bonus de celui qui l'a posée
local function renforcer(p: Piece, t: E.Tourelle): E.Tourelle
	local r = table.clone(t)
	local vise = Donnees.vise[p.id]
	local plus = if vise then Progres.valeur(p.niveaux, if vise == "air" then "degatsAir" else "degatsSol") else 0
	r.degats *= 1 + Progres.valeur(p.niveaux, "degatsTourelle") + plus
	if r.zone then
		r.zone *= 1 + Progres.valeur(p.niveaux, "zone")
	end
	r.portee *= (1 + Progres.valeur(p.niveaux, "portee")) * (if Insectes.special == "brume" then 0.75 else 1)
	r.pause = math.max(t.pause, p.fiche.anims.Tir.duree) / (1 + Progres.valeur(p.niveaux, "cadence"))
	return r
end

-- Des boîtes invisibles qui suivent la forme du modèle (voir jeu/outils/hitbox.py) : on ne se cogne plus dans le vide.
-- L'escalier garde sa pente, bien plus douce à monter que des marches.
local function habiller(p: Piece)
	local boites = Hitbox[p.id]
	if not boites or p.fiche.objet == "Escalier" then
		return
	end
	p.bloc:ClearAllChildren()
	p.bloc.CanCollide = false
	local pied = p.bloc:GetAttribute("Pied") :: CFrame
	for _, b in boites do
		local c = Instance.new("Part")
		c.Name = if b[7] then "Battant" else "Coque"
		c.Size = Vector3.new(b[4], b[5], b[6])
		c.CFrame = pied * CFrame.new(b[1], b[2], b[3])
		c.Anchored, c.Transparency, c.CanTouch, c.CanQuery, c.CastShadow = true, 1, false, false, false
		c.CanCollide = not (b[7] and p.ouverte)
		c.Parent = p.bloc
	end
end

local function noter(p: Piece, cout: { [string]: number })
	for m, n in cout do
		p.paye[m] = (p.paye[m] or 0) + n
	end
end

local function etat(p: Piece, nom: string)
	p.bloc:SetAttribute("Etat", nom .. ":" .. math.floor(os.clock() * 1000))
end

function Construction.poser(j: Player, id: any, i: any, k: any, tour: any): string?
	if type(id) ~= "string" or type(i) ~= "number" or type(k) ~= "number" or type(tour) ~= "number" then
		return nil
	end
	local fiche = Catalogue[id]
	-- on pose toujours la version de base ; les autres s'obtiennent en améliorant
	if not fiche or fiche.rang ~= 1 or fiche.famille == "armes" or fiche.famille == "insectes" or i % 1 ~= 0 or k % 1 ~= 0 or tour % 1 ~= 0 then
		return nil
	end
	if #pieces >= E.MAX_PIECES then
		return "Il y a déjà trop de constructions"
	end
	if LIMITE[fiche.famille] then
		local n, max = posees(j, fiche.famille)
		if n >= max then
			return if fiche.famille == "pieges" then `Tu as déjà tes {max} pièges : améliore-les, ou supprimes-en un` else `Tu as déjà tes {max} tourelles : améliore-les, ou supprimes-en une`
		end
	end
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	tour %= 4
	local x, z = Grille.milieu(id, i, k, tour)
	if not r or ((r.Position - Vector3.new(x, 0, z)) * PLAT).Magnitude > 60 then
		return "Trop loin de toi"
	end
	for _, lieu in { Monde.table, Monde.trou, Monde.marchand, Vector3.new(0, 0, 46) } do
		if ((lieu - Vector3.new(x, 0, z)) * PLAT).Magnitude < 9 then
			return "Laisse la place de passer ici"
		end
	end
	local y, raison, decor, seule = Grille.libre(id, i, k, tour, occupe)
	if not y then
		return raison
	end
	local cout = Inventaire.payer(id)
	if not cout then
		return "Jette plus de ressources dans le trou"
	end
	degager(decor)

	local taille = E.collisions[fiche.objet] or (if fiche.famille == "tourelles" then E.collisions.tourelle else nil)
	local bloc: BasePart = if fiche.objet == "Escalier" then Instance.new("WedgePart") else Instance.new("Part")
	bloc.Name = id
	bloc.Anchored, bloc.Transparency, bloc.CanTouch, bloc.CastShadow = true, 1, false, false
	bloc.CanCollide = taille ~= nil
	bloc.Size = taille or Vector3.new(7, 0.4, 7)
	local pied = Grille.cadre(id, i, k, y, tour, seule ~= nil)
	bloc.CFrame = pied * CFrame.new(0, bloc.Size.Y / 2, 0)
	bloc:SetAttribute("Modele", id)
	bloc:SetAttribute("Pied", pied)
	bloc:SetAttribute("Pv", 1)
	local niveaux = Progres.niveaux(j)
	local pv = vieDe(fiche, niveaux)
	local demi = if tour % 2 == 0 then bloc.Size / 2 else Vector3.new(bloc.Size.Z, bloc.Size.Y, bloc.Size.X) / 2
	local p: Piece = {
		id = id, fiche = fiche, bloc = bloc, pos = pied.Position, pv = pv, max = pv, places = {}, cases = Grille.autour(bloc.Position, demi.X, demi.Z),
		tourelle = if fiche.famille == "tourelles" then E.tourelles[id] else nil,
		piege = if fiche.famille == "pieges" then E.pieges[id] else nil,
		pret = os.clock() + 1.5, usages = 0, ouverte = false, etourdie = 0, niveaux = niveaux, de = j.UserId, paye = {},
	}
	noter(p, cout)
	habiller(p)
	for _, q in if seule then { seule } else Grille.places(id, i, k, tour) do
		table.insert(p.places, q)
		places[q] = places[q] or {}
		table.insert(places[q], p)
	end
	for _, cle in p.cases do
		voisines[cle] = voisines[cle] or {}
		table.insert(voisines[cle], p)
	end
	bloc:SetAttribute("Places", table.concat(p.places, ";"))
	-- personne ne reste coincé dans le mur
	if taille then
		for _, autre in Players:GetPlayers() do
			local corps = autre.Character
			local rp = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
			if corps and rp then
				local l = bloc.CFrame:PointToObjectSpace(rp.Position)
				if math.abs(l.X) < taille.X / 2 + 1 and math.abs(l.Z) < taille.Z / 2 + 1 and math.abs(l.Y) < taille.Y / 2 + 3 then
					corps:PivotTo(corps:GetPivot() + Vector3.new(0, taille.Y / 2 - l.Y + 4, 0))
				end
			end
		end
	end
	bloc.Parent = dossier
	table.insert(pieces, p)
	if LIMITE[fiche.famille] then
		Construction.compter(j)
	end
	Inventaire.bilan.construits += 1
	Construction.faits[fiche.famille] += 1
	return nil
end

-- Passe une construction à sa version suivante, sur place
function Construction.ameliorer(j: Player, bloc: any): string?
	local p: Piece? = nil
	for _, q in pieces do
		if q.bloc == bloc then
			p = q
		end
	end
	if not p then
		return nil
	end
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r or ((r.Position - p.pos) * PLAT).Magnitude > 60 then
		return "Trop loin de toi"
	end
	local suite = p.fiche.modeles[p.fiche.rang + 1]
	if not suite then
		return "Déjà au maximum"
	end
	local cout = Inventaire.payer(suite, true)
	if not cout then
		return "Jette plus de ressources dans le trou"
	end
	noter(p, cout)
	p.id, p.fiche = suite, Catalogue[suite]
	p.tourelle, p.piege = E.tourelles[suite], E.pieges[suite]
	-- améliorer répare aussi la pièce
	p.max = vieDe(p.fiche, p.niveaux)
	p.pv, p.usages = p.max, 0
	p.bloc.Name = suite
	p.bloc:SetAttribute("Pv", 1)
	p.bloc:SetAttribute("Modele", suite)
	habiller(p)
	Construction.faits.ameliorations += 1
	return nil
end

-- `rendu` : reçoit le prix de tout ce qui part (la pièce, et ce qui était posé dessus)
local function enlever(p: Piece, rendu: { [string]: number }?)
	local i = table.find(pieces, p)
	if not i then
		return
	end
	table.remove(pieces, i)
	local maitre = Players:GetPlayerByUserId(p.de)
	if maitre and LIMITE[p.fiche.famille] then
		Construction.compter(maitre)
	end
	if rendu then
		for m, n in p.paye do
			rendu[m] = (rendu[m] or 0) + n
		end
	end
	for _, cle in p.cases do
		local l = voisines[cle]
		local k = l and table.find(l, p)
		if k then
			table.remove(l, k)
		end
	end
	for _, cle in p.places do
		local l = places[cle]
		local k = l and table.find(l, p)
		if k then
			-- ce qui était posé dessus tombe avec
			local dessus = l[k + 1]
			table.remove(l, k)
			if dessus then
				enlever(dessus, rendu)
			end
		end
	end
	p.bloc.CanCollide, p.bloc.CanQuery = false, false
	p.bloc:ClearAllChildren()
	etat(p, if rendu then "Demontage" else "Destruction")
	task.delay(1.8, p.bloc.Destroy, p.bloc)
end

-- Démonte une construction : le trou récupère une partie de ce qu'elle a coûté, améliorations comprises
function Construction.supprimer(j: Player, bloc: any): string?
	for _, p in pieces do
		if p.bloc == bloc then
			local c = j.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not r or ((r.Position - p.pos) * PLAT).Magnitude > 60 then
				return "Trop loin de toi"
			end
			local tout: { [string]: number }, rendu: { [string]: number }, mots = {}, {}, {}
			enlever(p, tout)
			p.pv = 0 -- un tir déjà lancé ne part plus
			for _, m in Donnees.ordre do
				local n = math.floor((tout[m] or 0) * (E.REPRISE + Progres.bonus(j, "reprise")))
				if n > 0 then
					rendu[m] = n
					table.insert(mots, `{n} {string.lower(Donnees.objets[m].nom)}`)
				end
			end
			Inventaire.offrir(rendu)
			return if #mots > 0 then "Récupéré dans le trou : " .. table.concat(mots, ", ") else nil
		end
	end
	return nil
end

-- `par` : l'insecte qui mord ; un mur épineux lui rend la pareille
function Construction.casser(p: Piece, n: number, par: Insectes.Vivant?)
	if p.pv <= 0 then
		return
	end
	local epines = if par and p.fiche.famille == "murs" and not par.stats.tir then Progres.valeur(p.niveaux, "epines") else 0
	if par and epines > 0 then
		Insectes.blesser(par, epines, nil, nil, { de = p.pos, objet = "PicsBambou" })
	end
	p.pv -= n
	p.bloc:SetAttribute("Pv", math.max(0, p.pv / p.max))
	if p.pv <= 0 then
		enlever(p)
	else
		etat(p, "Touche")
	end
end

function Construction.casserZone(centre: Vector3, rayon: number, n: number)
	for _, p in table.clone(pieces) do
		if not p.piege and ((p.pos - centre) * PLAT).Magnitude < rayon + 3 then
			Construction.casser(p, n)
		end
	end
end

function Construction.etourdir(centre: Vector3, rayon: number, duree: number)
	for _, p in pieces do
		if p.tourelle and ((p.pos - centre) * PLAT).Magnitude < rayon then
			p.etourdie = os.clock() + duree
			p.bloc:SetAttribute("Etourdie", true)
			task.delay(duree, function()
				if os.clock() >= p.etourdie then
					p.bloc:SetAttribute("Etourdie", nil)
				end
			end)
		end
	end
end

-- La construction qui barre la route entre un insecte et sa prochaine position
function Construction.obstacle(pos: Vector3, dir: Vector3, long: number): Piece?
	for pas = 1, long, 2 do
		local q = pos + dir * pas
		local i, k = Grille.case(q)
		local l = voisines[i .. "," .. k]
		if l then
			for _, p in l do
				if not p.piege and math.abs(p.pos.Y - pos.Y) < 9 then
					local loc = p.bloc.CFrame:PointToObjectSpace(Vector3.new(q.X, p.bloc.Position.Y, q.Z))
					local t = p.bloc.Size / 2
					if math.abs(loc.X) < t.X + 1 and math.abs(loc.Z) < t.Z + 1 then
						return p
					end
				end
			end
		end
	end
	return nil
end

local function tirer(p: Piece, t: E.Tourelle, cible: Insectes.Vivant)
	local anim = p.fiche.anims.Tir
	local coup = { de = p.pos, objet = p.fiche.objet }
	local bouche = p.pos + Vector3.new(0, p.fiche.taille.Y * 0.75, 0)
	p.bloc:SetAttribute("Cible", cible.pos + Vector3.new(0, cible.fiche.taille.Y / 2, 0))
	etat(p, "Tir")
	local impacts = anim.impacts or { 0.3 }
	local vise = Donnees.vise[p.id]
	local chance = Progres.valeur(p.niveaux, "critique")
	for _, d in impacts do
		task.delay(d, function()
			if p.pv <= 0 then
				return
			end
			local v = if cible.mort then Insectes.proche(p.pos, t.portee, vise) else cible
			local degats = t.degats * (if math.random() < chance then 2 else 1)
			if t.genre == "vent" then
				Reseau.effet("Onde", p.pos + Vector3.new(0, 1, 0), t.portee, t.couleur, "souffle")
				for _, x in table.clone(Insectes.vivants) do
					local e = (x.pos - p.pos) * PLAT
					if e.Magnitude < t.portee and Insectes.convient(x, vise) then
						Insectes.blesser(x, degats, t.effet, (if e.Magnitude > 0.1 then e.Unit else Vector3.zAxis) * (t.recul or 0), coup)
					end
				end
				return
			end
			if not v then
				return
			end
			local ou = v.pos + Vector3.new(0, v.fiche.taille.Y / 2, 0)
			local dist = (ou - bouche).Magnitude
			if t.genre == "croque" then
				if dist < t.portee + v.rayon + 8 then
					Insectes.blesser(v, degats, t.effet, nil, coup)
				end
			elseif t.genre == "rayon" then
				Reseau.effet("Rayon", bouche, ou, t.couleur, true)
				Insectes.blesser(v, degats, t.effet, nil, coup)
			elseif t.genre == "chaine" then
				local vus: { [Insectes.Vivant]: boolean } = {}
				local de, x = bouche, v :: Insectes.Vivant?
				for saut = 1, t.sauts or 3 do
					if not x then
						break
					end
					local la = x.pos + Vector3.new(0, x.fiche.taille.Y / 2, 0)
					Reseau.effet("Rayon", de, la, t.couleur)
					vus[x] = true
					de = la
					Insectes.blesser(x, degats * 0.85 ^ (saut - 1), t.effet, nil, coup)
					x = Insectes.proche(la, 22, vise, vus)
				end
			elseif t.genre == "zone" then
				local vol = math.clamp(dist / (t.vitesse or 45), 0.4, 2)
				-- vise là où l'insecte sera
				local futur = if os.clock() > v.occupe then v.pos + v.dir * v.allure * vol else v.pos
				Reseau.effet("Tir", bouche, futur, vol, t.couleur, 2, true)
				task.wait(vol)
				Reseau.effet("Explosion", futur, t.zone, t.couleur)
				Insectes.zone(futur, t.zone or 8, degats, t.effet, vise, coup.objet)
			else
				local vol = dist / (t.vitesse or 100)
				Reseau.effet("Tir", bouche, ou, vol, t.couleur, if (t.perce or 0) > 0 then 1.6 else 1)
				task.wait(vol)
				Insectes.blesser(v, degats, t.effet, nil, coup)
				if t.perce then
					local dir = ((ou - bouche) * PLAT).Unit
					local restant = t.perce
					for _, x in table.clone(Insectes.vivants) do
						local e = (x.pos - v.pos) * PLAT
						local avance = e:Dot(dir)
						if x ~= v and Insectes.convient(x, vise) and restant > 0 and avance > 0 and avance < 30 and (e - dir * avance).Magnitude < x.rayon + 1.5 then
							restant -= 1
							Insectes.blesser(x, degats * 0.7, t.effet, nil, coup)
						end
					end
				end
			end
		end)
	end
end

local guerison = 0 -- prochaine fois que les murs vivants se réparent
function Construction.tic(nuit: boolean)
	local t = os.clock()
	if t >= guerison then
		guerison = t + 1
		for _, p in pieces do
			local part = if p.fiche.famille == "murs" and p.pv < p.max then Progres.valeur(p.niveaux, "vivants") else 0
			if part > 0 then
				p.pv = math.min(p.max, p.pv + p.max * part)
				p.bloc:SetAttribute("Pv", p.pv / p.max)
			end
		end
	end
	for _, p in table.clone(pieces) do
		local tour, piege = p.tourelle, p.piege
		if E.portes[p.fiche.objet] then
			-- la porte s'ouvre devant les joueurs
			local pres = false
			for _, j in Players:GetPlayers() do
				local c = j.Character
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and ((r.Position - p.pos) * PLAT).Magnitude < 9 and math.abs(r.Position.Y - p.pos.Y) < 10 then
					pres = true
				end
			end
			if pres ~= p.ouverte then
				p.ouverte = pres
				for _, b in p.bloc:GetChildren() do
					if b:IsA("BasePart") and b.Name == "Battant" then
						b.CanCollide = not pres
					end
				end
				etat(p, if pres then "Ouvrir" else "Fermer")
			end
		elseif tour and nuit and t >= p.pret and t >= p.etourdie then
			tour = renforcer(p, tour)
			if tour.genre == "soin" then
				p.pret = t + tour.pause
				etat(p, "Tir")
				Arbre.soigner(tour.degats)
				Reseau.effet("Onde", p.pos + Vector3.new(0, 1, 0), tour.portee * 0.5, tour.couleur, "soin")
				for _, q in pieces do
					if q ~= p and q.pv < q.max and (q.pos - p.pos).Magnitude < tour.portee then
						q.pv = math.min(q.max, q.pv + tour.degats)
						q.bloc:SetAttribute("Pv", q.pv / q.max)
					end
				end
			else
				local v = Insectes.proche(p.pos, tour.portee, Donnees.vise[p.id])
				if v then
					p.pret = t + tour.pause
					tirer(p, tour, v)
				end
			end
		elseif piege and t >= p.pret then
			local pris: { Insectes.Vivant } = {}
			for _, v in Insectes.vivants do
				if not v.fiche.vole and v.etat ~= "Apparition" and math.abs(v.pos.Y - p.pos.Y) < 5 and ((v.pos - p.pos) * PLAT).Magnitude < 4 * (1 + Progres.valeur(p.niveaux, "rayonPiege")) + v.rayon * 0.6 then
					table.insert(pris, v)
				end
			end
			if #pris > 0 then
				p.pret = t + piege.pause / (1 + Progres.valeur(p.niveaux, "recharge"))
				local usages = math.ceil(piege.usages * (1 + Progres.valeur(p.niveaux, "usures")))
				local degats = piege.degats * (1 + Progres.valeur(p.niveaux, "degatsPiege")) * (if math.random() < Progres.valeur(p.niveaux, "critPiege") then 2 else 1)
				if math.random() >= Progres.valeur(p.niveaux, "epargne") then
					p.usages += 1
				end
				p.bloc:SetAttribute("Pv", math.max(0, 1 - p.usages / usages))
				etat(p, "Declenche")
				local d = (p.fiche.anims.Declenche.impacts or { 0.2 })[1]
				task.delay(d, function()
					for _, v in pris do
						local loin = (v.pos * PLAT)
						Insectes.blesser(v, degats, piege.effet, if piege.recul then loin.Unit * (piege.recul :: number) else nil, { de = p.pos, objet = p.fiche.objet })
					end
					if piege.soin then
						Arbre.soigner(piege.soin)
					end
				end)
				if p.usages >= usages then
					task.delay(1, function()
						enlever(p)
					end)
				end
			end
		end
	end
end

function Construction.reparer(part: number)
	for _, p in pieces do
		if not p.piege and p.pv < p.max then
			p.pv += (p.max - p.pv) * part
			p.bloc:SetAttribute("Pv", p.pv / p.max)
		end
	end
end

function Construction.vider()
	table.clear(pieces)
	table.clear(places)
	table.clear(voisines)
	for k in Construction.faits do
		Construction.faits[k] = 0
	end
	for _, j in Players:GetPlayers() do
		Construction.compter(j)
	end
	dossier:ClearAllChildren()
	for _, e in enleves do
		if e.parent.Parent then
			e.modele.Parent = e.parent
		end
	end
	table.clear(enleves)
end

Insectes.obstacle = Construction.obstacle
Insectes.casser = Construction.casser
Insectes.casserZone = Construction.casserZone
Insectes.etourdir = Construction.etourdir

return Construction
