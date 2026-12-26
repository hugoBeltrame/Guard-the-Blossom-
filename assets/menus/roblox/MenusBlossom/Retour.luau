--!strict
-- On est tombé : l'écran rougit, et un grand chiffre compte les secondes avant le retour.
local M = script.Parent
local Anim = require(M.Anim)
local Dessins = require(M.Dessins)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

export type Retour = { cadre: Frame, regler: (number) -> (), aider: (string?, number) -> () }

return function(parent: Instance, vl: number, vh: number, secondes: number): Retour
	local fin = os.clock() + secondes
	local f = UI.cadre(parent, 0, 0, vl, vh, Color3.fromHex("#2a0612"), 55)
	f.Name = "Retour"
	f.BackgroundTransparency = 1
	Anim.vers(f, 0.5, { BackgroundTransparency = 0.75 })
	-- en haut de l'écran : l'animation du personnage reste visible dessous
	local y = math.floor(vh * 0.27)
	local bande = UI.cadre(f, 0, y, vl, 0, C.noir, 1)
	bande.AnchorPoint = Vector2.new(0, 0.5)
	bande.BackgroundTransparency = 0.35
	Anim.vers(bande, 0.35, { Size = UDim2.fromOffset(vl, 82) }, Anim.sortie, 0.4)
	local titre = UI.texte(f, "TU ES TOMBÉ", vl / 2, y - 34, Color3.fromHex("#ff8a8a"), 16, "milieu", 3)
	Anim.surgir(titre.cadre, 0.5)
	local sous = UI.texte(f, "Retour dans", vl / 2, y - 12, C.blanc, 8, "milieu", 3)
	Anim.surgir(sous.cadre, 0.6)
	local jauge = UI.cadre(f, vl / 2 - 60, y + 46, 120, 8, C.encre, 4)
	local plein = UI.cadre(jauge, 1, 1, 0, 6, C.or_, 2)
	jauge.Visible = false
	local vu = -1
	local chiffre: ImageLabel? = nil
	Anim.boucle(f, function(t)
		local n = math.max(1, math.ceil(fin - os.clock()))
		if n ~= vu and t > 0.5 then
			vu = n
			if chiffre then
				chiffre:Destroy()
			end
			local rang = UI.cadre(f, vl / 2, y + 20, 0, 0, nil, 4)
			local mot = tostring(n)
			local total = 0
			for c in string.gmatch(mot, ".") do
				local l, h = Dessins.taille("titre_" .. c)
				total += l * 32 / h
			end
			local x = -total / 2
			for c in string.gmatch(mot, ".") do
				local l, h = Dessins.taille("titre_" .. c)
				local im = UI.imageC(rang, "titre_" .. c, x + l * 16 / h, 0, 1, 32 / h)
				Anim.surgir(im, 0, 0.25)
				x += l * 32 / h
			end
			Particules.eclat(f, vl / 2, y + 20, 10, "petale", 40)
			chiffre = rang :: any
		end
		return false
	end)
	return {
		cadre = f,
		regler = function(s: number)
			fin = os.clock() + s
		end,
		aider = function(par: string?, k: number)
			jauge.Visible = par ~= nil or k > 0
			plein.Size = UDim2.fromOffset(math.floor(118 * k), 6)
			sous.poser(if par then par .. " te relève !" else "Retour dans")
			sous.couleur(if par then C.or_ else C.blanc)
		end,
	}
end
