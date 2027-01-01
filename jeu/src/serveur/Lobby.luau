--!strict
-- Le lobby : quatre cercles sur l'île volante, et un cinquième pour le tuto. On entre dans un cercle pour créer un groupe ou le rejoindre,
-- et la partie part sur un serveur privé cinq secondes après que le groupe est complet.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Reseau = require(RS.Jeu.Reseau)
local Cercle = require(script.Parent.Cercle)
local Ile = require(script.Parent.Ile)
local Memoire = require(script.Parent.Memoire)
local Tableaux = require(script.Parent.Tableaux)
local Troc = require(script.Parent.Troc)
local Voyage = require(script.Parent.Voyage)
local Donnees: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Donnees)

local Lobby = { ouvert = false, surPlace = nil :: ((string) -> ())? }

type Place = { cadre: Frame, ombre: Frame, photo: ImageLabel }
type Zone = { pos: Vector3, taille: number?, amis: boolean, -- amis : réservé aux amis du premier joueur
	mode: string, -- la difficulté choisie (voir Donnees.modes)
	joueurs: { Player }, depart: boolean,
	compte: number?, tour: number, -- secondes avant le départ, quand le groupe est complet ; numéro de ce compte à rebours
	 texte: TextLabel, places: { Place }, colorer: (boolean) -> (), tuto: boolean }
local zones: { Zone } = {}
local dans: { [Player]: Zone } = {}
local dossier: Folder? = nil
local RAYON = 8.5
local ATTENTE = 5 -- secondes entre le groupe complet et le départ

local function dire(z: Zone)
	if z.tuto then
		return
	end
	local etat = nil
	if z.taille then
		local liste = {}
		for i, j in z.joueurs do
			liste[i] = { nom = j.DisplayName, perso = 1 + j.UserId % 6, id = j.UserId }
		end
		etat = { taille = z.taille, joueurs = liste, amis = z.amis, mode = z.mode }
	end
	for j, autre in dans do
		if autre == z then
			local dedans = table.find(z.joueurs, j) ~= nil
			Reseau.a(j, "Etat", "groupe", if dedans then etat else nil)
			Reseau.a(j, "Etat", "depart", if dedans then z.compte else nil)
		end
	end
	if z.depart then
		z.texte.Text = "C'EST PARTI !"
	elseif z.compte then
		z.texte.Text = `DÉPART DANS\n{z.compte}`
	elseif z.taille then
		local n = #z.joueurs
		z.texte.Text = `{n} {if n > 1 then "JOUEURS" else "JOUEUR"} SUR {z.taille}\n{Donnees.mode[z.mode].nom}{if z.amis then " - AMIS" else ""}`
	else
		z.texte.Text = "CRÉER\nUN GROUPE"
	end
	-- en haut le texte, dessous une estrade par place : la photo de ceux qui sont là, une ombre pour les autres
	z.texte.Position, z.texte.Size = UDim2.fromScale(0, if z.taille then 0.12 else 0.46), UDim2.fromScale(1, if z.taille then 0.36 else 0.54)
	for i, p in z.places do
		local n = z.taille or 0
		p.cadre.Visible = i <= n
		p.cadre.Position = UDim2.fromScale(0.5 + (i - (n + 1) / 2) * 0.165, 1)
		local j = z.joueurs[i]
		p.ombre.Visible = j == nil
		p.photo.Image = if j then `rbxthumb://type=Avatar&id={j.UserId}&w=150&h=150` else ""
	end
	z.colorer(z.taille ~= nil)
end

-- Le voyage a raté pour de bon : on retrouve le lobby
function Lobby.revenir(j: Player)
	Reseau.a(j, "Lobby", false, true)
	Reseau.a(j, "Message", "Le départ a raté, réessaie !")
end

local function partir(z: Zone)
	z.depart = true
	dire(z)
	local groupe = table.clone(z.joueurs)
	for _, j in groupe do
		Troc.quitter(j)
	end
	if RunService:IsStudio() then
		-- Studio ne sait pas changer de serveur : la partie se joue sur place
		if Lobby.surPlace then
			Lobby.surPlace(z.mode)
		end
		return
	end
	-- le serveur de la partie doit retrouver les derniers achats
	for _, j in groupe do
		task.spawn(Memoire.sauver, j)
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false) -- un nouvel identifiant crée un serveur privé
	options:SetTeleportData({ joueurs = #groupe, mode = z.mode })
	-- plus de compte à rebours : Roblox met déjà quelques secondes à ouvrir le serveur
	Voyage.partir(groupe, "La partie se prépare", options, 4, Lobby.revenir)
	z.depart, z.taille, z.amis, z.mode = false, nil, false, "facile"
	table.clear(z.joueurs)
	dire(z)
end

-- Le groupe est complet : cinq secondes pour se préparer. Si quelqu'un sort du cercle, tout s'arrête.
local function compter(z: Zone)
	z.tour += 1
	local tour = z.tour
	for n = ATTENTE, 1, -1 do
		z.compte = n
		dire(z)
		task.wait(1)
		if z.tour ~= tour or z.compte ~= n then
			return
		end
	end
	z.compte = nil
	partir(z)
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
		if z.compte then
			z.compte = nil
			for _, autre in z.joueurs do
				Reseau.a(autre, "Message", `{j.DisplayName} est sorti : le départ est annulé`)
			end
		end
		if #z.joueurs == 0 then
			z.taille, z.amis, z.mode = nil, false, "facile"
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
			task.spawn(compter, z)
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

function Lobby.creer(j: Player, taille: any, amis: any, mode: any)
	local z = dans[j]
	if not z or z.tuto or z.taille or type(taille) ~= "number" or taille ~= taille then
		return
	end
	if type(mode) ~= "string" or not Donnees.mode[mode] then
		mode = "facile"
	end
	-- celui qui crée le groupe doit avoir débloqué la difficulté ; ses amis peuvent le suivre
	if Memoire.profil(j).fini < Donnees.verrou(mode) then
		Reseau.a(j, "Message", "Finis d'abord la difficulté d'avant")
		return
	end
	z.taille = math.clamp(math.floor(taille), 1, 6)
	z.amis = amis == true
	z.mode = mode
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

local function bloc(parent: Instance, x: number, y: number, l: number, h: number, couleur: string): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.fromHex(couleur)
	f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(l, h)
	f.Parent = parent
	return f
end

local function place(parent: Instance): Place
	local cadre = bloc(parent, 0, 1, 0.155, 0.46, "#000000")
	cadre.AnchorPoint, cadre.BackgroundTransparency = Vector2.new(0.5, 1), 1
	bloc(cadre, 0, 0.84, 1, 0.16, "#1a0f2e")
	bloc(cadre, 0.03, 0.85, 0.94, 0.13, "#d92b2b")
	bloc(cadre, 0.03, 0.85, 0.94, 0.03, "#ff9d3c")
	local ombre = bloc(cadre, 0, 0, 1, 0.84, "#000000")
	ombre.BackgroundTransparency = 1
	bloc(ombre, 0.27, 0.12, 0.46, 0.3, "#3d3166")
	bloc(ombre, 0.2, 0.42, 0.6, 0.34, "#3d3166")
	bloc(ombre, 0.32, 0.76, 0.36, 0.24, "#3d3166")
	local photo = Instance.new("ImageLabel")
	photo.BackgroundTransparency, photo.ScaleType = 1, Enum.ScaleType.Fit
	photo.AnchorPoint = Vector2.new(0.5, 1)
	photo.Position, photo.Size = UDim2.fromScale(0.5, 0.95), UDim2.fromScale(1.6, 0.95)
	photo.Parent = cadre
	return { cadre = cadre, ombre = ombre, photo = photo }
end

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
		gui.Size = UDim2.fromScale(15, 8.5)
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
		local places = {}
		for n = 1, if tuto then 0 else 6 do
			places[n] = place(gui)
		end
		zones[i] = { pos = pos, taille = nil, amis = false, mode = "facile", joueurs = {}, depart = false, tour = 0, texte = texte, places = places, colorer = colorer, tuto = tuto }
		dire(zones[i])
	end
	Tableaux.poser(d)
	d.Parent = workspace
	dossier = d
end

function Lobby.ouvrir()
	Lobby.ouvert, Troc.ouvert = true, true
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
	Troc.fermer()
	Tableaux.oublier()
	table.clear(dans)
	table.clear(zones)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
end

return Lobby
