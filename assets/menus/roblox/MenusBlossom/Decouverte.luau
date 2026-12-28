--!strict
-- « Tu as découvert... » : un bandeau glisse depuis la droite, une découverte après l'autre.
local M = script.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Dessins = require(M.Dessins)
local Donnees = require(M.Donnees)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

local file: { { id: string, pieces: number } } = {}
local occupe = false

local function montrer(parent: Instance, menus: any, id: string, pieces: number)
	local d = nil
	for _, x in Donnees.insectes do
		if x.id == id then
			d = x
		end
	end
	if not d then
		return
	end
	local L, H = 190, 48
	local x, y = menus.vl - menus.marges.d - L - 6, menus.marges.h + (if not menus.tactile then 130 elseif Etat.v.tuto then 120 else 84)
	local f = UI.cadre(parent, menus.vl + 10, y, L, H, nil, 70)
	f.Name = "Decouverte"
	UI.encart(f, 0, 0, L, H, 1)
	if Dessins.existe("ins_" .. id .. "_0") then
		local im = UI.objet(f, "ins_" .. id .. "_0", 25, 24, 40, 6)
		Anim.boucle(im, function(t)
			Dessins.poser(im, "ins_" .. id .. "_" .. math.floor(t * 12) % 6)
			return false
		end)
	else
		-- les derniers insectes n'ont pas de dessin : on montre leur modèle
		Api.modele3d(UI.cadre(f, 5, 4, 40, 40, nil, 6), id, { anim = "Repos", face = -26 })
	end
	UI.texte(f, "TU AS DÉCOUVERT", 50, 7, C.rosePale, 6, "gauche", 6)
	UI.texte(f, d.nom, 50, 18, C.or_, if (utf8.len(d.nom) or 0) > 16 then 6 else 8, "gauche", 6)
	UI.texte(f, "Récompense", 50, 33, C.blanc, 6, "gauche", 6)
	UI.piece(f, 122, 36, 6)
	UI.texte(f, "+" .. pieces, 130, 32, C.or_, 8, "gauche", 6)
	UI.son("fabriquer")
	Anim.vers(f, 0.45, { Position = UDim2.fromOffset(x, y) }, Anim.elan, 0, function()
		Particules.eclat(f, 25, 24, 16, "petale", 40)
	end)
	local debut = os.clock()
	while os.clock() - debut < 3.2 and not menus.bandeau() do
		task.wait() -- elle laisse aussi la place à un bandeau qui arrive
	end
	Anim.vers(f, 0.3, { Position = UDim2.fromOffset(menus.vl + 10, y) }, Anim.entree, 0, function()
		f:Destroy()
	end)
	task.wait(0.4)
end

return function(parent: Instance, menus: any, id: string, pieces: number)
	table.insert(file, { id = id, pieces = pieces })
	if occupe then
		return
	end
	occupe = true
	while #file > 0 do
		while menus.bandeau() do
			task.wait(0.1) -- un grand bandeau passe d'abord
		end
		local q = table.remove(file, 1) :: any
		montrer(parent, menus, q.id, q.pieces)
	end
	occupe = false
end
