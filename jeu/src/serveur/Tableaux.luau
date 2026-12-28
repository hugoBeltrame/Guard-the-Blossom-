--!strict
-- Remplit les deux tableaux du lobby. Les listes sont des attributs du dossier : celui qui arrive plus tard les reçoit aussi.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Fiche = require(RS.Jeu.Tableaux)
local Classement = require(script.Parent.Classement)
local Memoire = require(script.Parent.Memoire)

local Tableaux = { faux = false } -- faux : un essai dans Studio a mis de fausses listes
local FRAIS = 60 -- secondes entre deux lectures
local dossier: Folder? = nil

function Tableaux.poser(lobby: Instance)
	local d = Instance.new("Folder")
	d.Name = "Tableaux"
	for _, t in Fiche.liste do
		local mur = Instance.new("Part")
		mur.Name, mur.Size, mur.CFrame = "Mur", Vector3.new(18.5, 22, 3.6), t.cadre * CFrame.new(0, 11, 0)
		mur.Anchored, mur.Transparency, mur.CastShadow, mur.CanTouch, mur.CanQuery = true, 1, false, false, false
		mur.Parent = d
	end
	d.Parent = lobby
	dossier = d
	task.spawn(function()
		while dossier == d do
			for _, t in Fiche.liste do
				local liste = if Tableaux.faux then nil else Classement.lire(t.quoi)
				if liste then
					d:SetAttribute(t.quoi, HttpService:JSONEncode(liste))
				elseif not Tableaux.faux and not d:GetAttribute(t.quoi) then
					d:SetAttribute(t.quoi, "rate")
				end
			end
			task.wait(FRAIS)
		end
	end)
	task.spawn(function()
		while dossier == d do
			for _, j in Players:GetPlayers() do
				if Memoire.sur(j) then
					j:SetAttribute("Nuits", Memoire.profil(j).record)
					j:SetAttribute("Temps", Memoire.temps(j) // 60 * 60)
				end
			end
			task.wait(3)
		end
	end)
end

function Tableaux.oublier()
	dossier = nil
end

-- Pour les essais dans Studio : de faux noms, sans toucher aux vraies listes. `n` : combien, 0 pour des tableaux vides
function Tableaux.essai(n: number)
	local NOMS = { "Un_Nom_Tres_Tres_Long", "Sakura_Warrior", "MiniNinja", "FleurDeLune", "xX_Samourai_Xx", "Bob", "PetalePower", "Kitsune2012", "Le_Gardien", "Noob" }
	local d = dossier
	Tableaux.faux = true
	for _, t in Fiche.liste do
		local liste = {}
		for i = 1, n do
			liste[i] = { id = i, nom = string.sub(NOMS[i], 1, 20), n = if t.quoi == "nuits" then 148 // i else math.floor(912345 / i ^ 1.7) }
		end
		if d then
			d:SetAttribute(t.quoi, HttpService:JSONEncode(liste))
		end
	end
end

return Tableaux
