--!strict
-- Les deux classements du lobby, tous joueurs confondus : le plus de nuits en mode sans fin, et le plus de temps de jeu.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Classement = {}
export type Ligne = { id: number, nom: string, n: number }

local COFFRES = { nuits = "RecordNuits", temps = "TempsJeu" } :: { [string]: string } -- le temps est en secondes
local noms: { [number]: string } = {}

local function coffre(quoi: string): OrderedDataStore?
	-- pendant un essai dans Studio, on ne touche jamais à la vraie sauvegarde du joueur
	if RunService:IsStudio() and workspace:GetAttribute("SansTuto") then
		return nil
	end
	local ok, res = pcall(function()
		return DataStoreService:GetOrderedDataStore(COFFRES[quoi])
	end)
	return if ok then res else nil
end

-- On ne garde que le plus grand
function Classement.noter(quoi: string, j: Player, n: number)
	local d = coffre(quoi)
	if not d or n < 1 then
		return
	end
	local ok, erreur = pcall(function()
		d:UpdateAsync(tostring(j.UserId), function(avant: any)
			return if type(avant) == "number" and avant >= n then nil :: any else n
		end)
	end)
	if not ok and not RunService:IsStudio() then
		warn("Classement non gardé : " .. tostring(erreur))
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
function Classement.lire(quoi: string): { Ligne }?
	local d = coffre(quoi)
	local ok, page = pcall(function()
		return (d :: OrderedDataStore):GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok then
		return nil
	end
	local liste: { Ligne } = {}
	for i, x in page :: { any } do
		local id = tonumber(x.key) or 0
		liste[i] = { id = id, nom = nommer(id), n = x.value }
	end
	return liste
end

return Classement
