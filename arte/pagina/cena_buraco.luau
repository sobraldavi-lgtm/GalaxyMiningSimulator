-- Cena do Buraco para a página do jogo: o porteiro do andar 300 e um jogador equipado.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Config = require(RS.Shared.MiningConfig)
local PitDaily = require(RS.Shared.PitDaily)
local settings = Config.Pit
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local PitRun = require(SSS:FindFirstChild("PitRun", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
local entrance = workspace.TerraNova.Pit
local state
require(player.PlayerScripts:FindFirstChild("ClientState", true)).Subscribe(function(s) state = s end)
local messages, history, last = {}, {}, nil
RS.PitRequest.OnClientEvent:Connect(function(message)
	messages[message.Kind] = message
	table.insert(history, message.Kind)
end)
RS.MiningRequest.OnClientEvent:Connect(function(result) last = result end)
local function shown(object)
	while object and object ~= gui do
		if object:IsA("GuiObject") and not object.Visible then return false end
		object = object.Parent
	end
	return true
end
local function find(name)
	for _, button in ipairs(gui:GetDescendants()) do
		if button.Name == name and button:IsA("GuiButton") and shown(button) then return button end
	end
	return nil
end
local function press(name)
	local button = find(name) or error("botão ausente: " .. name)
	Sim.fire(button.Activated, nil, 1)
end
local function key(code)
	Sim.fire(game:GetService("UserInputService").InputBegan, { KeyCode = Enum.KeyCode[code], UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.new() }, false)
	Sim.run(1.2)
end
local function closeAll() key("ButtonB") end
local function toEntrance(who) (who or player).Character:PivotTo(CFrame.new(entrance.Return.Position + Vector3.new(0, 3.2, 0))) end
local function ask(who, ...) Sim.run(0.3) Sim.fireServer(RS.PitRequest, who, ...) Sim.run(0.2) end
local function shot(name, back, up)
	if back then Sim.followCamera(back, up) end
	Sim.run(0.1)
	Sim.shot(name)
end
local function text(value)
	for _, label in ipairs(gui:GetDescendants()) do
		if label:IsA("TextLabel") and string.find(label.Text, value, 1, true) and shown(label) then return label end
	end
	return nil
end
local function rocksOf(who)
	local list, root = {}, who.Character.HumanoidRootPart
	for _, piece in ipairs(workspace.PitShafts:GetDescendants()) do
		if piece:GetAttribute("PitRock") and (piece.Position - root.Position).Magnitude < 40 then table.insert(list, piece) end
	end
	return list
end
local function drawn()
	local count = 0
	for _, model in ipairs(workspace.GalaxyPit:GetChildren()) do if model.Name == "Pedra" then count += 1 end end
	return count
end
local function hit(who, piece)
	Sim.fireServer(RS.MiningRequest, who, "HitOnly", piece)
	Sim.run(0.21)
end
local function best(who)
	local target
	for _, piece in ipairs(rocksOf(who)) do if not target or piece:GetAttribute("Hot") then target = piece end end
	return target
end
local function dig(who, until_, seconds)
	local limit = Sim.now + seconds
	while Sim.now < limit and not until_() do
		local target = best(who)
		if target then hit(who, target) else Sim.run(0.1) end
	end
	assert(until_(), "não chegou lá em " .. seconds .. " s: andar " .. tostring(who:GetAttribute("PitDepth")))
end
-- Desce direto para um andar do fundo, como quem já tem recorde `best`.
local nextFloor, wanted = PitRun.NextFloor, nil
PitRun.NextFloor = function(self, now, amount)
	if wanted and not self.dice then
		self.Depth, wanted = wanted - 1, nil
		return nextFloor(self, now, 1)
	end
	return nextFloor(self, now, amount)
end
local function dive(depth, record)
	closeAll()
	inventory.pitBest = record or depth - 1
	Inventory.Publish(player)
	messages, history, wanted = {}, {}, depth
	toEntrance()
	ask(player, "Enter")
	Sim.run(1.3)
	assert(player:GetAttribute("PitDepth") == depth, "começa no andar " .. depth)
end
local function surface()
	ask(player, "Leave")
	Sim.run(1.2)
	closeAll()
end
inventory.zones.East = true
inventory.missionIndex = #Config.Missions
local strong = 1e30


inventory.power = 1
local camera = workspace.CurrentCamera
local function photo(name, eye, look, fov)
	for _, g in ipairs(gui:GetChildren()) do if g:IsA("LayerCollector") then g.Enabled = false end end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = fov
	camera.CFrame = CFrame.lookAt(eye, look)
	Sim.viewport = Vector2.new(1920, 1080)
	Sim.run(0.15)
	camera.CFrame = CFrame.lookAt(eye, look)
	camera.FieldOfView = fov
	for _, g in ipairs(gui:GetChildren()) do if g:IsA("LayerCollector") then g.Enabled = false end end
	Sim.shot(name)
end
dive(300)
player:SetAttribute("Hat", "Cone")
player:SetAttribute("EquippedBackpack", "Backpack3")
Sim.run(1.2)
local root = player.Character.HumanoidRootPart.Position
for _, face in ipairs(player.Character:GetDescendants()) do if face:IsA("Decal") then face:Destroy() end end
for _, item in ipairs(player.Character:GetDescendants()) do if item:IsA("BasePart") then item.Reflectance = 0.0022 end end
for _, model in ipairs(workspace.GalaxyPit:GetChildren()) do
	if model.Name == "Pedra" then for _, item in ipairs(model:GetDescendants()) do if item:IsA("BasePart") then item.Reflectance = 0.0011 end end end
end
photo("buraco", root + Vector3.new(-6.6, 0.4, 8.4), root + Vector3.new(1.3, 5, -8), 60)

-- Em pé, para os vídeos.
photo("buraco_video", root + Vector3.new(-5.4, 0.2, 10.5), root + Vector3.new(0.2, 3.6, -8), 66)
-- A queda: o gato de capacete no elevador, com a parede de cada trecho.
local scripts = player.PlayerScripts
local PetModels = require(scripts:FindFirstChild("PetModels", true))
local GuardianModels = require(scripts:FindFirstChild("GuardianModels", true))
local HatModels = require(scripts:FindFirstChild("HatModels", true))
local cat
for _, pet in ipairs(Config.Pets) do if pet.Id == "Lumini" then cat = pet end end
for _, depth in ipairs({ 1, 30, 55, 105, 130, 155, 180, 230, 255 }) do
	surface()
	dive(depth)
	Sim.run(1.4)
	local at = player.Character.HumanoidRootPart.Position - Vector3.new(0, 3, 0)
	for _, item in ipairs(player.Character:GetDescendants()) do if item:IsA("BasePart") then item.Transparency = 1 end end
	for _, model in ipairs(workspace.GalaxyPit:GetChildren()) do if model.Name ~= "Poco" then model:Destroy() end end
	for _, name in ipairs({ "GalaxyPets", "GalaxyHats", "GalaxyGear", "GalaxyBackpacks" }) do local old = workspace:FindFirstChild(name) if old then old:ClearAllChildren() end end
	local model, k = PetModels.build(cat, 0)
	local giant = GuardianModels.enlarge(model, k, 1)
	local scale = 4.6 / giant.height
	model:Destroy()
	model, k = PetModels.build(cat, 0)
	giant = GuardianModels.enlarge(model, k, scale)
	local ground = CFrame.lookAt(at, at + Vector3.new(0, 0, 1))
	local top = 0
	for _, item in ipairs(giant.items) do
		item.part.CFrame = ground * item.rest
		item.part.Reflectance = 0.0011
		if item.part.Name ~= "Orelha" then top = math.max(top, item.part.Position.Y) end
	end
	local hat = HatModels.build("Cone")
	for _, part in ipairs(hat:GetChildren()) do
		part.Size *= 1.5
		part.CFrame = ground * CFrame.new(0, 4.05, -0.5) * (part.CFrame.Rotation + part.CFrame.Position * 1.5)
		part.Reflectance = 0.0011
		part.Anchored = true
	end
	hat.Parent, model.Parent = workspace, workspace
	photo("queda_" .. depth, at + Vector3.new(0, 7.5, 12.5), at + Vector3.new(0, 4.2, -4), 66)
	hat:Destroy()
	model:Destroy()
end
