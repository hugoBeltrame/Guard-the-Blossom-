--!strict
-- Les coups et les tirs des joueurs, sur les insectes comme sur les arbres et les rochers.
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Insectes = require(script.Parent.Insectes)
local Inventaire = require(script.Parent.Inventaire)
local Monde = require(script.Parent.Monde)
local Progres = require(script.Parent.Progres)

local Combat = {}
local pret: { [Player]: number } = {}
local rappel: { [Player]: number } = {} -- pas plus d'un message toutes les trois secondes
local PLAT = Vector3.new(1, 0, 1)

-- Moment où l'arme touche, pris dans l'animation de l'arme (la même durée que le geste)
local function rythme(id: string): (number, { number })
	local a = Catalogue[id].anims.Action
	return a.duree, a.impacts or { a.duree / 2 }
end

local function toucher(j: Player, a: E.Arme, id: string, coups: number, origine: Vector3, dir: Vector3)
	local degats = a.degats * (1 + Progres.bonus(j, "degatsArme")) * (1 + (j:GetAttribute("Courage") :: number? or 0)) -- Courage : le thé du marchand
	local coup = { de = origine, objet = Catalogue[id].objet }
	local recul = if a.recul then dir * PLAT * a.recul else nil
	if a.genre == "coup" or a.genre == "bouclier" or a.genre == "vent" then
		local cosinus = math.cos(math.rad(a.angle or 60))
		local plat = (dir * PLAT).Unit
		if a.genre == "vent" then
			Reseau.effet("Vent", origine, plat, a.portee)
		end
		local pris: { { v: Insectes.Vivant, d: number } } = {}
		for _, v in table.clone(Insectes.vivants) do
			local e = (v.pos - origine) * PLAT
			local d = e.Magnitude - v.rayon
			local haut = math.abs(v.pos.Y + v.fiche.taille.Y / 2 - origine.Y) - v.fiche.taille.Y / 2
			if d < a.portee and haut < 9 and (d < 1.5 or e.Unit:Dot(plat) > cosinus) then
				table.insert(pris, { v = v, d = d })
			end
		end
		-- les plus proches prennent tout le coup, la foule derrière beaucoup moins
		table.sort(pris, function(x: { d: number }, y: { d: number })
			return x.d < y.d
		end)
		for i, p in pris do
			local plein = i <= (a.cibles or math.huge)
			local k = (if p.v.fiche.vole then a.anti_air or 1 else 1) * (if plein then 1 else E.COUP_LARGE)
			Insectes.blesser(p.v, degats * k, if plein then a.effet else nil, if plein then recul else nil, coup)
		end
		if #pris == 0 and a.genre == "coup" then
			-- la pioche ne sert qu'aux rochers, et il n'y a qu'elle pour les casser
			local n = Monde.viser(origine, plat, a.portee, function(tag)
				return (tag == "Pierre") == (a.pierre ~= nil)
			end)
			if not n and Monde.viser(origine, plat, a.portee) and os.clock() > (rappel[j] or 0) then
				rappel[j] = os.clock() + 3
				Reseau.a(j, "Message", if a.pierre then "La pioche ne casse que la pierre" else "Prends la pioche pour casser la pierre")
			end
			if n then
				local force = if n.tag == "Bois" then a.bois or 1 elseif n.tag == "Pierre" then a.pierre or 1 else 2
				Monde.recolter(j, n, math.max(1, math.floor(force / coups)))
			end
		end
		return
	end

	-- projectiles : on cherche d'abord ce qui est sur la ligne de tir
	local lignes: { { v: Insectes.Vivant, d: number } } = {}
	for _, v in Insectes.vivants do
		local c = v.pos + Vector3.new(0, v.fiche.taille.Y / 2, 0)
		local e = c - origine
		local avance: number = e:Dot(dir)
		if avance > 0 and avance < a.portee + v.rayon and (e - dir * avance).Magnitude < math.max(v.rayon, v.fiche.taille.Y / 2) + 1 then
			table.insert(lignes, { v = v, d = avance })
		end
	end
	table.sort(lignes, function(x: { d: number }, y: { d: number })
		return x.d < y.d
	end)
	local perce = a.perce or 1
	local premier = lignes[1]
	local fin = if premier then premier.d else a.portee
	if a.zone and not premier then
		local sol = RaycastParams.new()
		sol.FilterType = Enum.RaycastFilterType.Include
		local map = workspace:FindFirstChild("Map")
		local col = map and map:FindFirstChild("Collisions")
		sol.FilterDescendantsInstances = if col then { col :: Instance } else {}
		local r = workspace:Raycast(origine, dir * a.portee, sol)
		if r then
			fin = r.Distance
		end
	elseif not a.zone and lignes[perce] then
		fin = lignes[perce].d
	elseif not a.zone and premier and perce > 1 then
		fin = a.portee
	end
	local bout = origine + dir * fin
	local vol = fin / (a.vitesse or 100)
	Reseau.effet("Tir", origine, bout, vol, a.couleur, if a.zone then 1.6 else 1, a.genre == "bombe")
	if a.zone then
		task.delay(vol, function()
			Reseau.effet("Explosion", bout, a.zone, a.couleur)
			Insectes.zone(bout, a.zone or 6, degats, a.effet, nil, coup.objet)
		end)
		return
	end
	for i = 1, math.min(perce, #lignes) do
		local l = lignes[i]
		task.delay(l.d / (a.vitesse or 100), Insectes.blesser, l.v, degats, a.effet, recul, coup)
	end
end

function Combat.frapper(j: Player, dir: any)
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 or dir.Magnitude > 2 then -- refuse aussi NaN
		return
	end
	local id = j:GetAttribute("Arme")
	local a = if type(id) == "string" then E.armes[id] else nil
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not a or not h or not r or h.Health <= 0 or Inventaire.compte(j, id :: string) < 1 then
		return
	end
	local t = os.clock()
	if t < (pret[j] or 0) then
		return
	end
	local duree, impacts = rythme(id :: string)
	pret[j] = t + duree * 0.92 -- un peu de marge pour le réseau
	dir = dir.Unit
	Reseau.tous("Geste", c, id)
	if a.genre == "bouclier" then
		j:SetAttribute("Garde", t + 1.6)
	end
	for _, d in impacts do
		task.delay(d, function()
			if h.Health > 0 and r.Parent then
				if a.genre == "bombe" and not Inventaire.retirer(j, id :: string, 1) then
					return
				end
				toucher(j, a, id :: string, #impacts, r.Position + Vector3.new(0, 1.2, 0), dir)
			end
		end)
	end
end

function Combat.oublier(j: Player)
	pret[j], rappel[j] = nil, nil
end

return Combat
