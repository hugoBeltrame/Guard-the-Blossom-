--!strict
-- Le tuto à l'écran : une consigne très courte, et tout devient gris sauf l'endroit où il faut cliquer.
local GuiService = game:GetService("GuiService")
local M = script.Parent
local Anim = require(M.Anim)
local Appareil = require(M.Appareil)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C
local v = Etat.v

-- Chaque guide renvoie l'endroit à éclairer (voir UI.repere) et le petit mot à côté.
-- Les panneaux que le joueur ouvre pour lui : on le laisse tranquille
local LIBRES = { pause = true, reglages = true, carnet = true, boutique = true }


local function fermer(): (string?, string?)
	return if Api.calque() == "construction" then "quitterConstruction" else "fermer", "FERME"
end

local function lieu(nom: string): (string?, string?)
	if Api.calque() then
		return fermer()
	end
	if v.lieu == nom then
		return "lieu", nil
	end
	return nil, nil
end

-- La consigne sur le monde, selon ce qu'on a en main
local function dehors(souris: string, doigt: string): string
	if Appareil.mode == "manette" then
		return Appareil.phrase("frapper")
	end
	return if Appareil.mode == "tactile" then doigt else souris
end
local function traduire(s: string?): string
	if s == "@frapper" then
		return if Appareil.mode == "tactile" then "GARDE LE BOUTON APPUYÉ"
			elseif Appareil.mode == "manette" then `GARDE {Appareil.touche("frapper")} APPUYÉ`
			else "GARDE LE CLIC APPUYÉ"
	end
	return s or ""
end

local GUIDES = {
	-- prendre un outil dans la barre du bas
	outil = function(id: string): (string?, string?)
		if Api.calque() then
			return fermer()
		end
		local i = table.find(v.barre, id)
		if i and v.choix ~= i then
			return "case" .. i, nil
		end
		return nil, nil
	end,
	fabriquer = function(id: string, famille: string): (string?, string?)
		if Api.calque() ~= "atelier" then
			return lieu("atelier")
		end
		if v.atelier.famille ~= famille then
			return "famille_" .. famille, nil
		elseif v.atelier.recette ~= id then
			return "recette_" .. id, nil
		end
		for m, n in Donnees.recettes[id].cout do
			if Etat.dispo(m) < n then
				return nil, nil -- il manque quelque chose : on ne bloque pas l'écran
			end
		end
		return "fabriquer", nil
	end,
	trou = function(): (string?, string?)
		if Api.calque() ~= "trou" then
			return lieu("trou")
		end
		return "tout", nil
	end,
	construire = function(id: string, famille: string): (string?, string?)
		local ouvert = Api.calque()
		if ouvert ~= "construction" then
			if ouvert then
				return fermer()
			end
			return "construction", nil
		elseif v.familleConstruire ~= famille then
			return "construire_" .. famille, nil
		elseif v.piece ~= id or v.outil == "ameliorer" then
			return "piece_" .. id, nil
		end
		return nil, dehors("CLIQUE SUR LE SOL", "TOUCHE LE SOL")
	end,
	ameliorer = function(): (string?, string?)
		local ouvert = Api.calque()
		if ouvert ~= "construction" then
			if ouvert then
				return fermer()
			end
			return "construction", nil
		elseif v.outil ~= "ameliorer" then
			return "ameliorer", nil
		end
		return nil, dehors("CLIQUE SUR TON MUR", "TOUCHE TON MUR")
	end,
	nuit = function(): (string?, string?)
		if Api.calque() then
			return fermer()
		end
		return "nuit", nil
	end,
} :: { [string]: any }

return function(parent: Instance, menus: any)
	local vl, vh = menus.vl, menus.vh
	local cadre = UI.cadre(parent, 0, 0, vl, vh, nil, 50)
	cadre.Name = "Guidage"

	-- quatre volets gris autour du trou de lumière ; ils arrêtent les clics
	local volets: { Frame } = {}
	for i = 1, 4 do
		volets[i] = UI.cadre(cadre, 0, 0, 0, 0, C.noir, 1)
		volets[i].BackgroundTransparency = 0.3
		volets[i].Active = true
	end
	local bords: { Frame } = {}
	for i = 1, 4 do
		bords[i] = UI.cadre(cadre, 0, 0, 0, 0, C.or_, 3)
	end
	-- une flèche en gros pixels, et son petit mot
	local fleche = UI.cadre(cadre, 0, 0, 20, 14, nil, 5)
	fleche.AnchorPoint = Vector2.new(0.5, 0.5)
	for i = 0, 4 do
		UI.cadre(fleche, i * 2, i * 2 + 2, 20 - i * 4, 3, C.encre, 1)
		UI.cadre(fleche, i * 2 + 1, i * 2 + 2, 18 - i * 4, 2, C.or_, 2)
	end
	local bulle = UI.cadre(cadre, 0, 0, 0, 14, C.encre, 6)
	bulle.AnchorPoint = Vector2.new(0.5, 0)
	bulle.BackgroundTransparency = 0.15
	local mot = UI.texte(cadre, "", 0, 0, C.or_, 8, "milieu", 7)
	local function dire(s: string, x: number, y: number)
		mot.poser(s)
		mot.cadre.Position = UDim2.fromOffset(x, y)
		bulle.Position, bulle.Size = UDim2.fromOffset(x, y - 3), UDim2.fromOffset((utf8.len(s) or 0) * 8 + 10, 14)
		bulle.Visible = s ~= ""
	end
	-- on montre la touche ou le bouton plutôt que la souris
	local function touche(ou: string): string
		if Appareil.mode == "manette" then
			if string.find(ou, "^case") or string.find(ou, "^piece_") then
				return Appareil.phrase("suivant")
			elseif string.find(ou, "^construire_") then
				return Appareil.phrase("familleSuivante")
			elseif ou == "fermer" or ou == "quitterConstruction" then
				return Appareil.phrase("fermer")
			elseif not Appareil.touche(ou) then
				return Appareil.phrase("valider")
			end
		end
		return Appareil.phrase(ou)
	end

	-- la consigne
	local L, H = 196, 40
	-- au doigt, à droite de la ligne de boutons
	local doigt = menus.tactile
	local px = if doigt then math.max(vl / 2, menus.marges.g + 166 + L / 2) else vl / 2
	local py = if doigt then 78 else 74
	local panneau = UI.cadre(cadre, px, py, L, H, nil, 7)
	panneau.AnchorPoint = Vector2.new(0.5, 0)
	local fond = UI.cadre(panneau, 0, 0, L, H, nil, 1)
	UI.bouton(panneau, "PASSER", if doigt then L - 58 else L + 5, if doigt then H + 3 else 12, if doigt then 58 else 50, if doigt then 19 else 13, function()
		Api.actions.PasserTuto:emettre()
	end, { style = "violet", taille = 6, z = 7, petales = false })
	local compte: UI.Texte?, jauge: Frame?
	local etape = -1

	local function dessiner()
		local e = v.tuto
		if not e then
			etape = -1
			return
		end
		if e.n ~= etape then
			etape = e.n
			fond:ClearAllChildren()
			compte, jauge = nil, nil
			UI.encart(fond, 0, 0, L, H, 1)
			if e.icone then
				UI.objet(fond, e.icone, 21, 20, 28, 6)
			end
			UI.texte(fond, e.titre, 40, 7, C.or_, if (utf8.len(e.titre) or 0) > 18 then 6 else 8, "gauche", 6)
			if e.compte then
				UI.cadre(fond, 40, 22, 104, 8, C.encre, 5)
				jauge = UI.cadre(fond, 41, 23, 0, 6, C.vert, 6)
				compte = UI.texte(fond, "", L - 8, 22, C.blanc, 8, "droite", 6)
			elseif e.texte then
				UI.texte(fond, traduire(e.texte), 40, 23, C.blanc, 6, "gauche", 6)
			end
			Anim.pulser(panneau, 0.25)
		end
		if e.compte and compte and jauge then
			compte.poser(e.compte)
			local fait, total = string.match(e.compte, "(%d+)/(%d+)")
			Anim.vers(jauge, 0.25, { Size = UDim2.fromOffset(math.floor(102 * math.min(1, tonumber(fait) :: number / tonumber(total) :: number)), 6) })
		end
	end
	Etat.quand(cadre, "tuto", dessiner)
	dessiner()

	local function poser(f: Frame, x: number, y: number, l: number, h: number)
		f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(math.max(0, l), math.max(0, h))
	end

	Anim.boucle(cadre, function(t)
		local e = v.tuto
		local ouvert = Api.calque()
		cadre.Visible = e ~= nil and Api.base() == "jeu" and not menus.passage()
		if not e or not cadre.Visible then
			return false
		end
		-- un grand panneau est ouvert : la lumière suffit
		panneau.Visible = ouvert == nil or ouvert == "construction"
		-- sous le bouton NUIT quand c'est lui qu'on éclaire
		panneau.Position = UDim2.fromOffset(px, if e.nuit and ouvert == nil and not doigt then 112 else py)
		local ou: string?, dit: string? = nil, nil
		if e.guide and not (ouvert and LIBRES[ouvert]) then
			ou, dit = GUIDES[e.guide[1]](e.guide[2], e.guide[3])
		end
		local but = if ou then UI.reperes[ou] else nil
		local vu = but ~= nil and but:IsDescendantOf(game) and but.AbsoluteSize.X > 1
		-- à la manette, le choix va tout seul au bon endroit du panneau
		if vu and but and ouvert and ouvert ~= "construction" and Appareil.mode == "manette" and GuiService.SelectedObject ~= but then
			GuiService.SelectedObject = but
		end
		for _, f in volets do
			f.Visible = vu
		end
		for _, f in bords do
			f.Visible = vu
		end
		fleche.Visible = vu
		if vu and but then
			local gx, gy = menus.position(Vector3.new(but.AbsolutePosition.X, but.AbsolutePosition.Y, 0))
			local dx, dy = menus.position(Vector3.new(but.AbsolutePosition.X + but.AbsoluteSize.X, but.AbsolutePosition.Y + but.AbsoluteSize.Y, 0))
			local m = 4 + math.sin(t * 6)
			local x, y = math.floor(gx - m), math.floor(gy - m)
			local x2, y2 = math.ceil(dx + m), math.ceil(dy + m)
			poser(volets[1], 0, 0, vl, y)
			poser(volets[2], 0, y2, vl, vh - y2)
			poser(volets[3], 0, y, x, y2 - y)
			poser(volets[4], x2, y, vl - x2, y2 - y)
			poser(bords[1], x, y, x2 - x, 2)
			poser(bords[2], x, y2 - 2, x2 - x, 2)
			poser(bords[3], x, y, 2, y2 - y)
			poser(bords[4], x2 - 2, y, 2, y2 - y)
			local saut = 3 * math.abs(math.sin(t * 5))
			local cx = (x + x2) / 2
			local dessus = y > 46
			fleche.Rotation = if dessus then 0 else 180
			fleche.Position = UDim2.fromOffset(cx, if dessus then y - 11 - saut else y2 + 11 + saut)
			dire((if Appareil.mode == "manette" then nil else dit) or touche(ou :: string), math.clamp(cx, 60, vl - 60), if dessus then y - 32 - saut else y2 + 23 + saut)
		else
			dire(dit or (if ouvert == nil and e.compte then traduire(e.texte) else ""), if doigt then px else vl / 2, (if doigt then 147 else 122) + 2 * math.sin(t * 5))
		end
		return false
	end)
	return cadre
end
