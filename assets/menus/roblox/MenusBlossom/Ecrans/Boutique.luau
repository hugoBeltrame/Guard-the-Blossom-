--!strict
-- Les améliorations permanentes, achetées avec les pièces. Une famille par onglet.
local M = script.Parent.Parent
local A = require(M.Ameliorations)
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 420, 218, "AMÉLIORATIONS")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	UI.piece(c, 22, 19, 4)
	local solde = UI.texte(c, "", 30, 15, C.or_, 8)

	local page, hauteur = UI.liste(c, 10, 54, 400, 155)
	local onglets: { [string]: UI.Bouton } = {}
	local lignes: { () -> () } = {}

	local function montrer(famille: string)
		Etat.v.famille = famille
		for id, b in onglets do
			b.style(if id == famille then "or_" else "violet")
		end
		page:ClearAllChildren()
		table.clear(lignes)
		local i = 0
		for _, a in A.liste do
			if a.famille == famille then
				local ligne = UI.cadre(page, 0, i * 31, 400, 29, nil, 2)
				i += 1
				UI.encart(ligne, 0, 0, 400, 29, 1)
				UI.texte(ligne, a.nom, 9, 5, C.or_, 8, "gauche", 6)
				UI.texte(ligne, a.texte, 9, 17, C.blanc, 6, "gauche", 6)
				-- un petit carré par niveau
				local crans: { Frame } = {}
				for n = 1, a.max do
					crans[n] = UI.cadre(ligne, 144 + (n - 1) * 8, 6, 6, 6, C.nuit2, 6)
				end
				local effet = UI.texte(ligne, "", 322, 6, C.rosePale, 6, "droite", 6)
				local achat = UI.bouton(ligne, "0", 328, if menus.tactile then 3 else 5, 64, if menus.tactile then 20 else 16, function()
					Api.actions.Acheter:emettre(a.id)
				end, { style = "rose", z = 6 })
				local piece = UI.piece(achat.corps, 10, if menus.tactile then 10 else 8, 8)
				local avant = A.niveau(Etat.v.niveaux, a.id)
				table.insert(lignes, function()
					local n = A.niveau(Etat.v.niveaux, a.id)
					for k, cran in crans do
						cran.BackgroundColor3 = if k <= n then C.vert else C.nuit2
					end
					local prix = A.prix(a.id, n)
					if prix then
						effet.poser((if n > 0 then A.effet(a.id, n) .. " > " else "") .. A.effet(a.id, n + 1))
						achat.texte(tostring(prix))
						achat.actif(Etat.v.pieces >= prix)
					else
						effet.poser(A.effet(a.id, n))
						achat.texte("MAX")
						achat.actif(false)
					end
					piece.Visible = prix ~= nil
					if n > avant then
						Anim.pulser(crans[n], 0.8)
					end
					avant = n
				end)
				Anim.surgir(ligne, 0.05 * i)
			end
		end
		hauteur(i * 31)
		for _, f in lignes do
			f()
		end
	end

	for i, f in A.familles do
		onglets[f.id] = UI.bouton(c, f.nom, 10 + (i - 1) * 67.4, if menus.tactile then 31 else 32, 63, if menus.tactile then 18 else 14, function()
			montrer(f.id)
		end, { style = "violet", taille = 6, petales = false })
	end
	menus.onglet = function(d: number): GuiObject
		local n = 1
		for i, f in A.familles do
			n = if f.id == Etat.v.famille then i else n
		end
		local id = A.familles[(n - 1 + d) % #A.familles + 1].id
		montrer(id)
		return onglets[id].cadre
	end
	local function actualiser()
		solde.poser(tostring(Etat.v.pieces))
		for _, f in lignes do
			f()
		end
	end
	Etat.quand(c, "pieces", actualiser)
	Etat.quand(c, "niveaux", actualiser)
	montrer(Etat.v.famille)
	UI.foyer = onglets[Etat.v.famille].cadre
	actualiser()
	return p.fermer
end
