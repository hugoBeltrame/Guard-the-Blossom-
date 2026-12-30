--!strict
-- Menus de Guard the Blossom : crée l'interface, gère l'agrandissement et passe d'un écran à l'autre.
-- Le reste du jeu parle aux menus avec le module Api (voir Api.luau).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Anim = require(script.Anim)
local Appareil = require(script.Appareil)
local Annonce = require(script.Annonce)
local Chance = require(script.Chance)
local Api = require(script.Api)
local Config = require(script.Config)
local Decouverte = require(script.Decouverte)
local Dessins = require(script.Dessins)
local Etat = require(script.Etat)
local Guidage = require(script.Guidage)
local Offres = require(script.Offres)
local Retour = require(script.Retour)
local Transition = require(script.Transition)
local UI = require(script.UI)

local ECRANS = {
	titre = require(script.Ecrans.Titre),
	jeu = require(script.Ecrans.Jeu),
	fin = require(script.Ecrans.Fin),
	attente = require(script.Ecrans.Attente),
	accueil = require(script.Ecrans.Accueil),
	boutique = require(script.Ecrans.Boutique),
	styles = require(script.Ecrans.Styles),
	ouverture = require(script.Ecrans.Ouverture),
	cadeau = require(script.Ecrans.Cadeau),
	temps = require(script.Ecrans.Temps),
	passe = require(script.Ecrans.Passe),
	inventaire = require(script.Ecrans.Inventaire),
	groupe = require(script.Ecrans.Groupe),
	sac = require(script.Ecrans.Sac),
	atelier = require(script.Ecrans.Atelier),
	trou = require(script.Ecrans.Trou),
	marchand = require(script.Ecrans.Marchand),
	construction = require(script.Ecrans.Construction),
	carnet = require(script.Ecrans.Carnet),
	echange = require(script.Ecrans.Echange),
	reglages = require(script.Ecrans.Reglages),
	pause = require(script.Ecrans.Pause),
	tuto = require(script.Ecrans.Tuto),
} :: { [string]: any }

local joueurGui = Players.LocalPlayer:WaitForChild("PlayerGui")

pcall(function()
	-- le téléphone se tient couché
	(joueurGui :: any).ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	-- à la manette, c'est nous qui choisissons le bouton de départ
	GuiService.AutoSelectGuiEnabled = false
end)

-- sert seulement à mesurer la zone sans encoche ni barre Roblox
local sonde = Instance.new("ScreenGui")
sonde.Name = "MenusBlossom_Zone"
sonde.ResetOnSpawn = false
sonde.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
sonde.Parent = joueurGui

local gui = Instance.new("ScreenGui")
gui.Name = "MenusBlossom"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 10
gui.Parent = joueurGui

local racine = UI.cadre(gui, 0, 0, 480, 270)
racine.Name = "Racine"
local loupe = Instance.new("UIScale")
loupe.Parent = racine
local bas = UI.cadre(racine, 0, 0, 480, 270, nil, 1)
local voile = UI.cadre(racine, 0, 0, 480, 270, UI.C.noir, 2)
local haut = UI.cadre(racine, 0, 0, 480, 270, nil, 3)
local dessus = UI.cadre(racine, 0, 0, 480, 270, nil, 4)
voile.BackgroundTransparency = 1
voile.Visible = false
voile.Active = true -- les clics ne traversent pas

-- la manette reste dans l'écran ouvert, sans sauter sur les boutons de derrière
local function enclos(f: Frame)
	f.SelectionGroup = true
	local arret = Enum.SelectionBehavior.Stop
	f.SelectionBehaviorUp, f.SelectionBehaviorDown, f.SelectionBehaviorLeft, f.SelectionBehaviorRight = arret, arret, arret, arret
end
enclos(bas)

local menus = {
	tactile = false, -- gros boutons, et la place du pouce laissée libre
	echelle = 1,
	saut = { x = 0, y = 0 }, -- coin du bouton de saut de Roblox, sur téléphone
	vl = 480,
	vh = 270,
	marges = { g = 0, h = 0, d = 0, b = 0 },
	gain = function(_id: string, _n: number) end,
	cadeau = function(_jour: number, _pieces: number) end,
} :: any

-- 1 gros pixel = un nombre rond de vrais pixels dès que l'écran est assez grand
local function mesurer()
	local t = gui.AbsoluteSize
	local tactile = Appareil.mode == "tactile"
	-- sur un téléphone, on grossit tout un peu plus
	local e = math.min(t.X / 480, t.Y / (if tactile then 240 else 270))
	if e >= 2 then
		e = math.floor(e * 2) / 2
	end
	e = math.max(e, 0.5)
	loupe.Scale = e
	menus.tactile, menus.echelle = tactile, e
	menus.vl, menus.vh = math.ceil(t.X / e), math.ceil(t.Y / e)
	for _, f in { racine, bas, voile, haut, dessus } do
		f.Size = UDim2.fromOffset(menus.vl, menus.vh)
	end
	local p, s = sonde.AbsolutePosition - gui.AbsolutePosition, sonde.AbsoluteSize
	local barre = GuiService:GetGuiInset().Y
	menus.marges = {
		g = math.max(0, p.X) / e,
		h = math.max(barre, p.Y) / e,
		d = math.max(0, t.X - p.X - s.X) / e,
		b = math.max(0, t.Y - p.Y - s.Y) / e,
	}
	-- Roblox pose son bouton de saut dans le coin, plus petit sur téléphone que sur tablette
	local petit = math.min(t.X, t.Y) <= 500
	menus.saut = {
		x = menus.vl - menus.marges.d - (if petit then 95 else 170) / e,
		y = menus.vh - menus.marges.b - (if petit then 90 else 210) / e,
	}
end

function menus.position(p: Vector3): (number, number)
	return (p.X - gui.AbsolutePosition.X) / loupe.Scale, (p.Y - gui.AbsolutePosition.Y) / loupe.Scale
end

function menus.touche(nom: string): string?
	return Appareil.touche(nom)
end

-- écran du dessous : titre, jeu ou fin
local base: { nom: string?, arg: any } = { nom = nil, arg = nil }
-- panneau du dessus
local calque: any = nil -- { nom, arg, cadre, fermer }

local foyerBase: GuiObject? = nil -- à retrouver quand le panneau se ferme

local function montrerBase(nom: string?, arg: any)
	bas:ClearAllChildren()
	menus.gain = function() end
	base = { nom = nom, arg = arg }
	UI.foyer = nil
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, nom == nil)
	end)
	ECRANS[nom or "accueil"](bas, menus, arg)
	foyerBase = UI.foyer
end

function menus.fermer(sec: boolean?)
	local c = calque
	calque = nil
	if not c then
		return
	end
	UI.foyer = foyerBase
	if base.nom == "jeu" then
		bas.Visible = true
	end
	Anim.vers(voile, 0.25, { BackgroundTransparency = 1 }, Anim.sortie, 0, function()
		voile.Visible = calque ~= nil
	end)
	if c.fermer and sec ~= true then
		UI.son("fermer")
		c.fermer(function()
			c.cadre:Destroy()
		end)
	else
		c.cadre:Destroy()
	end
end

function menus.ouvrir(nom: string, arg: any)
	if calque and calque.nom == nom or not Api.peutOuvrir(nom) then
		return
	end
	menus.fermer()
	local cadre = UI.cadre(haut, 0, 0, menus.vl, menus.vh)
	cadre.Name = nom
	enclos(cadre)
	UI.foyer = nil
	menus.onglet = nil
	calque = { nom = nom, arg = arg, cadre = cadre, fermer = nil }
	local fermer = ECRANS[nom](cadre, menus, arg)
	if calque and calque.cadre == cadre then
		calque.fermer = fermer
	end
	if nom == "construction" then
		-- l'écran de jeu laisse la place à la barre de construction
		bas.Visible = false
	else
		if Appareil.mode == "manette" then
			UI.texte(cadre, `{if menus.onglet then `{menus.touche("precedent")} {menus.touche("suivant")} : ONGLETS    ` else ""}{menus.touche("valider")} : CHOISIR    {menus.touche("fermer")} : FERMER`, menus.vl / 2, menus.vh - 12, UI.C.rosePale, 8, "milieu", 20)
		end
		voile.Visible = true
		Anim.vers(voile, 0.3, { BackgroundTransparency = 0.45 })
	end
end

-- La table, le trou ou le marchand, selon l'endroit où l'on se trouve ; la même touche referme
function menus.lieu()
	if calque and (calque.nom == "atelier" or calque.nom == "trou" or calque.nom == "marchand") then
		menus.fermer()
	elseif Api.etat.lieu then
		menus.ouvrir(Api.etat.lieu)
	else
		Api.troploin()
	end
end

local tombe: Retour.Retour? = nil -- l'écran « tu es tombé »
local passage = false
function menus.passage(): boolean
	return passage
end
local function passer(nom: string?, arg: any, sombre: boolean?, apres: (() -> ())?)
	if passage then
		return
	end
	passage = true
	Transition(dessus, menus.vl, menus.vh, function()
		menus.fermer(true)
		montrerBase(nom, arg)
		passage = false
		if apres then
			apres()
		end
	end, sombre)
end

function menus.titre()
	passer("titre", "vite")
end
-- Secondes de jeu aujourd'hui, à l'instant : le serveur les donne de temps en temps, on compte entre deux
local recu = os.clock()
Etat.quand(gui, "presence", function()
	recu = os.clock()
end)
function menus.presence(): number?
	local e = Etat.v.presence
	return if e then e.s + os.clock() - recu else nil
end
function menus.tempsPret(): boolean
	local e, s = Etat.v.presence, menus.presence()
	local suivant = if e then Offres.temps[e.pris + 1] else nil
	return suivant ~= nil and s ~= nil and s >= suivant.minutes * 60
end

-- Un lot de la passe attend-il qu'on le prenne ?
function menus.passePrete(): boolean
	local cr = Etat.v.credits
	local prime = (cr[Offres.saison.passe] or 0) > 0
	for n = 1, Offres.niveau(cr[Offres.saison.id .. "_points"] or 0) do
		if not Etat.v.styles[Offres.marque(false, n)] or prime and not Etat.v.styles[Offres.marque(true, n)] then
			return true
		end
	end
	return false
end

-- Le cadeau du jour s'ouvre tout seul, une fois, dès qu'on arrive dans le lobby
local offert = false
local function offrir()
	local c = Etat.v.cadeau
	if not offert and c and c.pret and base.nom == nil and not calque and not passage then
		offert = true
		menus.ouvrir("cadeau")
	end
end
Etat.quand(gui, "cadeau", offrir)

-- le jeu réel attend que le joueur entre dans la zone ; la démo ouvre le groupe tout de suite
function menus.lobby(cadeaux: boolean?)
	passer(nil, nil, false, function()
		if Config.demo then
			menus.ouvrir("groupe")
		elseif cadeaux and Etat.v.cadeau then
			offert = true
			menus.ouvrir("cadeau")
		else
			offrir()
		end
	end)
end

Api.ouvrir = menus.ouvrir
Api.fermer = menus.fermer
Api.titre = menus.titre
Api.lobby = menus.lobby
Api.attente = function(phrase: string)
	menus.fermer(true)
	montrerBase("attente", phrase)
end
Api.partie = function()
	passer("jeu")
end
Api.fin = function(gagne: boolean)
	UI.son(if gagne then "victoire" else "defaite")
	passer("fin", gagne, not gagne)
end
local bandeaux: { () -> number } = {}
function menus.bandeau(): boolean
	return bandeaux[1] ~= nil
end
Api.annoncer = function(genre: string, n: any, special: string?, vedette: string?)
	-- deux bandeaux ne se montrent jamais en même temps : le suivant attend son tour
	table.insert(bandeaux, function(): number
		return Annonce(dessus, menus.vl, menus.vh, genre, n, special, vedette)
	end)
	if #bandeaux == 1 then
		task.spawn(function()
			while bandeaux[1] do
				-- un bandeau raté ne doit pas empêcher les suivants
				local ok, duree = pcall(bandeaux[1])
				if not ok then
					warn("Bandeau : " .. tostring(duree))
				end
				task.wait(if ok then duree else 0)
				table.remove(bandeaux, 1)
			end
		end)
	end
end
Api.cadeau = function(jour: number, pieces: number)
	menus.cadeau(jour, pieces)
end
Api.releve = function(par: string?, k: number)
	if tombe then
		tombe.aider(par, k)
	end
end
Api.mort = function(secondes: number?)
	if tombe and secondes then
		tombe.regler(secondes)
		return
	end
	if tombe then
		tombe.cadre:Destroy()
		tombe = nil
	end
	if secondes then
		menus.fermer()
		tombe = Retour(dessus, menus, secondes)
	end
end
-- le sakura est tombé : la seconde chance passe devant tout le reste
local chance: Chance.Chance? = nil
Etat.quand(gui, "chance", function(info)
	if chance and not info then
		chance.cadre:Destroy()
		chance = nil
	elseif info and not chance then
		menus.fermer(true)
		chance = Chance(dessus, menus, info)
	end
end)
Api.box = function(box: string, theme: string, arme: string?, double: number?)
	menus.ouvrir("ouverture", { box = box, theme = theme, arme = arme, double = double })
end
Api.decouverte = function(id: string, pieces: number)
	Decouverte(dessus, menus, id, pieces)
end
Api.gain = function(id: string, n: number)
	menus.gain(id, n)
end
Api.base = function()
	return base.nom
end
Api.calque = function()
	return calque and calque.nom
end

UserInputService.InputBegan:Connect(function(input, pris)
	if pris or passage then
		return
	end
	if base.nom ~= "jeu" then
		if base.nom == nil then
			for nom, touche in Config.touchesLobby do
				if input.KeyCode ~= touche then
					continue
				elseif calque and calque.nom == nom then
					menus.fermer()
				else
					menus.ouvrir(nom)
				end
			end
		end
		return
	end
	if Appareil.manette(input) then
		return
	end
	for nom, touche in Config.touches do
		if input.KeyCode == touche then
			if nom == "tourner" then
				if calque and calque.nom == "construction" then
					Api.actions.Tourner:emettre()
				end
			elseif nom == "ameliorer" or nom == "supprimer" then
				if calque and calque.nom == "construction" then
					Api.changer("outil", if Api.etat.outil == nom then "poser" else nom)
				end
			elseif nom == "nuit" then
				if not Api.etat.nuit then
					Api.actions.PasserJour:emettre()
				end
			elseif nom == "lieu" then
				menus.lieu()
			elseif calque and calque.nom == nom then
				menus.fermer()
			else
				menus.ouvrir(nom)
			end
		end
	end
	local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
	if n >= 1 and n <= 6 then
		Api.changer("choix", n)
		Api.actions.ChoisirCase:emettre(n)
	end
end)

------------------------------------------------------------ manette
-- le bouton choisi est entouré d'or
local choix = UI.cadre(gui, 0, 0, 0, 0, nil, 100)
choix.Name = "Choix"
choix.Visible = false
for _, r in { { 0, 0, 1, 0 }, { 0, 1, 1, 0 }, { 0, 0, 0, 1 }, { 1, 0, 0, 1 } } do
	local f = UI.cadre(choix, 0, 0, 0, 0, UI.C.or_)
	f.AnchorPoint = Vector2.new(r[1], r[2])
	f.Position, f.Size = UDim2.fromScale(r[1], r[2]), UDim2.new(r[3], if r[3] == 0 then 4 else 0, r[4], if r[4] == 0 then 4 else 0)
end
pcall(function()
	-- on dessine le cadre nous-mêmes : celui de Roblox devient invisible
	local vide = Instance.new("Frame")
	vide.BackgroundTransparency = 1;
	(joueurGui :: any).SelectionImageObject = vide
end)
Anim.boucle(racine, function(t)
	local s = if Appareil.mode == "manette" then GuiService.SelectedObject else nil
	choix.Visible = s ~= nil and s:IsDescendantOf(gui) and s.AbsoluteSize.X > 1
	if s and choix.Visible then
		local p, m = s.AbsolutePosition - gui.AbsolutePosition, 6 + math.sin(t * 6)
		choix.Position = UDim2.fromOffset(p.X - m, p.Y - m)
		choix.Size = UDim2.fromOffset(s.AbsoluteSize.X + 2 * m, s.AbsoluteSize.Y + 2 * m)
	end
	return false
end)

-- Le stick et le saut de Roblox disparaissent derrière un menu : un doigt posé dessus ne fait plus marcher
local libre = true
Anim.boucle(racine, function()
	local oui = not passage and (if calque then calque.nom == "construction" else base.nom == nil or base.nom == "jeu")
	if oui ~= libre then
		libre = oui
		GuiService.TouchControlsEnabled = oui
	end
	return false
end)

local dernier: { x: number, y: number }? = nil -- où était le choix : s'il disparaît, on reprend le bouton le plus proche
local dernierLieu: Instance? = nil
local depuis, perdu = 0, 0
local foyerVu: GuiObject? = nil -- le bouton de départ de la page déjà montrée
local function chercher(ou: Frame)
	local mieux, choisi = math.huge, nil
	local d = dernier or { x = menus.vl / 2 * loupe.Scale, y = menus.vh / 2 * loupe.Scale }
	for _, b in ou:GetDescendants() do
		if b:IsA("TextButton") and b.Visible and b.Selectable and b.AbsoluteSize.X > 1 then
			local p = b.AbsolutePosition + b.AbsoluteSize / 2
			local e = math.abs(p.X - d.x) + math.abs(p.Y - d.y)
			if e < mieux then
				mieux, choisi = e, b
			end
		end
	end
	GuiService.SelectedObject = choisi
end
Anim.boucle(racine, function(_, dt)
	if Appareil.mode ~= "manette" then
		return false
	end
	local ou: Frame? = nil
	if passage then
		ou = nil
	elseif chance and chance.payable() then
		ou = chance.cadre
	elseif calque then
		ou = if calque.nom ~= "construction" then calque.cadre else nil
	elseif base.nom == "titre" or base.nom == "fin" then
		ou = bas
	elseif tombe and tombe.payable() then
		ou = tombe.cadre -- le bouton de respawn
	end
	if ou ~= dernierLieu then
		dernierLieu, dernier, depuis, perdu = ou, nil, 0, 0
		GuiService.SelectedObject = nil
	end
	if not ou then
		return false
	end
	depuis += dt
	local s = GuiService.SelectedObject
	if s and s:IsDescendantOf(ou) then
		local p = s.AbsolutePosition + s.AbsoluteSize / 2
		dernier = { x = p.X, y = p.Y }
		perdu, foyerVu = 0, UI.foyer
	elseif depuis > 0.5 then
		local f = UI.foyer
		perdu += dt
		if dernier and perdu < 0.35 then
			return false -- la nouvelle page finit d'apparaître
		elseif f and f:IsDescendantOf(ou) and (not dernier or f ~= foyerVu) then
			GuiService.SelectedObject = f
		else
			chercher(ou)
		end
	end
	return false
end)

local function quitterConstruction()
	Api.actions.QuitterConstruction:emettre()
	menus.fermer()
end
local function case(d: number)
	local n = (Api.etat.choix - 1 + d) % 6 + 1
	Api.changer("choix", n)
	Api.actions.ChoisirCase:emettre(n)
end
UserInputService.InputBegan:Connect(function(input)
	-- pas de test « pris » : Roblox prend les boutons pour lui dès qu'un menu est ouvert
	if passage or not Appareil.manette(input) or GuiService.MenuIsOpen then
		return
	end
	local K, k = Config.manette, input.KeyCode
	local onglet: ((number) -> GuiObject)? = menus.onglet :: any -- renvoie le bouton de la page montrée
	if calque and calque.nom ~= "construction" then
		if k == K.fermer then
			menus.fermer()
		elseif onglet and (k == K.suivant or k == K.precedent) then
			UI.son("clic")
			GuiService.SelectedObject = onglet(if k == K.suivant then 1 else -1)
		end
		return
	end
	if base.nom == nil then
		if k == K.boutique then
			menus.ouvrir("boutique")
		else
			for _, nom in { "carnet", "styles", "cadeau", "echange", "inventaire", "passe", "atelier" } do
				if k == K[nom] then
					menus.ouvrir(nom)
				end
			end
		end
		return
	elseif base.nom ~= "jeu" then
		return
	end
	if calque then
		if k == K.fermer or k == K.construction then
			quitterConstruction()
		elseif k == K.tourner then
			Api.actions.Tourner:emettre()
		elseif k == K.ameliorer or k == K.supprimer then
			local outil = if k == K.ameliorer then "ameliorer" else "supprimer"
			Api.changer("outil", if Api.etat.outil == outil then "poser" else outil)
		elseif k == K.suivant or k == K.precedent then
			menus.pieceSuivante(if k == K.suivant then 1 else -1)
		elseif k == K.familleSuivante or k == K.famillePrecedente then
			menus.familleSuivante(if k == K.familleSuivante then 1 else -1)
		end
	elseif k == K.suivant or k == K.precedent then
		case(if k == K.suivant then 1 else -1)
	elseif k == K.lieu then
		menus.lieu()
	elseif k == K.nuit then
		if not Api.etat.nuit then
			Api.actions.PasserJour:emettre()
		end
	else
		for _, nom in { "sac", "construction", "boutique", "pause" } do
			if k == K[nom] then
				menus.ouvrir(nom)
			end
		end
	end
end)

while gui.AbsoluteSize.X < 2 do
	task.wait() -- la taille de l'écran n'est pas connue tout de suite
end
mesurer()
montrerBase("titre")
local guidage = Guidage(dessus, menus)
Api.pret = true

-- l'écran change de taille (fenêtre, rotation du téléphone) : on redessine au calme
local tour = 0
local function change()
	tour += 1
	local moi = tour
	task.delay(0.25, function()
		while passage do
			task.wait(0.1)
		end
		if moi ~= tour then
			return
		end
		mesurer()
		local c = calque
		menus.fermer(true)
		montrerBase(base.nom, if base.nom == "titre" then "vite" else base.arg)
		if c then
			menus.ouvrir(c.nom, c.arg)
		end
		guidage:Destroy()
		guidage = Guidage(dessus, menus)
	end)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(change)
sonde:GetPropertyChangedSignal("AbsoluteSize"):Connect(change)
Appareil.change:quand(function(mode: string, avant: string)
	if mode ~= "manette" then
		GuiService.SelectedObject = nil
	end
	if mode == "tactile" or avant == "tactile" or calque and calque.nom == "construction" then
		change() -- la taille des boutons change
	elseif not passage and (base.nom == "jeu" or base.nom == nil) then
		-- seuls les noms des touches changent
		montrerBase(base.nom, base.arg)
	end
end)

task.spawn(Dessins.prechauffer)
if Config.demo then
	require(script.Demo).lancer()
end
