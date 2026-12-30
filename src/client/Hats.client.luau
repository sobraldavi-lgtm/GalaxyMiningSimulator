-- Chapéus à vista de todos. Só visual: o servidor confere quem ganhou o quê e publica o
-- atributo Hat de cada jogador; aqui o modelo é preso na cabeça do personagem.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HatModels = require(script.Parent:WaitForChild("HatModels"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local folder = Instance.new("Folder")
folder.Name = "GalaxyHats"
folder.Parent = workspace
local worn = {} -- [Player] = { model, spin = { { weld, rest } } }

local function clear(player)
	if worn[player] then worn[player].model:Destroy() end
	worn[player] = nil
end

local function wear(player)
	clear(player)
	local id = player:GetAttribute("Hat")
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not id or not head then return end
	local model, spinning = HatModels.build(id)
	if not model then return end
	model.Name = player.Name .. "_Chapeu"
	local scale = math.clamp(head.Size.Y / 1.2, 0.7, 1.7)
	local top = CFrame.new(0, head.Size.Y / 2 - 0.04, 0)
	local entry = { model = model, spin = {} }
	for _, part in ipairs(model:GetChildren()) do
		local offset = top * (part.CFrame.Rotation + part.CFrame.Position * scale)
		part.Size *= scale
		part.Anchored = false
		part.Massless = true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = head, part, offset
		weld.Parent = part
		part.CFrame = head.CFrame * offset
		if spinning and table.find(spinning, part) then table.insert(entry.spin, { weld = weld, rest = offset }) end
	end
	model.Parent = folder
	worn[player] = entry
end

local function track(player)
	local function onCharacter(character)
		if character:WaitForChild("Head", 5) then wear(player) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	player:GetAttributeChangedSignal("Hat"):Connect(function() wear(player) end)
	if player.Character then task.spawn(onCharacter, player.Character) end
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)

-- A hélice roda; parada com "Reduzir movimento".
RunService.Heartbeat:Connect(function()
	if playerGui:GetAttribute("GalaxyReduceMotion") then return end
	local turn = CFrame.Angles(0, os.clock() * 9 % (math.pi * 2), 0)
	for _, entry in pairs(worn) do
		for _, item in ipairs(entry.spin) do item.weld.C0 = turn * item.rest end
	end
end)
