--!strict
-- Rideau de pétales : des carrés roses recouvrent l'écran en vague, puis se retirent.
local Anim = require(script.Parent.Anim)
local Particules = require(script.Parent.Particules)
local UI = require(script.Parent.UI)

local ROSES = { Color3.fromHex("#ffd6fb"), Color3.fromHex("#ffb8f4"), Color3.fromHex("#f796ea"), Color3.fromHex("#e577e0") }
local CENDRES = { Color3.fromHex("#5c5468"), Color3.fromHex("#4a4356"), Color3.fromHex("#3a3445"), Color3.fromHex("#2a2533") }

return function(parent: Instance, l: number, h: number, milieu: () -> (), sombre: boolean?)
	local COTE = 24
	local voile = Instance.new("TextButton") -- bloque les clics pendant le passage
	voile.Text = ""
	voile.AutoButtonColor = false
	voile.BackgroundTransparency = 1
	voile.Size = UDim2.fromOffset(l, h)
	voile.ZIndex = 100
	voile.Name = "Transition"
	voile.Parent = parent
	local tons = if sombre then CENDRES else ROSES
	local cases: { any } = {}
	for y = 0, math.ceil(h / COTE) - 1 do
		for x = 0, math.ceil(l / COTE) - 1 do
			local f = UI.cadre(voile, (x + 0.5) * COTE, (y + 0.5) * COTE, 0, 0, tons[1 + math.floor((math.sin(x * 12.99 + y * 78.23) * 43758.5) % 4)])
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			table.insert(cases, { f = f, d = (x + y * 0.8) / (l / COTE + h / COTE * 0.8) * 0.4 + ((x * 13 + y * 7) % 5) * 0.012 })
		end
	end
	local logo = UI.imageC(voile, "fleur", l / 2, h / 2, 5, 3)
	Anim.surgir(logo, 0.35, 0.3)
	Anim.boucle(logo, function(t)
		logo.Rotation = math.floor(t * 12) * 18
		return false
	end)

	local OUVRE, PAUSE = 0.72, 0.3
	local change = false
	Anim.boucle(voile, function(t)
		if t >= OUVRE and not change then
			change = true
			milieu()
		end
		local retour = t > OUVRE + PAUSE
		for _, c in cases do
			local k = if retour then 1 - (t - OUVRE - PAUSE - c.d) / 0.25 else (t - c.d) / 0.25
			local s = math.ceil(math.clamp(k, 0, 1) * COTE / 2) * 2
			c.f.Size = UDim2.fromOffset(s, s)
		end
		if retour and logo.Visible then
			logo.Visible = false
			Particules.eclat(voile, l / 2, h / 2, 40, if sombre then "cendre" else "petale", 60)
		end
		if t > OUVRE + PAUSE + 1.1 then
			voile:Destroy()
			return true
		end
		return false
	end)
end
