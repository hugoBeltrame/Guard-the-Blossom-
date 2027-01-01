--!strict
-- L'ouverture d'une box : elle tremble, s'ouvre, et le skin ou le compagnon en sort en tournant.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any, arg: { box: string, theme: string, arme: string?, double: number? })
	local vl, vh = menus.vl, menus.vh
	local arme = arg.arme -- sans arme : un compagnon
	local theme: any = Skins.lot(arg.theme)
	local rang = Skins.rangs[theme.rang]
	local couleur = Color3.fromHex(rang.couleur)
	local fond = UI.cadre(parent, 0, 0, vl, vh, C.noir, 1)
	fond.Active = true
	fond.BackgroundTransparency = 1
	Anim.vers(fond, 0.3, { BackgroundTransparency = 0.3 })
	local cote = math.min(vh - 96, 200)
	local cx, cy = vl / 2, 34 + cote / 2
	local titre = UI.texte(parent, Skins.parBox[arg.box].nom, cx, 20, C.or_, 16, "milieu", 6)
	Anim.surgir(titre.cadre, 0.1)

	local scene = UI.cadre(parent, cx, cy, cote * 1.5, cote, nil, 4)
	scene.AnchorPoint = Vector2.new(0.5, 0.5)
	local box = Api.modele3d(scene, arg.box, { anim = "Repos" })
	Anim.surgir(scene, 0, 0.4)

	local vu = false
	local function reveler()
		if vu or not parent.Parent then
			return
		end
		vu = true
		UI.son("fabriquer")
		-- des rayons de la couleur de la rareté, sans éblouir
		local rayons = UI.cadre(parent, cx, cy, 0, 0, nil, 2)
		local traits: { Frame } = {}
		for i = 1, 8 do
			local l = UI.cadre(rayons, 0, 0, 10, vh * 1.3, couleur)
			l.AnchorPoint, l.Rotation, l.BackgroundTransparency = Vector2.new(0.5, 0.5), i * 22.5, 0.82
			traits[i] = l
		end
		Anim.boucle(rayons, function(t)
			for i, l in traits do
				l.Rotation = i * 22.5 + t * 14
			end
			return false
		end)
		scene:Destroy()
		local skin = UI.cadre(parent, cx, cy, cote * 1.5, cote, nil, 5)
		skin.AnchorPoint = Vector2.new(0.5, 0.5)
		if arme then
			Api.modele3d(skin, arme, { theme = arg.theme, tourne = 0.22 })
		else
			local animal = Api.modele3d(skin, theme.modele, { anim = "Repos", face = -26, tourne = 0.12 })
			Anim.apres(parent, 0.5, function()
				animal.jouer("Joie", "Repos")
			end)
		end
		Anim.surgir(skin, 0, 0.6, Anim.elastique)
		for i = 0, theme.rang - 1 do
			Anim.apres(parent, i * 0.22, function()
				Particules.eclat(parent, cx, cy, 16 + theme.rang * 6, "petale", 130)
			end)
		end
		titre.poser(if arme then string.upper(`{Skins.arme[arme]} {theme.nom}`) else theme.nom)
		titre.couleur(couleur)
		Anim.pulser(titre.cadre, 0.3)
		local y = vh - 52
		local sous = UI.texte(parent, if arg.double then `{rang.nom} : tu en as {arg.double} !` else rang.nom, cx, y, if arg.double then C.or_ else couleur, 8, "milieu", 6)
		Anim.surgir(sous.cadre, 0.3)
		local vitrine = if arme then "box" else "animaux" -- le rayon d'où vient la box
		local function finir()
			Etat.v.familleStyle = vitrine
			menus.ouvrir("styles")
		end
		local function ranger(famille: string)
			Etat.v.familleInventaire = famille
			menus.ouvrir("inventaire")
		end
		if arg.double then
			UI.foyer = UI.bouton(parent, "OK", cx - 106, y + 14, 100, 22, finir, { style = "rose", z = 6 }).cadre
			UI.bouton(parent, "INVENTAIRE", cx + 6, y + 14, 100, 22, function()
				ranger(if arme then "skin" else "compagnon")
			end, { style = "violet", z = 6 })
		else
			UI.foyer = UI.bouton(parent, if arme then "ÉQUIPER" else "SUPER !", cx - 106, y + 14, 100, 22, function()
				if not arme then
					-- le serveur l'a déjà mis à nos côtés
					ranger("compagnon")
					return
				end
				if Etat.v.porte["skin_" .. arme] ~= arg.theme then
					Api.actions.Skin:emettre(arg.theme, arme)
				end
				ranger("skin")
			end, { style = "vert", z = 6 }).cadre
			UI.bouton(parent, "PLUS TARD", cx + 6, y + 14, 100, 22, finir, { style = "violet", z = 6 })
		end
	end
	Anim.apres(parent, 0.8, function()
		if not vu then
			box.jouer("Secoue")
		end
	end)
	for i = 0, 3 do
		Anim.apres(parent, 0.9 + i * 0.36, function()
			if not vu then
				UI.son("casse_bois")
				Particules.eclat(parent, cx, cy + cote * 0.2, 5 + i * 3, "petale", 60)
			end
		end)
	end
	Anim.apres(parent, 2.4, function()
		if not vu then
			box.jouer("Ouvre")
		end
	end)
	Anim.apres(parent, 3.4, reveler)
	-- un clic passe l'attente
	fond.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			reveler()
		end
	end)
	return function(fin: () -> ())
		fin()
	end
end
