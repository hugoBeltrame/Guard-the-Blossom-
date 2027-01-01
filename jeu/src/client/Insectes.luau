--!strict
-- Dessine les insectes : un modèle animé par-dessus chaque pièce invisible déplacée par le serveur.
local Catalogue = require(game:GetService("ReplicatedStorage").Jeu.Catalogue)
local Modeles = require(script.Parent.Modeles)
local E = require(game:GetService("ReplicatedStorage").Jeu.Equilibrage)
local Effets = require(script.Parent.Effets)
local Furie = require(script.Parent.Furie)
local Sol = require(script.Parent.Sol)
local Sons = require(script.Parent.Sons)

local Insectes = { phase = nil :: ((string) -> ())?, arrive = nil :: ((BasePart, Catalogue.Fiche) -> ())? } -- phase : appelé quand un boss vient de changer de forme
type Suivi = { piece: BasePart, vue: Modeles.Vue, cf: CFrame, barre: BillboardGui?, attente: number, cri: number, scene: Furie.Scene?, mort: Chute? }
-- Une mort selon l'arme : le corps glisse dans le sens du coup, et ce qui volait tombe jusqu'au sol
type Chute = { genre: string, t: number, duree: number, vers: Vector3, bas: number, haut: number, brise: boolean }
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

-- studs parcourus par le corps, et secondes que dure sa chute
local GLISSE = { Coupe = 1.5, Ecrase = 0, Perce = 5, PerceDos = 5, Explose = 2.5, Gel = 0.5, Feu = 0.5, Poison = 0, Vent = 11 } :: { [string]: number }
local CHUTE = { Ecrase = 0.12, Vent = 0.85, Poison = 0.8, Feu = 0.9, Coupe = 0.45, Gel = 0.68 } :: { [string]: number }
local function estMort(s: Suivi): boolean
	return string.sub(s.vue.nom, 1, 4) == "Mort"
end

local function mourir(s: Suivi, genre: string)
	local piece = s.piece
	local f = Catalogue[s.vue.id]
	local p = piece.Position
	local dir = (piece:GetAttribute("Coup") or Vector3.zero) :: Vector3
	local vers = dir * (GLISSE[genre] or 0)
	local function sol(ou: Vector3): number?
		return Sol.sous(ou + Vector3.new(0, 3, 0), 60)
	end
	local ici = sol(p) or (if f.vole then p.Y - 6 else p.Y)
	if vers.Magnitude > 0.1 then
		-- il ne glisse ni dans un rocher ni dans le vide
		local la = sol(p + vers)
		if not la or math.abs(la - ici) > 2 then
			vers = Vector3.zero
		elseif f.vole then
			ici = la
		end
	end
	s.mort = { genre = genre, t = 0, duree = (f.anims["Mort" .. genre] :: any).duree, vers = vers, bas = if f.vole then math.min(0, ici - p.Y) else 0, haut = f.taille.Y, brise = false }
	local milieu = p + Vector3.new(0, f.taille.Y / 2, 0)
	if genre == "Gel" then
		s.vue:teinter(Color3.fromHex(TEINTES.gel), 0.5)
		Sons.jouer("gel", p)
	elseif genre == "Feu" then
		s.vue:teinter(Color3.fromHex("#2a1a16"), 0.55)
		Effets.eclats(milieu, Color3.fromHex("#ff7a2a"), 8, 22)
		Effets.eclats(milieu, Color3.fromHex("#3a2e33"), 6, 18)
	elseif genre == "Poison" then
		s.vue:teinter(Color3.fromHex("#6fae35"), 0.6)
		Effets.eclats(milieu, Color3.fromHex("#8fcf3c"), 7, 16)
	elseif genre == "Explose" then
		Effets.eclats(milieu, Color3.fromHex("#c07bff"), 10, 44)
	elseif genre == "Ecrase" then
		Effets.eclats(p + Vector3.new(0, ici - p.Y + 0.5, 0), Color3.fromHex("#a9653a"), 10, 30)
	elseif genre == "Vent" then
		Effets.eclats(milieu, Color3.fromHex("#ffd0f3"), 8, 34)
	end
end

-- Le décalage du corps pendant sa mort
local function tomber(s: Suivi, c: Chute, dt: number): CFrame
	c.t += dt
	local f = math.min(1, c.t / (CHUTE[c.genre] or 0.6))
	local y = c.bas * (if c.genre == "Vent" then f ^ 4 else f * f)
	if c.genre == "Gel" and not c.brise and c.t > 0.7 then
		c.brise = true
		local p = s.piece.Position + Vector3.new(0, c.bas + 1, 0)
		Sons.jouer("casse_pierre", p, 0.7)
		Effets.eclats(p, Color3.fromHex("#c2f3fb"), 12, 30)
	end
	-- à la fin, la terre le reprend
	local k = math.clamp((c.t - c.duree) / 0.55, 0, 1)
	return CFrame.new(c.vers * (1 - math.exp(-c.t * 4.5)) + Vector3.new(0, y - c.haut * 1.1 * k * k, 0))
end

local function suivre(piece: BasePart)
	local id = piece:GetAttribute("Modele") :: string
	local s: Suivi = { piece = piece, vue = Modeles.creer(id, dossier), cf = piece.CFrame, barre = nil, attente = 0, cri = 4 + math.random() * 10, scene = nil, mort = nil }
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
		s.vue:jouer(nom, vitesse, if nom == "Marche" or nom == "Repos" or string.sub(nom, 1, 4) == "Mort" then nil else "Repos")
		if nom == "Apparition" then
			if fiche.boss and Insectes.arrive then
				Insectes.arrive(piece, fiche)
			end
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
		elseif estMort(s) then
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
			if nom ~= "Mort" then
				mourir(s, string.sub(nom, 5))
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
		-- il sursaute du côté où il est touché
		local dir = piece:GetAttribute("Coup") :: Vector3?
		if dir and pv > 0 and not s.scene then
			local l = piece.CFrame:VectorToObjectSpace(dir)
			s.vue:sursauter(if math.abs(l.X) > math.abs(l.Z) then (if l.X < 0 then "ToucheDroite" else "ToucheGauche") elseif l.Z < 0 then "ToucheDos" else "Touche")
		end
	end)
	piece:GetAttributeChangedSignal("Effet"):Connect(function()
		local e = piece:GetAttribute("Effet") :: string?
		if s.mort then
			return
		end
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
		if f.boss and not estMort(s) then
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
			if not estMort(s) then
				Sons.jouer("cri_" .. f.objet, piece.Position, if f.boss then 0.7 else 0.55, if f.boss then 260 else 60)
			end
		end
		-- loin ou derrière la caméra, l'insecte est redessiné moins souvent
		s.attente += dt
		local vers = s.cf.Position - camera.Position
		local d = vers.Magnitude
		local pause = if d > 60 and vers.Unit:Dot(camera.LookVector) < 0.2 then 0.3 elseif d > 220 then 0.12 elseif d > 120 then 0.05 else 0
		if s.attente >= pause then
			s.vue:placer(if s.mort then tomber(s, s.mort, s.attente) * s.cf else s.cf)
			s.vue:avancer(s.attente)
			s.attente = 0
		end
	end
end

return Insectes
