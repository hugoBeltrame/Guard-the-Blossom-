--!strict
-- Murs, portes, tourelles et pièges : pose sur la grille, dégâts, tirs.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Arbre = require(script.Parent.Arbre)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Monde = require(script.Parent.Monde)

local Construction = {}

export type Piece = {
	id: string, fiche: Catalogue.Fiche,
	bloc: BasePart, -- collision, et repère pour le dessin côté client
	pos: Vector3, pv: number, max: number,
	cases: { string },
	tourelle: E.Tourelle?, piege: E.Piege?,
	pret: number, usages: number, ouverte: boolean,
	etourdie: number,
}
local pieces: { Piece } = {}
local cases: { [string]: { Piece } } = {} -- du bas vers le haut

local dossier = Instance.new("Folder")
dossier.Name = "Constructions"
dossier.Parent = workspace

local PLAT = Vector3.new(1, 0, 1)

local function occupe(cle: string): string?
	local l = cases[cle]
	return if l and #l > 0 then l[#l].fiche.objet else nil
end

local function vieDe(fiche: Catalogue.Fiche): number
	if fiche.famille == "murs" then
		local matiere = string.sub(fiche.id, #fiche.objet + 1)
		return (E.murs :: any)[matiere] * E.solidites[fiche.objet]
	elseif fiche.famille == "tourelles" then
		return E.tourelles[fiche.id].pv
	end
	return 1
end

local function etat(p: Piece, nom: string)
	p.bloc:SetAttribute("Etat", nom .. ":" .. math.floor(os.clock() * 1000))
end

function Construction.poser(j: Player, id: any, i: any, k: any, tour: any): string?
	if type(id) ~= "string" or type(i) ~= "number" or type(k) ~= "number" or type(tour) ~= "number" then
		return nil
	end
	local fiche = Catalogue[id]
	if not fiche or fiche.famille == "armes" or fiche.famille == "insectes" or i % 1 ~= 0 or k % 1 ~= 0 or tour % 1 ~= 0 then
		return nil
	end
	if #pieces >= E.MAX_PIECES then
		return "Il y a déjà trop de constructions"
	end
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local x, z = Grille.centre(i, k)
	if not r or ((r.Position - Vector3.new(x, 0, z)) * PLAT).Magnitude > 60 then
		return "Trop loin de toi"
	end
	for _, lieu in { Monde.table, Monde.trou, Vector3.new(0, 0, 46) } do
		if ((lieu - Vector3.new(x, 0, z)) * PLAT).Magnitude < 9 then
			return "Laisse la place de passer ici"
		end
	end
	tour %= 4
	local y, raison = Grille.libre(id, i, k, tour, occupe)
	if not y then
		return raison
	end
	if not Inventaire.payer(id) then
		return "Jette plus de ressources dans le trou"
	end

	local taille = E.collisions[fiche.objet] or (if fiche.famille == "tourelles" then E.collisions.tourelle else nil)
	local bloc: BasePart = if fiche.objet == "Escalier" then Instance.new("WedgePart") else Instance.new("Part")
	bloc.Name = id
	bloc.Anchored, bloc.Transparency, bloc.CanTouch, bloc.CastShadow = true, 1, false, false
	bloc.CanCollide, bloc.CanQuery = taille ~= nil, taille ~= nil
	bloc.Size = taille or Vector3.new(7, 0.4, 7)
	local pied = Grille.cadre(i, k, y, tour)
	bloc.CFrame = pied * CFrame.new(0, bloc.Size.Y / 2, 0)
	bloc:SetAttribute("Modele", id)
	bloc:SetAttribute("Pied", pied)
	bloc:SetAttribute("Pv", 1)
	local pv = vieDe(fiche)
	local p: Piece = {
		id = id, fiche = fiche, bloc = bloc, pos = pied.Position, pv = pv, max = pv, cases = {},
		tourelle = if fiche.famille == "tourelles" then E.tourelles[id] else nil,
		piege = if fiche.famille == "pieges" then E.pieges[id] else nil,
		pret = os.clock() + 1.5, usages = 0, ouverte = false, etourdie = 0,
	}
	for _, q in Grille.cases(id, i, k, tour) do
		local cle = Grille.cle(q[1], q[2])
		table.insert(p.cases, cle)
		cases[cle] = cases[cle] or {}
		table.insert(cases[cle], p)
	end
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
	Inventaire.bilan.construits += 1
	return nil
end

local function enlever(p: Piece)
	local i = table.find(pieces, p)
	if not i then
		return
	end
	table.remove(pieces, i)
	for _, cle in p.cases do
		local l = cases[cle]
		local k = l and table.find(l, p)
		if k then
			-- ce qui était posé dessus tombe avec
			local dessus = l[k + 1]
			table.remove(l, k)
			if dessus then
				enlever(dessus)
			end
		end
	end
	p.bloc.CanCollide, p.bloc.CanQuery = false, false
	etat(p, "Destruction")
	task.delay(1.8, p.bloc.Destroy, p.bloc)
end

function Construction.casser(p: Piece, n: number)
	if p.pv <= 0 then
		return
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
		local l = cases[Grille.cle(i, k)]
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
	local bouche = p.pos + Vector3.new(0, p.fiche.taille.Y * 0.75, 0)
	p.bloc:SetAttribute("Cible", cible.pos + Vector3.new(0, cible.fiche.taille.Y / 2, 0))
	etat(p, "Tir")
	local impacts = anim.impacts or { 0.3 }
	for _, d in impacts do
		task.delay(d, function()
			if p.pv <= 0 then
				return
			end
			local v = if cible.mort then Insectes.proche(p.pos, t.portee, t.sol) else cible
			if t.genre == "vent" then
				Reseau.effet("Onde", p.pos + Vector3.new(0, 1, 0), t.portee, t.couleur)
				for _, x in table.clone(Insectes.vivants) do
					local e = (x.pos - p.pos) * PLAT
					if e.Magnitude < t.portee then
						Insectes.blesser(x, t.degats, t.effet, (if e.Magnitude > 0.1 then e.Unit else Vector3.zAxis) * (t.recul or 0))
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
					Insectes.blesser(v, t.degats, t.effet)
				end
			elseif t.genre == "rayon" then
				Reseau.effet("Rayon", bouche, ou, t.couleur)
				Insectes.blesser(v, t.degats, t.effet)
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
					Insectes.blesser(x, t.degats * 0.85 ^ (saut - 1), t.effet)
					x = Insectes.proche(la, 22, false, vus)
				end
			elseif t.genre == "zone" then
				local vol = math.clamp(dist / (t.vitesse or 45), 0.4, 2)
				-- vise là où l'insecte sera
				local futur = if os.clock() > v.occupe then v.pos + v.dir * v.allure * vol else v.pos
				Reseau.effet("Tir", bouche, futur, vol, t.couleur, 2, true)
				task.wait(vol)
				Reseau.effet("Explosion", futur, t.zone, t.couleur)
				Insectes.zone(futur, t.zone or 8, t.degats, t.effet, t.sol)
			else
				local vol = dist / (t.vitesse or 100)
				Reseau.effet("Tir", bouche, ou, vol, t.couleur, if (t.perce or 0) > 0 then 1.6 else 1)
				task.wait(vol)
				Insectes.blesser(v, t.degats, t.effet)
				if t.perce then
					local dir = ((ou - bouche) * PLAT).Unit
					local restant = t.perce
					for _, x in table.clone(Insectes.vivants) do
						local e = (x.pos - v.pos) * PLAT
						local avance = e:Dot(dir)
						if x ~= v and restant > 0 and avance > 0 and avance < 30 and (e - dir * avance).Magnitude < x.rayon + 1.5 then
							restant -= 1
							Insectes.blesser(x, t.degats * 0.7, t.effet)
						end
					end
				end
			end
		end)
	end
end

function Construction.tic(nuit: boolean)
	local t = os.clock()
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
				p.bloc.CanCollide = not pres
				etat(p, if pres then "Ouvrir" else "Fermer")
			end
		elseif tour and nuit and t >= p.pret and t >= p.etourdie then
			if tour.genre == "soin" then
				p.pret = t + tour.pause
				etat(p, "Tir")
				Arbre.soigner(tour.degats)
				Reseau.effet("Onde", p.pos + Vector3.new(0, 1, 0), tour.portee * 0.5, tour.couleur)
				for _, q in pieces do
					if q ~= p and q.pv < q.max and (q.pos - p.pos).Magnitude < tour.portee then
						q.pv = math.min(q.max, q.pv + tour.degats)
						q.bloc:SetAttribute("Pv", q.pv / q.max)
					end
				end
			else
				local v = Insectes.proche(p.pos, tour.portee, tour.sol)
				if v then
					p.pret = t + math.max(tour.pause, p.fiche.anims.Tir.duree)
					tirer(p, tour, v)
				end
			end
		elseif piege and t >= p.pret then
			local pris: { Insectes.Vivant } = {}
			for _, v in Insectes.vivants do
				if not v.fiche.vole and v.etat ~= "Apparition" and math.abs(v.pos.Y - p.pos.Y) < 5 and ((v.pos - p.pos) * PLAT).Magnitude < 4 + v.rayon * 0.6 then
					table.insert(pris, v)
				end
			end
			if #pris > 0 then
				p.pret = t + piege.pause
				p.usages += 1
				p.bloc:SetAttribute("Pv", 1 - p.usages / piege.usages)
				etat(p, "Declenche")
				local d = (p.fiche.anims.Declenche.impacts or { 0.2 })[1]
				task.delay(d, function()
					for _, v in pris do
						local loin = (v.pos * PLAT)
						Insectes.blesser(v, piege.degats, piege.effet, if piege.recul then loin.Unit * (piege.recul :: number) else nil)
					end
					if piege.soin then
						Arbre.soigner(piege.soin)
					end
				end)
				if p.usages >= piege.usages then
					task.delay(1, enlever, p)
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
	table.clear(cases)
	dossier:ClearAllChildren()
end

Insectes.obstacle = Construction.obstacle
Insectes.casser = Construction.casser
Insectes.casserZone = Construction.casserZone
Insectes.etourdir = Construction.etourdir

return Construction
