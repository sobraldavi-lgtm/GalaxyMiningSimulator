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
print("PASS: DataService simulado (trava de sessão, concorrência, falhas e perfil novo).")
