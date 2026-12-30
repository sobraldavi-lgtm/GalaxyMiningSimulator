-- Regras dos guardiões, relíquias, estrelas de pet e eventos de mundo, sem Studio.
-- Executar na raiz do projeto: luau tests/guardian.spec.luau
local Fight = require("../src/server/GuardianFight")
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local settings = Config.Guardian
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end
local function near(actual, expected, message)
	assert(math.abs(actual - expected) <= math.abs(expected) * 1e-9 + 1e-9, message .. ": esperado " .. expected .. ", recebido " .. actual)
end

-- ---------- Catálogo ----------
equal(#Config.Guardians, #Config.Planets, "Um guardião por mundo")
local previousHealth = 0
for _, guardian in ipairs(Config.Guardians) do
	equal(InventoryModel.FindPlanet(Config, guardian.Id) ~= nil, true, guardian.Id .. " é um mundo")
	equal(guardian.Health > previousHealth, true, guardian.Id .. " tem mais vida que o anterior")
	previousHealth = guardian.Health
	equal(#guardian.Lines, 3, guardian.Id .. " tem três falas")
	for _, kind in ipairs(guardian.Attacks) do equal(settings[kind] ~= nil, true, guardian.Id .. ": golpe " .. kind) end
end
for _, zone in ipairs(Config.Zones) do
	if zone.Planet then
		local before = InventoryModel.FindZone(Config, zone.Requires)
		equal(zone.Guardian, before.Planet or "TerraNova", zone.Id .. " exige o guardião do mundo anterior")
	end
end
print("PASS: um guardião por mundo, na ordem das licenças.")

-- ---------- Luta ----------
local boss = { Id = "Teste", Name = "Teste", Health = 7000, Attacks = { "Slam", "Wave", "Sweep" } }
local A, B = "A", "B"
local function newFight(helpers)
	local fight = Fight.new(settings, boss, 0, helpers or 1, function() return 0 end)
	return fight
end
local fight = newFight()
equal(fight:Hit(A, 10, 1).Refused, "intro", "Ninguém bate durante a entrada")
fight:Step(settings.Intro, {})
equal(fight.Phase, "fight", "A luta começa depois da entrada")
local now = settings.Intro + 0.1
equal(fight:Hit(A, 10, now).Damage, 10, "Golpe tira o poder do jogador")
equal(fight:Hit(A, 1e9, now).Damage, 7000 / settings.MinBlows, "Golpe tem teto: ninguém derruba em poucos golpes")
-- Escudo: para exatamente na marca e só cai quando os geradores quebram.
while fight.Phase == "fight" do fight:Hit(A, 1e9, now) end
equal(fight.Phase, "shield", "Escudo sobe na marca")
near(fight.Health, 7000 * settings.ShieldAt, "O dano para na marca do escudo")
equal(fight:Hit(A, 1e9, now).Refused, "shield", "Escudo segura os golpes")
equal(fight:HitTotem(A, 9, now).Refused, "over", "Gerador inexistente é recusado")
for index = 1, settings.Totems do
	for blow = 1, settings.TotemHits do
		local result, events = fight:HitTotem(A, index, now)
		equal(result.Damage, 1, "Gerador conta golpes, não poder")
		equal(events[1] ~= nil, blow == settings.TotemHits, "Gerador quebra no golpe certo")
	end
end
equal(fight.Phase, "fight", "Sem geradores o escudo cai")
while fight.Phase == "fight" do fight:Hit(A, 1e9, now) end
equal(fight.Phase, "won", "Vida zerada vence")
equal(fight.shieldUsed, true, "O escudo sobe uma vez só")
equal(fight:Hit(A, 1, now).Refused, "over", "Depois do fim ninguém bate")
equal(#fight:Winners(), 1, "Quem bateu ganha")
equal(fight:Winners()[1].Perfect, true, "Sem levar golpe a luta é perfeita")
print("PASS: entrada, teto de dano, escudo, geradores e vitória.")

-- Vida extra por ajudante, com limite.
near(newFight(3).MaxHealth, 7000 * (1 + 2 * settings.HealthPerHelper), "Vida para três")
near(newFight(50).MaxHealth, 7000 * (1 + settings.MaxHelpers * settings.HealthPerHelper), "Vida tem limite")
-- Pouca ajuda não ganha prêmio.
local lazy = newFight(2)
lazy:Step(settings.Intro, {})
for _ = 1, settings.RewardBlows - 1 do lazy:Hit(B, 1, now) end
equal(#lazy:Winners(), 0, "Um golpe a menos que o mínimo não ganha")
lazy:Hit(B, 1, now)
equal(#lazy:Winners(), 1, "No mínimo ganha")
equal(lazy:Winners()[1].Perfect, false, "Poucos golpes não valem luta perfeita")
lazy:Forget(B)
equal(#lazy:Winners(), 0, "Quem saiu do jogo é esquecido")
print("PASS: vida por ajudante e golpes mínimos.")

-- Marreta: círculo onde o jogador estava; quem sai a tempo escapa.
local function run(target, from, untilTime, place)
	local struck = 0
	local t = from
	while t < untilTime do
		for _, event in ipairs(target:Step(t, place(t))) do if event.Kind == "struck" then struck += 1 end end
		t += 0.1
	end
	return struck
end
local function only(kind)
	local target = Fight.new(settings, { Id = "x", Name = "x", Health = 1e9, Attacks = { kind } }, 0, 1, function() return 0 end)
	return target, settings.Intro, settings.Intro + 1.5 + settings.AttackEvery -- até antes do segundo golpe
end
local still = function() return { [A] = { X = 14, Z = 0, Air = false } } end
local slam, from, stop = only("Slam")
equal(run(slam, from, stop, still), 1, "Parado leva a marreta")
slam, from, stop = only("Slam")
equal(run(slam, from, stop, function(t) return { [A] = { X = 14, Z = t > from + 1.7 and 12 or 0, Air = false } } end), 0, "Fora do círculo não leva")
-- Rajada: a fatia aponta para o jogador; do outro lado é seguro, colado nele não.
local sweep = only("Sweep")
equal(run(sweep, from, stop, still), 1, "Dentro da fatia leva a rajada")
sweep = only("Sweep")
equal(run(sweep, from, stop, function(t) return { [A] = t > from + 1.7 and { X = 0, Z = 14, Air = false } or { X = 14, Z = 0, Air = false } } end), 0, "Fora da fatia não leva")
sweep = only("Sweep")
equal(run(sweep, from, stop, function(t) return { [A] = t > from + 1.7 and { X = -2, Z = 0, Air = false } or { X = 14, Z = 0, Air = false } } end), 1, "Em cima dele não é esconderijo")
-- Onda: pular quando ela passa; pular cedo demais não adianta.
local passes = from + 1.5 + settings.Wave.Warning + (14 - settings.Wave.From) / settings.Wave.Speed
local function jumpAt(moment) return function(t) return { [A] = { X = 14, Z = 0, Air = t >= moment and t < moment + 0.5 } } end end
local wave = only("Wave")
equal(run(wave, from, stop, still), 1, "No chão leva a onda")
for _, early in ipairs({ 0.05, 0.2, 0.4 }) do
	wave = only("Wave")
	equal(run(wave, from, stop, jumpAt(passes - early)), 0, "Pulo " .. early .. " s antes escapa")
end
wave = only("Wave")
equal(run(wave, from, stop, jumpAt(passes - 1.2)), 1, "Pulo cedo demais leva")
wave = only("Wave")
equal(run(wave, from, stop, function(t) return t < from + 2.5 and { [A] = { X = 14, Z = 0, Air = false } } or {} end), 0, "Quem saiu da arena não leva")
print("PASS: marreta, rajada e onda acertam e erram quando devem.")

-- Tonto: não bate por Stun segundos e tem um respiro antes do próximo golpe.
local dizzy = only("Slam")
run(dizzy, from, stop, still)
local hitAt = dizzy.fighters[A].StunUntil - settings.Stun
equal(dizzy:Hit(A, 5, hitAt + settings.Stun - 0.1).Refused, "stunned", "Tonto não bate")
equal(dizzy:Hit(A, 5, hitAt + settings.Stun + 0.1).Damage, 5, "Depois volta a bater")
equal(dizzy.fighters[A].Struck, 1, "Golpe levado fica registrado")
-- Tempo esgotado.
local slow = newFight()
local ending
for _, event in ipairs(slow:Step(settings.Intro + settings.Duration, {})) do ending = event.Kind end
slow:Step(settings.Intro + settings.Duration, {})
equal(slow.Phase, "lost", "O tempo acaba")
-- Raiva: golpes mais seguidos e em dupla.
local function attacksIn(target, seconds)
	local total = 0
	for t = settings.Intro, settings.Intro + seconds, 0.1 do
		for _, event in ipairs(target:Step(t, {})) do if event.Kind == "attack" then total += 1 end end
	end
	return total
end
local calm = newFight()
equal(attacksIn(calm, 40), 0, "Sem ninguém na arena ele não ataca")
local function attacksWith(health)
	local target = newFight()
	target.Health = health
	target.shieldUsed = true
	local total = 0
	for t = settings.Intro, settings.Intro + 40, 0.1 do
		for _, event in ipairs(target:Step(t, { [A] = { X = 30, Z = 0, Air = false } })) do if event.Kind == "attack" then total += 1 end end
	end
	return total
end
equal(attacksWith(1000) > attacksWith(7000) * 1.5, true, "Com raiva ataca bem mais")
-- Meteoro no meio da luta: derruba o escudo e tira uma parte da vida.
local rain = newFight()
rain:Step(settings.Intro, {})
while rain.Phase == "fight" do rain:Hit(A, 1e9, now) end
rain:MeteorStrike()
equal(rain.Phase, "fight", "Meteoro derruba o escudo")
near(rain.Health, 7000 * (settings.ShieldAt - settings.MeteorDamage), "Meteoro tira a parte dele")
print("PASS: tontura, tempo, raiva e meteoro no meio da luta.")

-- ---------- Relíquias ----------
local hero = InventoryModel.new(Config)
hero.power = 100
equal(hero:DefeatGuardian("Plutao", true), nil, "Guardião inexistente não paga")
local prize, _, _ = hero:DefeatGuardian("TerraNova", false)
equal(prize.First and prize.Fragments, settings.FirstFragments, "Primeira vitória paga Fragmentos")
equal(hero.relics.TerraNova, 1, "Relíquia guardada")
near(hero:GetMiningPower(), 100 * (1 + settings.RelicPower), "Relíquia dá poder")
local again = hero:DefeatGuardian("TerraNova", false)
equal(again.First, false, "Segunda vitória não é a primeira")
equal(again.Fragments, 0, "Repetir não dá Fragmentos")
equal(again.Credits < prize.Credits, true, "Repetir paga menos")
local golden = hero:DefeatGuardian("TerraNova", true)
equal(golden.Gilded and golden.Fragments, settings.PerfectFragments, "Luta perfeita doura a relíquia")
near(hero:GetMiningPower(), 100 * (1 + settings.GoldRelicPower), "Relíquia dourada dá mais poder")
equal(hero:DefeatGuardian("TerraNova", true).Gilded, false, "Só doura uma vez")
hero:DefeatGuardian("TerraNova", false)
equal(hero.relics.TerraNova, 2, "Dourada não volta a ser comum")
print("PASS: relíquia comum e dourada.")

-- Derrotas ensinam: mais dano contra aquele guardião, com teto, até vencer.
equal(hero:LearnLesson("Plutao"), 0, "Guardião inexistente não ensina")
near(hero:LearnLesson("Vulkar"), settings.LessonPower, "Primeira derrota ensina")
for _ = 1, 20 do hero:LearnLesson("Vulkar") end
near(hero:LessonBonus("Vulkar"), settings.LessonPower * settings.LessonMax, "Lição tem teto")
equal(hero:LessonBonus("Cryon"), 0, "Só vale contra o mesmo guardião")
equal(InventoryModel.fromData(Config, hero:Serialize()).lessons.Vulkar, settings.LessonMax, "Lição salva")
equal(next(InventoryModel.fromData(Config, { Version = 5, Lessons = { Plutao = 3, Vulkar = -2, [2] = 1 } }).lessons), nil, "Lição inválida descartada")
hero:DefeatGuardian("Vulkar", false)
equal(hero:LessonBonus("Vulkar"), 0, "Vencer encerra a lição")
hero.relics.Vulkar = nil
print("PASS: derrotas ensinam, com teto.")

-- ---------- Estrelas ----------
local tamer = InventoryModel.new(Config)
tamer.credits = 75 * 100
tamer:HatchEgg("StarEgg")
near(tamer:GetPetBonus(), 0.1, "Gato sem estrela")
for star = 1, Config.PetStars.Max do
	local _, text, result = tamer:HatchEgg("StarEgg", function() return 0 end)
	equal(result.StarUp, true, "Repetido vira estrela")
	equal(result.Stars, star, "Conta de estrelas")
	equal(text:find(star .. " de " .. Config.PetStars.Max, 1, true) ~= nil, true, "Mensagem mostra as estrelas")
	near(tamer:GetPetBonus(), 0.1 * (1 + star * Config.PetStars.Bonus), "Bônus com " .. star .. " estrelas")
end
local _, _, full = tamer:HatchEgg("StarEgg", function() return 0 end)
equal(full.StarUp, false, "No máximo não sobe mais")
equal(full.Refund, math.floor(75 * Config.DuplicateRefund), "Mas ainda devolve Créditos")
equal(tamer:TotalStars(), Config.PetStars.Max, "Total de estrelas")
tamer.petStars.Lumini = nil
tamer.ownedPets.Rokko, tamer.petStars.Rokko = true, 5
tamer:EquipBest()
equal(tamer.equippedPets[1], "Rokko", "O melhor pet conta as estrelas")
print("PASS: estrelas de pet.")

-- ---------- Eventos de mundo ----------
local worker = InventoryModel.new(Config)
local function event(id)
	for _, entry in ipairs(Config.WorldEvents.List) do if entry.Id == id then return entry end end
end
worker.power = 100
worker.worldEvent = event("Turbo")
near(worker:GetMiningPower(), 140, "Turbo Coletivo")
worker.worldEvent = event("Study")
worker:Mine("Iron")
equal(worker.xp, 3, "Hora do Estudo triplica a XP")
worker.worldEvent = event("Fair")
equal(worker:Sell(), 7, "Feira da Orion: ferro de 5 vendido por 7")
worker.worldEvent = event("GoldRush")
equal(worker:RollGold(Config.GoldVein.Chance * 5.9), true, "Febre do Ouro aumenta a chance")
worker.worldEvent = nil
equal(worker:RollGold(Config.GoldVein.Chance * 1.1), false, "Sem evento a chance volta ao normal")
equal(worker:CollectShard(), math.floor(worker:BestViableOre().Value * Config.WorldEvents.ShardOres), "Estrela do chão paga pelo melhor minério")
print("PASS: eventos de mundo.")

-- ---------- Reforço da ferramenta ----------
local smith = InventoryModel.new(Config)
smith.credits = 1e9
equal(smith:Reinforce(), false, "Fechado antes do Abismo do Oeste")
smith.zones.East, smith.zones.West = true, true
equal(smith:Reinforce(), false, "O extrator básico não se reforça")
equal(smith:Purchase("Tool10"), true, "Lança de Quasar comprada")
local price, base, paid = Config.Upgrades.Tool10.Price, Config.Upgrades.Tool10.Power, 0
for level, share in ipairs(Config.Reinforce.Costs) do
	local cost, wallet = smith:ReinforceCost(), smith.credits
	near(cost, price * share, "Preço do reforço " .. level)
	equal(smith:Reinforce(), true, "Reforço " .. level)
	equal(wallet - smith.credits, cost, "Cobrou o preço mostrado")
	near(smith:GetMiningPower(), base * (1 + level * Config.Reinforce.Bonus), "Poder com +" .. level)
	paid += cost
end
equal(paid < price, true, "Os cinco reforços custam menos que a ferramenta")
local wallet = smith.credits
equal(smith:Reinforce(), false, "No máximo não reforça mais")
equal(smith.credits, wallet, "E não cobra")
equal(smith:Snapshot().ReinforceCost, nil, "Sem preço no máximo")
equal(InventoryModel.fromData(Config, smith:Serialize()):GetMiningPower(), smith:GetMiningPower(), "Reforço salvo")
local forged = smith:Serialize()
forged.ToolLevel = 99
equal(InventoryModel.fromData(Config, forged).toolLevel, #Config.Reinforce.Costs, "Reforço adulterado fica no máximo")
forged.OwnedUpgrades = {}
equal(InventoryModel.fromData(Config, forged).toolLevel, 0, "Sem a ferramenta não há reforço")
equal(smith:Purchase("Tool11"), true, "Próxima ferramenta")
equal(smith.toolLevel, 0, "A ferramenta nova começa do zero")
equal(smith:GetMiningPower() > base * 1.2, true, "E já é melhor que a antiga no máximo")
smith.credits = smith:ReinforceCost() - 1
equal(smith:Reinforce(), false, "Sem saldo não reforça")
equal(smith.toolLevel, 0, "E o nível não muda")
print("PASS: reforço da ferramenta.")

-- ---------- Salvamento ----------
hero.ownedPets.Lumini, hero.petStars.Lumini = true, 3
hero.worldEvent = event("Turbo")
local data = hero:Serialize()
equal(data.Version, InventoryModel.SaveVersion, "Formato atual")
local back = InventoryModel.fromData(Config, data)
equal(back.relics.TerraNova, 2, "Relíquia dourada salva")
equal(back.petStars.Lumini, 3, "Estrelas salvas")
equal(back.worldEvent, nil, "Evento não é salvo")
local fake = InventoryModel.fromData(Config, { Version = 5, MissionIndex = 1, OwnedPets = { Lumini = true },
	PetStars = { Lumini = 99, SixSeven = 5, [7] = 1 }, Relics = { Vulkar = 9, Plutao = 1, [3] = 2, Cryon = -1, Nebulon = "2" } })
equal(fake.petStars.Lumini, Config.PetStars.Max, "Estrelas acima do máximo são cortadas")
equal(fake.petStars.SixSeven, nil, "Estrela de pet que não tem é descartada")
equal(fake.relics.Vulkar, 2, "Relíquia adulterada fica no máximo")
equal(fake.relics.Plutao == nil and fake.relics.Cryon == nil and fake.relics.Nebulon == nil, true, "Relíquias inválidas descartadas")
hero.credits = hero:RebirthCost()
hero:Rebirth()
equal(hero.relics.TerraNova == 2 and hero.petStars.Lumini == 3, true, "Renascer mantém relíquias e estrelas")
print("PASS: relíquias e estrelas no salvamento.")
print("PASS: guardian.spec concluído.")
