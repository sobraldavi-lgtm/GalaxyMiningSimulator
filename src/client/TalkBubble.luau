-- Balão de fala dos bichos gigantes (estátuas e guardiões). Só apresentação.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local TalkBubble = {}
TalkBubble.__index = TalkBubble
local PAPER, INK = Color3.fromHex("#FFFDF8"), Color3.fromHex("#1B1A20")

function TalkBubble.new(name: string, distance: number)
	local bubble = Instance.new("BillboardGui")
	bubble.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bubble.Name = name
	bubble.Size = UDim2.fromOffset(250, 74)
	bubble.LightInfluence = 0
	bubble.MaxDistance = distance
	bubble.AlwaysOnTop = true
	bubble.ResetOnSpawn = false
	bubble.Enabled = false
	bubble.Parent = playerGui
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -12)
	card.Size = UDim2.new(1, -10, 1, -18)
	card.BackgroundColor3 = PAPER
	Theme.round(card, 12)
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 3
	edge.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, 1)
	tail.Size = UDim2.fromOffset(14, 14)
	tail.Rotation = 45
	tail.BorderSizePixel = 0
	tail.BackgroundColor3 = INK
	tail.ZIndex = 0
	tail.Parent = card
	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(10, 5)
	line.Size = UDim2.new(1, -20, 1, -10)
	line.Font = Theme.Font.Label
	line.TextColor3 = INK
	line.TextSize = 17
	line.TextWrapped = true
	line.ZIndex = 2
	line.Parent = card
	card.Parent = bubble
	return setmetatable({ gui = bubble, line = line, scale = scale }, TalkBubble)
end

function TalkBubble:Say(adornee: Instance, text: string)
	self.gui.Adornee = adornee
	self.line.Text = text
	self.gui.Enabled = true
	if playerGui:GetAttribute("GalaxyReduceMotion") then
		self.scale.Scale = 1
		return
	end
	self.scale.Scale = 0.4
	TweenService:Create(self.scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function TalkBubble:Hush()
	self.gui.Enabled = false
end

return TalkBubble
