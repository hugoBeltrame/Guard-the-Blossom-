--!strict
-- Dessine les insectes : un modèle animé par-dessus chaque pièce invisible déplacée par le serveur.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)

local Insectes = {}
type Suivi = { piece: BasePart, vue: Modeles.Vue, cf: CFrame, barre: BillboardGui?, attente: number }
local suivis: { [BasePart]: Suivi } = {}
local dossier = Instance.new("Folder")
dossier.Name = "VueInsectes"
dossier.Parent = workspace

local TEINTES = { gel = "#6ff2ff", feu = "#ff7a2a", poison = "#a8ff4a", eblouir = "#ffd84a" } :: { [string]: string }

local function barre(piece: BasePart, haut: number, large: number): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(large, 0.55)
	g.StudsOffsetWorldSpace = Vector3.new(0, haut + 1.5, 0)
	g.MaxDistance = 160
	local fond = Instance.new("Frame")
	fond.Size, fond.BackgroundColor3, fond.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromHex("#2b1a26"), 0
	fond.Parent = g
	local plein = Instance.new("Frame")
	plein.Name = "Plein"
	plein.Position, plein.Size = UDim2.fromScale(0.02, 0.18), UDim2.fromScale(0.96, 0.64)
	plein.BackgroundColor3, plein.BorderSizePixel = Color3.fromHex("#ff5a5a"), 0
	plein.Parent = fond
	g.Parent = piece
	return g
end

local function suivre(piece: BasePart)
	local id = piece:GetAttribute("Modele") :: string
	local s: Suivi = { piece = piece, vue = Modeles.creer(id, dossier), cf = piece.CFrame, barre = nil, attente = 0 }
	suivis[piece] = s
	local fiche = Catalogue[id]
	local gros = math.clamp(fiche.taille.Magnitude / 12, 0.6, 3)
	local fond = Sons.boucle(if fiche.vole then "bourdonnement" else "grouillement", piece, if fiche.boss then 1.4 else 0.7,
		math.clamp(1.35 / gros ^ 0.6, 0.55, 1.6), if fiche.boss then 200 else 60)
	local function etat()
		local nom = string.split(piece:GetAttribute("Etat") :: string, ":")[1]
		local vitesse = piece:GetAttribute("Allure") :: number?
		s.vue:jouer(nom, vitesse, if nom == "Marche" or nom == "Repos" or nom == "Mort" then nil else "Repos")
		if nom == "Apparition" then
			Sons.jouer(if fiche.boss then "boss_cri" else "insecte_sort", piece.Position, 1, if fiche.boss then 600 else 90)
		elseif nom == "Rage" then
			Sons.jouer("boss_rage", piece.Position, 1, 600)
		elseif nom == "Mort" then
			Sons.jouer(if fiche.boss then "boss_cri" else "insecte_mort", piece.Position, 1, if fiche.boss then 600 else 140)
			if fond then
				fond:Stop()
			end
			Effets.eclats(piece.Position + Vector3.new(0, 2, 0), Color3.fromHex("#c07bff"), 8, 26, true)
			if s.barre then
				s.barre.Enabled = false
			end
		end
	end
	etat()
	piece:GetAttributeChangedSignal("Etat"):Connect(etat)
	piece:GetAttributeChangedSignal("Pv"):Connect(function()
		local pv = piece:GetAttribute("Pv") :: number
		local f = Catalogue[piece:GetAttribute("Modele") :: string]
		s.barre = s.barre or barre(piece, f.taille.Y, math.clamp(f.taille.X, 4, 14))
		local g = s.barre :: any
		g.Frame.Plein.Size = UDim2.fromScale(0.96 * pv, 0.64)
	end)
	piece:GetAttributeChangedSignal("Effet"):Connect(function()
		local e = piece:GetAttribute("Effet") :: string?
		if e == "gel" then
			Sons.jouer("gel", piece.Position)
		end
		s.vue:teinter(if e then Color3.fromHex(TEINTES[e] or "#ffffff") else nil, 0.7)
	end)
	piece:GetAttributeChangedSignal("Modele"):Connect(function()
		-- le boss change de forme au milieu de sa rage
		local vieux = s.vue
		s.vue = Modeles.creer(piece:GetAttribute("Modele") :: string, dossier)
		s.vue:jouer(vieux.nom, vieux.vitesse, "Repos")
		s.vue.t, s.vue.fondu = vieux.t, 1
		vieux:detruire()
		Effets.eclats(piece.Position + Vector3.new(0, 6, 0), Color3.fromHex("#ff3a3a"), 24, 50, true)
	end)
end

function Insectes.commencer()
	local source = workspace:WaitForChild("Insectes")
	local function ajoute(p: Instance)
		if p:IsA("BasePart") then
			suivre(p)
		end
	end
	source.ChildAdded:Connect(ajoute)
	for _, p in source:GetChildren() do
		ajoute(p)
	end
	source.ChildRemoved:Connect(function(p)
		local s = suivis[p :: BasePart]
		if s then
			s.vue:detruire()
			suivis[p :: BasePart] = nil
		end
	end)
end

function Insectes.avancer(dt: number, camera: CFrame)
	for piece, s in suivis do
		s.cf = s.cf:Lerp(piece.CFrame, 1 - math.exp(-dt * 11))
		-- loin ou derrière la caméra, l'insecte est redessiné moins souvent
		s.attente += dt
		local vers = s.cf.Position - camera.Position
		local d = vers.Magnitude
		local pause = if d > 60 and vers.Unit:Dot(camera.LookVector) < 0.2 then 0.3 elseif d > 220 then 0.12 elseif d > 120 then 0.05 else 0
		if s.attente >= pause then
			s.vue:placer(s.cf)
			s.vue:avancer(s.attente)
			s.attente = 0
		end
	end
end

return Insectes
