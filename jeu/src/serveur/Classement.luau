--!strict
-- Les meilleures nuits du mode sans fin, tous joueurs confondus.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Classement = {}
export type Ligne = { id: number, nom: string, nuits: number }

local FRAIS = 60 -- secondes avant de relire
local liste: { Ligne } = {}
local lu = -math.huge
local enCours = false
local noms: { [number]: string } = {}

local function coffre(): OrderedDataStore?
	-- pendant un essai dans Studio, on ne touche jamais à la vraie sauvegarde du joueur
	if RunService:IsStudio() and workspace:GetAttribute("SansTuto") then
		return nil
	end
	local ok, res = pcall(function()
		return DataStoreService:GetOrderedDataStore("RecordNuits")
	end)
	return if ok then res else nil
end

function Classement.noter(j: Player, nuits: number)
	local d = coffre()
	if not d or nuits < 1 then
		return
	end
	local ok, erreur = pcall(function()
		d:UpdateAsync(tostring(j.UserId), function(avant: any)
			return if type(avant) == "number" and avant >= nuits then nil :: any else nuits
		end)
	end)
	if ok then
		lu = -math.huge
	elseif not RunService:IsStudio() then
		warn("Record non gardé : " .. tostring(erreur))
	end
end

local function nommer(id: number): string
	if not noms[id] then
		local present = Players:GetPlayerByUserId(id)
		local ok, res = pcall(function()
			return if present then present.Name else Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "?"
		end
		noms[id] = res
	end
	return noms[id]
end

-- Les dix meilleurs ; nil si Roblox ne répond pas
function Classement.lire(): { Ligne }?
	while enCours do
		task.wait(0.1)
	end
	if os.clock() - lu < FRAIS then
		return liste
	end
	enCours = true
	local d = coffre()
	local ok, page = pcall(function()
		return (d :: OrderedDataStore):GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if ok then
		local neuf: { Ligne } = {}
		for i, x in page :: { any } do
			local id = tonumber(x.key) or 0
			neuf[i] = { id = id, nom = nommer(id), nuits = x.value }
		end
		liste, lu = neuf, os.clock()
	end
	enCours = false
	return if ok then liste else nil
end

return Classement
