--!strict
-- Écran titre : la caméra descend du ciel, les lettres tombent, puis le menu arrive.
local UserInputService = game:GetService("UserInputService")
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Dessins = require(M.Dessins)
local Particules = require(M.Particules)
local Scene = require(M.Scene)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any, arg: any)
	local vl, vh = menus.vl, menus.vh
	local vite = arg == "vite"
	local cadre = UI.cadre(parent, 0, 0, vl, vh)
	local decale = math.min(110, vl * 0.21)
	local scene = Scene(cadre, vl, vh, decale)
	if not vite then
		scene.regard(0, -230, true)
	end
	scene.regard(0, 0)

	-- le jour se couche et se lève doucement derrière le menu
	Anim.boucle(cadre, function(t)
		local k = (t + (if vite then 0 else -6)) / 13
		scene.heure(if k < 0 then 0 else 0.5 - 0.5 * math.cos(k))
		return false
	end)
	local souris = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local x, y = menus.position(input.Position)
			scene.regard((x / vl - 0.5) * 22, (y / vh - 1) * 12)
		end
	end)
	cadre.Destroying:Once(function()
		souris:Disconnect()
	end)

	local logo = UI.cadre(cadre, 0, 0, vl, vh, nil, 10)
	local x0 = math.max(18, math.floor((vl / 2 + decale - 118) / 2 - 100))
	local depart = if vite then 0.1 else 1.7
	local n = 0
	local function ligne(mot: string, prefixe: string, x: number, y: number, serre: number)
		for c in string.gmatch(mot, ".") do
			if c == " " then
				x += 9
			else
				local nom = prefixe .. c
				local l, h = Dessins.taille(nom)
				local cx, cy = x + l / 2, y - h / 2
				local i = UI.imageC(logo, nom, cx, -40, 2 + n)
				local delai = depart + n * 0.075
				local k = n
				local pose = false
				Anim.vers(i, 0.55, { Position = UDim2.fromOffset(cx, cy) }, Anim.rebond, delai, function()
					pose = true
					Particules.eclat(logo, cx, cy + h / 2, 5, "petale", l)
				end)
				Anim.boucle(i, function(t)
					if pose then
						i.Position = UDim2.fromOffset(cx, cy + math.sin(t * 2.2 - k * 0.45) * 1.6)
						if c == "O" then
							i.Rotation = math.sin(t * 1.4 + k) * 14
						end
					end
					return false
				end)
				x += l - serre
				n += 1
			end
		end
	end
	-- au doigt : un peu plus bas, sous les boutons de Roblox
	local dy = if menus.tactile then math.floor(math.clamp(menus.marges.h - 27, 0, math.max(0, vh - menus.marges.b - 217))) else 0
	ligne("GUARD THE", "logo1_", x0 + 2, 46 + dy, 1)
	ligne("BLOSSOM", "logo2_", x0, 90 + dy, 2)

	local apres = depart + 1.5
	local ruban = UI.cadre(cadre, x0 + 107, 103 + dy, 0, 16, nil, 11)
	ruban.AnchorPoint = Vector2.new(0.5, 0.5)
	ruban.ClipsDescendants = true
	UI.encart(ruban, 0, 0, 200, 16, 1)
	Anim.vers(ruban, 0.4, { Size = UDim2.fromOffset(200, 16) }, Anim.sortie, apres - 0.3)
	local sous = UI.texte(cadre, "Protège le grand sakura", x0 + 107, 99 + dy, C.rosePale, 8, "milieu", 12)
	sous.label.MaxVisibleGraphemes = 0
	sous.ombre.MaxVisibleGraphemes = 0
	Anim.boucle(sous.cadre, function(t)
		local k = math.floor((t - apres) * 26)
		sous.label.MaxVisibleGraphemes = math.max(0, k)
		sous.ombre.MaxVisibleGraphemes = math.max(0, k)
		return k > 40
	end)

	local choix = {
		{ "JOUER", "rose", "ic_fleche", menus.lobby },
		{ "BOUTIQUE", "or_", "ic_couronne", function() menus.ouvrir("styles") end },
		{ "ARSENAL", "violet", "ic_epee", function() menus.ouvrir("atelier", "voir") end },
		{ "CRÉATURES", "violet", "ic_insecte", function() menus.ouvrir("carnet") end },
		{ "RÉGLAGES", "violet", "ic_rouage", function() menus.ouvrir("reglages") end },
	} :: { { any } }
	local y = 120 + dy
	for i, c in choix do
		local grand = i == 1
		local l, h = if grand then 150 else 126, if grand then 28 else 19
		local x, y1 = x0 + 107 - l / 2, y
		if menus.tactile and not grand then
			-- au doigt : deux par ligne, plus hauts
			l, h = 104, 24
			x, y1 = x0 + 107 + (if i % 2 == 0 then -107 else 3), 158 + dy + ((i - 2) // 2) * 32
		end
		local b = UI.bouton(cadre, c[1], -l - 20, y1, l, h, c[4], { style = c[2], icone = c[3], taille = if grand then 16 else 8, reflet = grand, z = 12 })
		Anim.vers(b.cadre, 0.5, { Position = UDim2.fromOffset(x, y1) }, Anim.elan, apres + 0.2 + i * 0.09)
		if grand then
			UI.foyer = b.cadre
			Anim.boucle(b.cadre, function(t)
				if t > apres + 1.2 then
					b.cadre.Position = UDim2.fromOffset(x, 120 + dy + math.sin(t * 2.5) * 1.5)
				end
				return false
			end)
		end
		y += h + (if grand then 8 else 6)
	end

	-- quelques insectes traversent le bas de l'écran
	local dessin = { "Fourmi", "Scarabee", "Mante", "FourmiBraise" }
	for i, nom in dessin do
		local im = UI.image(cadre, "ins_" .. nom .. "_0", -60, 0, 9)
		local f0 = -1
		Anim.boucle(im, function(t)
			local x = (t * (15 + i * 3) + i * 170) % (vl + 500) - 60
			im.Position = UDim2.fromOffset(x, vh - 44 - (i % 2) * 6)
			local f = math.floor(t * 10) % 6
			if f ~= f0 then
				f0 = f
				Dessins.poser(im, "ins_" .. nom .. "_" .. f)
			end
			return false
		end)
	end
end
