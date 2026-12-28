-- Plantas novas: em cada planeta, minera os nove depósitos, vende no balcão e
-- confere para onde o guia aponta em cada missão da segunda parte da campanha.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") or gui:GetAttribute("GalaxyTutorialOpen") do Sim.step() end
Sim.run(1)
gui:SetAttribute("GalaxyMenuOpen", false)
local root = player.Character.HumanoidRootPart
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
local last
RS.MiningRequest.OnClientEvent:Connect(function(result) last = result end)

-- Guia por missão, ainda em Terra Nova e sem Créditos nem áreas.
local marker = gui.GalaxyGuideMarker
local function guide(id)
	for index, mission in ipairs(Config.Missions) do if mission.Id == id then inventory.missionIndex = index end end
	inventory.missionProgress = 0
	inventory:FillContracts(function() return 0 end)
	Inventory.Publish(player, "", "info")
	Sim.run(0.4)
	assert(marker.Enabled and marker.Adornee, "guia apagado na missão " .. id)
	return marker.Adornee
end
player.Character:PivotTo(CFrame.new(0, 3.4, 20))
for _, id in ipairs({ "FirstContact", "FirstSale", "GoldVein", "EastMines", "StarFall", "ToVulkar" }) do
	print("guia " .. id .. ": " .. guide(id):GetFullName())
end
inventory.credits, inventory.xp = 1e13, 1e7
assert(guide("EastMines").Name == "AccessTerminal", "com nível e Créditos o guia deveria ir ao terminal da área")
for _, id in ipairs({ "East", "West", "Vulkar", "Cryon", "Nebulon", "Lanchonia", "Banhonia", "Recreio", "Brainrot" }) do
	local ok, message = inventory:UnlockZone(id)
	assert(ok, message)
end
inventory.power, inventory.capacity = 1e12, 1e6
Inventory.Publish(player, "", "info")

for _, planet in ipairs(Config.Planets) do
	if planet.Id ~= "TerraNova" then
		local world = workspace.Planets[planet.Id]
		player:SetAttribute("CurrentPlanet", planet.Id)
		player.Character:PivotTo(CFrame.new(world.ArrivalPad.Position + Vector3.new(0, 3.6, 0)))
		Sim.run(1)
		assert(player:GetAttribute("CurrentPlanet") == planet.Id, "voltou de " .. planet.Id)
		local mined = 0
		for _, folder in ipairs(world.OreDeposits:GetChildren()) do
			for index = 0, 2 do
				local base = folder["Base" .. index]
				local out = (world.ArrivalPad.Position - base.Position) * Vector3.new(1, 0, 1)
				player.Character:PivotTo(CFrame.lookAt(base.Position + out.Unit * 8 + Vector3.new(0, 1.5, 0), base.Position))
				last = nil
				RS.MiningRequest:FireServer("Hit", base)
				Sim.run(0.25)
				assert(last and last.Remaining == 0, planet.Id .. "/" .. folder.Name .. index .. ": " .. tostring(last and last.Message))
				mined += 1
			end
		end
		local counter = world.SaleStation.Counter
		player.Character:PivotTo(CFrame.new(counter.Position + Vector3.new(4, 1.5, 4)))
		local before = inventory.credits
		Sim.fire(counter.SellMinerals.Triggered, player)
		Sim.run(0.4)
		assert(inventory.credits > before and inventory.weight == 0, "venda não funcionou em " .. planet.Id)
		print(planet.Id .. ": " .. mined .. " depósitos minerados e carga vendida")
	end
end
