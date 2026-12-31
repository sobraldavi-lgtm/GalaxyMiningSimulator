-- Onde cada ovo é vendido: três OVNIs por mundo, cada um com um ovo só daquele mundo.
-- Regra e textos num lugar só; o servidor confere a distância e o cliente mostra o caminho.
local PetShips = {}

function PetShips.egg(config, id)
	for _, egg in ipairs(config.Eggs) do
		if egg.Id == id then return egg end
	end
	return nil
end

-- Mundo do ovo: Id em Config.Planets.
function PetShips.world(egg)
	return egg.Zone or "TerraNova"
end

function PetShips.worldName(config, egg)
	for _, planet in ipairs(config.Planets) do
		if planet.Id == PetShips.world(egg) then return planet.Name end
	end
	return PetShips.world(egg)
end

function PetShips.ship(config, egg)
	for _, ship in ipairs(config.PetShips) do
		if ship.Id == egg.Ship then return ship end
	end
	return nil
end

-- "OVNI pequeno de Vulkar"
function PetShips.place(config, egg)
	return PetShips.ship(config, egg).Name .. " de " .. PetShips.worldName(config, egg)
end

-- Ovo do mundo naquele OVNI (Id do modelo).
function PetShips.sold(config, world, ship)
	for _, egg in ipairs(config.Eggs) do
		if PetShips.world(egg) == world and egg.Ship == ship then return egg end
	end
	return nil
end

-- Ovo em que a chance de um pet é maior: { egg, chance }.
function PetShips.best(config, petId)
	local best, chance
	for _, egg in ipairs(config.Eggs) do
		for _, entry in ipairs(egg.Odds) do
			if entry[1] == petId and (not chance or entry[2] > chance) then best, chance = egg, entry[2] end
		end
	end
	return best, chance
end

-- Modelo do mundo no cenário (Workspace.TerraNova ou Workspace.Planets.<Id>).
function PetShips.model(root, world)
	if world == "TerraNova" then return root:FindFirstChild("TerraNova") end
	local planets = root:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(world)
end

-- Balcão do OVNI que vende o ovo; nil se ainda não chegou ao cliente.
function PetShips.terminal(root, egg)
	local model = PetShips.model(root, PetShips.world(egg))
	local ship = model and model:FindFirstChild(egg.Ship)
	return ship and ship:FindFirstChild("Terminal")
end

return PetShips
