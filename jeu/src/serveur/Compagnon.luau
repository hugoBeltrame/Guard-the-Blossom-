--!strict
-- Les compagnons côté serveur : ils vont chercher le butin un peu trop loin et griffent les insectes tout proches.
-- Chaque joueur dessine les animaux lui-même (client/Compagnons).
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Reseau = require(RS.Jeu.Reseau)
local Insectes = require(script.Parent.Insectes)
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Compagnon = {}
Compagnon.PORTEE = 16 -- il attaque ce qui s'approche à cette distance du joueur
local TRAJET = 0.5 -- le temps d'aller jusqu'au butin

type Etat = { butin: number, coup: number } -- prochains instants où il peut agir
local etats: { [string]: { [Player]: Etat } } = { compagnon = setmetatable({}, { __mode = "k" }) :: any, compagnon2 = setmetatable({}, { __mode = "k" }) :: any }

-- Un joueur peut en avoir deux (`place` : compagnon ou compagnon2)
local function agir(place: string, j: Player, pos: Vector3, loin: BasePart?, distance: number, prendre: (Player, BasePart) -> ())
	local s = S.porte(j, place)
	local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
	if not s or not h or h.Health <= 0 then
		return
	end
	local t = os.clock()
	local e = etats[place][j]
	if not e then
		e = { butin = 0, coup = 0 }
		etats[place][j] = e
	end
	if loin and not loin:GetAttribute("Pris") and distance < s.flair and t >= e.butin then
		e.butin = t + 1
		loin:SetAttribute("Pris", true) -- un seul compagnon par butin
		Reseau.effet("Compagnon", j, "ramasse", loin.Position, place)
		task.delay(TRAJET, function()
			if loin.Parent and j.Parent then
				prendre(j, loin)
			end
		end)
		return
	end
	if t >= e.coup then
		local v = Insectes.proche(pos, Compagnon.PORTEE)
		if v then
			e.coup = t + s.pause
			Reseau.effet("Compagnon", j, "attaque", v.pos, place)
			task.delay(0.4, Insectes.blesser, v, s.griffe, nil, nil, { de = pos, objet = "DagueDard" })
		end
	end
end

-- `loin` : le butin le plus proche hors de portée du joueur, à `distance` ; `prendre` le met dans son sac
function Compagnon.tic(j: Player, pos: Vector3, loin: BasePart?, distance: number, prendre: (Player, BasePart) -> ())
	for place in etats do
		agir(place, j, pos, loin, distance, prendre)
	end
end

return Compagnon
