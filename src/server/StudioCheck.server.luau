-- Ajudante da conferência no Studio (o painel é StudioCheck.client.luau; roteiro em
-- docs/TESTE-RAPIDO-STUDIO.md). Leva o testador a qualquer mundo e empresta um perfil de fim
-- de jogo sem mexer no progresso salvo.
-- Fora do Studio este script termina aqui: o pedido remoto nem chega a existir no jogo público.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local errors, count = {}, 0
LogService.MessageOut:Connect(function(message, kind)
	if kind ~= Enum.MessageType.MessageError then return end
	count += 1
	if #errors < 5 and not table.find(errors, message) then table.insert(errors, message) end
end)

-- Perfil emprestado: mundos abertos, equipamento do Brainrot, Buraco no andar 250 e repetidos para a Máquina de Fusão.
local function lateGame(player)
	local inventory = Inventory.BeginTest(player)
	inventory.xp = 15000 -- nível 52, o de quem chega ao fim
	inventory.credits = 1e30
	for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
	inventory.relics.TerraNova = 1
	for _, planet in ipairs(Config.Planets) do inventory.relics[planet.Id] = 1 end
	inventory.pitBest = 250
	local tools = {}
	for id, upgrade in pairs(Config.Upgrades) do
		if upgrade.Kind == "Tool" then table.insert(tools, { Id = id, Power = upgrade.Power }) end
	end
	table.sort(tools, function(a, b) return a.Power < b.Power end)
	for _, tool in ipairs(tools) do inventory:Purchase(tool.Id) end
	local best
	for _, backpack in ipairs(Config.Backpacks) do
		if inventory:BuyBackpack(backpack.Id) and (not best or backpack.Capacity > best.Capacity) then best = backpack end
	end
	if best then inventory:EquipBackpack(best.Id, true) end
	for index, mission in ipairs(Config.Missions) do
		if mission.Id == "Pit260" then inventory.missionIndex, inventory.missionProgress = index, 0 end
	end
	inventory.toolLevel = #Config.Reinforce.Costs
	inventory.trainingPower = 1e30 -- vale até o limite da mochila
	local pets = table.clone(Config.Pets)
	table.sort(pets, function(a, b) return a.Bonus > b.Bonus end)
	table.clear(inventory.equippedPets)
	for index = 1, math.min(8, #pets) do
		inventory.ownedPets[pets[index].Id] = true
		inventory:EquipPet(pets[index].Id)
	end
	-- Três fusões prontas (o melhor pet vai até Cristal) e uma pela metade.
	inventory.petCopies = { [pets[1].Id] = 10, [pets[2].Id] = 5, [pets[3].Id] = 3 }
	-- Renascimentos até a força dar conta do trecho final.
	while inventory:PitLevel() < 265 and inventory.rebirths < 60 do inventory.rebirths += 1 end
	inventory.credits = Config.Upgrades[tools[#tools].Id].Price
	player:SetAttribute("EquippedPet", inventory.equippedPets[1])
	Inventory.Publish(player)
end

local ACTIONS = {
	Status = function(player)
		return { Errors = count, List = errors, Save = DataService.IsAvailable(), Borrowed = Inventory.IsTesting(player) }
	end,
	Visit = function(player, place) return Inventory.PlaceForTest(player, place) end,
	Late = function(player) lateGame(player) return true end,
	Back = function(player) return Inventory.EndTest(player) end,
}

local remote = Instance.new("RemoteFunction")
remote.Name = "StudioCheck"
remote.OnServerInvoke = function(player, action, argument)
	local run = ACTIONS[action]
	if not run or not Inventory.IsReady(player) then return nil end
	return run(player, argument)
end
remote.Parent = ReplicatedStorage
