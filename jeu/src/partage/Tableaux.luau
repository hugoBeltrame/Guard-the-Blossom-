--!strict
-- Les deux tableaux du lobby. Le serveur y met les listes et les murs invisibles, chaque joueur dessine le modèle et les noms.
-- Le plan du modèle est dans assets/compagnons/src/tableaux.py.
export type Tableau = { quoi: string, modele: string, attribut: string, cadre: CFrame }

local function pied(x: number): CFrame
	-- tournés vers l'arrivée, au bord du chemin
	return CFrame.lookAt(Vector3.new(x, 120, 1516), Vector3.new(0, 120, 1538))
end

local Tableaux = {
	liste = {
		{ quoi = "temps", modele = "TableauTemps", attribut = "Temps", cadre = pied(-17) }, -- `attribut` : ce que le joueur a lui-même
		{ quoi = "nuits", modele = "TableauNuits", attribut = "Nuits", cadre = pied(17) },
	} :: { Tableau },
	ecran = { taille = Vector3.new(11, 9.5, 0.05), centre = CFrame.new(0, 6.75, -1.04) },
}

-- Les fleurs et les cailloux du lobby qui seraient dans un tableau
function Tableaux.gene(p: Vector3): boolean
	for _, t in Tableaux.liste do
		local l = t.cadre:PointToObjectSpace(p)
		if math.abs(l.X) < 12.5 and math.abs(l.Z) < 5 then
			return true
		end
	end
	return false
end

return Tableaux
