--!strict
-- L'arme tenue par chaque joueur, avec son animation et le geste du personnage.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Catalogue = require(RS.Jeu.Catalogue)
local Reseau = require(RS.Jeu.Reseau)
local Gestes = require(script.Parent.Gestes)
local Modeles = require(script.Parent.Modeles)

local Armes = {}
type Tenue = { id: string, corps: Model, vues: { { vue: Modeles.Vue, main: Attachment } } }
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
	end
end

local function prise(corps: Model, cote: string): Attachment?
	local main = corps:FindFirstChild(cote .. "Hand")
	return main and main:FindFirstChild(cote .. "GripAttachment") :: Attachment?
end

local function verifier(j: Player)
	local id = j:GetAttribute("Arme") :: string?
	local corps = j.Character
	local t = tenues[j]
	if t and (t.id ~= id or t.corps ~= corps) then
		lacher(j)
		t = nil :: any
	end
	if not t and id and id ~= "" and corps and corps.Parent then
		local droite = prise(corps, "Right")
		if not droite then
			return
		end
		local vues = { { vue = Modeles.creer(id, dossier), main = droite } }
		local gauche = prise(corps, "Left")
		if gauche and Catalogue[id].objet == "DagueDard" then
			table.insert(vues, { vue = Modeles.creer(id, dossier), main = gauche })
		end
		for _, v in vues do
			v.vue:jouer("Repos")
		end
		tenues[j] = { id = id, corps = corps, vues = vues }
	end
end

function Armes.frapper(corps: Model, id: string)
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
