--!strict
-- Un arbre, un rocher ou un buisson rétrécit un peu à chaque coup, et ne disparaît qu'au dernier.
-- Le serveur met à jour deux attributs du modèle : Reste (de 1 à 0) et Epuise.
local CollectionService = game:GetService("CollectionService")

local Recolte = {}
local PETIT = 0.72 -- taille juste avant le dernier coup

type Suivi = { k: number, but: number, choc: number, epuise: boolean }
local suivis: { [Instance]: Suivi } = {} -- seulement ceux qui bougent en ce moment
local tailles: { [Instance]: number } = {}
local caches: { [Instance]: boolean } = {} -- ceux qu'on ne voit plus, jusqu'à ce qu'ils repoussent
local MapBuilder: any

local function cacher(m: Instance, oui: boolean)
	caches[m] = if oui then true else nil
	for _, p in m:GetDescendants() do
		-- pas Transparency : c'est la cendre qui la règle
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if oui then 1 else 0
			p.CastShadow = not oui and p.Name ~= "Hitbox"
		end
	end
end

function Recolte.commencer(mb: any)
	MapBuilder = mb
	for _, tag in { "Bois", "Pierre", "Feuille", "Corde" } do
		for _, m in CollectionService:GetTagged(tag) do
			local function maj(direct: boolean?)
				local epuise = m:GetAttribute("Epuise") == true
				local reste = (m:GetAttribute("Reste") or 1) :: number
				local s = suivis[m] or { k = tailles[m] or 1, but = 1, choc = 0, epuise = false }
				if epuise then
					s.but = 0.06
				else
					if caches[m] or s.epuise then
						-- il repousse : on le voit grandir
						s.k = math.min(s.k, 0.15)
						cacher(m, false)
					end
					s.but = PETIT + (1 - PETIT) * reste
					s.choc = if reste < 1 then 1 else 0
				end
				s.epuise = epuise
				if direct then
					s.k = s.but
				end
				suivis[m] = s
			end
			m:GetAttributeChangedSignal("Epuise"):Connect(maj)
			m:GetAttributeChangedSignal("Reste"):Connect(maj)
			if m:GetAttribute("Epuise") or (m:GetAttribute("Reste") or 1) ~= 1 then
				maj(true)
			end
		end
	end
end

function Recolte.avancer(dt: number)
	for m, s in suivis do
		s.k += (s.but - s.k) * math.min(1, dt * (if s.epuise then 11 else 9))
		s.choc = math.max(0, s.choc - dt * 3.5)
		local fini = math.abs(s.k - s.but) < 0.006 and s.choc == 0
		if fini then
			s.k = s.but
			suivis[m] = nil
			if s.epuise then
				cacher(m, true)
			end
		end
		tailles[m] = s.k
		if MapBuilder.Echelle then
			-- un petit tassement au moment du coup
			MapBuilder.Echelle(m, s.k * (1 - 0.05 * math.sin(s.choc * math.pi)))
		end
	end
end

return Recolte
