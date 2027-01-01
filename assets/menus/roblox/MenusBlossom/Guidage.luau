--!strict
-- Le tuto à l'écran : une consigne très courte, et l'écran s'assombrit un peu autour de l'endroit où il faut cliquer.
-- Rien n'est jamais bloqué : on peut cliquer ailleurs, et PASSER saute l'étape.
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
local LIBRES = { pause = true, reglages = true, carnet = true, boutique = true, temps = true }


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
		elseif v.piece ~= id or v.outil ~= "poser" then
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

	-- quatre volets gris autour du trou de lumière ; les clics passent à travers
	local volets: { Frame } = {}
	for i = 1, 4 do
		volets[i] = UI.cadre(cadre, 0, 0, 0, 0, C.noir, 1)
		volets[i].BackgroundTransparency = 0.5
		volets[i].Active = false
	end
	local bords: { Frame } = {}
	for i = 1, 4 do
		bords[i] = UI.cadre(cadre, 0, 0, 0, 0, C.or_, 3)
	end
	-- une flèche en gros pixels, et son petit mot
	local fleche = UI.cadre(cadre, 0, 0, 20, 14, nil, 15)
	fleche.AnchorPoint = Vector2.new(0.5, 0.5)
	for i = 0, 4 do
		UI.cadre(fleche, i * 2, i * 2 + 2, 20 - i * 4, 3, C.encre, 1)
		UI.cadre(fleche, i * 2 + 1, i * 2 + 2, 18 - i * 4, 2, C.or_, 2)
	end
	local bulle = UI.cadre(cadre, 0, 0, 0, 14, C.encre, 16)
	bulle.AnchorPoint = Vector2.new(0.5, 0)
	bulle.BackgroundTransparency = 0.15
	local mot = UI.texte(cadre, "", 0, 0, C.or_, 8, "milieu", 17)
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

	-- la consigne : un petit panneau à droite, sous les ressources, pour ne pas cacher le jeu
	local L, H = if menus.tactile then 200 else 176, 30
	local panneau = UI.cadre(cadre, vl - menus.marges.d - L - 5, 0, L, H, nil, 7)
	local fond = UI.cadre(panneau, 0, 0, L, H, nil, 1)
	local compte: UI.Texte?, jauge: Frame?, aide: UI.Texte?
	local etape = -1
	local lp, hp = if menus.tactile then 70 else 58, if menus.tactile then 20 else 14
	UI.bouton(panneau, "PASSER", if menus.tactile then 0 else L - lp, H + 3, lp, hp, function()
		local e = v.tuto
		if e then
			Api.actions.PasserEtape:emettre(e.n)
		end
	end, { style = "violet", taille = 6, z = 8, petales = false }).cadre.Selectable = false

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
				UI.objet(fond, e.icone, 15, 14, 20, 6)
			end
			UI.texte(fond, e.titre, 28, 6, C.or_, 6, "gauche", 6)
			aide = UI.texte(fond, traduire(e.texte), 28, 16, C.blanc, 6, "gauche", 6)
			if e.compte then
				UI.cadre(fond, 3, 25, L - 6, 2, C.encre, 5)
				jauge = UI.cadre(fond, 3, 25, 0, 2, C.vert, 6)
				compte = UI.texte(fond, "", L - 6, 6, C.blanc, 6, "droite", 6)
			end
			Anim.pulser(panneau, 0.25)
		end
		if e.compte and compte and jauge then
			compte.poser(e.compte)
			local fait, total = string.match(e.compte, "(%d+)/(%d+)")
			Anim.vers(jauge, 0.25, { Size = UDim2.fromOffset(math.floor((L - 6) * math.min(1, tonumber(fait) :: number / tonumber(total) :: number)), 2) })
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
		-- pendant qu'on construit, les ressources sont cachées : il remonte
		if menus.tactile and ouvert ~= "construction" then
			panneau.Position = UDim2.fromOffset(menus.marges.g + 6, menus.marges.h + 82) -- à gauche : la droite est au bouton pour frapper
		else
			panneau.Position = UDim2.fromOffset(vl - menus.marges.d - L - 5, if ouvert == "construction" then 74 else menus.marges.h + 40 + #Donnees.base * 19)
		end
		local ou: string?, dit: string? = nil, nil
		if e.guide and not (ouvert and LIBRES[ouvert]) then
			ou, dit = GUIDES[e.guide[1]](e.guide[2], e.guide[3])
		end
		if aide then
			aide.poser(dit or traduire(e.texte))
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
			-- au téléphone, la consigne descend pour laisser la place au petit mot
			if menus.tactile and ouvert == nil and not dessus and x < menus.marges.g + 6 + L then
				panneau.Position = UDim2.fromOffset(menus.marges.g + 6, math.max(menus.marges.h + 82, y2 + 42))
			end
			dire((if Appareil.mode == "manette" then nil else dit) or touche(ou :: string), math.clamp(cx, 60, vl - 60), if dessus then y - 32 - saut else y2 + 23 + saut)
		else
			bulle.Visible = false
			mot.poser("")
		end
		return false
	end)
	return cadre
end
