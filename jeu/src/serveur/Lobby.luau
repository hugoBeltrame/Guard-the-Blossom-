--!strict
-- Le lobby : quatre cercles sur l'île volante, et un cinquième pour le tuto. On entre dans un cercle pour créer un groupe ou le rejoindre,
-- et la partie part sur un serveur privé dès que le groupe est complet.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Reseau = require(RS.Jeu.Reseau)
local Cercle = require(script.Parent.Cercle)
local Ile = require(script.Parent.Ile)
local Memoire = require(script.Parent.Memoire)

local Lobby = { ouvert = false, surPlace = nil :: (() -> ())? }

type Zone = { pos: Vector3, taille: number?, amis: boolean, -- amis : réservé aux amis du premier joueur
	joueurs: { Player }, depart: boolean, texte: TextLabel, colorer: (boolean) -> (), tuto: boolean }
local zones: { Zone } = {}
local dans: { [Player]: Zone } = {}
local dossier: Folder? = nil
local RAYON = 8.5

local function dire(z: Zone)
	if z.tuto then
		return
	end
	local etat = nil
	if z.taille then
		local liste = {}
		for i, j in z.joueurs do
			liste[i] = { nom = j.DisplayName, perso = 1 + j.UserId % 6 }
		end
		etat = { taille = z.taille, joueurs = liste, amis = z.amis }
	end
	for j, autre in dans do
		if autre == z then
			Reseau.a(j, "Etat", "groupe", if table.find(z.joueurs, j) then etat else nil)
		end
	end
	if z.depart then
		z.texte.Text = "C'EST PARTI !"
	elseif z.taille then
		local n = #z.joueurs
		z.texte.Text = `{n} {if n > 1 then "JOUEURS" else "JOUEUR"} SUR {z.taille}\n{if z.amis then "AMIS SEULEMENT" else "REJOINS-LES"}`
	else
		z.texte.Text = "CRÉER\nUN GROUPE"
	end
	z.colorer(z.taille ~= nil)
end

local function partir(z: Zone)
	z.depart = true
	dire(z)
	for n = 3, 1, -1 do
		for _, j in z.joueurs do
			Reseau.a(j, "Etat", "depart", n)
		end
		task.wait(1)
		if #z.joueurs < (z.taille or 0) then
			z.depart = false
			for _, j in z.joueurs do
				Reseau.a(j, "Etat", "depart", nil)
			end
			dire(z)
			return
		end
	end
	local groupe = table.clone(z.joueurs)
	if RunService:IsStudio() then
		-- Studio ne sait pas changer de serveur : la partie se joue sur place
		if Lobby.surPlace then
			Lobby.surPlace()
		end
		return
	end
	-- le serveur de la partie doit retrouver les derniers achats
	for _, j in groupe do
		task.spawn(Memoire.sauver, j)
	end
	task.wait(0.5)
	local ok, erreur = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ReservedServerId = HttpService:GenerateGUID(false) -- un nouvel identifiant crée un serveur privé
		options:SetTeleportData({ joueurs = #groupe })
		TeleportService:TeleportAsync(game.PlaceId, groupe, options)
	end)
	if not ok then
		warn("Départ du groupe impossible : " .. tostring(erreur))
		for _, j in groupe do
			Reseau.a(j, "Message", "Le départ a raté, réessaie !")
			Reseau.a(j, "Etat", "depart", nil)
		end
	end
	z.depart, z.taille, z.amis = false, nil, false
	table.clear(z.joueurs)
	dire(z)
end

local function sortir(j: Player)
	local z = dans[j]
	if not z then
		return
	end
	dans[j] = nil
	local i = table.find(z.joueurs, j)
	if i then
		table.remove(z.joueurs, i)
		if #z.joueurs == 0 then
			z.taille, z.amis = nil, false
		end
	end
	if j.Parent then
		Reseau.a(j, "Etat", "groupe", nil)
		Reseau.a(j, "Etat", "depart", nil)
		Reseau.a(j, "Fermer")
	end
	dire(z)
end

-- Un appel par paire de joueurs suffit ; si Roblox ne répond pas, on refuse
local amities: { [string]: boolean } = {}
local function sontAmis(a: Player, b: Player): boolean
	local cle = math.min(a.UserId, b.UserId) .. "_" .. math.max(a.UserId, b.UserId)
	if amities[cle] == nil then
		local ok, res = pcall(a.IsFriendsWithAsync, a, b.UserId)
		if not ok then
			return false
		end
		amities[cle] = res
	end
	return amities[cle]
end

local function rejoindre(j: Player, z: Zone)
	if z.taille and #z.joueurs < z.taille and not z.depart and not table.find(z.joueurs, j) then
		table.insert(z.joueurs, j)
		dire(z)
		if #z.joueurs == z.taille then
			task.spawn(partir, z)
		end
	end
end

-- Un joueur entre dans un cercle où un groupe attend
local function essayer(j: Player, z: Zone)
	local chef = z.joueurs[1]
	if not z.taille or z.depart or #z.joueurs >= z.taille then
		Reseau.a(j, "Message", "Ce groupe est complet")
		return
	end
	if z.amis and chef and chef ~= j and not sontAmis(j, chef) then
		if dans[j] == z then
			Reseau.a(j, "Message", "Groupe réservé aux amis de " .. chef.DisplayName)
		end
		return
	end
	-- la réponse a pu prendre du temps : tout a pu changer
	if dans[j] ~= z or z.joueurs[1] ~= chef then
		return
	end
	rejoindre(j, z)
end

function Lobby.creer(j: Player, taille: any, amis: any)
	local z = dans[j]
	if not z or z.tuto or z.taille or type(taille) ~= "number" or taille ~= taille then
		return
	end
	z.taille = math.clamp(math.floor(taille), 1, 6)
	z.amis = amis == true
	rejoindre(j, z)
	-- ceux qui choisissaient aussi dans ce cercle
	for autre, ou in table.clone(dans) do
		if ou == z and autre ~= j then
			Reseau.a(autre, "Fermer")
			task.spawn(essayer, autre, z)
		end
	end
end

function Lobby.quitter(j: Player)
	sortir(j)
end

Lobby.oublier = sortir

local function construire()
	local d = Instance.new("Folder")
	d.Name = "Lobby"
	local plan = Ile(d)
	local lieux = table.clone(plan.cercles)
	table.insert(lieux, plan.tuto)
	for i, pos in lieux do
		local tuto = i == #lieux
		local dalle, colorer = Cercle(d, pos, "Cercle" .. i, tuto)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(13, 4.6)
		gui.LightInfluence, gui.MaxDistance = 0, 160
		local repere = Instance.new("Attachment")
		repere.Parent = dalle
		repere.WorldPosition = pos + Vector3.new(0, if tuto then 5.5 elseif i <= 2 then 11 else 16, 0)
		gui.Parent = repere
		local texte = Instance.new("TextLabel")
		texte.Size, texte.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		texte.Font, texte.TextScaled, texte.TextColor3 = Enum.Font.Arcade, true, Color3.new(1, 1, 1)
		texte.TextStrokeTransparency, texte.TextStrokeColor3 = 0, Color3.fromHex("#2c2442")
		texte.Text = "APPRENDRE\nÀ JOUER"
		texte.Parent = gui
		zones[i] = { pos = pos, taille = nil, amis = false, joueurs = {}, depart = false, texte = texte, colorer = colorer, tuto = tuto }
		dire(zones[i])
	end
	d.Parent = workspace
	dossier = d
end

function Lobby.ouvrir()
	Lobby.ouvert = true
	construire()
	task.spawn(function()
		while Lobby.ouvert do
			for _, j in Players:GetPlayers() do
				local c = j.Character
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				local ici = nil
				if r then
					for _, z in zones do
						if ((r.Position - z.pos) * Vector3.new(1, 0, 1)).Magnitude < RAYON and math.abs(r.Position.Y - z.pos.Y) < 8 then
							ici = z
						end
					end
				end
				if ici ~= dans[j] then
					sortir(j)
					if ici then
						dans[j] = ici
						if ici.tuto then
							Reseau.a(j, "Ouvrir", "tuto")
						elseif ici.taille or ici.depart then
							task.spawn(essayer, j, ici)
						else
							Reseau.a(j, "Ouvrir", "groupe")
						end
					end
				end
			end
			task.wait(0.25)
		end
	end)
end

function Lobby.fermer()
	Lobby.ouvert = false
	table.clear(dans)
	table.clear(zones)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
end

return Lobby
