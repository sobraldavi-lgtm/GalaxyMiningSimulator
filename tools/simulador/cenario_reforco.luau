-- Reforço da ferramenta: a missão, o cartão da tela e a bancada da Mochila compram de
-- verdade no servidor, os anéis aparecem no cabo e a ferramenta nova começa do zero.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Config = require(game:GetService("ReplicatedStorage").Shared.MiningConfig)
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6 -- prêmio do dia já pego: a janela não abre sozinha
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
inventory.credits, inventory.xp = 1e6, 900
inventory.zones.East, inventory.zones.West = true, true
inventory.ownedPets.Lumini = true
assert(inventory:Purchase("Tool10") and inventory:BuyBackpack("Dust10"))
for index, mission in ipairs(Config.Missions) do if mission.Id == "Reinforce" then inventory.missionIndex = index end end
inventory.credits = 9000
Inventory.Publish(player, "", "info")
Sim.run(8)

local function rings()
	local total = 0
	for _, part in ipairs(workspace.GalaxyGear:GetDescendants()) do if part.Name == "Reforco" then total += 1 end end
	return total
end
assert(rings() == 0, "ferramenta nova já com anel")
local card = gui.GalaxyHUD.NextGoal
local cost = inventory:ReinforceCost()
local before = inventory.credits
Sim.fire(card.Button.Activated, nil, 1)
Sim.run(0.8)
assert(inventory.toolLevel == 1, "o botão do cartão não reforçou")
local mission = Config.Missions[inventory.missionIndex]
assert(Config.Missions[inventory.missionIndex - 1].Id == "Reinforce", "a missão do reforço não concluiu: parou em " .. mission.Id)
print("cartão da tela: +1 por " .. cost .. " Créditos e missão concluída")
assert(before - cost + 3000 == inventory.credits, "o preço cobrado não é o mostrado")

local input = game:GetService("UserInputService")
Sim.fire(input.InputBegan, { KeyCode = Enum.KeyCode.B, UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.new() }, false)
Sim.run(1)
local forge = gui:FindFirstChild("Forge", true)
assert(forge, "a bancada não apareceu na Mochila")
for level = 2, 3 do
	Sim.fire(forge.Reinforce.Activated, nil, 1)
	Sim.run(0.8)
	assert(inventory.toolLevel == level, "a bancada não reforçou para +" .. level)
end
assert(rings() == 3, "anéis no cabo: " .. rings())
Sim.shot("bancada")
inventory.credits = 0
Inventory.Publish(player, "", "info")
Sim.run(0.5)
Sim.fire(forge.Reinforce.Activated, nil, 1)
Sim.run(0.8)
assert(inventory.toolLevel == 3 and inventory.credits == 0, "reforçou sem saldo")
Sim.fire(input.InputBegan, { KeyCode = Enum.KeyCode.B, UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.new() }, false)
inventory.credits = 9000
Inventory.Publish(player, "", "info")
Sim.run(6)
Sim.followCamera(8, 5)
Sim.run(0.3)
Sim.shot("aneis")
inventory.credits = 1e6
assert(inventory:Purchase("Tool11"))
Inventory.Publish(player, "", "info")
Sim.run(0.8)
assert(rings() == 0 and inventory.toolLevel == 0, "a ferramenta nova herdou o reforço")
print("reforço: cenário concluído")
