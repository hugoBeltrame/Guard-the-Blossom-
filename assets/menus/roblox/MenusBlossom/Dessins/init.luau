--!strict
-- Donne aux ImageLabel les dessins fabriqués par src/atlas.py.
local AssetService = game:GetService("AssetService")

local Config = require(script.Parent.Config)
local Index = require(script.Index)

local Dessins = {}

local BASE64 = {} :: { [number]: number }
for i = 1, 64 do
	BASE64[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end

local paquets = {} :: { [number]: string }

local function paquet(n: number): string
	local p = paquets[n]
	if not p then
		p = require(script:FindFirstChild("Paquet_" .. n) :: any) :: string
		paquets[n] = p
	end
	return p
end

-- base64 vers octets
local function octets(s: string, debut: number, long: number): (buffer, number)
	local b = buffer.create(long // 4 * 3)
	local o = 0
	for i = debut, debut + long - 1, 4 do
		local a, c, d, e = string.byte(s, i, i + 3)
		local v = bit32.lshift(BASE64[a], 18) + bit32.lshift(BASE64[c], 12) + bit32.lshift(BASE64[d] or 0, 6) + (BASE64[e] or 0)
		buffer.writeu8(b, o, bit32.rshift(v, 16))
		buffer.writeu8(b, o + 1, bit32.band(bit32.rshift(v, 8), 255))
		buffer.writeu8(b, o + 2, bit32.band(v, 255))
		o += 3
	end
	if string.byte(s, debut + long - 1) == 61 then
		o -= 1
	end
	if string.byte(s, debut + long - 2) == 61 then
		o -= 1
	end
	return b, o
end

-- Les pixels RVBA d'un dessin
function Dessins.pixels(nom: string): (buffer, number, number)
	local d = Index.dessins[nom]
	local l, h = d[1], d[2]
	local src, fin = octets(paquet(d[6]), d[7], d[8])
	local plat = buffer.create(1 + 1024 + l * h)
	local i, o = 0, 0
	while i < fin do
		local c = buffer.readu8(src, i)
		if c < 128 then
			buffer.copy(plat, o, src, i + 1, c + 1)
			i += c + 2
			o += c + 1
		else
			local n, dist = c - 124, buffer.readu16(src, i + 1)
			for k = o, o + n - 1 do
				buffer.writeu8(plat, k, buffer.readu8(plat, k - dist))
			end
			i += 3
			o += n
		end
	end
	local debut = 1 + (buffer.readu8(plat, 0) + 1) * 4
	local px = buffer.create(l * h * 4)
	for k = 0, l * h - 1 do
		buffer.writeu32(px, k * 4, buffer.readu32(plat, 1 + buffer.readu8(plat, debut + k) * 4))
	end
	return px, l, h
end

local contenus = {} :: { [string]: Content }
local images = {} :: { EditableImage } -- gardées en vie tant que les menus existent
local prevenu = false

local function contenu(nom: string): Content?
	local c = contenus[nom]
	if c then
		return c
	end
	local ok, res = pcall(function()
		local px, l, h = Dessins.pixels(nom)
		local taille = Vector2.new(l, h)
		local image = AssetService:CreateEditableImage({ Size = taille })
		image:WritePixelsBuffer(Vector2.zero, taille, px)
		table.insert(images, image)
		return Content.fromObject(image)
	end)
	if ok then
		contenus[nom] = res
		return res
	end
	if not prevenu then
		prevenu = true
		warn("[MenusBlossom] Dessins indisponibles. Active « Allow Mesh / Image APIs » dans Experience Settings > Security,"
			.. " ou envoie les deux images de atlas/ et mets leurs identifiants dans Config. Détail : " .. tostring(res))
	end
	return nil
end

function Dessins.existe(nom: string): boolean
	return Index.dessins[nom] ~= nil
end

function Dessins.taille(nom: string): (number, number)
	local d = Index.dessins[nom]
	if not d then
		error("Dessin inconnu : " .. nom)
	end
	return d[1], d[2]
end

function Dessins.poser(label: ImageLabel, nom: string)
	local d = Index.dessins[nom]
	if not d then
		error("Dessin inconnu : " .. nom)
	end
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	local id = Config.atlas[d[3]]
	if id and id ~= "" then
		label.Image = id
		label.ImageRectOffset = Vector2.new(d[4], d[5])
		label.ImageRectSize = Vector2.new(d[1], d[2])
	else
		local c = contenu(nom)
		if c then
			label.ImageContent = c
		end
	end
end

-- Seulement un morceau du dessin, en pixels du dessin
function Dessins.morceau(label: ImageLabel, nom: string, x: number, y: number, l: number, h: number)
	Dessins.poser(label, nom)
	local d = Index.dessins[nom]
	local id = Config.atlas[d[3]]
	local coin = if id and id ~= "" then Vector2.new(d[4], d[5]) else Vector2.zero
	label.ImageRectOffset = coin + Vector2.new(x, y)
	label.ImageRectSize = Vector2.new(l, h)
end

-- Prépare les dessins petit à petit, pour que l'ouverture d'un menu ne saccade pas
function Dessins.prechauffer()
	if Config.atlas[1] and Config.atlas[1] ~= "" then
		return
	end
	local t = os.clock()
	for nom in Index.dessins do
		if not contenus[nom] then
			contenu(nom)
			if prevenu then
				return
			end
			if os.clock() - t > 0.004 then
				task.wait()
				t = os.clock()
			end
		end
	end
end

return Dessins
