-- Verificações de balanceamento e consistência dos dados de MiningConfig.
-- Luau puro (sem Roblox): luau tests/balance.spec.luau
local Config = require("../src/shared/MiningConfig")

local function check(condition, message)
	assert(condition, "FALHA: " .. message)
end

-- Ferramentas: ordenadas por preço, o poder cresce sempre.
local tools = {}
for id, upgrade in pairs(Config.Upgrades) do
	if upgrade.Kind == "Tool" then
		check(upgrade.Price > 0 and upgrade.Power > 0, id .. " tem preço e poder positivos")
		table.insert(tools, { Id = id, Price = upgrade.Price, Power = upgrade.Power })
	end
end
table.sort(tools, function(a, b) return a.Price < b.Price end)
check(#tools == 57, "57 ferramentas (Broca de Titânio + Tool01–Tool56), recebido " .. #tools)
check(tools[1].Power > Config.Power, "primeira ferramenta supera o poder inicial")
for index = 2, #tools do
	local previous, current = tools[index - 1], tools[index]
	check(current.Price > previous.Price, current.Id .. " custa mais que " .. previous.Id)
	check(current.Power > previous.Power * (1 + #Config.Reinforce.Costs * Config.Reinforce.Bonus) * 1.02,
		current.Id .. " é melhor que " .. previous.Id .. " no reforço máximo")
end
print("PASS: " .. #tools .. " ferramentas com preço e poder crescentes.")

-- Mochilas: na ordem da lista, preço, carga e limite de treino crescem.
check(#Config.Backpacks == 57, "57 mochilas (Dust01–Dust57)")
check(Config.Backpacks[1].Id == Config.StartingBackpack, "primeira mochila é a inicial")
for index = 2, #Config.Backpacks do
	local previous, current = Config.Backpacks[index - 1], Config.Backpacks[index]
	check(current.Price > previous.Price, current.Id .. " custa mais que " .. previous.Id)
	check(current.Capacity > previous.Capacity, current.Id .. " carrega mais que " .. previous.Id)
	check(current.PowerCap > previous.PowerCap, current.Id .. " tem limite de treino maior que " .. previous.Id)
end
print("PASS: mochilas com preço, carga e limite de treino crescentes.")

-- Áreas: Requires existe e vem antes; minérios existem; minérios crescem em
-- resistência e valor dentro da área e de uma área para a seguinte.
local zoneById, zoneIndex = {}, {}
for index, zone in ipairs(Config.Zones) do
	check(zoneById[zone.Id] == nil, "área repetida " .. zone.Id)
	zoneById[zone.Id], zoneIndex[zone.Id] = zone, index
end
local previousOre
for index, zone in ipairs(Config.Zones) do
	if index > 1 then
		local before = Config.Zones[index - 1]
		check(zone.Requires ~= nil and zoneById[zone.Requires] ~= nil, zone.Id .. " exige uma área existente")
		check(zoneIndex[zone.Requires] < index, zone.Id .. " exige uma área anterior")
		check(zone.Price > before.Price, zone.Id .. " custa mais que " .. before.Id)
		check(zone.Level >= before.Level, zone.Id .. " não exige nível menor que " .. before.Id)
	end
	check(#zone.Ores == 3, zone.Id .. " tem 3 minérios")
	for _, oreId in ipairs(zone.Ores) do
		local ore = Config.Ores[oreId]
		check(ore ~= nil, "minério " .. oreId .. " da área " .. zone.Id .. " existe")
		if zone.Planet then
			check(ore.Planet == zone.Planet, oreId .. " pertence ao planeta " .. zone.Planet)
		end
		if previousOre then
			local last = Config.Ores[previousOre]
			check(ore.Resistance > last.Resistance, oreId .. " é mais resistente que " .. previousOre)
			check(ore.Value > last.Value, oreId .. " vale mais que " .. previousOre)
			check(ore.Weight >= last.Weight, oreId .. " não pesa menos que " .. previousOre)
		end
		previousOre = oreId
	end
end
print("PASS: áreas, requisitos e minérios em ordem crescente.")

-- Planetas: cada Zone de planeta existe; equipamento de planeta custa mais que a
-- licença do planeta (o jogador compra a licença antes do equipamento).
for _, planet in ipairs(Config.Planets) do
	if planet.Zone then
		check(zoneById[planet.Zone] ~= nil, "planeta " .. planet.Id .. " usa área existente")
	end
end
for id, upgrade in pairs(Config.Upgrades) do
	if upgrade.Planet then
		check(zoneById[upgrade.Planet] ~= nil, id .. " usa planeta existente")
		check(upgrade.Price > zoneById[upgrade.Planet].Price, id .. " custa mais que a licença de " .. upgrade.Planet)
	end
end
for _, backpack in ipairs(Config.Backpacks) do
	if backpack.Planet then
		check(zoneById[backpack.Planet] ~= nil, backpack.Id .. " usa planeta existente")
		check(backpack.Price > zoneById[backpack.Planet].Price, backpack.Id .. " custa mais que a licença de " .. backpack.Planet)
	end
end
print("PASS: planetas, licenças e equipamentos consistentes.")

-- Pets e ovos: chances somam 100, pets existem, ovos de planeta exigem a área.
local petById = {}
for _, pet in ipairs(Config.Pets) do
	check(petById[pet.Id] == nil, "pet repetido " .. pet.Id)
	check(pet.Bonus > 0, pet.Id .. " tem bônus positivo")
	check(Config.Rarities[pet.Rarity] ~= nil, pet.Id .. " tem raridade conhecida")
	petById[pet.Id] = pet
end
local inEgg = {}
local previousPrice = {} -- por OVNI: cada mundo cobra mais que o anterior
for _, egg in ipairs(Config.Eggs) do
	check(egg.Price > (previousPrice[egg.Ship] or 0), egg.Id .. " custa mais que o ovo do mundo anterior")
	previousPrice[egg.Ship] = egg.Price
	local total = 0
	for _, entry in ipairs(egg.Odds) do
		local petId, chance = entry[1], entry[2]
		check(petById[petId] ~= nil, "pet " .. petId .. " do ovo " .. egg.Id .. " existe")
		check(chance > 0, "chance positiva de " .. petId .. " em " .. egg.Id)
		total += chance
		inEgg[petId] = inEgg[petId] or {}
		table.insert(inEgg[petId], egg)
	end
	check(math.abs(total - 100) < 1e-9, egg.Id .. " soma 100 (recebido " .. total .. ")")
	if egg.Zone then
		check(zoneById[egg.Zone] ~= nil, egg.Id .. " exige área existente")
		if egg.Ship ~= "PetShopBig" then
			check(egg.Price < zoneById[egg.Zone].Price, egg.Id .. " custa menos que a licença de " .. egg.Zone)
		end
	end
end
check(petById[Config.FirstEggPet] ~= nil, "pet do primeiro ovo existe")
for _, pet in ipairs(Config.Pets) do
	check(inEgg[pet.Id] ~= nil, pet.Id .. " sai de algum ovo")
	if pet.Planet then
		local found = false
		for _, egg in ipairs(inEgg[pet.Id]) do
			if egg.Zone == pet.Planet then found = true end
		end
		check(found, pet.Id .. " sai de um ovo com Zone = " .. pet.Planet)
	end
end
-- Pets de planeta superam os de Terra Nova, e o teto comporta os três melhores.
local best = 0
for _, pet in ipairs(Config.Pets) do
	if not pet.Planet then best = math.max(best, pet.Bonus) end
end
local bonuses = {}
for _, pet in ipairs(Config.Pets) do
	table.insert(bonuses, pet.Bonus)
	if pet.Planet then check(pet.Bonus > best, pet.Id .. " supera os pets de Terra Nova") end
end
table.sort(bonuses, function(a, b) return a > b end)
check(Config.PetSlots.BonusCap >= bonuses[1] + bonuses[2] + bonuses[3], "teto de bônus comporta os três melhores pets")
print("PASS: ovos somam 100%, pets existem e pets de planeta saem do ovo do planeta.")
print("PASS: balance.spec concluído.")
