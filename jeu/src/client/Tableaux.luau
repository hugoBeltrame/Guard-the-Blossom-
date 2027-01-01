--!strict
-- Dessine les deux tableaux du lobby : le modèle animé, les dix meilleurs, et soi-même tout en bas.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Fiche = require(RS.Jeu.Tableaux)
local Modeles = require(script.Parent.Modeles)

local Tableaux = {}
local moi = Players.LocalPlayer
local hex = Color3.fromHex
local PX = 44 -- pixels par stud
local L, H = Fiche.ecran.taille.X * PX, Fiche.ecran.taille.Y * PX
local PORTEE = 130 -- plus loin, rien ne bouge

type Style = { titre: string, sous: string, vide: string, encre: Color3, titreCouleur: Color3, sousCouleur: Color3, ligne: Color3, moi: Color3, moiTexte: Color3, valeur: Color3, dire: (number) -> string }
local STYLES: { [string]: Style } = {
	nuits = {
		titre = "LE PLUS DE NUITS", sous = "EN UNE PARTIE SANS FIN", vide = "PERSONNE ENCORE...\nJOUE EN MODE SANS FIN\nET PRENDS LA PREMIÈRE PLACE !",
		encre = hex("#fff4ff"), titreCouleur = hex("#ffd257"), sousCouleur = hex("#b9a4ff"), ligne = hex("#2f2470"), moi = hex("#5a3fb0"), moiTexte = hex("#ffffff"), valeur = hex("#ffe9b0"),
		dire = function(n)
			return if n > 1 then `{n} NUITS` else `{n} NUIT`
		end,
	},
	temps = {
		titre = "LE PLUS DE TEMPS", sous = "PASSÉ À PROTÉGER LA FLEUR", vide = "L'HORLOGE VIENT\nDE DÉMARRER !\nREVIENS DANS UN MOMENT",
		encre = hex("#4a2618"), titreCouleur = hex("#15706f"), sousCouleur = hex("#a8663c"), ligne = hex("#f3dfb2"), moi = hex("#1f9a96"), moiTexte = hex("#ffffff"), valeur = hex("#8a3f1c"),
		dire = function(n)
			local m = n // 60
			return if m < 60 then `{m} MIN` elseif m < 6000 then string.format("%d H %02d", m // 60, m % 60) else `{m // 60} H`
		end,
	},
}
local MEDAILLES = { { hex("#ffc53a"), hex("#8a5200") }, { hex("#d9def0"), hex("#4c5578") }, { hex("#e59a5c"), hex("#6d3010") } }

local function bloc(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.Position, f.Size = 0, UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	if couleur then
		f.BackgroundColor3 = couleur
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

-- `large` : la place qu'il y a ; un nom long s'écrit plus petit au lieu d'être coupé
local function ecrire(parent: Instance, texte: string, x: number, y: number, large: number, h: number, taille: number, couleur: Color3, aligne: Enum.TextXAlignment): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(large, h)
	t.Font, t.TextColor3, t.Text = Enum.Font.Arcade, couleur, texte
	local long = 1
	for _, l in string.split(texte, "\n") do
		long = math.max(long, utf8.len(l) or #l)
	end
	t.TextSize = math.min(taille, math.floor(large / long))
	t.TextXAlignment, t.TextTruncate = aligne, Enum.TextTruncate.AtEnd
	t.ZIndex = 3
	t.Parent = parent
	return t
end
local G, M, D = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local function visage(parent: Instance, id: number, x: number, y: number, cote: number, fond: Color3)
	local f = bloc(parent, x, y, cote, cote, fond)
	f.ZIndex = 2
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Size, i.ZIndex = 1, UDim2.fromScale(1, 1), 3
	i.Image = `rbxthumb://type=AvatarHeadShot&id={id}&w=60&h=60`
	i.Parent = f
end

local function remplir(page: Frame, s: Style, texte: string?)
	page:ClearAllChildren()
	local liste: any = nil
	if texte and texte ~= "rate" then
		local ok, res = pcall(HttpService.JSONDecode, HttpService, texte)
		liste = if ok then res else nil
	end
	if not liste or #liste == 0 then
		ecrire(page, if texte == nil then "ON COMPTE..." elseif liste then s.vide else "LE CLASSEMENT\nREVIENT BIENTÔT", 20, 60, L - 40, 160, 20, s.encre, M)
		return
	end
	local y = 0
	for i, l in liste do
		local m = MEDAILLES[i]
		local h = if m then 38 else 27
		local ligne = bloc(page, 12, y, L - 24, h - 3, if m or i % 2 == 0 then s.ligne else nil)
		if m then
			-- une médaille carrée, en gros pixels
			bloc(ligne, 5, 3, 34, 29, m[2])
			local or_ = bloc(ligne, 7, 5, 30, 25, m[1])
			or_.ZIndex = 2
			ecrire(ligne, tostring(i), 7, 5, 32, 25, 20, m[2], M)
			visage(ligne, l.id, 48, 2, 31, m[1])
		else
			ecrire(ligne, tostring(i), 5, 0, 34, h - 3, 17, s.sousCouleur, M)
			visage(ligne, l.id, 53, 1, 22, s.ligne)
		end
		local valeur = s.dire(l.n)
		local nom = ecrire(ligne, l.nom, 88, 0, 232, h - 3, if m then 19 else 17, if l.id == moi.UserId then s.titreCouleur else s.encre, G)
		nom.TextSize = math.max(13, nom.TextSize) -- un nom très long finit par « … » plutôt que d'être illisible
		ecrire(ligne, valeur, L - 24 - 6 - 130, 0, 130, h - 3, if m then 17 else 15, s.valeur, D)
		y += h
	end
end

local function ecran(d: Instance, listes: Instance, t: Fiche.Tableau): RBXScriptConnection
	local s = STYLES[t.quoi]
	local plaque = Instance.new("Part")
	plaque.Name, plaque.Size, plaque.CFrame, plaque.Transparency = "Ecran", Fiche.ecran.taille, t.cadre * Fiche.ecran.centre, 1
	plaque.Anchored, plaque.CanCollide, plaque.CanQuery, plaque.CanTouch, plaque.CastShadow = true, false, false, false, false
	plaque.Parent = d
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.CanvasSize = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(L, H)
	gui.LightInfluence, gui.MaxDistance, gui.ClipsDescendants = 0, 160, true
	gui.Parent = plaque
	ecrire(gui, s.titre, 12, 9, L - 24, 28, 28, s.titreCouleur, M)
	ecrire(gui, s.sous, 12, 38, L - 24, 16, 15, s.sousCouleur, M)
	local page = bloc(gui, 0, 60, L, 304)
	local bas = bloc(gui, 12, H - 45, L - 24, 36, s.moi)
	ecrire(bas, "TOI", 10, 0, 70, 36, 18, s.moiTexte, G)
	local mien = ecrire(bas, "...", 90, 0, L - 24 - 100, 36, 18, s.moiTexte, D)
	local function moiMeme()
		local n = moi:GetAttribute(t.attribut)
		mien.Text = if type(n) ~= "number" then "..." elseif n > 0 or t.quoi == "temps" then s.dire(n) else "PAS ENCORE DE NUIT"
		mien.TextSize = math.min(18, math.floor((L - 124) / #mien.Text))
	end
	local function liste()
		remplir(page, s, listes:GetAttribute(t.quoi) :: string?)
	end
	listes:GetAttributeChangedSignal(t.quoi):Connect(liste)
	moiMeme()
	liste()
	return moi:GetAttributeChangedSignal(t.attribut):Connect(moiMeme)
end

type Poste = { vue: Modeles.Vue, pos: Vector3, allege: boolean }
local postes: { Poste } = {}

-- Presque tout le modèle est immobile : après la première image, on ne déplace plus que ce qui bouge
local function alleger(v: Modeles.Vue)
	local s = v.source
	local bouge = {}
	for _, piste in s.anims.Repos.pistes do
		bouge[piste[1]] = true
	end
	for i = 1, #s.os do
		bouge[i] = bouge[i] or (s.parent[i] > 0 and bouge[s.parent[i]])
	end
	local pieces, os, decale = {}, {}, {}
	for i, p in v.pieces do
		if bouge[v.os[i]] then
			table.insert(pieces, p)
			table.insert(os, v.os[i])
			table.insert(decale, v.decale[i])
		end
	end
	v.pieces, v.os, v.decale = pieces, os, decale
end

local function montrer(lobby: Instance)
	local listes = lobby:WaitForChild("Tableaux", 30)
	if not listes or not lobby.Parent then
		return
	end
	local d = Instance.new("Folder")
	d.Name = "TableauxVus"
	d.Parent = workspace
	local fils = {}
	for i, t in Fiche.liste do
		local v = Modeles.creer(t.modele, d)
		v:placer(t.cadre)
		v:jouer("Repos")
		postes[i] = { vue = v, pos = t.cadre.Position, allege = false }
		fils[i] = ecran(d, listes, t)
	end
	lobby.AncestryChanged:Connect(function()
		if not lobby.Parent and d.Parent then
			table.clear(postes)
			for _, f in fils do
				f:Disconnect()
			end
			d:Destroy()
		end
	end)
end

function Tableaux.commencer()
	workspace.ChildAdded:Connect(function(d)
		if d.Name == "Lobby" then
			montrer(d)
		end
	end)
	local d = workspace:FindFirstChild("Lobby")
	if d then
		montrer(d)
	end
end

function Tableaux.avancer(dt: number, camera: Vector3)
	for _, p in postes do
		if p.allege then
			if (p.pos - camera).Magnitude < PORTEE then
				p.vue:avancer(dt)
			end
		else
			p.vue:avancer(dt)
			alleger(p.vue) -- la première pose vient d'être mise dans le lot, avec toutes les pièces
			p.allege = true
		end
	end
end

return Tableaux
