--!strict
-- Dessine les insectes : un modèle animé par-dessus chaque pièce invisible déplacée par le serveur.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)
local E = require(game:GetService("ReplicatedStorage").Jeu.Equilibrage)
local Effets = require(script.Parent.Effets)
local Furie = require(script.Parent.Furie)
local Sons = require(script.Parent.Sons)

local Insectes = { phase = nil :: ((string) -> ())? } -- phase : appelé quand un boss vient de changer de forme
type Suivi = { piece: BasePart, vue: Modeles.Vue, cf: CFrame, barre: BillboardGui?, attente: number, cri: number, scene: Furie.Scene? }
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
	local s: Suivi = { piece = piece, vue = Modeles.creer(id, dossier), cf = piece.CFrame, barre = nil, attente = 0, cri = 4 + math.random() * 10, scene = nil }
	suivis[piece] = s
	local fiche = Catalogue[id]
	local gros = math.clamp(fiche.taille.Magnitude / 12, 0.6, 3)
	local fond = Sons.boucle(if fiche.vole then "bourdonnement" else "grouillement", piece, if fiche.boss then 1.4 else 0.7,
		math.clamp(1.35 / gros ^ 0.6, 0.55, 1.6), if fiche.boss then 200 else 60)
	local voix = "cri_" .. fiche.objet
	local loin = if fiche.boss then 600 else 110
	local function etat()
		local nom = string.split(piece:GetAttribute("Etat") :: string, ":")[1]
		local vitesse = piece:GetAttribute("Allure") :: number?
		s.vue:jouer(nom, vitesse, if nom == "Marche" or nom == "Repos" or nom == "Mort" then nil else "Repos")
		if nom == "Apparition" then
			if not fiche.boss then
				Sons.jouer("insecte_sort", piece.Position, 1, 90)
			end
			Sons.jouer(voix, piece.Position, 1, loin)
		elseif nom == "Attaque" or nom == "Attaque2" then
			-- le coup s'entend juste avant de toucher
			local a = fiche.anims[nom]
			local quand = math.max(0, (((a.impacts or { 0.4 }) :: { number })[1] or 0.4) - 0.3)
			local bruit = if E.insectes[fiche.objet].tir then "attaque_tir" elseif gros > 1.3 then "attaque_gros" else "attaque_petit"
			task.delay(quand, Sons.jouer, bruit, piece.Position, if fiche.boss then 1.8 else 1, if fiche.boss then 300 else 110)
			if nom == "Attaque2" then
				Sons.jouer(voix, piece.Position, 0.9, loin)
			end
		elseif nom == "Rage" then
			Sons.jouer("boss_rage", piece.Position, 1, 600)
			local rage: any = fiche.anims.Rage
			s.scene = Furie.lancer(fiche.objet, fiche.taille, (rage.bascule or 1) / E.FURIE.vitesse, piece.Position)
		elseif nom == "Mort" then
			Sons.jouer("insecte_mort", piece.Position, 1, 140)
			if fiche.boss then
				Sons.jouer("boss_cri", piece.Position, 1, 600)
			end
			if s.scene then
				Furie.oublier(s.scene)
				s.scene = nil
				s.vue:teinter(nil, 1)
			end
			if fond then
				fond:Stop()
			end
			Effets.eclats(piece.Position + Vector3.new(0, 2, 0), Color3.fromHex("#c07bff"), 8, 26)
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
		if s.scene then
			Furie.eclater(s.scene, piece.Position)
			Sons.jouer(voix, piece.Position, 1.1, 600)
			if Insectes.phase then
				Insectes.phase(fiche.objet)
			end
		end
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
			if s.scene then
				Furie.oublier(s.scene)
			end
			s.vue:detruire()
			suivis[p :: BasePart] = nil
		end
	end)
end

-- Le boss vivant du moment, s'il y en a un
function Insectes.boss(): string?
	for _, s in suivis do
		local f = Catalogue[s.vue.id]
		if f.boss and s.vue.nom ~= "Mort" then
			return f.objet
		end
	end
	return nil
end

function Insectes.avancer(dt: number, camera: CFrame)
	for piece, s in suivis do
		s.cf = s.cf:Lerp(piece.CFrame, 1 - math.exp(-dt * 11))
		if s.scene then
			-- pendant sa transformation, le boss est dessiné à chaque image
			local ecart = Furie.avancer(s.scene, s.vue, s.cf, dt)
			if not ecart then
				s.scene = nil
			end
			s.vue:placer(s.cf * (ecart or CFrame.identity))
			s.vue:avancer(dt)
			s.attente = 0
			continue
		end
		-- de temps en temps, un insecte tout proche se fait entendre
		s.cri -= dt
		if s.cri < 0 then
			local f = Catalogue[s.vue.id]
			s.cri = (if f.boss then 8 else 5) + math.random() * 9
			if s.vue.nom ~= "Mort" then
				Sons.jouer("cri_" .. f.objet, piece.Position, if f.boss then 0.7 else 0.55, if f.boss then 260 else 60)
			end
		end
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
