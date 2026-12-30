-- Trecho final do Buraco e pedidos da Vó com os scripts reais de servidor e cliente: Fila do
-- Pão, Gelatina, Soneca, bilhetes, cachecol que cresce, Rochedo porteiro, telefone e medição.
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

-- ---------- Fila do Pão ----------
inventory.power = 1
dive(251)
shot("fila", 15, 7)
local byTurn = {}
for _, piece in ipairs(rocksOf(player)) do byTurn[piece:GetAttribute("PitTurn")] = piece end
assert(#byTurn == 4 and drawn() == 4, "quatro pedras com senha")
assert(byTurn[1]:GetAttribute("Hot") and not byTurn[3]:GetAttribute("Hot"), "a da vez fica marcada")
assert(text("NOVIDADE"), "a estreia é anunciada")
hit(player, byTurn[3])
assert(last.Message:find("vez") and byTurn[3]:GetAttribute("Life") == byTurn[3]:GetAttribute("MaxLife"), "fora da vez não quebra: " .. tostring(last.Message))
inventory.power = strong
hit(player, byTurn[1])
Sim.run(0.2)
assert(not byTurn[1].Parent and byTurn[2]:GetAttribute("Hot"), "chamou a segunda")
dig(player, function() return messages.stop end, 60)
Sim.run(0.8)
assert(messages.stop.View.Depth == 255 and text(settings.Notes[1].Text), "o bilhete do 255 aparece na parada")
Sim.shot("bilhete")
surface()
assert(#workspace.GalaxyScarves:GetChildren() == 1 and not player:GetAttribute("Scarf"), "o primeiro bilhete começa o cachecol")
local pieces = #workspace.GalaxyScarves:GetChildren()[1]:GetChildren()

-- ---------- Gelatina ----------
inventory.power = strong
dive(264)
shot("gelatina", 15, 7)
local whole = rocksOf(player)
assert(#whole == 2, "duas gelatinas")
hit(player, whole[1])
Sim.run(0.3)
assert(messages.split and #rocksOf(player) == 3 and drawn() == 3, "uma vira duas, e as duas aparecem na tela")
shot("gelatina2", 15, 7)
inventory.power = 1
surface()
assert(#workspace.GalaxyScarves:GetChildren()[1]:GetChildren() > pieces, "mais bilhetes, mais cachecol")

-- ---------- Soneca ----------
dive(278)
inventory.power = rocksOf(player)[1]:GetAttribute("MaxLife") * 0.4 / Inventory.GetPitPower(player) -- força 1 dá o multiplicador
local sleepy = rocksOf(player)[1]
hit(player, sleepy)
local hurt = sleepy:GetAttribute("Life")
assert(hurt < sleepy:GetAttribute("MaxLife"), "machucou")
Sim.run(3.4)
assert(messages.snore and sleepy:GetAttribute("Asleep") and sleepy:GetAttribute("Life") > hurt, "esquecida, dorme e cresce")
shot("soneca", 15, 7)
surface()

-- ---------- Rochedo porteiro ----------
inventory.power = 1
dive(300, 299)
Sim.run(2.4)
assert(text(settings.LastWords[1].Text), "o porteiro cumprimenta")
shot("porteiro", 17, 8)
inventory.power = strong
dig(player, function() return messages.cleared end, 20)
assert(inventory.pitBest == 300, "chegou ao fundo")
Sim.run(1)
surface()
assert(player:GetAttribute("Scarf") and #workspace.GalaxyScarves:GetChildren()[1]:GetChildren() == 15, "cachecol completo")

-- ---------- Pedidos da Vó ----------
inventory.power = 1e12
inventory.zones.West = true
inventory.pot = { Done = 0, Progress = 0, ReadyAt = 0 }
Inventory.Publish(player)
Sim.run(0.5)
local item = Config.Pot.Items[1]
assert(item.Ore == "Obsidian" and state.Pot.Open and state.Pot.Wait == 0, "pedido aberto")
Sim.run(10)
assert(text(item.Name), "o rastreador reveza entre a missão e o pedido")
key("C")
press("Tab3")
Sim.run(0.8)
Sim.shot("panela")
press("PotGuide")
Sim.run(1.2)
local deposit = workspace.TerraNova.OreDeposits.Obsidian:GetChildren()[1]
player.Character:PivotTo(CFrame.new(deposit.Position + Vector3.new(0, 3, 6)))
Sim.run(0.5)
inventory.pot.Progress = item.Count - 2
inventory.capacity = 1e12
local before = inventory.credits
Sim.fireServer(RS.MiningRequest, player, "HitOnly", deposit)
Sim.run(0.4)
assert(inventory.pot.Progress == item.Count - 1, "o minério conta para o pedido")
Sim.fireServer(RS.MiningRequest, player, "HitOnly", deposit)
Sim.run(0.4)
assert(inventory.pot.Done == 1 and inventory.credits > before, "ingrediente entregue e pago")
Sim.run(1)
Sim.shot("entregue")
inventory.pot.ReadyAt = inventory.playSeconds + 2
Sim.run(6)
assert(text("VÓ ÓRBITA"), "ela liga com o pedido seguinte")
Sim.shot("telefone")

-- ---------- ORBI apresenta a missão nova com a fala dela ----------
Sim.run(9)
for index, mission in ipairs(Config.Missions) do
	if mission.Id == "Pit275" then
		inventory.pitBest, inventory.missionIndex = 262, index
		Inventory.Publish(player)
		Sim.run(3 + utf8.len(mission.Orbi) * 0.04)
		assert(text(mission.Orbi), "ORBI não falou a frase da missão")
		Sim.shot("orbi")
	end
end

-- ---------- Medição ----------
local seen = {}
for _, event in ipairs(Sim.analytics) do seen[event.Name] = (seen[event.Name] or 0) + 1 end
for name, count in pairs(seen) do print("  medido:", name, count) end
for _, name in ipairs({ "Descida no Buraco", "Recorde no Buraco", "Fim da descida", "Rochedo", "Pedido da Vó" }) do assert(seen[name], "não mediu: " .. name) end
print("Trecho final e pedidos da Vó: OK")
