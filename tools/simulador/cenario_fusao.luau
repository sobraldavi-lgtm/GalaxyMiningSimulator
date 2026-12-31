-- Máquina de Fusão: uma em cada mundo, usada no próprio mapa. Cinco repetidos viram um nível do
-- pet (servidor real), os pratos giram com os repetidos guardados, o painel diz quanto falta e o
-- álbum, o ovo, a linha laranja e os companheiros mostram o nível.
Sim.viewport = Vector2.new(1593, 701)
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local Config = require(RS.Shared.MiningConfig)
local PetFusion = require(RS.Shared.PetFusion)
local COPIES = Config.PetFusion.Copies
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
local petById = {}
for _, pet in ipairs(Config.Pets) do petById[pet.Id] = pet end
local function machine(id) return (id == "TerraNova" and workspace.TerraNova or workspace.Planets[id]).FusionMachine end
local function beside(terminal, studs)
	player.Character:PivotTo(CFrame.new(terminal.Position + terminal.CFrame.LookVector * studs + Vector3.new(0, 3, 0)))
	Sim.run(0.4)
end

-- ---------- Uma por mundo: o servidor funde ali, e só ali perto ----------
for number, planet in ipairs(Config.Planets) do
	local id, pet = planet.Id, Config.Pets[number]
	local terminal = machine(id).Terminal
	inventory.ownedPets[pet.Id], inventory.petCopies[pet.Id] = true, COPIES
	player:SetAttribute("CurrentPlanet", id)
	beside(terminal, 60)
	Sim.fire(terminal.FusePets.Triggered, player)
	assert(not inventory.petLevels[pet.Id], id .. ": fundiu a 60 studs da máquina")
	-- Caminho livre do balcão para fora: ninguém fica preso atrás do cenário.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, machine(id) }
	local from = terminal.Position + Vector3.new(0, 1, 0)
	local hit = workspace:Raycast(from, terminal.CFrame.LookVector * 12, params)
	assert(not hit, id .. ": " .. (hit and hit.Instance:GetFullName() or "") .. " na frente da máquina")
	beside(terminal, 5)
	Sim.fire(terminal.FusePets.Triggered, player)
	assert(inventory.petLevels[pet.Id] == 1 and not inventory.petCopies[pet.Id], id .. ": a máquina não fundiu")
	inventory.petCopies[pet.Id] = COPIES
	Sim.fire(terminal.FusePets.Triggered, player)
	assert(inventory.petLevels[pet.Id] == 1, id .. ": fundiu duas vezes no mesmo instante")
	inventory.petCopies[pet.Id] = nil
	Sim.run(2.2)
end
print("Uma máquina em cada um dos " .. #Config.Planets .. " mundos; cinco repetidos viram um nível, só de perto")

-- ---------- Pratos, painel e animação ----------
local prompts = game:GetService("ProximityPromptService")
for _, id in ipairs({ "Lumini", "Rokko" }) do inventory.petLevels[id] = nil end
inventory.petCopies.Rokko = 3
player:SetAttribute("CurrentPlanet", "TerraNova")
local terminal = machine("TerraNova").Terminal
beside(terminal, 5)
Inventory.Publish(player)
Sim.run(1.5)
local stage = workspace.GalaxyFusion
local function guests()
	local count = 0
	for _, child in ipairs(stage:GetChildren()) do if child:IsA("Model") then count += 1 end end
	return count
end
assert(guests() == 3, "três repetidos, três bichos nos pratos: " .. guests())
Sim.fire(prompts.PromptShown, terminal.FusePets, Enum.ProximityPromptInputType.Keyboard)
Sim.run(0.5)
local panel = gui.GalaxyFusion
local key = panel:FindFirstChild("KeyFuse", true)
local function read(name) return panel:FindFirstChild(name, true).Text end
local function says(value)
	for _, label in ipairs(panel:GetDescendants()) do
		if label:IsA("TextLabel") and label.Text:find(value, 1, true) then return true end
	end
	return false
end
assert(panel.Enabled and panel.Adornee == machine("TerraNova").Chamber, "o painel fica na máquina")
assert(not gui:GetAttribute("GalaxyMenuOpen"), "a máquina abriu um menu")
assert(read("Copies") == "3/5" and says("faltam 2 repetidos"), "o painel diz quanto falta")
assert(says("Corgi de Ouro") and says("+15%") and says("+19%"), "o painel mostra antes e depois")
Sim.fire(key.MouseButton1Down) Sim.fire(key.MouseButton1Up)
Sim.run(0.3)
assert(inventory.petCopies.Rokko == 3 and not gui:GetAttribute("GalaxyHatching"), "sem cinco repetidos, a tecla não gasta nada")
Sim.run(2)
inventory.petCopies.Rokko = COPIES + 1
inventory.equippedPets = { "Rokko" }
Inventory.Publish(player)
Sim.run(0.5)
assert(guests() == COPIES and read("Copies") == "5/5", "cinco pratos cheios")
Sim.fire(key.MouseButton1Down) Sim.fire(key.MouseButton1Up)
Sim.run(0.5)
assert(inventory.petLevels.Rokko == 1 and inventory.petCopies.Rokko == 1, "a tecla funde e sobra um")
assert(gui:GetAttribute("GalaxyHatching") and says("Fundindo"), "a fusão anima antes de contar")
Sim.run(1.3)
assert(guests() == 1 and says("Corgi de Ouro!"), "o pet novo aparece sozinho na câmara")
Sim.run(1.5)
assert(not gui:GetAttribute("GalaxyHatching"), "a fusão não segura os outros avisos")
Sim.run(5)
assert(guests() == 1 and says("faltam 4 repetidos"), "depois, a máquina volta ao próximo")
assert(machine("TerraNova").Chamber.Transparency < 0.8, "o vidro da câmara volta")
local levels = string.split(player:GetAttribute("PetLevels"), ",")
local place = table.find(string.split(player:GetAttribute("EquippedPets"), ","), "Rokko")
assert(place and levels[place] == "1", "todos os clientes recebem o nível do pet")
local companion = workspace.GalaxyPets:FindFirstChild(player.Name .. "_Corgi")
local tag = companion and companion:FindFirstChild("NameTag", true)
assert(tag and tag:FindFirstChildWhichIsA("TextLabel").Text == "Corgi de Ouro", "o companheiro aparece como Corgi de Ouro")
Sim.fire(prompts.PromptHidden, terminal.FusePets)
Sim.run(0.2)
assert(not panel.Enabled, "o painel some ao sair de perto")

-- Sem movimento: o resultado vem na hora, sem giro.
gui:SetAttribute("GalaxyReduceMotion", true)
inventory.petCopies.Rokko = COPIES
Inventory.Publish(player)
Sim.run(0.5)
Sim.fire(terminal.FusePets.Triggered, player)
Sim.run(0.3)
assert(inventory.petLevels.Rokko == 2 and guests() == 1, "movimento reduzido: resultado direto")
Sim.run(5)
gui:SetAttribute("GalaxyReduceMotion", false)
print("Máquina: pratos, painel, animação e companheiro mostram o nível")

-- ---------- Ovo, álbum e linha laranja ----------
local function appears(root, value)
	for _, object in ipairs(root:GetDescendants()) do
		if object:IsA("TextLabel") and object.Text == value then
			local shown, node = true, object
			while node and node ~= gui do
				if node:IsA("GuiObject") and not node.Visible or node:IsA("LayerCollector") and not node.Enabled then shown = false end
				node = node.Parent
			end
			if shown then return true end
		end
	end
	return false
end
inventory.petCopies.Lumini = COPIES - 1
for id in pairs(inventory.ownedPets) do if id ~= "Lumini" and id ~= "Rokko" then inventory.ownedPets[id] = nil end end
Inventory.Publish(player, nil, nil, { Hatches = { { Egg = "StarEgg", PetId = "Lumini", Duplicate = true, Refund = 37, Copied = true, Copies = 4, Level = 0 } } })
local found = false
for _ = 1, 40 do
	Sim.run(0.1)
	found = found or appears(gui, "Repetido 4 de 5 para a fusão")
end
assert(found, "o ovo diz quantos repetidos já há")
Sim.run(4)
inventory.petCopies.Lumini = COPIES
Inventory.Publish(player)
gui:SetAttribute("GalaxyMenuRequest", "Mochila")
Sim.run(0.6)
local function click(label)
	for _, object in ipairs(gui:GetDescendants()) do
		if (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text == label then
			local button = object:IsA("TextButton") and object or object:FindFirstAncestorWhichIsA("GuiButton")
			if button then Sim.fire(button.Activated) Sim.run(0.6) return true end
		end
	end
	return false
end
assert(click("Pets"), "aba Pets da Mochila")
assert(appears(gui, "Corgi de Cristal"), "o álbum mostra o nível no nome")
assert(appears(gui, "DÁ PARA FUNDIR"), "o álbum avisa que já dá para fundir")
beside(terminal, 60)
assert(click("Ir à Máquina de Fusão"), "botão da máquina no álbum")
gui:SetAttribute("GalaxyMenuRequest", nil)
local guide, marker = player.GalaxyGuideTarget, gui.GalaxyGuideMarker
assert(guide.Value == terminal, "a linha laranja vai à máquina")
local recreio = workspace.Planets.Recreio
local function missionTarget(copies)
	for index, mission in ipairs(Config.Missions) do
		if mission.Id == "MidRecreio" then inventory.missionIndex, inventory.missionProgress = index, 0 end
	end
	inventory.petLevels, inventory.petCopies = {}, { Lumini = copies }
	player:SetAttribute("CurrentPlanet", "Recreio")
	player.Character:PivotTo(CFrame.new(recreio.ArrivalPad.Position + Vector3.new(0, 4, 0)))
	guide.Value = nil
	Inventory.Publish(player)
	Sim.run(1.5)
	return marker.Enabled and marker.Adornee or nil
end
assert(missionTarget(2) == recreio.PetShopSmall.Terminal, "faltam repetidos: o ovo mais barato daqui")
assert(missionTarget(COPIES) == recreio.FusionMachine.Terminal, "cinco repetidos: a linha vai à máquina")
beside(recreio.FusionMachine.Terminal, 5)
Sim.run(2)
local index = inventory.missionIndex
Sim.fire(recreio.FusionMachine.Terminal.FusePets.Triggered, player)
Sim.run(0.3)
assert(inventory.missionIndex > index, "a fusão conclui a missão Aluno repetente")
print("Máquina de Fusão: OK")
