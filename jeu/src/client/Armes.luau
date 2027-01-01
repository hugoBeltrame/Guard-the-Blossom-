--!strict
-- L'arme tenue par chaque joueur, avec son skin, son animation et le geste du personnage.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Gestes = require(script.Parent.Gestes)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

local Armes = {}
type Tenue = { id: string, skin: string?, corps: Model, vues: { Prise } }
type Prise = { vue: Modeles.Vue, main: Attachment }
local tenues: { [Player]: Tenue } = {}
local dossier = Instance.new("Folder")
dossier.Name = "VueArmes"
dossier.Parent = workspace

local function lacher(j: Player)
	local t = tenues[j]
	if t then
		for _, v in t.vues do
			v.vue:detruire()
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
	local skin: string? = if id and id ~= "" then K.porte(j, Catalogue[id].objet) else nil
	local t = tenues[j]
	if t and (t.id ~= id or t.corps ~= corps or t.skin ~= skin) then
		lacher(j)
		t = nil :: any
	end
	if not t and id and id ~= "" and corps and corps.Parent then
		local droite = prise(corps, "Right")
		if not droite then
			return
		end
		local vues: { Prise } = { { vue = Modeles.creer(id, dossier, nil, skin), main = droite } }
		local gauche = prise(corps, "Left")
		if gauche and Catalogue[id].objet == "DagueDard" then
			table.insert(vues, { vue = Modeles.creer(id, dossier, nil, skin), main = gauche })
		end
		for _, v in vues do
			v.vue:jouer("Repos")
		end
		tenues[j] = { id = id, skin = skin, corps = corps, vues = vues }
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
		end
	end
end

return Armes
