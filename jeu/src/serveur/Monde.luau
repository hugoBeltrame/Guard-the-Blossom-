--!strict
-- La map côté serveur : la poser, retrouver ses repères, et faire vivre les ressources à récolter.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Inventaire = require(script.Parent.Inventaire)
local Navigation = require(script.Parent.Navigation)
local Progres = require(script.Parent.Progres)
local Reseau = require(RS.Jeu.Reseau)

local Monde = {}

export type Noeud = { modele: Model, tag: string, pos: Vector3, rayon: number, coups: number, max: number }
Monde.noeuds = {} :: { Noeud }
Monde.chemins = {} :: { { Vector3 } }
Monde.gros = {} :: { { Vector3 } } -- les mêmes, sans passer sur le pont, pour les plus gros insectes
Monde.table = Vector3.new(-31, 16, 20)
Monde.trou = Vector3.new(32, 16, 22)
Monde.marchand = Vector3.new(-17, 16, 42) -- la place du marchand de passage, à côté du portail d'arrivée
Monde.HAUTEUR = 16

local function centre(m: Model): (Vector3, Vector3)
	local cf, taille = m:GetBoundingBox()
	return cf.Position, taille
end

function Monde.construire()
	local Data: any = require(RS:WaitForChild("MapData"))
	local maillages = RS:WaitForChild("MapMaillages")
	if #maillages:GetChildren() == 0 then
		-- les maillages ne sont pas encore dans la place : une boîte par pièce, pour pouvoir jouer quand même
		(require(script.Parent.MapBlocs) :: any)(Data)
	else
		(require(RS:WaitForChild("MapBuilder")) :: any).Construire(maillages)
	end
	local boites = RS:FindFirstChild("MapHitbox")
	Navigation.preparer(Data, if boites then (require(boites) :: any) else {})
	for i, chemin in Data.Chemins do
		local p = chemin[1]
		local fond = Vector3.new(p[1], p[2], p[3])
		Monde.chemins[i], Monde.gros[i] = Navigation.tracer(fond, false), Navigation.tracer(fond, true)
	end
	for tag, r in E.recolte do
		for _, m in CollectionService:GetTagged(tag) do
			if m:IsA("Model") and m:IsDescendantOf(workspace) and #m:GetChildren() > 0 then
				local pos, taille = centre(m)
				local pied = pos - Vector3.new(0, taille.Y / 2, 0)
				table.insert(Monde.noeuds, {
					modele = m, tag = tag, pos = pied, coups = r.coups, max = r.coups,
					rayon = if tag == "Bois" then 2.5 else math.min(taille.X, taille.Z) / 2,
				})
			end
		end
	end
	for _, nom in { "TableAssemblage", "TrouRessources" } do
		local m = CollectionService:GetTagged(nom)[1]
		if m and m:IsA("Model") and #m:GetChildren() > 0 then
			local p = centre(m)
			if nom == "TableAssemblage" then
				Monde.table = p
			else
				Monde.trou = p
			end
		end
	end
	local depart = Instance.new("SpawnLocation")
	depart.Name = "Depart"
	depart.Size = Vector3.new(16, 1, 8)
	depart.Position = Vector3.new(0, 16.2, 46)
	depart.Anchored, depart.CanCollide, depart.Transparency = true, false, 1
	depart.Duration = 0
	depart.Enabled = false
	depart.Parent = workspace
end

-- On arrive sur la map pendant une partie, et dans le lobby le reste du temps
function Monde.ouvrir(partie: boolean)
	local depart = workspace:FindFirstChild("Depart") :: SpawnLocation?
	if depart then
		depart.Enabled = partie
	end
end

local function montrer(n: Noeud, visible: boolean)
	n.modele:SetAttribute("Epuise", not visible)
	n.modele:SetAttribute("Reste", n.coups / n.max)
	for _, p in n.modele:GetDescendants() do
		if p:IsA("BasePart") then
			if p:GetAttribute("Solide") == nil then
				p:SetAttribute("Solide", p.CanCollide)
			end
			p.CanCollide = visible and p:GetAttribute("Solide") == true
		end
	end
end

-- Le noeud le plus proche à portée, devant le joueur
function Monde.viser(origine: Vector3, dir: Vector3, portee: number, accepte: ((string) -> boolean)?): Noeud?
	local choix, mieux = nil, math.huge
	for _, n in Monde.noeuds do
		if n.coups > 0 and (not accepte or accepte(n.tag)) then
			local v = (n.pos - origine) * Vector3.new(1, 0, 1)
			local d = v.Magnitude - n.rayon
			local haut = origine.Y - n.pos.Y
			if d < portee and d < mieux and haut > -9 and haut < 14 and (d < 2 or v.Unit:Dot(dir) > 0.45) then
				choix, mieux = n, d
			end
		end
	end
	return choix
end

function Monde.recolter(j: Player, n: Noeud, force: number)
	local r = E.recolte[n.tag]
	local coups = math.min(Progres.arrondir(force * (1 + Progres.bonus(j, "vitesseRecolte"))), n.coups)
	n.coups -= coups
	local gain = Progres.arrondir(r.gain * coups * (1 + Progres.bonus(j, "gain")))
	Inventaire.ajouter(j, r.id, gain)
	Inventaire.bilan.recoltes += gain
	Reseau.a(j, "Gain", r.id, gain)
	Reseau.effet("Recolte", n.modele, n.tag, n.coups <= 0)
	if n.coups <= 0 then
		montrer(n, false)
	else
		n.modele:SetAttribute("Reste", n.coups / n.max) -- l'objet rétrécit un peu, voir client/Recolte
	end
end

-- Chaque matin la nature repousse, sauf dans la partie de la map déjà rongée par la cendre
function Monde.repousser(vie: number)
	local front = 440 - 540 * (1 - vie)
	for _, n in Monde.noeuds do
		if n.coups < n.max and (n.pos * Vector3.new(1, 0, 1)).Magnitude < front + 40 then
			n.coups = n.max
			montrer(n, true)
		end
	end
end

return Monde
