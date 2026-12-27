--!strict
-- Ce qui se paie en Robux. `id` : le numéro du produit, à lire sur create.roblox.com (Monétisation, Produits développeur).
-- 0 : pas encore créé. Le bouton reste alors caché dans le vrai jeu ; dans Studio, l'achat est imité.
-- `prix` sert seulement si Roblox ne répond pas : le vrai prix est lu sur le produit.
export type Produit = { id: number, prix: number }
return {
	Respawn = { id = 3753445993, prix = 39 },
	BoxDragon = { id = 3753446096, prix = 49 },
	BoxCeleste = { id = 3753446167, prix = 99 },
	BoxCompagnon = { id = 3753687552, prix = 99 },
} :: { [string]: Produit }
