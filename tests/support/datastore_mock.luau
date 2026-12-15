-- APIs falsas do Roblox para simular o DataService no Luau CLI.
-- Montado por tools/run_datastore_test.sh: este arquivo + DataService.luau + o teste.
local MockStore = { data = {}, failures = 0, alwaysFail = false, calls = 0 }
local function deepCopy(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for k, v in pairs(value) do copy[k] = deepCopy(v) end
	return copy
end
function MockStore:UpdateAsync(key, transform)
	self.calls += 1
	if self.alwaysFail or self.failures > 0 then
		self.failures = math.max(0, self.failures - 1)
		error("502: API Services rejected request (simulado)")
	end
	local result = transform(deepCopy(self.data[key]))
	if result == nil then return nil end
	self.data[key] = deepCopy(result)
	return deepCopy(result)
end
function MockStore:GetAsync(key)
	if self.getError then error(self.getError) end
	return deepCopy(self.data[key])
end
function MockStore:SetAsync(key, value) self.data[key] = value end

local currentJob = "server-A"
local services = {
	DataStoreService = {
		GetDataStore = function(_, name)
			MockStore.lastName = name
			if MockStore.storeError then error(MockStore.storeError) end
			return MockStore
		end,
		GetOrderedDataStore = function() return MockStore end,
		GetRequestBudgetForRequestType = function() return 100 end,
	},
	RunService = { IsStudio = function() return MockStudio == true end },
}
game = setmetatable({}, { __index = function(_, key)
	if key == "JobId" then return currentJob end
	if key == "GetService" then return function(_, name) return services[name] end end
	return nil
end })
Enum = { DataStoreRequestType = { UpdateAsync = 1, SetIncrementSortedAsync = 2 } }
task = { wait = function() end, spawn = function(f, ...) f(...) end }
warnings = {}
warn = function(text) table.insert(warnings, tostring(text)) end
