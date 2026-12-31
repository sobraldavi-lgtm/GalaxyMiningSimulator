-- Lê uma medição de quadros por segundo da conferência no Studio (StudioCheck.client.luau).
-- Quando a janela perde o foco, o Studio segura o jogo em um quarto da velocidade: 60 quadros por
-- segundo viram 15 cravados. Não é lentidão do mapa, mas o relatório de 31/12/2026 reprovou seis
-- mundos por isso. Aqui esses trechos são separados do resto.
local FrameMeter = {}

FrameMeter.Slow = 25 -- abaixo disso, o mundo está lento
local HELD_FROM, HELD_TO = 0.057, 0.080 -- um quadro a 15 por segundo dura 0,067 s, com alguma folga
local IN_A_ROW = 5 -- um tranco isolado do jogo não conta: segurado é uma sequência
local ENOUGH = 0.4 -- segundos livres que já dão uma medida
local QUICK = 40 -- um quarto de 60 só faz sentido se o resto do tempo corre perto de 60

-- times = duração de cada quadro, em segundos; away = a janela ficou sem foco em algum momento.
-- Devolve { Fps, Worst (ms), Slow, Note }. Note explica quando a medida não vale por inteiro.
function FrameMeter.read(times, away)
	local total, held, heldCount, worst, worstFree = 0, 0, 0, 0, 0
	local index = 1
	while index <= #times do
		local last, span = index, 0
		while times[last] and times[last] >= HELD_FROM and times[last] <= HELD_TO do
			span += times[last]
			last += 1
		end
		if last - index >= IN_A_ROW then
			held += span
			heldCount += last - index
		else
			last = math.max(last, index + 1)
			for free = index, last - 1 do worstFree = math.max(worstFree, times[free]) end
		end
		index = last
	end
	for _, dt in ipairs(times) do
		total += dt
		worst = math.max(worst, dt)
	end
	if total <= 0 then return { Fps = 0, Worst = 0, Slow = true, Note = "nenhum quadro medido" } end
	local share, free = held / total, total - held
	local fps = free > 0 and (#times - heldCount) / free or 0
	if share >= 0.15 and free >= ENOUGH and (away or fps >= QUICK) then
		return { Fps = fps, Worst = worstFree * 1000, Slow = fps < FrameMeter.Slow,
			Note = "Studio em segundo plano em " .. math.round(share * 100) .. "% da medida" }
	end
	local result = { Fps = #times / total, Worst = worst * 1000 }
	result.Slow = result.Fps < FrameMeter.Slow
	if share >= 0.15 and away then
		result.Slow = false
		result.Note = "medida sem valor: Studio em segundo plano"
	elseif share >= 0.7 then
		result.Note = "ou o Studio estava em segundo plano"
	end
	return result
end

return FrameMeter
