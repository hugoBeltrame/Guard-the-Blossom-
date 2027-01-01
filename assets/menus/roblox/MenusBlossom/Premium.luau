--!strict
-- La page des articles en Robux : VIP, pack de départ, pièces... Rien n'y rend plus fort.
local M = script.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
local Api = require(M.Api)
local Offres = require(M.Offres)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C
local hex = Color3.fromHex

-- L'image de chaque article, en vrai modèle quand il y en a un
local function image(ou: Frame, page: Frame, id: string, l: number, h: number)
	local function objet(quoi: string, x: number, large: number)
		Vignette.modele(UI.cadre(ou, x, 0, large, h, nil, 5), page, Skins.objet(quoi) :: Skins.Objet, { zoom = 1.15 })
	end
	if id == "VIP" then
		objet("skin_Royal_EpeePetale", 0, l / 2)
		objet("skin_Royal_MasseTronc", l / 2, l / 2)
	elseif id == "PackDepart" then
		objet(Offres.PACK.objets[1], 0, l / 2)
		objet(Offres.PACK.objets[2], l / 2, l / 2)
	elseif id == "Compagnon2" then
		objet("comp_Lapin", 0, l / 2)
		objet("comp_Renard", l / 2, l / 2)
	elseif id == "Boost" or id == "PiecesDouble" then
		UI.piece(ou, l / 2 - 14, h / 2 - 2, 6)
		UI.piece(ou, l / 2 - 24, h / 2 + 3, 7)
		UI.texte(ou, "x2", l / 2 + 14, h / 2 - 8, C.or_, 16, "milieu", 7)
	else
		local n = if id == "Pieces4000" then 9 elseif id == "Pieces1500" then 5 else 2
		for k = 1, n do
			-- un tas : des rangées de plus en plus courtes
			local rang = if k <= 4 then 0 elseif k <= 7 then 1 else 2
			local place = if rang == 0 then k - 1 elseif rang == 1 then k - 5 else k - 8
			local dans = math.min(if rang == 0 then 4 elseif rang == 1 then 3 else 2, n - (if rang == 0 then 0 elseif rang == 1 then 4 else 7))
			UI.piece(ou, l / 2 + (place - (dans - 1) / 2) * 13, h - 11 - rang * 9, 5 + k)
		end
	end
end

-- Remplit la page. Renvoie de quoi la mettre à jour.
return function(page: Frame, menus: any): () -> ()
	page:ClearAllChildren()
	local majs: { () -> () } = {}
	local L, H = 97, 80
	for i, a in Offres.articles do
		local carte = UI.cadre(page, (i - 1) % 4 * (L + 4), (i - 1) // 4 * (H + 4), L, H, nil, 2)
		local _, bord = UI.bloc(carte, 0, 0, L, H, hex(a.couleur), 1)
		local fen = UI.cadre(carte, 2, 2, L - 4, H - 4, hex("#1c1440"), 2)
		fen.ClipsDescendants = true
		local fond = hex(a.couleur)
		UI.cadre(fen, 0, 0, L - 4, 35, fond:Lerp(hex("#1c1440"), 0.72), 1)
		UI.cadre(fen, 0, 18, L - 4, 17, fond:Lerp(hex("#1c1440"), 0.55), 1)
		UI.imageC(fen, "halo", (L - 4) / 2, 18, 2, 0.9)
		local vue = UI.cadre(fen, 2, 1, L - 8, 33, nil, 4)
		Anim.apres(vue, 0.04 * i, function()
			image(vue, page, a.id, L - 8, 33)
		end)
		UI.texte(carte, a.nom, L / 2, 34, C.or_, UI.tient(a.nom, L - 4), "milieu", 6)
		for k = 1, 2 do
			if a.lignes[k] then
				UI.texte(carte, a.lignes[k], L / 2, 34 + k * 8, C.blanc, UI.tient(a.lignes[k], L - 4), "milieu", 6)
			end
		end
		local h = if menus.tactile then 17 else 15
		local b = UI.bouton(carte, "0", 6, H - h - 5, L - 12, h, function()
			Api.actions.AcheterRobux:emettre(a.id)
		end, { style = "vert", z = 7, reflet = i <= 2 })
		local signe = UI.robux(b.corps, 0, h / 2, 11, 8)
		if i == 1 then
			UI.foyer = b.cadre
		end
		local avant: boolean? = nil
		table.insert(majs, function()
			local prix = Etat.v.robux[a.id] or 0
			local reste = Etat.v.credits[a.id] or 0
			local aSoi = a.unique == true and reste > 0
			b.actif(not aSoi and prix > 0)
			signe.Visible = not aSoi and prix > 0
			b.texte(if aSoi then "À TOI !" elseif prix > 0 then tostring(prix) .. "  " else "BIENTÔT")
			signe.Position = UDim2.fromOffset((L - 12) / 2 + #tostring(prix) * 4 + 2, h / 2)
			bord(if aSoi then C.vert else hex(a.couleur))
			if avant == false and aSoi then
				Anim.pulser(carte, 0.2)
				Particules.eclat(page, carte.Position.X.Offset + L / 2, carte.Position.Y.Offset + H / 2, 34, "petale", 90)
			end
			avant = aSoi
		end)
		if a.id == "Boost" then
			local minutes = UI.texte(fen, "", L - 8, 3, C.blanc, 6, "droite", 9)
			table.insert(majs, function()
				local s = Etat.v.credits.Boost or 0
				minutes.poser(if s > 0 then `RESTE {math.ceil(s / 60)} MIN` else "")
			end)
		end
		Anim.surgir(carte, 0.03 * i)
	end
	local function actualiser()
		for _, f in majs do
			f()
		end
	end
	actualiser()
	return actualiser
end
