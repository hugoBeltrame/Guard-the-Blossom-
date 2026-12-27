--!strict
-- L'arme tenue par chaque joueur, avec son animation et le geste du personnage.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Gestes = require(script.Parent.Gestes)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Armes = {}
type Tenue = { id: string, style: string?, corps: Model, vues: { Prise } }
type Prise = { vue: Modeles.Vue, main: Attachment, halo: Part?, decale: CFrame?, posee: boolean? }
local tenues: { [Player]: Tenue } = {}
-- Les styles de la boutique : de petits grains autour de l'arme, jamais une autre couleur.
-- débit, vitesse, poids (négatif : ça tombe), taille
local ECLATS = {
	arme_sakura = { 9, 0.6, -3, 0.28 }, arme_or = { 10, 0.4, -0.6, 0.2 }, arme_givre = { 10, 0.4, -1.6, 0.22 }, arme_ombre = { 9, 0.4, 1.2, 0.32 },
	arme_lave = { 12, 0.8, 3.5, 0.24 }, arme_galaxie = { 11, 0.5, 0, 0.26 }, arme_soleil = { 12, 0.7, 1.5, 0.26 },
} :: { [string]: { number } }

local dossier = Instance.new("Folder")
dossier.Name = "VueArmes"
dossier.Parent = workspace

local function eclats(style: any): Part
	local r = ECLATS[style.id]
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Size = "Eclats", 1, Vector3.one
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex(style.tons[3]), Color3.fromHex(style.tons[if style.id == "arme_ombre" then 1 else 4]))
	e.Rate, e.Shape = r[1], Enum.ParticleEmitterShape.Box
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r[4]), NumberSequenceKeypoint.new(1, r[4] * 0.3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.6, 1.2), NumberRange.new(r[2] * 0.5, r[2]), Vector2.new(180, 180)
	e.Acceleration, e.Rotation, e.RotSpeed = Vector3.new(0, r[3], 0), NumberRange.new(0, 360), NumberRange.new(-120, 120)
	e.LightEmission, e.LightInfluence = 0, 1 -- jamais fluo : ils prennent la lumière du jeu
	e.Parent = p
	p.Parent = dossier
	return p
end

local function lacher(j: Player)
	local t = tenues[j]
	if t then
		for _, v in t.vues do
			v.vue:detruire()
			if v.halo then
				v.halo:Destroy()
			end
		end
		tenues[j] = nil
		Gestes.tenir(t.corps, nil)
	end
end

local function prise(corps: Model, cote: string): Attachment?
	local main = corps:FindFirstChild(cote .. "Hand")
	return main and main:FindFirstChild(cote .. "GripAttachment") :: Attachment?
end

local function verifier(j: Player)
	local id = j:GetAttribute("Arme") :: string?
	local corps = j.Character
	local h = corps and corps:FindFirstChildOfClass("Humanoid")
	if h and h.Health <= 0 or corps and corps:GetAttribute("Cache") then
		id = nil -- il est tombé, ou encore dans sa fleur
	end
	local style = S.porte(j, "arme")
	local nomStyle = if style then style.id else nil
	local t = tenues[j]
	if t and (t.id ~= id or t.corps ~= corps or t.style ~= nomStyle) then
		lacher(j)
		t = nil :: any
	end
	if not t and id and id ~= "" and corps and corps.Parent then
		local droite = prise(corps, "Right")
		if not droite then
			return
		end
		local vues: { Prise } = { { vue = Modeles.creer(id, dossier), main = droite } }
		local gauche = prise(corps, "Left")
		if gauche and Catalogue[id].objet == "DagueDard" then
			table.insert(vues, { vue = Modeles.creer(id, dossier), main = gauche })
		end
		for _, v in vues do
			v.vue:jouer("Repos")
			if style and ECLATS[style.id] then
				v.halo = eclats(style)
			end
		end
		tenues[j] = { id = id, style = nomStyle, corps = corps, vues = vues }
		Gestes.tenir(corps, Catalogue[id].geste)
	end
end

-- Le bruit de l'arme, au moment où elle part
local BRUITS = {
	EpeePetale = "lame", HachePierre = "lame", PiochePierre = "lame", MasseTronc = "lourd", LanceBambou = "lance", FauxMante = "lourd",
	DagueDard = "lame", BouclierScarabee = "bouclier", SceptreFleur = "sort", ArcBranche = "arc", ArbaleteBambou = "arbalete",
	FrondeFourche = "fronde", CanonGraines = "canon", BombeLuciole = "bombe_jet", FouetLiane = "fouet", EventailPetale = "eventail",
} :: { [string]: string }

function Armes.frapper(corps: Model, id: string)
	local bruit = BRUITS[Catalogue[id].objet]
	local impacts = Catalogue[id].anims.Action.impacts or { 0.2 }
	local racine = corps.PrimaryPart
	if bruit and racine then
		for _, t in impacts do
			-- le sifflement d'une lame commence un peu avant le coup
			task.delay(math.max(0, t - 0.12), Sons.jouer, bruit, racine, if corps == Players.LocalPlayer.Character then 1 else 0.6, nil)
		end
	end
	local geste = Catalogue[id].geste
	if geste then
		Gestes.jouer(corps, geste)
	end
	for _, t in tenues do
		if t.corps == corps then
			for _, v in t.vues do
				v.vue:jouer("Action", 1, "Repos")
			end
		end
	end
end

function Armes.commencer()
	Reseau.quand("Geste", function(corps: Model?, id: string)
		-- le joueur local a déjà joué le sien sans attendre le serveur
		if corps and corps ~= Players.LocalPlayer.Character then
			Armes.frapper(corps, id)
		end
	end)
	Players.PlayerRemoving:Connect(lacher)
end

function Armes.avancer(dt: number)
	for _, j in Players:GetPlayers() do
		verifier(j)
	end
	for _, t in tenues do
		for _, v in t.vues do
			v.vue:placer(v.main.WorldCFrame)
			v.vue:avancer(dt)
			local halo = v.halo
			if halo then
				if not v.posee then
					-- à la première image, les pièces de l'arme ne sont pas encore à leur place : on mesure à la suivante
					v.posee = true
					continue
				end
				if not v.decale then
					local centre, taille = v.vue.dossier:GetBoundingBox()
					v.decale, halo.Size = v.main.WorldCFrame:ToObjectSpace(centre), taille
				end
				halo.CFrame = v.main.WorldCFrame * v.decale :: CFrame
			end
		end
	end
end

return Armes
