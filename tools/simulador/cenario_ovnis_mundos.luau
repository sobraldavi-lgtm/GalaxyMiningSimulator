-- 33 OVNIs em 11 mundos, um a um: as duas teclas e a placa dizem o ovo certo, o ovo só abre ali, o do
-- vizinho é recusado, e nada do cenário fica no caminho.
-- PARTE=1/3, 2/3 e 3/3 dividem os mundos para rodar ao mesmo tempo.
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

-- ---------- Um ovo por OVNI, nos onze mundos ----------
local PetShips = require(RS.Shared.PetShips)
for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
inventory.credits = 1e18
Inventory.Publish(player)
local function stand(position)
	player.Character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	Sim.run(0.2)
end
local function beside(terminal, studs)
	stand(terminal.Position + terminal.CFrame.LookVector * studs)
end
local function hatch(egg)
	local before = inventory.credits
	Sim.fire(PetShips.terminal(workspace, egg).OpenPets.Triggered, player)
	Sim.run(1.25) -- o servidor aceita um ovo a cada 1,2 s
	return inventory.credits < before
end
-- Peças do cenário dentro da nave ou em cima da plataforma atrapalhariam quem chega.
local function crowded(model, ship, radius)
	local center = (ship.Terminal.CFrame * CFrame.new(0, 0, radius * 0.8)).Position
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and not part:IsDescendantOf(ship) and part.Transparency < 1 and part.Position.Y > 1.2 and part.Position.Y < 16
			and Vector2.new(part.Position.X - center.X, part.Position.Z - center.Z).Magnitude < radius then return part:GetFullName() end
	end
	return nil
end
local sold, worlds = 0, 0
for number, planet in ipairs(Config.Planets) do
	if (number - 1) % PARTES + 1 ~= PARTE then continue end
	worlds += 1
	local model = PetShips.model(workspace, planet.Id)
	player:SetAttribute("CurrentPlanet", planet.Id)
	for index, ship in ipairs(Config.PetShips) do
		local egg = PetShips.sold(Config, planet.Id, ship.Id)
		local other = PetShips.sold(Config, planet.Id, Config.PetShips[index % 3 + 1].Id)
		local terminal = PetShips.terminal(workspace, egg)
		local one, many = terminal and terminal:FindFirstChild("OpenPets"), terminal and terminal:FindFirstChild("OpenPetsMany")
		assert(one and many and one.KeyboardKeyCode ~= many.KeyboardKeyCode, planet.Id .. "/" .. ship.Id .. " sem as duas teclas do ovo")
		assert(one.ActionText == "Abrir 1" and one.ObjectText == egg.Name and one.MaxActivationDistance < Config.PetShipRange, "prompt de " .. ship.Id)
		local sign = model[ship.Id]:FindFirstChild("SignBoard")
		if sign then assert(sign.LetteringFront.Egg.Text == egg.Name, "placa de " .. planet.Id .. "/" .. ship.Id) end
		beside(terminal, 5)
		assert(hatch(egg), planet.Id .. ": " .. egg.Name .. " não abriu ao lado do " .. ship.Name)
		-- O ovo do vizinho não abre daqui (um cliente adulterado pode disparar o prompt de longe).
		if (PetShips.terminal(workspace, other).Position - player.Character.HumanoidRootPart.Position).Magnitude > Config.PetShipRange then
			assert(not hatch(other), planet.Id .. ": " .. other.Name .. " abriu no " .. ship.Name)
		end
		if index == number % 3 + 1 then
			beside(terminal, 60)
			assert(not hatch(egg), planet.Id .. ": " .. egg.Name .. " abriu longe do OVNI")
		end
		local intruder = crowded(model, model[ship.Id], ship.Id == "PetShopSmall" and 4.4 or ship.Id == "PetShop" and 7 or 9)
		assert(not intruder, planet.Id .. "/" .. ship.Id .. " com cenário no caminho: " .. tostring(intruder))
		sold += 1
	end
end
assert(sold == worlds * 3 and worlds > 0, "três OVNIs por mundo")
print(string.format("Ovos: %d OVNIs em %d mundos (parte %d de %d); cada um vende só o seu, e nada abre a 60 studs", sold, worlds, PARTE, PARTES))

