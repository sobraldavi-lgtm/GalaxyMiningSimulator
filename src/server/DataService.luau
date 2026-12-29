-- Salvamento dos jogadores com DataStore.
--  • Trava de sessão: só um servidor escreve os dados de cada jogador por vez,
--    evitando perda ou duplicação ao trocar de servidor rapidamente.
--  • Tentativas com espera crescente em caso de falha da API.
--  • Salvamento periódico, ao sair e ao fechar o servidor (BindToClose).
--  • Três modos (DataService.Mode()):
--      "cloud"  — DataStore funcionando.
--      "memory" — SÓ no Studio, quando a API está desligada ou o lugar não foi
--                 publicado: joga-se em memória, nada é gravado e o HUD avisa.
--      "offline" — produção sem DataStore (falha real): ninguém joga com perfil
--                 vazio; o carregamento falha e o jogador é desconectado com aviso,
--                 em vez de começar do zero e perder o progresso salvo.
--  • No Studio usa um DataStore separado (sufixo _Studio) para testes não
--    tocarem nos dados dos jogadores reais, mesmo com a API ativada.
-- Guarda apenas progresso do jogo, indexado pelo UserId; nenhum dado pessoal.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local DataService = {}

local STORE_NAME = "GalaxyMiningPlayers_v1"
-- Troque para false só se quiser, de propósito, testar no Studio com os dados reais.
local STUDIO_SEPARATE_STORE = true
local LOCK_TIMEOUT = 300 -- segundos até considerar a trava de outro servidor abandonada
local LOCK_RETRIES = 5
local RETRY_DELAYS = { 1, 2, 4, 8 }

local store
local available = false
local mode = "offline"
local isStudio = RunService:IsStudio()
local jobId = game.JobId ~= "" and game.JobId or ("studio-" .. tostring(math.random(1, 1e9)))

local function keyFor(userId: number): string
	return "player_" .. userId
end

-- Executa uma chamada com até 5 tentativas e espera crescente.
local function withRetries(label, callback)
	local lastError
	for attempt = 1, #RETRY_DELAYS + 1 do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		lastError = result
		warn(string.format("[DataService] %s falhou (tentativa %d): %s", label, attempt, tostring(result)))
		if attempt <= #RETRY_DELAYS then
			task.wait(RETRY_DELAYS[attempt])
		end
	end
	return false, lastError
end

-- Espera ter orçamento de requisições antes de gravar (evita fila e throttling).
local function waitForBudget(requestType)
	local deadline = os.clock() + 10
	while DataStoreService:GetRequestBudgetForRequestType(requestType) <= 0 and os.clock() < deadline do
		task.wait(0.5)
	end
end

-- Erros que significam "o Studio não tem permissão" (configuração), e não
-- uma falha momentânea do serviço.
-- Ex.: "502: API Services rejected request with error. HTTP 403 (Forbidden)",
-- "StudioAccessToApisNotAllowed", "You must publish this place to the web…".
local CONFIG_ERRORS = { "403", "forbidden", "studioaccesstoapisnotallowed", "studio access",
	"publish this place", "not allowed" }
local function isConfigError(message): boolean
	local text = string.lower(tostring(message))
	for _, pattern in ipairs(CONFIG_ERRORS) do
		if string.find(text, pattern, 1, true) then
			return true
		end
	end
	return false
end

local function storeName(): string
	return (isStudio and STUDIO_SEPARATE_STORE) and (STORE_NAME .. "_Studio") or STORE_NAME
end

local function acquireStore()
	if store then return store end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(storeName())
	end)
	if ok then store = result end
	return store
end

function DataService.Init()
	acquireStore()
	if not isStudio then
		-- Produção: uma falha momentânea não pode desligar o salvamento do servidor
		-- inteiro. Sem store aqui, Load tenta de novo e, falhando, recusa o perfil.
		available = true
		mode = store and "cloud" or "offline"
		if not store then
			warn("[DataService] DataStore não respondeu ao iniciar; novas tentativas a cada jogador.")
		end
		return available
	end
	-- Studio: a leitura de teste diferencia API desligada de falha real.
	local lastError = store and nil or "GetDataStore falhou"
	if store then
		for attempt = 1, 3 do
			local ok, err = pcall(function()
				store:GetAsync("probe")
			end)
			if ok then
				available = true
				mode = "cloud"
				print("[DataService] DataStore ativo no Studio, armazenamento '" .. storeName()
					.. "' (separado dos dados reais: " .. tostring(STUDIO_SEPARATE_STORE) .. ").")
				return true
			end
			lastError = err
			if isConfigError(err) then break end
			task.wait(attempt)
		end
	end
	available = false
	mode = "memory"
	if isConfigError(lastError) then
		warn("[DataService] Studio sem acesso às APIs: progresso só em memória nesta sessão (nada é salvo)."
			.. " Para testar o salvamento: publique uma experiência de TESTE e ative Game Settings > Security >"
			.. " 'Enable Studio Access to API Services'.")
	else
		warn("[DataService] DataStore falhou no Studio (" .. tostring(lastError)
			.. "): progresso só em memória nesta sessão (nada é salvo).")
	end
	return false
end

function DataService.IsAvailable(): boolean
	return available
end

-- "cloud", "memory" (teste no Studio) ou "offline" (produção sem DataStore).
function DataService.Mode(): string
	return mode
end

-- Carrega e trava os dados. Devolve (sucesso, dados ou nil para jogador novo).
-- Se outro servidor mantém a trava, tenta de novo; após as tentativas,
-- assume a trava (o outro servidor não grava por cima: ver Save).
function DataService.Load(player: Player)
	if not available then
		-- Só acontece no Studio (modo memória): perfil novo, sem gravar nada.
		return true, nil
	end
	if not acquireStore() then
		-- Produção sem DataStore: falha de carregamento, nunca perfil vazio.
		return false, nil
	end
	mode = "cloud"
	local key = keyFor(player.UserId)
	for attempt = 1, LOCK_RETRIES do
		local force = attempt == LOCK_RETRIES
		local lockedElsewhere = false
		local ok, data = withRetries("Carregar " .. key, function()
			waitForBudget(Enum.DataStoreRequestType.UpdateAsync)
			return store:UpdateAsync(key, function(old)
				-- A transformação pode rodar mais de uma vez: reinicia o indicador.
				lockedElsewhere = false
				old = type(old) == "table" and old or { Data = nil }
				local session = old.Session
				if not force and session and session.JobId ~= jobId and os.time() - (session.Time or 0) < LOCK_TIMEOUT then
					lockedElsewhere = true
					return nil -- cancela a escrita; outro servidor ainda usa os dados
				end
				old.Session = { JobId = jobId, Time = os.time() }
				return old
			end)
		end)
		if not ok then
			return false, nil
		end
		if not lockedElsewhere then
			return true, data and data.Data or nil
		end
		if not player.Parent then
			return false, nil
		end
		task.wait(3)
	end
	return false, nil
end

-- Grava os dados se este servidor ainda for o dono da trava.
-- release = true libera a trava (jogador saiu).
function DataService.Save(player: Player, data, release: boolean?)
	if not available then
		return true -- modo memória (Studio): nada a gravar; o HUD mostra "MODO DE TESTE"
	end
	if not acquireStore() then
		return false
	end
	local key = keyFor(player.UserId)
	local ownsLock = true
	local ok = withRetries("Salvar " .. key, function()
		waitForBudget(Enum.DataStoreRequestType.UpdateAsync)
		return store:UpdateAsync(key, function(old)
			ownsLock = true
			old = type(old) == "table" and old or {}
			local session = old.Session
			if session and session.JobId ~= jobId then
				ownsLock = false
				return nil -- outro servidor assumiu: não sobrescrever
			end
			return {
				Data = data,
				Session = (not release) and { JobId = jobId, Time = os.time() } or nil,
				SavedAt = os.time(),
			}
		end)
	end)
	if not ownsLock then
		warn("[DataService] " .. key .. " pertence a outro servidor; salvamento ignorado.")
	end
	return ok and ownsLock
end

-- Libera a trava sem alterar os dados (jogador saiu antes de terminar de carregar).
function DataService.Release(player: Player)
	if not available or not acquireStore() then return end
	local key = keyFor(player.UserId)
	withRetries("Liberar " .. key, function()
		return store:UpdateAsync(key, function(old)
			if type(old) ~= "table" or not old.Session or old.Session.JobId ~= jobId then
				return nil
			end
			old.Session = nil
			return old
		end)
	end)
end

-- ---------- Ranking global (OrderedDataStore) ----------

local boards = {}
local function board(name)
	if not available then return nil end
	if not boards[name] then
		local ok, result = pcall(function()
			-- No Studio, separado: testes não entram no ranking dos jogadores reais.
			local suffix = (isStudio and STUDIO_SEPARATE_STORE) and "_Studio" or ""
			return DataStoreService:GetOrderedDataStore("GalaxyTop_" .. name .. suffix)
		end)
		boards[name] = ok and result or false
	end
	return boards[name] or nil
end

-- O OrderedDataStore só guarda inteiros até 9,2e18, e quem continua depois de zerar passa
-- disso em horas. Acima de 1e15 o valor é gravado comprimido (a cada 1e6), na mesma ordem.
local PACK_FROM, PACK_STEP, PACK_MAX = 1e15, 1e6, 9e18
local function packScore(value: number): number
	if value > PACK_FROM then value = PACK_FROM + (value - PACK_FROM) / PACK_STEP end
	return math.floor(math.min(value, PACK_MAX))
end
local function unpackScore(stored: number): number
	return stored > PACK_FROM and PACK_FROM + (stored - PACK_FROM) * PACK_STEP or stored
end

-- Devolve true quando gravou (quem chama tenta de novo no próximo salvamento).
function DataService.SubmitScore(name: string, userId: number, value: number): boolean
	local ordered = board(name)
	if not ordered then return false end
	local ok, err = pcall(function()
		waitForBudget(Enum.DataStoreRequestType.SetIncrementSortedAsync)
		ordered:SetAsync(tostring(userId), packScore(value))
	end)
	if not ok then warn("[DataService] Ranking " .. name .. " não gravado: " .. tostring(err)) end
	return ok
end

-- Devolve até `count` entradas { UserId, Value }, do maior para o menor; nil se o
-- DataStore não está disponível, false se a leitura falhou agora.
function DataService.TopScores(name: string, count: number)
	local ordered = board(name)
	if not ordered then return nil end
	local ok, entries = pcall(function()
		local pages = ordered:GetSortedAsync(false, count)
		return pages:GetCurrentPage()
	end)
	if not ok then return false end
	local list = {}
	for _, entry in ipairs(entries) do
		table.insert(list, { UserId = tonumber(entry.key), Value = unpackScore(entry.value) })
	end
	return list
end

return DataService
