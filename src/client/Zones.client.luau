-- Barreiras das áreas: para quem já liberou a área, as paredes ficam atravessáveis
-- e invisíveis só neste cliente. Isso é apresentação: o servidor valida a mineração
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

local function setBarrier(part, open)
	part.CanCollide = not open
	part.Transparency = open and 1 or 0.35 -- alteração local, não replica
	for _, sign in ipairs(part:GetChildren()) do
		if sign:IsA("SurfaceGui") then sign.Enabled = not open end
	end
end

-- Feedback de desbloqueio: as paredes brilham e se dissolvem, com faíscas no
-- terminal. Curto (≈1 s) e reduzido com "Gráficos leves"/"Reduzir movimento".
local function celebrate(model)
	local lite = playerGui:GetAttribute("GalaxyLowGraphics") == true
		or playerGui:GetAttribute("GalaxyReduceMotion") == true
	Sound.play("reward", 0.8)
	task.delay(0.15, Sound.play, "reward", 1.2)
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part.Name:match("^Barrier") then
			part.CanCollide = false
			for _, sign in ipairs(part:GetChildren()) do
				if sign:IsA("SurfaceGui") then sign.Enabled = false end
			end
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
		burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		burst.Color = ColorSequence.new(terminal.Color, Color3.new(1, 1, 1))
		burst.LightEmission = 0.8
		burst.Size = NumberSequence.new(0.6, 0)
		burst.Speed = NumberRange.new(10, 18)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Lifetime = NumberRange.new(0.6, 1.1)
		burst.Enabled = false
		burst.Parent = terminal
		burst:Emit(36)
		Debris:AddItem(burst, 2)
	end
end

local function refresh()
	if not barriers then return end
	local unlocked = unlockedSet()
	for _, model in ipairs(barriers:GetChildren()) do
		if noWalls[model.Name] then continue end
		local open = unlocked[model.Name] == true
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
