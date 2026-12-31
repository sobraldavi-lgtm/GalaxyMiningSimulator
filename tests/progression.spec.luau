-- Testes de progressão: XP, níveis, missões, renascimento e salvamento.
-- Executar na raiz do projeto: luau tests/progression.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end

-- Níveis do GDD: 0 / 100 / 250 / 450 / 700, depois +300 por nível.
local leveler = InventoryModel.new(Config)
equal(leveler:GetLevel(), 1, "Começa no nível 1")
equal(leveler:AddXp(99), nil, "99 XP não sobe de nível")
equal(leveler:AddXp(1), 2, "100 XP: nível 2")
leveler.xp = 249
equal(leveler:GetLevel(), 2, "249 XP ainda nível 2")
leveler.xp = 700
equal(leveler:GetLevel(), 5, "700 XP: nível 5")
leveler.xp = 999
equal(leveler:GetLevel(), 5, "999 XP: nível 5")
leveler.xp = 1000
local level, floorXp, nextXp = leveler:GetLevel()
equal(level, 6, "1000 XP: nível 6 (hipótese +300)")
equal(floorXp, 1000, "Início do nível 6")
equal(nextXp, 1300, "Próximo nível em 1300")
print("PASS: tabela de níveis.")

-- Missão 1: minerar 5 ferros (XP 1 por minério).
local player = InventoryModel.new(Config)
for index = 1, 4 do
	local ok, _, done = player:Mine("Iron")
	equal(ok, true, "Ferro " .. index .. " coletado")
	equal(#done, 0, "Missão ainda em andamento")
end
equal(player:Mine("Copper"), true, "Cobre não conta para a missão de ferro")
equal(player.missionProgress, 4, "Progresso só com ferro")
local _, _, done = player:Mine("Iron")
equal(#done, 1, "Quinto ferro conclui a missão")
equal(done[1].Id, "FirstContact", "Missão Primeiro contato")
equal(player.credits, 50, "Recompensa de 50 Créditos")
equal(player.fragments, 1, "Recompensa de 1 Fragmento")
equal(player.xp, 6, "6 minérios = 6 XP")
local traveler = InventoryModel.new(Config)
traveler.capacity = 1000
traveler:Mine("Emberite")
equal(traveler.xp, Config.Progression.XpPerPlanetOre, "Minério de planeta dá XP em dobro")
print("PASS: missão de mineração, XP e recompensa.")

-- Missão 2: vender (10 XP por venda).
local earned, _, sold = player:SellAll()
equal(earned, 37, "5 ferros e 1 cobre = 37")
equal(#sold, 1, "Venda conclui Primeira venda")
equal(player.credits, 50 + 37 + 75, "Venda + recompensa da missão 2")
equal(player.xp, 12, "Venda de 6 minérios dá 6 XP (limite de 10 por venda)")
equal(select(1, player:SellAll()), 0, "Venda vazia não dá XP nem progresso")
equal(player.xp, 12, "XP sem venda vazia")
-- Vender um minério por vez não rende mais XP que minerar (sem farm).
local farmer = InventoryModel.new(Config)
for _ = 1, 3 do
	farmer:Mine("Iron")
	farmer:SellAll()
end
equal(farmer.xp, 6, "3 ferros vendidos um a um: 3 XP de mineração + 3 de venda")
for _ = 1, 15 do farmer:Mine("Iron") end
farmer:SellAll()
equal(farmer.xp, 6 + 15 + 10, "Venda grande rende o máximo de 10 XP")

-- Missão 3: qualquer compra. Missão 5: equipar Lumini (estado já alcançado conclui na hora).
equal(player:BuyBackpack("Dust02"), true, "Compra mochila")
local bought = player:Progress("Buy")
equal(#bought, 1, "Compra conclui Tecnologia aprimorada")
-- Missão 4: três depósitos com a rachadura acesa.
equal(player:CurrentMission().Id, "HotCrack", "Missão 4 ativa")
equal(#player:Progress("Crack"), 0, "Uma rachadura não basta")
player:Progress("Crack")
equal(#player:Progress("Crack"), 1, "A terceira conclui Olho na rachadura")
player.credits = 200
equal(player:HatchEgg("StarEgg"), true, "Abre Ovo Estelar (Lumini garantida)")
local pet = player:Progress("Pet", "Lumini")
equal(#pet, 1, "Lumini equipada conclui Amigo alienígena")
-- Missão 6: o próximo depósito vem sempre dourado; quebrá-lo paga 8× o minério.
equal(player:CurrentMission().Id, "GoldVein", "Missão 6 ativa")
equal(player:RollGold(0.99), true, "Durante a missão o próximo depósito é dourado")
local beforeGold = player.credits
local paid, gold = player:BreakGold("Iron")
equal(paid, 5 * Config.GoldVein.ValueFactor, "Veio dourado de ferro paga 40")
equal(#gold, 1, "Veio dourado conclui a missão 6")
equal(player.credits - beforeGold, paid + gold[1].Credits, "Créditos do veio e da missão")

-- Missão 7: liberar as Minas do Leste (nível 2 + 1.000).
equal(player:CurrentMission().Id, "EastMines", "Missão 7 ativa")
player.xp, player.credits = 100, 1000
equal((player:UnlockZone("East")), true, "Libera o Leste")
equal(#player:Progress(nil), 1, "Área liberada conclui a missão 7")

-- Missão 8 exige nível 3 (acesso à caverna azul) e abre os contratos.
equal(player:CurrentMission().Id, "UnknownSignal", "Missão 8 ativa")
equal(player:CanUseTransmitter(), false, "Transmissor bloqueado abaixo do nível 3")
equal(#player.contracts, 0, "Contratos fechados antes do transmissor")
player.xp = 250
equal(player:CanUseTransmitter(), true, "Transmissor liberado no nível 3")
equal(#player:Progress("Transmitter"), 1, "Transmissor conclui a missão 8")
equal(#player.contracts, Config.Contracts.Slots, "Contratos abertos depois do transmissor")

-- Missão 9: primeira descida no Buraco Sem Fundo.
equal(player:CurrentMission().Id, "PitFirst", "Missão 9 ativa")
equal(#select(2, player:ReachDepth(4)), 0, "Andar 4 ainda não basta")
equal(#select(2, player:ReachDepth(5)), 1, "Andar 5 conclui a missão 9")

-- Missão 10: meteoro. O prêmio segue o melhor minério que o jogador já quebra.
equal(player:CurrentMission().Id, "StarFall", "Missão 10 ativa")
local fragmentsBefore, valueBefore = player.fragments, player:BestViableOre().Value
local meteorPaid, meteorFragments, _, meteorMissions = player:RewardMeteor()
equal(meteorPaid, valueBefore * Config.Meteor.RewardOres, "Prêmio do meteoro")
equal(#meteorMissions, 1, "Meteoro conclui a missão 10")
equal(player.fragments, fragmentsBefore + meteorFragments + meteorMissions[1].Fragments, "Fragmentos do meteoro e da missão")

-- Missões de área em sequência: as já liberadas concluem na hora.
for _, area in ipairs(Config.Zones) do player.zones[area.Id] = true end
equal(#player:Progress(nil), 1, "Abismo já liberado conclui na hora")
equal(player:CurrentMission().Id, "FirstStar", "Depois do Abismo vem a primeira estrela")
player.cores = Config.Sky[1].Stars[1].Cost
equal(player:LightStar(Config.Sky[1].Stars[1].Id), true, "Estrela acesa")
equal(#player:Progress(nil), 1, "A primeira estrela conclui a missão")
equal(player:CurrentMission().Id, "Reinforce", "Depois da estrela vem o reforço")
player.toolId, player.credits = "Tool10", 1e6
equal(player:Reinforce(), true, "Reforço feito")
equal(#player:Progress("Reinforce"), 1, "O primeiro reforço conclui a missão")
equal(player:CurrentMission().Id, "FirstTrip", "Depois do reforço vem a primeira expedição")
equal(player:SendPet("Lumini", "Walk", 0), true, "Pet enviado")
equal(#player:Progress("Expedition"), 1, "A primeira expedição conclui a missão")
equal(player:CurrentMission().Id, "BossTerraNova", "Agora é a vez do guardião")
player.pitBest = 250
-- Cada mundo: licença, missão do meio e guardião. O estado já alcançado conclui na hora.
for _, planet in ipairs(Config.Planets) do player.relics[planet.Id] = 1 end
player.petLevels.Lumini = 1
local kinds = {}
while player:CurrentMission() and player:CurrentMission().Id ~= "SixSevenOre" do
	local mission = player:CurrentMission()
	if player:MissionSatisfied(mission) then
		player:Progress(nil)
	else
		kinds[mission.Kind] = true
		equal(#player:Progress(mission.Kind, mission.Target, mission.Count - 1), 0, mission.Id .. " não conclui antes da hora")
		equal(#player:Progress(mission.Kind, "outro alvo") <= (mission.Target and 0 or 9), true, mission.Id .. " só conta o alvo certo")
		if player:CurrentMission() == mission then player:Progress(mission.Kind, mission.Target) end
		equal(player:CurrentMission() ~= mission, true, mission.Id .. " conclui na contagem certa")
	end
end
equal(kinds.Mine and kinds.Gold and kinds.Hatch and kinds.Crack and kinds.Meteor, true, "As missões do meio são variadas")
equal(player:CurrentMission().Id, "SixSevenOre", "No fim de Brainrot: Seis sete")
player.relics.Brainrot = nil
for index = 1, 67 do
	equal(#player:Progress("Mine", "SixSevenium"), index == 67 and 1 or 0, "Seis sete conclui na 67ª")
end
equal(player:CurrentMission().Id, "BossBrainrot", "O último guardião")
local _, _, finale = player:DefeatGuardian("Brainrot", false)
equal(#finale, 1, "Vencer Don Sessentassete Supremo conclui a missão")
-- O fim da história: andares e pedidos da Vó se revezam.
local function deliver(count)
	for _ = 1, count do
		local item = player:PotRequest()
		player.pot.ReadyAt = player.playSeconds
		for _ = 1, item.Count do player:PotMine(item.Ore) end
	end
	return #player:Progress(nil)
end
equal(player:CurrentMission().Id, "Pit260", "Falta o fim da história")
equal(#select(2, player:ReachDepth(260)), 1, "Andar 260")
equal(player:CurrentMission().Id, "Pot3", "Três ingredientes")
equal(deliver(2), 0, "Dois ingredientes não bastam")
equal(deliver(1), 1, "O terceiro ingrediente conclui")
equal(#select(2, player:ReachDepth(275)), 1, "Andar 275")
equal(#select(2, player:ReachDepth(299)), 1, "O andar 299 vale pelo 290")
equal(player:CurrentMission().Id, "Pot8", "Quase lá: falta a panela")
equal(#select(2, player:ReachDepth(300)), 0, "O fundo só fecha a campanha depois da panela")
equal(deliver(5), 2, "O oitavo ingrediente conclui, e o fundo já alcançado conclui junto")
equal(player:CurrentMission(), nil, "Campanha concluída")
equal(#player:Progress("Mine", "Iron"), 0, "Sem missões depois da campanha")
print("PASS: campanha completa em sequência, estado já alcançado e nível da caverna.")

-- Veio dourado: chance da configuração e garantia depois de PityOres quebras.
local digger = InventoryModel.new(Config)
equal(digger:RollGold(Config.GoldVein.Chance), false, "Sorteio acima da chance não dá dourado")
equal(digger:RollGold(0), true, "Sorteio abaixo da chance dá dourado")
for _ = 1, Config.GoldVein.PityOres - 1 do equal(digger:RollGold(0.99), false, "Sem dourado antes da garantia") end
equal(digger:RollGold(0.99), true, "Garantia de veio dourado")
print("PASS: veio dourado e meteoro.")

-- Saves da versão 2: quem terminou a campanha antiga continua depois do transmissor.
local oldEnd = InventoryModel.fromData(Config, { Version = 2, MissionIndex = 6 })
equal(oldEnd:CurrentMission().Id, "StarFall", "Campanha antiga concluída segue no meteoro")
equal(#oldEnd.contracts, Config.Contracts.Slots, "Contratos continuam abertos")
equal(InventoryModel.fromData(Config, { Version = 2, MissionIndex = 5 }):CurrentMission().Id, "GoldVein", "Quem estava no transmissor faz as novas antes")
equal(InventoryModel.fromData(Config, { Version = 3, MissionIndex = 6 }):CurrentMission().Id, "EastMines", "Versão 3 não é deslocada")
print("PASS: migração da campanha.")

-- Missões encadeadas: se a compra já aconteceu, a missão 3 conclui ao chegar nela.
local eager = InventoryModel.new(Config)
eager.credits = 1000
eager:Purchase("TitaniumDrill")
eager.missionIndex = 3
equal(#eager:Progress(nil), 1, "Compra anterior conclui a missão 3 na hora")

-- Renascimento: custo 50.000 × 3 ^ n, +25% na venda; mantém pets, XP e missões.
local reborn = InventoryModel.new(Config)
reborn.credits = 49999
equal(reborn:Rebirth(), false, "Sem Créditos suficientes")
reborn.credits = 60000
reborn.ownedPets.Lumini = true
reborn.equippedPets = { "Lumini" }
reborn.xp = 500
reborn:Purchase("TitaniumDrill")
reborn:BuyBackpack("Dust02")
reborn:Add("Iron")
equal(reborn:Rebirth(), true, "Renasce com 50.000")
local snap = reborn:Snapshot()
equal(snap.Credits, 0, "Créditos zerados")
equal(snap.Weight, 0, "Carga zerada")
equal(snap.ToolPower, Config.Power, "Ferramenta básica")
equal(snap.BackpackId, Config.StartingBackpack, "Mochila inicial")
equal(snap.OwnedUpgrades.TitaniumDrill, nil, "Ferramentas compradas reiniciadas")
equal(snap.EquippedPet, "Lumini", "Pet mantido")
equal(snap.Xp, 500, "XP mantida")
equal(snap.Rebirths, 1, "1 renascimento")
equal(snap.RebirthCost, 150000, "Próximo custa 150.000")
reborn:Add("Crystal")
equal(reborn:Sell(), 37, "Cristal 30 × 1,25 = 37 (arredonda para baixo)")
equal(reborn.lifetimeCredits, 37, "Créditos ganhos acumulados")
print("PASS: renascimento, custo crescente e bônus de venda.")

-- Salvamento: ida e volta preserva tudo, menos o treino (por sessão).
local saved = InventoryModel.new(Config)
saved.credits = 5000
saved:BuyBackpack("Dust02")
saved:Purchase("Tool03")
saved:HatchEgg("StarEgg")
saved:Mine("Iron")
saved:TrainMining()
saved.rebirths = 2
local data = saved:Serialize()
equal(data.Version, InventoryModel.SaveVersion, "Versão do formato")
local loaded = InventoryModel.fromData(Config, data)
local a, b = saved:Snapshot(), loaded:Snapshot()
for _, key in ipairs({ "Credits", "Weight", "Capacity", "BackpackId", "ToolId", "ToolPower", "EquippedPet",
	"Xp", "Fragments", "MissionIndex", "Rebirths", "LifetimeCredits" }) do
	equal(b[key], a[key], "Salvo e carregado: " .. key)
end
equal(b.Items.Iron, 1, "Itens preservados")
equal(b.TrainingClicks, 0, "Treino não é salvo")

-- Dados corrompidos ou de catálogo antigo são descartados com segurança.
local broken = InventoryModel.fromData(Config, {
	Items = { Iron = 3, Unknown = 9, Copper = -4 },
	Credits = -50,
	BackpackId = "Dust20",
	OwnedBackpacks = { Dust20 = "sim" },
	ToolId = "Tool19",
	OwnedUpgrades = {},
	OwnedPets = { Ghost = true },
	EquippedPet = "Ghost",
	Xp = 0 / 0,
	Version = InventoryModel.SaveVersion, MissionIndex = 99,
})
local fixed = broken:Snapshot()
equal(fixed.Weight, 3, "Só ferro válido")
equal(fixed.Credits, 0, "Créditos negativos viram 0")
equal(fixed.BackpackId, Config.StartingBackpack, "Mochila não possuída não equipa")
equal(fixed.ToolPower, Config.Power, "Ferramenta não possuída não equipa")
equal(fixed.EquippedPet, nil, "Pet inexistente descartado")
equal(fixed.Xp, 0, "XP NaN vira 0")
equal(fixed.MissionIndex, #Config.Missions + 1, "Índice de missão limitado")
equal(InventoryModel.fromData(Config, nil):Snapshot().Credits, 0, "Sem dados: jogador novo")
print("PASS: salvamento, ida e volta, e dados inválidos.")

-- Preferências: só chaves conhecidas e booleanos; salvas e carregadas.
local prefs = InventoryModel.new(Config)
equal(prefs:SetSettings("x"), false, "Preferências precisam ser tabela")
prefs:SetSettings({ GalaxyMute = true, GalaxyLowGraphics = false, Hack = true, GalaxyHideDust = "sim" })
equal(prefs.settings.GalaxyMute, true, "Chave conhecida salva")
equal(prefs.settings.Hack, nil, "Chave desconhecida descartada")
equal(prefs.settings.GalaxyHideDust, nil, "Valor não booleano descartado")
local restored = InventoryModel.fromData(Config, prefs:Serialize())
equal(restored:Snapshot().Settings.GalaxyMute, true, "Preferência volta após carregar")
print("PASS: preferências validadas e salvas.")

-- Gacha: chances somam 100, sorteio pelas faixas, garantia e equipamento.
for _, egg in ipairs(Config.Eggs) do
	local total = 0
	for _, entry in ipairs(egg.Odds) do total += entry[2] end
	equal(total, 100, "Chances do " .. egg.Name .. " somam 100%")
end
local hatcher = InventoryModel.new(Config)
hatcher.credits = 100000
local function fixed(value) return function() return value end end
local _, _, first = hatcher:HatchEgg("CometEgg", fixed(0.39))
equal(first.PetId, "Rokko", "Cometa: 0–40% é Rokko (ovo sem Lumini não usa a garantia)")
equal(hatcher.equippedPets[1], "Rokko", "Primeiro pet é equipado")
local _, _, second = hatcher:HatchEgg("CometEgg", fixed(0.40))
equal(second.PetId, "Nebbi", "Cometa: 40–75% é Nebbi")
equal(hatcher.equippedPets[1], "Nebbi", "Pet melhor substitui o mais fraco (1 espaço)")
equal(#hatcher.equippedPets, 1, "Nível 1: um espaço de pet")
local _, _, third = hatcher:HatchEgg("StarEgg", fixed(0))
equal(third.PetId, "Lumini", "Estelar: 0–70% é Lumini (já tem pets: sorteio normal)")
equal(hatcher.equippedPets[1], "Nebbi", "Pet pior não troca o equipado")
local _, _, rare = hatcher:HatchEgg("CometEgg", fixed(0.999))
equal(rare.PetId, "Glacio", "Cometa: 95–100% é Glacio")
local before = hatcher.credits
local _, _, dup = hatcher:HatchEgg("CometEgg", fixed(0.1))
equal(dup.Duplicate, true, "Rokko repetido")
equal(hatcher.credits, before - 600 + 300, "Repetido devolve 300 de 600")
equal(select(1, hatcher:HatchEgg("Unknown")), false, "Ovo inválido")
print("PASS: gacha com chances, garantia inicial, repetidos e equipamento.")

-- Garantia de raro: 9 aberturas sem Raro+ → a 10ª do mesmo ovo é Raro ou Épico.
local lucky = InventoryModel.new(Config)
lucky.credits = 100000
lucky.ownedPets.Rokko = true -- já tem pet: sem a garantia do pet inicial
local commonRoll = function() return 0 end -- Estelar: 0 → Lumini (Comum)
for index = 1, Config.PityOpens - 1 do
	local _, _, result = lucky:HatchEgg("StarEgg", commonRoll)
	equal(result.Pity, false, "Abertura " .. index .. " sem garantia")
end
equal(lucky.pity.StarEgg, Config.PityOpens - 1, "Contador da garantia")
local _, _, guaranteed = lucky:HatchEgg("StarEgg", commonRoll)
equal(guaranteed.Pity, true, "10ª abertura usa a garantia")
equal(guaranteed.PetId, "Nebbi", "Estelar garante Nebbi (único Raro+ do ovo)")
equal(lucky.pity.StarEgg, 0, "Garantia zera o contador")
-- Um Raro sorteado naturalmente também zera o contador.
lucky:HatchEgg("StarEgg", commonRoll)
lucky:HatchEgg("StarEgg", function() return 0.99 end) -- 99 → Nebbi
equal(lucky.pity.StarEgg, 0, "Raro natural zera o contador")
-- Contadores são por ovo e são salvos.
lucky:HatchEgg("CometEgg", function() return 0 end) -- Rokko (Incomum)
equal(lucky.pity.CometEgg, 1, "Contador separado por ovo")
equal(InventoryModel.fromData(Config, lucky:Serialize()).pity.CometEgg, 1, "Garantia salva")
print("PASS: garantia de raro por ovo.")

-- Abrir 3: cobra 3× o preço, devolve três resultados; quantidade inválida recusada.
local triple = InventoryModel.new(Config)
triple.credits = 3 * 600
local ok, message, results = triple:HatchEggs("CometEgg", Config.MultiOpen, function() return 0.5 end)
equal(ok, true, "Abre 3 ovos")
equal(#results, 3, "Três resultados")
equal(results[1].PetId, "Nebbi", "0,5 no Cometa → Nebbi")
equal(results[2].Duplicate, true, "Segundo Nebbi é repetido")
equal(triple.credits, 300 + 300, "Paga 1.800 e recebe 2 reembolsos de 300")
equal(type(message), "string", "Mensagem resumida")
equal(select(1, triple:HatchEggs("CometEgg", 2)), false, "Só 1 ou 3")
triple.credits = 1000
equal(select(1, triple:HatchEggs("CometEgg", 3)), false, "Sem saldo para 3")
equal(triple.credits, 1000, "Recusa não cobra")
print("PASS: abrir 3 ovos.")

-- Prêmio diário: sequência por dia UTC, recomeça se pular um dia, ciclo de 7.
local daily = InventoryModel.new(Config)
local today = 20000
equal(daily:DailyAvailable(today), true, "Prêmio disponível no primeiro dia")
local _, _, day1 = daily:ClaimDaily(today)
equal(day1.Day, 1, "Dia 1")
equal(daily.credits, Config.DailyRewards[1].Credits, "Créditos do dia 1")
equal(select(1, daily:ClaimDaily(today)), false, "Não resgata duas vezes no mesmo dia")
local _, _, day2 = daily:ClaimDaily(today + 1)
equal(day2.Day, 2, "Dia seguinte continua a sequência")
local _, _, reset = daily:ClaimDaily(today + 3)
equal(reset.Day, 1, "Pular um dia recomeça a sequência")
for offset = 4, 9 do daily:ClaimDaily(today + offset) end
local _, _, cycle = daily:ClaimDaily(today + 10)
equal(cycle.Day, 1, "Depois do dia 7 o calendário recomeça")
equal(cycle.Streak, 8, "A sequência total continua contando")
daily.rebirths = 2
local _, _, boosted = daily:ClaimDaily(today + 11)
equal(boosted.Credits, math.floor(Config.DailyRewards[2].Credits * 1.5), "Créditos × bônus de venda")
print("PASS: prêmio diário.")

-- Venda automática: só a partir do nível configurado, pela taxa reduzida.
local seller = InventoryModel.new(Config)
equal(select(1, seller:SetAutoSell(true)), false, "Bloqueada antes do nível")
seller.xp = Config.Progression.LevelXp[Config.AutoSell.Level]
equal(select(1, seller:SetAutoSell(true)), true, "Liga no nível de desbloqueio")
equal(seller:CanAutoSell(), true, "Pode vender automaticamente")
for _ = 1, 4 do seller:Add("Crystal") end
local earned = seller:AutoSellAll()
equal(earned, math.floor(4 * 30 * Config.AutoSell.Rate), "4 cristais a 80%")
equal(seller.weight, 0, "Mochila esvaziada")
equal(select(1, seller:SetAutoSell("sim")), false, "Valor inválido recusado")
print("PASS: venda automática.")

-- Contratos: só depois da campanha; concluir paga e troca por outro.
local veteran = InventoryModel.new(Config)
veteran:FillContracts()
equal(#veteran.contracts, 0, "Sem contratos durante a campanha")
veteran.missionIndex = #Config.Missions + 1
veteran:FillContracts(function() return 0 end) -- 0 → contrato de mineração do melhor minério
equal(#veteran.contracts, Config.Contracts.Slots, "Três contratos ativos")
local first = veteran.contracts[1]
equal(first.Kind, "Mine", "Primeiro contrato é de mineração")
equal(first.Target, "Copper", "Com poder 5, o melhor minério em até 6 golpes é o cobre")
local creditsBefore = veteran.credits
for _ = 1, first.Count - 1 do veteran:UpdateContracts("Mine", "Copper", 1) end
equal(veteran.contracts[1].Progress, first.Count - 1, "Progresso do contrato")
equal(#veteran:UpdateContracts("Mine", "Iron", 1), 0, "Outro minério não conta")
local finished = veteran:UpdateContracts("Mine", "Copper", 1, function() return 0.9 end)
equal(#finished >= 1, true, "Contrato concluído")
equal(veteran.credits - creditsBefore >= first.Credits, true, "Recompensa paga")
equal(veteran.contracts[1].Kind, "Hatch", "Contrato concluído é trocado por um novo")
local reloaded = InventoryModel.fromData(Config, veteran:Serialize())
equal(#reloaded.contracts, Config.Contracts.Slots, "Contratos salvos")
equal(reloaded.contracts[1].Kind, "Hatch", "Contrato preservado")
local tampered = InventoryModel.fromData(Config, { Version = InventoryModel.SaveVersion, MissionIndex = #Config.Missions + 1,
	Contracts = { { Kind = "Mine", Target = "Unobtainium", Count = 5 }, { Kind = "Hack", Count = 1 } } })
equal(#tampered.contracts, Config.Contracts.Slots, "Contratos inválidos descartados e repostos")
print("PASS: contratos da Orion.")

-- Contratos ativos não se repetem quando o sorteio varia.
local varied = InventoryModel.new(Config)
varied.missionIndex = #Config.Missions + 1
local sequence = { 0, 0, 0, 0, 0.5, 0.9 } -- mineração (cobre) duas vezes, depois vendas, depois ovos
local position = 0
varied:FillContracts(function()
	position = position % #sequence + 1
	return sequence[position]
end)
local seen = {}
for _, contract in ipairs(varied.contracts) do
	local key = contract.Kind .. tostring(contract.Target)
	equal(seen[key], nil, "Contrato repetido: " .. key)
	seen[key] = true
end
print("PASS: contratos distintos.")

-- Loja de Fragmentos: melhorias permanentes, custo por nível, limite e efeitos.
local buyer = InventoryModel.new(Config)
equal(select(1, buyer:BuyPerk("Capacity")), false, "Sem Fragmentos")
equal(select(1, buyer:BuyPerk("Unknown")), false, "Melhoria inválida")
buyer.fragments = 3 + 5 + 3 + 3
equal(select(1, buyer:BuyPerk("Capacity")), true, "Compra Bolsos nível 1")
equal(buyer.capacity, 22, "20 × 1,1 = 22")
equal(select(1, buyer:BuyPerk("Capacity")), true, "Compra Bolsos nível 2")
equal(buyer.capacity, 24, "20 × 1,2 = 24")
equal(buyer.fragments, 6, "Gastou 3 + 5")
buyer:BuyPerk("Sale")
buyer:Add("Crystal")
equal(buyer:Sell(), 31, "Cristal 30 × 1,05 = 31")
buyer:BuyPerk("Power")
equal(buyer:GetMiningPower(), 5.25, "Poder 5 × 1,05")
equal(buyer.fragments, 0, "Fragmentos gastos")
buyer.credits = 60000
buyer:Rebirth()
equal(buyer.capacity, 24, "Bolsos continuam após renascer")
equal(buyer.perks.Sale, 1, "Melhorias mantidas ao renascer")
local kept = InventoryModel.fromData(Config, buyer:Serialize())
equal(kept.capacity, 24, "Melhorias salvas")
local maxed = InventoryModel.fromData(Config, { Perks = { Capacity = 99, Hack = 3 } })
equal(maxed.perks.Capacity, #Config.Perks[1].Costs, "Nível limitado ao máximo")
equal(maxed.perks.Hack, nil, "Melhoria desconhecida descartada")
maxed.fragments = 100
equal(select(1, maxed:BuyPerk("Capacity")), false, "Não passa do nível máximo")
print("PASS: loja de Fragmentos.")


-- Tempo de jogo do Top 50: conta só online, não volta e é salvo.
local runner = InventoryModel.new(Config)
runner:AddPlayTime(90.5)
runner:AddPlayTime(-30)
equal(runner.playSeconds, 90.5, "Tempo negativo não volta o relógio")
equal(runner:Snapshot().PlaySeconds, 90, "Estado do jogador em segundos inteiros")
equal(InventoryModel.fromData(Config, runner:Serialize()).playSeconds, 90, "Tempo de jogo salvo")
local old = InventoryModel.fromData(Config, { Credits = 10 })
equal(old.playSeconds, 0, "Perfil antigo começa a contar agora")
old:AddPlayTime(60)
equal(InventoryModel.fromData(Config, old:Serialize()).playSeconds, 60, "E continua contando depois de salvar")
print("PASS: tempo de jogo do Top 50.")
