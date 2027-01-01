--!strict
-- Retrouve l'objet, la famille et les mesures d'un modèle à partir de son nom ("FourmiBraise" -> Fourmi, rang 2).
local Index: any = require(script.Parent.Parent:WaitForChild("Modeles"):WaitForChild("Index"))

export type Fiche = {
	id: string,
	objet: string,
	famille: string,
	rang: number,
	taille: Vector3,
	bas: number,
	vole: boolean,
	boss: boolean,
	geste: string?,
	anims: { [string]: { duree: number, impacts: { number }?, vitesse: number?, bascule: number? } },
	modeles: { string }, -- tous les niveaux de l'objet, dans l'ordre
}

local fiches: { [string]: Fiche } = {}
for objet, o in Index do
	local modeles = {}
	for nom, m in o.modeles do
		modeles[m.rang] = nom
	end
	for nom, m in o.modeles do
		fiches[nom] = {
			id = nom, objet = objet, famille = o.famille, rang = m.rang, taille = m.taille, bas = m.bas,
			vole = o.vole == true, boss = o.boss == true or objet == "Phalene", geste = o.geste, anims = o.anims, modeles = modeles,
		}
	end
end

return fiches
