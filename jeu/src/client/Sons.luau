--!strict
--[[
Les sons du jeu : musiques avec fondu, ambiances de fond, bruitages placés dans le monde.

	Sons.musique("nuit")               -- passe doucement à une autre musique (nil : silence)
	Sons.ambiance("nuit_grillons", 0.6) -- volume d'une ambiance, de 0 à 1
	Sons.jouer("bois", position)       -- un bruitage ; sans position, il s'entend partout
	Sons.boucle("bourdonnement", piece) -- un son accroché à une pièce
]]
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Audios = require(game:GetService("ReplicatedStorage").Jeu.Audios)

local Sons = {}

local function groupe(nom: string): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name = nom
	g.Parent = SoundService
	return g
end
local gMusique, gEffets = groupe("Musique"), groupe("Effets")

-- Les deux curseurs du menu Réglages
function Sons.volumes(musique: number, effets: number)
	gMusique.Volume, gEffets.Volume = musique, effets
end

local function creer(a: Audios.Audio, dans: SoundGroup): Sound
	local s = Instance.new("Sound")
	s.SoundId = a[1]
	s.Volume = a[2]
	s.TimePosition = a[3] or 0
	s.SoundGroup = dans
	return s
end

local function existe(a: Audios.Audio?): boolean
	return a ~= nil and a[1] ~= ""
end

------------------------------------------------------------ musique
local FONDU = 2.5
local enCours: string? = nil
local lecteurs: { [string]: Sound } = {}

-- `unique` : la musique se joue une seule fois (victoire, défaite)
function Sons.musique(nom: string?, unique: boolean?)
	if nom == enCours then
		return
	end
	local avant = enCours and lecteurs[enCours]
	enCours = nom
	if avant then
		TweenService:Create(avant, TweenInfo.new(FONDU), { Volume = 0 }):Play()
		task.delay(FONDU, function()
			if enCours == nil or lecteurs[enCours] ~= avant then
				avant:Pause()
			end
		end)
	end
	local a = if nom then Audios.musiques[nom] else nil
	if not nom or not existe(a) then
		return
	end
	local audio = a :: Audios.Audio
	local s = lecteurs[nom]
	if not s then
		s = creer(audio, gMusique)
		s.Name = nom
		s.Parent = SoundService
		lecteurs[nom] = s
	end
	s.Looped = not unique
	s.Volume = 0
	if unique then
		s.TimePosition = audio[3] or 0
		s:Play()
	else
		s:Resume() -- reprend où elle en était : on n'entend pas toujours le même début
		if not s.IsPlaying then
			s:Play()
		end
	end
	TweenService:Create(s, TweenInfo.new(if unique then 0.4 else FONDU), { Volume = audio[2] }):Play()
end

------------------------------------------------------------ ambiances
local fonds: { [string]: Sound } = {}
function Sons.ambiance(nom: string, force: number)
	local a = Audios.ambiances[nom]
	if not existe(a) then
		return
	end
	local audio = a :: Audios.Audio
	local s = fonds[nom]
	if not s then
		if force <= 0.01 then
			return
		end
		s = creer(audio, gEffets)
		s.Name, s.Looped = nom, true
		s.Parent = SoundService
		s:Play()
		fonds[nom] = s
	end
	s.Volume = audio[2] * force
	if force <= 0.01 and s.IsPlaying then
		s:Pause()
	elseif force > 0.01 and not s.IsPlaying then
		s:Resume()
	end
end

------------------------------------------------------------ bruitages
local dernier: { [string]: number } = {}
local nombre = 0
local MAX = 28 -- au-delà, on n'entendrait plus qu'un brouhaha

local function placer(s: Sound, portee: number)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = portee * 0.12, portee
end

function Sons.jouer(nom: string, ou: (Vector3 | BasePart)?, force: number?, portee: number?)
	local a = Audios.bruitages[nom]
	local t = os.clock()
	if not existe(a) or nombre >= MAX or t - (dernier[nom] or 0) < 0.06 then
		return
	end
	local loin = portee or 140
	local p = if typeof(ou) == "Instance" then (ou :: BasePart).Position else ou :: Vector3?
	local cam = workspace.CurrentCamera
	if p and cam and (p - cam.CFrame.Position).Magnitude > loin then
		return
	end
	dernier[nom] = t
	local audio = a :: Audios.Audio
	local s = creer(audio, gEffets)
	s.Volume = audio[2] * (force or 1)
	-- jamais deux fois exactement le même son, sauf dans les menus
	s.PlaybackSpeed = if p then 0.93 + math.random() * 0.14 else 1
	local support: Attachment? = nil
	if p then
		local at = Instance.new("Attachment")
		at.Position = p -- le Terrain est à l'origine
		at.Parent = workspace.Terrain
		support = at
		placer(s, loin)
		s.Parent = at
	else
		s.Parent = SoundService
	end
	nombre += 1
	local fini = false
	local function finir()
		if not fini then
			fini = true
			nombre -= 1
			s:Destroy()
			if support then
				support:Destroy()
			end
		end
	end
	s.Ended:Once(finir)
	task.delay(8, finir)
	s:Play()
end

-- Un son continu accroché à une pièce : il s'arrête quand la pièce disparaît
function Sons.boucle(nom: string, piece: BasePart, force: number?, vitesse: number?, portee: number?): Sound?
	local a = Audios.ambiances[nom]
	if not existe(a) then
		return nil
	end
	local audio = a :: Audios.Audio
	local s = creer(audio, gEffets)
	s.Volume = audio[2] * (force or 1)
	s.Looped = true
	s.PlaybackSpeed = vitesse or 1
	placer(s, portee or 70)
	s.Parent = piece
	s:Play()
	s.TimePosition = math.random() * 3 -- les insectes ne battent pas des ailes tous ensemble
	return s
end

-- Baisse la musique un instant, pour laisser passer une annonce
function Sons.attenuer(duree: number)
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain = -8, -8, -8
	e.Parent = gMusique
	TweenService:Create(e, TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, duree), { LowGain = 0, MidGain = 0, HighGain = 0 }):Play()
	Debris:AddItem(e, duree + 1.1)
end

return Sons
