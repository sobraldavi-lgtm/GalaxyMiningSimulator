-- Regras do Buraco Sem Fundo, das constelações, das expedições e do salvamento v6.
-- Uso (na raiz do projeto): luau tests/pit.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local PitRun = require("../src/server/PitRun")
local Config = require("../src/shared/MiningConfig")
local Monetization = require("../src/shared/Monetization")
local settings = Config.Pit

local function equal(actual, expected, message)
	if actual ~= expected then error(string.format("%s: esperado %s, veio %s", message, tostring(expected), tostring(actual)), 2) end
end
local function check(value, message) if not value then error(message, 2) end end
local function powerAt(depth) return InventoryModel.PitPowerAt(Config, depth) end

-- ---------- Força pedida ----------
for depth = 1, 500 do check(powerAt(depth) > powerAt(depth - 1), "A força pedida sempre cresce: andar " .. depth) end
for _, point in ipairs(settings.Power) do check(math.abs(powerAt(point[1]) / point[2] - 1) < 1e-9, "Ponto da configuração no andar " .. point[1]) end
check(powerAt(400) < 1e22, "Andar 400 ainda é um número que dá para mostrar")

-- Uma descida com sorteio controlado: rolls é consumida em ordem e depois repete o último valor.
local function newRun(options, rolls)
	local index = 0
	options.Start, options.Best = options.Start or 0, options.Best or 0
	options.PowerAt = powerAt
	return PitRun.new(settings, options, 0, function()
		index += 1
		return rolls and (rolls[index] or rolls[#rolls]) or 0
	end)
end
-- Quebra tudo o que houver no andar, com força de sobra, no instante now.
local function clear(run, now)
	run:Step(run.LandsAt or now, 1)
	local all = {}
	for index = 1, #run.Rocks do
		local _, events = run:Hit(index, nil, 1e30, now)
		for _, event in ipairs(events) do table.insert(all, event) end
	end
	return all
end
local function has(events, kind)
	for _, event in ipairs(events) do if event.Kind == kind then return event end end
	return nil
end

-- ---------- Um andar ----------
do
	local run = newRun({})
	equal(run.Phase, "fall", "Começa caindo") equal(run.Depth, 1, "Primeiro andar") equal(run.Kind, "Normal", "Primeiro andar é simples")
	local result = run:Hit(1, nil, 100, 0)
	equal(result.Refused, "fall", "Não dá para bater caindo")
	run:Step(settings.Fall - 0.01, 1) equal(run.Phase, "fall", "Ainda caindo")
	check(has(run:Step(settings.Fall, 1), "land"), "Chegou")
	equal(run.EndsAt, settings.Fall + settings.StartTime, "O relógio não corre na queda")
	local life = powerAt(1) * settings.Blows / 3
	check(math.abs(run.Rocks[1].Max / life - 1) < 1e-9, "Vida do andar dividida entre as pedras")
	result = run:Hit(1, nil, 10, 2)
	equal(result.Damage, 10, "Dano = poder") check(math.abs(result.Remaining - (life - 10)) < 1e-6, "Vida restante")
	equal(run:Hit(9, nil, 10, 2).Refused, "broken", "Pedra que não existe")
	run:Hit(1, nil, 1e9, 3) equal(run:Hit(1, nil, 10, 3).Refused, "broken", "Pedra já quebrada")
	run:Hit(2, nil, 1e9, 3)
	local _, events = run:Hit(3, nil, 1e9, 11.1)
	equal(has(events, "broken").Depth, 1, "Pedra quebrada diz de que andar era, mesmo depois de descer")
	local cleared = has(events, "cleared")
	check(cleared and cleared.New, "Andar inédito vencido") equal(cleared.Cores, 2, "Inédito paga dobrado")
	check(math.abs(run.Time - (settings.StartTime - 10 + settings.FloorTime)) < 1e-9, "Gastou 10 s e ganhou " .. settings.FloorTime)
	equal(run.Depth, 2, "Desce sozinho") equal(run.Phase, "fall", "Caindo de novo")
end

-- ---------- Paradas, cartas e subida ----------
do
	local run = newRun({ Best = 3 }, { 0 })
	local now = 1
	for floor = 1, 5 do
		now += 2
		local events = clear(run, now)
		equal(has(events, "cleared").New, floor > 3, "Inédito só depois do recorde")
	end
	equal(run.Phase, "stop", "Para no andar 5") equal(run.Depth, 5, "Ainda no 5") equal(run.Best, 5, "Recorde sobe andar por andar")
	equal(run.Cores, 3 + 4, "3 repetidos + 2 inéditos em dobro") equal(#run.Options, 3, "Três cartas")
	local seen = {}
	for _, id in ipairs(run.Options) do check(not seen[id], "Cartas não se repetem") seen[id] = true end
	local time = run:TimeLeft(now + 1000)
	equal(time, run.Time, "O relógio para na parada")
	equal(#run:Step(now + 1000, 1e9), 0, "Nada acontece na parada")
	check(not run:Pick(7, now), "Carta inexistente") check(not run:Pick("x", now), "Escolha inválida") check(not run:Reroll(), "Sem troca sem a estrela")
	run:Leave()
	equal(run.Result, "left", "Subiu") local cores, ores = run:Haul()
	equal(cores, 7, "Leva tudo") equal(ores, settings.Ores * 5, "Créditos por andar")
	check(not run:Pick(1, now), "Acabou")
end
do -- o tempo acaba: metade; com a estrela, três quartos
	local run = newRun({ Best = 100 })
	run:Step(settings.Fall, 1) clear(run, 2)
	run:Step(run.LandsAt, 1)
	local events = run:Step(run.EndsAt, 1)
	equal(has(events, "over").Result, "timeout", "Tempo esgotado") equal(run.Kept, settings.Keep, "Fica metade")
	equal(run:Hit(1, nil, 1, 999).Refused, "over", "Descida encerrada")
	local lucky = newRun({ Best = 100, Perks = { Keep = 0.25, Time = 10, Floor = 0.5, Treasure = 0.25 } })
	equal(lucky.Time, settings.StartTime + 10, "Estrela: começa com mais tempo")
	clear(lucky, 2) equal(lucky.Cores, 1.25, "Estrela: tesouro maior")
	lucky:Step(lucky.LandsAt, 1) lucky:Leave()
	equal(lucky.Result, "gone", "Desistir no meio do andar") equal(lucky.Kept, 0.75, "Estrela: guarda mais")
end
do -- uma carta para começar, quatro para escolher e uma troca de cartas
	local run = newRun({ Perks = { Cards = 1, Choices = 1, Rerolls = 1 } })
	equal(run.Phase, "stop", "Carta antes de descer") equal(#run.Options, 4, "Quatro cartas")
	check(run:Reroll(), "Troca as cartas") check(not run:Reroll(), "Só uma vez")
	check(run:Pick(1, 0), "Escolheu") equal(run.Depth, 1, "Agora desce")
end

-- ---------- Efeito de cada carta ----------
local function armed(cards, kind)
	local run = newRun({ Best = 1e6 }, { 0.999 })
	for id, amount in pairs(cards) do run.Cards[id] = amount end
	run.Depth = (kind == "Boss" and settings.Boss or 7) - 1
	run:NextFloor(0, 1)
	run:Step(run.LandsAt, 1)
	return run
end
local E = settings.Effects
equal(armed({ Arm = 2 }):Force(), 1 + 2 * E.Arm, "Braço de Broca soma") equal(armed({ Glass = 1, Pan = 1 }):Force(), 2 + E.Pan, "Tudo ou Nada + Panela")
do local run = armed({ Snow = 1 }) run.Cleared = 10 check(math.abs(run:Force() - 1.3) < 1e-9, "Bola de Neve cresce por andar") end
do local plain, soft = armed({}), armed({ Shell = 1 }) check(math.abs(soft.Rocks[1].Max / plain.Rocks[1].Max - 0.85) < 1e-9, "Casca de Ovo") end
do local run = armed({ Dynamite = 1 }) check(math.abs(run.Rocks[1].Life / run.Rocks[1].Max - 0.8) < 1e-9, "Dinamite") end
do
	local run = armed({ Echo = 1 })
	for index = 1, 4 do equal(run:Hit(1, nil, 1, 2).Damage, 1, "Golpe " .. index) end
	local fifth = run:Hit(1, nil, 1, 2) equal(fifth.Damage, 3, "Quinto golpe triplo") check(fifth.Echo, "Marcado como eco")
end
do local run = armed({ Eye = 1 }) run.roll = function() return 0 end local hit = run:Hit(1, nil, 1, 2) equal(hit.Damage, E.EyeFactor, "Olho Clínico") end
do
	local run = armed({ SixSeven = 1 })
	run.Blows = 66
	local hit = run:Hit(1, nil, 0.001, 2) equal(hit.Remaining, 0, "Golpe 67 quebra na hora") check(hit.SixSeven, "Marcado")
	local boss = armed({ SixSeven = 1 }, "Boss") boss.Blows = 66
	equal(boss:Hit(1, nil, 1, 2).Damage, E.SixSevenBoss, "No Rochedo o 67 é forte, mas não acaba com a luta")
end
do
	local run = armed({ Spark = 1 })
	local before = run.Rocks[2].Life
	run:Hit(1, nil, 1e30, 2)
	check(run.Rocks[2].Life < before and run.Rocks[2].Life > 0, "Estilhaço machuca mas não quebra")
end
do
	local run = armed({ Friend = 1 })
	local before = run.Rocks[1].Life
	run:Step(run.LandsAt + settings.FriendEvery, 10)
	check(math.abs(before - run.Rocks[1].Life - 10 * E.Friend) < 1e-6, "O fantasminha bate sozinho")
	run:Step(run.LandsAt + 2 * settings.FriendEvery + 0.1, 1e30) run:Step(run.LandsAt + 9, 1e30)
	local floor = run.Depth
	for step = 10, 20 do run:Step(step, 1e30) end
	check(run.Depth > floor, "O fantasminha também termina o andar")
end
do
	local run = armed({ Wind = 1 })
	check(has(run:Step(run.EndsAt, 1), "wind"), "Segundo Fôlego") equal(run.Phase, "dig", "Continua")
	check(has(run:Step(run.EndsAt, 1), "over"), "Só uma vez")
end
do -- Elevador Expresso: três andares pulados, pagos, sem passar da parada seguinte
	local run = newRun({ Best = 0, Start = 5 })
	run.Phase, run.Depth, run.Options = "stop", 5, { "Express" }
	equal(run:Pick(1, 0), "Express", "Pegou") equal(run.Depth, 9, "Do 5 para o 9") equal(run.Best, 8, "6, 7 e 8 contam") equal(run.Cleared, 3, "Vencidos")
	run.Options, run.Phase, run.Time = { "Clock" }, "stop", 20
	run:Pick(1, 0) equal(run.Time, 20 + E.Clock, "Relógio de Bolso") equal(run:Count("Clock"), 1, "Na mochila de cartas")
end
do -- limite por carta e raridade depois do Rochedo
	local run = newRun({})
	for _, card in ipairs(settings.Cards) do if card.Max then run.Cards[card.Id] = card.Max end end
	run:Offer(1, false)
	for _, id in ipairs(run.Options) do check(id == "Clock" or id == "Express", "Só cartas sem limite sobram") end
	run.Cards = {} run:Offer(2, false)
	for _, id in ipairs(run.Options) do for _, card in ipairs(settings.Cards) do if card.Id == id then check(card.Rarity >= 2, "Depois do Rochedo, só rara ou épica") end end end
	for _, card in ipairs(settings.Cards) do check(card.Name and card.Text and card.Icon and settings.Rarities[card.Rarity], "Carta completa: " .. card.Id) end
end
do -- trocas da toupeira
	local run = newRun({})
	run.Phase, run.Options, run.Cores, run.Ores, run.Time = "stop", { "Arm" }, 40, 20, 50
	run.Deal = { Id = "Epic", Card = "Friend" }
	equal(run:Pick("Deal", 0), "Friend", "Carta épica") equal(run.Cores, 20, "Metade do tesouro")
	run.Phase, run.Options, run.Time, run.Deal = "stop", { "Arm" }, 50, { Id = "Double" }
	equal(run:Pick("Deal", 0), "Deal", "Aposta") equal(run.Time, 38, "Custa segundos") equal(run.Cores, 30, "Paga em tesouro")
	run.Phase, run.Deal = "stop", nil check(not run:Pick("Deal", 0), "Sem troca na mesa")
end

-- ---------- Rochedo, ponto fraco e desabamento ----------
do
	local run = armed({}, "Boss")
	equal(run.Kind, "Boss", "Rochedo a cada " .. settings.Boss) equal(#run.Rocks, 1, "Uma pedra só")
	local spot = run.Rocks[1].Spot
	check(spot >= 1 and spot <= 3, "Um ponto fraco")
	equal(run:Hit(1, spot, 1, 2).Damage, settings.SpotFactor, "Ponto fraco: dobro") equal(run:Hit(1, spot % 3 + 1, 1, 2).Damage, 1, "Fora dele: normal")
	for _ = 2, settings.SpotHits do run:Hit(1, spot, 1, 2) end
	check(run.Rocks[1].Spot ~= spot, "O ponto muda de lugar")
	local events = run:Step(run.nextFall, 1, { X = 1, Z = 2 })
	local warn = has(events, "warn")
	check(warn and warn.X == 1 and warn.Z == 2, "A sombra aparece onde o jogador está")
	check(has(run:Step(warn.At, 1, { X = 1, Z = 2 }), "struck"), "Ficou parado: tonto") equal(run:Hit(1, 1, 1, warn.At).Refused, "stunned", "Tonto não bate")
	run:Step(run.nextFall, 1, { X = 0, Z = 0 }) local fall = run.Falls[1]
	check(not has(run:Step(fall.At, 1, { X = settings.Cave.Radius + 1, Z = 0 }), "struck"), "Saiu de baixo")
	run.Cards.Pan = 1 run:Step(run.nextFall, 1, { X = 0, Z = 0 }) fall = run.Falls[1]
	check(not has(run:Step(fall.At, 1, { X = 0, Z = 0 }), "struck"), "Capacete de Panela")
	local before = run.Cores
	local _, done = run:Hit(1, nil, 1e30, run.LandsAt + 30)
	check(has(done, "cleared").Boss and has(done, "stop"), "Rochedo vencido abre parada") equal(run.Cores - before, 1 + settings.Cores.Boss, "Prêmio do Rochedo")
end

-- Descida inteira com sorteio de verdade: nunca trava, nunca passa do tempo, sempre termina.
do
	local rnd = 12345
	local function roll() rnd = (rnd * 1103515245 + 12345) % 2147483648 return rnd / 2147483648 end
	for start = 0, 40 do
		local run = PitRun.new(settings, { Start = start * 5, Best = start * 5 + 11, PowerAt = powerAt, Perks = { Cards = start % 2, Choices = start % 3 // 2 } }, 0, roll)
		local now, power, steps = 0, powerAt(start * 5 + 15), 0
		while not run:Over() do
			steps += 1 now += 0.2
			check(steps < 60000, "Descida sem fim")
			if run.Phase == "stop" then
				if run.Deal and roll() < 0.5 then run:Pick("Deal", now) else run:Pick(1 + math.floor(roll() * #run.Options), now) end
			else
				run:Step(now, power, { X = 0, Z = 0 })
				for index, rock in ipairs(run.Rocks) do if run.Phase == "dig" and rock.Life > 0 then run:Hit(index, rock.Spot, power, now) break end end
			end
			local view = run:View(now)
			check(view.Depth == run.Depth and view.Time >= 0 and view.Cores >= 0, "Foto da descida")
		end
		local cores, ores = run:Haul()
		check(cores >= 0 and ores >= 0 and cores == cores, "Prêmio válido")
		check(run.Best >= start * 5 + 11, "Recorde nunca diminui")
	end
end

-- ---------- Modelo: recorde, licença, prêmio e boost ----------
do
	local inv = InventoryModel.new(Config, Monetization)
	equal(inv:PitStart(), 0, "Quem nunca desceu começa do zero")
	inv.credits, inv.relics, inv.xp, inv.zones.East, inv.zones.West = 1e9, { TerraNova = 1 }, 1e9, true, true
	local ok, reason = inv:UnlockZone("Vulkar")
	check(not ok and reason:find("andar 25"), "Vulkar pede o andar 25: " .. tostring(reason))
	check(inv:ReachDepth(25), "Recorde") check(not inv:ReachDepth(25), "Repetir não é recorde") equal(inv.pitBest, 25, "Guardado")
	check(inv:UnlockZone("Vulkar"), "Licença liberada")
	inv.power = 1e9 equal(inv:PitStart(), 5, "Começa 20 andares acima do recorde") inv.pitBest = 48 equal(inv:PitStart(), 25, "Sempre logo depois de uma parada")
	inv.power = 1 equal(inv:PitStart(), 0, "Renasceu fraco: começa mais acima")
	inv.power = 1000 inv.boosts.Mining = 100
	check(inv:GetMiningPower() > inv:PitPower() * 1.5, "Boost pago não vale no Buraco")
	local credits, worth = inv.credits, inv:BestViableOre().Value * inv:GetSaleMultiplier()
	local prize = inv:FinishPit(12.9, 10, 5)
	equal(prize.Cores, 12, "Núcleos inteiros") equal(prize.Credits, math.floor(worth * 10), "Créditos em minérios") equal(inv.credits - credits, prize.Credits, "Pago")
	inv.pitBest = settings.Bottom - 1 local relics = inv:RelicBonus() inv.pitBest = settings.Bottom
	check(math.abs(inv:RelicBonus() - relics - settings.Scarf.Power) < 1e-9 and inv:HasScarf(), "Cachecol da Vó")
end
local previous = 0
for _, zone in ipairs(Config.Zones) do
	if zone.Planet and zone.Planet ~= "TerraNova" then
		equal(zone.Depth % settings.Boss, 0, zone.Id .. ": o andar pedido é de Rochedo") check(zone.Depth > previous or zone.Id == "Vulkar", zone.Id .. ": mais fundo a cada mundo")
		previous = zone.Depth
	end
end
equal(#settings.Rooms, settings.Bottom // settings.Boss, "Uma página por Rochedo até o fundo")

-- ---------- Constelações ----------
do
	local inv = InventoryModel.new(Config)
	check(not inv:LightStar("Cat1"), "Sem Núcleos") inv.cores = 1e6
	check(not inv:LightStar("Cat2"), "Fora de ordem") check(not inv:LightStar("Nada"), "Desconhecida")
	local power, sale, capacity = inv:GetMiningPower(), inv:GetSaleMultiplier(), inv.capacity
	local before = inv.cores check(inv:LightStar("Cat1"), "Acendeu") equal(before - inv.cores, Config.Sky[1].Stars[1].Cost, "Custo")
	check(not inv:LightStar("Cat1"), "Já acesa") check(inv:GetMiningPower() > power, "Mais poder")
	for _, group in ipairs(Config.Sky) do
		for index, star in ipairs(group.Stars) do
			check(star.Text and star.Cost > (index > 1 and group.Stars[index - 1].Cost or 0), "Preço cresce: " .. star.Id)
			inv:LightStar(star.Id)
		end
	end
	equal(inv:SkyCount(), 18, "Dezoito estrelas") check(inv:GetSaleMultiplier() > sale and inv.capacity > capacity, "Venda e carga")
	local total = Config.Sky[1].Complete.Power for _, star in ipairs(Config.Sky[1].Stars) do total += star.Power end
	check(math.abs(inv:SkyBonus("Power") - total) < 1e-9, "Constelação completa soma o bônus")
	local perks = inv:PitPerks() check(perks.Cards == 1 and perks.Choices == 1 and perks.Rerolls == 1 and perks.Keep == 0.25, "Bônus do Buraco")
	equal(inv:ExpeditionSlots(), Config.Expeditions.Slots + 1, "Mais uma vaga")
end

-- ---------- Expedições ----------
do
	local inv = InventoryModel.new(Config)
	inv.ownedPets.Lumini, inv.ownedPets.Rock = true, nil
	check(not inv:SendPet("Lumini", "Walk", 1000), "Abre com o Abismo") inv.zones.West = true
	check(not inv:SendPet("Nada", "Walk", 1000) and not inv:SendPet("Lumini", "Nada", 1000), "Pedidos inválidos")
	inv:EquipPet("Lumini") check(inv:SendPet("Lumini", "Walk", 1000), "Partiu") check(not inv:IsPetEquipped("Lumini"), "Sai do lado do jogador")
	check(not inv:EquipPet("Lumini") and not inv:SendPet("Lumini", "Walk", 1000), "Está viajando")
	check(not inv:ClaimExpedition("Lumini", 1000 + 15 * 60 - 1), "Ainda não voltou")
	local pay = table.clone(inv.expeditions[1])
	local copy = InventoryModel.fromData(Config, inv:Serialize()) equal(copy.expeditions[1].Credits, pay.Credits, "Salva o prêmio combinado")
	local credits = inv.credits check(inv:ClaimExpedition("Lumini", 1e9), "Pode demorar quanto quiser") equal(inv.credits - credits, pay.Credits, "Paga o combinado")
	equal(inv.cores, pay.Cores, "Núcleos") check(not inv:ClaimExpedition("Lumini", 1e9), "Uma vez só")
	local last = math.huge
	for _, option in ipairs(Config.Expeditions.Options) do check(option.Rate <= last, "Viagem longa paga menos por minuto") last = option.Rate end
end

-- ---------- Perder para um Rochedo ensina ----------
do
	local function blow(best, lesson)
		local run = newRun({ Start = 24, Best = best, Lesson = lesson })
		equal(run.Kind, "Boss", "Andar 25 é Rochedo") run:Step(run.LandsAt, 1)
		local result = run:Hit(1, nil, 10, run.LandsAt) return result.Damage, run
	end
	local plain, learned = blow(24, 0), blow(24, 0.45)
	check(math.abs(learned / plain - 1.45) < 1e-9, "Três derrotas: +45% nele") equal(blow(25, 0.45), plain, "Só contra o Rochedo que ainda não foi vencido")
	local _, run = blow(24, 0.45) equal(run:View(0).Lesson > 0.44, true, "O cliente recebe o bônus")
	local inv = InventoryModel.new(Config) inv.pitBest = 24
	for _ = 1, 20 do inv:LearnPit() end
	check(math.abs(inv:PitLesson() - settings.LessonMax * settings.LessonPower) < 1e-9, "Tem teto")
	equal(InventoryModel.fromData(Config, inv:Serialize()).pitLessons, settings.LessonMax, "Fica salvo") equal(InventoryModel.fromData(Config, { Version = 6, PitLessons = 1e9 }).pitLessons, settings.LessonMax, "Valor inválido respeita o teto")
	inv:ReachDepth(25) equal(inv:PitLesson(), 0, "Venceu: zera para o próximo") inv:LearnPit() inv:ReachDepth(26) check(inv:PitLesson() > 0, "Andar comum não apaga")
end

-- ---------- Salvamento v6 e missões ----------
do
	local inv = InventoryModel.new(Config)
	inv.pitBest, inv.cores, inv.sky = 77, 321, { Cat1 = true, Pig1 = true, Pig3 = true }
	local copy = InventoryModel.fromData(Config, inv:Serialize())
	equal(copy.pitBest, 77, "Recorde") equal(copy.cores, 321, "Núcleos") check(copy.sky.Cat1 and copy.sky.Pig1 and not copy.sky.Pig3, "Estrela fora de ordem é descartada")
	local broken = InventoryModel.fromData(Config, { Version = 6, PitBest = -4, Cores = 0 / 0, Sky = "x", Expeditions = { 7, { Pet = "Lumini" }, { Pet = "Lumini", Option = "Walk" } } })
	equal(broken.pitBest, 0, "Recorde inválido") equal(broken.cores, 0, "Núcleos inválidos") equal(#broken.expeditions, 0, "Viagem sem pet próprio")
end
equal(#Config.LegacyMissions5, 42, "Lista da versão 5")
local indexOf = {}
for index, mission in ipairs(Config.Missions) do indexOf[mission.Id] = index end
for index, id in ipairs(Config.LegacyMissions5) do
	check(indexOf[id], "Missão antiga ainda existe: " .. id)
	equal(InventoryModel.fromData(Config, { Version = 5, MissionIndex = index }).missionIndex, indexOf[id], "Versão 5 cai na mesma missão: " .. id)
end
equal(Config.Missions[InventoryModel.fromData(Config, { Version = 5, MissionIndex = 43 }).missionIndex].Id, "Pit275", "Quem tinha zerado ganha o fim da história")
local last = Config.Missions[#Config.Missions]
equal(last.Id, "Pit300", "A última missão é o fundo do buraco") equal(last.Count, settings.Bottom, "No andar da Vó")
do -- a missão de profundidade conclui no andar certo
	local inv = InventoryModel.new(Config)
	inv.missionIndex = indexOf.PitFirst
	local _, missions = inv:ReachDepth(4) equal(#missions, 0, "Ainda não") _, missions = inv:ReachDepth(5) equal(missions[1].Id, "PitFirst", "Andar 5")
	inv.missionIndex, inv.cores = indexOf.FirstStar, 100 inv:LightStar("Cat1") equal(inv:Progress(nil)[1].Id, "FirstStar", "Primeira estrela")
	inv.missionIndex, inv.zones.West, inv.ownedPets.Lumini = indexOf.FirstTrip, true, true inv:SendPet("Lumini", "Walk", 0)
	equal(inv:Progress("Expedition")[1].Id, "FirstTrip", "Primeira expedição")
end
print("pit.spec: tudo certo")
