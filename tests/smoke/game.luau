-- Monta o DataModel simulado a partir da árvore do Rojo (build/smoke_bundle.luau),
-- cria os serviços usados pelo jogo e executa os scripts reais.
local H = require("./roblox")
local bundle = require("../../build/smoke_bundle")

local Game = {}
local state = H.state
local newInstance = H.newInstance

local function convert(value)
	if type(value) == "table" then
		local kind = value[1]
		if kind == "V3" then return H.Vector3.new(value[2], value[3], value[4]) end
		if kind == "C3" then return H.Color3.new(value[2], value[3], value[4]) end
		if kind == "Enum" then return H.Enum[value[2]][value[3]] end
		if kind == "UDim" then return H.UDim.new(value[2], value[3]) end
	end
	return value
end

-- ---------- Persistência simulada (DataStore) ----------
local function storable(value, path, seen)
	local kind = H.typeof(value)
	if kind == "table" then
		assert(getmetatable(value) == nil, "DataStore: tabela com metatable em " .. path)
		seen = seen or {}
		assert(not seen[value], "DataStore: referência circular em " .. path)
		seen[value] = true
		local copy = {}
		local count, arrayCount = 0, #value
		for key, item in pairs(value) do
			count += 1
			local keyType = type(key)
			assert(keyType == "string" or keyType == "number", "DataStore: chave inválida em " .. path)
			if keyType == "number" then
				assert(arrayCount > 0 and key >= 1 and key <= arrayCount and key % 1 == 0,
					"DataStore: tabela mista ou esparsa em " .. path)
			end
			copy[key] = storable(item, path .. "." .. tostring(key), seen)
		end
		assert(arrayCount == 0 or count == arrayCount, "DataStore: tabela mista em " .. path)
		seen[value] = nil
		return copy
	end
	assert(kind == "number" or kind == "string" or kind == "boolean" or kind == "nil",
		"DataStore: valor não salvável (" .. kind .. ") em " .. path)
	if kind == "number" then
		assert(value == value and value ~= math.huge and value ~= -math.huge, "DataStore: número inválido em " .. path)
	end
	return value
end

Game.saved = {}
local function makeStore(name)
	local data = Game.saved
	local store = {}
	function store.GetAsync(_, key)
		return storable(data[name .. "/" .. key], key)
	end
	function store.SetAsync(_, key, value)
		data[name .. "/" .. key] = storable(value, key)
	end
	function store.UpdateAsync(_, key, transform)
		local current = storable(data[name .. "/" .. key], key)
		local result = transform(current)
		if result ~= nil then
			data[name .. "/" .. key] = storable(result, key)
		end
		return storable(result, key)
	end
	function store.RemoveAsync(_, key)
		data[name .. "/" .. key] = nil
	end
	function store.GetSortedAsync(_, ascending, size)
		local list = {}
		local prefix = name .. "/"
		for key, value in pairs(data) do
			if key:sub(1, #prefix) == prefix then
				table.insert(list, { key = key:sub(#prefix + 1), value = value })
			end
		end
		table.sort(list, function(a, b)
			if ascending then return a.value < b.value end
			return a.value > b.value
		end)
		while #list > size do table.remove(list) end
		return { GetCurrentPage = function() return list end, IsFinished = true }
	end
	return store
end

-- ---------- JSON ----------
local function encode(value)
	local kind = type(value)
	if kind == "nil" then return "null" end
	if kind == "boolean" or kind == "number" then return tostring(value) end
	if kind == "string" then
		return '"' .. value:gsub('[%c"\\]', function(c)
			return string.format("\\u%04x", string.byte(c))
		end) .. '"'
	end
	assert(kind == "table", "JSONEncode: tipo não suportado " .. kind)
	if #value > 0 or next(value) == nil then
		local parts = {}
		for _, item in ipairs(value) do table.insert(parts, encode(item)) end
		return "[" .. table.concat(parts, ",") .. "]"
	end
	local parts = {}
	for key, item in pairs(value) do
		table.insert(parts, encode(tostring(key)) .. ":" .. encode(item))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

local function decode(text)
	local index = 1
	local function skip()
		index = text:find("[^%s]", index) or #text + 1
	end
	local parseValue
	local function parseString()
		index += 1
		local out = {}
		while true do
			local c = text:sub(index, index)
			assert(c ~= "", "JSONDecode: texto sem fim")
			if c == '"' then
				index += 1
				return table.concat(out)
			elseif c == "\\" then
				local n = text:sub(index + 1, index + 1)
				if n == "u" then
					table.insert(out, utf8.char(tonumber(text:sub(index + 2, index + 5), 16)))
					index += 6
				else
					local map = { n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" }
					table.insert(out, map[n] or n)
					index += 2
				end
			else
				table.insert(out, c)
				index += 1
			end
		end
	end
	function parseValue()
		skip()
		local c = text:sub(index, index)
		if c == "{" then
			index += 1
			local result = {}
			skip()
			if text:sub(index, index) == "}" then index += 1 return result end
			while true do
				skip()
				local key = parseString()
				skip()
				assert(text:sub(index, index) == ":", "JSONDecode: ':' esperado")
				index += 1
				result[key] = parseValue()
				skip()
				local sep = text:sub(index, index)
				index += 1
				if sep == "}" then return result end
				assert(sep == ",", "JSONDecode: ',' esperado")
			end
		elseif c == "[" then
			index += 1
			local result = {}
			skip()
			if text:sub(index, index) == "]" then index += 1 return result end
			while true do
				table.insert(result, parseValue())
				skip()
				local sep = text:sub(index, index)
				index += 1
				if sep == "]" then return result end
				assert(sep == ",", "JSONDecode: ',' esperado")
			end
		elseif c == '"' then
			return parseString()
		elseif text:sub(index, index + 3) == "true" then
			index += 4
			return true
		elseif text:sub(index, index + 4) == "false" then
			index += 5
			return false
		elseif text:sub(index, index + 3) == "null" then
			index += 4
			return nil
		end
		local number = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", index)
		assert(number and #number > 0, "JSONDecode: valor inválido na posição " .. index)
		index += #number
		return tonumber(number)
	end
	return parseValue()
end

-- ---------- Raycast (caixas alinhadas aos eixos a partir da orientação) ----------
local function worldBox(part)
	local size = part.Size
	local cframe = part.CFrame
	local half = size / 2
	if part.Shape == H.Enum.PartType.Ball then
		local r = math.min(size.X, size.Y, size.Z) / 2
		return cframe.Position, H.Vector3.new(r, r, r)
	end
	local right, up, back = cframe.RightVector, cframe.UpVector, -cframe.LookVector
	local extent = H.Vector3.new(
		math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z,
		math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(back.Y) * half.Z,
		math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z)
	return cframe.Position, extent
end

local function raycast(_, origin, direction, params)
	local excluded = {}
	local include = params and params.FilterType == H.Enum.RaycastFilterType.Include
	for _, item in ipairs(params and params.FilterDescendantsInstances or {}) do
		excluded[item] = true
	end
	local function filtered(part)
		local current = part
		while current do
			if excluded[current] then return not include end
			current = current.Parent
		end
		return include
	end
	local best, bestT
	for _, part in ipairs(Game.workspace:GetDescendants()) do
		if part:IsA("BasePart") and part.CanQuery ~= false and not filtered(part) then
			local center, extent = worldBox(part)
			local low, high = center - extent, center + extent
			local inside = origin.X > low.X and origin.X < high.X and origin.Y > low.Y and origin.Y < high.Y
				and origin.Z > low.Z and origin.Z < high.Z
			if not inside then
				local tMin, tMax = 0, 1
				local ok = true
				for _, axis in ipairs({ "X", "Y", "Z" }) do
					local o, d = origin[axis], direction[axis]
					if math.abs(d) < 1e-9 then
						if o < low[axis] or o > high[axis] then ok = false break end
					else
						local t1, t2 = (low[axis] - o) / d, (high[axis] - o) / d
						if t1 > t2 then t1, t2 = t2, t1 end
						tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
						if tMin > tMax then ok = false break end
					end
				end
				if ok and (not bestT or tMin < bestT) then
					best, bestT = part, tMin
				end
			end
		end
	end
	if not best then return nil end
	return { Instance = best, Position = origin + direction * bestT, Normal = H.Vector3.yAxis,
		Distance = direction.Magnitude * bestT, Material = best.Material }
end

-- ---------- Serviços ----------
local serviceExtras = {}
serviceExtras.Players = {
	GetPlayers = function(self)
		local list = {}
		for _, child in ipairs(self:GetChildren()) do
			if child.ClassName == "Player" then table.insert(list, child) end
		end
		return list
	end,
	GetPlayerByUserId = function(self, userId)
		for _, child in ipairs(self:GetChildren()) do
			if child.UserId == userId then return child end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function(_, userId) return "Explorador" .. userId end,
	GetUserThumbnailAsync = function() return "rbxasset://textures/ui/GuiImagePlaceholder.png", true end,
}
serviceExtras.DataStoreService = {
	GetDataStore = function(_, name) return makeStore("ds:" .. name) end,
	GetOrderedDataStore = function(_, name) return makeStore("ods:" .. name) end,
	GetRequestBudgetForRequestType = function() return 60 end,
}
serviceExtras.HttpService = {
	JSONEncode = function(_, value) return encode(value) end,
	JSONDecode = function(_, text) return decode(text) end,
	GenerateGUID = function() return "00000000-0000-0000-0000-000000000000" end,
}
serviceExtras.AnalyticsService = {
	LogEconomyEvent = function(_, player, flow, currency, amount, balance, transaction, sku)
		assert(H.typeof(player) == "Instance", "LogEconomyEvent: player")
		assert(type(amount) == "number" and amount > 0, "LogEconomyEvent: amount")
		assert(type(balance) == "number", "LogEconomyEvent: balance")
		assert(type(currency) == "string" and type(transaction) == "string", "LogEconomyEvent: textos")
	end,
	LogOnboardingFunnelStepEvent = function(_, player, step, name)
		assert(H.typeof(player) == "Instance" and type(step) == "number", "LogOnboardingFunnelStepEvent")
	end,
	LogCustomEvent = function() end,
	LogProgressionEvent = function() end,
}
serviceExtras.TweenService = {
	Create = function(_, object, info, goals)
		assert(H.typeof(object) == "Instance", "TweenService:Create espera instância")
		assert(H.typeof(info) == "TweenInfo", "TweenService:Create espera TweenInfo")
		for key, value in pairs(goals) do
			local current = object[key]
			if current ~= nil and H.typeof(current) ~= H.typeof(value) then
				error("Tween de " .. key .. ": tipo " .. H.typeof(value) .. " diferente de " .. H.typeof(current), 2)
			end
		end
		local tween = newInstance("Tween", "Tween")
		local completed = tween.Completed
		state[tween].extra.Play = function()
			H.task.delay(info.Time or 0, function()
				if info.RepeatCount and info.RepeatCount ~= 0 then return end
				for key, value in pairs(goals) do object[key] = value end
				completed:Fire(H.Enum.PlaybackState.Completed)
			end)
		end
		state[tween].extra.Cancel = function() end
		state[tween].extra.Pause = function() end
		return tween
	end,
	GetValue = function(_, alpha) return alpha end,
}
serviceExtras.Debris = { AddItem = function(_, object, life) H.task.delay(life or 10, function() object:Destroy() end) end }
serviceExtras.ContentProvider = { PreloadAsync = function() end, RequestQueueSize = 0 }
serviceExtras.SoundService = { PlayLocalSound = function() end }
serviceExtras.GuiService = {
	GetGuiInset = function() return H.Vector2.new(0, 58), H.Vector2.zero end,
	IsTenFootInterface = function() return false end,
}
serviceExtras.UserInputService = {
	GetFocusedTextBox = function() return nil end,
	GetLastInputType = function() return H.Enum.UserInputType.MouseButton1 end,
	GetMouseLocation = function() return H.Vector2.new(640, 360) end,
	IsKeyDown = function() return false end,
	GetConnectedGamepads = function() return {} end,
	TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, GamepadEnabled = false,
}
serviceExtras.ProximityPromptService = {}
serviceExtras.ReplicatedFirst = { RemoveDefaultLoadingScreen = function() end }
serviceExtras.MarketplaceService = {}
serviceExtras.StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end, GetCore = function() return nil end }

-- ---------- Construção ----------
local function build(node, parent)
	local object = newInstance(node.ClassName, node.Name, serviceExtras[node.ClassName])
	local s = state[object]
	for key, value in pairs(node.Props) do
		s.props[key] = convert(value)
	end
	if node.Source then
		s.source = node.Source
		s.path = node.Path
	end
	for _, child in ipairs(node.Children) do
		build(child, object)
	end
	-- Sem disparar sinais durante a montagem inicial.
	s.parent = parent
	if parent then table.insert(state[parent].children, object) end
	return object
end

function Game.create(mode)
	Game.mode = mode
	local gameObject = newInstance("DataModel", "Game")
	local root = bundle
	for _, child in ipairs(root.Children) do
		build(child, gameObject)
	end
	local gs = state[gameObject]
	gs.props.JobId = ""
	gs.props.PlaceId = 0
	gs.props.GameId = 0
	gs.extra.GetService = function(self, name)
		for _, child in ipairs(gs.children) do
			if state[child].class == name then return child end
		end
		local service = newInstance(name, name, serviceExtras[name])
		state[service].parent = self
		table.insert(gs.children, service)
		return service
	end
	gs.extra.BindToClose = function(_, callback)
		table.insert(H.closeCallbacks, callback)
	end
	gs.extra.IsLoaded = function() return true end
	gs.extra.Loaded = H.Signal.new()
	Game.game = gameObject
	Game.workspace = gameObject:GetService("Workspace")
	state[Game.workspace].extra.Raycast = raycast
	state[Game.workspace].extra.GetServerTimeNow = function() return H.now() end
	state[Game.workspace].props.Gravity = 196.2
	state[Game.workspace].extra.BulkMoveTo = function(_, parts, cframes)
		assert(#parts == #cframes, "BulkMoveTo: listas de tamanhos diferentes")
		for index, part in ipairs(parts) do
			assert(H.typeof(cframes[index]) == "CFrame", "BulkMoveTo espera CFrames")
			part.CFrame = cframes[index]
		end
	end
	H.RunService = gameObject:GetService("RunService")
	state[H.RunService].extra.IsStudio = function() return true end
	state[H.RunService].extra.IsServer = function() return Game.mode == "server" end
	state[H.RunService].extra.IsClient = function() return Game.mode == "client" end
	state[H.RunService].extra.IsRunning = function() return true end
	state[H.RunService].extra.BindToRenderStep = function(_, _name, _priority, callback)
		H.RunService.RenderStepped:Connect(callback)
	end
	state[H.RunService].extra.UnbindFromRenderStep = function() end
	H.Players = gameObject:GetService("Players")
	return gameObject
end

-- ---------- Ambiente dos scripts ----------
local moduleCache = {}
local LOADING = {}
local makeEnv

local function compile(object)
	local s = state[object]
	local fn, err = loadstring(s.source, "=" .. s.path)
	if not fn then error("Falha ao compilar " .. s.path .. ": " .. tostring(err)) end
	setfenv(fn, makeEnv(object))
	return fn
end

local function requireModule(target)
	assert(H.typeof(target) == "Instance", "require espera um ModuleScript, recebeu " .. H.typeof(target))
	local s = state[target]
	assert(s.class == "ModuleScript", "require em " .. s.class)
	local cached = moduleCache[target]
	if cached == LOADING then error("require circular em " .. s.path) end
	if cached ~= nil then return cached.value end
	moduleCache[target] = LOADING
	local results = table.pack(compile(target)())
	if results.n ~= 1 then
		moduleCache[target] = nil
		error("Módulo " .. s.path .. " deve retornar exatamente um valor")
	end
	moduleCache[target] = { value = results[1] }
	return results[1]
end

local fakeOs = setmetatable({
	clock = function() return H.now() end,
	time = function(t)
		if t then return os.time(t) end
		return 1800000000 + math.floor(H.now())
	end,
}, { __index = os })

function makeEnv(scriptObject)
	local env = {
		game = Game.game, workspace = Game.workspace, Workspace = Game.workspace, script = scriptObject,
		Instance = H.Instance, Enum = H.Enum, Vector3 = H.Vector3, Vector2 = H.Vector2, CFrame = H.CFrame,
		Color3 = H.Color3, UDim = H.UDim, UDim2 = H.UDim2, NumberRange = H.NumberRange,
		NumberSequence = H.NumberSequence, NumberSequenceKeypoint = H.NumberSequenceKeypoint,
		ColorSequence = H.ColorSequence, ColorSequenceKeypoint = H.ColorSequenceKeypoint, TweenInfo = H.TweenInfo,
		RaycastParams = H.RaycastParams, OverlapParams = H.OverlapParams, Rect = H.Rect, Font = H.Font,
		PhysicalProperties = H.PhysicalProperties, Random = H.Random, task = H.task, typeof = H.typeof,
		require = requireModule, os = fakeOs,
		tick = function() return H.now() end,
		time = function() return H.now() end,
		wait = function(t) return H.task.wait(t) end,
		delay = H.task.delay,
		spawn = H.task.defer,
		warn = function(...)
			local parts = {}
			for index = 1, select("#", ...) do parts[index] = tostring((select(index, ...))) end
			local message = table.concat(parts, " ")
			table.insert(H.warnings, message)
			print("[warn] " .. message)
		end,
		print = function(...)
			if Game.quiet then return end
			print(...)
		end,
		settings = function()
			return { Rendering = { QualityLevel = H.Enum.QualityLevel.Automatic } }
		end,
		UserSettings = function()
			return { GameSettings = { SavedQualityLevel = H.Enum.SavedQualitySetting.Automatic },
				GetService = function(self, name) return self[name] end }
		end,
	}
	return setmetatable(env, { __index = H.baseEnv })
end

-- Executa todos os scripts de uma classe (Script no servidor, LocalScript no cliente)
-- encontrados sob as raízes indicadas, cada um em sua própria tarefa.
function Game.runScripts(className, roots)
	local started = {}
	for _, rootObject in ipairs(roots) do
		for _, object in ipairs(rootObject:GetDescendants()) do
			local s = state[object]
			if s.class == className and s.source then
				local ok, fn = pcall(compile, object)
				if not ok then
					table.insert(H.errors, tostring(fn))
				else
					H.task.spawn(fn)
					table.insert(started, s.path)
				end
			end
		end
	end
	return started
end

-- Jogador simulado com personagem R15 simples.
function Game.addPlayer(userId, position)
	local player = newInstance("Player", "Explorador" .. userId, {
		GetMouse = function()
			return { Hit = H.CFrame.new(), Target = nil, X = 0, Y = 0, Icon = "" }
		end,
		LoadCharacter = function() end,
		IsInGroup = function() return false end,
		GetRankInGroup = function() return 0 end,
	})
	local ps = state[player]
	ps.props.UserId = userId
	ps.props.DisplayName = "Explorador " .. userId
	ps.props.AccountAge = 30
	local character = newInstance("Model", ps.props.Name)
	local root = newInstance("Part", "HumanoidRootPart")
	root.Size = H.Vector3.new(2, 2, 1)
	root.Position = position or H.Vector3.new(0, 5, 0)
	root.Parent = character
	local head = newInstance("Part", "Head")
	head.Size = H.Vector3.new(2, 1, 1)
	head.Position = root.Position + H.Vector3.new(0, 1.5, 0)
	head.Parent = character
	local torso = newInstance("Part", "UpperTorso")
	torso.Size = H.Vector3.new(2, 2, 1)
	torso.Position = root.Position
	torso.Parent = character
	local humanoid = newInstance("Humanoid", "Humanoid")
	humanoid.Parent = character
	newInstance("Folder", "Backpack").Parent = player
	local playerGui = newInstance("PlayerGui", "PlayerGui")
	playerGui.Parent = player
	newInstance("PlayerScripts", "PlayerScripts").Parent = player
	ps.props.Character = character
	player.Parent = H.Players
	character.Parent = Game.workspace
	H.Players.PlayerAdded:Fire(player)
	player.CharacterAdded:Fire(character)
	return player, character
end

-- Move o personagem (raiz, cabeça e torso) para uma posição.
function Game.moveTo(character, position)
	character.HumanoidRootPart.Position = position
	character.Head.Position = position + H.Vector3.new(0, 1.5, 0)
	character.UpperTorso.Position = position
end

function Game.removePlayer(player)
	H.Players.PlayerRemoving:Fire(player)
	H.step(1 / 30)
	player.Parent = nil
end

Game.H = H
return Game
