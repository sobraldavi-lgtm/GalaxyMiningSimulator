-- Desafio do dia: a descida que todo mundo joga igual. Só contas, sem API do Roblox:
-- o servidor usa para montar a descida (PitService) e o cliente para mostrar as regras.
-- O dia é o número de dias desde 1970 em UTC (os.time() // 86400).
local PitDaily = {}

-- Regra do dia, na ordem da configuração.
function PitDaily.twist(config, day: number)
	local twists = config.Pit.Daily.Twists
	return twists[day % #twists + 1]
end

local cache = {}
-- Config.Pit com as trocas do desafio e da regra do dia.
function PitDaily.rules(config, day: number)
	local twist = PitDaily.twist(config, day)
	if cache[twist] then return cache[twist] end
	local rules = table.clone(config.Pit)
	for key, value in pairs(config.Pit.Daily.Rules) do rules[key] = value end
	rules.StartTime = twist.StartTime or rules.StartTime
	rules.FloorTime = twist.FloorTime or rules.FloorTime
	rules.FallsAll = twist.FallsAll
	rules.Double = twist.Double
	local weights = table.clone(rules.Weights)
	for kind, factor in pairs(twist.Weights or {}) do weights[kind] = factor end
	rules.Weights = weights
	cache[twist] = table.freeze(rules)
	return rules
end

-- Força que cada andar pede; quem joga tem sempre Daily.Power.
function PitDaily.powerAt(config, depth: number): number
	local daily = config.Pit.Daily
	return daily.Base * daily.Growth ^ depth
end

-- Selos que o andar vencido vale no dia.
function PitDaily.stamps(config, floors: number): number
	local earned = 0
	for _, need in ipairs(config.Pit.Daily.Stamps) do if floors >= need then earned += 1 end end
	return earned
end

-- Sorteio que dá sempre o mesmo resultado para a mesma semente: o andar 7 de hoje é igual
-- para todos, não importa quantos golpes cada um deu antes.
function PitDaily.dice(seed: number, what: number, depth: number)
	local state = (seed * 7919 + what * 104729 + depth * 15485863 + 12345) % 2147483647
	if state == 0 then state = 1 end
	local function roll(): number
		state = state * 48271 % 2147483647
		return (state - 1) / 2147483646
	end
	for _ = 1, 4 do roll() end
	return roll
end

return PitDaily
