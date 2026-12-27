--!strict
-- Ce que le grand bandeau écrit pour chaque boss, ses couleurs (claire, vive, sombre),
-- et comment cadrer son modèle : grossissement, place sur la largeur de l'écran, et de combien le monter.
export type Chef = { haut: string, bas: string, sous: string, clair: Color3, vif: Color3, sombre: Color3, zoom: number, x: number, y: number }
local hex = Color3.fromHex
local function chef(haut: string, bas: string, sous: string, clair: string, vif: string, sombre: string, zoom: number?, x: number?, y: number?): Chef
	return { haut = haut, bas = bas, sous = sous, clair = hex(clair), vif = hex(vif), sombre = hex(sombre), zoom = zoom or 1.45, x = x or 0.74, y = y or 0 }
end

return {
	Phalene = chef("LA PHALÈNE", "GÉANTE", "Ses ailes cachent la lune", "#ffd0f3", "#c07bff", "#4a1f8a", 1.15, 0.85, 0.05),
	PhaleneSang = chef("LA PHALÈNE", "DE SANG", "Quand la lune devient rouge", "#ffc4bc", "#e8283c", "#5c0f24", 1.15, 0.85, 0.05),
	Tisseuse = chef("LA GRANDE", "TISSEUSE", "Sa toile bloque tes tourelles", "#ffd6fb", "#e85ccf", "#3b1a5e"),
	Shogun = chef("LE", "SHOGUN", "Mante en armure, il ne recule jamais", "#ffe9a8", "#e0301e", "#5c1210", 1.3, 0.77),
	Reine = chef("LA", "REINE", "Elle appelle ses frelons", "#fff0a0", "#f6a51f", "#6b3208"),
	VerLotus = chef("LE VER", "LOTUS", "Une fleur géante qui a très faim", "#ffd6fb", "#ff6fc0", "#5a1a4e", 1.15, 0.76, -0.03),
	Lucane = chef("LE LUCANE", "DAIMYO", "Il a planté son étendard chez toi", "#ffe9a8", "#3f7be8", "#14224f", 1.2, 0.77),
	Ryu = chef("LE DRAGON", "RYU", "Le tout dernier gardien de la nuit", "#d8ffe9", "#2fbf8f", "#0f3a44", 1.32, 0.77, 0.04),
	Colosse = chef("LE", "COLOSSE", "Des racines, une colline qui marche", "#ffd9a0", "#ff7a2a", "#3d1c14", 1, 0.78, 0.1),
} :: { [string]: Chef }
