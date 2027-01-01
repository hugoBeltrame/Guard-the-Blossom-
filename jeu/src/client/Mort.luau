--!strict
-- Un joueur tombe : son double joue la chute, part en pixels, et un bouton de fleur garde sa place.
-- Le bouton pousse pendant tout le décompte : quand il est prêt, le joueur revient.
-- Il revient : une grande fleur sort de terre, s'ouvre, et il en bondit. Les animations viennent de Blender (assets/joueur).
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local RS = game:GetService("ReplicatedStorage")
local Catalogue = require(RS.Jeu.Catalogue)
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Pantin = require(script.Parent.Pantin)
local Sons = require(script.Parent.Sons)
local S: any = require(StarterPlayer.StarterPlayerScripts.MenusBlossom.Styles)

local Mort = {}
local moi = Players.LocalPlayer

local dossier = Instance.new("Folder")
dossier.Name = "Pixels"
dossier.Parent = workspace

local ROSES = { "#d768c4", "#ff9fe0", "#ffd0f3" }
local function teinte(j: Player?): any
	local s = if j then S.porte(j, "fleur") else nil
	return if s then { id = s.id, tons = s.tons, brille = s.brille, selon = { ["#d768c4"] = 1, ["#ff9fe0"] = 2, ["#ffd0f3"] = 3 } } else nil
end
local function ton(j: Player?, n: number): Color3
	local s = if j then S.porte(j, "fleur") else nil
	return Color3.fromHex(if s then s.tons[n] else ROSES[n])
end

local function solSous(corps: Model, r: BasePart): Vector3
	local params = RaycastParams.new()
	local exclus: { Instance } = { dossier, corps }
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	params.FilterDescendantsInstances = exclus
	local x = workspace:Raycast(r.Position + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), params)
	local h = corps:FindFirstChildOfClass("Humanoid")
	return if x then x.Position else r.Position - Vector3.new(0, (if h then h.HipHeight else 2) + r.Size.Y / 2, 0)
end

local function devant(r: BasePart): Vector3
	local v = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	return if v.Magnitude > 0.05 then v.Unit else -Vector3.zAxis
end

function Mort.cacher(corps: Model, oui: boolean)
	corps:SetAttribute("Cache", if oui then true else nil) -- son arme, sa trace et son titre suivent
	local n = if oui then 1 else 0
	for _, d in corps:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = n
		end
	end
end

------------------------------------------------------------ la chute, puis les pixels
type Pixel = { part: Part, de: Vector3, saut: Vector3, depart: number, tour: number, rayon: number }
type Chute = { joueur: Player, pantin: Pantin.Pantin?, corps: Model, t: number, haut: number, sol: Vector3, cadre: CFrame, pixels: { Pixel }? }
local chutes: { [Player]: Chute } = {}

local DUREE_CHUTE = 2.45 -- l'animation de Blender dure 2,6 s ; les pixels partent juste avant qu'elle s'arrête
local COTE, MAX, VOL = 0.5, 170, 1.15
local COEUR = Vector3.new(0, 2.7, 0) -- le coeur du bouton, au-dessus du sol

local function arreterChute(j: Player)
	local x = chutes[j]
	if x then
		if x.pantin then
			x.pantin:detruire()
		end
		for _, p in x.pixels or {} do
			p.part:Destroy()
		end
		chutes[j] = nil
	end
end

local function tomber(j: Player, corps: Model)
	arreterChute(j)
	local r = corps:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return
	end
	local h = corps:FindFirstChildOfClass("Humanoid")
	local pied = r.Position.Y - (if h then h.HipHeight else 2) - r.Size.Y / 2
	local sol = solSous(corps, r)
	local pantin = Pantin.creer(corps, dossier)
	Mort.cacher(corps, true)
	chutes[j] = {
		joueur = j, pantin = pantin, corps = corps, t = 0, haut = math.max(0, pied - sol.Y), sol = sol,
		cadre = CFrame.lookAlong(sol, devant(r)), pixels = nil,
	}
	Sons.jouer("joueur_touche", r.Position, 1)
end

local function eclater(x: Chute)
	local pixels: { Pixel } = {}
	local pantin = x.pantin
	if pantin then
		local tous: { { cf: CFrame, couleur: Color3, taille: Vector3 } } = {}
		for _, m in pantin:pieces() do
			local n = Vector3.new(math.max(1, math.round(m.Size.X / COTE)), math.max(1, math.round(m.Size.Y / COTE)), math.max(1, math.round(m.Size.Z / COTE)))
			local pas = m.Size / n
			for a = 1, n.X do
				for b = 1, n.Y do
					for c = 1, n.Z do
						table.insert(tous, {
							cf = m.CFrame * CFrame.new((a - 0.5) * pas.X - m.Size.X / 2, (b - 0.5) * pas.Y - m.Size.Y / 2, (c - 0.5) * pas.Z - m.Size.Z / 2),
							couleur = m.Color, taille = pas,
						})
					end
				end
			end
		end
		local garde = math.min(1, MAX / math.max(1, #tous))
		for i, q in tous do
			if math.floor(i * garde) == math.floor((i - 1) * garde) then
				continue
			end
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material, p.Size, p.CFrame = Enum.Material.SmoothPlastic, q.taille, q.cf
			-- un pixel sur trois prend la couleur de sa fleur
			p.Color = if i % 3 == 0 then ton(x.joueur, 1 + i % 3 + math.random(0, 2)) else q.couleur
			p.Parent = dossier
			local plat = (q.cf.Position - x.sol) * Vector3.new(1, 0, 1)
			table.insert(pixels, {
				part = p, de = q.cf.Position, saut = Vector3.new(math.random() - 0.5, 0.9 + math.random() * 0.9, math.random() - 0.5) * 2.2,
				depart = math.min(0.55, plat.Magnitude * 0.09) + math.random() * 0.25, tour = math.atan2(plat.Z, plat.X), rayon = plat.Magnitude,
			})
		end
		pantin:detruire()
		x.pantin = nil
	end
	x.pixels = pixels
	Sons.jouer("casse_pierre", x.sol, 0.7)
	Effets.eclats(x.sol + Vector3.new(0, 1, 0), ton(x.joueur, 2), 10, 26)
end

local function avancerChute(j: Player, x: Chute, dt: number)
	local avant = x.t
	x.t += dt
	local pantin = x.pantin
	if pantin and x.t < DUREE_CHUTE then
		-- touché en l'air : il retombe d'abord au sol
		local y = math.max(0, x.haut - 45 * x.t * x.t)
		pantin:poser(x.cadre + Vector3.new(0, y, 0), "Mort", x.t, pantin.depart, 1 - math.min(1, x.t / 0.12))
		if avant < 1 and x.t >= 1 then -- les genoux
			Sons.jouer("casse_bois", x.sol, 0.5)
			Effets.eclats(x.sol + Vector3.new(0, 0.3, 0), Color3.fromHex("#8fcf3c"), 6, 16)
		elseif avant < 2.25 and x.t >= 2.25 then -- il s'écroule
			Sons.jouer("casse_bois", x.sol, 0.9)
			Effets.eclats(x.cadre * Vector3.new(0, 0.3, -2.4), Color3.fromHex("#a9653a"), 10, 22)
		end
		return
	end
	if not x.pixels then
		eclater(x)
	end
	local pixels = x.pixels :: { Pixel }
	local reste = false
	for _, p in pixels do
		if p.part.Parent then
			local k = (x.t - DUREE_CHUTE - p.depart) / VOL
			if k >= 1 then
				p.part:Destroy()
			else
				reste = true
				if k > 0 then
					-- il saute, puis tourne autour du bouton de plus en plus près
					local s = k * k * (3 - 2 * k)
					local ici = p.de + p.saut * math.sin(math.min(1, k * 1.6) * math.pi / 2)
					local a = p.tour + 7 * s
					local r = (p.rayon + 1.6 * math.sin(k * math.pi)) * (1 - s)
					local spirale = x.sol + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r) + COEUR * s + Vector3.new(0, (ici.Y - x.sol.Y) * (1 - s), 0)
					p.part.CFrame = CFrame.new(ici:Lerp(spirale, math.min(1, k * 1.8))) * CFrame.Angles(k * 9, a, k * 6)
					p.part.Size = Vector3.one * COTE * (1 - 0.75 * s)
				end
			end
		end
	end
	if not reste then
		arreterChute(j)
	end
end

------------------------------------------------------------ le bouton qui garde la place
type Tombe = {
	repere: BasePart, joueur: Player?, t: number, vue: Modeles.Vue?, fini: number?,
	panneau: BillboardGui, texte: TextLabel, jauge: Frame, fond: Frame, lueur: PointLight,
}
local tombes: { [Instance]: Tombe } = {}
local PAUSE = 2.1 -- le bouton pousse quand le corps vient de s'écrouler
local POUSSE = Catalogue.Bouton.anims.Attente.duree

local function etiquette(p: Instance): (BillboardGui, TextLabel, Frame, Frame)
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace = UDim2.fromScale(13, 3), Vector3.new(0, 6.6, 0)
	g.AlwaysOnTop, g.LightInfluence, g.MaxDistance = true, 0, 130
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 0.55), 1
	l.Font, l.TextScaled, l.TextColor3 = Enum.Font.Arcade, true, Color3.new(1, 1, 1)
	l.TextStrokeTransparency, l.TextStrokeColor3 = 0, Color3.fromHex("#2c2442")
	l.Parent = g
	local fond = Instance.new("Frame")
	fond.BorderSizePixel, fond.BackgroundColor3 = 0, Color3.fromHex("#1a0f2e")
	fond.Position, fond.Size = UDim2.fromScale(0.2, 0.64), UDim2.fromScale(0.6, 0.24)
	fond.Parent = g
	local jauge = Instance.new("Frame")
	jauge.BorderSizePixel, jauge.BackgroundColor3 = 0, Color3.fromHex("#ffd257")
	jauge.Position, jauge.Size = UDim2.fromScale(0.02, 0.18), UDim2.fromScale(0, 0.64)
	jauge.Parent = fond
	g.Enabled = false
	g.Parent = p
	return g, l, jauge, fond
end

local surMort: (number) -> () = function() end
local surAide: (string?, number) -> () = function() end
local function ajouterTombe(p: Instance)
	if not p:IsA("BasePart") then
		return
	end
	local id = p:GetAttribute("Id") :: number
	local j = Players:GetPlayerByUserId(id)
	local g, l, jauge, fond = etiquette(p)
	local lueur = Instance.new("PointLight")
	lueur.Color, lueur.Range, lueur.Brightness = ton(j, 3), 14, 0
	lueur.Parent = p
	tombes[p] = { repere = p, joueur = j, t = 0, vue = nil, fini = nil, panneau = g, texte = l, jauge = jauge, fond = fond, lueur = lueur }
	if j == moi then
		local function dire()
			surMort((p:GetAttribute("Retour") :: number) - workspace:GetServerTimeNow())
		end
		dire()
		p:GetAttributeChangedSignal("Retour"):Connect(dire)
		local function aide()
			surAide(p:GetAttribute("Par") :: string?, (p:GetAttribute("Releve") or 0) :: number)
		end
		p:GetAttributeChangedSignal("Par"):Connect(aide)
		p:GetAttributeChangedSignal("Releve"):Connect(aide)
	end
end

local function avancerTombe(x: Tombe, dt: number)
	local p = x.repere
	x.t += dt
	local vue = x.vue
	if x.fini then
		-- le joueur est revenu : le bouton éclot et s'en va
		x.fini += dt
		if vue and (x.fini :: number) < 0.8 then
			vue:avancer(dt)
		else
			if vue then
				vue:detruire()
			end
			tombes[p] = nil
		end
		return
	end
	if p.Position.Y < -300 then
		return -- tombé dans le vide
	end
	if not vue and x.t > (if x.joueur then PAUSE else 0) then
		vue = Modeles.creer("Bouton", dossier, teinte(x.joueur))
		vue:placer(CFrame.new(p.Position) * CFrame.Angles(0, p.Position.X, 0))
		x.vue = vue
		Sons.jouer("feuillage", p.Position, 0.8)
	end
	if not vue then
		return
	end
	local releve = (p:GetAttribute("Releve") or 0) :: number
	local debut, retour = (p:GetAttribute("Debut") :: number) + PAUSE, p:GetAttribute("Retour") :: number
	local k = math.clamp((workspace:GetServerTimeNow() - debut) / math.max(0.1, retour - debut), 0, 1)
	-- quand on l'aide, il finit de pousser d'un coup
	vue:regler("Attente", POUSSE * (k + (1 - k) * releve))
	vue:avancer(dt)
	x.lueur.Brightness = math.min(1, x.t - PAUSE) * (0.7 + 0.5 * math.sin(x.t * 6))
	-- ce qu'il faut faire, pour ceux qui sont encore debout
	local aide = p:GetAttribute("Aide") == true and x.joueur ~= moi
	x.panneau.Enabled = aide
	if aide then
		local secondes = math.max(0, math.ceil((p:GetAttribute("Retour") :: number) - workspace:GetServerTimeNow()))
		x.texte.Text = if releve > 0 then `TU RELÈVES {string.upper(p:GetAttribute("Nom") :: string)}` else `RESTE ICI POUR RELEVER\n{string.upper(p:GetAttribute("Nom") :: string)} ({secondes})`
		x.fond.Visible = releve > 0
		x.jauge.Size = UDim2.fromScale(0.96 * releve, 0.64)
	end
end

-- Pour les têtes en haut à droite : quand revient-il ? (heure de os.clock), nil s'il est debout
function Mort.retour(j: Player): number?
	for p, x in tombes do
		if x.joueur == j and not x.fini then
			return os.clock() + (p:GetAttribute("Retour") :: number) - workspace:GetServerTimeNow()
		end
	end
	return nil
end

------------------------------------------------------------ le retour, dans la fleur
type Retour = { joueur: Player, corps: Model, r: BasePart, t: number, vue: Modeles.Vue, pantin: Pantin.Pantin?, essaye: boolean, face: Vector3 }
local retours: { [Model]: Retour } = {}
local VISIBLE, FIN = 0.95, 2.6 -- avant, les pétales sont fermés : on ne le verrait pas

local commandes: any = nil
local bloque = false
function Mort.bloquer(oui: boolean)
	if oui == bloque then
		return
	end
	bloque = oui
	if not commandes then
		local ok, res = pcall(function()
			return (require :: any)((moi :: any).PlayerScripts:WaitForChild("PlayerModule", 5)):GetControls()
		end)
		commandes = if ok then res else nil
	end
	if commandes then
		if oui then
			commandes:Disable()
		else
			commandes:Enable()
		end
	end
end

local function finirRetour(corps: Model)
	local x = retours[corps]
	if x then
		retours[corps] = nil
		x.vue:detruire()
		if x.pantin then
			x.pantin:detruire()
		end
		Mort.cacher(corps, false)
		if x.joueur == moi then
			Mort.bloquer(false)
		end
	end
end

local function revenir(j: Player, corps: Model)
	local r = corps:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not r or not corps:WaitForChild("Humanoid", 10) or j.Character ~= corps then
		return
	end
	Mort.cacher(corps, true)
	local vue = Modeles.creer("Fleur", dossier, teinte(j))
	vue:jouer("Eclosion")
	retours[corps] = { joueur = j, corps = corps, r = r, t = 0, vue = vue, pantin = nil, essaye = false, face = devant(r) }
	if j == moi then
		Mort.bloquer(true)
	end
end

local function avancerRetour(x: Retour, dt: number)
	local avant = x.t
	x.t += dt
	local h = x.corps:FindFirstChildOfClass("Humanoid")
	if not x.corps.Parent or not x.r.Parent or not h or h.Health <= 0 or x.t >= 2.8 then
		finirRetour(x.corps)
		return
	end
	local pied = x.r.Position - Vector3.new(0, h.HipHeight + x.r.Size.Y / 2, 0)
	local cadre = CFrame.lookAlong(pied, x.face)
	x.vue:placer(cadre)
	x.vue:avancer(dt)
	local function passe(t: number): boolean
		return avant < t and x.t >= t
	end
	if passe(0.1) then
		Sons.jouer("casse_bois", pied, 0.9)
		for a = 0, 5 do
			Effets.eclats(pied + Vector3.new(math.cos(a), 0.2, math.sin(a)) * 2.4, Color3.fromHex(if a % 2 == 0 then "#7a4a2c" else "#58b83a"), 4, 30)
		end
	elseif passe(1.05) then
		Sons.jouer("soin", pied)
		Effets.eclats(pied + Vector3.new(0, 4, 0), ton(x.joueur, 3), 18, 40)
	elseif passe(1.78) then -- l'atterrissage
		Sons.jouer("casse_bois", pied, 0.6)
		Effets.eclats(pied + Vector3.new(0, 0.6, 0), ton(x.joueur, 2), 14, 30)
	end
	if x.t < FIN then
		if x.t < VISIBLE or x.t % 0.3 < dt then
			Mort.cacher(x.corps, true) -- ses habits arrivent parfois un peu après lui
		end
		if x.t >= VISIBLE and not x.essaye then
			x.essaye = true
			x.pantin = Pantin.creer(x.corps, dossier)
		end
		local pantin = x.pantin
		if pantin then
			local part = math.clamp((x.t - (FIN - 0.18)) / 0.18, 0, 1)
			pantin:poser(cadre, "Apparition", x.t, if part > 0 then Pantin.lire(x.corps) else nil, part)
		end
	elseif avant < FIN then
		-- le vrai corps reprend la place du double ; la fleur finit de rentrer sous terre
		if x.pantin then
			x.pantin:detruire()
			x.pantin = nil
		end
		Mort.cacher(x.corps, false)
		if x.joueur == moi then
			Mort.bloquer(false)
		end
	end
end

------------------------------------------------------------ mise en route
-- Prévenu quand c'est nous. `quand` : les secondes avant le retour ; `aide` : qui nous relève, et où il en est (0 à 1)
function Mort.commencer(quand: (number) -> (), aide: (string?, number) -> ())
	surMort, surAide = quand, aide
	local function suivre(j: Player)
		local function corps(c: Model)
			arreterChute(j)
			task.spawn(revenir, j, c)
			local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
			if not h then
				return
			end
			h.BreakJointsOnDeath = false
			h.Died:Connect(function()
				if j.Character == c then
					finirRetour(c)
					tomber(j, c)
				end
			end)
		end
		j.CharacterAdded:Connect(corps)
		if j.Character then
			task.spawn(corps, j.Character)
		end
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
	Players.PlayerRemoving:Connect(arreterChute)
	local d = workspace:WaitForChild("Tombes")
	d.ChildAdded:Connect(ajouterTombe)
	for _, p in d:GetChildren() do
		ajouterTombe(p)
	end
	d.ChildRemoved:Connect(function(p)
		local x = tombes[p]
		if x and not x.fini then
			x.fini = 0
			if x.vue then
				x.vue.vitesse = 1
				x.vue:jouer("Eclot")
			end
		end
	end)
end

function Mort.avancer(dt: number)
	for j, x in chutes do
		avancerChute(j, x, dt)
	end
	for _, x in tombes do
		avancerTombe(x, dt)
	end
	for _, x in retours do
		avancerRetour(x, dt)
	end
end

------------------------------------------------------------ coéquipiers
local lueurs: { [Player]: Highlight } = {}
function Mort.eclairer(enJeu: boolean)
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local voir = enJeu and j ~= moi and c ~= nil and h ~= nil and h.Health > 0 and not c:GetAttribute("Cache")
		local l = lueurs[j]
		if voir and not l then
			l = Instance.new("Highlight")
			l.FillColor, l.OutlineColor = Color3.fromHex("#ff9ff0"), Color3.fromHex("#ffe58a")
			l.FillTransparency, l.OutlineTransparency = 0.75, 0
			l.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- on les voit aussi derrière un mur
			l.Parent = dossier
			lueurs[j] = l
		end
		if l then
			l.Enabled = voir
			if voir then
				l.Adornee = c
			end
		end
	end
	for j, l in lueurs do
		if not j.Parent then
			l:Destroy()
			lueurs[j] = nil
		end
	end
end

return Mort
