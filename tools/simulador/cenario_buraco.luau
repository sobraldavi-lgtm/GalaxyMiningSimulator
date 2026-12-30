-- Buraco Sem Fundo, Céu e expedições com os scripts reais de servidor e cliente:
-- portões, dois jogadores ao mesmo tempo, andares, cartas, Rochedo, desabamento, tempo
-- esgotado, renascer no meio, sair do jogo com o tesouro, estrela, viagem de pet e telas.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Config = require(RS.Shared.MiningConfig)
local settings = Config.Pit
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local PitRun = require(SSS:FindFirstChild("PitRun", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6 -- prêmio do dia já pego: a janela não abre sozinha
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
local entrance = workspace.TerraNova.Pit
local state
require(player.PlayerScripts:FindFirstChild("ClientState", true)).Subscribe(function(s) state = s end)
local messages, last = {}, nil
RS.PitRequest.OnClientEvent:Connect(function(message) messages[message.Kind] = message end)
RS.MiningRequest.OnClientEvent:Connect(function(result) last = result end)
local function press(name)
	for _, button in ipairs(gui:GetDescendants()) do
		if button.Name == name and button:IsA("GuiButton") then Sim.fire(button.Activated, nil, 1) return end
	end
	error("botão ausente: " .. name)
end
local function key(code)
	Sim.fire(game:GetService("UserInputService").InputBegan, { KeyCode = Enum.KeyCode[code], UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.new() }, false)
	Sim.run(1.2)
end
local function screen(name) return gui:FindFirstChild(name, true) end
local function toEntrance(who) (who or player).Character:PivotTo(CFrame.new(entrance.Return.Position + Vector3.new(0, 3.2, 0))) end
local function ask(who, ...) Sim.run(0.3) Sim.fireServer(RS.PitRequest, who, ...) Sim.run(0.2) end
-- Andar certo na hora certa: a sorte escolhe o tipo, então repete até sair o pedido.
local nextFloor, wanted = PitRun.NextFloor, nil
PitRun.NextFloor = function(self, now, amount)
	if not wanted then return nextFloor(self, now, amount) end
	for _ = 1, 400 do
		self.Depth = wanted[1] - 1
		nextFloor(self, now, 1)
		if not wanted[2] or self.Kind == wanted[2] then break end
	end
	wanted = nil
end
local function rocksOf(who)
	local list, root = {}, who.Character.HumanoidRootPart
	for _, piece in ipairs(workspace.PitShafts:GetDescendants()) do
		if piece:GetAttribute("PitRock") and (piece.Position - root.Position).Magnitude < 40 then table.insert(list, piece) end
	end
	return list
end
-- Toda pedra que existe no servidor precisa estar desenhada, e nenhuma a mais. As mensagens
-- do mesmo instante chegam fora de ordem de propósito, então a diferença só conta se durar.
local missing = 0
local function compareRocks()
	local alive, count, drawn = {}, 0, 0
	for _, piece in ipairs(rocksOf(player)) do
		if not alive[piece:GetAttribute("PitRock")] then
			alive[piece:GetAttribute("PitRock")] = true
			count += 1
		end
	end
	for _, model in ipairs(workspace.GalaxyPit:GetChildren()) do if model.Name == "Pedra" then drawn += 1 end end
	missing = count ~= drawn and missing + 1 or 0
	assert(missing < 4, "andar " .. tostring(player:GetAttribute("PitDepth")) .. ": " .. count .. " pedras no servidor e " .. drawn .. " na tela")
end
local function dig(until_, seconds)
	local limit = Sim.now + seconds
	missing = 0
	while Sim.now < limit and not until_() do
		local target
		for _, piece in ipairs(rocksOf(player)) do if not target or piece:GetAttribute("Hot") then target = piece end end
		if target then Sim.fireServer(RS.MiningRequest, player, "HitOnly", target) end
		Sim.run(0.21)
		if player:GetAttribute("PitDepth") then compareRocks() end
	end
	assert(until_(), "não chegou lá em " .. seconds .. " s: andar " .. tostring(player:GetAttribute("PitDepth")))
end

-- ---------- Portões ----------
inventory.power = 5e3
ask(player, "Enter")
assert(not player:GetAttribute("PitDepth"), "longe do elevador não desce")
toEntrance()
Sim.run(0.5)
ask(player, "Enter")
assert(not player:GetAttribute("PitDepth"), "sem as Minas do Leste o elevador não liga")
inventory.zones.East = true
Inventory.Publish(player)
Sim.run(0.3)
Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, entrance.Lever.OpenPit, player)
Sim.run(1)
Sim.shot("entrada")
press("Descend")
Sim.run(1)
assert(player:GetAttribute("PitDepth") == 1 and gui:GetAttribute("GalaxyPit"), "a janela de entrada precisa descer")
assert(not gui.GalaxyHUD.Enabled, "no poço a HUD da superfície some")

-- ---------- Dois ao mesmo tempo: cada um no seu poço ----------
local friend = Sim.addPlayer("Vizinho", 902)
Sim.run(2)
local other = Inventory.GetInventory(friend)
other.zones.East, other.power = true, 5e3
toEntrance(friend)
Sim.run(0.3)
ask(friend, "Enter")
Sim.run(1.2)
assert(friend:GetAttribute("PitDepth") == 1, "o segundo jogador também desce")
local mineRoot, theirRoot = player.Character.HumanoidRootPart, friend.Character.HumanoidRootPart
assert((mineRoot.Position - theirRoot.Position).Magnitude > 60, "os poços não podem se misturar")
local theirs = rocksOf(friend)[1]
local before = #rocksOf(friend)
last = nil
Sim.fireServer(RS.MiningRequest, player, "HitOnly", theirs)
Sim.run(0.3)
assert(#rocksOf(friend) == before and friend:GetAttribute("PitDepth") == 1, "ninguém quebra a pedra do outro")
-- Teleporte e viagem ficam presos até subir.
RS.InventoryState:FireServer("Travel", "TerraNova")
Sim.run(0.4)
assert(player:GetAttribute("PitDepth"), "viajar não tira ninguém do poço")

-- ---------- Cinco andares, cartas e o acordo da toupeira ----------
dig(function() return messages.stop ~= nil end, 60)
Sim.run(0.7)
Sim.shot("parada")
local view = messages.stop.View
assert(view.Depth == settings.Stop and #view.Options == 3 and screen("Stop").Visible, "a cada cinco andares há uma parada com três cartas")
assert(inventory.pitBest == 5 and player:GetAttribute("PitBest") == 5, "o recorde vale assim que o andar é vencido")
local first = view.Options[1]
ask(player, "Pick", 9)
ask(player, "Pick", "Zumbi")
assert(screen("Stop").Visible, "carta que não existe não é aceita")
ask(player, "Pick", 1)
Sim.run(0.5)
assert(player:GetAttribute("PitDepth") >= 6 and not screen("Stop").Visible, "escolher a carta segue a descida: " .. tostring(first))
local cores = inventory.cores
press("Quit")
Sim.run(0.3)
assert(player:GetAttribute("PitDepth"), "desistir pede confirmação")
press("Quit")
Sim.run(1.5)
assert(not player:GetAttribute("PitDepth") and messages.over and inventory.cores > cores, "desistir devolve parte do tesouro")
assert((player.Character.HumanoidRootPart.Position - entrance.Return.Position).Magnitude < 8, "quem sobe volta à entrada")
assert(gui.GalaxyHUD.Enabled, "a HUD volta na superfície")
Sim.shot("resultado")
press("Close")
key("ButtonB")

-- ---------- Rochedo: ponto fraco, sombras e página do diário ----------
inventory.power, inventory.pitBest = 60, 24
inventory.missionIndex = #Config.Missions -- força sozinha não troca de missão no meio da prova
wanted = { 25 }
messages = {}
toEntrance()
ask(player, "Enter")
Sim.run(75)
assert(messages.over and messages.over.Lesson == settings.LessonPower and inventory.pitLessons == 1, "perder para o Rochedo ensina")
press("Close")
key("ButtonB")
wanted = { 25 }
messages = {}
ask(player, "Enter")
Sim.run(1.6)
assert(#rocksOf(player) > 1, "o Rochedo tem pontos para mirar")
Sim.shot("rochedo")
dig(function() return messages.struck ~= nil end, 25)
assert((player:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow() - 1, "pedra na cabeça deixa tonto")
inventory.power = 1e5
dig(function() return messages.cleared ~= nil end, 25)
assert(messages.cleared.Boss and inventory.pitBest == 25 and inventory.pitLessons == 0, "vencer o Rochedo marca o andar 25")
Sim.run(1.5)

-- ---------- Tempo esgotado e renascer no meio ----------
inventory.power = 0.001
Sim.run(20)
assert(player:GetAttribute("PitDepth") == 25 and screen("Stop").Visible, "na parada o relógio espera")
ask(player, "Pick", 1)
Sim.run(1)
local floor = player:GetAttribute("PitDepth") -- 26, ou mais fundo se a carta sorteada foi o Elevador Expresso
assert(floor > 25, "a carta escolhida leva ao andar seguinte")
Sim.run(109)
assert(messages.over and messages.over.Result == "timeout" and not player:GetAttribute("PitDepth"), "o tempo acabou e a descida terminou")
assert(messages.over.Depth == floor, "o resultado diz o andar em que o tempo acabou: " .. tostring(messages.over.Depth))
assert(gui:FindFirstChild("StrengthTip", true), "o resultado diz qual compra dá mais força")
Sim.shot("tempo")
press("Close")
key("ButtonB")
messages = {}
toEntrance()
ask(player, "Enter")
Sim.run(1.5)
assert(player:GetAttribute("PitDepth"), "desce de novo")
player.Character:PivotTo(CFrame.new(0, 6, 40)) -- onde quem morre renasce
Sim.run(1)
assert(not player:GetAttribute("PitDepth") and messages.over, "quem aparece fora do poço encerra a descida")
press("Close")
key("ButtonB")

-- ---------- Quem sai do jogo leva o que já achou ----------
assert(not friend:GetAttribute("PitDepth"), "o tempo do vizinho também já acabou")
toEntrance(friend)
ask(friend, "Enter")
Sim.run(1.5)
local had = other.cores
other.power = 1e6
while friend:GetAttribute("PitDepth") and friend:GetAttribute("PitDepth") < 3 do
	local target = rocksOf(friend)[1]
	if target then Sim.fireServer(RS.MiningRequest, friend, "HitOnly", target) end
	Sim.run(0.21)
end
Sim.fire(game:GetService("Players").PlayerRemoving, friend)
Sim.run(0.5)
assert(other.cores > had and not friend:GetAttribute("PitDepth"), "o tesouro de quem sai no meio entra no salvamento")

-- ---------- Céu ----------
inventory.cores, inventory.power = 45, 1000
Inventory.Publish(player)
Sim.run(0.6)
assert(gui:GetAttribute("GalaxySkyReady"), "estrela ao alcance avisa no botão")
key("C")
Sim.shot("ceu")
local power = inventory:GetMiningPower()
RS.InventoryState:FireServer("LightStar", "Cat3")
Sim.run(0.6)
assert(not inventory.sky.Cat3 and inventory.cores == 45, "fora de ordem não acende nem cobra")
press("Light")
Sim.run(0.6)
assert(inventory.sky.Cat1 and inventory.cores == 35, "a primeira estrela custa 10 Núcleos")
RS.InventoryState:FireServer("LightStar", "Cat1")
Sim.run(0.6)
assert(inventory.cores == 35, "estrela acesa não cobra de novo")
assert(inventory:GetMiningPower() > power, "a estrela muda o poder")

-- ---------- Expedição ----------
press("Tab2")
Sim.run(0.6)
RS.InventoryState:FireServer("SendPet", "Cat", "Walk")
Sim.run(0.6)
assert(#inventory.expeditions == 0, "expedição só depois do Abismo do Oeste, e com pet próprio")
inventory.zones.West = true
local petId = Config.Pets[1].Id
inventory.ownedPets[petId] = true
inventory:EquipPet(petId)
Inventory.Publish(player)
Sim.run(0.6)
Sim.shot("expedicoes")
press("SendWalk")
Sim.run(0.6)
assert(#inventory.expeditions == 1 and not table.find(inventory.equippedPets, petId), "o pet sai de perto do jogador e viaja")
RS.InventoryState:FireServer("ClaimPet", petId)
Sim.run(0.6)
assert(#inventory.expeditions == 1, "não dá para receber antes da hora")
local trip = inventory.expeditions[1]
trip.EndsAt = os.time() - 1
Inventory.Publish(player)
Sim.run(1.2)
local credits = inventory.credits
press("Claim")
Sim.run(0.6)
assert(#inventory.expeditions == 0 and inventory.credits == credits + trip.Credits and inventory.cores == 35 + trip.Cores, "a volta paga o combinado")

-- ---------- Diário e cachecol ----------
press("Tab3")
Sim.run(0.6)
inventory.pitBest = settings.Bottom
Inventory.Publish(player)
Sim.run(0.6)
Sim.shot("diario")
assert(player:GetAttribute("Scarf") and #workspace.GalaxyScarves:GetChildren() == 1, "quem chega ao fundo veste o cachecol da Vó")
print("Buraco, Céu e expedições: OK")
