-- Prompts de interação no estilo do jogo (substituem o visual padrão do Roblox).
-- Visual: tecla física (capa osso sobre base escura) ao lado de uma plaqueta
-- grafite com rótulo curto. Só apresentação: o servidor cria os prompts e
-- valida cada ação disparada.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.VisualTheme)
local ArtStyle = require(script.Parent.ArtStyle)
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Sound = require(script.Parent.Sound)
local C = Theme.Color
-- Paleta "Companhia de Mineração Orion" (chaves novas do tema, com reserva).
local P = {
	Charcoal = C.Charcoal or Color3.fromHex("#1F2326"),
	Graphite = C.Graphite or Color3.fromHex("#2C3236"),
	Bone = C.Bone or Color3.fromHex("#E9E1CF"),
	Ink = C.Ink,
	Chalk = C.Chalk or Color3.fromHex("#F2EDE3"),
	Dust = C.Dust or Color3.fromHex("#A39E92"),
	Orange = C.Orange,
	Mustard = C.Gold,
	Moss = C.Moss or Color3.fromHex("#6BA34A"),
	Teal = C.Teal or Color3.fromHex("#2F7F86"),
	Brick = C.Brick or Color3.fromHex("#C2412D"),
	Plum = C.Plum,
	Shadow = C.Shadow or Color3.fromHex("#121416"),
}
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local MONO = Theme.Font.Mono or pickFont("RobotoMono", Enum.Font.Code)

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca com cantos pouco arredondados e contorno fino escuro.
local function plate(object, color, radius)
	object.BackgroundColor3 = color or P.Graphite
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, radius or 4)
	return edge(object, P.Shadow, 1)
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = parent
	return label
end
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Cor de cada terminal, pelo nome do prompt criado no servidor.
local accents = {
	SellMinerals = P.Mustard,
	OpenShop = P.Orange,
	OpenZones = P.Teal,
	OpenHangar = P.Teal,
	OpenRanking = P.Mustard,
	OpenPit = P.Plum,
}
local icons = {
	SellMinerals = "coin",
	OpenShop = "shop",
	OpenZones = "pin",
	OpenHangar = "rocket",
	OpenRanking = "trophy",
	OpenPit = "pit",
}

-- Terminais dos planetas (Workspace.Planets.<Id>): mesmos nomes de prompt, cor
-- misturada com a do planeta e selo do planeta ao lado do ícone.
local planetColors = {}
for _, planet in ipairs(Config.Planets) do
	planetColors[planet.Id] = Color3.fromHex(planet.Color)
end
local function planetOf(prompt)
	local planets = workspace:FindFirstChild("Planets")
	if not planets or not prompt:IsDescendantOf(planets) then return nil end
	local node = prompt
	while node and node.Parent ~= planets do node = node.Parent end
	return node and planetColors[node.Name] and node.Name or nil
end

-- Estilo personalizado só neste cliente; o servidor não depende dele.
local function adopt(object)
	if object:IsA("ProximityPrompt") then
		object.Style = Enum.ProximityPromptStyle.Custom
	end
end
for _, object in ipairs(workspace:GetDescendants()) do adopt(object) end
workspace.DescendantAdded:Connect(adopt)

local function keyText(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "Toque"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		local name = prompt.GamepadKeyCode.Name
		return (string.gsub(name, "^Button", ""))
	end
	local key = prompt.KeyboardKeyCode.Name
	return key
end

local active = {}

local function build(prompt, inputType)
	local accent = accents[prompt.Name] or P.Bone
	local planetId = planetOf(prompt)
	if planetId then
		accent = accent:Lerp(planetColors[planetId], 0.35)
	end
	local billboard = Instance.new("BillboardGui")
	billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	billboard.Name = prompt.Name
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(270, 84)
	billboard.ExtentsOffsetWorldSpace = Vector3.new(0, 1, 0)
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	billboard.Active = true
	billboard.Adornee = prompt.Parent
	billboard.Parent = playerGui -- nunca numa pasta: ao renascer, o Roblox apagaria os avisos

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = billboard
	local scale = Instance.new("UIScale")
	scale.Parent = root

	-- Plaqueta grafite com faixa na cor do terminal e rótulo curto.
	local card = Instance.new("Frame")
	card.Position = UDim2.fromOffset(40, 14)
	card.Size = UDim2.new(1, -44, 0, 56)
	plate(card, P.Graphite, 4)
	card.Parent = root
	local stripe = Instance.new("Frame")
	stripe.AnchorPoint = Vector2.new(1, 0)
	stripe.Position = UDim2.fromScale(1, 0)
	stripe.Size = UDim2.new(0, 6, 1, 0)
	stripe.BackgroundColor3 = accent
	stripe.BorderSizePixel = 0
	stripe.Parent = card
	local badge = Theme.badge(card, icons[prompt.Name] or "star", accent, 40)
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(1, -12, 0.5, 0)
	badge.ZIndex = 3
	if planetId then
		local seal = Theme.badge(card, ArtStyle.planetIcon(planetId), planetColors[planetId], 22)
		seal.AnchorPoint = Vector2.new(1, 0.5)
		seal.Position = UDim2.new(1, -46, 0, 2)
		seal.ZIndex = 4
	end
	local object = text(card, prompt.ObjectText, 12, P.Dust, Theme.Font.Body)
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.Position = UDim2.fromOffset(44, 6)
	object.Size = UDim2.new(1, -100, 0, 14)
	Theme.fitText(object, 12, 7)
	local action = text(card, prompt.ActionText, 20, P.Chalk)
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.Position = UDim2.fromOffset(44, 21)
	action.Size = UDim2.new(1, -100, 0, 28)
	Theme.fitText(action, 20, 10)

	-- Tecla 3D com preenchimento de "segurar".
	local key = Instance.new("TextButton")
	key.Name = "Key"
	key.Text = ""
	key.AutoButtonColor = false
	key.Size = UDim2.fromOffset(72, 72)
	key.Position = UDim2.fromOffset(0, 6)
	key.BackgroundTransparency = 1
	key.Parent = root
	-- Tecla física: base escura que aparece 5 px abaixo da capa osso.
	local base = Instance.new("Frame")
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = P.Shadow
	base.BorderSizePixel = 0
	Theme.round(base, 6)
	base.Parent = key
	local face = Instance.new("Frame")
	face.Size = UDim2.new(1, 0, 1, -5)
	face.BackgroundColor3 = P.Bone
	face.BorderSizePixel = 0
	face.ClipsDescendants = true
	Theme.round(face, 6)
	edge(face, P.Shadow, 2)
	face.Parent = key
	local hold = Instance.new("Frame")
	hold.AnchorPoint = Vector2.new(0, 1)
	hold.Position = UDim2.fromScale(0, 1)
	hold.Size = UDim2.fromScale(1, 0)
	hold.BackgroundColor3 = accent
	hold.BorderSizePixel = 0
	hold.Parent = face
	local letter = text(face, keyText(prompt, inputType), 30, P.Ink, MONO)
	letter.Size = UDim2.fromScale(1, 1)
	letter.ZIndex = 2
	Theme.fitText(letter, 30, 10)

	-- Toque: a tecla funciona como botão (inclusive para segurar).
	-- A capa afunda até a base enquanto a tecla está pressionada.
	key.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 4)
		prompt:InputHoldBegin()
	end)
	key.MouseButton1Up:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
		prompt:InputHoldEnd()
	end)
	key.MouseLeave:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
		prompt:InputHoldEnd()
	end)

	if not Theme.reducedMotion(root) then
		scale.Scale = 0.85
		TweenService:Create(scale, Theme.Motion.Enter, { Scale = 1 }):Play()
	end
	return { gui = billboard, hold = hold, face = face, scale = scale }
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	-- OVNIs e Máquina de Fusão têm painel próprio (EggStands.client e FusionStand.client)
	if prompt.Name:match("^OpenPets") or prompt.Name == "FusePets" then return end
	if active[prompt] then active[prompt].gui:Destroy() end
	active[prompt] = build(prompt, inputType)
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	local entry = active[prompt]
	if not entry then return end
	active[prompt] = nil
	if Theme.reducedMotion(entry.gui) then
		entry.gui:Destroy()
		return
	end
	local tween = TweenService:Create(entry.scale, Theme.Motion.Exit, { Scale = 0 })
	tween.Completed:Once(function() entry.gui:Destroy() end)
	tween:Play()
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	local entry = active[prompt]
	if not entry then return end
	entry.hold.Size = UDim2.fromScale(1, 0)
	TweenService:Create(entry.hold, TweenInfo.new(math.max(prompt.HoldDuration, 0.05), Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(1, 1),
	}):Play()
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	local entry = active[prompt]
	if entry then
		TweenService:Create(entry.hold, Theme.Motion.Interaction, { Size = UDim2.fromScale(1, 0) }):Play()
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local entry = active[prompt]
	if entry then
		Sound.play("click", 1.2)
		Theme.pop(entry.face, 0.06)
	end
end)

-- Limpa cartões de prompts que saíram do jogo (por exemplo, por streaming).
UserInputService.LastInputTypeChanged:Connect(function()
	for prompt, entry in pairs(active) do
		if not prompt.Parent then
			entry.gui:Destroy()
			active[prompt] = nil
		end
	end
end)
