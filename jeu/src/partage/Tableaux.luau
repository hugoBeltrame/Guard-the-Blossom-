--!strict
-- Les deux tableaux du lobby. Le serveur y met les listes et les murs invisibles, chaque joueur dessine le modèle et les noms.
-- Le plan du modèle est dans assets/compagnons/src/tableaux.py.
export type Tableau = { quoi: string, modele: string, attribut: string, cadre: CFrame }

local CENTRE = Vector3.new(0, 120, 1500)
local function pied(x: number): CFrame
	-- contre la barrière de l'arrivée, qui est ronde : tournés vers le milieu de l'île
	local z = math.sqrt(51.5 ^ 2 - x ^ 2)
	return CFrame.lookAt(CENTRE + Vector3.new(x, 0, z), CENTRE)
end

local Tableaux = {
	liste = {
		{ quoi = "temps", modele = "TableauTemps", attribut = "Temps", cadre = pied(-18) }, -- `attribut` : ce que le joueur a lui-même
		{ quoi = "nuits", modele = "TableauNuits", attribut = "Nuits", cadre = pied(18) },
	} :: { Tableau },
	ecran = { taille = Vector3.new(11, 9.5, 0.05), centre = CFrame.new(0, 6.75, -1.04) },
}

-- Ce qui serait dans un tableau, ou assez gros pour cacher ses noms. `haut` : arbres, buissons et cailloux
function Tableaux.gene(p: Vector3, haut: boolean): boolean
	for _, t in Tableaux.liste do
		local l = t.cadre:PointToObjectSpace(p)
		if math.abs(l.X) < 12.5 and l.Z < 5 and l.Z > (if haut then -10 else -4) then
			return true
		end
	end
	return false
end

return Tableaux
