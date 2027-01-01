--!strict
-- Les briques pixel : textes, boutons, panneaux à toit de temple, cases, barres.
-- Tout est mesuré en « gros pixels » : 480 x 270 sur un écran 16:9, agrandis par un UIScale.
local Anim = require(script.Parent.Anim)
local Appareil = require(script.Parent.Appareil)
local Config = require(script.Parent.Config)
local Dessins = require(script.Parent.Dessins)
local Particules = require(script.Parent.Particules)

local UI = {}

local hex = Color3.fromHex
-- Les endroits que le tuto peut éclairer
UI.reperes = {} :: { [string]: GuiObject }
function UI.repere(nom: string, gui: GuiObject)
	UI.reperes[nom] = gui
end

-- Le bouton sur lequel la manette se place quand un écran s'ouvre
UI.foyer = nil :: GuiObject?

UI.C = {
	encre = hex("#1a0f2e"),
	nuit = hex("#2a1c4e"),
	nuit2 = hex("#38276a"),
	violet = hex("#5a3fb0"),
	mauve = hex("#b9a4ff"),
	rose = hex("#ff8ae8"),
	rosePale = hex("#ffd6fb"),
	rouge = hex("#d92b2b"),
	or_ = hex("#ffd257"),
	orange = hex("#ff9d3c"),
	blanc = hex("#fff4ff"),
	gris = hex("#8d86a8"),
	vert = hex("#6fd33f"),
	noir = hex("#0d0718"),
}
local C = UI.C

local xy = UDim2.fromOffset

function UI.cadre(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3?, z: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = xy(x, y)
	f.Size = xy(l, h)
	if couleur then
		f.BackgroundColor3 = couleur
	else
		f.BackgroundTransparency = 1
	end
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

function UI.image(parent: Instance, nom: string, x: number, y: number, z: number?, echelle: number?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	local l, h = Dessins.taille(nom)
	local e = echelle or 1
	i.Position = xy(x, y)
	i.Size = xy(l * e, h * e)
	i.ZIndex = z or 1
	i.Name = nom
	Dessins.poser(i, nom)
	i.Parent = parent
	return i
end

-- Image dont (x, y) est le centre, prête pour Anim.surgir et Anim.pulser
function UI.imageC(parent: Instance, nom: string, x: number, y: number, z: number?, echelle: number?): ImageLabel
	local i = UI.image(parent, nom, x, y, z, echelle)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	return i
end

export type Texte = { cadre: Frame, poser: (string) -> (), couleur: (Color3) -> (), label: TextLabel, ombre: TextLabel }

local function etiquette(parent: Instance, s: string, taille: number, couleur: Color3, aligne: Enum.TextXAlignment): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Arcade
	t.TextSize = taille
	t.TextColor3 = couleur
	t.TextXAlignment = aligne
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.Text = s
	t.Parent = parent
	return t
end

-- (x, y) est le bord gauche, le milieu ou le bord droit du texte selon `aligne`
-- Sur un téléphone, les plus petites lettres grossissent un peu ; UI.SERRE reste petit, pour les noms longs
UI.SERRE = 6.01 -- Roblox arrondit vers le bas
local function lisible(taille: number?): number
	local t = taille or 8
	return if t == 6 and Appareil.mode == "tactile" then 7 else t
end

-- La plus grande des petites tailles qui tient dans cette largeur
function UI.tient(s: string, largeur: number): number
	return if (utf8.len(s) or 0) * lisible(6) <= largeur then 6 else UI.SERRE
end

function UI.texte(parent: Instance, s: string, x: number, y: number, couleur: Color3?, taille: number?, aligne: string?, z: number?): Texte
	local t = lisible(taille)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = xy(4, t)
	f.Position = xy(x, y)
	f.ZIndex = z or 2
	f.Name = "Texte"
	local a = Enum.TextXAlignment.Left
	if aligne == "milieu" then
		a = Enum.TextXAlignment.Center
		f.AnchorPoint = Vector2.new(0.5, 0)
	elseif aligne == "droite" then
		a = Enum.TextXAlignment.Right
		f.AnchorPoint = Vector2.new(1, 0)
	end
	local ombre = etiquette(f, s, t, C.encre, a)
	ombre.Position = xy(1, 1)
	ombre.ZIndex = 1
	local label = etiquette(f, s, t, couleur or C.blanc, a)
	label.ZIndex = 2
	f.Parent = parent
	local function poser(n: string)
		label.Text = n
		ombre.Text = n
	end
	return {
		cadre = f,
		label = label,
		ombre = ombre,
		poser = poser,
		couleur = function(c: Color3)
			label.TextColor3 = c
		end,
	}
end

-- La police fait 1 carré par lettre : on coupe les lignes nous-mêmes, au même endroit partout
function UI.couper(s: string, largeur: number, taille: number?): { string }
	local max = math.floor(largeur / lisible(taille))
	local lignes: { string } = {}
	local ligne = ""
	for mot in string.gmatch(s, "%S+") do
		local essai = if ligne == "" then mot else ligne .. " " .. mot
		if (utf8.len(essai) or 0) > max and ligne ~= "" then
			table.insert(lignes, ligne)
			ligne = mot
		else
			ligne = essai
		end
	end
	if ligne ~= "" then
		table.insert(lignes, ligne)
	end
	return lignes
end

-- Un paragraphe qui s'écrit lettre par lettre. Renvoie la hauteur occupée.
function UI.paragraphe(parent: Instance, s: string, x: number, y: number, largeur: number, couleur: Color3?, taille: number?, aligne: string?, vite: boolean?): number
	local t = lisible(taille)
	local pas = t + 4
	local delai = 0
	local lignes = UI.couper(s, largeur, t)
	for i, l in lignes do
		local n = utf8.len(l) or 0
		local txt = UI.texte(parent, l, x, y + (i - 1) * pas, couleur or C.blanc, t, aligne)
		if not vite then
			txt.label.MaxVisibleGraphemes = 0
			txt.ombre.MaxVisibleGraphemes = 0
			local debut = delai
			Anim.boucle(txt.cadre, function(tt)
				local k = math.floor((tt - debut) * 60)
				if k >= n then
					txt.label.MaxVisibleGraphemes = -1
					txt.ombre.MaxVisibleGraphemes = -1
					return true
				end
				txt.label.MaxVisibleGraphemes = math.max(0, k)
				txt.ombre.MaxVisibleGraphemes = math.max(0, k)
				return false
			end)
			delai += n / 60
		end
	end
	return #lignes * pas
end

function UI.son(nom: string)
	local id = Config.sons[nom]
	if id and id ~= "" then
		local s = Instance.new("Sound")
		s.SoundId = id
		s.PlayOnRemove = true
		s.Parent = game:GetService("SoundService")
		s:Destroy()
	end
end

-- Bloc aux coins rognés, comme un gros pixel arrondi
function UI.bloc(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, z: number?): (Frame, (Color3) -> ())
	local f = UI.cadre(parent, x, y, l, h, nil, z)
	local a = UI.cadre(f, 1, 0, l - 2, h, couleur)
	local b = UI.cadre(f, 0, 1, l, h - 2, couleur)
	return f, function(c: Color3)
		a.BackgroundColor3 = c
		b.BackgroundColor3 = c
	end
end

local STYLES = {
	rose = { hex("#e052cf"), hex("#ff9ff0"), hex("#8a2690") },
	rouge = { hex("#d92b2b"), hex("#ff7a5c"), hex("#7d1426") },
	violet = { hex("#6a49d0"), hex("#a48dff"), hex("#35217a") },
	or_ = { hex("#f0a52e"), hex("#ffe58a"), hex("#94551a") },
	orange = { hex("#e8701a"), hex("#ffb56a"), hex("#8a3a0c") },
	vert = { hex("#46a82c"), hex("#9be953"), hex("#1f5a22") },
	gris = { hex("#6b6288"), hex("#8d86a8"), hex("#3a3354") },
}

export type Bouton = { cadre: TextButton, style: (string) -> (), texte: (string) -> (), actif: (boolean) -> (), corps: Frame }
type Options = { style: string?, icone: string?, taille: number?, reflet: boolean?, z: number?, petales: boolean? }

function UI.bouton(parent: Instance, s: string, x: number, y: number, l: number, h: number, clic: () -> (), options: Options?): Bouton
	local o: Options = options or {}
	local style = STYLES[o.style or "rose"]
	local actif = true

	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.Position = xy(x, y)
	b.Size = xy(l, h + 3)
	b.ZIndex = o.z or 2
	b.Name = "Bouton"

	UI.bloc(b, -1, 2, l + 2, h + 3, C.encre, 1)
	local _, teinteSocle = UI.bloc(b, 0, 3, l, h, style[3], 2)
	local corps = UI.cadre(b, 0, 0, l, h, nil, 3)
	local _, teinteCorps = UI.bloc(corps, 0, 0, l, h, style[1], 1)
	local haut = UI.cadre(corps, 1, 0, l - 2, 1, style[2], 2)
	local gauche = UI.cadre(corps, 0, 1, 1, h - 2, style[2], 2)

	local contenu = UI.cadre(corps, 0, 0, l, h, nil, 5)
	local taille = o.taille or 8
	local txt: Texte? = nil
	local xTexte = l / 2
	if o.icone then
		local li, hi = Dessins.taille(o.icone)
		local k = math.min(1, (h - 2) / hi)
		if s == "" then
			UI.imageC(contenu, o.icone, l / 2, h / 2, 2, k)
		else
			UI.imageC(contenu, o.icone, 4 + li * k / 2, h / 2, 2, k)
			xTexte = (l + li * k + 4) / 2
		end
	end
	if s ~= "" then
		txt = UI.texte(contenu, s, xTexte, math.floor((h - taille) / 2), C.blanc, taille, "milieu", 3)
	end

	-- reflet qui traverse le bouton
	if o.reflet then
		local fenetre = UI.cadre(corps, 1, 1, l - 2, h - 2, nil, 4)
		fenetre.ClipsDescendants = true
		local bande = UI.cadre(fenetre, -30, 0, 20, h, nil)
		for i = 0, h, 2 do
			local f = UI.cadre(bande, 14 - i // 2, i, 7, 2, C.blanc)
			f.BackgroundTransparency = 0.6
		end
		Anim.boucle(bande, function(t)
			bande.Position = xy(((t * 130) % (l + 260)) - 30, 0)
			return false
		end)
	end

	local survole = false
	local function survol()
		if not actif or survole then
			return
		end
		survole = true
		UI.son("survol")
		Anim.vers(corps, 0.12, { Position = xy(0, -2) }, Anim.elan)
		teinteCorps(style[1]:Lerp(style[2], 0.35))
		if o.petales ~= false then
			Particules.eclat(b, l / 2, h / 2, 6, "petale", l * 0.5)
		end
	end
	b.MouseEnter:Connect(survol)
	b.SelectionGained:Connect(survol)
	local function repos()
		survole = false
		Anim.vers(corps, 0.12, { Position = xy(0, 0) })
		teinteCorps(style[1])
	end
	b.MouseLeave:Connect(repos)
	b.SelectionLost:Connect(repos)
	b.MouseButton1Down:Connect(function()
		if actif then
			Anim.vers(corps, 0.05, { Position = xy(0, 3) })
		end
	end)
	b.Activated:Connect(function()
		if not actif then
			Anim.secouer(corps, 2, 0.25)
			return
		end
		UI.son("clic")
		Anim.vers(corps, 0.2, { Position = xy(0, 0) }, Anim.elan)
		Particules.eclat(b, l / 2, h / 2, 10, "petale", l * 0.6)
		clic()
	end)
	b.Parent = parent

	local function poserStyle(nom: string)
		style = STYLES[nom]
		teinteCorps(style[1])
		teinteSocle(style[3])
		haut.BackgroundColor3 = style[2]
		gauche.BackgroundColor3 = style[2]
	end
	return {
		cadre = b,
		corps = corps,
		style = poserStyle,
		texte = function(n: string)
			if txt then
				txt.poser(n)
			end
		end,
		actif = function(v: boolean)
			if v ~= actif then
				actif = v
				poserStyle(if v then o.style or "rose" else "gris")
			end
		end,
	}
end

-- Cadre doré simple (sans toit), pour les encarts
function UI.encart(parent: Instance, x: number, y: number, l: number, h: number, z: number?): Frame
	local f = UI.cadre(parent, x, y, l, h, nil, z)
	UI.bloc(f, 0, 0, l, h, C.encre, 1)
	UI.bloc(f, 1, 1, l - 2, h - 2, hex("#8a5fd0"), 2)
	UI.cadre(f, 2, 2, l - 4, h - 4, hex("#21153f"), 3)
	return UI.cadre(f, 0, 0, l, h, nil, 4)
end

-- Case d'inventaire
export type Case = { bouton: TextButton, contenu: Frame, choisir: (boolean) -> () }
function UI.case(parent: Instance, x: number, y: number, cote: number, clic: (() -> ())?): Case
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = xy(x + cote / 2, y + cote / 2)
	b.Size = xy(cote, cote)
	b.Name = "Case"
	b.ZIndex = 2
	local _, bord = UI.bloc(b, 0, 0, cote, cote, C.violet, 1)
	local fond = UI.cadre(b, 1, 1, cote - 2, cote - 2, C.nuit, 2)
	UI.cadre(b, 1, 1, cote - 2, 1, C.encre, 3)
	UI.cadre(b, 1, 1, 1, cote - 2, C.encre, 3)
	local contenu = UI.cadre(b, 0, 0, cote, cote, nil, 4)
	local choisi = false
	local function survol()
		fond.BackgroundColor3 = C.violet
		Anim.vers(contenu, 0.12, { Position = xy(0, -2) }, Anim.elan)
	end
	local function repos()
		fond.BackgroundColor3 = if choisi then C.nuit2 else C.nuit
		Anim.vers(contenu, 0.12, { Position = xy(0, 0) })
	end
	b.MouseEnter:Connect(survol)
	b.SelectionGained:Connect(survol)
	b.MouseLeave:Connect(repos)
	b.SelectionLost:Connect(repos)
	if clic then
		b.Activated:Connect(function()
			UI.son("clic")
			Anim.pulser(b, 0.18)
			clic()
		end)
	end
	b.Parent = parent
	return {
		bouton = b,
		contenu = contenu,
		choisir = function(v: boolean)
			choisi = v
			bord(if v then C.or_ else C.violet)
			fond.BackgroundColor3 = if v then C.nuit2 else C.nuit
		end,
	}
end

-- Image d'un objet ajustée à une case
function UI.objet(parent: Instance, nom: string, x: number, y: number, max: number, z: number?): ImageLabel
	local l, h = Dessins.taille(nom)
	local k = max / math.max(l, h)
	if k >= 1 then
		k = math.floor(k)
	end
	return UI.imageC(parent, nom, x, y, z, k)
end

-- Lampion qui se balance, accroché en (x, y)
function UI.lampion(parent: Instance, x: number, y: number, phase: number, z: number?): Frame
	local l, h = Dessins.taille("lampion")
	-- une rotation tourne autour du centre : le cadre est deux fois trop haut, le lampion occupe le bas
	local pivot = UI.cadre(parent, x, y, l, h * 2, nil, z)
	pivot.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.imageC(pivot, "halo", l / 2, h * 1.55, 1, 0.6)
	UI.image(pivot, "lampion", 0, h, 2)
	Anim.boucle(pivot, function(t)
		pivot.Rotation = math.sin(t * 1.7 + phase) * 7 * (1 + 3 * math.exp(-t * 1.2))
		return false
	end)
	return pivot
end

export type Panneau = { racine: Frame, contenu: Frame, fermer: (() -> ()) -> (), largeur: number, hauteur: number }

-- Grand panneau : le toit tombe, puis le corps se déroule comme un parchemin
function UI.panneau(parent: Instance, vl: number, vh: number, l: number, h: number, titre: string): Panneau
	local HT = 18
	local racine = UI.cadre(parent, math.floor((vl - l) / 2), math.floor((vh - h) / 2) + 7, l, h, nil, 5)
	racine.Name = "Panneau"
	-- arrête les clics qui tomberaient à travers le panneau
	racine.Active = true

	local fenetre = UI.cadre(racine, -14, 0, l + 28, 0, nil, 1)
	fenetre.ClipsDescendants = true
	local corps = UI.cadre(fenetre, 14, 0, l, h, nil, 1)
	UI.cadre(corps, -2, 0, l + 4, h, C.encre, 1)
	UI.cadre(corps, -1, 0, l + 2, h - 1, hex("#97162a"), 2)
	UI.cadre(corps, 0, 0, l, h - 2, C.rouge, 3)
	UI.cadre(corps, 2, 0, l - 4, h - 4, C.or_, 4)
	UI.cadre(corps, 3, 0, l - 6, h - 5, C.nuit, 5)
	-- fond en trois bandes tramées, comme un ciel de nuit
	for i, c in { hex("#3a2870"), hex("#32225f"), hex("#2d1e55") } do
		local y = (i - 1) * 16
		UI.cadre(corps, 3, y, l - 6, 16, c, 6)
		for x = 0, l - 12, 8 do
			UI.cadre(corps, 3 + x + (i % 2) * 4, y + 14, 4, 2, ({ hex("#32225f"), hex("#2d1e55"), C.nuit })[i], 7)
		end
	end
	UI.image(corps, "coin_bg", 3, h - 18, 8)
	UI.image(corps, "coin_bd", l - 16, h - 18, 8)
	local contenu = UI.cadre(corps, 0, 0, l, h, nil, 9)

	local toit = UI.cadre(racine, 0, -HT - vh, l, 22, nil, 3)
	local lt = Dessins.taille("toit_g")
	local milieu = l + 28 - lt * 2
	for x = 0, milieu - 1, 10 do
		local m = UI.image(toit, "toit_m", -14 + lt + math.min(x, milieu - 10), 0, 1)
		m.Name = "Tuile"
	end
	UI.image(toit, "toit_g", -14, 0, 2)
	UI.image(toit, "toit_d", l + 14 - lt, 0, 2)
	local ecu = UI.imageC(toit, "ecusson", l / 2, 7, 4)
	UI.lampion(toit, -4, 19, 0, 0)
	UI.lampion(toit, l + 4, 19, 1.6, 0)

	local t = UI.texte(contenu, titre, l / 2, 15, C.or_, 8, "milieu", 3)
	local lt2 = (utf8.len(titre) or 0) * 8
	for _, cote in { -1, 1 } do
		local f = UI.imageC(contenu, "fleur_petite", l / 2 + cote * (lt2 / 2 + 12), 19, 3)
		Anim.boucle(f, function(tt)
			f.Position = xy(l / 2 + cote * (lt2 / 2 + 12), 19 + math.sin(tt * 3 + cote))
			return false
		end)
	end
	t.cadre.Name = "Titre"

	UI.son("ouvrir")
	Anim.vers(toit, 0.42, { Position = xy(0, -HT) }, Anim.rebond, 0, function()
		Particules.eclat(toit, l / 2, 18, 18, "petale", l * 0.8)
	end)
	Anim.vers(fenetre, 0.42, { Size = xy(l + 28, h + 2) }, Anim.sortie, 0.3)
	Anim.surgir(ecu, 0.45, 0.6, Anim.elastique)

	return {
		racine = racine,
		contenu = contenu,
		largeur = l,
		hauteur = h,
		fermer = function(fin: () -> ())
			Anim.vers(fenetre, 0.18, { Size = xy(l + 28, 0) }, Anim.entree)
			Anim.vers(toit, 0.24, { Position = xy(0, -HT - vh) }, Anim.entree, 0.14, fin)
		end,
	}
end

function UI.boutonFermer(p: Panneau, clic: () -> ()): Bouton
	-- plus gros au doigt
	local gros = Appareil.mode == "tactile"
	local b = UI.bouton(p.contenu, "", p.largeur - (if gros then 32 else 25), if gros then 5 else 9, if gros then 24 else 16, if gros then 21 else 15, clic,
		{ style = "rouge", icone = "ic_croix", z = 6 })
	UI.repere("fermer", b.cadre)
	return b
end

-- Une pièce d'or, centrée en (x, y)
function UI.piece(parent: Instance, x: number, y: number, z: number?): Frame
	local f = UI.cadre(parent, x - 5, y - 5, 10, 10, nil, z)
	UI.bloc(f, 0, 0, 10, 10, C.encre, 1)
	UI.bloc(f, 1, 1, 8, 8, hex("#c9781f"), 2)
	UI.bloc(f, 1, 1, 7, 7, C.or_, 3)
	UI.cadre(f, 4, 3, 2, 4, hex("#c9781f"), 4)
	UI.cadre(f, 2, 2, 2, 1, C.blanc, 4)
	return f
end

-- Le signe des Robux : une lettre spéciale des polices de Roblox. (x, y) est son centre.
function UI.robux(parent: Instance, x: number, y: number, taille: number, z: number?): TextLabel
	local t = etiquette(parent, "\u{E002}", taille, C.blanc, Enum.TextXAlignment.Center)
	t.Font = Enum.Font.BuilderSansBold
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position, t.Size, t.ZIndex = xy(x, y), xy(taille + 4, taille + 2), z or 2
	return t
end

-- Une grosse barre de défilement qu'on attrape à la souris ou au doigt. `large` : elle est couchée.
-- Renvoie la fonction à appeler quand la taille du contenu change.
local GlisseUIS = game:GetService("UserInputService")
function UI.glissiere(s: ScrollingFrame, parent: Instance, x: number, y: number, l: number, h: number, large: boolean): () -> ()
	local rail = Instance.new("TextButton")
	rail.Name, rail.Text, rail.AutoButtonColor, rail.Selectable = "Glissiere", "", false, false
	rail.BackgroundColor3, rail.BorderSizePixel = C.encre, 0
	rail.Position, rail.Size, rail.ZIndex = xy(x, y), xy(l, h), 6
	rail.Parent = parent
	UI.cadre(rail, 1, 1, l - 2, h - 2, C.nuit2, 1)
	local curseur = UI.cadre(rail, 1, 1, l - 2, h - 2, hex("#c9781f"), 2)
	local clair = UI.cadre(curseur, 0, 0, l - 2, h - 3, C.or_, 1)
	local crans: { Frame } = {}
	for i = 1, 3 do
		crans[i] = UI.cadre(curseur, 0, 0, if large then 1 else l - 6, if large then h - 6 else 1, hex("#c9781f"), 2)
	end
	local long = (if large then l else h) - 2
	local lc = long -- longueur du curseur
	-- CanvasPosition est en vrais pixels : on compare des proportions
	local function reste(): number
		local d = s.AbsoluteCanvasSize - s.AbsoluteSize
		return math.max(0, if large then d.X else d.Y)
	end
	local function suivre()
		local max = reste()
		local tout = if large then s.AbsoluteCanvasSize.X else s.AbsoluteCanvasSize.Y
		local vu = if large then s.AbsoluteSize.X else s.AbsoluteSize.Y
		rail.Visible = max > 1
		lc = math.clamp(long * vu / math.max(1, tout), 22, long)
		local f = if max > 0 then math.clamp((if large then s.CanvasPosition.X else s.CanvasPosition.Y) / max, 0, 1) else 0
		local d = 1 + (long - lc) * f
		if large then
			curseur.Position, curseur.Size, clair.Size = xy(d, 1), xy(lc, h - 2), xy(lc, h - 3)
		else
			curseur.Position, curseur.Size, clair.Size = xy(1, d), xy(l - 2, lc), xy(l - 2, lc - 1)
		end
		for i, t in crans do
			t.Position = if large then xy(lc / 2 + (i - 2) * 3, 2) else xy(2, lc / 2 + (i - 2) * 3)
		end
	end
	-- on l'attrape n'importe où : le curseur vient sous le doigt
	local tenu: InputObject? = nil
	local function aller(p: Vector3)
		local k = if large then rail.AbsoluteSize.X / l else rail.AbsoluteSize.Y / h
		local ou = (if large then p.X - rail.AbsolutePosition.X else p.Y - rail.AbsolutePosition.Y) / k
		local f = math.clamp((ou - 1 - lc / 2) / math.max(1, long - lc), 0, 1)
		s.CanvasPosition = if large then Vector2.new(f * reste(), 0) else Vector2.new(0, f * reste())
	end
	rail.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			tenu = i
			aller(i.Position)
		end
	end)
	local bouge = GlisseUIS.InputChanged:Connect(function(i)
		local t = tenu
		if t and (i == t or i.UserInputType == Enum.UserInputType.MouseMovement) then
			aller(i.Position)
		end
	end)
	local lache = GlisseUIS.InputEnded:Connect(function(i)
		if i == tenu or i.UserInputType == Enum.UserInputType.MouseButton1 then
			tenu = nil
		end
	end)
	rail.Destroying:Once(function()
		bouge:Disconnect()
		lache:Disconnect()
	end)
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(suivre)
	s:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(suivre)
	suivre()
	return suivre
end

-- Liste qui défile, avec sa barre à droite (11 de large) : renvoie le cadre à remplir et la fonction qui fixe sa hauteur
function UI.liste(parent: Instance, x: number, y: number, l: number, h: number): (ScrollingFrame, (number) -> ())
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = xy(x, y)
	s.Size = xy(l, h)
	s.ScrollBarThickness = 0
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ZIndex = 3
	s.Selectable = false
	s.CanvasSize = xy(0, h)
	s.Parent = parent
	local suivre = UI.glissiere(s, parent, x + l + 1, y, 11, h, false)
	return s, function(ht: number)
		s.CanvasSize = xy(0, math.max(h, ht))
		s.CanvasPosition = Vector2.zero
		suivre()
	end
end

return UI
