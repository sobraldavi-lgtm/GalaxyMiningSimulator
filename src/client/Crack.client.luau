-- Rachadura: mostra em qual depósito do trio o golpe vale mais (Config.Crack).
-- O servidor sorteia o lugar e avisa a cada golpe (MiningRequest, campo Crack); aqui
-- ficam o risco aceso na pedra, a placa e a faísca que pula para o próximo lugar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Theme.Color
local HOT = Color3.fromHex(Config.Crack.Color)
local FORGET = 60 -- studs: longe disso a marca some até o próximo golpe

-- O alvo automático do toque e o guia de missão leem daqui. Os sinais entre scripts ficam no
-- jogador, e não na PlayerGui: ao renascer, o Roblox apaga dela tudo que não é tela.
local pointer = Instance.new("ObjectValue")
pointer.Name = "GalaxyCrack"
pointer.Parent = player
local folder = Instance.new("Folder")
folder.Name = "GalaxyCrackArt"
folder.Parent = workspace

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end

local function piece(frame, size, color, transparency, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency or 0
	part.Size = size
	part.CFrame = frame
	part.Parent = folder
	return part
end

local sign = Instance.new("BillboardGui")
sign.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sign.Name = "GalaxyCrackSign"
sign.Size = UDim2.fromOffset(112, 32)
sign.StudsOffset = Vector3.new(0, 7.4, 0)
sign.AlwaysOnTop = true
sign.LightInfluence = 0
sign.MaxDistance = 45
sign.ResetOnSpawn = false
sign.Enabled = false
sign.Parent = playerGui
do
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -16, 1, -8)
	card.Position = UDim2.fromOffset(14, 4)
	card.BackgroundColor3 = HOT
	card.BorderSizePixel = 0
	Theme.round(card, 5)
	Theme.stroke(card, C.Ink, 2)
	card.Parent = sign
	local icon = Theme.badge(card, "crack", HOT, 30)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, -14, 0.5, 0)
	local label = Theme.label(card, "Dano " .. string.format("%.1f", Config.Crack.Factor):gsub("%.", ",") .. "x", 14, C.Ink)
	label.Font = Theme.Font.Label
	label.Position = UDim2.fromOffset(18, 0)
	label.Size = UDim2.new(1, -22, 1, 0)
	Theme.fitText(label, 14, 9)
end

local glow -- anel no chão, que respira
local embers = {} -- fagulhas que sobem da pedra
local EMBERS = 7
-- Riscos acesos em zigue-zague na própria rocha: nascem no pé do minério, chegam à
-- beirada e descem pelos quatro lados, dois em cada um.
local function paint(base)
	folder:ClearAllChildren()
	table.clear(embers)
	local half = base.Size / 2
	local radius = math.max(half.X, half.Z)
	glow = piece(base.CFrame * CFrame.new(0, 0.12 - half.Y, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(0.16, radius * 2 + 6, radius * 2 + 6), HOT, 0.55, Enum.PartType.Cylinder)
	local rng = Random.new(math.floor(math.abs(base.Position.X * 7 + base.Position.Z * 13)))
	local function line(from, to, width, color)
		local a, b = base.CFrame:PointToWorldSpace(from), base.CFrame:PointToWorldSpace(to)
		piece(CFrame.lookAt((a + b) / 2, b), Vector3.new(width, width, (b - a).Magnitude + width * 0.5), color)
	end
	for index, face in ipairs({ Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }) do
		local side = Vector3.new(-face.Z, 0, face.X)
		local reach = index <= 2 and half.X or half.Z
		for _, way in ipairs({ -1, 1 }) do
			local function jag(amount) return side * (way * rng:NextNumber(0.7, 1.3) + amount) end
			local points = {
				face * (reach * 0.42) + jag(0) * 0.5 + Vector3.new(0, half.Y + 0.06, 0),
				face * (reach * 0.72) + jag(0.45) + Vector3.new(0, half.Y + 0.06, 0),
				face * (reach + 0.08) + jag(-0.3) + Vector3.new(0, half.Y + 0.06, 0),
				face * (reach + 0.1) + jag(0.5) + Vector3.new(0, half.Y * 0.35, 0),
				face * (reach + 0.1) + jag(-0.5) - Vector3.new(0, half.Y * 0.35, 0),
				face * (reach + 0.1) + jag(0.3) - Vector3.new(0, half.Y * 0.95, 0),
			}
			for step = 1, #points - 1 do
				line(points[step], points[step + 1], 0.42 - step * 0.05, step <= 2 and C.Gold or HOT)
			end
		end
	end
	local top = base.Position + Vector3.new(0, half.Y, 0)
	for index = 1, EMBERS do
		embers[index] = { part = piece(CFrame.new(top), Vector3.new(0.5, 0.5, 0.5), index % 2 == 0 and C.Gold or HOT),
			turn = index / EMBERS * math.pi * 2, radius = radius * rng:NextNumber(0.75, 1.1), shift = rng:NextNumber(), floor = top }
	end
	sign.Adornee = base
	sign.Enabled = true
end

local function forget()
	pointer.Value = nil
	folder:ClearAllChildren()
	table.clear(embers)
	glow = nil
	sign.Enabled = false
end

-- Faísca do lugar antigo ao novo: o olho acompanha para onde a rachadura foi.
local function jump(from, to)
	if reduced() then return end
	local spark = piece(CFrame.new(from), Vector3.new(1, 1, 1), C.Gold, 0, Enum.PartType.Ball)
	spark.Parent = workspace
	local middle = (from + to) / 2 + Vector3.new(0, 7, 0)
	local up = TweenService:Create(spark, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = middle })
	local down = TweenService:Create(spark, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = to })
	up.Completed:Once(function() down:Play() end)
	down.Completed:Once(function() spark:Destroy() end)
	up:Play()
end

local struck, struckAt -- último depósito golpeado: quem já está nele não precisa da placa
ReplicatedStorage:WaitForChild("MiningRequest").OnClientEvent:Connect(function(result)
	if result.Target then struck, struckAt = result.Target, os.clock() end
	local base = result.Crack
	if base == nil or base == pointer.Value then return end
	local old = pointer.Value
	pointer.Value = base
	if old and old.Parent == base.Parent then
		jump(old.Position + Vector3.new(0, 3, 0), base.Position + Vector3.new(0, 2, 0))
		Sound.play("open", 1.9)
	end
	paint(base)
end)

local wait = 0
RunService.Heartbeat:Connect(function(dt)
	wait += dt
	if wait < 0.05 then return end
	wait = 0
	local base = pointer.Value
	if not base then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not base:IsDescendantOf(workspace) or not root or (root.Position - base.Position).Magnitude > FORGET then
		forget()
		return
	end
	sign.Enabled = not playerGui:GetAttribute("GalaxyMenuOpen") and not (struck == base and os.clock() - struckAt < 1.5)
	local still = reduced()
	local clock = os.clock()
	if glow and not still then glow.Transparency = 0.55 + math.sin(clock * 5) * 0.2 end
	for _, ember in ipairs(embers) do
		local rise = still and ember.shift or (clock * 0.55 + ember.shift) % 1
		local turn = ember.turn + rise * 0.9
		ember.part.CFrame = CFrame.new(ember.floor + Vector3.new(math.cos(turn) * ember.radius, rise * 5.5, math.sin(turn) * ember.radius))
			* CFrame.Angles(clock * 3, turn, 0)
		ember.part.Transparency = math.max(0, rise * 1.6 - 0.6)
	end
end)
