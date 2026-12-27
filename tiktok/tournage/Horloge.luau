-- Le temps du tournage. Copie de tournage seulement : jamais dans le vrai jeu.
-- En temps normal il suit l'horloge réelle. Pendant une prise, il avance d'un soixantième de seconde par image filmée :
-- le jeu tourne au ralenti, et la vidéo remontée est parfaitement fluide, même sur un petit PC.
local vraiJeu, vraiTask, vraiOs = game, task, os
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local serveur = RunService:IsServer()

local H = { t = vraiOs.clock(), prise = false, ratio = 1, pas = 1 / 60 }
local origine, serveurZero = H.t, workspace:GetServerTimeNow()

---------------------------------------------------------------- tâches
local attentes = {} -- { quand, fil ou fonction, arguments }
local function reveiller()
	local pretes = {}
	for i = #attentes, 1, -1 do
		if attentes[i].quand <= H.t then
			table.insert(pretes, table.remove(attentes, i))
		end
	end
	table.sort(pretes, function(a, b)
		return a.quand < b.quand
	end)
	for _, a in pretes do
		if not a.annule then
			vraiTask.spawn(a.fil, table.unpack(a.args, 1, a.args.n))
		end
	end
end

H.task = setmetatable({
	wait = function(n)
		local debut = H.t
		table.insert(attentes, { quand = debut + math.max(n or 0, 1 / 120), fil = coroutine.running(), args = { n = 0 } })
		coroutine.yield()
		return H.t - debut
	end,
	delay = function(n, f, ...)
		local a = { quand = H.t + (n or 0), fil = f, args = table.pack(...) }
		table.insert(attentes, a)
		return a
	end,
	cancel = function(a)
		if type(a) == "table" then
			a.annule = true
		else
			vraiTask.cancel(a)
		end
	end,
}, { __index = vraiTask })
H.os = setmetatable({ clock = function()
	return H.t
end }, { __index = vraiOs })
function H.maintenant()
	return serveurZero + H.t - origine
end

---------------------------------------------------------------- signaux
local function signal()
	local s = { liste = {} }
	function s:Connect(f)
		local c = { f = f, Connected = true }
		function c.Disconnect(soi)
			soi.Connected = false
			local i = table.find(s.liste, soi)
			if i then
				table.remove(s.liste, i)
			end
		end
		table.insert(s.liste, c)
		return c
	end
	function s:Once(f)
		local c
		c = s:Connect(function(...)
			c:Disconnect()
			f(...)
		end)
		return c
	end
	function s:Wait()
		local fil = coroutine.running()
		s:Once(function(...)
			vraiTask.spawn(fil, ...)
		end)
		return coroutine.yield()
	end
	function s:tirer(...)
		for _, c in table.clone(s.liste) do
			if c.Connected then
				vraiTask.spawn(c.f, ...)
			end
		end
	end
	return s
end
local signaux = { Heartbeat = signal(), PreRender = signal(), RenderStepped = signal(), Stepped = signal(), PreSimulation = signal(), PostSimulation = signal(), PreAnimation = signal() }
H.signaux = signaux

---------------------------------------------------------------- tweens
local tweens = {}
local function entre(a, b, k)
	local t = typeof(a)
	if t == "number" then
		return a + (b - a) * k
	elseif t == "boolean" or t == "EnumItem" or t == "string" then
		return if k >= 1 then b else a
	end
	return a:Lerp(b, k)
end
local TS = { Create = function(_, inst, info, but)
	local tw = { inst = inst, Completed = signal(), PlaybackState = Enum.PlaybackState.Begin }
	function tw:Play()
		tw.debut, tw.fin, tw.depart = H.t + info.DelayTime, false, nil
		tw.PlaybackState = Enum.PlaybackState.Playing
		if not table.find(tweens, tw) then
			table.insert(tweens, tw)
		end
	end
	function tw:Cancel()
		local i = table.find(tweens, tw)
		if i then
			table.remove(tweens, i)
			tw.PlaybackState = Enum.PlaybackState.Cancelled
			tw.Completed:tirer(tw.PlaybackState)
		end
	end
	tw.Pause, tw.Destroy = tw.Cancel, tw.Cancel
	function tw.avancer()
		if H.t < tw.debut then
			return false
		end
		if not tw.depart then
			tw.depart = {}
			for p in but do
				tw.depart[p] = inst[p]
			end
		end
		local n = (H.t - tw.debut) / math.max(info.Time, 1e-4)
		local tour, tours = math.floor(n), if info.RepeatCount < 0 then math.huge else info.RepeatCount + 1
		if info.Reverses then
			tours *= 2
		end
		local fini = n >= tours
		local x = if fini then 1 else n - tour
		if info.Reverses and (if fini then true else tour % 2 == 1) then
			x = 1 - x
		end
		local k = TweenService:GetValue(x, info.EasingStyle, info.EasingDirection)
		for p, v in but do
			inst[p] = entre(tw.depart[p], v, k)
		end
		return fini
	end
	return tw
end }
setmetatable(TS, { __index = function(_, k)
	if k == "GetValue" then
		return function(_, ...)
			return TweenService:GetValue(...)
		end
	end
	return (TweenService :: any)[k]
end })

local Debris = { AddItem = function(_, inst, n)
	H.task.delay(n or 10, function()
		inst:Destroy()
	end)
end }

---------------------------------------------------------------- morceaux qui volent : la physique réelle irait trop vite
local volants = {}
function H.voler(p, v, w)
	p.Anchored = true
	table.insert(volants, { p = p, v = v, w = w, bas = p.Position.Y - 3 })
end

---------------------------------------------------------------- faux `game`
local RSproxy = setmetatable({}, { __index = function(_, k)
	if signaux[k] then
		return signaux[k]
	end
	local v = (RunService :: any)[k]
	if type(v) == "function" then
		return function(_, ...)
			return v(RunService, ...)
		end
	end
	return v
end })
local services = { RunService = RSproxy, TweenService = TS, Debris = Debris }
H.game = setmetatable({}, { __index = function(_, k)
	if k == "GetService" then
		return function(_, nom)
			return services[nom] or vraiJeu:GetService(nom)
		end
	end
	local v = (vraiJeu :: any)[k]
	if type(v) == "function" then
		return function(_, ...)
			return v(vraiJeu, ...)
		end
	end
	return v
end })

---------------------------------------------------------------- avancer
function H.avancer(dt)
	H.t += dt
	signaux.Stepped:tirer(H.t, dt)
	signaux.PreSimulation:tirer(dt)
	reveiller()
	for i = #tweens, 1, -1 do
		local tw = tweens[i]
		local ok, fini = pcall(tw.avancer)
		if not ok or fini then
			table.remove(tweens, i)
			tw.PlaybackState = Enum.PlaybackState.Completed
			tw.Completed:tirer(tw.PlaybackState)
		end
	end
	for i = #volants, 1, -1 do
		local x = volants[i]
		if not x.p.Parent then
			table.remove(volants, i)
		else
			x.v -= Vector3.new(0, 110 * dt, 0)
			local pos = x.p.Position + x.v * dt
			if pos.Y < x.bas then
				pos, x.v = Vector3.new(pos.X, x.bas, pos.Z), Vector3.new(x.v.X * 0.5, -x.v.Y * 0.35, x.v.Z * 0.5)
			end
			x.p.CFrame = CFrame.new(pos) * x.p.CFrame.Rotation * CFrame.Angles(x.w.X * dt, x.w.Y * dt, x.w.Z * dt)
		end
	end
	signaux.Heartbeat:tirer(dt)
	signaux.PostSimulation:tirer(dt)
	signaux.RenderStepped:tirer(dt)
	signaux.PreRender:tirer(dt)
end

if serveur then
	local tic = Instance.new("RemoteEvent")
	tic.Name = "TicTournage"
	tic.Parent = RS
	local retard = 0
	tic.OnServerEvent:Connect(function(_, prise, dt)
		H.prise = prise
		retard += dt
	end)
	RunService.Heartbeat:Connect(function(dt)
		if H.prise then
			-- jamais plus que ce que l'image a avancé, par petits pas
			while retard > 0 do
				local d = math.min(retard, 1 / 30)
				retard -= d
				H.avancer(d)
			end
		else
			retard = 0
			H.avancer(math.min(dt, 0.1))
		end
	end)
else
	local tic = RS:WaitForChild("TicTournage")
	-- appelés par Regie
	function H.commencer()
		H.prise = true
		tic:FireServer(true, 0)
	end
	function H.image()
		H.avancer(H.pas)
		tic:FireServer(true, H.pas)
	end
	function H.finir()
		H.prise = false
		tic:FireServer(false, 0)
	end
	RunService.PreRender:Connect(function(dt)
		if not H.prise then
			H.avancer(math.min(dt, 0.1))
		end
	end)
end

return H
