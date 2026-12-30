-- Medição para o painel do Roblox (Creator Hub → Analytics): onde as pessoas param no Buraco,
-- quais Rochedos derrubam mais e em que ponto do jogo elas saem. Como ler: docs/MEDICAO.md.
-- Nada aqui muda o jogo, e nada vai para fora do Roblox: só contagens, sem nome nem texto do jogador.
-- Limites do serviço (docs do Roblox): 120 + 20 × jogadores pedidos por minuto, 10 funis,
-- 100 nomes de evento e 3 campos por evento. Eventos de "progressão" não aparecem no painel,
-- por isso os Rochedos vão como evento personalizado: a média do valor é a taxa de vitória.
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Telemetry = {}
local FIELD = { Enum.AnalyticsCustomFieldKeys.CustomField01.Name, Enum.AnalyticsCustomFieldKeys.CustomField02.Name, Enum.AnalyticsCustomFieldKeys.CustomField03.Name }

-- Metade do limite do Roblox fica livre para os eventos de missão e de Créditos.
local window, used = 0, 0
local function allowed(): boolean
	local minute = os.time() // 60
	if minute ~= window then window, used = minute, 0 end
	used += 1
	return used <= 60 + 10 * #Players:GetPlayers()
end

local warned = false
local function send(callback)
	if not allowed() then return end
	task.spawn(function()
		local ok, err = pcall(callback)
		if ok or warned then return end
		warned = true -- um aviso basta: a mesma falha se repetiria a cada evento
		warn("[Medição] Evento não registrado: " .. tostring(err))
	end)
end

local function fields(a, b, c)
	local list = {}
	for index, value in ipairs({ a or "-", b or "-", c or "-" }) do list[FIELD[index]] = tostring(value) end
	return list
end

local function custom(player, name, value, a, b, c)
	send(function() AnalyticsService:LogCustomEvent(player, name, value, fields(a, b, c)) end)
end

local function step(player, funnel, session, number, name, a, b, c)
	send(function() AnalyticsService:LogFunnelStepEvent(player, funnel, session, number, name, fields(a, b, c)) end)
end

-- Faixa de 25 andares: poucas opções, para o gráfico continuar legível.
local function band(depth: number): string
	local first = math.max(depth - 1, 0) // 25 * 25
	return first >= 300 and "Andar 301 ou mais" or string.format("Andares %d a %d", first + 1, first + 25)
end

-- ---------- Buraco Sem Fundo ----------
local STOPS = 5

-- Devolve a sessão da descida, usada nos passos seguintes.
function Telemetry.DiveStarted(player, start: number, best: number, world: string): string
	local session = HttpService:GenerateGUID(false)
	step(player, "Descida no Buraco", session, 1, "Desceu", band(start + 1), best == 0 and "Primeira vez" or "Já conhecia", world)
	return session
end

function Telemetry.DiveStop(player, session: string, cleared: number, stop: number)
	local number = cleared // stop
	if number >= 1 and number <= STOPS then
		step(player, "Descida no Buraco", session, 1 + number, number == STOPS and "Venceu " .. number * stop .. " andares ou mais" or "Venceu " .. number * stop .. " andares")
	end
end

local RESULTS = { left = "Subiu por escolha", timeout = "Tempo esgotado", gone = "Desistiu no meio" }
function Telemetry.DiveOver(player, result: string, cleared: number, depth: number, leftGame: boolean?)
	custom(player, "Fim da descida", cleared, leftGame and "Saiu do jogo" or RESULTS[result] or result, band(depth))
end

-- Marcos do recorde: funil único por jogador, do andar 5 ao 300.
local MARKS = { 5, 25, 50, 75, 100, 125, 150, 175, 200, 225, 250, 275, 300 }
function Telemetry.Record(player, before: number, best: number)
	for index, mark in ipairs(MARKS) do
		if before < mark and best >= mark then step(player, "Recorde no Buraco", "campanha", index, "Andar " .. mark) end
	end
end

-- Rochedo ainda não vencido: 1 = venceu, 0 = perdeu.
function Telemetry.Boss(player, depth: number, won: boolean)
	custom(player, "Rochedo", won and 1 or 0, "Andar " .. depth)
end

function Telemetry.Daily(player, score: number, twist: string, try: number)
	custom(player, "Desafio do dia", score / 100, twist, "Tentativa " .. try)
end

-- ---------- Resto do jogo ----------
function Telemetry.PotItem(player, name: string, index: number)
	custom(player, "Pedido da Vó", index, name)
end

-- Quem sai: minutos desta visita e o ponto da campanha em que parou.
function Telemetry.Left(player, minutes: number, world: string, mission: string, where: string)
	custom(player, "Saída", minutes, mission, world, where)
end

return Telemetry
