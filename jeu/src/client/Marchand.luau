--!strict
-- Dessine le marchand de passage : il arrive à pied, salue, attend toute la journée et s'en va à la tombée de la nuit.
local RS = game:GetService("ReplicatedStorage")
local Grille = require(RS.Jeu.Grille)
local Reseau = require(RS.Jeu.Reseau)
local Modeles = require(script.Parent.Modeles)
local Sons = require(script.Parent.Sons)

local Marchand = { pos = nil :: Vector3? } -- pos : où il attend ; nil quand il n'est pas là
local dossier = Instance.new("Folder")
dossier.Name = "Marchand"
dossier.Parent = workspace

local TRAJET = 5 -- secondes de marche
local PAS = 14 -- longueur du trajet
local vue: Modeles.Vue? = nil
local place = CFrame.identity
local t, part = 0, false

-- Arrive avec `pos`, s'en va avec nil
function Marchand.montrer(pos: Vector3?)
	if pos and not Marchand.pos then
		if vue then
			vue:detruire()
		end
		local y = Grille.sol(pos.X, pos.Z) or pos.Y
		-- tourné vers l'endroit où les joueurs arrivent
		local face = Vector3.new(0, y, pos.Z + 8)
		place = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), face)
		vue = Modeles.creer("Marchand", dossier);
		(vue :: Modeles.Vue):jouer("Marche")
		t, part = 0, false
	elseif not pos and Marchand.pos then
		t, part = 0, true
		if vue then
			vue:jouer("Marche")
		end
	end
	Marchand.pos = pos
end

Reseau.quand("Vente", function()
	if vue and not part then
		vue:jouer("Vente", 1, "Repos")
		Sons.jouer("vente", place.Position)
	end
end)

function Marchand.avancer(dt: number)
	local v = vue
	if not v then
		return
	end
	local avant = t
	t += dt
	local k = math.min(1, t / TRAJET)
	-- il vient de derrière sa place, et repart par là
	local recul = PAS * (if part then k else 1 - k)
	local cf = place * CFrame.new(0, 0, recul)
	if part then
		cf *= CFrame.Angles(0, math.pi, 0)
	end
	if recul > 0 then
		local p = cf.Position
		cf += Vector3.new(0, (Grille.sol(p.X, p.Z) or p.Y) - p.Y, 0)
	end
	v:placer(cf)
	v:avancer(dt)
	if t >= TRAJET and avant < TRAJET then
		if part then
			v:detruire()
			vue = nil
		else
			v:jouer("Salut", 1, "Repos")
		end
	end
end

return Marchand
