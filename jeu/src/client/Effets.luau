--!strict
-- Les petits effets : projectiles, explosions, rayons, nombres de dégâts, éclats de bois et de pierre.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Reseau = require(game:GetService("ReplicatedStorage").Jeu.Reseau)
local Sons = require(script.Parent.Sons)

local Effets = {}
local dossier = Instance.new("Folder")
dossier.Name = "Effets"
dossier.Parent = workspace

local function bloc(taille: Vector3, pos: Vector3, couleur: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Position, p.Color = taille, pos, couleur
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = dossier
	return p
end

-- Des cubes qui sautent et retombent
function Effets.eclats(pos: Vector3, couleur: Color3, n: number, force: number)
	for _ = 1, n do
		local t = 0.35 + math.random() * 0.5
		local p = bloc(Vector3.one * t, pos, couleur)
		p.Anchored = false
		p.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, 0.6 + math.random() * 0.6, math.random() - 0.5) * force
		p.AssemblyAngularVelocity = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9))
		TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 0.05 }):Play()
		Debris:AddItem(p, 0.75)
	end
end

local function cube(p: BasePart, tween: TweenInfo, but: { [string]: any })
	TweenService:Create(p, tween, but):Play()
	Debris:AddItem(p, tween.Time + 0.05)
end

local ACTIONS = {
	Tir = function(de: Vector3, a: Vector3, duree: number, couleur: string?, taille: number?, cloche: boolean?)
		local c = Color3.fromHex(couleur or "#ffffff")
		local e = taille or 1
		local p = bloc(Vector3.new(0.5, 0.5, if cloche then 0.5 else 1.8) * e, de, c)
		local traine = Instance.new("Trail")
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.2 * e, 0), Vector3.new(0, -0.2 * e, 0)
		a0.Parent, a1.Parent = p, p
		traine.Attachment0, traine.Attachment1 = a0, a1
		traine.Color, traine.Transparency = ColorSequence.new(c), NumberSequence.new(0.3, 1)
		traine.Lifetime, traine.LightEmission = 0.25, 0
		traine.Parent = p
		local t, haut = 0, if cloche then (a - de).Magnitude * 0.28 else 0
		local lien: RBXScriptConnection
		lien = RunService.Heartbeat:Connect(function(dt)
			t += dt / math.max(duree, 0.05)
			if t >= 1 then
				lien:Disconnect()
				p:Destroy()
				return
			end
			local q = de:Lerp(a, t) + Vector3.new(0, math.sin(t * math.pi) * haut, 0)
			if (q - p.Position).Magnitude > 0.01 then
				p.CFrame = CFrame.lookAt(q, q + (q - p.Position))
			end
		end)
	end,
	Explosion = function(pos: Vector3, rayon: number, couleur: string?)
		local c = Color3.fromHex(couleur or "#ffd84a")
		Sons.jouer(if c.R > 0.9 and c.B < 0.3 then "explosion_feu" else "explosion", pos, math.clamp(rayon / 10, 0.6, 1.2), 180)
		local p = bloc(Vector3.one, pos, c)
		p.Shape = Enum.PartType.Ball
		p.Transparency = 0.35
		cube(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * rayon * 1.8, Transparency = 1 })
		Effets.eclats(pos + Vector3.new(0, 1, 0), c, 10, 34)
	end,
	Onde = function(pos: Vector3, rayon: number, couleur: string?, bruit: string?)
		Sons.jouer(bruit or "onde", pos, 1, if bruit then 90 else 180)
		local p = bloc(Vector3.new(0.4, 2, 2), pos, Color3.fromHex(couleur or "#ff7a2a"))
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
		p.Transparency = 0.4
		cube(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, rayon * 2, rayon * 2), Transparency = 1 })
	end,
	-- `bruit` : seulement quand la tourelle n'a pas déjà son propre son
	Rayon = function(de: Vector3, a: Vector3, couleur: string?, bruit: boolean?)
		if bruit then
			Sons.jouer("rayon", de)
		end
		local d = (a - de).Magnitude
		local p = bloc(Vector3.new(0.7, 0.7, d), de, Color3.fromHex(couleur or "#ffd84a"))
		p.CFrame = CFrame.lookAt(de:Lerp(a, 0.5), a)
		cube(p, TweenInfo.new(0.35), { Size = Vector3.new(0.05, 0.05, d), Transparency = 0.6 })
	end,
	Vent = function(pos: Vector3, dir: Vector3, portee: number)
		for i = 1, 10 do
			local cote = dir:Cross(Vector3.yAxis) * (math.random() - 0.5) * 8
			local p = bloc(Vector3.new(0.5, 0.15, 0.8), pos + cote + Vector3.new(0, math.random() * 3 - 1, 0), Color3.fromHex(if i % 2 == 0 then "#ff9fe0" else "#ffd0f3"))
			cube(p, TweenInfo.new(0.5 + math.random() * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = p.Position + dir * portee + cote, Orientation = Vector3.new(math.random(360), math.random(360), 0), Transparency = 1,
			})
		end
	end,
	Bloque = function(pos: Vector3)
		Sons.jouer("bloque", pos)
		Effets.eclats(pos + Vector3.new(0, 2, 0), Color3.fromHex("#6ff2ff"), 6, 24)
	end,
	CoupArbre = function(pos: Vector3)
		Sons.jouer("arbre_touche", pos, 1, 260)
		Effets.eclats(pos, Color3.fromHex("#ff9fe0"), 8, 26)
		Effets.eclats(pos, Color3.fromHex("#6a3c38"), 4, 26)
	end,
	Recolte = function(modele: Model?, tag: string, fini: boolean)
		if not modele then
			return
		end
		local cf, taille = modele:GetBoundingBox()
		local c = ({ Bois = "#a9653a", Pierre = "#b1abc7", Feuille = "#7ad13a", Corde = "#e6c07a" } :: { [string]: string })[tag]
		local pied = cf.Position - Vector3.new(0, taille.Y / 2 - 3, 0)
		Sons.jouer(string.lower(tag), pied)
		if fini and (tag == "Bois" or tag == "Pierre") then
			Sons.jouer(if tag == "Bois" then "arbre_tombe" else "roche_brisee", pied)
		end
		Effets.eclats(pied, Color3.fromHex(c), if fini then 16 else 6, 30)
	end,
	-- le décor cassé par une construction
	Degage = function(lieux: { Vector3 })
		for _, pos in lieux do
			Effets.eclats(pos + Vector3.new(0, 2, 0), Color3.fromHex("#b1abc7"), 10, 28)
			Effets.eclats(pos + Vector3.new(0, 1, 0), Color3.fromHex("#7ad13a"), 6, 24)
		end
		Sons.jouer("casse_bois", lieux[1], 0.7)
	end,
	Degats = function(pos: Vector3, n: number)
		local cam = workspace.CurrentCamera
		if not cam or (cam.CFrame.Position - pos).Magnitude > 110 then
			return
		end
		Sons.jouer("insecte_touche", pos, math.clamp(n / 60, 0.45, 1))
		local p = bloc(Vector3.one * 0.1, pos + Vector3.new(math.random() * 3 - 1.5, 0, 0), Color3.new())
		p.Transparency = 1
		local g = Instance.new("BillboardGui")
		g.Size, g.AlwaysOnTop = UDim2.fromScale(5, 2), true
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		l.Font, l.TextScaled, l.Text = Enum.Font.Arcade, true, tostring(n)
		l.TextColor3 = Color3.fromHex(if n >= 100 then "#ffd84a" else "#ffffff")
		l.TextStrokeTransparency = 0
		l.Parent = g
		g.Parent = p
		TweenService:Create(l, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		cube(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = p.Position + Vector3.new(0, 4, 0) })
	end,
} :: { [string]: (...any) -> () }

for nom, fn in ACTIONS do
	Reseau.quand(nom, fn)
end

return Effets
