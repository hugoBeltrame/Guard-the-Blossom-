--!strict
-- On est tombé : l'écran rougit, et un grand chiffre compte les secondes avant le retour.
local M = script.Parent
local Anim = require(M.Anim)
local Dessins = require(M.Dessins)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Instance, vl: number, vh: number, secondes: number): Frame
	local f = UI.cadre(parent, 0, 0, vl, vh, Color3.fromHex("#2a0612"), 55)
	f.Name = "Retour"
	f.BackgroundTransparency = 1
	Anim.vers(f, 0.5, { BackgroundTransparency = 0.6 })
	local bande = UI.cadre(f, 0, vh * 0.42, vl, 0, C.noir, 1)
	bande.AnchorPoint = Vector2.new(0, 0.5)
	bande.BackgroundTransparency = 0.35
	Anim.vers(bande, 0.35, { Size = UDim2.fromOffset(vl, 88) }, Anim.sortie, 0.4)
	local titre = UI.texte(f, "TU ES TOMBÉ", vl / 2, vh * 0.42 - 36, Color3.fromHex("#ff8a8a"), 16, "milieu", 3)
	Anim.surgir(titre.cadre, 0.5)
	local sous = UI.texte(f, "Retour dans", vl / 2, vh * 0.42 - 13, C.blanc, 8, "milieu", 3)
	Anim.surgir(sous.cadre, 0.6)
	local vu = -1
	local chiffre: ImageLabel? = nil
	Anim.boucle(f, function(t)
		local n = math.max(1, math.ceil(secondes - t))
		if n ~= vu and t > 0.5 then
			vu = n
			if chiffre then
				chiffre:Destroy()
			end
			local nom = "titre_" .. n % 10
			local _, h = Dessins.taille(nom)
			local im = UI.imageC(f, nom, vl / 2, vh * 0.42 + 21, 4, 32 / h)
			Anim.surgir(im, 0, 0.25)
			Particules.eclat(f, vl / 2, vh * 0.42 + 21, 10, "petale", 40)
			chiffre = im
		end
		return false
	end)
	return f
end
