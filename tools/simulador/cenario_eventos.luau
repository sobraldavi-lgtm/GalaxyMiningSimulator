-- Posto de venda a 90%, veio dourado e meteoro quebrado por um jogador, com
-- os scripts reais de servidor e cliente.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
Sim.run(1)
local world = workspace.TerraNova
local site = world.MeteorSite
local root = player.Character.HumanoidRootPart
local state, lastHit
require(player.PlayerScripts:FindFirstChild("ClientState", true)).Subscribe(function(s) state = s end)
RS.MiningRequest.OnClientEvent:Connect(function(result) lastHit = result end)
local function go(from, to)
	player.Character:PivotTo(CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z)))
	Sim.followCamera(16, 8)
	Sim.run(0.3)
end
local function hit(piece)
	lastHit = nil
	RS.MiningRequest:FireServer("Hit", piece)
	Sim.run(0.25)
	return lastHit
end

-- Veio dourado: força o sorteio pela missão (missão 5 torna o próximo dourado).
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
for index, mission in ipairs(Config.Missions) do if mission.Id == "GoldVein" then inventory.missionIndex = index end end
local iron = world.OreDeposits.Iron
local base = iron.Base1
go(base.Position + Vector3.new(0, 2.5, 9), base.Position)
local gold
for _ = 1, 40 do
	local result = hit(base)
	if result and result.Gold then gold = result break end
end
assert(gold, "o depósito não ficou dourado na missão")
Sim.run(0.6)
Sim.shot("e1")
assert(player.GalaxyGoldVein.Value == base, "o guia não recebeu o veio dourado")
local before = inventory.credits
local paid
for _ = 1, 40 do
	local result = hit(base)
	if result and result.GoldCredits then paid = result.GoldCredits break end
end
assert(paid == Config.Ores.Iron.Value * Config.GoldVein.ValueFactor, "valor do veio dourado: " .. tostring(paid))
assert(inventory.credits >= before + paid, "o veio dourado não foi pago")
assert(Config.Missions[inventory.missionIndex].Id == "EastMines", "a missão do veio não terminou")
Sim.run(0.2)
Sim.shot("e2")

-- Posto da mina: 90% do preço, a poucos passos da mina.
local counter = world.SalePosts.PostEast.Counter
local cargo = 0
for id, amount in pairs(inventory.items) do cargo += Config.Ores[id].Value * amount end
assert(cargo > 0, "mochila vazia antes da venda")
go(counter.Position + Vector3.new(-6, 1.3, -6), counter.Position)
before = inventory.credits
Sim.fire(counter.SellMinerals.Triggered, player)
Sim.run(0.4)
local earned = inventory.credits - before
print(string.format("posto: carga de %d Cr vendida por %d", cargo, earned))
assert(earned == math.max(1, math.floor(cargo * Config.SalePost.Rate)), "o posto não pagou 90%")
Sim.shot("e3")

-- Meteoro: aviso, queda, golpes e prêmio.
local pad = site.Pad
local spot = pad.Position + Vector3.new(-9, 2.9, 9)
go(spot, pad.Position)
while site:GetAttribute("State") ~= "warning" do Sim.step() end
Sim.run(1)
Sim.shot("e4")
assert(gui.GalaxyMeteor.MeteorStrip.Visible, "faixa do meteoro não apareceu")
while site:GetAttribute("At") - workspace:GetServerTimeNow() > 0.35 do Sim.step() end
Sim.shot("e5")
while site:GetAttribute("State") ~= "landed" do Sim.step() end
Sim.run(0.5)
Sim.shot("e6")
local rock = site.Meteor
assert(rock.Position.Y - rock.Size.Y / 2 < pad.Position.Y, "a pedra ficou no ar")
assert(rock:GetAttribute("MaxHits") == Config.Meteor.Hits, "vida para um jogador")
player.Character:PivotTo(CFrame.new(pad.Position + Vector3.new(60, 3, 60)))
Sim.run(0.2)
local far = hit(rock)
assert(far and not far.Damage, "golpe de longe foi aceito")
go(spot, pad.Position)
local credits, fragments, blows = inventory.credits, inventory.fragments, 0
while rock.Parent and blows < 100 do
	hit(rock)
	blows += 1
	if blows == 30 then Sim.shot("e7") end
end
print("golpes até quebrar: " .. blows)
assert(blows == Config.Meteor.Hits, "o meteoro não quebrou em " .. Config.Meteor.Hits .. " golpes")
assert(inventory.credits > credits and inventory.fragments >= fragments + Config.Meteor.Fragments, "prêmio do meteoro não foi pago")
Sim.run(0.5)
Sim.shot("e8")
assert(site:GetAttribute("State") == "broken", "estado depois de quebrar")

Sim.run(6)
assert(site:GetAttribute("State") == "idle", "a contagem não recomeçou")
