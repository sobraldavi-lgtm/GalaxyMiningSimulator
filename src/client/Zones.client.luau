-- Barreiras das áreas: para quem já liberou a área, as paredes ficam atravessáveis
-- e a cerca some só neste cliente. Isso é apresentação: o servidor valida a mineração
-- e a posição (Zones.server.luau), então alterar este script não libera nada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Sound = require(script.Parent:WaitForChild("Sound"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

-- Áreas sem paredes (planetas, NoWalls): não há barreiras para elas neste script.
local noWalls = {}
for _, zone in ipairs(Config.Zones) do
	if zone.NoWalls then noWalls[zone.Id] = true end
end

local world = workspace:WaitForChild("TerraNova")
local barriers = world:WaitForChild("ZoneBarriers", 30)

local function unlockedSet()
	local set = {}
	for id in string.gmatch(tostring(player:GetAttribute("UnlockedZones") or ""), "[^,]+") do
		set[id] = true
	end
	return set
end

local known = nil -- áreas já liberadas na última atualização (nil = primeira leitura)

-- Cerca de obra ao redor da área bloqueada: mourões, cabos, cancela listrada e uma
-- placa por lado com o nome e os requisitos. Some quando a área é liberada.
local fences = {}
local fenceFolder = Instance.new("Folder")
fenceFolder.Name = "GalaxyFences"
fenceFolder.Parent = workspace

local ORANGE, BONE = Color3.fromHex("#E8641A"), Color3.fromHex("#E2D8C3")
local GRAPHITE, INK = Color3.fromHex("#2C3236"), Color3.fromHex("#1A1C1E")
local function thousands(value)
	local text = tostring(math.floor(value))
	while true do
		local replaced, count = text:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
		text = replaced
		if count == 0 then return text end
	end
end

local function buildFence(zone)
	local folder = Instance.new("Folder")
	folder.Name = zone.Id
	local function add(cframe, size, color, material, shape)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Material = material or Enum.Material.Metal
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = folder
		return part
	end
	local function board(part, face)
		local surface = Instance.new("SurfaceGui")
		surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		surface.Face = face
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 40
		surface.MaxDistance = 220
		surface.Parent = part
		local function line(text, y, height, color, background)
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromScale(0, y)
			label.Size = UDim2.fromScale(1, height)
			label.BackgroundColor3 = background or BONE
			label.BorderSizePixel = 0
			label.Font = Enum.Font.Oswald
			label.Text = text
			label.TextColor3 = color
			label.TextScaled = true
			label.Parent = surface
		end
		line("ÁREA RESTRITA", 0, 0.26, INK, ORANGE)
		line(zone.Name, 0.28, 0.4, INK)
		line("Nível " .. zone.Level .. "  |  " .. thousands(zone.Price) .. " Cr", 0.7, 0.26, INK)
	end
	local center = CFrame.new(zone.Center[1], 0.5, zone.Center[2])
	for side = 0, 3 do
		local long = side % 2 == 0
		local length = long and zone.Size[1] or zone.Size[2]
		local depth = (long and zone.Size[2] or zone.Size[1]) / 2
		-- Eixos do lado: X corre ao longo da cerca e -Z aponta para fora.
		local edge = center * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, -depth)
		local spans = math.max(2, math.floor(length / 7 + 0.5))
		for index = 0, spans - 1 do -- o último mourão é o primeiro do próximo lado
			local x = -length / 2 + index * length / spans
			add(edge * CFrame.new(x, 2.6, 0), Vector3.new(0.5, 5.2, 0.5), index == 0 and ORANGE or GRAPHITE)
			add(edge * CFrame.new(x, 5.3, 0), Vector3.new(0.7, 0.3, 0.7), index == 0 and GRAPHITE or ORANGE)
			if index % 2 == 0 then
				-- Régua listrada entre dois mourões, um vão sim e outro não.
				for stripe = 0, 5 do
					local width = length / spans / 6
					add(edge * CFrame.new(x + (stripe + 0.5) * width, 3.9, 0), Vector3.new(width, 0.55, 0.2),
						stripe % 2 == 0 and ORANGE or BONE, Enum.Material.SmoothPlastic)
				end
			end
		end
		for _, y in ipairs({ 1.2, 2.5, 5 }) do
			add(edge * CFrame.new(0, y, 0), Vector3.new(length, 0.12, 0.12), Color3.fromHex("#6B7176"))
		end
		for foot = -1, 1, 2 do
			add(edge * CFrame.new(foot * 3.4, 2.65, -0.5), Vector3.new(0.4, 5.3, 0.4), GRAPHITE)
		end
		local plate = add(edge * CFrame.new(0, 7.6, -0.5), Vector3.new(9.4, 4.6, 0.3), BONE)
		board(plate, Enum.NormalId.Front)
		board(plate, Enum.NormalId.Back)
	end
	folder.Parent = fenceFolder
	return folder
end
for _, zone in ipairs(Config.Zones) do
	if zone.Center and not zone.NoWalls then fences[zone.Id] = buildFence(zone) end
end

local function setBarrier(part, open)
	part.CanCollide = not open -- alteração local, não replica
	part.Transparency = 1
end

-- Feedback de desbloqueio: as paredes ficam opacas por um instante e somem, com
-- poeira de obra no terminal (sem faíscas brilhantes). Curto (cerca de 1 s) e
-- reduzido com "Gráficos leves"/"Reduzir movimento".
local function celebrate(model)
	local lite = playerGui:GetAttribute("GalaxyLowGraphics") == true
		or playerGui:GetAttribute("GalaxyReduceMotion") == true
	Sound.play("victory", 0.9)
	task.delay(0.15, Sound.play, "reward", 1.2)
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part.Name:match("^Barrier") then
			part.CanCollide = false
			if lite then
				part.Transparency = 1
			else
				part.Transparency = 0.1
				TweenService:Create(part, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Transparency = 1 }):Play()
			end
		end
	end
	local terminal = model:FindFirstChild("AccessTerminal")
	if terminal and not lite then
		local burst = Instance.new("ParticleEmitter")
		burst.Texture = "rbxasset://textures/particles/smoke_main.dds"
		burst.Color = ColorSequence.new(Color3.fromHex("#A39E92"), Color3.fromHex("#E9E1CF"))
		burst.LightEmission = 0
		burst.Transparency = NumberSequence.new(0.35, 1)
		burst.Size = NumberSequence.new(0.8, 2.2)
		burst.Speed = NumberRange.new(4, 9)
		burst.SpreadAngle = Vector2.new(70, 70)
		burst.Lifetime = NumberRange.new(0.6, 1.1)
		burst.Enabled = false
		burst.Parent = terminal
		burst:Emit(16)
		Debris:AddItem(burst, 2)
	end
end

local function refresh()
	if not barriers then return end
	local unlocked = unlockedSet()
	for _, model in ipairs(barriers:GetChildren()) do
		if noWalls[model.Name] then continue end
		local open = unlocked[model.Name] == true
		if fences[model.Name] then fences[model.Name].Parent = not open and fenceFolder or nil end
		local justOpened = open and known ~= nil and not known[model.Name]
		if justOpened then
			celebrate(model)
		else
			for _, part in ipairs(model:GetChildren()) do
				if part:IsA("BasePart") and part.Name:match("^Barrier") then
					setBarrier(part, open)
				end
			end
		end
		local terminal = model:FindFirstChild("AccessTerminal")
		local prompt = terminal and terminal:FindFirstChild("OpenZones")
		if prompt then prompt.ActionText = open and "Ver áreas" or "Ver requisitos" end
	end
	-- Antes do perfil carregar o atributo não existe: a primeira lista recebida
	-- é o estado salvo (sem comemoração); só mudanças depois disso comemoram.
	if player:GetAttribute("UnlockedZones") ~= nil then
		known = unlocked
	end
end

-- Várias peças chegam juntas ao replicar: agrupa em uma única atualização.
local pending = false
local function scheduleRefresh()
	if pending then return end
	pending = true
	task.delay(0.2, function()
		pending = false
		refresh()
	end)
end

player:GetAttributeChangedSignal("UnlockedZones"):Connect(refresh)
if barriers then
	barriers.DescendantAdded:Connect(scheduleRefresh)
end
refresh()

-- O terminal só abre o menu Áreas; o desbloqueio é confirmado lá e validado no servidor.
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "OpenZones" then
		playerGui:SetAttribute("GalaxyMenuRequest", "Áreas#" .. os.clock())
	end
end)
