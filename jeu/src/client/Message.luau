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
return function(texte: string, duree: number?)
	tour += 1
	local moi = tour
	-- sur un petit écran, le texte rétrécit pour tenir, et laisse la place aux pouces
	local l = gui.AbsoluteSize.X
	local y = if l < 1000 then 0.6 else 0.74
	local long = 1
	for ligne in string.gmatch(texte, "[^\n]+") do
		long = math.max(long, utf8.len(ligne) or 1)
	end
	cadre.TextSize = math.clamp(math.floor((l - 60) / long), 9, 18)
	cadre.Text, cadre.Visible = texte, true
	cadre.Position = UDim2.fromScale(0.5, y + 0.03)
	TweenService:Create(cadre, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, y) }):Play()
	task.delay(duree or 2.4, function()
		if moi == tour then
			cadre.Visible = false
		end
	end)
end
