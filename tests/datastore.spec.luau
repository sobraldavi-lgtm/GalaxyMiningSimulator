-- Simulação do DataService com DataStore falso (trava de sessão, falhas e jogador novo).
-- Executar: sh tools/run_datastore_test.sh   (monta mock + módulo real + este teste)
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end
local function newServer(job)
	currentJob = job
	local module = LoadDataService()
	module.Init()
	return module
end

local player = { UserId = 99, Parent = true }

-- 1. Jogador novo: carregamento OK e sem dados (não é falha).
local A = newServer("server-A")
local ok, data = A.Load(player)
equal(ok, true, "Perfil novo carrega")
equal(data, nil, "Perfil novo não tem dados")
equal(MockStore.data.player_99.Session.JobId, "server-A", "Trava de sessão do servidor A")

-- 2. Salvar e confirmar a gravação.
equal(A.Save(player, { Credits = 500 }), true, "Salva")
equal(MockStore.data.player_99.Data.Credits, 500, "Dados gravados")

-- 3. Outro servidor (B) com a trava ativa: espera, e na última tentativa assume.
local B = newServer("server-B")
local okB, dataB = B.Load(player)
equal(okB, true, "B assume a trava depois das tentativas")
equal(dataB.Credits, 500, "B recebe os dados salvos, não um perfil vazio")
equal(MockStore.data.player_99.Session.JobId, "server-B", "Trava agora é de B")

-- 4. O servidor antigo (A) não sobrescreve os dados de B.
currentJob = "server-A"
equal(A.Save(player, { Credits = 1 }), false, "A perdeu a trava: salvamento recusado")
equal(MockStore.data.player_99.Data.Credits, 500, "Dados de B preservados")

-- 5. B salva e libera ao sair.
currentJob = "server-B"
equal(B.Save(player, { Credits = 800 }, true), true, "B salva e libera")
equal(MockStore.data.player_99.Session, nil, "Trava liberada")

-- 6. Falha momentânea: tentativas limitadas resolvem.
MockStore.failures = 2
equal(B.Save(player, { Credits = 900 }), true, "Salva após 2 falhas")
equal(MockStore.data.player_99.Data.Credits, 900, "Gravado depois de tentar de novo")

-- 7. Falha persistente ao carregar: devolve falha (o jogo expulsa com aviso),
--    nunca "perfil novo" que sobrescreveria os dados existentes.
MockStore.alwaysFail = true
local before = MockStore.calls
local okFail, dataFail = B.Load(player)
equal(okFail, false, "Falha ao carregar é falha")
equal(dataFail, nil, "Sem dados")
equal(MockStore.calls - before, 5, "Tentativas limitadas (5)")
-- 8. Falha persistente ao salvar: informa false.
equal(B.Save(player, { Credits = 0 }), false, "Salvamento falhou")
MockStore.alwaysFail = false
equal(MockStore.data.player_99.Data.Credits, 900, "Dados intactos após falhas")

-- 9. Jogador sai enquanto outro servidor ainda tem a trava: desiste sem gravar.
MockStore.data.player_99.Session = { JobId = "server-C", Time = os.time() }
local leaving = { UserId = 99, Parent = nil }
local okLeft = B.Load(leaving)
equal(okLeft, false, "Saiu durante a espera: não carrega")
equal(MockStore.data.player_99.Session.JobId, "server-C", "Não tomou a trava de quem saiu")

-- 10. Produção usa o armazenamento real; nunca há "modo memória" silencioso.
equal(MockStore.lastName, "GalaxyMiningPlayers_v1", "Produção usa o DataStore real")
equal(B.Mode(), "cloud", "Produção em modo nuvem")

-- 11. Studio com API desligada: modo memória com aviso de configuração,
--     armazenamento separado (_Studio) e nada gravado.
MockStudio = true
MockStore.getError = "502: API Services rejected request with error. HTTP 403 (Forbidden)"
warnings = {}
local S = newServer("studio")
equal(S.Mode(), "memory", "Studio sem API: modo memória")
equal(S.IsAvailable(), false, "Studio sem API: indisponível")
equal(MockStore.lastName, "GalaxyMiningPlayers_v1_Studio", "Studio usa armazenamento separado")
assert(string.find(warnings[#warnings], "Enable Studio Access", 1, true), "Aviso explica como ativar a API")
local callsBefore = MockStore.calls
local okS, dataS = S.Load(player)
equal(okS, true, "Memória: entra como perfil novo")
equal(dataS, nil, "Memória: sem dados")
equal(MockStore.calls, callsBefore, "Memória: nenhuma escrita no DataStore")

-- 12. Studio com falha real (não de permissão): também memória, mas com aviso diferente.
MockStore.getError = "502: Service unavailable (simulado)"
warnings = {}
local S2 = newServer("studio-2")
equal(S2.Mode(), "memory", "Studio com falha real: memória")
assert(string.find(warnings[#warnings], "falhou no Studio", 1, true), "Aviso distingue falha real")

-- 13. Studio com API ativa: modo nuvem no armazenamento de teste.
MockStore.getError = nil
local S3 = newServer("studio-3")
equal(S3.Mode(), "cloud", "Studio com API: nuvem")
equal(S3.IsAvailable(), true, "Studio com API: disponível")
MockStudio = false

-- 14. Produção com GetDataStore falhando: carregamento falha (expulsa com aviso),
--     em vez de começar com perfil vazio.
MockStore.storeError = "GetDataStore indisponível (simulado)"
local P = newServer("server-P")
local okP, dataP = P.Load(player)
equal(okP, false, "Produção sem DataStore: falha de carregamento")
equal(dataP, nil, "Produção sem DataStore: nenhum perfil vazio")
equal(P.Save(player, { Credits = 1 }), false, "Produção sem DataStore: salvamento não finge sucesso")
MockStore.storeError = nil
equal(MockStore.data.player_99.Data.Credits, 900, "Dados preservados")

-- 15. Top 50: grava por jogador, lê do maior para o menor, limita a quantidade.
local T = newServer("server-T")
for index = 1, 60 do equal(T.SubmitScore("Lifetime", index, index * 100 + 0.9), true, "Grava " .. index) end
local top = T.TopScores("Lifetime", 50)
equal(#top, 50, "No máximo 50")
equal(top[1].UserId, 60, "Maior valor em primeiro")
equal(top[1].Value, 6000, "Valor inteiro")
-- 15b. Quem zerou e continua passa do limite de 64 bits do OrderedDataStore: o valor é gravado
--      comprimido, volta com erro desprezível e ninguém empata no teto.
for index, credits in ipairs({ 9e14, 1e15, 2.5e16, 9e18, 4e20, 4.1e20 }) do
	equal(T.SubmitScore("Fortunas", index, credits), true, "Fortuna " .. credits .. " é gravada")
end
local rich = T.TopScores("Fortunas", 50)
for place, credits in ipairs({ 4.1e20, 4e20, 9e18, 2.5e16, 1e15, 9e14 }) do
	assert(math.abs(rich[place].Value / credits - 1) < 1e-6, "Fortuna em ordem e com o valor certo: " .. credits)
end
-- 16. Falha momentânea: a gravação avisa que não gravou e a leitura não vira lista vazia.
MockStore.alwaysFail = true
equal(T.SubmitScore("Lifetime", 1, 999999), false, "Falha ao gravar é informada")
equal(T.TopScores("Lifetime", 50), false, "Falha ao ler é false, não lista vazia")
MockStore.alwaysFail = false
-- 17. Ranking do Studio separado do ranking dos jogadores.
MockStudio = true
local R = newServer("studio-ranking")
R.SubmitScore("Lifetime", 777, 1e9)
MockStudio = false
equal(MockOrdered.GalaxyTop_Lifetime.values["777"], nil, "Teste no Studio não entra no ranking real")
equal(MockOrdered.GalaxyTop_Lifetime_Studio.values["777"], 1e9, "Ranking de teste separado")

print("PASS: DataService simulado (trava de sessão, concorrência, falhas e perfil novo).")
