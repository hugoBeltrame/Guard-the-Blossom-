--!strict
-- La vie du grand sakura.
local RS = game:GetService("ReplicatedStorage")
local E = require(RS.Jeu.Equilibrage)
local Reseau = require(RS.Jeu.Reseau)

local Arbre = { pv = E.ARBRE, max = E.ARBRE, mort = nil :: (() -> ())? }
Arbre.RAYON = 9 -- rayon du tronc

local dernier = 1
local function dire()
	local v = Arbre.pv / Arbre.max
	-- on prévient tous les demi-pour-cent : chaque message secoue l'écran
	if math.abs(v - dernier) >= 0.005 or v == 0 or v == 1 then
		dernier = v
		workspace:SetAttribute("Vie", v)
		Reseau.tous("Etat", "vie", v)
	end
end

function Arbre.blesser(n: number)
	if Arbre.pv <= 0 then
		return
	end
	Arbre.pv = math.max(0, Arbre.pv - n)
	dire()
	if Arbre.pv <= 0 and Arbre.mort then
		Arbre.mort()
	end
end

function Arbre.soigner(n: number)
	if Arbre.pv > 0 then
		Arbre.pv = math.min(Arbre.max, Arbre.pv + n)
		dire()
	end
end

-- La seconde chance : il repart avec cette part de sa vie
function Arbre.ranimer(k: number)
	Arbre.pv = Arbre.max * k
	dire()
end

function Arbre.neuf()
	Arbre.pv = Arbre.max
	dire()
end

return Arbre
