-- Morrer e voltar: ao renascer, o Roblox apaga da PlayerGui tudo que não é uma tela direta com
-- ResetOnSpawn desligado (o simulador faz igual). Placas, avisos das estações, painéis dos OVNIs e
-- da Máquina de Fusão, contornos e a linha do guia têm de continuar funcionando depois.
Sim.viewport = Vector2.new(1593, 701)
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local Config = require(RS.Shared.MiningConfig)
local PetShips = require(RS.Shared.PetShips)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
inventory.credits = 1e12
inventory.ownedPets.Lumini, inventory.petCopies.Lumini = true, 5
inventory:EquipBest()
Inventory.Publish(player)
Sim.run(1)

local prompts = game:GetService("ProximityPromptService")
local world = workspace.TerraNova
local egg = PetShips.sold(Config, "TerraNova", "PetShop")
local function screens(when)
	for _, child in ipairs(gui:GetChildren()) do
		assert(child:IsA("LayerCollector"), when .. ": " .. child.Name .. " (" .. child.ClassName .. ") na PlayerGui some ao renascer")
		assert(not child.ResetOnSpawn, when .. ": " .. child.Name .. " some ao renascer (ResetOnSpawn ligado)")
	end
end
local function prompt(terminal, name)
	player.Character:PivotTo(CFrame.new(terminal.Position + Vector3.new(0, 2, 6)))
	Sim.run(1.2)
	Sim.fire(prompts.PromptShown, terminal[name], Enum.ProximityPromptInputType.Keyboard)
	Sim.run(0.4)
end
-- Usa cada coisa uma vez; `when` diz em que vida.
local function everything(when)
	local sale = world.SaleStation.Counter
	prompt(sale, "SellMinerals")
	local sign = gui:FindFirstChild("SellMinerals")
	assert(sign and sign.Adornee == sale and sign.Enabled, when .. ": o aviso da venda não apareceu")
	Sim.fire(prompts.PromptHidden, sale.SellMinerals)
	local terminal = PetShips.terminal(workspace, egg)
	prompt(terminal, "OpenPets")
	local panel = gui:FindFirstChild("GalaxyEgg" .. egg.Id)
	assert(panel and panel.Enabled, when .. ": o painel do ovo não apareceu")
	Sim.fire(prompts.PromptHidden, terminal.OpenPets)
	prompt(world.FusionMachine.Terminal, "FusePets")
	panel = gui:FindFirstChild("GalaxyFusion")
	assert(panel and panel.Enabled, when .. ": o painel da Máquina de Fusão não apareceu")
	Sim.fire(prompts.PromptHidden, world.FusionMachine.Terminal.FusePets)
	local plates = 0
	for _, child in ipairs(gui:GetChildren()) do if Config.Ores[child.Name] and child.Adornee then plates += 1 end end
	assert(plates >= 6, when .. ": placas de minério na tela: " .. plates)
	for _, name in ipairs({ "GalaxyCrack", "GalaxyGuideTarget", "GalaxyGoldVein", "GalaxyOreHit", "GalaxyGuardianArt", "GalaxyMeteorArt", "GalaxyPitArt" }) do
		assert(player:FindFirstChild(name), when .. ": sumiu o sinal " .. name)
	end
	player.GalaxyGuideTarget.Value = sale
	Sim.run(1)
	assert(gui.GalaxyGuideMarker.Adornee == sale, when .. ": o guia não levou à venda")
	player.GalaxyGuideTarget.Value = nil
	screens(when)
end
everything("primeira vida")
for life = 2, 3 do
	player.Character.Humanoid.Health = 0
	Sim.run(0.5)
	player.Character:Destroy()
	Sim.run(1)
	Sim.spawnCharacter(CFrame.new(workspace.SpawnLocation.Position + Vector3.new(0, 3.5, 0)))
	Sim.run(1)
	everything("vida " .. life)
end
print("Morrer e voltar: avisos, placas, painéis, contornos e guia continuam")
