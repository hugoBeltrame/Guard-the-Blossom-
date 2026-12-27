--!strict
-- Demande à Roblox les prix en Robux (ils changent selon le pays) et ce que ce joueur a le droit d'acheter.
-- Résultat dans Etat.robux : un prix ; 0 si le produit n'est pas encore en vente ; rien s'il est interdit ici.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Produits = require(RS.Jeu.Produits)
local Api: any = require(script.Parent.Parent:WaitForChild("MenusBlossom"):WaitForChild("Api"))
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

return function()
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, Players.LocalPlayer)
	local hasard = ok and info.ArePaidRandomItemsRestricted == false
	local prix: { [string]: number } = {}
	for nom, p in Produits do
		if K.parBox[nom] and not hasard then
			continue
		end
		if p.id == 0 then
			prix[nom] = if RunService:IsStudio() then p.prix else 0
		else
			local lu, res = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, p.id, Enum.InfoType.Product)
			prix[nom] = if lu and type(res.PriceInRobux) == "number" then res.PriceInRobux else p.prix
		end
	end
	Api.changer("robux", prix)
end
