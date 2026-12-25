--!strict
-- Ce que le jeu retient d'un joueur d'une fois sur l'autre : pour l'instant, s'il a déjà fait le tuto.
-- Dans Studio, l'accès aux données est souvent fermé : on fait alors comme si c'était la première fois.
local DataStoreService = game:GetService("DataStoreService")

local Memoire = {}
local connus: { [Player]: boolean } = {}

local function coffre(): DataStore?
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("Joueurs")
	end)
	return if ok then res else nil
end

function Memoire.tutoFait(j: Player): boolean
	if connus[j] == nil then
		local fait = false
		local d = coffre()
		if d then
			local ok, res = pcall(function()
				return d:GetAsync("j" .. j.UserId)
			end)
			fait = ok and type(res) == "table" and (res :: any).tuto == true
		end
		connus[j] = connus[j] or fait
	end
	return connus[j]
end

function Memoire.finirTuto(j: Player)
	if connus[j] then
		return
	end
	connus[j] = true
	local d = coffre()
	if d then
		-- on attend la fin : le serveur du tuto ferme dès que le joueur le quitte
		pcall(d.SetAsync, d, "j" .. j.UserId, { tuto = true }, { j.UserId })
	end
end

function Memoire.oublier(j: Player)
	connus[j] = nil
end

return Memoire
