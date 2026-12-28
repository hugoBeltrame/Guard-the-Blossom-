--!strict
-- Change les joueurs de serveur : tout de suite, et en réessayant tout seul si Roblox refuse.
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local Reseau = require(game:GetService("ReplicatedStorage").Jeu.Reseau)

local Voyage = {}

type Depart = { reste: number, options: TeleportOptions?, rate: (Player) -> () }
local departs: { [Player]: Depart } = {}

local essayer: (groupe: { Player }) -> ()
local function encore(j: Player, attente: number)
	local d = departs[j]
	if not d then
		return
	end
	d.reste -= 1
	if d.reste <= 0 then
		departs[j] = nil
		d.rate(j)
		return
	end
	task.delay(attente, function()
		if departs[j] == d and j.Parent then
			essayer({ j })
		end
	end)
end

function essayer(groupe: { Player })
	local d = departs[groupe[1]]
	local ok, erreur = pcall(function()
		return TeleportService:TeleportAsync(game.PlaceId, groupe, if d then d.options else nil)
	end)
	if not ok then
		warn("Voyage impossible : " .. tostring(erreur))
		for _, j in groupe do
			encore(j, 1.5)
		end
	end
end

TeleportService.TeleportInitFailed:Connect(function(j, resultat, erreur)
	if departs[j] and resultat ~= Enum.TeleportResult.IsTeleporting then
		warn(`Voyage raté ({resultat.Name}) : {erreur}`)
		encore(j, if resultat == Enum.TeleportResult.Flooded then 6 else 1)
	end
end)
Players.PlayerRemoving:Connect(function(j)
	departs[j] = nil
end)

-- `phrase` s'affiche sur un écran d'attente, tout de suite ou après `attente` secondes ; `rate` est appelé si vraiment rien ne marche
function Voyage.partir(groupe: { Player }, phrase: string, options: TeleportOptions?, essais: number, rate: (Player) -> (), attente: number?)
	for _, j in groupe do
		departs[j] = { reste = essais, options = options, rate = rate }
		if attente and attente > 0 then
			task.delay(attente, Reseau.a, j, "Attente", phrase)
		else
			Reseau.a(j, "Attente", phrase)
		end
	end
	if groupe[1] then
		essayer(groupe)
	end
end

return Voyage
