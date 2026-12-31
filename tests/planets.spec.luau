-- Testes de regra da expansão dos planetas (de Vulkar a Brainrot).
-- Só o InventoryModel puro: licenças, ovos com área, mineração, pity, teto de
-- bônus e salvamento. Executar na raiz do projeto: luau tests/planets.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local Monetization = require("../src/shared/Monetization")
local PetShips = require("../src/shared/PetShips")
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end

-- XP mínimo de um nível (mesma regra de InventoryModel:GetLevel).
local function xpFor(level)
	local levels = Config.Progression.LevelXp
	if level <= #levels then return levels[level] end
	return levels[#levels] + (level - #levels) * Config.Progression.LevelStepAfter
end

local function zone(id)
	return InventoryModel.FindZone(Config, id)
end

-- ---------- Catálogo ----------
for _, id in ipairs({ "Vulkar", "Cryon", "Nebulon", "Lanchonia", "Banhonia", "Recreio",
	"Pixelonia", "Pijamia", "Festolandia", "Brainrot" }) do
	local area = zone(id)
	equal(area ~= nil, true, id .. " existe em Zones")
	equal(area.Planet, id, id .. " é planeta")
	equal(area.NoWalls, true, id .. " sem paredes")
	equal(InventoryModel.FindPlanet(Config, id).Zone, id, id .. " em Planets aponta para a área")
	for _, ore in ipairs(area.Ores) do
		equal(Config.Ores[ore] ~= nil, true, "Minério " .. ore .. " existe")
	end
end
equal(InventoryModel.FindPlanet(Config, "TerraNova").Zone, nil, "Terra Nova sem licença")
equal(Config.PetSlots.BonusCap, 2300, "Teto de bônus +230.000%")
print("PASS: catálogo dos planetas.")

-- ---------- Licença por nível, preço e ordem ----------
local p = InventoryModel.new(Config, Monetization)
equal(p:IsZoneUnlocked("Vulkar"), false, "Vulkar começa bloqueado")
equal(p:CanTravel("TerraNova"), true, "Terra Nova sempre liberada")
equal(select(1, p:CanTravel("Vulkar")), false, "Sem licença não viaja")
equal(select(1, p:CanTravel("Plutão")), false, "Destino inexistente")
equal(select(1, p:CanTravel(42)), false, "Destino com tipo errado")
p.credits = 10 ^ 9
p.xp = xpFor(20)
local ok, message = p:UnlockZone("Vulkar")
equal(ok, false, "Vulkar exige o Abismo do Oeste antes")
equal(message:find("Abismo do Oeste", 1, true) ~= nil, true, "Mensagem cita a área anterior")
p.zones.East, p.zones.West = true, true
p.xp = xpFor(zone("Vulkar").Level) - 1
equal(select(1, p:UnlockZone("Vulkar")), false, "Vulkar exige nível " .. zone("Vulkar").Level)
p.xp = xpFor(zone("Vulkar").Level)
ok, message = p:UnlockZone("Vulkar")
equal(ok, false, "Vulkar exige vencer o guardião de Terra Nova")
equal(message:find("Mãe do Gato", 1, true) ~= nil, true, "Mensagem cita o guardião")
equal(p.credits, 10 ^ 9, "Recusa por guardião não cobra")
p.relics.TerraNova = 1
p.credits = zone("Vulkar").Price - 1
equal(select(1, p:UnlockZone("Vulkar")), false, "Vulkar exige o preço completo")
equal(p.credits, zone("Vulkar").Price - 1, "Recusa não cobra")
p.credits = zone("Vulkar").Price
ok, message = p:UnlockZone("Vulkar")
equal(ok, false, "Vulkar exige o andar 25 do Buraco Sem Fundo")
equal(message:find("andar 25", 1, true) ~= nil, true, "Mensagem cita o andar")
p.pitBest = 250
equal(p:UnlockZone("Vulkar"), true, "Libera Vulkar")
equal(p.credits, 0, "Cobra o preço")
equal(p:CanTravel("Vulkar"), true, "Viagem a Vulkar liberada")
equal(select(1, p:UnlockZone("Vulkar")), false, "Não cobra duas vezes")
equal(select(1, p:CanTravel("Cryon")), false, "Cryon ainda bloqueado")
p.credits = 10 ^ 9
p.relics.Vulkar, p.relics.Cryon = 1, 1
equal(select(1, p:UnlockZone("Nebulon")), false, "Nebulon exige Cryon antes")
p.xp = xpFor(zone("Cryon").Level) - 1
equal(select(1, p:UnlockZone("Cryon")), false, "Cryon exige nível " .. zone("Cryon").Level)
p.xp = xpFor(zone("Nebulon").Level)
equal(p:UnlockZone("Cryon"), true, "Libera Cryon")
equal(p:UnlockZone("Nebulon"), true, "Libera Nebulon")
equal(p:CanTravel("Nebulon"), true, "Viagem a Nebulon liberada")
print("PASS: licenças dos planetas por nível, preço e ordem.")

-- ---------- Mineração ----------
local miner = InventoryModel.new(Config, Monetization)
equal(miner:CanMineOre("Emberite"), false, "Brasa vulcânica bloqueada sem Vulkar")
equal(miner:CanMineOre("Asterite"), false, "Asterita bloqueada sem Nebulon")
miner.zones.East, miner.zones.West, miner.zones.Vulkar = true, true, true
equal(miner:CanMineOre("Emberite"), true, "Brasa vulcânica liberada com Vulkar")
equal(miner:CanMineOre("Pyronium"), true, "Pirônio liberado com Vulkar")
equal(miner:CanMineOre("Frostite"), false, "Gelita continua bloqueada")
-- Contratos nunca pedem minério de área bloqueada, mesmo com poder de sobra.
local strong = InventoryModel.new(Config, Monetization)
strong.missionIndex = #Config.Missions + 1
strong.power = 10 ^ 7
for _ = 1, 40 do
	local contract = strong:NewContract()
	if contract.Kind == "Mine" then
		equal(strong:CanMineOre(contract.Target), true, "Contrato pede minério liberado (" .. contract.Target .. ")")
	end
end
print("PASS: minérios de planeta exigem a licença (mineração e contratos).")

-- ---------- Ovos com área ----------
local hatcher = InventoryModel.new(Config, Monetization)
local magma = PetShips.egg(Config, "MagmaEgg")
hatcher.credits = magma.Price * 5
ok, message = hatcher:HatchEgg("MagmaEgg")
equal(ok, false, "Ovo de Magma bloqueado sem Vulkar")
equal(message:find("Vulkar", 1, true) ~= nil, true, "Mensagem cita o planeta")
equal(hatcher.credits, magma.Price * 5, "Ovo bloqueado não cobra")
equal(select(1, hatcher:HatchEggs("MagmaEgg", Config.MultiOpen)), false, "Abrir vários também é bloqueado")
hatcher.zones.East, hatcher.zones.West, hatcher.zones.Vulkar = true, true, true
local _, _, result = hatcher:HatchEgg("MagmaEgg", function() return 0 end)
equal(result ~= nil, true, "Ovo de Magma abre com Vulkar")
equal(result.PetId, "Pyrra", "Primeiro resultado com sorteio 0")
equal(hatcher.credits, magma.Price * 4, "Cobra o preço do ovo")
equal(select(1, hatcher:HatchEgg("FrostEgg")), false, "Ovo Glacial ainda bloqueado")
print("PASS: ovos de planeta exigem a área liberada.")

-- ---------- Três OVNIs por mundo ----------
local petOf = {}
for _, pet in ipairs(Config.Pets) do petOf[pet.Id] = pet end
local function chanceOf(egg, id)
	for _, entry in ipairs(egg.Odds) do if entry[1] == id then return entry[2] end end
	return 0
end
local sellers = {}
for _, planet in ipairs(Config.Planets) do
	local trio = {}
	for index, ship in ipairs(Config.PetShips) do
		trio[index] = PetShips.sold(Config, planet.Id, ship.Id)
		equal(trio[index] ~= nil, true, ship.Name .. " de " .. planet.Name .. " vende um ovo")
		equal(sellers[trio[index]], nil, "um ovo por OVNI")
		sellers[trio[index]] = true
		for _, entry in ipairs(trio[index].Odds) do
			equal(petOf[entry[1]].Planet or "TerraNova", planet.Id, trio[index].Name .. ": " .. entry[1] .. " é deste mundo")
		end
	end
	local small, medium, big = trio[1], trio[2], trio[3]
	equal(small.Price < medium.Price and medium.Price < big.Price, true, planet.Name .. ": pequeno, médio e grande em ordem de preço")
	if planet.Id ~= "TerraNova" then
		equal(big.Price >= medium.Price * 5, true, planet.Name .. ": o grande custa muito mais")
		equal(small.Price * 2 >= medium.Price, true, planet.Name .. ": o pequeno não passa da metade do preço")
		for _, entry in ipairs(medium.Odds) do
			local id, rarity = entry[1], petOf[entry[1]].Rarity
			if rarity == "Secreto" or rarity == "Lendário" then
				equal(chanceOf(small, id), 0, planet.Name .. ": " .. id .. " não sai no pequeno")
				equal(chanceOf(big, id) > entry[2], true, planet.Name .. ": " .. id .. " sai mais no grande")
				-- Em média, o raro não fica mais barato: preço dividido pela chance.
				equal(big.Price / chanceOf(big, id) >= medium.Price / entry[2], true, planet.Name .. ": " .. id .. " não fica mais barato no grande")
			end
		end
	end
end
equal(PetShips.place(Config, PetShips.egg(Config, "Egg67")), "OVNI grande de Brainrot", "Lugar do Ovo 67")
equal(PetShips.best(Config, "SixSeven").Id, "Egg67", "Melhor chance do Don 67")
equal(PetShips.best(Config, "Lumini").Id, "StarEgg", "O gato sai do Ovo Estelar")
print("PASS: três OVNIs por mundo, só com pets dali, e o Secreto não fica mais barato.")

-- ---------- Garantia (pity) com Lendário ----------
equal(Config.PityRarities["Lendário"], true, "Lendário conta na garantia")
equal(Config.Rarities["Lendário"] ~= nil, true, "Cor da raridade Lendário")
local lucky = InventoryModel.new(Config, Monetization)
lucky.zones.East, lucky.zones.West, lucky.zones.Vulkar = true, true, true
lucky.ownedPets.Lumini = true -- não é o primeiro ovo
lucky.credits = magma.Price
-- Pyrra (Raro) também zera a garantia; usar o ovo de Terra Nova sem raros para medir.
local star = Config.Eggs[1]
lucky.credits += star.Price * Config.PityOpens
for _ = 1, Config.PityOpens - 1 do
	local _, _, common = lucky:HatchEgg("StarEgg", function() return 0 end)
	equal(common.PetId, "Lumini", "Sorteio baixo dá Lumini")
end
local _, _, pity = lucky:HatchEgg("StarEgg", function() return 0 end)
equal(pity.Pity, true, "Garantia ativada")
equal(pity.PetId, "Nebbi", "Garantia dá o Raro")
-- No ovo de Magma, a garantia sorteia só entre as raridades altas (Raro, Épico, Lendário);
-- com sorteio alto sai o Lendário.
lucky.pity.MagmaEgg = Config.PityOpens - 1
local _, _, legend = lucky:HatchEgg("MagmaEgg", function() return 0.999 end)
equal(legend.PetId, "Fenix", "Sorteio alto dá Fênix")
equal(Config.Pets[9].Rarity, "Lendário", "Fênix é Lendário")
equal(lucky.pity.MagmaEgg, 0, "Lendário zera a garantia")

-- ---------- Brainrot: o último planeta ----------
local last = zone("Brainrot")
equal(Config.Planets[#Config.Planets].Id, "Brainrot", "Brainrot é o último do mapa")
equal(last.Requires, "Festolandia", "Brainrot exige Festolândia")
local meme = InventoryModel.new(Config, Monetization)
meme.credits, meme.xp = last.Price * 100, xpFor(last.Level)
equal(select(1, meme:UnlockZone("Brainrot")), false, "Sem Festolândia não libera Brainrot")
equal(meme.credits, last.Price * 100, "Recusa de Brainrot não cobra")
for _, area in ipairs(Config.Zones) do if area.Id ~= "Brainrot" then meme.zones[area.Id] = true end end
equal(select(1, meme:UnlockZone("Brainrot")), false, "Brainrot exige vencer o guardião de Festolândia")
meme.relics.Festolandia = 1
equal(select(1, meme:HatchEgg("BrainrotEgg")), false, "Ovo Brainrot bloqueado sem a licença")
equal(meme:BuyBackpack("Dust33"), false, "Mochila 67 exige licença")
equal(select(1, meme:Purchase("Tool32")), false, "Picareta 67 exige licença")
meme.pitBest = 249
equal(select(1, meme:UnlockZone("Brainrot")), false, "Brainrot exige o andar 250 do Buraco Sem Fundo")
meme.pitBest = 250
equal(meme:UnlockZone("Brainrot"), true, "Libera Brainrot")
equal(meme.credits, last.Price * 99, "Cobra a licença de Brainrot")
local _, _, common = meme:HatchEgg("BrainrotEgg", function() return 0 end)
equal(common.PetId, "Pombolini", "Sorteio baixo dá Pombolini")
local _, _, secret = meme:HatchEgg("BrainrotEgg", function() return 0.995 end)
equal(secret.PetId, "SixSeven", "O último 1% é o Don Sessentassete")
equal(meme:Purchase("Tool32"), true, "Compra a Picareta 67")
equal(meme:Snapshot().ToolPower, 670e9, "Poder da Picareta 67")
for _, id in ipairs(last.Ores) do
	equal(Config.Ores[id].Value > Config.Ores.Brigadeirita.Value, true, id .. " vale mais que Brigadeirita")
end
print("PASS: Brainrot com licença, ovo secreto e Picareta 67.")
print("PASS: garantia com raridade Lendário.")

-- ---------- Mundos divertidos, de Lanchônia a Festolândia ----------
local previous = "Nebulon"
local traveler = InventoryModel.new(Config, Monetization)
for _, id in ipairs({ "East", "West", "Vulkar", "Cryon", "Nebulon" }) do traveler.zones[id] = true end
for _, spec in ipairs({
	{ id = "Lanchonia", egg = "LancheEgg", secret = "ReiCoxinha", tool = "Tool36", pack = "Dust37" },
	{ id = "Banhonia", egg = "BanhoEgg", secret = "Chuveirante", tool = "Tool40", pack = "Dust41" },
	{ id = "Recreio", egg = "RecreioEgg", secret = "ProvaSurpresa", tool = "Tool44", pack = "Dust45" },
	{ id = "Pixelonia", egg = "PixelEgg", secret = "ChefaoFinal", tool = "Tool48", pack = "Dust49" },
	{ id = "Pijamia", egg = "PijamaEgg", secret = "MonstroCama", tool = "Tool52", pack = "Dust53" },
	{ id = "Festolandia", egg = "FestaEgg", secret = "Bolossal", tool = "Tool56", pack = "Dust57" },
}) do
	local area = zone(spec.id)
	equal(area.Requires, previous, spec.id .. " vem depois de " .. previous)
	equal(area.Guardian, previous, spec.id .. " exige o guardião de " .. previous)
	traveler.relics[previous] = 1
	traveler.credits, traveler.xp = area.Price * 100, xpFor(area.Level) - 1
	equal(select(1, traveler:UnlockZone(spec.id)), false, spec.id .. " exige nível " .. area.Level)
	traveler.xp = xpFor(area.Level)
	equal(select(1, traveler:HatchEgg(spec.egg)), false, "Ovo bloqueado sem licença de " .. spec.id)
	equal(select(1, traveler:Purchase(spec.tool)), false, "Ferramenta bloqueada sem licença de " .. spec.id)
	equal(select(1, traveler:BuyBackpack(spec.pack)), false, "Mochila bloqueada sem licença de " .. spec.id)
	equal(traveler:CanMineOre(area.Ores[1]), false, "Minério bloqueado sem licença de " .. spec.id)
	traveler.pitBest = area.Depth
	equal(traveler:UnlockZone(spec.id), true, "Libera " .. spec.id)
	equal(traveler.credits, area.Price * 99, "Cobra a licença de " .. spec.id)
	equal(traveler:CanTravel(spec.id), true, "Viaja a " .. spec.id)
	equal(traveler:CanMineOre(area.Ores[3]), true, "Minera em " .. spec.id)
	local egg
	for _, entry in ipairs(Config.Eggs) do if entry.Id == spec.egg then egg = entry end end
	traveler.credits = egg.Price + Config.Upgrades[spec.tool].Price
	for _, pack in ipairs(Config.Backpacks) do if pack.Id == spec.pack then traveler.credits += pack.Price end end
	local _, _, jackpot = traveler:HatchEgg(spec.egg, function() return 0.995 end)
	equal(jackpot.PetId, spec.secret, "O último 1% de " .. spec.egg)
	equal(traveler:Purchase(spec.tool), true, "Compra " .. spec.tool)
	equal(traveler:BuyBackpack(spec.pack), true, "Compra " .. spec.pack)
	equal(traveler.credits, 0, "Cobra o preço exato em " .. spec.id)
	-- Todo item do mundo tem modelo próprio (Look) e cada pet o seu.
	local looks, amount = {}, 0
	for _, pet in ipairs(Config.Pets) do
		if pet.Planet == spec.id then
			equal(looks[pet.Look], nil, "Look repetido: " .. pet.Id)
			looks[pet.Look], amount = true, amount + 1
		end
	end
	equal(amount, 5, "Cinco pets em " .. spec.id)
	previous = spec.id
end
local kept = InventoryModel.fromData(Config, traveler:Serialize(), Monetization)
equal(kept.toolId, "Tool56", "Ferramenta de Festolândia salva")
equal(kept.ownedPets.ReiCoxinha and kept.ownedPets.ChefaoFinal and kept.ownedPets.MonstroCama and kept.ownedPets.Bolossal, true, "Secretos salvos")
equal(kept:IsZoneUnlocked("Festolandia"), true, "Licença de Festolândia salva")
print("PASS: Lanchônia, Banhônia, Recreio, Pixelônia, Pijâmia e Festolândia: licença, ovo, ferramenta, mochila e salvamento.")

-- ---------- Teto de bônus de pets (+230.000%) ----------
local tamer = InventoryModel.new(Config, Monetization)
for _, pet in ipairs(Config.Pets) do tamer.ownedPets[pet.Id] = true tamer.petLevels[pet.Id] = #Config.PetFusion.Levels end
tamer.xp = xpFor(10)
tamer:SetPass("PetSlots", true)
tamer:EquipBest()
equal(#tamer.equippedPets, tamer:GetPetSlots(), "Todos os espaços ocupados")
equal(tamer.equippedPets[1], "SixSeven", "Don Sessentassete é o melhor pet")
-- Todos da Galáxia: 2 × (670 + 270 + 190 + 145 + 120) = 2.790 → limitado a 2.300.
equal(tamer:GetPetBonus(), Config.PetSlots.BonusCap, "Bônus limitado a +230.000%")
equal(tamer:GetMiningPower(), Config.Power * (1 + Config.PetSlots.BonusCap), "Poder com bônus máximo")
print("PASS: teto de bônus de +230.000%.")

-- ---------- Equipamento dos planetas ----------
local gear = InventoryModel.new(Config, Monetization)
gear.credits = 10 ^ 9
gear.power = Config.Upgrades.Tool19.Power
local bought, why = gear:Purchase("Tool20")
equal(bought, false, "Ferramenta de Vulkar exige licença")
equal(string.find(why, "Vulkar", 1, true) ~= nil, true, "Motivo cita Vulkar")
equal(gear:BuyBackpack("Dust29"), false, "Mochila de Nebulon exige licença")
equal(gear.credits, 10 ^ 9, "Compra recusada não cobra")
for _, id in ipairs({ "East", "West", "Vulkar", "Cryon", "Nebulon" }) do
	gear.zones[id] = true
end
equal(gear:Purchase("Tool20"), true, "Compra ferramenta de Vulkar")
equal(gear:Snapshot().ToolPower, Config.Upgrades.Tool20.Power, "Ferramenta de Vulkar equipada")
equal(gear:BuyBackpack("Dust29"), true, "Compra mochila de Nebulon")
equal(gear:Snapshot().PowerCap, 357, "Limite de poder da mochila de Asterita")
print("PASS: ferramentas e mochilas dos planetas.")

-- ---------- Salvamento com planetas ----------
local saved = InventoryModel.fromData(Config, p:Serialize(), Monetization)
equal(saved:IsZoneUnlocked("Vulkar"), true, "Vulkar salvo")
equal(saved:IsZoneUnlocked("Nebulon"), true, "Nebulon salvo")
equal(saved:CanTravel("Cryon"), true, "Viagem salva")
gear.zones.Vulkar = true
gear:Add("Emberite")
gear.ownedPets.Fenix = true
gear.pity.MagmaEgg = 4
local reloaded = InventoryModel.fromData(Config, gear:Serialize(), Monetization)
equal(reloaded.items.Emberite, 1, "Minério de planeta salvo")
equal(reloaded.toolId, "Tool20", "Ferramenta de planeta salva")
equal(reloaded.backpackId, "Dust29", "Mochila de planeta salva")
equal(reloaded.ownedPets.Fenix, true, "Pet Lendário salvo")
equal(reloaded.pity.MagmaEgg, 4, "Garantia do ovo de planeta salva")
-- Save antigo (antes dos planetas) continua carregando, sem licenças novas.
local legacy = InventoryModel.fromData(Config, {
	Version = 2, Credits = 1234, Zones = { East = true, West = true },
	OwnedUpgrades = { Tool19 = true }, ToolId = "Tool19", Xp = xpFor(9),
}, Monetization)
equal(legacy.credits, 1234, "Save antigo: Créditos")
equal(legacy:IsZoneUnlocked("West"), true, "Save antigo: Abismo")
equal(legacy:IsZoneUnlocked("Vulkar"), false, "Save antigo: Vulkar bloqueado")
equal(legacy:Snapshot().Zones.Vulkar, nil, "Snapshot sem Vulkar")
-- Save da versão 3 (Brainrot logo depois de Recreio): a campanha volta à primeira missão
-- inserida e as licenças que o jogador já tem concluem sem repetir o resto.
local older = InventoryModel.fromData(Config, { Version = 3, MissionIndex = 18, Zones = { East = true, Brainrot = true } }, Monetization)
equal(older:CurrentMission().Id, "ToPixelonia", "Save da versão 3 retoma em Pixelônia")
older.zones.Pixelonia, older.zones.Pijamia, older.zones.Festolandia = true, true, true
equal(#older:Progress(nil), 1, "Licença já comprada conclui na hora")
equal(older:CurrentMission().Id, "MidPixelonia", "E segue para a missão nova do mundo")
equal(InventoryModel.fromData(Config, { Version = 3, MissionIndex = 9 }, Monetization):CurrentMission().Id, "WestAbyss", "Quem estava antes não muda de missão")
-- Versão 4 (20 missões): cada missão antiga leva à de mesmo Id; quem tinha zerado ganha a última luta.
for index, id in ipairs(Config.LegacyMissions) do
	equal(InventoryModel.fromData(Config, { Version = 4, MissionIndex = index }, Monetization):CurrentMission().Id, id, "Missão antiga " .. index)
end
local finished = InventoryModel.fromData(Config, { Version = 4, MissionIndex = 21, Xp = 20000 }, Monetization)
equal(finished:CurrentMission().Id, "BossBrainrot", "Quem tinha zerado volta para a última luta")
equal(#finished.contracts, Config.Contracts.Slots, "E continua com os contratos abertos")
-- Dados adulterados: licença de planeta com valor não booleano e área inexistente são descartados.
local tampered = InventoryModel.fromData(Config, { Zones = { Vulkar = "sim", Plutao = true } }, Monetization)
equal(tampered:IsZoneUnlocked("Vulkar"), false, "Licença adulterada descartada")
equal(tampered.zones.Plutao, nil, "Área desconhecida descartada")
-- Renascer não perde planetas.
saved.credits = saved:RebirthCost()
equal(saved:Rebirth(), true, "Renasce")
equal(saved:CanTravel("Nebulon"), true, "Planetas mantidos após renascer")
print("PASS: salvamento com planetas e compatibilidade com saves antigos.")
