--!strict
-- Un petit message en bas de l'écran, dans le style des menus.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "Messages"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local cadre = Instance.new("TextLabel")
cadre.AnchorPoint = Vector2.new(0.5, 1)
cadre.Position = UDim2.fromScale(0.5, 0.74)
cadre.AutomaticSize = Enum.AutomaticSize.XY
cadre.BackgroundColor3, cadre.BorderSizePixel = Color3.fromHex("#2c2442"), 0
cadre.Font, cadre.TextSize, cadre.TextColor3 = Enum.Font.Arcade, 18, Color3.new(1, 1, 1)
cadre.Visible = false
cadre.Parent = gui
local marge = Instance.new("UIPadding")
marge.PaddingTop, marge.PaddingBottom, marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 16), UDim.new(0, 16)
marge.Parent = cadre
local bord = Instance.new("UIStroke")
bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bord.Color, bord.Thickness, bord.LineJoinMode = Color3.fromHex("#f6b93b"), 3, Enum.LineJoinMode.Miter
bord.Parent = cadre

local tour = 0
return function(texte: string)
	tour += 1
	local moi = tour
	cadre.Text, cadre.Visible = texte, true
	cadre.Position = UDim2.fromScale(0.5, 0.77)
	TweenService:Create(cadre, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.74) }):Play()
	task.delay(2.4, function()
		if moi == tour then
			cadre.Visible = false
		end
	end)
end
