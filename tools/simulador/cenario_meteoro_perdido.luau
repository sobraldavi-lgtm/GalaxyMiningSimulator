-- Ninguém quebra o meteoro: ele esfria no tempo certo, não paga nada e a contagem volta.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local Config = require(game:GetService("ReplicatedStorage").Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
local site = workspace.TerraNova.MeteorSite
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
while site:GetAttribute("State") ~= "landed" do Sim.step() end
local empty = workspace.Planets.Vulkar.MeteorSite
assert(empty:GetAttribute("State") == "gone" and not empty:FindFirstChild("Meteor"), "caiu meteoro em planeta sem jogadores")
local landed, credits = Sim.now, Inventory.GetInventory(player).credits
while site:GetAttribute("State") == "landed" do Sim.step() end
assert(math.abs(Sim.now - landed - Config.Meteor.Duration) < 2, "duração errada: " .. Sim.now - landed)
Sim.run(0.5)
assert(site:GetAttribute("State") == "gone" and not site:FindFirstChild("Meteor"), "o meteoro não esfriou")
assert(not workspace.GalaxyMeteorFx:FindFirstChild("MeteorArt"), "a arte da pedra ficou no mapa")
assert(not gui.GalaxyMeteor.MeteorStrip.Visible, "a faixa ficou na tela")
assert(Inventory.GetInventory(player).credits == credits, "meteoro perdido não paga")
Sim.run(5)
assert(site:GetAttribute("State") == "idle", "a contagem não recomeçou")
