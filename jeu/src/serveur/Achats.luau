--!strict
-- Les achats en Robux. Roblox envoie un reçu pour chaque paiement : on donne une seule fois ce qu'il contient,
-- et on ne dit « c'est donné » que lorsque c'est gardé. Sinon Roblox renvoie le reçu plus tard.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Produits = require(RS.Jeu.Produits)
local Reseau = require(RS.Jeu.Reseau)
local Chute = require(script.Parent.Chute)
local Memoire = require(script.Parent.Memoire)
local Progres = require(script.Parent.Progres)
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

local Achats = {}

-- Certains pays interdisent les box au hasard payantes. Sans réponse de Roblox, on ne vend pas.
local droits: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function hasardPermis(j: Player): boolean
	if droits[j] == nil then
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, j)
		if not ok then
			return false
		end
		droits[j] = info.ArePaidRandomItemsRestricted == false
	end
	return droits[j]
end

local function utiliser(j: Player): boolean
	if (Memoire.profil(j).credits.Respawn or 0) < 1 or not Chute.aTerre(j) then
		return false
	end
	Memoire.changer(j, { credits = { Respawn = -1 } })
	Chute.revenir(j)
	Progres.envoyer(j)
	return true
end

local function donner(j: Player, nom: string, recu: string)
	local achats = { [recu] = true }
	if nom == "Respawn" then
		Memoire.changer(j, { credits = { Respawn = 1 }, achats = achats })
		if not utiliser(j) then
			-- il s'est relevé pendant le paiement
			Progres.envoyer(j)
			Reseau.a(j, "Message", "Ton respawn est gardé pour la prochaine fois")
		end
	else
		local theme, arme, double = Progres.tirer(j, K.parBox[nom], { achats = achats })
		Reseau.a(j, "Box", nom, theme, arme, double)
		Progres.envoyer(j)
	end
end

function Achats.demander(j: Player, nom: any)
	local p = if type(nom) == "string" then Produits[nom] else nil
	if not p or not Memoire.sur(j) then
		return
	end
	if nom == "Respawn" then
		if not Chute.aTerre(j) or utiliser(j) then
			return
		end
	elseif not hasardPermis(j) then
		Reseau.a(j, "Message", "Cette box n'est pas disponible dans ton pays")
		return
	end
	if p.id ~= 0 then
		MarketplaceService:PromptProductPurchase(j, p.id)
	elseif RunService:IsStudio() then
		donner(j, nom, "essai" .. HttpService:GenerateGUID(false))
	end
end

MarketplaceService.ProcessReceipt = function(info: any): Enum.ProductPurchaseDecision
	local j = Players:GetPlayerByUserId(info.PlayerId)
	if not j or not Memoire.attendre(j) or not Memoire.sur(j) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not Memoire.profil(j).achats[info.PurchaseId] then
		local nom: string? = nil
		for n, p in Produits do
			if p.id ~= 0 and p.id == info.ProductId then
				nom = n
			end
		end
		if not nom then
			warn("Produit inconnu : " .. tostring(info.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		donner(j, nom, info.PurchaseId)
	end
	return if Memoire.sauver(j) or RunService:IsStudio() then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

return Achats
