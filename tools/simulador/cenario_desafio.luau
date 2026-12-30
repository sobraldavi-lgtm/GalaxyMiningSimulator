-- Desafio do dia e chapéus com os scripts reais de servidor e cliente: duas pessoas na mesma
-- descida, força igual, Selos, resultado, chapéus, limite de tentativas, Top 50 e medição.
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
inventory.zones.East = true
inventory.missionIndex = #Config.Missions
Inventory.Publish(player)

-- ---------- Desafio do dia: dois jogadores, a mesma descida ----------
local friend = Sim.addPlayer("Vizinho", 902)
Sim.run(2)
local other = Inventory.GetInventory(friend)
other.zones.East, other.power = true, 1
local day = os.time() // 86400
local rules = PitDaily.rules(Config, day)
closeAll()
toEntrance()
Sim.run(0.5)
Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, entrance.Lever.OpenPit, player)
Sim.run(1)
Sim.shot("entrada")
press("OpenDaily")
Sim.run(1.4)
Sim.shot("desafio")
assert(text(PitDaily.twist(Config, day).Name), "a janela mostra a regra de hoje")
messages, history = {}, {}
press("StartDaily")
Sim.run(1.2)
assert(player:GetAttribute("PitDepth") == 1 and messages.enter.View.Day == day and messages.enter.View.Try == 1, "começou o desafio")
toEntrance(friend)
ask(friend, "Daily")
Sim.run(1.4)
assert(friend:GetAttribute("PitDepth") == 1, "o vizinho também")
local mine, theirs = rocksOf(player), rocksOf(friend)
assert(#mine == #theirs and mine[1]:GetAttribute("MaxLife") == theirs[1]:GetAttribute("MaxLife") and mine[1]:GetAttribute("PitKind") == theirs[1]:GetAttribute("PitKind"), "pedras iguais para os dois")
local lives = { mine[1]:GetAttribute("Life"), theirs[1]:GetAttribute("Life") }
hit(player, mine[1])
hit(friend, theirs[1])
assert(math.abs((lives[1] - mine[1]:GetAttribute("Life")) - (lives[2] - theirs[1]:GetAttribute("Life"))) < 1e-6, "o poder da campanha não muda o golpe do desafio")
shot("desafio_hud", 15, 7)
local cores, record, credits = inventory.cores, inventory.pitBest, inventory.credits
dig(player, function() return messages.stop end, 90)
Sim.run(0.6)
Sim.shot("desafio_parada")
assert(not messages.stop.View.Deal and not text("Subir com"), "sem toupeira e sem tesouro no desafio")
local limit = Sim.now + 400
while player:GetAttribute("PitDepth") do
	assert(Sim.now < limit, "a descida do dia não termina: andar " .. tostring(player:GetAttribute("PitDepth")))
	if messages.stop and gui.GalaxyPit:FindFirstChild("Stop").Visible then
		ask(player, "Pick", 1)
		messages.stop = nil
	else
		local target = best(player)
		-- Passou do primeiro Selo: larga a picareta e deixa o relógio acabar.
		if target and player:GetAttribute("PitDepth") < 10 then hit(player, target) else Sim.run(0.5) end
	end
end
Sim.run(1)
Sim.shot("desafio_fim")
local prize = messages.over.Daily
assert(prize and prize.Score >= 900 and prize.Stamps ~= nil and inventory.daily.Best == prize.Score and prize.Tries == 1, "a pontuação foi guardada: " .. tostring(prize and prize.Score))
assert(inventory.pitBest == record and inventory.cores == cores and inventory.credits == credits, "o desafio não dá nada que facilite a campanha")
Sim.run(1)
closeAll()
-- Chapéus: só os conquistados, à vista de todos.
RS.InventoryState:FireServer("SetHat", "Crown67")
Sim.run(0.6)
assert(player:GetAttribute("Hat") ~= "Crown67", "chapéu que não é seu não entra na cabeça")
inventory.stamps = 100
Inventory.Publish(player)
for _, hat in ipairs(Config.Hats) do
	RS.InventoryState:FireServer("SetHat", hat.Id)
	Sim.run(0.6)
	assert(player:GetAttribute("Hat") == (hat.Pot and "Crown67" or hat.Id) and #workspace.GalaxyHats:GetChildren() == 1, "chapéu " .. hat.Id)
end
toEntrance()
Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, entrance.Lever.OpenPit, player)
Sim.run(1)
press("OpenDaily")
Sim.run(1.5)
Sim.shot("chapeus")
closeAll()
-- Três tentativas por dia, nem uma a mais.
for try = 2, settings.Daily.Tries do
	messages = {}
	toEntrance()
	ask(player, "Daily")
	Sim.run(1.3)
	assert(player:GetAttribute("PitDepth") == 1, "tentativa " .. try)
	ask(player, "Leave")
	Sim.run(1.2)
	closeAll()
end
toEntrance()
ask(player, "Daily")
Sim.run(1)
assert(not player:GetAttribute("PitDepth"), "a quarta tentativa é recusada")
-- Ranking do dia na janela Top 50.
Sim.run(95)
gui:SetAttribute("GalaxyMenuRequest", "Top 50#" .. os.clock())
Sim.run(1)
press("Desafio do dia")
Sim.run(1)
assert(text("andar " .. prize.Best // 100 .. " · " .. prize.Best % 100 .. "%"), "o melhor de hoje aparece no Top 50")
Sim.shot("top50")
closeAll()

-- ---------- Medição ----------
local measured = 0
for _, event in ipairs(Sim.analytics) do if event.Name == "Desafio do dia" then measured += 1 end end
assert(measured == settings.Daily.Tries + 1, "cada tentativa é medida uma vez (três minhas e uma do vizinho)")
print("Desafio do dia e chapéus: OK")
