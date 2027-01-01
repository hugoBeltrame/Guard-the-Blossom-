--!strict
-- La tête de chaque joueur de la partie, en haut à droite. Celui qui tombe part en pixels, puis on compte les secondes avant son retour.
local M = script.Parent
local Anim = require(M.Anim)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

local COTE, PAS, PAR_LIGNE = 24, 27, 6

type Tete = { f: Frame, photo: ImageLabel, voile: Frame, vie: Frame, compte: UI.Texte, vivant: boolean, retour: number, x: number, y: number }

-- (droite, y) : coin en haut à droite de la première tête
return function(parent: Instance, droite: number, y: number)
	local tetes: { [number]: Tete } = {}

	local function creer(j: Etat.Equipier, n: number): Tete
		local f = UI.cadre(parent, droite + 80, y, COTE, COTE + 6, nil, 3)
		f.Name = "Tete"
		UI.encart(f, 0, 0, COTE, COTE, 1)
		-- l'initiale, en attendant la photo
		UI.texte(f, string.upper(string.sub(j.nom, 1, 1)), COTE / 2, 8, C.mauve, 8, "milieu", 2)
		local photo = Instance.new("ImageLabel")
		photo.BackgroundTransparency = 1
		photo.Position, photo.Size = UDim2.fromOffset(2, 2), UDim2.fromOffset(COTE - 4, COTE - 4)
		photo.Image = `rbxthumb://type=AvatarHeadShot&id={j.id}&w=150&h=150`
		photo.ZIndex = 5
		photo.Parent = f
		local voile = UI.cadre(f, 2, 2, COTE - 4, COTE - 4, C.noir, 6)
		voile.BackgroundTransparency = 1
		local compte = UI.texte(f, "", COTE / 2, 8, C.blanc, 8, "milieu", 7)
		UI.cadre(f, 0, COTE, COTE, 5, C.encre, 4)
		local vie = UI.cadre(f, 1, COTE + 1, COTE - 2, 3, C.vert, 5)
		return { f = f, photo = photo, voile = voile, vie = vie, compte = compte, vivant = true, retour = 0, x = -1, y = -1 }
	end

	local function tomber(t: Tete)
		t.photo.ImageColor3 = Color3.fromHex("#6b6288")
		Anim.vers(t.voile, 0.3, { BackgroundTransparency = 0.45 })
		Anim.secouer(t.photo, 3, 0.4)
		-- des morceaux de la photo se détachent et tombent
		for i = 0, 24 do
			local x0, y0 = 2 + (i % 5) * 4, 2 + (i // 5) * 4
			local m = UI.cadre(t.f, x0, y0, 4, 4, ({ C.rose, C.mauve, C.violet, C.rosePale })[1 + i % 4], 9)
			local vx, vy, delai = math.random(-22, 22), math.random(-46, -12), (i // 5) * 0.05
			Anim.boucle(m, function(s)
				local k = math.max(0, s - delai)
				m.Position = UDim2.fromOffset(x0 + vx * k, y0 + vy * k + 150 * k * k)
				m.BackgroundTransparency = math.clamp(k * 1.7 - 0.5, 0, 1)
				if k > 0.9 then
					m:Destroy()
					return true
				end
				return false
			end)
		end
	end
	local function revenir(t: Tete)
		t.photo.ImageColor3 = Color3.new(1, 1, 1)
		t.compte.poser("")
		Anim.vers(t.voile, 0.2, { BackgroundTransparency = 1 })
		Particules.eclat(t.f, COTE / 2, COTE / 2, 14, "petale", 26)
	end

	local function changer(liste: { Etat.Equipier })
		local vus: { [number]: boolean } = {}
		for i, j in liste do
			vus[j.id] = true
			local t = tetes[j.id]
			if not t then
				t = creer(j, i)
				tetes[j.id] = t
			end
			local x, yy = droite - COTE - ((i - 1) % PAR_LIGNE) * PAS, y + ((i - 1) // PAR_LIGNE) * (COTE + 9)
			if x ~= t.x or yy ~= t.y then
				t.x, t.y = x, yy
				Anim.vers(t.f, 0.5, { Position = UDim2.fromOffset(x, yy) }, Anim.elan, i * 0.06)
			end
			Anim.vers(t.vie, 0.25, { Size = UDim2.fromOffset(math.floor((COTE - 2) * j.pv + 0.5), 3) })
			t.vie.BackgroundColor3 = if j.pv < 0.35 then Color3.fromHex("#ff5a5a") else C.vert
			t.retour = j.retour or 0
			if j.vivant ~= t.vivant then
				t.vivant = j.vivant
				if j.vivant then
					revenir(t)
				else
					tomber(t)
				end
			end
		end
		for id, t in tetes do
			if not vus[id] then
				tetes[id] = nil
				t.f:Destroy()
			end
		end
	end
	Etat.quand(parent, "equipe", changer)
	changer(Etat.v.equipe)
	Anim.boucle(parent, function()
		for _, t in tetes do
			if not t.vivant then
				t.compte.poser(tostring(math.max(1, math.ceil(t.retour - os.clock()))))
			end
		end
		return false
	end)
end
