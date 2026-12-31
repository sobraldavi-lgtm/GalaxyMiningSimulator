-- OVNI de pets em cada mundo e tela limpa: ovo abre em qualquer OVNI (e só perto de um),
-- a dica e o guia apontam para o do mundo atual e nada fica em cima de nada na HUD.
Sim.viewport = Vector2.new(1593, 701) -- janela do Studio de quem pediu a tela mais limpa
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local Config = require(RS.Shared.MiningConfig)
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()

-- ---------- HUD ----------
Inventory.Publish(player)
Sim.run(6)
local function boxes()
	local list = {}
	for _, path in ipairs({ { "GalaxyHUD", "Currencies" }, { "GalaxyHUD", "Navigation" }, { "GalaxyHUD", "NextGoal" },
		{ "GalaxyProgress", "Experience" }, { "GalaxyProgress", "MissionTracker" }, { "GalaxyRadar", "Radar" } }) do
		local screen = gui:FindFirstChild(path[1])
		local box = screen and screen:FindFirstChild(path[2])
		if box and box.Visible then table.insert(list, { path[2], box.AbsolutePosition, box.AbsoluteSize }) end
	end
	return list
end
local function apart()
	local list = boxes()
	for i, a in ipairs(list) do
		for j = i + 1, #list do
			local b = list[j]
			local crossX = math.min(a[2].X + a[3].X, b[2].X + b[3].X) - math.max(a[2].X, b[2].X)
			local crossY = math.min(a[2].Y + a[3].Y, b[2].Y + b[3].Y) - math.max(a[2].Y, b[2].Y)
			assert(crossX <= 1 or crossY <= 1, a[1] .. " em cima de " .. b[1])
		end
	end
	return list
end
local function keys()
	local count = 0
	for _, key in ipairs(gui.GalaxyHUD.Navigation.Keys:GetChildren()) do
		if key:IsA("GuiButton") and key.Visible then count += 1 end
	end
	return count
end
local covered = 0
for _, box in ipairs(apart()) do covered += box[3].X * box[3].Y end
covered = covered / (1593 * 701) * 100
assert(keys() == 4, "quatro teclas com o Menu fechado, e não " .. keys())
assert(covered < 9, string.format("painéis fixos cobrem %.1f%% da tela", covered))
Sim.fire(gui.GalaxyHUD.Navigation.Keys.Menu.Activated)
Sim.run(0.5)
assert(keys() == 11, "o Menu mostra as outras sete teclas")
apart()
Sim.fire(gui.GalaxyHUD.Navigation.Keys.Menu.Activated)
Sim.run(0.5)
assert(keys() == 4, "o Menu fecha")
local radar = gui.GalaxyRadar.Radar
assert(not radar.Visible, "radar começa desligado")
gui:SetAttribute("GalaxyShowRadar", true)
Sim.run(0.3)
assert(radar.Visible, "Ajustes liga o radar")
apart()
gui:SetAttribute("GalaxyShowRadar", false)
print(string.format("Tela: 4 teclas, painéis fixos em %.1f%% da área", covered))

-- ---------- Ovos em todos os mundos ----------
for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
inventory.credits = 1e18
Inventory.Publish(player)
local egg = Config.Eggs[1]
local remote = RS.InventoryState
local function stand(position)
	player.Character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	Sim.run(0.6)
end
local function hatch()
	local before = inventory.credits
	Sim.fireServer(remote, player, "HatchEgg", egg.Id)
	Sim.run(1.2)
	return inventory.credits < before
end
local worlds = { { "TerraNova", workspace.TerraNova } }
for _, planet in ipairs(Config.Planets) do
	if planet.Id ~= "TerraNova" then table.insert(worlds, { planet.Id, workspace.Planets:WaitForChild(planet.Id) }) end
end
assert(#worlds == 11, "onze mundos")
for _, world in ipairs(worlds) do
	local terminal = world[2].PetShop.Terminal
	local prompt = terminal:FindFirstChild("OpenPets")
	assert(prompt and prompt.MaxActivationDistance == 10, world[1] .. " sem o prompt dos pets")
	player:SetAttribute("CurrentPlanet", world[1])
	stand(terminal.Position + terminal.CFrame.LookVector * 5)
	assert(hatch(), world[1] .. ": o ovo não abriu ao lado do OVNI")
	stand(terminal.Position + terminal.CFrame.LookVector * 60)
	assert(not hatch(), world[1] .. ": o ovo abriu longe do OVNI")
end
print("Ovos: abrem ao lado do OVNI dos 11 mundos e são recusados a 60 studs")

-- ---------- O guia aponta para o OVNI daqui ----------
for _, id in ipairs({ "Vulkar", "Pijamia", "Brainrot" }) do
	local model = workspace.Planets[id]
	player:SetAttribute("CurrentPlanet", id)
	stand(model.ArrivalPad.Position)
	Inventory.Publish(player)
	Sim.run(1.5)
	-- Clicar num botão que manda aos pets: a linha laranja tem de ir ao OVNI daqui.
	gui:SetAttribute("GalaxyMenuRequest", "Mochila#" .. id)
	Sim.run(0.8)
	local function press(label)
		for _, object in ipairs(gui.GalaxyHUD:GetDescendants()) do
			if object:IsA("TextLabel") and object.Text == label then
				local button = object:FindFirstAncestorWhichIsA("GuiButton")
				if button then Sim.fire(button.Activated) Sim.run(0.5) return true end
			end
		end
		return false
	end
	assert(press("Pets"), "aba Pets da mochila")
	assert(press("Ir ao OVNI de resgate"), "botão do OVNI")
	-- O prompt abre a loja na aba de ovos.
	Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, model.PetShop.Terminal.OpenPets, player)
	Sim.run(0.8)
	local shop = gui:FindFirstChild("GalaxyShop")
	assert(shop and gui:GetAttribute("GalaxyShopOpen"), id .. ": a loja não abriu pelo OVNI")
	-- (A rolagem até os ovos daqui depende do UIListLayout de verdade: conferir no Studio.)
	if id == "Vulkar" then Sim.shot("ovos") end
	gui:SetAttribute("GalaxyMenuRequest", nil)
	Sim.fire(shop:FindFirstChild("Close", true).Activated)
	Sim.run(0.5)
	assert(gui.GalaxyGuideTarget.Value == model.PetShop.Terminal, id .. ": o guia deveria apontar para o OVNI daqui")
	print("Guia em " .. id .. ": " .. tostring(gui.GalaxyGuideTarget:GetAttribute("Label")))
end
print("OVNIs e tela limpa: OK")
