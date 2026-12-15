-- APIs falsas para simular src/client/ClientState.luau no Luau CLI.
-- Montado por tools/run_clientstate_test.sh: este arquivo + módulo + teste.
local clock = 0
local sleepers = {}
task = {
	spawn = function(f, ...)
		local co = coroutine.create(f)
		local ok, err = coroutine.resume(co, ...)
		if not ok then error(err) end
	end,
	wait = function(seconds)
		table.insert(sleepers, { at = clock + (seconds or 0), co = coroutine.running() })
		coroutine.yield()
	end,
}
-- Avança o relógio falso e acorda quem estava esperando.
function advance(seconds)
	clock += seconds
	local ready = {}
	for i = #sleepers, 1, -1 do
		if sleepers[i].at <= clock then
			table.insert(ready, table.remove(sleepers, i))
		end
	end
	for _, entry in ipairs(ready) do
		assert(coroutine.resume(entry.co))
	end
end
warnings = {}
warn = function(text) table.insert(warnings, tostring(text)) end

local listeners = {}
requests = 0
RemoteMock = {
	OnClientEvent = { Connect = function(_, f) table.insert(listeners, f) end },
	FireServer = function() requests += 1 end,
}
function serverPublish(snapshot)
	for _, f in ipairs(listeners) do f(snapshot) end
end
local replicated = { WaitForChild = function() return RemoteMock end }
game = { GetService = function() return replicated end }
