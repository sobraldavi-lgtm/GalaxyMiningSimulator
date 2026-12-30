-- Top 50 em todos os mundos: lista global com 60 jogadores gravados, ordem, corte no
-- 50º, quadros presos à praça do planeta atual, prompt do terminal e janela.
Sim.stores = {}
local DSS = game:GetService("DataStoreService")
local function store(name) return DSS:GetOrderedDataStore("GalaxyTop_" .. name .. "_Studio") end
local HERO = { "Pedro Mina", "Lia Cometa", "Caio 67", "Bia Coxinha", "Davi Broca", "Nina Pixel", "Theo Lunar", "Duda Pato", "Igor Turbo", "Malu Pedrada" }
for i = 1, 60 do
	local id = 7000 + i
	Sim.names[id] = HERO[(i - 1) % 10 + 1] .. (i > 10 and " " .. (i - 1) // 10 + 1 or "")
	store("Lifetime"):SetAsync(tostring(id), math.floor(9.4e12 / i ^ 2.2))
	if i <= 24 then store("Rebirths"):SetAsync(tostring(id), 25 - i) end
	if i <= 30 then store("Depth"):SetAsync(tostring(id), 330 - i * 3) end
	if i <= 12 then store("Daily_" .. os.time() // 86400):SetAsync(tostring(id), 2650 - i * 137) end
	if i <= 58 then store("PlayTime"):SetAsync(tostring(id), 900000 - i * 13217) end
end
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") or gui:GetAttribute("GalaxyTutorialOpen") do Sim.step() end
gui:SetAttribute("GalaxyMenuOpen", false)
Sim.run(2)

local json = game:GetService("HttpService")
local data = RS.LeaderboardData
local rich = json:JSONDecode(data:GetAttribute("Lifetime"))
assert(#rich == 50 and rich[1].U == 7001 and rich[1].V > rich[2].V and rich[50].U == 7050, "Top 50 de Créditos errado")
local played = json:JSONDecode(data:GetAttribute("PlayTime"))
assert(#played == 50 and played[1].V == 886783 and played[1].V > played[2].V, "Mais tempo de jogo deveria começar por quem jogou mais")
local deep = json:JSONDecode(data:GetAttribute("Depth"))
assert(#deep == 30 and deep[1].U == 7001 and deep[1].V == 327, "Mais fundo deveria começar pelo andar mais fundo")
assert(#json:JSONDecode(data:GetAttribute("Rebirths")) == 24 and data:GetAttribute("Global") == true)

-- Um jogador do servidor passa todo mundo: entra com o valor ao vivo.
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.lifetimeCredits, inventory.rebirths, inventory.playSeconds = 9.6e12 // 1, 3, 1000000
Inventory.Publish(player, "", "info")
Sim.run(91)
assert(json:JSONDecode(data:GetAttribute("Lifetime"))[1].U == player.UserId, "valor ao vivo não entrou na lista")
local live = json:JSONDecode(data:GetAttribute("PlayTime"))[1]
assert(live.U == player.UserId and live.V > 1000000, "o tempo ao vivo não entrou na lista")

-- Com todas as áreas abertas, para o servidor não mandar de volta a Terra Nova.
inventory.credits, inventory.xp = 5e15, 1e8
for _, guardian in ipairs(Config.Guardians) do inventory.relics[guardian.Id] = 1 end
inventory.pitBest = 300 -- as licenças também pedem o andar do Buraco
for _, zone in ipairs(Config.Zones) do
	if zone.Price > 0 then assert(inventory:UnlockZone(zone.Id)) end
end
for _, planet in ipairs(Config.Planets) do
	local home = planet.Id == "TerraNova"
	local world = home and workspace.TerraNova or workspace.Planets[planet.Id]
	local plaza = world.Ranking
	local terminal = plaza.Terminal
	local out = terminal.CFrame.LookVector * Vector3.new(1, 0, 1)
	player.Character:PivotTo(CFrame.lookAt(terminal.Position + out * 6 + Vector3.new(0, 1.8, 0), terminal.Position + Vector3.new(0, 1.8, 0)))
	player:SetAttribute("CurrentPlanet", planet.Id)
	Sim.run(1.2)
	for _, category in ipairs(Config.Ranking.Categories) do
		-- "Mais fundo" fica na placa do Buraco e o desafio do dia só na janela; os outros três, na praça.
		if category.Daily then continue end
		local deep = category.Id == "Depth"
		local surface = deep and gui.PitRecords or gui["Top50" .. category.Id]
		assert(surface.Adornee == (deep and world.Pit.RecordBoard or plaza["Board" .. category.Id]), planet.Id .. ": quadro " .. category.Id .. " fora da praça")
	end
	local prompt = terminal:FindFirstChild("OpenRanking")
	assert(prompt, planet.Id .. ": terminal sem prompt")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(terminal.Position + out * 24 + terminal.CFrame.RightVector * 9 + Vector3.new(0, 6, 0), terminal.Position + Vector3.new(0, 7, 0))
	Sim.shot("top50-" .. planet.Id)
	print(planet.Id .. ": quatro quadros, terminal e prompt no lugar")
end

-- Janela: abre pelo terminal, tem as cinco abas e as 50 linhas.
Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, workspace.Planets.Brainrot.Ranking.Terminal.OpenRanking, player)
Sim.run(0.8)
local window
for _, item in ipairs(gui:GetDescendants()) do
	if item:IsA("TextLabel") and item.Text == "Top 50 global" then window = item:FindFirstAncestor("Window") end
end
assert(window and gui:GetAttribute("GalaxyMenuOpen"), "a janela não abriu")
local content = window.Body.Content
assert(content:FindFirstChild("Rank50") and not content:FindFirstChild("Rank51"), "faltam linhas na janela")
Sim.shot("top50-janela")
Sim.fire(window.Body.Tabs["Mais tempo de jogo"].Activated)
Sim.run(0.4)
assert(window.Body.Content.Rank50.Visible)
Sim.shot("top50-janela-tempo")
Sim.fire(window.Body.Tabs["Mais fundo"].Activated)
Sim.run(0.4)
assert(window.Body.Content.Rank30.Visible and not window.Body.Content:FindFirstChild("Rank40"), "a aba Mais fundo não mostra os recordes")
Sim.shot("top50-janela-fundo")
Sim.fire(window.Body.Tabs["Desafio do dia"].Activated)
Sim.run(0.4)
assert(window.Body.Content.Rank12.Visible and not window.Body.Content:FindFirstChild("Rank20"), "a aba Desafio do dia não mostra o ranking de hoje")
Sim.shot("top50-janela-dia")
print("janela: cinco abas e 50 linhas")
