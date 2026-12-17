-- Testes de regra da expansão dos planetas (Vulkar, Cryon e Nebulon).
-- Só o InventoryModel puro: licenças, ovos com área, mineração, pity, teto de
-- bônus e salvamento. Executar na raiz do projeto: luau tests/planets.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local Monetization = require("../src/shared/Monetization")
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
for _, id in ipairs({ "Vulkar", "Cryon", "Nebulon" }) do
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
equal(Config.PetSlots.BonusCap, 5, "Teto de bônus +500%")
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
p.credits = zone("Vulkar").Price - 1
equal(select(1, p:UnlockZone("Vulkar")), false, "Vulkar exige o preço completo")
equal(p.credits, zone("Vulkar").Price - 1, "Recusa não cobra")
p.credits = zone("Vulkar").Price
equal(p:UnlockZone("Vulkar"), true, "Libera Vulkar")
equal(p.credits, 0, "Cobra o preço")
equal(p:CanTravel("Vulkar"), true, "Viagem a Vulkar liberada")
equal(select(1, p:UnlockZone("Vulkar")), false, "Não cobra duas vezes")
equal(select(1, p:CanTravel("Cryon")), false, "Cryon ainda bloqueado")
p.credits = 10 ^ 9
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
local magma = Config.Eggs[4]
equal(magma.Id, "MagmaEgg", "Quarto ovo é o de Magma")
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
print("PASS: garantia com raridade Lendário.")

-- ---------- Teto de bônus de pets (+500%) ----------
local tamer = InventoryModel.new(Config, Monetization)
for _, pet in ipairs(Config.Pets) do tamer.ownedPets[pet.Id] = true end
tamer.xp = xpFor(10)
tamer:SetPass("PetSlots", true)
tamer:EquipBest()
equal(#tamer.equippedPets, tamer:GetPetSlots(), "Todos os espaços ocupados")
equal(tamer.equippedPets[1], "Astralis", "Astralis é o melhor pet")
-- 1,6 + 1,2 + 1,05 + 0,95 + 0,85 = 5,65 → limitado a 5.
equal(tamer:GetPetBonus(), Config.PetSlots.BonusCap, "Bônus limitado a +500%")
equal(tamer:GetMiningPower(), Config.Power * (1 + Config.PetSlots.BonusCap), "Poder com bônus máximo")
print("PASS: teto de bônus de +500%.")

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
-- Dados adulterados: licença de planeta com valor não booleano e área inexistente são descartados.
local tampered = InventoryModel.fromData(Config, { Zones = { Vulkar = "sim", Plutao = true } }, Monetization)
equal(tampered:IsZoneUnlocked("Vulkar"), false, "Licença adulterada descartada")
equal(tampered.zones.Plutao, nil, "Área desconhecida descartada")
-- Renascer não perde planetas.
saved.credits = saved:RebirthCost()
equal(saved:Rebirth(), true, "Renasce")
equal(saved:CanTravel("Nebulon"), true, "Planetas mantidos após renascer")
print("PASS: salvamento com planetas e compatibilidade com saves antigos.")
