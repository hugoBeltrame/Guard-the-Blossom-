--!strict
-- Les compagnons : un petit animal suit chaque joueur qui en a un, court chercher le butin et saute sur les insectes.
-- Le serveur décide de ce qu'il ramasse et de ses coups (serveur/Compagnon) ; ici, on le dessine.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Compagnons = {}
local dossier = Instance.new("Folder")
dossier.Name = "Compagnons"
dossier.Parent = workspace

local PLAT = Vector3.new(1, 0, 1)
local LOIN = 200 -- plus loin de la caméra, on ne les dessine pas

type Animal = {
	id: string, modele: string, vue: Modeles.Vue, vole: boolean,
	pos: Vector3, dir: Vector3, sol: number, regard: number, -- regard : quand reposer la question du sol
	course: { but: Vector3, genre: string, fin: number }?, -- une sortie demandée par le serveur
	joue: number, -- ne change pas d'animation avant cet instant
}
local animaux: { [Player]: Animal } = {}
local horloge = 0

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude

-- Le sol sous un point : la map, une construction ou l'île du lobby, mais ni les joueurs ni les insectes
local function sol(p: Vector3): number?
	local ignore: { Instance } = { dossier }
	for _, nom in { "Insectes", "VueInsectes", "Butin", "Parures" } do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(ignore, d)
		end
	end
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(ignore, j.Character)
		end
	end
	rayon.FilterDescendantsInstances = ignore
	rayon.RespectCanCollide = true
	local r = workspace:Raycast(p + Vector3.new(0, 5, 0), Vector3.new(0, -30, 0), rayon)
	return if r then r.Position.Y else nil
end

local function enlever(j: Player)
	local a = animaux[j]
	if a then
		a.vue:detruire()
		animaux[j] = nil
	end
end

Reseau.quand("Compagnon", function(j: Player, genre: string, ou: Vector3)
	local a = animaux[j]
	if a then
		a.course = { but = ou, genre = genre, fin = horloge + 0.9 }
	end
end)

local function jouer(a: Animal, nom: string)
	if horloge >= a.joue and a.vue.nom ~= nom then
		a.vue:jouer(nom)
	end
end

function Compagnons.avancer(dt: number, camera: CFrame)
	horloge += dt
	for _, j in Players:GetPlayers() do
		local s = S.porte(j, "compagnon")
		local corps = j.Character
		local r = corps and corps:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = corps and corps:FindFirstChildOfClass("Humanoid")
		local visible = s and r and h and h.Health > 0 and not (corps :: Model):GetAttribute("Cache") and (r.Position - camera.Position).Magnitude < LOIN
		local a = animaux[j]
		if a and (not visible or a.id ~= s.id) then
			enlever(j)
			a = nil :: any
		end
		if not visible or not r then
			continue
		end
		local dos = r.CFrame
		if not a then
			local p = dos * Vector3.new(3.5, 0, 3)
			local neuf: Animal = {
				id = s.id, modele = s.modele, vue = Modeles.creer(s.modele, dossier), vole = Catalogue[s.modele].vole,
				pos = p, dir = dos.LookVector, sol = r.Position.Y - 3, regard = 0, course = nil, joue = 0,
			}
			a = neuf
			animaux[j] = neuf
			a.vue:jouer("Joie", 1, "Repos")
			a.joue = horloge + 1.2
		end

		-- sa place : derrière l'épaule droite ; en course : le butin ou l'insecte
		local but = dos * Vector3.new(3.5, 0, 3.5)
		local c = a.course
		if c then
			but = c.but
			local reste = ((but - a.pos) * PLAT).Magnitude
			if reste < 3 or horloge > c.fin then
				a.course = nil
				if c.genre == "attaque" then
					a.vue:jouer("Attaque", 1, "Repos")
					a.joue = horloge + 0.8
					Sons.jouer("insecte_touche", c.but, 0.5, 60)
				else
					a.vue:jouer("Joie", 1.4, "Repos")
					a.joue = horloge + 0.6
				end
				Effets.eclats(c.but + Vector3.new(0, 1, 0), Color3.fromHex(if c.genre == "attaque" then "#ff8a5c" else "#ffd84a"), 3, 10)
			end
		end
		local ecart = (but - a.pos) * PLAT
		local d = ecart.Magnitude
		if d > 60 then
			-- son maître vient d'être déplacé : il le rejoint d'un coup
			a.pos, a.sol, a.regard, d = but, r.Position.Y - 3, 0, 0
		end
		local allure = 0
		if d > 0.6 then
			-- plus il est loin, plus il court
			allure = math.min(d / dt, if a.course then 60 else math.max(3, d * 5))
			a.pos += ecart.Unit * allure * dt
		end
		local vers = if allure > 2.5 then ecart.Unit else dos.LookVector * PLAT
		if vers.Magnitude > 0.1 then
			a.dir = a.dir:Lerp(vers.Unit, math.min(1, dt * 9))
			if a.dir.Magnitude < 0.1 then
				a.dir = vers.Unit
			end
		end
		if horloge > a.regard then
			a.regard = horloge + 0.12
			a.sol = sol(Vector3.new(a.pos.X, r.Position.Y, a.pos.Z)) or r.Position.Y - 3
		end
		local y = a.sol + (if a.vole then 3 + math.sin(horloge * 2.4) * 0.35 else 0)
		a.pos = Vector3.new(a.pos.X, a.pos.Y + (y - a.pos.Y) * math.min(1, dt * 12), a.pos.Z)
		jouer(a, if allure > 2.5 then "Marche" else "Repos")
		a.vue:placer(CFrame.lookAlong(a.pos, a.dir * PLAT))
		a.vue:avancer(dt)
	end
	for j in animaux do
		if not j.Parent then
			enlever(j)
		end
	end
end

return Compagnons
