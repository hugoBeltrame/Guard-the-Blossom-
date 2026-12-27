--!strict
-- La page des box de la boutique : une box en 3D par carte, ses chances exactes, et son prix.
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Skins = require(M.Skins)
local UI = require(M.UI)
local C = UI.C
local hex = Color3.fromHex

-- Tout ce que la box peut donner, avant de l'acheter : chaque chance est écrite, leur somme fait 100 %
local function details(page: Frame, menus: any, box: Skins.Box, retour: () -> ())
	page:ClearAllChildren()
	local f = UI.cadre(page, 0, 0, 400, 164, nil, 2)
	UI.encart(f, 0, 0, 400, 164, 1)
	UI.texte(f, box.nom, 200, 7, C.or_, 8, "milieu", 6)
	for i, t in { { "SKIN", 24, "gauche" }, { "CHANCE", 190, "droite" }, { "PAR ARME", 276, "droite" }, { "SI TU L'AS DÉJÀ", 388, "droite" } } :: { { any } } do
		UI.texte(f, t[1], t[2], 21, C.mauve, 6, t[3], 6)
	end
	for i, c in box.chances do
		local t = Skins.theme[c[1]]
		local rang = Skins.rangs[t.rang]
		local y = 18 + i * 13
		UI.bloc(f, 10, y, 8, 8, hex(rang.couleur), 6)
		UI.texte(f, t.nom, 24, y, hex(rang.couleur), 8, "gauche", 6)
		UI.texte(f, c[2] .. " %", 190, y, C.blanc, 8, "droite", 6)
		UI.texte(f, Skins.pourcent(c[2] / #Skins.armes), 276, y + 1, C.blanc, 6, "droite", 6)
		UI.texte(f, `+{rang.double} pièces`, 388, y + 1, C.or_, 6, "droite", 6)
	end
	local noms = {}
	for i, a in Skins.armes do
		noms[i] = a.nom
	end
	local y = 112
	for _, l in UI.couper("L'arme est tirée au hasard, chacune a la même chance : " .. table.concat(noms, ", ") .. ".", 384, 6) do
		UI.texte(f, l, 200, y, C.rosePale, 6, "milieu", 6)
		y += 8
	end
	UI.foyer = UI.bouton(f, "RETOUR", 150, 142, 100, if menus.tactile then 17 else 15, retour, { style = "violet", z = 6, petales = false }).cadre
end

-- Remplit la page. Renvoie de quoi la mettre à jour.
local function boites(page: Frame, menus: any): () -> ()
	page:ClearAllChildren()
	local cartes: { () -> () } = {}
	local liste = {}
	for _, b in Skins.box do
		-- une box payante interdite dans ce pays n'est pas montrée
		if b.prix or Etat.v.robux[b.robux :: string] then
			table.insert(liste, b)
		end
	end
	local x0 = (400 - #liste * 101 + 4) / 2
	for i, b in liste do
		local rang = 1
		for _, c in b.chances do
			rang = math.max(rang, Skins.theme[c[1]].rang)
		end
		local carte = UI.cadre(page, x0 + (i - 1) * 101, 0, 97, 160, nil, 2)
		UI.encart(carte, 0, 0, 97, 160, 1)
		UI.cadre(carte, 2, 2, 93, 76, hex(if b.prix then "#2d1e55" else "#4a2470"), 5)
		local vue = UI.cadre(carte, 2, 2, 93, 76, nil, 6)
		Api.modele3d(vue, b.id, { anim = "Repos" })
		UI.texte(carte, string.sub(b.nom, 5), 48, 83, C.blanc, 8, "milieu", 6)
		UI.texte(carte, b.texte, 48, 94, hex(Skins.rangs[rang].couleur), 6, "milieu", 6)
		local h = if menus.tactile then 18 else 15
		UI.bouton(carte, "DÉTAILS", 7, 121 - h, 83, h, function()
			details(page, menus, b, function()
				boites(page, menus)
			end)
		end, { style = "violet", z = 6, petales = false })
		local acheter = UI.bouton(carte, "0", 7, 127, 83, 24, function()
			if b.prix then
				Api.actions.OuvrirBox:emettre(b.id)
			else
				Api.actions.AcheterRobux:emettre(b.robux)
			end
		end, { style = if b.prix then "rose" else "or_", z = 6 })
		if b.prix then
			UI.piece(acheter.corps, 20, 12, 8)
			acheter.texte(tostring(b.prix))
			table.insert(cartes, function()
				acheter.actif(Etat.v.pieces >= (b.prix :: number))
			end)
		else
			local prix = Etat.v.robux[b.robux :: string]
			acheter.actif(prix > 0)
			acheter.texte(if prix > 0 then tostring(prix) else "BIENTÔT")
			if prix > 0 then
				UI.robux(acheter.corps, 41 + #tostring(prix) * 4 + 9, 12, 11, 8)
			end
		end
		if i == 1 then
			UI.foyer = acheter.cadre
		end
		Anim.surgir(carte, 0.05 * i)
	end
	local function actualiser()
		for _, f in cartes do
			f()
		end
	end
	actualiser()
	return actualiser
end

return boites
