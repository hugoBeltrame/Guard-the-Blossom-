--!strict
-- Menus de Guard the Blossom : crée l'interface, gère l'agrandissement et passe d'un écran à l'autre.
-- Le reste du jeu parle aux menus avec le module Api (voir Api.luau).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Anim = require(script.Anim)
local Annonce = require(script.Annonce)
local Api = require(script.Api)
local Config = require(script.Config)
local Decouverte = require(script.Decouverte)
local Dessins = require(script.Dessins)
local Guidage = require(script.Guidage)
local Transition = require(script.Transition)
local UI = require(script.UI)

local ECRANS = {
	titre = require(script.Ecrans.Titre),
	jeu = require(script.Ecrans.Jeu),
	fin = require(script.Ecrans.Fin),
	attente = require(script.Ecrans.Attente),
	accueil = require(script.Ecrans.Accueil),
	boutique = require(script.Ecrans.Boutique),
	groupe = require(script.Ecrans.Groupe),
	sac = require(script.Ecrans.Sac),
	atelier = require(script.Ecrans.Atelier),
	trou = require(script.Ecrans.Trou),
	construction = require(script.Ecrans.Construction),
	carnet = require(script.Ecrans.Carnet),
	reglages = require(script.Ecrans.Reglages),
	pause = require(script.Ecrans.Pause),
	tuto = require(script.Ecrans.Tuto),
} :: { [string]: any }

local joueurGui = Players.LocalPlayer:WaitForChild("PlayerGui")

-- sert seulement à mesurer la zone sans encoche ni barre Roblox
local sonde = Instance.new("ScreenGui")
sonde.Name = "MenusBlossom_Zone"
sonde.ResetOnSpawn = false
sonde.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
sonde.Parent = joueurGui

local gui = Instance.new("ScreenGui")
gui.Name = "MenusBlossom"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 10
gui.Parent = joueurGui

local racine = UI.cadre(gui, 0, 0, 480, 270)
racine.Name = "Racine"
local loupe = Instance.new("UIScale")
loupe.Parent = racine
local bas = UI.cadre(racine, 0, 0, 480, 270, nil, 1)
local voile = UI.cadre(racine, 0, 0, 480, 270, UI.C.noir, 2)
local haut = UI.cadre(racine, 0, 0, 480, 270, nil, 3)
local dessus = UI.cadre(racine, 0, 0, 480, 270, nil, 4)
voile.BackgroundTransparency = 1
voile.Visible = false
voile.Active = true -- les clics ne traversent pas

local menus = {
	vl = 480,
	vh = 270,
	marges = { g = 0, h = 0, d = 0, b = 0 },
	gain = function(_id: string, _n: number) end,
} :: any

-- 1 gros pixel = un nombre rond de vrais pixels dès que l'écran est assez grand
local function mesurer()
	local t = gui.AbsoluteSize
	local e = math.min(t.X / 480, t.Y / 270)
	if e >= 2 then
		e = math.floor(e * 2) / 2
	end
	e = math.max(e, 0.5)
	loupe.Scale = e
	menus.vl, menus.vh = math.ceil(t.X / e), math.ceil(t.Y / e)
	for _, f in { racine, bas, voile, haut, dessus } do
		f.Size = UDim2.fromOffset(menus.vl, menus.vh)
	end
	local p, s = sonde.AbsolutePosition - gui.AbsolutePosition, sonde.AbsoluteSize
	local barre = GuiService:GetGuiInset().Y
	menus.marges = {
		g = math.max(0, p.X) / e,
		h = math.max(barre, p.Y) / e,
		d = math.max(0, t.X - p.X - s.X) / e,
		b = math.max(0, t.Y - p.Y - s.Y) / e,
	}
end

function menus.position(p: Vector3): (number, number)
	return (p.X - gui.AbsolutePosition.X) / loupe.Scale, (p.Y - gui.AbsolutePosition.Y) / loupe.Scale
end

function menus.touche(nom: string): string?
	local t = Config.touches[nom]
	return if t and UserInputService.KeyboardEnabled then t.Name else nil
end

-- écran du dessous : titre, jeu ou fin
local base: { nom: string?, arg: any } = { nom = nil, arg = nil }
-- panneau du dessus
local calque: any = nil -- { nom, arg, cadre, fermer }

local function montrerBase(nom: string?, arg: any)
	bas:ClearAllChildren()
	menus.gain = function() end
	base = { nom = nom, arg = arg }
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, nom == nil)
	end)
	ECRANS[nom or "accueil"](bas, menus, arg)
end

function menus.fermer(sec: boolean?)
	local c = calque
	calque = nil
	if not c then
		return
	end
	if base.nom == "jeu" then
		bas.Visible = true
	end
	Anim.vers(voile, 0.25, { BackgroundTransparency = 1 }, Anim.sortie, 0, function()
		voile.Visible = calque ~= nil
	end)
	if c.fermer and sec ~= true then
		UI.son("fermer")
		c.fermer(function()
			c.cadre:Destroy()
		end)
	else
		c.cadre:Destroy()
	end
end

function menus.ouvrir(nom: string, arg: any)
	if calque and calque.nom == nom or not Api.peutOuvrir(nom) then
		return
	end
	menus.fermer()
	local cadre = UI.cadre(haut, 0, 0, menus.vl, menus.vh)
	cadre.Name = nom
	calque = { nom = nom, arg = arg, cadre = cadre, fermer = nil }
	local fermer = ECRANS[nom](cadre, menus, arg)
	if calque and calque.cadre == cadre then
		calque.fermer = fermer
	end
	if nom == "construction" then
		-- l'écran de jeu laisse la place à la barre de construction
		bas.Visible = false
	else
		voile.Visible = true
		Anim.vers(voile, 0.3, { BackgroundTransparency = 0.45 })
	end
end

-- La table ou le trou, selon l'endroit où l'on se trouve ; la même touche referme
function menus.lieu()
	if calque and (calque.nom == "atelier" or calque.nom == "trou") then
		menus.fermer()
	elseif Api.etat.lieu then
		menus.ouvrir(Api.etat.lieu)
	else
		Api.troploin()
	end
end

local passage = false
function menus.passage(): boolean
	return passage
end
local function passer(nom: string?, arg: any, sombre: boolean?, apres: (() -> ())?)
	if passage then
		return
	end
	passage = true
	Transition(dessus, menus.vl, menus.vh, function()
		menus.fermer(true)
		montrerBase(nom, arg)
		passage = false
		if apres then
			apres()
		end
	end, sombre)
end

function menus.titre()
	passer("titre", "vite")
end
-- le jeu réel attend que le joueur entre dans la zone ; la démo ouvre le groupe tout de suite
function menus.lobby()
	passer(nil, nil, false, function()
		if Config.demo then
			menus.ouvrir("groupe")
		end
	end)
end

Api.ouvrir = menus.ouvrir
Api.fermer = menus.fermer
Api.titre = menus.titre
Api.lobby = menus.lobby
Api.attente = function(phrase: string)
	menus.fermer(true)
	montrerBase("attente", phrase)
end
Api.partie = function()
	passer("jeu")
end
Api.fin = function(gagne: boolean)
	UI.son(if gagne then "victoire" else "defaite")
	passer("fin", gagne, not gagne)
end
Api.annoncer = function(genre: string, n: any)
	Annonce(dessus, menus.vl, menus.vh, genre, n)
end
Api.decouverte = function(id: string, pieces: number)
	Decouverte(dessus, menus, id, pieces)
end
Api.gain = function(id: string, n: number)
	menus.gain(id, n)
end
Api.base = function()
	return base.nom
end
Api.calque = function()
	return calque and calque.nom
end

UserInputService.InputBegan:Connect(function(input, pris)
	if pris or passage then
		return
	end
	if base.nom ~= "jeu" then
		-- dans le lobby, seule la touche des améliorations sert
		if base.nom == nil and input.KeyCode == Config.touches.boutique then
			if calque and calque.nom == "boutique" then
				menus.fermer()
			else
				menus.ouvrir("boutique")
			end
		end
		return
	end
	for nom, touche in Config.touches do
		if input.KeyCode == touche then
			if nom == "tourner" then
				if calque and calque.nom == "construction" then
					Api.actions.Tourner:emettre()
				end
			elseif nom == "ameliorer" then
				if calque and calque.nom == "construction" then
					Api.changer("outil", if Api.etat.outil == "ameliorer" then "poser" else "ameliorer")
				end
			elseif nom == "nuit" then
				if not Api.etat.nuit then
					Api.actions.PasserJour:emettre()
				end
			elseif nom == "lieu" then
				menus.lieu()
			elseif calque and calque.nom == nom then
				menus.fermer()
			else
				menus.ouvrir(nom)
			end
		end
	end
	local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
	if n >= 1 and n <= 6 then
		Api.changer("choix", n)
		Api.actions.ChoisirCase:emettre(n)
	end
end)

while gui.AbsoluteSize.X < 2 do
	task.wait() -- la taille de l'écran n'est pas connue tout de suite
end
mesurer()
montrerBase("titre")
local guidage = Guidage(dessus, menus)
Api.pret = true

-- l'écran change de taille (fenêtre, rotation du téléphone) : on redessine au calme
local tour = 0
local function change()
	tour += 1
	local moi = tour
	task.delay(0.25, function()
		if moi ~= tour then
			return
		end
		mesurer()
		local c = calque
		menus.fermer(true)
		montrerBase(base.nom, if base.nom == "titre" then "vite" else base.arg)
		if c then
			menus.ouvrir(c.nom, c.arg)
		end
		guidage:Destroy()
		guidage = Guidage(dessus, menus)
	end)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(change)
sonde:GetPropertyChangedSignal("AbsoluteSize"):Connect(change)

task.spawn(Dessins.prechauffer)
if Config.demo then
	require(script.Demo).lancer()
end
