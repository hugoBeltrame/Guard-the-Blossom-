--!strict
-- Avec quoi joue-t-on : clavier et souris, écran tactile ou manette. Change tout seul dès qu'on prend autre chose en main.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Config)
local Signal = require(script.Parent.Signal)

export type Mode = "clavier" | "tactile" | "manette"
local Appareil = {
	mode = "clavier" :: Mode,
	change = Signal.nouveau(), -- (nouveau, ancien)
}

function Appareil.poser(mode: Mode)
	local avant = Appareil.mode
	if mode ~= avant then
		Appareil.mode = mode
		Appareil.change:emettre(mode, avant)
	end
end

-- Vrai pour un bouton ou un stick de manette. On regarde la touche : le type change selon l'origine (simulateur, télécommande...)
function Appareil.manette(input: any): boolean
	local nom = input.KeyCode.Name
	return string.find(nom, "^Button") ~= nil or string.find(nom, "^DPad") ~= nil or string.find(nom, "^Thumbstick") ~= nil
end

-- Roblox suit lui-même ce que le joueur a en main
local MODES = { Touch = "tactile", Gamepad = "manette", KeyboardAndMouse = "clavier" } :: { [string]: Mode }
local function lire()
	-- pour les essais dans Studio : workspace:SetAttribute("Appareil", "manette")
	local force = if RunService:IsStudio() then workspace:GetAttribute("Appareil") else nil
	Appareil.poser(if force then force :: any else MODES[UserInputService.PreferredInput.Name] or "clavier")
end
lire()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(lire)
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("Appareil"):Connect(lire)
end

-- Ce qui est écrit sur la manette : Roblox dit « ButtonSquare » pour une PlayStation, « ButtonX » pour une Xbox
local NOMS = {
	ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y", ButtonL1 = "LB", ButtonR1 = "RB", ButtonL2 = "LT", ButtonR2 = "RT",
	ButtonLB = "LB", ButtonRB = "RB", ButtonLT = "LT", ButtonRT = "RT",
	ButtonCross = "CROIX", ButtonCircle = "ROND", ButtonSquare = "CARRÉ", ButtonTriangle = "TRIANGLE",
	DPadUp = "HAUT", DPadDown = "BAS", DPadLeft = "GAUCHE", DPadRight = "DROITE",
} :: { [string]: string }
function Appareil.bouton(k: Enum.KeyCode): string
	local ok, nom = pcall(function()
		return UserInputService:GetStringForKeyCode(k)
	end)
	return ok and NOMS[nom] or NOMS[k.Name] or k.Name
end

-- Le nom court de la commande sur l'appareil en main ; rien au doigt
function Appareil.touche(nom: string): string?
	if Appareil.mode == "clavier" then
		local t = Config.touches[nom] or Config.touchesLobby[nom]
		return if t then t.Name else string.match(nom, "^case(%d)$")
	elseif Appareil.mode == "manette" then
		local t = Config.manette[nom]
		return if t then Appareil.bouton(t) else nil
	end
	return nil
end

-- La même chose en toutes lettres, pour les consignes du tuto
function Appareil.phrase(nom: string): string
	local t = Appareil.touche(nom)
	if not t then
		return if Appareil.mode == "tactile" then "TOUCHE ICI" else "CLIQUE ICI"
	elseif Appareil.mode == "clavier" then
		return "TOUCHE " .. t
	end
	local croix = string.find(Config.manette[nom].Name, "^DPad") ~= nil
	return (if croix then "FLÈCHE " else "BOUTON ") .. t
end

return Appareil
