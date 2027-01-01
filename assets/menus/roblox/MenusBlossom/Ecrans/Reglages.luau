--!strict
-- Réglages : curseurs en pétales et interrupteur des secousses.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local M = script.Parent.Parent
local Anim = require(M.Anim)
local Api = require(M.Api)
local Etat = require(M.Etat)
local Particules = require(M.Particules)
local UI = require(M.UI)
local C = UI.C

return function(parent: Frame, menus: any)
	local p = UI.panneau(parent, menus.vl, menus.vh, 300, 196, "RÉGLAGES")
	local c = p.contenu
	UI.boutonFermer(p, menus.fermer)
	local reg = Etat.v.reglages :: any

	local function curseur(nom: string, cle: string, y: number)
		UI.texte(c, nom, 24, y + 4, C.blanc, 8)
		local L = 130
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.Position = UDim2.fromOffset(108, y - 3)
		b.Size = UDim2.fromOffset(L, 22)
		b.ZIndex = 4
		b.Parent = c
		UI.encart(b, 0, 6, L, 10, 1)
		local plein = UI.cadre(b, 3, 9, 0, 4, C.rose, 6)
		local poignee = UI.imageC(b, "fleur", 0, 11, 8)
		local pct = UI.texte(c, "", 284, y + 4, C.or_, 8, "droite")
		local tenu = false
		local function dessiner()
			local v = reg[cle]
			plein.Size = UDim2.fromOffset((L - 6) * v, 4)
			poignee.Position = UDim2.fromOffset(3 + (L - 6) * v, 11)
			poignee.Rotation = v * 360
			pct.poser(math.floor(v * 100 + 0.5) .. "%")
		end
		local function suivre(pos: Vector3)
			-- positions réelles à l'écran : le rapport ne dépend pas de l'agrandissement
			local v = math.clamp((pos.X - b.AbsolutePosition.X) / b.AbsoluteSize.X, 0, 1)
			reg[cle] = math.floor(v * 20 + 0.5) / 20
			dessiner()
		end
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				tenu = true
				Anim.pulser(poignee, 0.4)
				suivre(input.Position)
			end
		end)
		local bouge = UserInputService.InputChanged:Connect(function(input)
			if tenu and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				suivre(input.Position)
			end
		end)
		local lache = UserInputService.InputEnded:Connect(function(input)
			if tenu and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				tenu = false
				Etat.changer("reglages", reg)
				Api.actions.Reglage:emettre(cle, reg[cle])
				Particules.eclat(b, 3 + (L - 6) * reg[cle], 11, 10, "petale", 10)
			end
		end)
		-- à la manette : le stick ou les flèches, à gauche et à droite
		b.NextSelectionLeft, b.NextSelectionRight = b, b
		local dernier = 0
		local function pousser(d: number)
			if GuiService.SelectedObject ~= b or os.clock() - dernier < 0.12 then
				return
			end
			dernier = os.clock()
			reg[cle] = math.clamp(math.floor(reg[cle] * 20 + d + 0.5) / 20, 0, 1)
			dessiner()
			Etat.changer("reglages", reg)
			Api.actions.Reglage:emettre(cle, reg[cle])
		end
		local fleches = UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight then
				pousser(if input.KeyCode == Enum.KeyCode.DPadRight then 2 else -2)
			end
		end)
		local stick = UserInputService.InputChanged:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.6 then
				pousser(math.sign(input.Position.X))
			end
		end)
		if cle == "musique" then
			UI.foyer = b
		end
		b.Destroying:Once(function()
			fleches:Disconnect()
			stick:Disconnect()
			bouge:Disconnect()
			lache:Disconnect()
		end)
		dessiner()
	end
	curseur("Musique", "musique", 42)
	curseur("Effets", "effets", 70)
	curseur("Pétales", "petales", 98)

	UI.texte(c, "Secousses", 24, 130, C.blanc, 8)
	local b: UI.Bouton
	b = UI.bouton(c, "", 108, 124, 40, 18, function()
		reg.secousses = not reg.secousses
		Etat.changer("reglages", reg)
		Api.actions.Reglage:emettre("secousses", reg.secousses)
	end, { style = "gris", petales = false })
	local pastille = UI.imageC(b.corps, "ic_coche", 10, 9, 8)
	local function etat()
		b.style(if reg.secousses then "vert" else "gris")
		pastille.ImageTransparency = if reg.secousses then 0 else 0.7
		Anim.vers(pastille, 0.25, { Position = UDim2.fromOffset(if reg.secousses then 29 else 11, 9) }, Anim.elan)
	end
	Etat.quand(c, "reglages", etat)
	etat()

	UI.bouton(c, "C'EST BON", 95, 160, 110, 20, menus.fermer, { style = "rose", reflet = true })
	return p.fermer
end
