-- Cachecol da Vó: quem chegou ao fundo do Buraco usa um, à vista de todos. Só visual:
-- o servidor publica o atributo Scarf de cada jogador e aplica o bônus.
local Players = game:GetService("Players")
local folder = Instance.new("Folder")
folder.Name = "GalaxyScarves"
folder.Parent = workspace
local RED, CREAM = Color3.fromHex("#C2412D"), Color3.fromHex("#F4E6C8")
local worn = {} -- [Player] = Model

local function clear(player)
	if worn[player] then worn[player]:Destroy() end
	worn[player] = nil
end

local function wear(player)
	clear(player)
	local character = player.Character
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not torso or not player:GetAttribute("Scarf") then return end
	local model = Instance.new("Model")
	model.Name = player.Name .. "_Cachecol"
	local width, depth, top = torso.Size.X / 2, torso.Size.Z / 2, torso.Size.Y / 2
	local function knit(size, offset, color)
		local part = Instance.new("Part")
		part.Name = "Trico"
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.Fabric
		part.Massless = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = torso, part, offset
		weld.Parent = part
		part.CFrame = torso.CFrame * offset
		part.Parent = model
	end
	-- Volta no pescoço, em gomos listrados, e uma ponta comprida na frente.
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		local at = Vector3.new(math.sin(angle) * width * 0.72, top + 0.08, math.cos(angle) * depth * 1.08)
		knit(Vector3.new(0.62, 0.44, 0.34), CFrame.new(at) * CFrame.Angles(0, angle, 0), index % 2 == 0 and CREAM or RED)
	end
	for row = 0, 4 do
		knit(Vector3.new(0.52, 0.3, 0.16), CFrame.new(width * 0.42, top - 0.25 - row * 0.3, -depth - 0.12) * CFrame.Angles(0.06, 0, -0.08), row % 2 == 0 and RED or CREAM)
	end
	model.Parent = folder
	worn[player] = model
end

local function track(player)
	local function onCharacter(character)
		if character:WaitForChild("UpperTorso", 5) or character:FindFirstChild("Torso") then wear(player) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	player:GetAttributeChangedSignal("Scarf"):Connect(function() wear(player) end)
	if player.Character then task.spawn(onCharacter, player.Character) end
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)
