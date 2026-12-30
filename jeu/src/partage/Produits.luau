--!strict
-- Ce qui se paie en Robux. `id` : le numéro du produit, à lire sur create.roblox.com (Monétisation, Produits développeur).
-- 0 : pas encore créé. Le bouton reste alors caché dans le vrai jeu ; dans Studio, l'achat est imité.
-- `prix` sert seulement si Roblox ne répond pas : le vrai prix est lu sur le produit.
export type Produit = { id: number, prix: number }
return {
	Respawn = { id = 3753445993, prix = 39 },
	BoxDragon = { id = 3753446096, prix = 49 },
	BoxCeleste = { id = 3753446167, prix = 99 },
	BoxPremium = { id = 3753687552, prix = 99 },
	-- à créer : ce sont tous des produits développeur ; le serveur retient ceux qui ne s'achètent qu'une fois
	VIP = { id = 3756241753, prix = 249 },
	PackDepart = { id = 3756241760, prix = 79 },
	PiecesDouble = { id = 3756241769, prix = 349 },
	Compagnon2 = { id = 3756241786, prix = 199 },
	Pieces500 = { id = 3756241313, prix = 49 },
	Pieces1500 = { id = 3756241734, prix = 129 },
	Pieces4000 = { id = 3756241744, prix = 299 },
	Boost = { id = 3756241814, prix = 39 },
	SecondeChance = { id = 3756241800, prix = 49 },
	Passe1 = { id = 3756241830, prix = 199 },
} :: { [string]: Produit }
