--!strict
-- Le trou au pied de l'arbre : on y jette des ressources pour pouvoir construire.
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 384, 208, "LE TROU DES RACINES")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)

	UI.texte(c, "Ton sac", 72, 34, C.rosePale, 8, "milieu")
	UI.texte(c, "Dans le trou", 312, 34, C.rosePale, 8, "milieu")

	-- le trou, au centre
	local tx, ty = 192, 116
	local halo = UI.imageC(c, "halo_rose", tx, ty, 2, 1.4)
	local trou = UI.imageC(c, "trou", tx, ty, 3)
	local anneaux: { any } = {}
	for i = 1, 3 do
		anneaux[i] = UI.imageC(c, "trou_onde", tx, ty, 4)
	end
	Anim.boucle(trou, function(t)
		halo.ImageTransparency = 0.15 + 0.25 * math.sin(t * 2)
		for i, a in anneaux do
			local f = (t * 0.45 + i / 3) % 1
			local l, h = 70 * (1 - f) + 6, 26 * (1 - f) + 2
			a.Size = UDim2.fromOffset(math.floor(l / 2) * 2, math.floor(h / 2) * 2)
			a.ImageTransparency = 0.15 + f * 0.3
		end
		return false
	end)
	UI.lampion(c, tx - 44, 62, 0.5, 3)
	UI.lampion(c, tx + 44, 62, 2.1, 3)

	local COTE = 32
	local gauche: { [string]: any } = {}
	local droite: { [string]: any } = {}

	-- jette tout ce qu'on a de cette ressource ; `ensemble` : le serveur a déjà reçu la demande
	local function jeter(id: string, x: number, y: number, ensemble: boolean?)
		local n = Etat.compte(id)
		if n <= 0 then
			if ensemble then
				return
			end
			Anim.secouer(gauche[id].case.bouton, 2, 0.25)
			return
		end
		if not ensemble then
			Api.actions.Jeter:emettre(id, n)
		end
		for i = 1, math.min(n, 6) do
			local im = UI.imageC(c, "obj_" .. id, x, y, 12)
			local delai = (i - 1) * 0.07
			local dx = math.random(-14, 14)
			Anim.boucle(im, function(t)
				local f = math.clamp((t - delai) / 0.55, 0, 1)
				local e = 1 - f * 0.55
				im.Size = UDim2.fromOffset(18 * e, 18 * e)
				im.Position = UDim2.fromOffset(x + (tx + dx * (1 - f) - x) * f, y + (ty - y) * f - math.sin(f * math.pi) * 52)
				if f >= 1 then
					im:Destroy()
					Particules.eclat(c, tx, ty - 2, 5, "luciole", 24)
					Anim.pulser(trou, 0.12)
					return true
				end
				return false
			end)
		end
	end

	for i, id in Donnees.ordre do
		local col, lig = (i - 1) % 3, (i - 1) // 3
		local x, y = 20 + col * (COTE + 3), 47 + lig * (COTE + 2)
		local k = UI.case(c, x, y, COTE, function()
			jeter(id, x + COTE / 2, y + COTE / 2)
		end)
		UI.objet(k.contenu, "obj_" .. id, COTE / 2, COTE / 2 - 2, 18)
		gauche[id] = { case = k, tx = UI.texte(k.bouton, "", COTE - 2, COTE - 9, C.blanc, 6, "droite", 9) }
		Anim.surgir(k.bouton, 0.45 + (col + lig) * 0.04)

		local b = UI.cadre(c, 262 + col * (COTE + 3) + COTE / 2, y + COTE / 2, COTE, COTE, nil, 3)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		UI.encart(b, 0, 0, COTE, COTE, 1)
		local im = UI.objet(b, "obj_" .. id, COTE / 2, COTE / 2 - 2, 18, 6)
		droite[id] = { b = b, im = im, tx = UI.texte(b, "", COTE - 3, COTE - 10, C.or_, 6, "droite", 9), n = 0 }
		Anim.surgir(b, 0.5 + (col + lig) * 0.04)
	end

	local tout = UI.bouton(c, "TOUT POSER", tx - 62, 168, 124, 24, function()
		for _, id in Donnees.ordre do
			local b = gauche[id].case.bouton
			jeter(id, b.Position.X.Offset, b.Position.Y.Offset, true)
		end
		Api.actions.ToutJeter:emettre()
	end, { style = "vert", icone = "ic_trou", reflet = true, z = 8 })

	UI.repere("tout", tout.cadre)
	UI.foyer = tout.cadre

	local function actualiser()
		local reste = 0
		for id, g in gauche do
			local n = Etat.compte(id)
			reste += n
			g.tx.poser(tostring(n))
			g.tx.couleur(if n > 0 then C.blanc else C.gris)
		end
		tout.actif(reste > 0)
		for id, d in droite do
			local n = Etat.v.trou[id] or 0
			d.im.ImageTransparency = if n > 0 then 0 else 0.7
			d.tx.poser(if n > 0 then tostring(n) else "")
			if n > d.n then
				Anim.apres(d.b, 0.5, function()
					Anim.pulser(d.b, 0.25)
				end)
			end
			d.n = n
		end
	end
	Etat.quand(c, "sac", actualiser)
	Etat.quand(c, "trou", actualiser)
	actualiser()
	return p.fermer
end
