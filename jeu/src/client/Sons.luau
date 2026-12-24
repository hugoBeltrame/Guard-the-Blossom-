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

local GENERAL = 0.4 -- volume de tout le jeu
-- Les deux curseurs du menu Réglages
function Sons.volumes(musique: number, effets: number)
	gMusique.Volume, gEffets.Volume = musique * GENERAL, effets * GENERAL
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
local lecteur: Sound? = nil
local reprise: { [string]: number } = {} -- où chaque musique s'était arrêtée

local function fondre(s: Sound, volume: number, duree: number)
	TweenService:Create(s, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Volume = volume }):Play()
end

local function lancer(nom: string, a: Audios.Audio, position: number, duree: number)
	local s = creer(a, gMusique)
	s.Name, s.Volume = nom, 0
	s.Parent = SoundService
	s:Play()
	s.TimePosition = position
	fondre(s, a[2], duree)
	lecteur = s
end

local function eteindre()
	local s = lecteur
	if s then
		fondre(s, 0, FONDU)
		Debris:AddItem(s, FONDU + 0.1)
		lecteur = nil
	end
end

-- `unique` : la musique se joue une seule fois, depuis le début (victoire, défaite)
function Sons.musique(nom: string?, unique: boolean?)
	if nom ~= enCours then
		if enCours and lecteur then
			reprise[enCours] = lecteur.TimePosition
		end
		eteindre()
		enCours = nom
		local a = if nom then Audios.musiques[nom] else nil
		if nom and existe(a) then
			local audio = a :: Audios.Audio
			lancer(nom, audio, if unique then audio[3] or 0 else reprise[nom] or audio[3] or 0, if unique then 0.3 else FONDU)
		end
		return
	end
	-- ces musiques finissent par un fondu : on relance le début avant, pour ne jamais laisser de blanc
	local s = lecteur
	if s and nom and not unique and s.TimeLength > 0 then
		local audio = Audios.musiques[nom]
		if s.TimePosition > s.TimeLength - (audio[4] or 0) - FONDU then
			eteindre()
			lancer(nom, audio, audio[3] or 0, FONDU)
		end
	end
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
-- les tourelles répètent ces bruits toute la nuit : on les espace pour ne pas lasser (en secondes)
local ESPACE = { souffle = 3, soin = 4, tourelle_tir = 0.25, insecte_touche = 0.12, onde = 0.5 } :: { [string]: number }
local MAX = 28 -- au-delà, on n'entendrait plus qu'un brouhaha

local function placer(s: Sound, portee: number)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = portee * 0.12, portee
end

function Sons.jouer(nom: string, ou: (Vector3 | BasePart)?, force: number?, portee: number?)
	local a = Audios.bruitages[nom]
	local t = os.clock()
	if not existe(a) or nombre >= MAX or t - (dernier[nom] or 0) < (ESPACE[nom] or 0.06) then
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
