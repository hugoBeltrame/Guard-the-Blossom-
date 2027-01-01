--!strict
-- Les achats en Robux. Roblox envoie un reçu pour chaque paiement : on donne une seule fois ce qu'il contient,
-- et on ne dit « c'est donné » que lorsque c'est gardé. Sinon Roblox renvoie le reçu plus tard.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Produits = require(RS.Jeu.Produits)
local Reseau = require(RS.Jeu.Reseau)
local Chute = require(script.Parent.Chute)
local Droits = require(script.Parent.Droits)
local Memoire = require(script.Parent.Memoire)
local Progres = require(script.Parent.Progres)
local K: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Skins)

local O: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Offres)

local Achats = { chance = nil :: { ouverte: () -> boolean, attendre: (Player) -> (), utiliser: (Player) -> boolean }? } -- chance : posé par Partie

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
	elseif nom == "SecondeChance" then
		Memoire.changer(j, { credits = { SecondeChance = 1 }, achats = achats })
		if not (Achats.chance and Achats.chance.utiliser(j)) then
			Reseau.a(j, "Message", "Ta seconde chance est gardée pour une prochaine partie")
		end
		Progres.envoyer(j)
	elseif not K.parBox[nom] then
		Progres.article(j, nom, achats)
	else
		local theme, arme, double = Progres.tirer(j, K.parBox[nom], { achats = achats })
		Reseau.a(j, "Box", nom, theme, arme, double)
		Progres.envoyer(j)
	end
end

local ouverte: { [Player]: number } = {} -- fenêtre d'achat déjà à l'écran, jusqu'à quand

function Achats.demander(j: Player, nom: any)
	local p = if type(nom) == "string" then Produits[nom] else nil
	if not p or not Memoire.sur(j) then
		return
	end
	if nom == "Respawn" then
		if not Chute.aTerre(j) or utiliser(j) then
			return
		end
	elseif nom == "SecondeChance" then
		local c = Achats.chance
		if not c or not c.ouverte() or c.utiliser(j) then
			return
		end
		c.attendre(j) -- le temps de payer
	elseif not K.parBox[nom] then
		-- déjà à lui : on ne le revend pas
		if Progres.possede(j, nom) and (nom == O.saison.passe or O.article[nom] and O.article[nom].unique) then
			Reseau.a(j, "Message", "Tu l'as déjà !")
			return
		end
	elseif not Droits.hasard(j) then
		Reseau.a(j, "Message", "Cette box n'est pas disponible dans ton pays")
		return
	end
	if p.id ~= 0 then
		-- deux fenêtres ouvertes de suite feraient payer deux fois un article unique
		if os.clock() < (ouverte[j] or 0) then
			return
		end
		ouverte[j] = os.clock() + 3
		MarketplaceService:PromptProductPurchase(j, p.id)
	elseif RunService:IsStudio() then
		donner(j, nom, "essai" .. HttpService:GenerateGUID(false))
	end
end

Players.PlayerRemoving:Connect(function(j)
	ouverte[j] = nil
end)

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
