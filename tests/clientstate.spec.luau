-- Simulação do ClientState: estado inicial entregue a todos os scripts do cliente,
-- mesmo os que se inscrevem depois, e pedido repetido até o servidor responder.
-- Executar: sh tools/run_clientstate_test.sh
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end

local ClientState = LoadClientState()
equal(requests, 1, "Pede o estado ao iniciar")

-- Perfil ainda carregando: o servidor não responde; o cliente pede de novo.
advance(1.5)
equal(requests, 2, "Repete o pedido")
advance(2.25)
equal(requests, 3, "Repete com espera crescente")

-- Primeiro script inscrito (ex.: HUD) e o estado chega.
local hud = {}
ClientState.Subscribe(function(s) table.insert(hud, s) end)
serverPublish({ Credits = 10 })
equal(#hud, 1, "HUD recebe o estado")
advance(10)
equal(requests, 3, "Para de pedir depois da primeira resposta")

-- Script que conecta depois (ex.: Loja): recebe o último estado imediatamente.
local shop = {}
ClientState.Subscribe(function(s) table.insert(shop, s) end)
equal(#shop, 1, "Inscrito atrasado recebe o estado guardado")
equal(shop[1].Credits, 10, "Estado guardado é o mais recente")

-- Atualizações seguintes chegam a todos.
serverPublish({ Credits = 25 })
equal(#hud, 2, "HUD recebe atualização")
equal(#shop, 2, "Loja recebe atualização")
equal(ClientState.Get().Credits, 25, "Get devolve o último estado")

-- Erro em um script não impede os outros.
ClientState.Subscribe(function() error("falha simulada") end)
serverPublish({ Credits = 30 })
equal(hud[3].Credits, 30, "Outros continuam recebendo após erro")
assert(#warnings >= 1, "Erro registrado com aviso")

-- Dados inválidos do evento são ignorados.
serverPublish("lixo")
equal(#hud, 3, "Ignora estado que não é tabela")
print("PASS: ClientState simulado (estado inicial para todos os scripts, novas tentativas e isolamento de erros).")
