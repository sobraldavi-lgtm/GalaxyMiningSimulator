-- Barreiras das áreas: para quem já liberou a área, as paredes ficam atravessáveis
-- e invisíveis só neste cliente. Isso é apresentação: o servidor valida a mineração
-- e a posição (Zones.server.luau), então alterar este script não libera nada.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local world = workspace:WaitForChild("TerraNova")
local barriers = world:WaitForChild("ZoneBarriers", 30)

local function unlockedSet()
	local set = {}
	for id in string.gmatch(tostring(player:GetAttribute("UnlockedZones") or ""), "[^,]+") do
		set[id] = true
	end
	return set
end

local function refresh()
	if not barriers then return end
	local unlocked = unlockedSet()
	for _, model in ipairs(barriers:GetChildren()) do
		local open = unlocked[model.Name] == true
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") and part.Name:match("^Barrier") then
				part.CanCollide = not open
				part.Transparency = open and 1 or 0.35 -- alteração local, não replica
				for _, sign in ipairs(part:GetChildren()) do
					if sign:IsA("SurfaceGui") then sign.Enabled = not open end
				end
			end
		end
		local terminal = model:FindFirstChild("AccessTerminal")
		local prompt = terminal and terminal:FindFirstChild("OpenZones")
		if prompt then prompt.ActionText = open and "Ver áreas" or "Ver requisitos" end
	end
end

player:GetAttributeChangedSignal("UnlockedZones"):Connect(refresh)
if barriers then
	barriers.DescendantAdded:Connect(function() task.defer(refresh) end)
end
refresh()

-- O terminal só abre o menu Áreas; o desbloqueio é confirmado lá e validado no servidor.
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "OpenZones" then
		playerGui:SetAttribute("GalaxyMenuRequest", "Áreas#" .. os.clock())
	end
end)
