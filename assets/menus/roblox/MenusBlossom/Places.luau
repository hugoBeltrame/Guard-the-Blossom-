--!strict
-- Une estrade par place : la photo du joueur s'il est là, une silhouette sombre sinon.
local M = script.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

-- (x, y) : milieu de la rangée. Renvoie la fonction qui met à jour le nombre de places et les joueurs présents.
return function(parent: Instance, x: number, y: number, max: number, largeur: number, z: number): (number, { Etat.Joueur }?) -> ()
	local places: { any } = {}
	for i = 1, max do
		local f = UI.cadre(parent, x, y, 48, 78, nil, z)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		UI.bloc(f, 6, 58, 36, 8, C.encre, 2)
		UI.bloc(f, 7, 58, 34, 6, C.rouge, 3)
		UI.cadre(f, 8, 58, 32, 1, C.orange, 4)
		local vide = UI.imageC(f, "perso_vide", 24, 43, 4)
		local perso = UI.imageC(f, "perso_0_0", 24, 43, 5)
		local photo = Instance.new("ImageLabel")
		photo.BackgroundTransparency = 1
		photo.Position, photo.Size = UDim2.fromOffset(-5, 1), UDim2.fromOffset(58, 58)
		photo.ZIndex = 6
		photo.Parent = f
		local nom = UI.texte(f, "", 24, 69, C.rosePale, 6, "milieu", 6)
		places[i] = { f = f, vide = vide, perso = perso, photo = photo, nom = nom, joueur = nil }
		Anim.boucle(f, function(t)
			local pl = places[i]
			vide.ImageTransparency = 0.1 + 0.1 * math.sin(t * 3 + i)
			-- le petit personnage dessiné attend que la photo soit arrivée
			perso.Visible = pl.joueur ~= nil and not photo.IsLoaded
			return false
		end)
	end

	return function(n: number, joueurs: { Etat.Joueur }?)
		local pas = math.min(56, largeur / n)
		for i, pl in places do
			pl.f.Visible = i <= n
			Anim.vers(pl.f, 0.3, { Position = UDim2.fromOffset(x + (i - (n + 1) / 2) * pas, y) }, Anim.elan)
			local j = joueurs and joueurs[i]
			local id = j and j.id
			if pl.joueur ~= id then
				pl.joueur = id
				pl.vide.Visible = j == nil
				pl.photo.Visible = j ~= nil
				pl.photo.Image = if id then `rbxthumb://type=Avatar&id={id}&w=150&h=150` else ""
				pl.nom.poser(if j then string.sub(j.nom, 1, 8) else "")
				if j then
					Particules.eclat(pl.f, 24, 50, 14, "petale", 30)
				end
			end
		end
	end
end
