--!strict
-- Dessine et anime les murs, tourelles et pièges ; montre l'aperçu du mode construction.
local RS = game:GetService("ReplicatedStorage")
local Catalogue = require(RS.Jeu.Catalogue)
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)

local Constructions = {}
type Suivi = { bloc: BasePart, vue: Modeles.Vue, famille: string, dort: boolean, attente: number, cible: Vector3?, lacet: number, tangage: number }
local suivis: { [BasePart]: Suivi } = {}
local dossier = Instance.new("Folder")
dossier.Name = "VueConstructions"
dossier.Parent = workspace

local BRUITS = { Ouvrir = "porte_ouvre", Fermer = "porte_ferme", Declenche = "piege", Tir = "tourelle_tir" } :: { [string]: string }

local function suivre(bloc: BasePart)
	local id = bloc:GetAttribute("Modele") :: string
	local pied = bloc:GetAttribute("Pied") :: CFrame
	local famille = Catalogue[id].famille
	local boucle = if famille == "murs" then nil else "Repos"
	local s: Suivi = { bloc = bloc, vue = Modeles.creer(id, dossier), famille = famille, dort = false, attente = 0, cible = nil, lacet = 0, tangage = 0 }
	suivis[bloc] = s
	s.vue:placer(pied)
	s.vue:jouer("Construction", 1, boucle)
	Effets.eclats(pied.Position + Vector3.new(0, 1, 0), Color3.fromHex("#e6c07a"), 12, 26)
	Sons.jouer("poser", pied.Position)
	bloc:GetAttributeChangedSignal("Etat"):Connect(function()
		local nom = string.split(bloc:GetAttribute("Etat") :: string, ":")[1]
		s.dort = false
		s.cible = bloc:GetAttribute("Cible") :: Vector3?
		local bruit = BRUITS[nom]
		if nom == "Destruction" or nom == "Touche" then
			bruit = if string.find(id, "Pierre") then "casse_pierre" else "casse_bois"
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
			Effets.eclats(bloc.Position, Color3.fromHex("#8f88a8"), 14, 34)
		end
	end)
	bloc:GetAttributeChangedSignal("Pv"):Connect(function()
		local pv = bloc:GetAttribute("Pv") :: number
		s.vue:teinter(if pv < 0.35 then Color3.fromHex("#ff3a3a") else nil, 0.75)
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
		if s.attente < (if s.famille ~= "murs" and s.vue.nom == "Repos" and d > 90 then 0.2 else 0) then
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
		-- un mur posé ne bouge plus : on arrête de le calculer
		if s.famille == "murs" and s.vue.fini then
			s.dort = true
		end
	end
end

------------------------------------------------------------ aperçu
local apercu: Modeles.Vue? = nil
local actif, piece, tour = false, "", 0
local derniere: { i: number, k: number, ok: boolean, raison: string? }? = nil

function Constructions.mode(oui: boolean, id: string?)
	actif = oui
	if not oui or (id and id ~= piece) then
		if apercu then
			apercu:detruire()
			apercu = nil
		end
		derniere = nil
		piece = ""
	end
	if oui and id and id ~= piece then
		piece = id
		apercu = Modeles.creer(id, dossier)
		local v = apercu :: Modeles.Vue
		if Catalogue[id].famille ~= "murs" then
			v:jouer("Repos")
		end
	end
end

function Constructions.pivoter()
	tour = (tour + 1) % 4
end

local function occupe(cle: string): string?
	-- le haut de la pile sur cette case
	local dessus, haut = nil, -math.huge
	for bloc, s in suivis do
		local pied = bloc:GetAttribute("Pied") :: CFrame
		if bloc.Parent and s.vue.nom ~= "Destruction" and pied.Y > haut then
			local i, k = Grille.case(pied.Position)
			local _, r = pied:ToOrientation()
			for _, c in Grille.cases(s.vue.id, i, k, math.round(r / (math.pi / 2)) % 4) do
				if Grille.cle(c[1], c[2]) == cle then
					dessus, haut = Catalogue[s.vue.id].objet, pied.Y
				end
			end
		end
	end
	return dessus
end

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include

function Constructions.viser(dt: number, x: number, y: number)
	local v = apercu
	local cam = workspace.CurrentCamera
	local map = workspace:FindFirstChild("Map")
	local col = map and map:FindFirstChild("Collisions")
	if not actif or not v or not col then
		return
	end
	local rayon = cam:ViewportPointToRay(x, y)
	filtre.FilterDescendantsInstances = { col :: Instance, workspace:FindFirstChild("Constructions") :: Instance }
	local r = workspace:Raycast(rayon.Origin, rayon.Direction * 160, filtre)
	if not r then
		return
	end
	local i, k = Grille.case(r.Position - r.Normal * 0.05)
	local h, raison = Grille.libre(piece, i, k, tour, occupe)
	derniere = { i = i, k = k, ok = h ~= nil, raison = raison }
	local gx, gz = Grille.centre(i, k)
	local cf = Grille.cadre(i, k, h or Grille.sol(gx, gz) or r.Position.Y, tour)
	v:placer(if (v.racine.Position - cf.Position).Magnitude > 60 then cf else v.racine:Lerp(cf, math.min(1, dt * 18)))
	v:avancer(dt)
	v:teinter(Color3.fromHex(if h then "#7dff6a" else "#ff3a3a"), 0.55)
end

-- Renvoie un message si la pose est impossible
function Constructions.poser(): string?
	local d = derniere
	if not d then
		return "Vise le sol"
	end
	if not d.ok then
		return d.raison
	end
	Reseau.demander("Poser", piece, d.i, d.k, tour)
	return nil
end

return Constructions
