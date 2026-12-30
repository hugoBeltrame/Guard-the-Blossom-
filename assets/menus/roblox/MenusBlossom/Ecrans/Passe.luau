--!strict
-- La passe de saison : vingt niveaux qui se débloquent en jouant. En haut les lots offerts à tous, en bas ceux de la passe.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Offres = require(M.Offres)
local Particules = require(M.Particules)
local Skins = require(M.Skins)
local UI = require(M.UI)
local Vignette = require(M.Vignette)
local C = UI.C
local hex = Color3.fromHex
local S = Offres.saison
local PAR = 5 -- niveaux par page

local function points(): number
	return Etat.v.credits[S.id .. "_points"] or 0
end
local function abonne(): boolean
	return (Etat.v.credits[S.passe] or 0) > 0
end

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 436, 222, S.nom)
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local doigt = menus.tactile
	local total = #S.libre
	local niveau = Offres.niveau(points())

	-- où on en est
	local rond = UI.cadre(c, 12, 30, 34, 20, nil, 3)
	UI.encart(rond, 0, 0, 34, 20, 1)
	local chiffre = UI.texte(rond, "", 17, 6, C.or_, 8, "milieu", 5)
	UI.cadre(c, 50, 36, 202, 9, C.encre, 3)
	local jauge = UI.cadre(c, 51, 37, 0, 7, hex("#f78fbf"), 4)
	local reste = UI.texte(c, "", 151, 38, C.blanc, UI.SERRE, "milieu", 6)

	local page = UI.cadre(c, 0, 54, 436, 138, nil, 3)
	local numero = math.clamp(math.ceil((niveau + 1) / PAR), 1, math.ceil(total / PAR))
	local majs: { () -> () } = {}

	local acheter = UI.bouton(c, "LA PASSE", 264, if doigt then 28 else 30, 160, if doigt then 23 else 20, function()
		Api.actions.AcheterRobux:emettre(S.passe)
	end, { style = "or_", reflet = true, z = 5 })
	local signe = UI.robux(acheter.corps, 0, if doigt then 11 else 10, 11, 8)

	local LC, HC = 72, 56
	local function lot(ou: Frame, x: number, y: number, n: number, prime: boolean, i: number)
		local l: Offres.Lot = (if prime then S.prime else S.libre)[n]
		local o = if l.objet then Skins.objet(l.objet) else nil
		local b = Instance.new("TextButton")
		b.Name, b.Text, b.AutoButtonColor = "Lot", "", false
		b.BackgroundTransparency, b.BorderSizePixel = 1, 0
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position, b.Size = UDim2.fromOffset(x + LC / 2, y + HC / 2), UDim2.fromOffset(LC, HC)
		b.ZIndex = 3
		b.Parent = ou
		local _, bord = UI.bloc(b, 0, 0, LC, HC, C.violet, 1)
		local fen = UI.cadre(b, 2, 2, LC - 4, HC - 4, nil, 2)
		fen.ClipsDescendants = true
		Vignette.decor(fen, LC - 4, HC - 4, if o then o.rang elseif l.box then 4 elseif prime then 3 else 2)
		local place = UI.cadre(fen, 0, 1, LC - 4, HC - 15, nil, 4)
		Anim.apres(place, 0.05 * i, function()
			Vignette.lot(place, ou, l, LC - 4, HC - 15)
		end)
		UI.cadre(fen, 0, HC - 15, LC - 4, 11, C.encre, 6)
		UI.texte(fen, if o then (if o.genre == "skin" then Skins.arme[o.arme :: string] else o.nom) elseif l.box then string.sub(Skins.parBox[l.box].nom, 5) else "Pièces", (LC - 4) / 2, HC - 12, C.blanc, UI.SERRE, "milieu", 7)
		local voile = UI.cadre(b, 2, 2, LC - 4, HC - 4, nil, 12)
		local noir = UI.cadre(voile, 0, 0, LC - 4, HC - 4, C.noir, 1)
		local coche = UI.objet(voile, "ic_coche", (LC - 4) / 2, (HC - 15) / 2, 18, 2)
		local mot = UI.texte(b, "", LC / 2, 4, C.or_, 8, "milieu", 14)
		b.Activated:Connect(function()
			if Etat.v.styles[Offres.marque(prime, n)] then
				return
			elseif n > Offres.niveau(points()) then
				UI.son("clic")
				Anim.secouer(b, 2, 0.2)
			elseif prime and not abonne() then
				Api.actions.AcheterRobux:emettre(S.passe)
			else
				UI.son("clic")
				Api.actions.PrendrePasse:emettre(n, prime)
				Particules.eclat(ou, x + LC / 2, y + HC / 2, 24, "petale", 60)
			end
		end)
		local pret = false
		table.insert(majs, function()
			local pris, ouvert = Etat.v.styles[Offres.marque(prime, n)] == true, n <= Offres.niveau(points())
			pret = ouvert and not pris and (not prime or abonne())
			voile.Visible = pris or not ouvert or prime and not abonne()
			noir.BackgroundTransparency = if pris then 0.4 else 0.62
			coche.Visible = pris
			mot.poser(if pret then "PRENDS !" else "")
			bord(if pret then C.or_ elseif prime then hex("#c9518f") else C.violet)
		end)
		Anim.boucle(b, function(t)
			b.Rotation = if pret then math.sin(t * 8 + n) * 1.6 * math.max(0, math.sin(t * 2 + n)) else 0
			return false
		end)
		Anim.surgir(b, 0.03 * i)
	end

	local fleches: { UI.Bouton } = {}
	local function montrer()
		page:ClearAllChildren()
		table.clear(majs)
		for i = 1, PAR do
			local n = (numero - 1) * PAR + i
			if n > total then
				break
			end
			local x = 32 + (i - 1) * (LC + 3)
			lot(page, x, 0, n, false, i)
			local atteint = n <= Offres.niveau(points())
			UI.cadre(page, x - 2, 65, LC + 3, 4, if atteint then hex("#f78fbf") else C.encre, 2)
			UI.bloc(page, x + LC / 2 - 12, 59, 24, 15, if atteint then hex("#c9518f") else C.nuit2, 3)
			UI.texte(page, tostring(n), x + LC / 2, 63, C.blanc, 8, "milieu", 6)
			lot(page, x, 78, n, true, i + PAR)
		end
		for _, f in majs do
			f()
		end
		if fleches[1] then
			fleches[1].actif(numero > 1)
			fleches[2].actif(numero < math.ceil(total / PAR))
		end
	end
	local function tourner(d: number)
		numero = math.clamp(numero + d, 1, math.ceil(total / PAR))
		montrer()
	end
	fleches[1] = UI.bouton(c, "", 8, 108, 20, 28, function()
		tourner(-1)
	end, { style = "rose", icone = "ic_flecheg", z = 6, petales = false })
	fleches[2] = UI.bouton(c, "", 408, 108, 20, 28, function()
		tourner(1)
	end, { style = "rose", icone = "ic_fleche", z = 6, petales = false })
	menus.onglet = function(d: number): GuiObject
		tourner(d)
		return fleches[if d > 0 then 2 else 1].cadre
	end
	UI.texte(c, "En haut, pour tous. En bas, avec la passe. Joue pour monter !", 218, 201, C.rosePale, UI.SERRE, "milieu")

	local function actualiser()
		local pts = points()
		local n = Offres.niveau(pts)
		chiffre.poser(tostring(n))
		jauge.Size = UDim2.fromOffset(if n >= total then 200 else 200 * (pts % S.pas) / S.pas, 7)
		reste.poser(if n >= total then "SAISON TERMINÉE, BRAVO !" else `{math.floor(pts % S.pas)}/{S.pas} POINTS`)
		local prix = Etat.v.robux[S.passe]
		local a = abonne()
		acheter.cadre.Visible = a or prix ~= nil
		acheter.actif(not a and (prix or 0) > 0)
		signe.Visible = not a and (prix or 0) > 0
		acheter.texte(if a then "PASSE ACTIVE" elseif (prix or 0) > 0 then `LA PASSE {prix}  ` else "BIENTÔT")
		signe.Position = UDim2.fromOffset(80 + (9 + #tostring(prix or 0)) * 4 + 2, if doigt then 11 else 10)
		if n ~= niveau then
			niveau = n
			montrer()
		end
		for _, f in majs do
			f()
		end
	end
	for _, cle in { "credits", "styles", "robux" } do
		Etat.quand(c, cle, actualiser)
	end
	montrer()
	actualiser()
	UI.foyer = fleches[2].cadre
	return p.fermer
end
