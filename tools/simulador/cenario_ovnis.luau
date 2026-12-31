-- Três OVNIs de pets em cada mundo e tela limpa: o ovo se abre na própria nave (painel ao lado
-- do ovo, teclas de abrir 1 e 3), a loja não vende ovo, a linha laranja leva ao OVNI certo (de
-- nave, se for em outro mundo) e nada fica em cima de nada na HUD.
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

-- ---------- Preparação (os 33 OVNIs, um a um, ficam em cenario_ovnis_mundos) ----------
local PetShips = require(RS.Shared.PetShips)
for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
inventory.credits = 1e18
Inventory.Publish(player)
local function stand(position)
	player.Character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	Sim.run(0.6)
end
local function beside(terminal, studs)
	stand(terminal.Position + terminal.CFrame.LookVector * studs)
end
local prompts = game:GetService("ProximityPromptService")
local function show(terminal, signal, kind)
	for _, name in ipairs({ "OpenPets", "OpenPetsMany" }) do Sim.fire(prompts[signal], terminal[name], kind) end
end
local function hatch(egg, name)
	local before = inventory.credits
	Sim.fire(PetShips.terminal(workspace, egg)[name or "OpenPets"].Triggered, player)
	Sim.run(1.3) -- o servidor aceita uma abertura a cada 1,2 s
	return (before - inventory.credits) / egg.Price
end
local guide = player.GalaxyGuideTarget
-- ---------- A loja não tem mais aba de ovos ----------
gui:SetAttribute("GalaxyShopRequest", os.clock())
Sim.run(0.6)
local shop = gui:FindFirstChild("GalaxyShop")
assert(gui:GetAttribute("GalaxyShopOpen"), "a loja não abriu")
for _, egg in ipairs(Config.Eggs) do assert(not shop:FindFirstChild(egg.Id, true), egg.Id .. " ainda está na loja") end
for _, object in ipairs(shop:GetDescendants()) do
	assert(not (object:IsA("TextLabel") and object.Text == "Ovos"), "a loja ainda tem a aba Ovos")
end
Sim.fire(shop:FindFirstChild("Close", true).Activated)
Sim.run(0.6)
assert(not gui:GetAttribute("GalaxyShopOpen"), "a loja não fechou")

-- ---------- O ovo se abre na nave: painel, teclas e preço ----------
for number, id in ipairs({ "TerraNova", "Vulkar", "Brainrot" }) do
	player:SetAttribute("CurrentPlanet", id)
	local ship = Config.PetShips[number].Id
	local egg = PetShips.sold(Config, id, ship)
	local terminal = PetShips.terminal(workspace, egg)
	beside(terminal, 5)
	Sim.run(1.2)
	assert(workspace.GalaxyEggs:FindFirstChild(egg.Id), id .. ": o ovo desenhado não está no feixe")
	assert(#workspace.GalaxyEggs:GetChildren() == 3, id .. ": só os três ovos deste mundo ficam desenhados")
	assert(terminal.Parent.Egg.Transparency == 1, id .. ": a peça simples do ovo ficou por baixo")
	show(terminal, "PromptShown", number == 3 and Enum.ProximityPromptInputType.Touch or Enum.ProximityPromptInputType.Keyboard)
	Inventory.Publish(player)
	Sim.run(1)
	local panel = gui["GalaxyEgg" .. egg.Id]
	assert(panel.Enabled and panel.Adornee == terminal.Parent.Egg, id .. ": o painel não apareceu no ovo")
	assert(not gui:GetAttribute("GalaxyShopOpen"), id .. ": o OVNI abriu um menu")
	assert(panel:FindFirstChild("EggName", true).Text == egg.Name, id .. ": nome do ovo no painel")
	for _, entry in ipairs(egg.Odds) do
		assert(panel:FindFirstChild(entry[1], true).Chance.Text == entry[2] .. "%", id .. ": chance de " .. entry[1])
	end
	local one, many = panel:FindFirstChild("Key1", true), panel:FindFirstChild("Key" .. Config.MultiOpen, true)
	-- Quantos ovos o toque pagou: pet repetido devolve metade, então conta entre 0,5 e 1 por ovo.
	inventory.credits = egg.Price * 100
	local function tap(key, amount)
		local before = inventory.credits
		Sim.fire(key.MouseButton1Down) Sim.fire(key.MouseButton1Up)
		Sim.run(1.3)
		local paid = (before - inventory.credits) / egg.Price
		assert(paid >= amount * 0.5 and paid <= amount, id .. ": a tecla de abrir " .. amount .. " cobrou " .. paid .. " ovos")
	end
	tap(one, 1)
	tap(many, Config.MultiOpen)
	-- Sem Créditos: as teclas ficam cinza e nada é cobrado.
	local purse = inventory.credits
	inventory.credits = egg.Price - 1
	Inventory.Publish(player)
	Sim.run(0.3)
	local gray = one:FindFirstChild("Face", true).BackgroundColor3
	assert(hatch(egg) == 0, id .. ": abriu sem saldo")
	inventory.credits = purse
	Inventory.Publish(player)
	Sim.run(0.3)
	assert(one:FindFirstChild("Face", true).BackgroundColor3 ~= gray, id .. ": a tecla não mostra que falta saldo")
	show(terminal, "PromptHidden")
	Sim.run(0.2)
	assert(not panel.Enabled, id .. ": o painel não sumiu ao sair de perto")
	print("No OVNI de " .. id .. ": " .. egg.Name .. ", " .. #egg.Odds .. " bichos no painel, abre 1 e " .. Config.MultiOpen)
end

-- ---------- Ovo de outro mundo: nave primeiro, depois o OVNI ----------
player:SetAttribute("CurrentPlanet", "TerraNova")
stand(Vector3.new(0, 2, 20))
-- Falta o Don Sessentassete: no álbum (Mochila, aba Pets), tocar nele mostra o caminho.
inventory.ownedPets.SixSeven = nil
Inventory.Publish(player)
gui:SetAttribute("GalaxyMenuRequest", "Mochila")
Sim.run(0.6)
local function click(screen, label)
	for _, object in ipairs(screen:GetDescendants()) do
		if object:IsA("TextLabel") and object.Text == label or object:IsA("TextButton") and object.Text == label then
			local button = object:IsA("TextButton") and object or object:FindFirstAncestorWhichIsA("GuiButton")
			if button then Sim.fire(button.Activated) Sim.run(0.6) return true end
		end
	end
	return false
end
assert(click(gui, "Pets"), "aba Pets da Mochila")
assert(click(gui, "Ovo 67, 4%"), "o álbum diz o melhor ovo do Don Sessentassete")
gui:SetAttribute("GalaxyMenuRequest", nil)
assert(guide.Value == workspace.TerraNova.Hangar.Terminal, "ovo de Brainrot em Terra Nova: a linha vai à nave")
assert(tostring(guide:GetAttribute("Label")):find("OVNI grande de Brainrot", 1, true), "o aviso diz o OVNI e o mundo")
player:SetAttribute("CurrentPlanet", "Brainrot")
stand(workspace.Planets.Brainrot.ArrivalPad.Position)
Sim.run(2)
assert(guide.Value == workspace.Planets.Brainrot.PetShopBig.Terminal, "chegando a Brainrot, a linha segue até o OVNI")
-- A licença continua valendo: sem ela, o ovo não abre nem ao lado do OVNI.
inventory.zones.Brainrot = nil
beside(workspace.Planets.Brainrot.PetShopBig.Terminal, 5)
assert(hatch(PetShips.egg(Config, "Egg67")) == 0, "Ovo 67 abriu sem a licença")
inventory.zones.Brainrot = true

-- ---------- Missões de pet: a linha vai ao OVNI que resolve ----------
local marker = gui.GalaxyGuideMarker
local function missionTarget(id, world, position)
	for index, mission in ipairs(Config.Missions) do
		if mission.Id == id then inventory.missionIndex, inventory.missionProgress = index, 0 end
	end
	player:SetAttribute("CurrentPlanet", world)
	stand(position)
	guide.Value = nil
	Inventory.Publish(player)
	Sim.run(1.5)
	return marker.Enabled and marker.Adornee or nil
end
local pads = workspace.Planets
assert(missionTarget("AlienFriend", "TerraNova", Vector3.new(0, 2, 20)) == workspace.TerraNova.PetShopSmall.Terminal, "primeiro ovo: OVNI pequeno de Terra Nova")
assert(missionTarget("MidNebulon", "Nebulon", pads.Nebulon.ArrivalPad.Position) == pads.Nebulon.PetShop.Terminal, "Ovo Prismático: OVNI médio de Nebulon")
assert(missionTarget("MidNebulon", "Vulkar", pads.Vulkar.ArrivalPad.Position + Vector3.new(40, 0, 40)) == pads.Vulkar.ShipTerminal, "de Vulkar, primeiro a nave")
assert(missionTarget("MidRecreio", "Recreio", pads.Recreio.ArrivalPad.Position) == pads.Recreio.PetShopSmall.Terminal, "repetidos: o ovo mais barato daqui")
print("Missões de pet: a linha leva ao OVNI certo, e à nave quando ele fica em outro mundo")
print("OVNIs e tela limpa: OK")
