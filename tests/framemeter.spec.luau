-- Medida de quadros da conferência: separa mundo lento de Studio em segundo plano.
local FrameMeter = require("../src/client/FrameMeter")
local function run(parts)
	local times = {}
	for _, part in ipairs(parts) do
		local fps, seconds = part[1], part[2]
		for index = 1, math.round(fps * seconds) do table.insert(times, 1 / fps * (index % 2 == 0 and 1.04 or 0.96)) end
	end
	return times
end
local function near(value, wanted) return math.abs(value - wanted) < wanted * 0.06 end

local smooth = FrameMeter.read(run({ { 60, 2.4 } }), false)
assert(near(smooth.Fps, 60) and not smooth.Slow and not smooth.Note, "60 quadros por segundo: certo e sem observação")

local heavy = FrameMeter.read(run({ { 20, 2.4 } }), false)
assert(near(heavy.Fps, 20) and heavy.Slow and not heavy.Note, "20 por segundo não é o limite do Studio: o mundo está lento")

local mixed = FrameMeter.read(run({ { 60, 0.9 }, { 15, 1.5 } }), false)
assert(near(mixed.Fps, 60) and not mixed.Slow and mixed.Note and mixed.Worst < 25, "metade segurada: vale a parte livre")

local mixedSlow = FrameMeter.read(run({ { 21, 1.2 }, { 15, 1.2 } }), true)
assert(mixedSlow.Slow, "a parte livre lenta continua reprovando")

local away = FrameMeter.read(run({ { 15, 2.4 } }), true)
assert(not away.Slow and away.Note:find("sem valor"), "sem foco o tempo todo: não reprova nem aprova a velocidade")

local unsure = FrameMeter.read(run({ { 15, 2.4 } }), false)
assert(unsure.Slow and unsure.Note:find("segundo plano"), "15 cravados com foco: reprova, mas diz a dúvida")

-- Relatório de 31/12/2026: computador a 10 por segundo com alguns quadros de 70 ms. Não é o Studio em segundo plano.
local busy = FrameMeter.read(run({ { 8, 1.2 }, { 14, 0.9 } }), false)
assert(busy.Slow and not busy.Note and near(busy.Fps, 10.5), "tudo lento com foco: mede o tempo inteiro e não culpa o Studio")

-- Trancos do próprio jogo, um a cada quatro quadros: não são o Studio.
local hiccups = {}
for index = 1, 60 do hiccups[index] = index % 4 == 0 and 0.067 or 0.0167 end
local jumpy = FrameMeter.read(hiccups, false)
assert(not jumpy.Note and jumpy.Worst > 60, "trancos isolados aparecem no pior quadro")

assert(FrameMeter.read({}, false).Slow, "sem quadros não passa")
print("PASS: medida de quadros separa mundo lento de Studio em segundo plano")
