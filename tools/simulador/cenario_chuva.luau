-- Eventos do servidor: Chuva de Estrelas do começo ao fim (estrelas no chão, arte,
-- coleta paga e limpeza) e o começo do Turbo Coletivo, com os scripts reais.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local server = game:GetService("ServerScriptService")
local Inventory = require(server:FindFirstChild("InventoryService", true))
local Events = require(server:FindFirstChild("WorldEventService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6 -- prêmio do dia já pego: a janela não abre sozinha
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
local root = player.Character.HumanoidRootPart
local iron = workspace.TerraNova.OreDeposits.Iron.Base1.Position
player.Character:PivotTo(CFrame.lookAt(Vector3.new(iron.X, 3.9, iron.Z + 12), Vector3.new(iron.X, 3.9, iron.Z)))
Sim.followCamera(22, 12)
Sim.run(1)

local strip = gui.GalaxyWorldEvent.EventStrip
local board, shards = RS.WorldEvent, workspace.StarShards
assert(not strip.Visible, "faixa de evento sem evento")
task.spawn(function() Events.Play("StarRain", 7) end)
Sim.run(1.5)
assert(board:GetAttribute("Id") == "StarRain" and strip.Visible, "a faixa do evento não apareceu")
local fallen = shards:GetChildren()
print("estrelas na primeira leva:", #fallen)
assert(#fallen >= 3, "poucas estrelas perto do jogador")
assert(#workspace.GalaxyStarShards:GetChildren() == #fallen * 7, "cada estrela precisa da própria arte")
assert(not Events.Play("Turbo"), "dois eventos ao mesmo tempo")
Sim.shot("s1")
local before, caught = inventory.credits, 0
for _, shard in ipairs(fallen) do
	assert(math.abs(shard.Position.Y - root.Position.Y) < 9, "estrela fora do alcance a pé")
	if shard.Parent then
		player.Character:PivotTo(CFrame.new(shard.Position + Vector3.new(2, 1.4, 0)))
		Sim.run(0.35)
		assert(not shard.Parent, "encostou na estrela e ela ficou")
		caught += 1
	end
end
assert(inventory.credits > before, "a estrela não pagou")
print(string.format("%d estrelas pagaram %d Créditos", caught, inventory.credits - before))
while board:GetAttribute("Id") do Sim.run(0.5) end
Sim.run(0.5)
assert(#shards:GetChildren() == 0 and #workspace.GalaxyStarShards:GetChildren() == 0, "sobrou estrela depois do evento")
assert(not strip.Visible, "a faixa ficou depois do evento")

local power = inventory:GetMiningPower()
task.spawn(function() Events.Play("Turbo") end)
Sim.run(1)
assert(math.abs(inventory:GetMiningPower() / power - 1.4) < 0.01, "Turbo não deu 40% de poder")
print("chuva: cenário concluído")
