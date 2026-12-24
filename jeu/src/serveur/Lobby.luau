--!strict
-- Le lobby : quatre cercles autour du sakura. On entre dans un cercle pour créer un groupe ou le rejoindre,
-- et la partie part sur un serveur privé dès que le groupe est complet.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Reseau = require(RS.Jeu.Reseau)

local Lobby = { ouvert = false, surPlace = nil :: (() -> ())? }

type Zone = { pos: Vector3, taille: number?, joueurs: { Player }, depart: boolean, texte: TextLabel, disque: Part }
local zones: { Zone } = {}
local dans: { [Player]: Zone } = {}
local dossier: Folder? = nil
local RAYON = 7.5
local LIEUX = { Vector3.new(-23, 16, 44), Vector3.new(23, 16, 44), Vector3.new(-50, 16, 4), Vector3.new(50, 16, 4) }

local function dire(z: Zone)
	local etat = nil
	if z.taille then
		local liste = {}
		for i, j in z.joueurs do
			liste[i] = { nom = j.DisplayName, perso = 1 + j.UserId % 6 }
		end
		etat = { taille = z.taille, joueurs = liste }
	end
	for j, autre in dans do
		if autre == z then
			Reseau.a(j, "Etat", "groupe", if table.find(z.joueurs, j) then etat else nil)
		end
	end
	z.texte.Text = if z.depart then "C'EST PARTI !" elseif z.taille then #z.joueurs .. "/" .. z.taille .. "\nREJOINS LE GROUPE" else "ENTRE POUR CRÉER\nUN GROUPE"
	z.disque.Color = Color3.fromHex(if z.taille then "#ffd84a" else "#ff8cf0")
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
	z.depart, z.taille = false, nil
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
			z.taille = nil
		end
	end
	if j.Parent then
		Reseau.a(j, "Etat", "groupe", nil)
		Reseau.a(j, "Etat", "depart", nil)
		Reseau.a(j, "Fermer")
	end
	dire(z)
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

function Lobby.creer(j: Player, taille: any)
	local z = dans[j]
	if not z or z.taille or type(taille) ~= "number" or taille ~= taille then
		return
	end
	z.taille = math.clamp(math.floor(taille), 1, 6)
	rejoindre(j, z)
end

function Lobby.quitter(j: Player)
	sortir(j)
end

Lobby.oublier = sortir

local function construire()
	local d = Instance.new("Folder")
	d.Name = "Lobby"
	for i, pos in LIEUX do
		local disque = Instance.new("Part")
		disque.Name = "Cercle" .. i
		disque.Shape = Enum.PartType.Cylinder
		disque.Size = Vector3.new(0.3, RAYON * 2, RAYON * 2)
		disque.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		disque.Material, disque.Transparency = Enum.Material.Neon, 0.35
		disque.Anchored, disque.CanCollide, disque.CanQuery = true, false, false
		disque.Parent = d
		for k = 0, 7 do
			local a = k * math.pi / 4
			local bloc = Instance.new("Part")
			bloc.Name = "Pierre"
			bloc.Size = Vector3.new(1.6, if k % 2 == 0 then 3.2 else 1.4, 1.6)
			bloc.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * (RAYON + 1), bloc.Size.Y / 2, math.sin(a) * (RAYON + 1))) * CFrame.Angles(0, -a, 0)
			bloc.Color, bloc.Material = Color3.fromHex(if k % 2 == 0 then "#d8322f" else "#8f88a8"), Enum.Material.SmoothPlastic
			bloc.Anchored, bloc.CanCollide = true, false
			bloc.Parent = d
		end
		local petales = Instance.new("ParticleEmitter")
		petales.Color = ColorSequence.new(Color3.fromHex("#ffd0f3"), Color3.fromHex("#ff9fe0"))
		petales.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		petales.Size = NumberSequence.new(0.5, 0)
		petales.Lifetime, petales.Rate, petales.Speed = NumberRange.new(2, 3), 10, NumberRange.new(2, 4)
		petales.EmissionDirection = Enum.NormalId.Right
		petales.Parent = disque
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(14, 4)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
		gui.MaxDistance = 140
		gui.Parent = disque
		local texte = Instance.new("TextLabel")
		texte.Size, texte.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		texte.Font, texte.TextScaled, texte.TextColor3 = Enum.Font.Arcade, true, Color3.new(1, 1, 1)
		texte.TextStrokeTransparency, texte.TextStrokeColor3 = 0, Color3.fromHex("#2c2442")
		texte.Parent = gui
		zones[i] = { pos = pos, taille = nil, joueurs = {}, depart = false, texte = texte, disque = disque }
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
						if ici.depart or (ici.taille and #ici.joueurs >= ici.taille) then
							Reseau.a(j, "Message", "Ce groupe est complet")
						else
							Reseau.a(j, "Ouvrir", "groupe")
							rejoindre(j, ici)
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
