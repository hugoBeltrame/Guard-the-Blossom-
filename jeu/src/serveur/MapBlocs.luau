--!nonstrict
-- La map en brouillon : une seule boîte à la place de chaque maillage. Mêmes noms, tags et attributs
-- que la vraie, pour essayer le jeu quand les maillages ne sont pas encore dans la place.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")

return function(Data)
	local MapBuilder = require(RS.MapBuilder)
	local index = Instance.new("Folder")
	local vus = {}
	for _, pieces in Data.Modeles do
		for _, p in pieces do
			if not vus[p[1]] then
				vus[p[1]] = true
				local b = Instance.new("Part")
				b.Name = p[1]
				b.TopSurface, b.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				b.Parent = index
			end
		end
	end
	local map = MapBuilder.Construire(index)
	index:Destroy()
	assert(#CollectionService:GetTagged("Sakura") > 0, "La map est vide")
	return map
end
