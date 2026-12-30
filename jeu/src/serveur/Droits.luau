--!strict
-- Ce que Roblox autorise à chaque joueur, selon son pays et son âge. Sans réponse, on refuse.
local PolicyService = game:GetService("PolicyService")

local Droits = {}
local connus: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any

local function lire(j: Player): any
	if not connus[j] then
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, j)
		if not ok then
			return nil
		end
		connus[j] = info
	end
	return connus[j]
end

-- Les box au hasard : comme les pièces s'achètent aussi en Robux, celles à pièces suivent la même règle
function Droits.hasard(j: Player): boolean
	local info = lire(j)
	return info ~= nil and info.ArePaidRandomItemsRestricted == false
end
function Droits.echange(j: Player): boolean
	local info = lire(j)
	return info ~= nil and info.IsPaidItemTradingAllowed == true
end

return Droits
