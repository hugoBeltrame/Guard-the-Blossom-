--!strict
-- On est tombé : l'écran rougit, un grand chiffre compte les secondes avant le retour,
-- et un bouton en bas permet de revenir tout de suite pour quelques Robux.
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Dessins = require(M.Dessins)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

export type Retour = { cadre: Frame, regler: (number) -> (), aider: (string?, number) -> (), payable: () -> boolean }

return function(parent: Instance, menus: any, secondes: number): Retour
	local vl, vh = menus.vl, menus.vh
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

	------------------------------------------------------------ le bouton de respawn, au-dessus de la barre rapide
	local gros = menus.tactile
	local lb, hb = if gros then 150 else 132, if gros then 26 else 20
	local pied = UI.cadre(f, vl / 2, vh + 40, lb, hb, nil, 6)
	pied.AnchorPoint = Vector2.new(0.5, 1)
	local bouton = UI.bouton(pied, "RESPAWN", 0, 0, lb, hb, function()
		Api.actions.AcheterRobux:emettre("Respawn")
	end, { style = "vert", reflet = true })
	local signe = UI.robux(bouton.corps, 0, hb / 2, 12, 8)
	local function payable(): boolean
		-- jamais pendant le tuto
		return Etat.v.tuto == nil and ((Etat.v.credits.Respawn or 0) > 0 or (Etat.v.robux.Respawn or 0) > 0)
	end
	local function prix()
		pied.Visible = payable()
		local gratuits, cout = Etat.v.credits.Respawn or 0, tostring(Etat.v.robux.Respawn or 0)
		signe.Visible = gratuits == 0
		bouton.texte(if gratuits > 0 then `RESPAWN OFFERT ({gratuits})` else `RESPAWN {cout}  `)
		signe.Position = UDim2.fromOffset(lb / 2 + (8 + #cout) * 4 + 2, hb / 2)
	end
	for _, cle in { "credits", "robux", "tuto" } do
		Etat.quand(f, cle, prix)
	end
	prix()
	-- il monte après la chute
	Anim.vers(pied, 0.5, { Position = UDim2.fromOffset(vl / 2, vh - menus.marges.b - 54) }, Anim.elan, 0.9)
	UI.foyer = bouton.cadre
	return {
		cadre = f,
		payable = payable,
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
