--!strict
-- Le sakura vient de tomber : tout s'arrête quelques secondes, et l'équipe peut lui offrir une seconde chance (une seule par partie).
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

export type Chance = { cadre: Frame, payable: () -> boolean }

return function(parent: Instance, menus: any, info: { s: number, par: string? }): Chance
	local vl, vh = menus.vl, menus.vh
	local fin, duree = os.clock() + info.s, info.s
	local f = UI.cadre(parent, 0, 0, vl, vh, Color3.fromHex("#1c0618"), 58)
	f.Name = "Chance"
	f.Active = true
	f.BackgroundTransparency = 1
	Anim.vers(f, 0.4, { BackgroundTransparency = 0.45 })
	local y = math.floor(vh * 0.42)
	local bande = UI.cadre(f, 0, y, vl, 0, C.noir, 1)
	bande.AnchorPoint = Vector2.new(0, 0.5)
	bande.BackgroundTransparency = 0.3
	Anim.vers(bande, 0.35, { Size = UDim2.fromOffset(vl, 132) }, Anim.sortie)
	local arbre = UI.imageC(f, "mini_sakura", vl / 2, y - 44, 3, 2)
	Anim.surgir(arbre, 0.1, 0.5)
	Anim.boucle(arbre, function(t)
		arbre.Rotation = math.sin(t * 7) * 3
		return false
	end)
	Particules.pluie(f, vl, vh, "petale", 10, 2)
	Anim.surgir(UI.texte(f, "LE SAKURA TOMBE !", vl / 2, y - 14, Color3.fromHex("#ff8a8a"), 16, "milieu", 4).cadre, 0.2)
	local sous = UI.texte(f, "", vl / 2, y + 8, C.blanc, 8, "milieu", 4)
	Anim.surgir(sous.cadre, 0.3)
	UI.cadre(f, vl / 2 - 90, y + 24, 180, 7, C.encre, 4)
	local plein = UI.cadre(f, vl / 2 - 89, y + 25, 178, 5, C.rose, 5)

	local L = 210
	local bouton = UI.bouton(f, "SECONDE CHANCE", vl / 2 - L / 2, y + 37, L, if menus.tactile then 27 else 23, function()
		Api.actions.AcheterRobux:emettre("SecondeChance")
	end, { style = "rose", reflet = true, z = 6 })
	local signe = UI.robux(bouton.corps, 0, if menus.tactile then 13 else 11, 12, 8)
	local function payable(): boolean
		return (Etat.v.credits.SecondeChance or 0) > 0 or (Etat.v.robux.SecondeChance or 0) > 0
	end
	local function prix()
		bouton.cadre.Visible = payable()
		local offerte, cout = (Etat.v.credits.SecondeChance or 0) > 0, tostring(Etat.v.robux.SecondeChance or 0)
		signe.Visible = not offerte
		bouton.texte(if offerte then "SECONDE CHANCE GRATUITE" else `SECONDE CHANCE {cout}  `)
		signe.Position = UDim2.fromOffset(L / 2 + (15 + #cout) * 4 + 2, if menus.tactile then 13 else 11)
	end
	for _, cle in { "credits", "robux" } do
		Etat.quand(f, cle, prix)
	end
	prix()
	local function maj(i: { s: number, par: string? })
		fin, duree = os.clock() + i.s, i.s
		sous.poser(if i.par then `{i.par} essaie de le sauver...` else "Il refleurit avec la moitié de sa vie !")
	end
	maj(info)
	Etat.quand(f, "chance", function(i)
		if i then
			maj(i)
		end
	end)
	Anim.boucle(plein, function()
		plein.Size = UDim2.fromOffset(178 * math.clamp((fin - os.clock()) / duree, 0, 1), 5)
		return false
	end)
	UI.foyer = bouton.cadre
	return { cadre = f, payable = payable }
end
