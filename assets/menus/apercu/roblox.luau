-- Imite la petite partie de Roblox dont les menus se servent, pour les faire tourner hors de Studio.
-- Le vrai code des menus est exécuté tel quel ; ce fichier calcule la mise en page et rend une liste de dessins.
local G = {}
local horloge = 0
local function class(nom, defs)
	local mt = { __type = nom }
	mt.__index = function(s, k)
		local d = defs[k]
		if type(d) == "table" and d.get then
			return d.get(s)
		end
		return d
	end
	return mt
end

---------------------------------------------------------------- valeurs
local V2 = class("Vector2", { Magnitude = { get = function(v) return math.sqrt(v.X * v.X + v.Y * v.Y) end } })
local function vec2(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, V2) end
V2.__sub = function(a, b) return vec2(a.X - b.X, a.Y - b.Y) end
V2.__div = function(a, k) return vec2(a.X / k, a.Y / k) end
V2.__add = function(a, b) return vec2(a.X + b.X, a.Y + b.Y) end
G.Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z } end }
G.Vector2 = { new = vec2, zero = vec2(0, 0) }

local U2
local function udim2(a, b, c, d)
	return setmetatable({ X = { Scale = a, Offset = b }, Y = { Scale = c, Offset = d } }, U2)
end
U2 = class("UDim2", {
	Lerp = function(a, b, f)
		return udim2(a.X.Scale + (b.X.Scale - a.X.Scale) * f, a.X.Offset + (b.X.Offset - a.X.Offset) * f,
			a.Y.Scale + (b.Y.Scale - a.Y.Scale) * f, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * f)
	end,
})
-- Roblox garde des décalages entiers dans UDim2 : on arrondit pareil
local function ent(x) return if x >= 0 then math.floor(x) else math.ceil(x) end
local brut = udim2
udim2 = function(a, b, c, d) return brut(a, ent(b), c, ent(d)) end
U2.__add = function(a, b)
	return udim2(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)
end
G.UDim2 = {
	new = function(a, b, c, d) return udim2(a, b, c, d) end,
	fromOffset = function(x, y) return udim2(0, x, 0, y) end,
	fromScale = function(x, y) return udim2(x, 0, y, 0) end,
}

local C3
local function col(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end
C3 = class("Color3", {
	Lerp = function(a, b, f) return col(a.R + (b.R - a.R) * f, a.G + (b.G - a.G) * f, a.B + (b.B - a.B) * f) end,
})
G.Color3 = {
	new = col,
	fromRGB = function(r, g, b) return col(r / 255, g / 255, b / 255) end,
	fromHex = function(h)
		h = string.gsub(h, "#", "")
		return col(tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255)
	end,
}
G.Content = { fromObject = function(o) return { Object = o } end }
G.Random = {
	new = function(graine)
		local s = graine or math.random(1, 1e6)
		local function n()
			s = (s * 16807 + 11) % 2147483647
			return s / 2147483647
		end
		return { NextNumber = function(_, a, b) return (a or 0) + ((b or 1) - (a or 0)) * n() end, NextInteger = function(_, a, b) return math.floor(a + (b - a + 1) * n()) end }
	end,
}

local valeurs = 0
local genres = {}
G.Enum = setmetatable({}, { __index = function(_, genre)
	genres[genre] = genres[genre] or setmetatable({}, { __index = function(t, nom)
		valeurs += 1
		local chiffres = { One = 49, Two = 50, Three = 51, Four = 52, Five = 53, Six = 54 }
		local e = { Name = nom, Value = chiffres[nom] or 1000 + valeurs }
		rawset(t, nom, e)
		return e
	end })
	return genres[genre]
end })

---------------------------------------------------------------- tâches et signaux
local dormeurs = {}
local function reprendre(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		js_erreur(tostring(err) .. "\n" .. debug.traceback(co))
	end
end
G.task = {
	spawn = function(fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		reprendre(co, ...)
		return co
	end,
	wait = function(t)
		table.insert(dormeurs, { co = coroutine.running(), t = horloge + (t or 0) })
		return coroutine.yield()
	end,
	delay = function(t, fn, ...)
		table.insert(dormeurs, { co = coroutine.create(fn), t = horloge + t, a = { ... } })
	end,
}
G.os = { clock = function() return horloge end }

local Sig = {}
Sig.__index = Sig
local function signal() return setmetatable({ l = {} }, Sig) end
function Sig:Connect(fn)
	local c = { fn = fn, Connected = true }
	function c.Disconnect()
		c.Connected = false
		local i = table.find(self.l, c)
		if i then table.remove(self.l, i) end
	end
	table.insert(self.l, c)
	return c
end
function Sig:Once(fn)
	local c
	c = self:Connect(function(...)
		c.Disconnect()
		fn(...)
	end)
	return c
end
function Sig:tirer(...)
	for _, c in table.clone(self.l) do
		if c.Connected then G.task.spawn(c.fn, ...) end
	end
end

---------------------------------------------------------------- instances
local ecran = { l = 960, h = 540, barre = 0, encoche = 0 }
local BLANC, NOIR = col(1, 1, 1), col(0, 0, 0)
local GUI = {
	Position = udim2(0, 0, 0, 0), Size = udim2(0, 0, 0, 0), AnchorPoint = vec2(0, 0), Rotation = 0, ZIndex = 1, Visible = true,
	BackgroundColor3 = BLANC, BackgroundTransparency = 0, BorderSizePixel = 1, ClipsDescendants = false, Active = false,
	Selectable = false, SelectionGroup = false, SelectionBehaviorUp = false, SelectionBehaviorDown = false, SelectionBehaviorLeft = false, SelectionBehaviorRight = false,
	NextSelectionLeft = false, NextSelectionRight = false,
}
local TEXTE = { Text = "", TextSize = 14, TextColor3 = NOIR, TextTransparency = 0, Font = false, TextXAlignment = false, TextYAlignment = false, MaxVisibleGraphemes = -1 }
local IMAGE = { Image = "", ImageContent = false, ImageRectOffset = vec2(0, 0), ImageRectSize = vec2(0, 0), ImageColor3 = BLANC, ImageTransparency = 0, ResampleMode = false, IsLoaded = false }
local function fusion(...)
	local r = {}
	for _, t in { ... } do
		for k, v in t do r[k] = v end
	end
	return r
end
local CLASSES = {
	Frame = GUI, TextLabel = fusion(GUI, TEXTE), ImageLabel = fusion(GUI, IMAGE), TextButton = fusion(GUI, TEXTE, { AutoButtonColor = true, Active = true, Selectable = true }),
	ScrollingFrame = fusion(GUI, { CanvasSize = udim2(0, 0, 2, 0), CanvasPosition = vec2(0, 0), ScrollBarThickness = 12, ScrollingDirection = false, Active = true, ClipsDescendants = true }),
	UIScale = { Scale = 1 }, ScreenGui = { ResetOnSpawn = true, ScreenInsets = false, ZIndexBehavior = false, DisplayOrder = 0 },
	Sound = { SoundId = "", PlayOnRemove = false }, Folder = {}, ModuleScript = {}, LocalScript = {},
}
local EVTS = { MouseEnter = 1, MouseLeave = 1, MouseButton1Down = 1, Activated = 1, InputBegan = 1, Destroying = 1, SelectionGained = 1, SelectionLost = 1 }

local Meth = {}
local Inst = {}
local function abs(i)
	-- renvoie centre x, centre y, largeur, hauteur, échelle reçue par les enfants
	local p = i._p
	if i.ClassName == "ScreenGui" then
		-- l'encoche d'un téléphone couché : les deux côtés, et la barre du bas
		local e = if p.ScreenInsets and p.ScreenInsets.Name == "DeviceSafeInsets" then ecran.encoche else 0
		return e, 0, ecran.l - 2 * e, ecran.h - (if e > 0 then 21 else 0), 1
	end
	local px, py, pl, ph, e = abs(i._parent)
	local u = i._ech
	local k = e * (if u then u._p.Scale else 1)
	local s, o, a = p.Size, p.Position, p.AnchorPoint
	local l, h = (s.X.Scale * pl) * (k / e) + s.X.Offset * k, (s.Y.Scale * ph) * (k / e) + s.Y.Offset * k
	local x, y = px + o.X.Scale * pl + o.X.Offset * e - a.X * l, py + o.Y.Scale * ph + o.Y.Offset * e - a.Y * h
	if i._parent.ClassName == "ScrollingFrame" then
		x -= i._parent._p.CanvasPosition.X
		y -= i._parent._p.CanvasPosition.Y
	end
	return x, y, l, h, k
end

Inst.__type = "Instance"
Inst.__index = function(i, k)
	local v = i._p[k]
	if v ~= nil then return v end
	if Meth[k] then return Meth[k] end
	if EVTS[k] then
		local s = signal()
		rawset(i, k, s)
		return s
	end
	if k == "Parent" then return i._parent end
	if k == "AbsoluteSize" then
		local _, _, l, h = abs(i)
		return vec2(l, h)
	elseif k == "AbsolutePosition" then
		local x, y = abs(i)
		return vec2(x, y)
	elseif k == "AbsoluteCanvasSize" then
		local _, _, l, h, e = abs(i)
		return vec2(math.max(l, i._p.CanvasSize.X.Offset * e), math.max(h, i._p.CanvasSize.Y.Offset * e))
	end
	for _, c in i._c do
		if c.Name == k then return c end
	end
	error(k .. " n'existe pas sur " .. i.ClassName, 2)
end
Inst.__newindex = function(i, k, v)
	if k == "Parent" then
		local a = i._parent
		if a == v then return end
		if a then
			local n = table.find(a._c, i)
			if n then table.remove(a._c, n) end
			a._tri = false
			if a._ech == i then rawset(a, "_ech", false) end
		end
		rawset(i, "_parent", v)
		if v then
			table.insert(v._c, i)
			v._tri = false
			if i.ClassName == "UIScale" then rawset(v, "_ech", i) end
		end
		return
	end
	if k == "Name" then
		rawset(i, "Name", v)
		return
	end
	if k ~= "Name" and CLASSES[i.ClassName][k] == nil then
		error(k .. " n'est pas une propriété de " .. i.ClassName, 2)
	end
	if v == nil then error(k .. " reçoit nil", 2) end
	if k == "ZIndex" and i._parent then i._parent._tri = false end
	if k == "ZIndex" and v % 1 ~= 0 then error("ZIndex doit être entier", 2) end
	i._p[k] = v
	local s = i._chg and i._chg[k]
	if s then s:tirer() end
end
local function creer(classe, nom)
	local def = CLASSES[classe]
	if not def then error("classe inconnue " .. classe, 2) end
	return setmetatable({ _p = table.clone(def), _c = {}, _tri = false, ClassName = classe, Name = nom or classe, _parent = false, _ech = false, _chg = false }, Inst)
end
G.Instance = { new = function(c, parent)
	local i = creer(c)
	if parent then i.Parent = parent end
	return i
end }
function Meth:Destroy()
	for _, c in table.clone(self._c) do c:Destroy() end
	local d = rawget(self, "Destroying")
	if d then d:tirer() end
	self.Parent = nil
	rawset(self, "_parent", false)
end
function Meth:ClearAllChildren()
	for _, c in table.clone(self._c) do c:Destroy() end
end
function Meth:IsDescendantOf(autre)
	local but = if autre and autre._p then autre else joueurGuiRacine
	local p = self
	while p and p ~= but do p = p._parent end
	return p == but and p ~= nil
end
function Meth:IsA(c) return self.ClassName == c end
function Meth:GetDescendants()
	local t = {}
	local function descendre(i)
		for _, c in i._c do
			table.insert(t, c)
			descendre(c)
		end
	end
	descendre(self)
	return t
end
function Meth:GetChildren() return table.clone(self._c) end
function Meth:FindFirstChildOfClass(n)
	for _, c in self._c do
		if c.ClassName == n then return c end
	end
	return nil
end
function Meth:FindFirstChild(n)
	for _, c in self._c do
		if c.Name == n then return c end
	end
	return nil
end
Meth.WaitForChild = Meth.FindFirstChild
function Meth:GetPropertyChangedSignal(k)
	if not self._chg then self._chg = {} end
	self._chg[k] = self._chg[k] or signal()
	return self._chg[k]
end

---------------------------------------------------------------- services
local rendu = signal()
local UIS = { InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), PreferredInput = G.Enum.PreferredInput.KeyboardAndMouse, GetPropertyChangedSignal = function() return signal() end,
	GetStringForKeyCode = function(_, k) return k.Name end }
local joueurGui = creer("Folder", "PlayerGui")
joueurGuiRacine = joueurGui
local services = {
	RunService = { RenderStepped = rendu, IsStudio = function() return false end },
	UserInputService = UIS,
	Players = { LocalPlayer = { UserId = 1, DisplayName = "Toi", WaitForChild = function() return joueurGui end }, GetPlayers = function(self)
		return { self.LocalPlayer, { UserId = 2, DisplayName = "Mika" }, { UserId = 3, DisplayName = "Lou_du_Sakura" }, { UserId = 4, DisplayName = "Noa" } }
	end },
	GuiService = { MenuIsOpen = false, GetGuiInset = function() return vec2(0, ecran.barre), vec2(0, 0) end },
	StarterGui = { SetCoreGuiEnabled = function() end },
	SoundService = creer("Folder", "SoundService"),
	AssetService = { CreateEditableImage = function() error("pas ici") end },
}
G.game = { GetService = function(_, n) return services[n] or error("service " .. n) end }
G.warn = function(...) js_erreur(table.concat({ ... }, " ")) end

---------------------------------------------------------------- modules
MODULES = {}
local instances, charges = {}, {}
local function installer()
	for chemin, m in MODULES do
		local parties = string.split(chemin, "/")
		local parent, cumul = nil, nil
		for _, n in parties do
			cumul = if cumul then cumul .. "/" .. n else n
			if not instances[cumul] then
				local i = creer("ModuleScript", n)
				if parent then i.Parent = parent end
				instances[cumul] = i
			end
			parent = instances[cumul]
		end
		rawset(parent, "_module", m)
	end
end
G.require = function(s)
	if charges[s] == nil then
		charges[s] = rawget(s, "_module")(s)
	end
	return charges[s]
end
for k, v in G do
	getfenv(0)[k] = v
end

---------------------------------------------------------------- dessin
local out, textes, n, zones = {}, {}, 0, {}
local function r2(x) return math.floor(x * 100 + 0.5) / 100 end
local function e8(x) return math.floor(math.clamp(x, 0, 1) * 255 + 0.5) end
local cx0, cy0, cx1, cy1 = 0, 0, 0, 0 -- découpe déjà envoyée
local function clip(x0, y0, x1, y1)
	if x0 ~= cx0 or y0 ~= cy0 or x1 ~= cx1 or y1 ~= cy1 then
		cx0, cy0, cx1, cy1 = x0, y0, x1, y1
		out[n + 1], out[n + 2], out[n + 3], out[n + 4], out[n + 5] = 0, r2(x0), r2(y0), r2(x1 - x0), r2(y1 - y0)
		n += 5
	end
end
local nb = 0

-- px, py : coin du parent non tourné ; pcx, pcy : son centre ; vx, vy : centre à l'écran ; rot : rotation cumulée
local function visiter(i, px, py, pl, ph, e, pcx, pcy, vx, vy, rot, x0, y0, x1, y1)
	local p = i._p
	if not p.Visible then return end
	local u = i._ech
	local ke = if u then u._p.Scale else 1
	local k = e * ke
	if k <= 0 then return end
	local s, o, a = p.Size, p.Position, p.AnchorPoint
	local l, h = s.X.Scale * pl * ke + s.X.Offset * k, s.Y.Scale * ph * ke + s.Y.Offset * k
	local x, y = px + o.X.Scale * pl + o.X.Offset * e - a.X * l, py + o.Y.Scale * ph + o.Y.Offset * e - a.Y * h
	local cx, cy = x + l / 2, y + h / 2
	local sx, sy = cx, cy
	if rot ~= 0 or vx ~= pcx or vy ~= pcy then
		local c, t = math.cos(math.rad(rot)), math.sin(math.rad(rot))
		sx, sy = vx + (cx - pcx) * c - (cy - pcy) * t, vy + (cx - pcx) * t + (cy - pcy) * c
	end
	rot += p.Rotation
	local gx, gy = sx - l / 2, sy - h / 2
	-- Roblox ne découpe pas ce qui est tourné
	local hors = gx > x1 or gy > y1 or gx + l < x0 or gy + h < y0
	local classe = i.ClassName
	if not hors and l > 0 and h > 0 then
		nb += 1
		local bt = p.BackgroundTransparency
		if bt < 1 then
			clip(x0, y0, x1, y1)
			local b = p.BackgroundColor3
			out[n + 1], out[n + 2], out[n + 3], out[n + 4], out[n + 5], out[n + 6], out[n + 7], out[n + 8] = 1, r2(sx), r2(sy), r2(l), r2(h), r2(rot), e8(b.R) * 65536 + e8(b.G) * 256 + e8(b.B), r2(1 - bt)
			n += 8
		end
		if classe == "ImageLabel" then
			if p.ImageTransparency < 1 and p.Image ~= "" and not string.find(p.Image, "rbxthumb") then
				clip(x0, y0, x1, y1)
				local b, ro, rs = p.ImageColor3, p.ImageRectOffset, p.ImageRectSize
				out[n + 1], out[n + 2], out[n + 3], out[n + 4], out[n + 5], out[n + 6], out[n + 7], out[n + 8] = 2, r2(sx), r2(sy), r2(l), r2(h), r2(rot), e8(b.R) * 65536 + e8(b.G) * 256 + e8(b.B), r2(1 - p.ImageTransparency)
				out[n + 9], out[n + 10], out[n + 11], out[n + 12], out[n + 13] = p.Image, ro.X, ro.Y, rs.X, rs.Y
				n += 13
			end
		elseif classe == "TextLabel" then
			if p.TextTransparency < 1 and p.Text ~= "" and p.MaxVisibleGraphemes ~= 0 then
				clip(x0, y0, x1, y1)
				local b = p.TextColor3
				local t = p.Text
				local al = p.TextXAlignment.Name
				textes[#textes + 1] = t
				out[n + 1], out[n + 2], out[n + 3], out[n + 4], out[n + 5], out[n + 6], out[n + 7], out[n + 8] = 3, r2(sx), r2(sy), r2(l), r2(p.TextSize * k), r2(rot), e8(b.R) * 65536 + e8(b.G) * 256 + e8(b.B), r2(1 - p.TextTransparency)
				out[n + 9], out[n + 10], out[n + 11] = #textes - 1, if al == "Left" then 0 elseif al == "Center" then 1 else 2, p.MaxVisibleGraphemes
				n += 11
			end
		end
	end
	if p.Active and not hors then
		zones[#zones + 1] = { i = i, x0 = math.max(x0, gx), y0 = math.max(y0, gy), x1 = math.min(x1, gx + l), y1 = math.min(y1, gy + h) }
	end
	if p.ClipsDescendants and rot == 0 then
		if hors then return end
		x0, y0, x1, y1 = math.max(x0, gx), math.max(y0, gy), math.min(x1, gx + l), math.min(y1, gy + h)
		if x1 <= x0 or y1 <= y0 then return end
	end
	if classe == "ScrollingFrame" then
		x -= p.CanvasPosition.X
		y -= p.CanvasPosition.Y
	end
	local tri = i._tri
	if not tri then
		tri = {}
		for q, c in i._c do
			if c._p.ZIndex then table.insert(tri, { c, c._p.ZIndex, q }) end
		end
		table.sort(tri, function(q, w) return if q[2] == w[2] then q[3] < w[3] else q[2] < w[2] end)
		for q, w in tri do tri[q] = w[1] end
		i._tri = tri
	end
	for q = 1, #tri do
		visiter(tri[q], x, y, l, h, k, cx, cy, sx, sy, rot, x0, y0, x1, y1)
	end
end

local souris, sur, presse = { x = -1, y = -1 }, nil, nil
local glisse = nil
local function dessous()
	for q = #zones, 1, -1 do
		local z = zones[q]
		if souris.x >= z.x0 and souris.x < z.x1 and souris.y >= z.y0 and souris.y < z.y1 then return z.i end
	end
	return nil
end
local function defileur(i)
	while i do
		if i.ClassName == "ScrollingFrame" then return i end
		i = i._parent
	end
	return nil
end
local function defiler(s, dx, dy)
	local c, v, t = s._p.CanvasPosition, s.AbsoluteCanvasSize, s.AbsoluteSize
	if s._p.ScrollingDirection.Name == "X" and dx == 0 then dx = dy end
	s.CanvasPosition = vec2(math.clamp(c.X + dx, 0, math.max(0, v.X - t.X)), math.clamp(c.Y + dy, 0, math.max(0, v.Y - t.Y)))
end

local function evenement(e)
	local t = string.split(e, " ")
	local E = G.Enum
	if t[1] == "S" then
		ecran.l, ecran.h, ecran.barre = tonumber(t[2]), tonumber(t[3]), tonumber(t[4]) or 0
		for _, g in joueurGui._c do
			if g._chg and g._chg.AbsoluteSize then g._chg.AbsoluteSize:tirer() end
		end
	elseif t[1] == "K" then
		UIS.InputBegan:tirer({ KeyCode = E.KeyCode[t[2]], UserInputType = E.UserInputType.Keyboard }, false)
	elseif t[1] == "G" then
		-- bouton de manette ; A appuie sur le bouton choisi
		local s = services.GuiService.SelectedObject
		if t[2] == "ButtonA" and s then
			s.Activated:tirer()
		end
		UIS.InputBegan:tirer({ KeyCode = E.KeyCode[t[2]], UserInputType = E.UserInputType.Gamepad1, Position = { X = 0, Y = 0, Z = 0 } }, false)
	elseif t[1] == "W" then
		local s = defileur(dessous())
		if s then defiler(s, 0, tonumber(t[2])) end
	else
		local ax, ay = souris.x, souris.y
		souris.x, souris.y = tonumber(t[2]), tonumber(t[3])
		local pos = { X = souris.x, Y = souris.y, Z = 0 }
		local cible = dessous()
		if t[1] == "M" then
			UIS.InputChanged:tirer({ UserInputType = E.UserInputType.MouseMovement, Position = pos, Delta = { X = souris.x - ax, Y = souris.y - ay } }, false)
			if glisse then
				defiler(glisse, ax - souris.x, ay - souris.y)
			end
		elseif t[1] == "D" then
			presse = { i = cible, x = souris.x, y = souris.y }
			glisse = defileur(cible)
			if cible then
				if rawget(cible, "MouseButton1Down") then cible.MouseButton1Down:tirer() end
				if rawget(cible, "InputBegan") then cible.InputBegan:tirer({ UserInputType = E.UserInputType.MouseButton1, Position = pos }) end
			end
		elseif t[1] == "U" then
			local pr = presse
			presse, glisse = nil, nil
			UIS.InputEnded:tirer({ UserInputType = E.UserInputType.MouseButton1, Position = pos }, false)
			if pr and pr.i and pr.i == cible and math.abs(pr.x - souris.x) + math.abs(pr.y - souris.y) < 24 and rawget(cible, "Activated") then
				cible.Activated:tirer()
			end
		end
	end
end

local function image(dt, evts)
	horloge += dt
	if evts ~= "" then
		for _, e in string.split(evts, "\n") do evenement(e) end
	end
	local reste = dormeurs
	dormeurs = {}
	for _, d in reste do
		if d.t <= horloge then
			reprendre(d.co, table.unpack(d.a or {}))
		else
			table.insert(dormeurs, d)
		end
	end
	rendu:tirer(dt)
	table.clear(out)
	textes, zones, n, nb = {}, {}, 0, 0
	cx0, cy0, cx1, cy1 = 0, 0, ecran.l, ecran.h
	for _, g in joueurGui._c do
		for _, c in g._c do
			visiter(c, 0, 0, ecran.l, ecran.h, 1, 0, 0, 0, 0, 0, 0, 0, ecran.l, ecran.h)
		end
	end
	-- le cadre d'or autour du bouton choisi à la manette
	local g = services.GuiService.SelectedObject
	if g and g._parent then
		local x, y, l, h = abs(g)
		clip(0, 0, ecran.l, ecran.h)
		for _, r in { { x + l / 2, y - 3, l + 10, 4 }, { x + l / 2, y + h + 3, l + 10, 4 }, { x - 3, y + h / 2, 4, h + 10 }, { x + l + 3, y + h / 2, 4, h + 10 } } do
			out[n + 1], out[n + 2], out[n + 3], out[n + 4], out[n + 5], out[n + 6], out[n + 7], out[n + 8] = 1, r2(r[1]), r2(r[2]), r2(r[3]), r2(r[4]), 0, 0xffd257, 1
			n += 8
		end
	end
	local s = dessous()
	if s ~= sur then
		if sur and sur._parent and rawget(sur, "MouseLeave") then sur.MouseLeave:tirer() end
		sur = s
		if s and rawget(s, "MouseEnter") then s.MouseEnter:tirer() end
	end
	local etat = charges[instances["MenusBlossom/Etat"]]
	local clicable = s ~= nil and rawget(s, "Activated") ~= nil
	return nb .. " " .. (if etat.v.nuit then 1 else 0) .. " " .. (if clicable then 1 else 0) .. "\2" .. table.concat(out, " ") .. "\2" .. table.concat(textes, "\1")
end

js_pret(image, function(l, h, barre)
	ecran.l, ecran.h, ecran.barre = l, h, barre
	installer()
	charges[instances["MenusBlossom/Config"]] = nil
	G.require(instances["MenusBlossom/Config"]).atlas = { "1", "2" }
	-- pas de 3D dans l'aperçu : un simple cadre tient la place du modèle
	G.require(instances["MenusBlossom/Api"]).modele3d = function(cadre, id, o)
		local UI = G.require(instances["MenusBlossom/UI"])
		local l, h = cadre.Size.X.Offset, cadre.Size.Y.Offset
		if G.require(instances["MenusBlossom/Dessins"]).existe("ins_" .. id .. "_0") then
			UI.imageC(cadre, "ins_" .. id .. "_0", l / 2, h / 2, 2, 3)
			return { jouer = function() end, tourner = function() end }
		end
		UI.cadre(cadre, l * 0.15, h * 0.1, l * 0.7, h * 0.8, if o and o.ombre then UI.C.encre else UI.C.violet, 2)
		return { jouer = function() end, tourner = function() end }
	end
	rawget(instances["MenusBlossom"], "_module")(instances["MenusBlossom"])
end, function(code)
	-- petites commandes de la page d'aperçu
	local Api = G.require(instances["MenusBlossom/Api"])
	local Demo = G.require(instances["MenusBlossom/Demo"])
	local c = string.split(code, " ")
	if c[1] == "encoche" then ecran.encoche = tonumber(c[2])
	elseif c[1] == "ouvrir" then Api.ouvrir(c[2], c[3])
	elseif c[1] == "fermer" then Api.fermer()
	elseif c[1] == "titre" then Demo.arreter() Api.titre()
	elseif c[1] == "groupe" then Demo.arreter() Api.lobby()
	elseif c[1] == "partie" then Api.partie() Demo.partie()
	elseif c[1] == "fin" then Demo.arreter() Api.fin(c[2] == "1")
	elseif c[1] == "troc" then
		local Etat = G.require(instances["MenusBlossom/Etat"])
		local styles = table.clone(Etat.v.styles)
		for i, o in G.require(instances["MenusBlossom/Skins"]).objets do
			if i % 5 == 0 then styles[o.id] = true end
		end
		Etat.changer("styles", styles)
		local e = { etat = c[2], nom = "Mika", id = 2 }
		if c[2] == "ouvert" then
			e.moi = { objets = { "skin_Lave_EpeePetale", "comp_Renard" }, pieces = 50, pret = c[3] == "pret" }
			e.lui = { objets = { "comp_Kitsune", "fleur_or", "skin_Miel_ArcBranche" }, pieces = 200, pret = true }
			e.deja, e.compte = { comp_Kitsune = true, fleur_or = true }, if c[3] == "pret" then 3 else nil
		elseif c[2] == "fini" then
			e.objets, e.pieces = { "comp_Kitsune", "fleur_or", "skin_Miel_ArcBranche" }, 200
		end
		Etat.changer("troc", if c[2] == "liste" then nil else e)
		if Api.calque() ~= "echange" then Api.ouvrir("echange") end
	elseif c[1] == "annonce" then Api.annoncer(c[2], tonumber(c[3]) or c[3], if c[4] == "_" then nil else c[4], c[5])
	elseif c[1] == "cadeau" then Api.changer("cadeau", { jour = tonumber(c[2]), pret = c[3] == "1", attente = 30000 })
	elseif c[1] == "prendre" then Api.actions.PrendreCadeau:emettre()
	elseif c[1] == "style" then Api.actions.Style:emettre(c[2])
	elseif c[1] == "box" then Api.box(c[2], c[3], if c[4] == "_" then nil else c[4], tonumber(c[5]))
	elseif c[1] == "robux" then Api.changer("robux", { Respawn = tonumber(c[2]), BoxDragon = tonumber(c[3]), BoxCeleste = tonumber(c[4]), BoxPremium = tonumber(c[5]) })
	elseif c[1] == "credit" then Api.changer("credits", { Respawn = tonumber(c[2]) })
	elseif c[1] == "rayon" then Api.etat.familleStyle = c[2]
	elseif c[1] == "chance" then Api.changer("chance", if c[2] then { s = tonumber(c[2]), par = c[3] } else nil)
	elseif c[1] == "depart" then Api.changer("depart", tonumber(c[2] or ""))
	elseif c[1] == "troc2" then Api.changer("troc", { etat = "ouvert", nom = "Mina", id = 2, moi = { objets = { "skin_Lave_EpeePetale", "skin_Lave_EpeePetale" }, pieces = 20, pret = false }, lui = { objets = { "comp_Renard" }, pieces = 0, pret = false }, deja = {} }) Api.ouvrir("echange")
	elseif c[1] == "special" then Api.changer("special", c[2])
	elseif c[1] == "debloque" then Api.etat.bilan.debloque = tonumber(c[2])
	elseif c[1] == "releve" then Api.releve(c[2], tonumber(c[3]) or 0)
	elseif c[1] == "sansfin" then
		-- sansfin <nuits tenues> <ancien record>
		Demo.arreter()
		Api.changer("bilan", { nuits = tonumber(c[2]), insectes = 640, construits = 52, recoltes = 310, pieces = 900, record = tonumber(c[3]) })
		Api.fin(false)
	elseif c[1] == "vie" then Api.changer("vie", tonumber(c[2]))
	elseif c[1] == "nuit" then Api.changer("nuit", c[2] == "1")
	elseif c[1] == "demo" then Demo.lancer()
	elseif c[1] == "appareil" then G.require(instances["MenusBlossom/Appareil"]).poser(c[2])
	elseif c[1] == "reste" then Api.changer("reste", tonumber(c[2]))
	elseif c[1] == "mort" then Api.mort(tonumber(c[2]))
	elseif c[1] == "equipe" then
		-- equipe <vivant 1|0> ... : un chiffre par joueur
		local l = {}
		for i = 2, #c do l[i - 1] = { id = i, nom = ({ "Toi", "Mika", "Lou", "Sacha", "Noa", "Charlie" })[i - 1], vivant = c[i] == "1", pv = if c[i] == "1" then 1 / i + 0.2 else 0, retour = horloge + 6 } end
		Api.changer("equipe", l)
	elseif c[1] == "attente" then Api.attente("Ta première partie arrive")
	elseif c[1] == "lieu" then Api.changer("lieu", c[2])
	elseif c[1] == "decouvre" then G.task.spawn(Api.decouverte, c[2], 10)
	elseif c[1] == "salon" then
		-- salon <places> <joueurs présents>
		local js = {}
		for i = 1, tonumber(c[3]) do js[i] = { nom = "Joueur" .. i, perso = i, id = i } end
		Api.changer("groupe", { taille = tonumber(c[2]), joueurs = js })
	elseif c[1] == "etape" then
		-- etape <n>|<titre>|<icone>|<compte>|<texte>|<guide séparé par des virgules>
		local e = string.split(string.sub(code, 7), "|")
		Api.changer("tuto", { n = tonumber(e[1]), total = 11, titre = e[2], icone = e[3], compte = if e[4] ~= "" then e[4] else nil,
			texte = if e[5] ~= "" then e[5] else nil, guide = if e[6] ~= "" and e[6] ~= "x" then string.split(e[6], ",") else nil, nuit = e[6] == "nuit" })
	end
end, function(nom)
	-- pixels d'un dessin en hexadécimal, pour les tests
	local b, l, h = G.require(instances["MenusBlossom/Dessins"]).pixels(nom)
	local t = {}
	for i = 0, l * h - 1 do t[i + 1] = string.format("%08x", buffer.readu32(b, i * 4)) end
	return table.concat(t)
end)
