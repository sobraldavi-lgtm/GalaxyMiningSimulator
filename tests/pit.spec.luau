-- Regras do Buraco Sem Fundo, das constelações, das expedições e do salvamento v6.
-- Uso (na raiz do projeto): luau tests/pit.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local PitRun = require("../src/server/PitRun")
local Config = require("../src/shared/MiningConfig")
local Monetization = require("../src/shared/Monetization")
local PitDaily = require("../src/shared/PitDaily")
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

-- ---------- Andares que só existem no fundo ----------
local function deep(kind, cards)
	local run = newRun({ Best = 1e6, Cards = cards }, { 0.4 })
	run.Depth = 399 -- longe dos andares de estreia
	run.roll = function() return 0.4 end
	run:NextFloor(0, 1) run.Kind = nil
	run.settings = setmetatable({ Weights = { Normal = 0, Swarm = 0, Big = 0, Vault = 0, Cave = 0, Queue = kind == "Queue" and 1 or 0, Jelly = kind == "Jelly" and 1 or 0, Nap = kind == "Nap" and 1 or 0 } }, { __index = settings })
	run.Depth = 400 run:NextFloor(0, 1) run:Step(run.LandsAt, 1)
	equal(run.Kind, kind, "Andar escolhido")
	return run
end
for _, id in ipairs({ "Queue", "Jelly", "Nap" }) do
	local kind = settings.Kinds[id]
	check(kind.From > 250 and kind.From < settings.Bottom and kind.From % settings.Boss ~= 0, id .. " só aparece no fundo")
	local run = newRun({ Best = kind.From - 1 }) run.Depth = kind.From - 1 run:NextFloor(0, 1) equal(run.Kind, id, "Estreia garantida: " .. id)
	run = newRun({ Best = kind.From }) run.Depth = kind.From - 1 run:NextFloor(0, 1) equal(run.Kind, "Normal", "Depois da primeira visita é sorteio")
end
do -- quem está antes do 250 nunca vê os andares novos
	local run = newRun({ Best = 1e6 }, { 0.999 })
	for depth = 3, 249 do run.Depth = depth - 1 run:NextFloor(0, 1) check(not settings.Kinds[run.Kind].From, "Andar " .. depth .. " é dos antigos") end
end
do -- Fila do Pão: uma de cada vez, na ordem das senhas
	local run = deep("Queue")
	local turns, seen = {}, {}
	for index, rock in ipairs(run.Rocks) do turns[rock.Turn] = index seen[rock.Turn] = true end
	for turn = 1, 4 do check(seen[turn], "Senha " .. turn) end
	local blows = run.Blows
	equal(run:Hit(turns[2], nil, 1, 2).Refused, "turn", "Furou a fila") equal(run.Blows, blows, "Golpe recusado não conta") check(run:IsHot(turns[1]) and not run:IsHot(turns[2]), "Só a da vez fica marcada")
	for turn = 1, 3 do run:Hit(turns[turn], nil, 1e30, 2) equal(run:Turn(), turn + 1, "Chamou a próxima senha") end
	check(has(select(2, run:Hit(turns[4], nil, 1e30, 2)), "cleared"), "A última senha fecha o andar")
	local helper = deep("Queue") helper.Cards.Friend = 1
	for index, rock in ipairs(helper.Rocks) do turns[rock.Turn] = index end
	equal(has(helper:Step(helper.nextFriend, 1), "friend").Rock, turns[1], "O fantasminha também respeita a fila")
end
do -- Gelatina: cada uma vira duas
	local run = deep("Jelly")
	equal(#run.Rocks, 2, "Duas inteiras") local whole = run.Rocks[1].Max
	local _, events = run:Hit(1, nil, 1e30, 2) local split = has(events, "split")
	check(split and #split.Into == 2 and #run.Rocks == 4, "Virou duas") check(math.abs(run.Rocks[3].Max - whole * settings.Kinds.Jelly.Split) < 1e-6 * whole, "Metades menores")
	check(not has(events, "cleared"), "Ainda não acabou") run:Hit(3, nil, 1e30, 2) check(#run.Rocks == 4, "Metade não se divide de novo")
	check(run:Score() % 100 > 0 and run:Score() % 100 < 99, "Pontuação conta as metades")
	run:Hit(4, nil, 1e30, 2) run:Hit(2, nil, 1e30, 2) run:Hit(5, nil, 1e30, 2)
	check(has(select(2, run:Hit(6, nil, 1e30, 2)), "cleared"), "Seis pedras no total")
end
do -- Soneca: pedra ferida e esquecida recupera vida
	local run = deep("Nap") local heal = settings.Kinds.Nap.Heal
	local rock, now = run.Rocks[1], run.EndsAt - run.Time
	run:Hit(1, nil, rock.Max * 0.5, now) local hurt = rock.Life
	run:Step(now + heal.After - 0.1, 1) equal(rock.Life, hurt, "Ainda acordada")
	check(has(run:Step(now + heal.After + 0.6, 1), "snore") and rock.Asleep, "Dormiu") check(math.abs(rock.Life - hurt - rock.Max * heal.Part) < 1e-6 * rock.Max, "Cresceu um pouco")
	for step = 1, 40 do run:Step(now + 4 + step * 0.6, 1) end check(rock.Life <= rock.Max, "Nunca passa do tamanho dela")
	run:Hit(1, nil, 1, now + 30) check(not rock.Asleep, "Acordou com o golpe")
end
do -- cada andar novo dá tanto ou mais trabalho que o comum
	local function work(id) local kind = settings.Kinds[id] return kind.Life * (1 + 2 * (kind.Split or 0)) end
	for _, id in ipairs({ "Queue", "Jelly", "Nap" }) do check(work(id) >= settings.Kinds.Normal.Life, id .. " não facilita o fundo") end
end
for index, note in ipairs(settings.Notes) do
	check(note.Depth % settings.Stop == 0 and note.Depth % settings.Boss ~= 0 and note.Depth > 250 and note.Depth < settings.Bottom, "Bilhete em parada, longe do Rochedo")
	check(index == 1 or note.Depth > settings.Notes[index - 1].Depth, "Bilhetes em ordem")
end

-- ---------- Pedidos da Vó ----------
do
	local inv = InventoryModel.new(Config)
	inv.capacity = 1e9
	equal(inv:PotRequest(), nil, "Antes do 250 ela não liga") inv.pitBest = Config.Pot.From
	local item, wait = inv:PotRequest() equal(item, Config.Pot.Items[1], "Primeiro pedido") equal(wait, 0, "Na hora")
	check(not inv:PotMine("Iron"), "Minério errado") local credits, dish = inv.credits, nil
	for _ = 1, item.Count do check(not dish, "Só no último") dish = inv:PotMine(item.Ore) end
	equal(dish.Name, item.Name, "Entregou") equal(inv.credits - credits, dish.Credits, "Pagou") equal(inv.pot.Done, 1, "Na panela")
	item, wait = inv:PotRequest() equal(wait, Config.Pot.Wait, "Ela liga de novo mais tarde") check(not inv:PotMine(item.Ore), "Antes da hora não conta")
	equal(inv:AddPlayTime(Config.Pot.Wait - 1), nil, "Quase") equal(inv:AddPlayTime(1), item, "O telefone toca uma vez") equal(inv:AddPlayTime(1), nil, "Não toca de novo")
	local copy = InventoryModel.fromData(Config, inv:Serialize()) equal(copy.pot.Done, 1, "Fica salvo") equal(select(2, copy:PotRequest()), 0, "O pedido em aberto também")
	equal(select(2, InventoryModel.fromData(Config, { Version = 7, PitBest = 260, Pot = { Done = 2, ReadyAt = 1e12 } }):PotRequest()), Config.Pot.Wait, "Espera estragada tem teto")
	inv.missionIndex = indexOf and indexOf.Pot3 or 1
	inv.pot.Done = #Config.Pot.Items equal(inv:PotRequest(), nil, "Panela cheia") check(inv:HasHat("Pan") and not inv:HasHat("Cone"), "Panela na cabeça")
	local seen = {}
	for _, entry in ipairs(Config.Pot.Items) do
		check(Config.Ores[entry.Ore] and not seen[entry.Ore] and entry.Say and #entry.Say < 90, "Ingrediente válido: " .. entry.Name) seen[entry.Ore] = true
	end
end

-- ---------- Desafio do dia ----------
do
	local daily = settings.Daily
	local function start(day) return PitRun.new(PitDaily.rules(Config, day), { Start = 0, Best = 0, Cards = PitDaily.twist(Config, day).Cards,
		PowerAt = function(depth) return PitDaily.powerAt(Config, depth) end, Dice = function(what, depth) return PitDaily.dice(day, what, depth) end }, 0, math.random) end
	-- Duas pessoas, golpes diferentes, mesma descida.
	for day = 20000, 20027 do
		local lists = {}
		for person = 1, 2 do
			local run, now, list = start(day), 0, {}
			for name, amount in pairs(PitDaily.twist(Config, day).Cards or {}) do equal(run:Count(name), amount, "Carta do dia") end
			for _ = 1, 60 do
				if run.Phase == "stop" then table.insert(list, table.concat(run.Options, "+")) check(not run.Deal, "Sem toupeira no desafio") for _, id in ipairs(run.Options) do check(id ~= "Rabbit", "Sem carta de tesouro") end run:Pick(1, now)
				else
					run:Step(run.LandsAt, 1) table.insert(list, run.Kind) check(run.Kind ~= "Vault", "Sem cofre no desafio")
					if person == 1 then run:Hit(1, nil, 0.001, now) end
					local depth = run.Depth
					while run.Phase == "dig" and run.Depth == depth do for index = 1, #run.Rocks do if run.Phase == "dig" then run:Hit(index, nil, 1e30, now) end end end
				end
			end
			lists[person] = table.concat(list, " ")
		end
		equal(lists[1], lists[2], "O dia " .. day .. " é igual para todos")
	end
	local names = {} for day = 0, 6 do names[PitDaily.twist(Config, day).Name] = true end
	local kinds = 0 for _ in pairs(names) do kinds += 1 end equal(kinds, 7, "Sete regras, uma por dia")
	check(PitDaily.rules(Config, 3).Boss == 10 and settings.Boss == 25, "As regras do Buraco não mudam")
	local doubled = start(6) equal(PitDaily.twist(Config, 6).Name, "Carta Dobrada", "Sétimo dia") doubled.Phase, doubled.Options = "stop", { "Arm" } doubled:Pick(1, 0) equal(doubled:Count("Arm"), 2, "Vale por duas")
	doubled.Phase, doubled.Options = "stop", { "Wind" } doubled:Pick(1, 0) equal(doubled:Count("Wind"), 1, "Respeita o limite da carta")
	local rain = start(4) rain:Step(rain.LandsAt, 1) check(has(rain:Step(rain.nextFall, 1, { X = 0, Z = 0 }), "warn"), "Chuva de Pedra em andar comum")
	-- Tentativas, Selos e chapéus.
	local inv = InventoryModel.new(Config)
	for try = 1, daily.Tries do check(inv:StartDaily(100), "Tentativa " .. try) end check(not inv:StartDaily(100), "Acabaram") check(inv:StartDaily(101), "Amanhã tem mais") equal(inv.daily.Tries, 1, "Contagem nova")
	local prize = inv:FinishDaily(101, daily.Stamps[1] * 100 + 37) equal(prize.Stamps, 1, "Primeiro Selo") equal(prize.Hats[1], "Cone", "Primeiro chapéu") equal(inv.hat, "Cone", "Já na cabeça")
	equal(inv:FinishDaily(101, 100).Best, daily.Stamps[1] * 100 + 37, "Vale o melhor do dia") equal(inv:FinishDaily(101, daily.Stamps[3] * 100).Stamps, 2, "Melhorou: só a diferença") equal(inv.stamps, 3, "Total")
	equal(inv:FinishDaily(99, 9900), nil, "Outro dia não conta") equal(inv.cores + inv.credits + inv.pitBest, 0, "Não paga nada que facilite a campanha")
	check(not inv:SetHat("Crown67") and not inv:SetHat("Nada"), "Chapéu dos outros não") check(inv:SetHat(nil) and inv.hat == nil, "Pode tirar")
	inv:SetHat("Cone") local copy = InventoryModel.fromData(Config, inv:Serialize()) equal(copy.hat, "Cone", "Salvo") equal(copy.stamps, 3, "Selos salvos") equal(copy.daily.Tries, 1, "Sair e voltar não devolve tentativa")
	equal(InventoryModel.fromData(Config, { Version = 7, Hat = "Crown67", Stamps = -5, DailyPit = { Day = "x" } }).hat, nil, "Chapéu inválido")
end
for index, hat in ipairs(Config.Hats) do check(hat.Pot or hat.Stamps and (index == 1 or hat.Stamps > Config.Hats[index - 1].Stamps), "Chapéus em ordem: " .. hat.Id) end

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
equal(Config.Missions[InventoryModel.fromData(Config, { Version = 5, MissionIndex = 43 }).missionIndex].Id, "Pit260", "Quem tinha zerado ganha o fim da história")
equal(#Config.LegacyMissions6, 57, "Lista da versão 6")
for index, id in ipairs(Config.LegacyMissions6) do
	equal(InventoryModel.fromData(Config, { Version = 6, MissionIndex = index }).missionIndex, indexOf[id], "Versão 6 cai na mesma missão: " .. id)
end
equal(InventoryModel.fromData(Config, { Version = 6, MissionIndex = 58 }).missionIndex, #Config.Missions + 1, "Quem tinha terminado tudo na versão 6 não deve nada")
equal(InventoryModel.fromData(Config, { Version = 7, MissionIndex = 58 }).missionIndex, 58, "A versão 7 não é convertida")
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
-- Dica do fim da descida: a compra que dá mais força por Crédito, só entre as liberadas.
do
	local Tip = require("../src/client/StrengthTip")
	local inventory = InventoryModel.new(Config, Monetization)
	local first = Tip.of(Config, inventory:Snapshot())
	assert(first and first.Gain > 0 and not first.Paid, "no começo sempre há o que comprar")
	inventory.credits = 2500
	local rich = Tip.of(Config, inventory:Snapshot())
	assert(rich.Paid and rich.Text == "Martelo Sônico", "com dinheiro, a mais forte que cabe no bolso: " .. rich.Text)
	inventory.credits = 0
	-- Fim do jogo com a melhor ferramenta no +5 e pets fracos: o que falta é o ovo do Brainrot.
	for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
	for id, upgrade in pairs(Config.Upgrades) do if upgrade.Kind == "Tool" then inventory.ownedUpgrades[id] = true end end
	inventory.toolId, inventory.power, inventory.toolLevel, inventory.xp = "Tool32", Config.Upgrades.Tool32.Power, #Config.Reinforce.Costs, 15000
	inventory.ownedPets, inventory.equippedPets = { Bexigau = true, Pyrra = true }, { "Bexigau", "Pyrra" }
	local late = Tip.of(Config, inventory:Snapshot())
	assert(late and late.Text ~= "reforçar a ferramenta" and late.Icon == "egg", "sem ferramenta melhor, a dica é um ovo")
	-- Fusão pronta vem antes de qualquer compra: não custa nada.
	inventory.petCopies.Bexigau = Config.PetFusion.Copies
	local fuse = Tip.of(Config, inventory:Snapshot())
	assert(fuse.Icon == "fusion" and fuse.Cost == 0 and fuse.Paid and fuse.Gain > 0, "fusão pronta é a primeira dica")
	-- Coleção completa: nada a sugerir.
	local pets = table.clone(Config.Pets)
	table.sort(pets, function(a, b) return a.Bonus > b.Bonus end)
	inventory.equippedPets = {}
	for index, pet in ipairs(pets) do
		inventory.ownedPets[pet.Id], inventory.petLevels[pet.Id], inventory.petCopies[pet.Id] = true, #Config.PetFusion.Levels, nil
		if index <= inventory:GetPetSlots() then table.insert(inventory.equippedPets, pet.Id) end
	end
	assert(Tip.of(Config, inventory:Snapshot()) == nil, "com tudo no máximo não inventa dica")
end

print("pit.spec: tudo certo")
