-- Loja premium com uma loja do Roblox de mentira (item ainda sem ID ganha um número de teste aqui): preços na tela, compra
-- dos quatro passes e dos três produtos pelo servidor real, recibo repetido e compra cancelada.
Sim.stores = {} -- o recibo só é confirmado depois de gravado
Sim.catalog = function(catalog)
	local copy = { GamePasses = {}, Products = {}, MaxBoostSeconds = catalog.MaxBoostSeconds, ReceiptHistory = catalog.ReceiptHistory }
	for _, kind in ipairs({ "GamePasses", "Products" }) do
		for index, item in ipairs(catalog[kind]) do
			copy[kind][index] = table.clone(item)
			if item.Id == 0 then copy[kind][index].Id = 900000 + index end
		end
	end
	return copy
end
Sim.start()
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Monetization)
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local SSS = game:GetService("ServerScriptService")
local Market = game:GetService("MarketplaceService")
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
Sim.fire(game:GetService("UserInputService").InputBegan, { KeyCode = Enum.KeyCode.K, UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.new() }, false)
Sim.run(1.5)

local function labels(text)
	local count = 0
	for _, o in ipairs(gui:GetDescendants()) do
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text == text then count += 1 end
	end
	return count
end
-- Botão de compra do item: o da linha que tem o nome dele.
local function buy(item)
	for _, o in ipairs(gui:GetDescendants()) do
		if o.ClassName == "TextLabel" and o.Text == item.Name then
			local button = o.Parent:FindFirstChildWhichIsA("TextButton", true)
			if button then return button end
		end
	end
	error("sem botão para " .. item.Name)
end
for index, pass in ipairs(Catalog.GamePasses) do assert(pass.Id > 0 and labels(index * 10 .. " Robux") >= 1, pass.Name .. ": preço não apareceu") end
assert(labels("Em breve") == 0 and labels("Sem preço") == 0 and labels("Comprar") >= 7, "a loja não está à venda por inteiro")
Sim.shot("loja")

-- Cancelar: nada é entregue e dá para tentar de novo.
local vip = Catalog.GamePasses[1]
Sim.fire(buy(vip).Activated)
Sim.run(0.2)
assert(Sim.prompt and Sim.prompt.Kind == "GamePass" and Sim.prompt.Id == vip.Id, "o botão não abriu a compra do VIP")
Sim.fire(Market.PromptGamePassPurchaseFinished, player, vip.Id, false)
Sim.run(0.5)
assert(not inventory:HasPass("VIP"), "compra cancelada entregou o VIP")

local slots, capacity = inventory:GetPetSlots(), inventory:CapacityFactor()
for _, pass in ipairs(Catalog.GamePasses) do
	Sim.prompt = nil
	Sim.fire(buy(pass).Activated)
	Sim.run(0.2)
	assert(Sim.prompt and Sim.prompt.Id == pass.Id, pass.Name .. ": não abriu a compra")
	Sim.fire(Market.PromptGamePassPurchaseFinished, player, pass.Id, true)
	Sim.run(0.5)
	assert(inventory:HasPass(pass.Key), pass.Name .. ": pago e não entregue")
end
assert(labels("Ativo") >= 4, "os passes comprados não aparecem como ativos")
assert(inventory:GetPetSlots() == slots + 2 and math.abs(inventory:CapacityFactor() - capacity - 0.5) < 1e-9, "espaços de pet ou capacidade não mudaram")
assert(player.Character.Head:FindFirstChild("GalaxyVIPTag") and player.Character.HumanoidRootPart:FindFirstChild("GalaxyNebulaTrail"), "etiqueta VIP ou rastro não apareceu")

local granted = Enum.ProductPurchaseDecision.PurchaseGranted
local function receipt(product, purchase)
	local answer
	task.spawn(function() answer = Market.ProcessReceipt({ PlayerId = player.UserId, ProductId = product.Id, PurchaseId = purchase }) end)
	local limit = Sim.now + 30
	while answer == nil and Sim.now < limit do Sim.step() end
	return answer
end
local fragments = inventory.fragments
for index, product in ipairs(Catalog.Products) do
	Sim.prompt = nil
	Sim.fire(buy(product).Activated)
	Sim.run(0.2)
	assert(Sim.prompt and Sim.prompt.Kind == "Product" and Sim.prompt.Id == product.Id, product.Name .. ": não abriu a compra")
	Sim.fire(Market.PromptProductPurchaseFinished, player.UserId, product.Id, true)
	assert(receipt(product, "compra" .. index) == granted, product.Name .. ": recibo não confirmado")
	Sim.run(0.5)
end
assert(inventory.fragments == fragments + 5, "fragmentos: " .. tostring(inventory.fragments))
assert(inventory:BoostMultiplier("Mining") == 2 and inventory:BoostMultiplier("Coins") == 2, "boosts não ligaram")
assert(receipt(Catalog.Products[1], "compra1") == granted and inventory.fragments == fragments + 5, "recibo repetido entregou de novo")
assert(receipt({ Id = 999 }, "x") ~= granted, "produto desconhecido não pode ser confirmado")
Sim.shot("comprado")
print("Loja premium: preços, cancelar, 4 passes, 3 produtos e recibo repetido")
