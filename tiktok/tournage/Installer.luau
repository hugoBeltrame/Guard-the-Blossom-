-- À lancer une fois en mode édition, DANS LA COPIE DE TOURNAGE (jamais dans la vraie place), par execute_luau.
-- Demande que RS.Tournage contienne déjà Horloge, Scenes (ModuleScript), et les textes de Camera et Plateau.
local RS = game:GetService("ReplicatedStorage")
local T = RS:WaitForChild("Tournage")
local TETE = 'local __H = require(game:GetService("ReplicatedStorage"):WaitForChild("Tournage"):WaitForChild("Horloge")) local game, task, os = __H.game, __H.task, __H.os '
local n, retouches = 0, {}

local function remplacer(source, avant, apres, nom)
	local i, j = string.find(source, avant, 1, true)
	if not i then
		table.insert(retouches, "PAS TROUVÉ dans " .. nom .. " : " .. avant)
		return source
	end
	return string.sub(source, 1, i - 1) .. apres .. string.sub(source, j + 1)
end
local PRECIS = {
	Effets = {
		{ "p.Anchored = false", "" },
		{ "p.AssemblyLinearVelocity = ", "local __v = " },
		{ "p.AssemblyAngularVelocity = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9))", "__H.voler(p, __v, Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9)))" },
		{ "traine.Lifetime, traine.LightEmission = 0.25, 0", "traine.Lifetime, traine.LightEmission = 0.25 / __H.ratio, 0" },
		{ "l.TextStrokeTransparency = 0", "l.TextStrokeTransparency, l.Rotation = 0, __H.roulis or 0" },
	},
	-- les pièces visibles à chaque image, même loin
	Insectes_client = {
		{ "local pause = if d > 60", "local pause = if true then 0 elseif d > 60" },
		{ "g.MaxDistance = 160", "g.MaxDistance = 160 g.Enabled = not __H.roulis" },
	},
	Decor = {
		{ "math.abs(c - cPose) > 0.012 and dernierePose > 0.6", "math.abs(c - cPose) > 0.002" },
		{ "-dt * 0.25, dt * 0.12)", "-dt * (__H.vitesseCendre or 0.25), dt * (__H.vitesseCendre or 0.12))" },
	},
	Constructions = { { "if s.attente < (if s.famille", "if s.attente < (if true then 0 elseif s.famille" } },
	Construction = {
		{ '.Magnitude > 60 then\n		return "Trop loin de toi"', '.Magnitude > 9999 then\n		return "Trop loin de toi"' },
		{ '.Magnitude > 60 then\n		return "Trop loin de toi"', '.Magnitude > 9999 then\n		return "Trop loin de toi"' },
	},
}
local racines = {
	game:GetService("ServerScriptService"):FindFirstChild("Serveur"), RS:FindFirstChild("Jeu"), RS:FindFirstChild("MapBuilder"),
	game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Client"), game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("MenusBlossom"),
}
for _, r in racines do
	local liste = r:GetDescendants()
	table.insert(liste, r)
	for _, s in liste do
		if s:IsA("LuaSourceContainer") and not string.find(s.Source, "__H", 1, true) then
			local source = s.Source
			if string.find(source, "RunService", 1, true) or string.find(source, "TweenService", 1, true) or string.find(source, "Debris", 1, true)
				or string.find(source, "task.", 1, true) or string.find(source, "os.clock", 1, true) or string.find(source, "GetServerTimeNow", 1, true) then
				source = string.gsub(source, "workspace:GetServerTimeNow%(%)", "__H.maintenant()")
				local cle = s.Name
				if cle == "Insectes" and s:IsDescendantOf(game:GetService("StarterPlayer")) then
					cle = "Insectes_client"
				end
				for _, x in PRECIS[cle] or {} do
					source = remplacer(source, x[1], x[2], s:GetFullName())
				end
				s.Source = TETE .. source
				n += 1
			end
		end
	end
end
-- la caméra côté joueur, le plateau côté serveur
local function poser(classe, nom, parent, texte)
	local v = parent:FindFirstChild(nom)
	if v then
		v:Destroy()
	end
	local s = Instance.new(classe)
	s.Name, s.Source, s.Parent = nom, texte, parent
end
poser("LocalScript", "CameraTournage", game:GetService("StarterPlayer").StarterPlayerScripts, T.Camera.Source)
poser("Script", "PlateauTournage", game:GetService("ServerScriptService"), T.Plateau.Source)
workspace:SetAttribute("SansTuto", true)
return `{n} scripts à l'heure du tournage. {table.concat(retouches, " | ")}`
