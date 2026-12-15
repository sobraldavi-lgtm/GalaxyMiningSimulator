-- Estado do jogador no cliente: um único ouvinte do RemoteEvent InventoryState.
--
-- Por quê: o Roblox só guarda na fila os eventos que chegam antes do PRIMEIRO
-- ouvinte. Com vários LocalScripts conectando em momentos diferentes, os que
-- chegavam depois perdiam o estado inicial (loja, mochila e guia vazios até a
-- próxima ação). Aqui o último estado fica guardado e é entregue na hora a quem
-- se inscrever; o pedido inicial é repetido até a primeira resposta chegar
-- (o servidor só responde depois de carregar o perfil).
--
-- Somente apresentação: o servidor continua sendo a fonte da verdade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:WaitForChild("InventoryState")

local ClientState = {}
ClientState.Remote = remote

local latest = nil
local subscribers = {}

local function deliver(callback, snapshot)
	-- Erro em um script não pode impedir os outros de receberem o estado.
	local ok, err = pcall(callback, snapshot)
	if not ok then
		warn("[ClientState] Falha ao aplicar estado: " .. tostring(err))
	end
end

remote.OnClientEvent:Connect(function(snapshot)
	if type(snapshot) ~= "table" then return end
	latest = snapshot
	for _, callback in ipairs(table.clone(subscribers)) do
		deliver(callback, snapshot)
	end
end)

-- Recebe todos os estados a partir de agora; se já houver um, recebe-o já.
function ClientState.Subscribe(callback)
	table.insert(subscribers, callback)
	if latest then
		task.spawn(deliver, callback, latest)
	end
end

function ClientState.Get()
	return latest
end

-- Pede o estado inicial e repete enquanto não houver resposta
-- (perfil ainda carregando, ou pedido descartado pelo limite de 1 s).
task.spawn(function()
	local delay = 1.5
	while not latest do
		remote:FireServer()
		task.wait(delay)
		delay = math.min(delay * 1.5, 6)
	end
end)

return ClientState
