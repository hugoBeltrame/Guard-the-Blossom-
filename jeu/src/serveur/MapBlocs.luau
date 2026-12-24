--!nonstrict
-- La map en simples Parts, à partir de MapDataBlocs. Mêmes noms, tags et attributs que MapBuilder,
-- pour que l'animation et la cendre marchent pareil.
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
