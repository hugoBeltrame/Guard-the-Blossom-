--!strict
-- Les deux seuls passages entre le serveur et les joueurs.
--   serveur : Reseau.tous("Annonce", "nuit", 3) ; Reseau.a(joueur, "Gain", "bois", 3) ; Reseau.quand("Frapper", function(joueur, ...) end)
--   client  : Reseau.demander("Frapper", direction) ; Reseau.quand("Annonce", function(genre, n) end)
local RunService = game:GetService("RunService")

local Reseau = {}
local serveur = RunService:IsServer()

local function passage(classe: string, nom: string): any
	if serveur then
		local r = Instance.new(classe)
		r.Name = nom
		r.Parent = script
		return r
	end
	return script:WaitForChild(nom)
end

local evt: RemoteEvent = passage("RemoteEvent", "Evenements")
local effets: UnreliableRemoteEvent = passage("UnreliableRemoteEvent", "Effets")
local ecoutes: { [string]: (...any) -> () } = {}

function Reseau.quand(nom: string, fn: (...any) -> ())
	ecoutes[nom] = fn
end

if serveur then
	evt.OnServerEvent:Connect(function(joueur: Player, nom: any, ...: any)
		local fn = if type(nom) == "string" then ecoutes[nom] else nil
		if fn then
			fn(joueur, ...)
		end
	end)
else
	local function recevoir(nom: string, ...: any)
		local fn = ecoutes[nom]
		if fn then
			fn(...)
		end
	end
	evt.OnClientEvent:Connect(recevoir)
	effets.OnClientEvent:Connect(recevoir)
end

function Reseau.a(joueur: Player, nom: string, ...: any)
	evt:FireClient(joueur, nom, ...)
end
function Reseau.tous(nom: string, ...: any)
	evt:FireAllClients(nom, ...)
end
-- Petits effets visuels : tant pis si l'un d'eux se perd
function Reseau.effet(nom: string, ...: any)
	effets:FireAllClients(nom, ...)
end
function Reseau.demander(nom: string, ...: any)
	evt:FireServer(nom, ...)
end

return Reseau
