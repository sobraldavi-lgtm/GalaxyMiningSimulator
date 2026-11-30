-- Simulação mínima da API do Roblox para o teste de jogabilidade no CI.
-- Executa os scripts reais do jogo (com loadstring/setfenv) sobre uma árvore
-- de instâncias simulada, com relógio virtual, tarefas (task.*) em corrotinas
-- e sinais. Cobre o que os scripts usam; não é uma cópia completa do Roblox.
-- Qualquer erro dentro de um script, sinal ou tarefa é registrado em H.errors.
local H = {}
H.errors = {}
H.warnings = {}
H.sent = {} -- [player] = lista de payloads enviados por RemoteEvent:FireClient
H.kicked = {}
H.closeCallbacks = {}

local baseEnv = getfenv()
local now = 0
local queue = {}
local typeOfMeta = {}

-- Erros repetidos (ex.: dentro de um Heartbeat) contam uma vez só.
local seenErrors = {}
local function report(message)
	local key = message:match("^[^\n]*")
	if seenErrors[key] then return end
	seenErrors[key] = true
	table.insert(H.errors, message)
	print("[ERRO] " .. message)
end

-- ---------- Tarefas ----------
local function resume(co, ...)
	if coroutine.status(co) ~= "suspended" then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		report(tostring(err) .. "\n" .. debug.traceback(co))
	end
end

local function newThread(fn)
	return coroutine.create(function(...)
		return fn(...)
	end)
end

local function schedule(co, at, ...)
	table.insert(queue, { co = co, at = at, start = now, args = table.pack(...) })
end

local task = {}
function task.spawn(fn, ...)
	local co = type(fn) == "thread" and fn or newThread(fn)
	resume(co, ...)
	return co
end
function task.defer(fn, ...)
	local co = type(fn) == "thread" and fn or newThread(fn)
	schedule(co, now, ...)
	return co
end
function task.delay(seconds, fn, ...)
	local co = type(fn) == "thread" and fn or newThread(fn)
	schedule(co, now + (seconds or 0), ...)
	return co
end
function task.wait(seconds)
	local co = coroutine.running()
	assert(coroutine.isyieldable(), "task.wait fora de corrotina")
	local start = now
	schedule(co, now + math.max(seconds or 0, 1 / 60))
	coroutine.yield()
	return now - start
end
function task.cancel(co)
	for index = #queue, 1, -1 do
		if queue[index].co == co then table.remove(queue, index) end
	end
	if coroutine.status(co) == "suspended" then coroutine.close(co) end
end
H.task = task

-- ---------- Sinais ----------
local Connection = {}
Connection.__index = Connection
function Connection:Disconnect()
	self.Connected = false
end

local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ handlers = {}, waiting = {} }, Signal)
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect espera uma função")
	local connection = setmetatable({ Connected = true, fn = fn }, Connection)
	table.insert(self.handlers, connection)
	return connection
end
function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end
function Signal:Wait()
	table.insert(self.waiting, coroutine.running())
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, connection in ipairs(table.clone(self.handlers)) do
		if connection.Connected then task.spawn(connection.fn, ...) end
	end
	local waiting = self.waiting
	self.waiting = {}
	for _, co in ipairs(waiting) do resume(co, ...) end
end
H.Signal = Signal

-- ---------- Tipos de dados ----------
local function numbers(...)
	local list = table.pack(...)
	for index = 1, list.n do
		assert(type(list[index]) == "number", "argumento " .. index .. " deveria ser número, recebeu " .. type(list[index]))
	end
end

local Vector3 = {}
local V3 = {}
typeOfMeta[V3] = "Vector3"
local function v3(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
V3.__index = function(v, key)
	if key == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif key == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		if m == 0 then return v3(0 / 0, 0 / 0, 0 / 0) end
		return v3(v.X / m, v.Y / m, v.Z / m)
	end
	local method = Vector3[key]
	if method then return method end
	error(tostring(key) .. " is not a valid member of Vector3", 2)
end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end
function Vector3.new(x, y, z)
	x, y, z = x or 0, y or 0, z or 0
	numbers(x, y, z)
	return v3(x, y, z)
end
function Vector3.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function Vector3.Cross(a, b)
	return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
function Vector3.Lerp(a, b, t) return a + (b - a) * t end
function Vector3.Abs(a) return v3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
function Vector3.Max(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
function Vector3.Min(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function Vector3.FuzzyEq(a, b, eps) return (a - b).Magnitude <= (eps or 1e-5) end
Vector3.zero = v3(0, 0, 0)
Vector3.one = v3(1, 1, 1)
Vector3.xAxis = v3(1, 0, 0)
Vector3.yAxis = v3(0, 1, 0)
Vector3.zAxis = v3(0, 0, 1)
H.Vector3 = Vector3

local Vector2 = {}
local V2 = {}
typeOfMeta[V2] = "Vector2"
local function v2(x, y) return setmetatable({ X = x, Y = y }, V2) end
V2.__index = function(v, key)
	if key == "Magnitude" then return math.sqrt(v.X * v.X + v.Y * v.Y) end
	if key == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y)
		return v2(v.X / m, v.Y / m)
	end
	local method = Vector2[key]
	if method then return method end
	error(tostring(key) .. " is not a valid member of Vector2", 2)
end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b)
	if type(a) == "number" then return v2(a * b.X, a * b.Y) end
	if type(b) == "number" then return v2(a.X * b, a.Y * b) end
	return v2(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a, b)
	if type(b) == "number" then return v2(a.X / b, a.Y / b) end
	return v2(a.X / b.X, a.Y / b.Y)
end
V2.__unm = function(a) return v2(-a.X, -a.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
function Vector2.new(x, y)
	x, y = x or 0, y or 0
	numbers(x, y)
	return v2(x, y)
end
function Vector2.Dot(a, b) return a.X * b.X + a.Y * b.Y end
function Vector2.Lerp(a, b, t) return a + (b - a) * t end
Vector2.zero = v2(0, 0)
Vector2.one = v2(1, 1)
H.Vector2 = Vector2

-- CFrame: matriz de rotação 3x3 (linhas) + posição.
local CFrame = {}
local CF = {}
typeOfMeta[CF] = "CFrame"
local function cf(p, m)
	return setmetatable({ p = p, m = m }, CF)
end
local IDENTITY = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mulM(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return r
end
local function mulV(m, v)
	return v3(m[1] * v.X + m[2] * v.Y + m[3] * v.Z, m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z)
end
local function transpose(m)
	return { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] }
end
CF.__index = function(c, key)
	if key == "Position" or key == "p" then return c.p end
	if key == "X" then return c.p.X end
	if key == "Y" then return c.p.Y end
	if key == "Z" then return c.p.Z end
	if key == "LookVector" then return v3(-c.m[3], -c.m[6], -c.m[9]) end
	if key == "RightVector" then return v3(c.m[1], c.m[4], c.m[7]) end
	if key == "UpVector" then return v3(c.m[2], c.m[5], c.m[8]) end
	if key == "Rotation" then return cf(Vector3.zero, c.m) end
	local method = CFrame[key]
	if method then return method end
	error(tostring(key) .. " is not a valid member of CFrame", 2)
end
CF.__mul = function(a, b)
	if getmetatable(b) == CF then
		return cf(a.p + mulV(a.m, b.p), mulM(a.m, b.m))
	end
	return a.p + mulV(a.m, b)
end
CF.__add = function(a, b) return cf(a.p + b, a.m) end
CF.__sub = function(a, b) return cf(a.p - b, a.m) end
local function rotX(a) local c, s = math.cos(a), math.sin(a); return { 1, 0, 0, 0, c, -s, 0, s, c } end
local function rotY(a) local c, s = math.cos(a), math.sin(a); return { c, 0, s, 0, 1, 0, -s, 0, c } end
local function rotZ(a) local c, s = math.cos(a), math.sin(a); return { c, -s, 0, s, c, 0, 0, 0, 1 } end
function CFrame.new(x, y, z, ...)
	if x == nil then return cf(Vector3.zero, IDENTITY) end
	if getmetatable(x) == V3 then
		if y ~= nil and getmetatable(y) == V3 then return CFrame.lookAt(x, y) end
		return cf(x, IDENTITY)
	end
	local extra = table.pack(...)
	if extra.n == 9 then
		return cf(v3(x, y, z), { extra[1], extra[2], extra[3], extra[4], extra[5], extra[6], extra[7], extra[8], extra[9] })
	end
	numbers(x, y, z)
	return cf(v3(x, y, z), IDENTITY)
end
function CFrame.Angles(rx, ry, rz)
	numbers(rx, ry, rz)
	return cf(Vector3.zero, mulM(mulM(rotX(rx), rotY(ry)), rotZ(rz)))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromOrientation(rx, ry, rz)
	return cf(Vector3.zero, mulM(mulM(rotY(ry), rotX(rx)), rotZ(rz)))
end
function CFrame.fromAxisAngle(axis, angle)
	local u = axis.Unit
	local c, s, t = math.cos(angle), math.sin(angle), 1 - math.cos(angle)
	local x, y, z = u.X, u.Y, u.Z
	return cf(Vector3.zero, {
		t * x * x + c, t * x * y - s * z, t * x * z + s * y,
		t * x * y + s * z, t * y * y + c, t * y * z - s * x,
		t * x * z - s * y, t * y * z + s * x, t * z * z + c,
	})
end
function CFrame.lookAt(at, target, up)
	up = up or Vector3.yAxis
	local look = (target - at)
	if look.Magnitude < 1e-9 then return cf(at, IDENTITY) end
	look = look.Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-9 then right = look:Cross(Vector3.zAxis) end
	right = right.Unit
	local upv = right:Cross(look)
	return cf(at, { right.X, upv.X, -look.X, right.Y, upv.Y, -look.Y, right.Z, upv.Z, -look.Z })
end
function CFrame.Inverse(c)
	local t = transpose(c.m)
	return cf(-mulV(t, c.p), t)
end
function CFrame.Lerp(a, b, alpha) return cf(a.p:Lerp(b.p, alpha), alpha < 0.5 and a.m or b.m) end
function CFrame.PointToObjectSpace(c, v) return mulV(transpose(c.m), v - c.p) end
function CFrame.PointToWorldSpace(c, v) return c * v end
function CFrame.VectorToWorldSpace(c, v) return mulV(c.m, v) end
function CFrame.VectorToObjectSpace(c, v) return mulV(transpose(c.m), v) end
function CFrame.ToObjectSpace(a, b) return CFrame.Inverse(a) * b end
function CFrame.ToWorldSpace(a, b) return a * b end
function CFrame.GetComponents(c)
	local m = c.m
	return c.p.X, c.p.Y, c.p.Z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9]
end
function CFrame.ToEulerAnglesXYZ(c) return 0, 0, 0 end
CFrame.identity = cf(Vector3.zero, IDENTITY)
H.CFrame = CFrame

local Color3 = {}
local C3 = {}
typeOfMeta[C3] = "Color3"
local function c3(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end
C3.__index = function(_, key)
	local method = Color3[key]
	if method then return method end
	error(tostring(key) .. " is not a valid member of Color3", 2)
end
C3.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
function Color3.new(r, g, b)
	r, g, b = r or 0, g or 0, b or 0
	numbers(r, g, b)
	return c3(r, g, b)
end
function Color3.fromRGB(r, g, b)
	r, g, b = r or 0, g or 0, b or 0
	numbers(r, g, b)
	return c3(r / 255, g / 255, b / 255)
end
function Color3.fromHex(hex)
	assert(type(hex) == "string", "Color3.fromHex espera texto")
	local clean = hex:gsub("^#", "")
	assert(#clean == 6 and clean:match("^%x+$"), "Hex inválido: " .. hex)
	return c3(tonumber(clean:sub(1, 2), 16) / 255, tonumber(clean:sub(3, 4), 16) / 255, tonumber(clean:sub(5, 6), 16) / 255)
end
function Color3.fromHSV(h, s, v)
	numbers(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local k = i % 6
	if k == 0 then return c3(v, t, p) elseif k == 1 then return c3(q, v, p) elseif k == 2 then return c3(p, v, t)
	elseif k == 3 then return c3(p, q, v) elseif k == 4 then return c3(t, p, v) end
	return c3(v, p, q)
end
function Color3.Lerp(a, b, t)
	assert(getmetatable(b) == C3, "Color3:Lerp espera Color3")
	numbers(t)
	return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end
function Color3.ToHSV(c)
	local maxc, minc = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d = maxc - minc
	local h = 0
	if d > 0 then
		if maxc == c.R then h = ((c.G - c.B) / d) % 6
		elseif maxc == c.G then h = (c.B - c.R) / d + 2
		else h = (c.R - c.G) / d + 4 end
		h /= 6
	end
	return h, maxc == 0 and 0 or d / maxc, maxc
end
function Color3.ToHex(c)
	return string.format("%02X%02X%02X", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end
H.Color3 = Color3

local UDim = {}
local UD = {}
typeOfMeta[UD] = "UDim"
UD.__index = UD
UD.__add = function(a, b) return setmetatable({ Scale = a.Scale + b.Scale, Offset = a.Offset + b.Offset }, UD) end
function UDim.new(scale, offset)
	scale, offset = scale or 0, offset or 0
	numbers(scale, offset)
	return setmetatable({ Scale = scale, Offset = offset }, UD)
end
H.UDim = UDim

local UDim2 = {}
local UD2 = {}
typeOfMeta[UD2] = "UDim2"
local function ud2(xs, xo, ys, yo)
	return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo), Width = UDim.new(xs, xo), Height = UDim.new(ys, yo) }, UD2)
end
UD2.__index = function(_, key)
	local method = UDim2[key]
	if method then return method end
	error(tostring(key) .. " is not a valid member of UDim2", 2)
end
UD2.__add = function(a, b) return ud2(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
UD2.__sub = function(a, b) return ud2(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end
UD2.__eq = function(a, b)
	return a.X.Scale == b.X.Scale and a.X.Offset == b.X.Offset and a.Y.Scale == b.Y.Scale and a.Y.Offset == b.Y.Offset
end
function UDim2.new(xs, xo, ys, yo)
	if getmetatable(xs) == UD then
		return ud2(xs.Scale, xs.Offset, xo.Scale, xo.Offset)
	end
	xs, xo, ys, yo = xs or 0, xo or 0, ys or 0, yo or 0
	numbers(xs, xo, ys, yo)
	return ud2(xs, xo, ys, yo)
end
function UDim2.fromScale(x, y)
	x, y = x or 0, y or 0
	numbers(x, y)
	return ud2(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	x, y = x or 0, y or 0
	numbers(x, y)
	return ud2(0, x, 0, y)
end
function UDim2.Lerp(a, b, t)
	return ud2(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t,
		a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t)
end
H.UDim2 = UDim2

-- Tipos que só guardam valores (sem matemática no jogo).
local function recordType(name, build)
	local meta = { __index = {} }
	typeOfMeta[meta] = name
	return {
		new = function(...)
			return setmetatable(build(...), meta)
		end,
	}
end
H.NumberRange = recordType("NumberRange", function(min, max)
	numbers(min)
	return { Min = min, Max = max or min }
end)
H.NumberSequenceKeypoint = recordType("NumberSequenceKeypoint", function(time, value, envelope)
	numbers(time, value)
	return { Time = time, Value = value, Envelope = envelope or 0 }
end)
H.ColorSequenceKeypoint = recordType("ColorSequenceKeypoint", function(time, color)
	numbers(time)
	assert(getmetatable(color) == C3, "ColorSequenceKeypoint espera Color3")
	return { Time = time, Value = color }
end)
H.NumberSequence = recordType("NumberSequence", function(a, b)
	if type(a) == "number" then return { Keypoints = { { Time = 0, Value = a }, { Time = 1, Value = b or a } } } end
	assert(type(a) == "table" and #a >= 2, "NumberSequence precisa de 2+ pontos")
	assert(a[1].Time == 0 and a[#a].Time == 1, "NumberSequence deve começar em 0 e terminar em 1")
	return { Keypoints = a }
end)
H.ColorSequence = recordType("ColorSequence", function(a, b)
	if getmetatable(a) == C3 then return { Keypoints = { { Time = 0, Value = a }, { Time = 1, Value = b or a } } } end
	assert(type(a) == "table" and #a >= 2, "ColorSequence precisa de 2+ pontos")
	assert(a[1].Time == 0 and a[#a].Time == 1, "ColorSequence deve começar em 0 e terminar em 1")
	return { Keypoints = a }
end)
H.TweenInfo = recordType("TweenInfo", function(time, style, direction, repeatCount, reverses, delayTime)
	return { Time = time or 1, EasingStyle = style, EasingDirection = direction, RepeatCount = repeatCount or 0,
		Reverses = reverses or false, DelayTime = delayTime or 0 }
end)
H.RaycastParams = recordType("RaycastParams", function()
	return { FilterDescendantsInstances = {}, FilterType = nil, IgnoreWater = false }
end)
H.OverlapParams = H.RaycastParams
H.Rect = recordType("Rect", function(a, b, c, d) return { Min = { a, b }, Max = { c, d } } end)
H.PhysicalProperties = recordType("PhysicalProperties", function(...) return { ... } end)
H.Font = recordType("Font", function(family, weight, style) return { Family = family, Weight = weight, Style = style } end)
H.Font.fromEnum = function(item) return setmetatable({ Family = tostring(item) }, {}) end
H.Font.fromName = function(name) return setmetatable({ Family = name }, {}) end

local Random = {}
Random.__index = Random
typeOfMeta[Random] = "Random"
H.Random = {
	new = function(seed)
		local state = setmetatable({ seed = (seed or os.time()) % 2147483647 }, Random)
		if state.seed <= 0 then state.seed = 12345 end
		return state
	end,
}
function Random:NextNumber(min, max)
	self.seed = (self.seed * 16807) % 2147483647
	local value = self.seed / 2147483647
	if min then return min + (max - min) * value end
	return value
end
function Random:NextInteger(min, max)
	assert(min <= max, "NextInteger: mínimo maior que máximo")
	return min + math.floor(self:NextNumber() * (max - min + 1))
end

-- ---------- Enum ----------
local enumMeta = { __tostring = function(item) return "Enum." .. item.EnumType .. "." .. item.Name end }
typeOfMeta[enumMeta] = "EnumItem"
local enumTypes = {}
H.Enum = setmetatable({}, {
	__index = function(_, typeName)
		local items = enumTypes[typeName]
		if not items then
			items = setmetatable({}, {
				__index = function(list, itemName)
					if itemName == "GetEnumItems" then
						return function() return {} end
					end
					local item = setmetatable({ Name = itemName, EnumType = typeName, Value = 0 }, enumMeta)
					rawset(list, itemName, item)
					return item
				end,
			})
			enumTypes[typeName] = items
		end
		return items
	end,
})

-- ---------- Instâncias ----------
local state = setmetatable({}, { __mode = "k" })
local InstanceMeta = {}
local methods = {}

local CLASS_PARENTS = {
	Part = "BasePart", MeshPart = "BasePart", WedgePart = "BasePart", TrussPart = "BasePart",
	SpawnLocation = "Part", UnionOperation = "BasePart", CornerWedgePart = "BasePart",
	BasePart = "PVInstance", Model = "PVInstance", PVInstance = "Instance",
	Workspace = "Model",
	Frame = "GuiObject", TextLabel = "GuiObject", TextButton = "GuiButton", ImageButton = "GuiButton",
	ImageLabel = "GuiObject", TextBox = "GuiObject", ScrollingFrame = "GuiObject", CanvasGroup = "GuiObject",
	ViewportFrame = "GuiObject", GuiButton = "GuiObject", GuiObject = "GuiBase2d",
	ScreenGui = "LayerCollector", BillboardGui = "LayerCollector", SurfaceGui = "LayerCollector",
	LayerCollector = "GuiBase2d", GuiBase2d = "Instance",
	Script = "BaseScript", LocalScript = "Script", BaseScript = "LuaSourceContainer", ModuleScript = "LuaSourceContainer",
	PointLight = "Light", SpotLight = "Light", SurfaceLight = "Light",
	IntValue = "ValueBase", NumberValue = "ValueBase", StringValue = "ValueBase", BoolValue = "ValueBase",
	ObjectValue = "ValueBase",
	UIListLayout = "UIGridStyleLayout", UIGridLayout = "UIGridStyleLayout", UIGridStyleLayout = "UILayout",
	UIStroke = "UIComponent", UICorner = "UIComponent", UIGradient = "UIComponent", UIPadding = "UIComponent",
	UIScale = "UIComponent", UISizeConstraint = "UIConstraint", UITextSizeConstraint = "UIConstraint",
	UIAspectRatioConstraint = "UIConstraint", UIConstraint = "UIComponent", UILayout = "UIComponent",
	BloomEffect = "PostEffect", ColorCorrectionEffect = "PostEffect", DepthOfFieldEffect = "PostEffect",
	SunRaysEffect = "PostEffect", BlurEffect = "PostEffect",
	Weld = "JointInstance", Motor6D = "JointInstance",
	Humanoid = "Instance",
}
local function isA(className, target)
	local current = className
	while current do
		if current == target then return true end
		current = CLASS_PARENTS[current]
	end
	return target == "Instance"
end

-- Valores padrão por classe para propriedades lidas sem terem sido definidas.
local DEFAULTS = {
	BasePart = function()
		return { Size = Vector3.new(4, 1, 2), Position = Vector3.zero, Orientation = Vector3.zero,
			Color = Color3.new(0.64, 0.64, 0.64), Transparency = 0, Anchored = false, CanCollide = true,
			CanQuery = true, CanTouch = true, CastShadow = true, Material = H.Enum.Material.Plastic,
			Reflectance = 0, Massless = false, Shape = H.Enum.PartType.Block, LocalTransparencyModifier = 0,
			AssemblyLinearVelocity = Vector3.zero }
	end,
	GuiObject = function()
		return { Size = UDim2.new(), Position = UDim2.new(), AnchorPoint = Vector2.zero, Visible = true,
			BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 1, ZIndex = 1,
			LayoutOrder = 0, Rotation = 0, AbsoluteSize = Vector2.new(100, 100), AbsolutePosition = Vector2.zero,
			Text = "", TextTransparency = 0, TextColor3 = Color3.new(0, 0, 0), TextSize = 14, ImageTransparency = 0,
			ClipsDescendants = false, Active = false, AutoButtonColor = true, Selectable = false,
			CanvasSize = UDim2.new(), CanvasPosition = Vector2.zero, AbsoluteCanvasSize = Vector2.new(100, 100),
			AbsoluteWindowSize = Vector2.new(100, 100), TextBounds = Vector2.new(40, 14), GroupTransparency = 0,
			Interactable = true, TextFits = true }
	end,
	LayerCollector = function()
		return { Enabled = true, AbsoluteSize = Vector2.new(1280, 720), ResetOnSpawn = true, Size = UDim2.new() }
	end,
	Humanoid = function()
		return { Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, MoveDirection = Vector3.zero,
			FloorMaterial = H.Enum.Material.Plastic, HipHeight = 2 }
	end,
	Light = function() return { Brightness = 1, Range = 8, Enabled = true, Color = Color3.new(1, 1, 1) } end,
	ValueBase = function() return { Value = 0 } end,
	Sound = function() return { Volume = 0.5, PlaybackSpeed = 1, IsLoaded = true, IsPlaying = false, TimeLength = 1, Playing = false } end,
	ParticleEmitter = function() return { Enabled = true, Rate = 5 } end,
	Camera = function()
		return { FieldOfView = 70, ViewportSize = Vector2.new(1280, 720), CFrame = CFrame.new(0, 20, 20) }
	end,
	UIScale = function() return { Scale = 1 } end,
	UIStroke = function() return { Thickness = 1, Transparency = 0, Color = Color3.new(0, 0, 0), Enabled = true } end,
	UIGradient = function() return { Rotation = 0, Offset = Vector2.zero, Enabled = true } end,
	UIListLayout = function() return { AbsoluteContentSize = Vector2.new(100, 100), Padding = UDim.new() } end,
	UIGridLayout = function() return { AbsoluteContentSize = Vector2.new(100, 100) } end,
	ProximityPrompt = function() return { Enabled = true, MaxActivationDistance = 10, HoldDuration = 0 } end,
	Beam = function() return { Enabled = true } end,
	Trail = function() return { Enabled = true } end,
	Highlight = function() return { Enabled = true } end,
	Attachment = function() return { Position = Vector3.zero, CFrame = CFrame.new(), WorldPosition = Vector3.zero } end,
}

local EVENTS = {
	OnServerEvent = true, OnClientEvent = true, Triggered = true, TriggerEnded = true, PromptShown = true,
	PromptHidden = true, PromptTriggered = true, PromptButtonHoldBegan = true, PromptButtonHoldEnded = true,
	PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, CharacterRemoving = true,
	CharacterAppearanceLoaded = true,
	ChildAdded = true, ChildRemoved = true, DescendantAdded = true, DescendantRemoving = true, Destroying = true,
	AncestryChanged = true, Changed = true, AttributeChanged = true,
	Heartbeat = true, RenderStepped = true, Stepped = true, PreRender = true, PostSimulation = true,
	Event = true, Completed = true, Died = true, Touched = true, TouchEnded = true, Ended = true, Loaded = true,
	MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true, MouseButton2Click = true,
	Activated = true, MouseEnter = true, MouseLeave = true, MouseMoved = true, SelectionGained = true,
	SelectionLost = true, InputBegan = true, InputEnded = true, InputChanged = true, FocusLost = true,
	Focused = true, TouchTap = true, TouchStarted = true, TouchEnded2 = true, JumpRequest = true,
	LastInputTypeChanged = true, WindowFocused = true, WindowFocusReleased = true, MenuOpened = true,
	MenuClosed = true, StateChanged = true, Running = true, Jumping = true, FreeFalling = true,
	MoveToFinished = true, Played = true, Stopped = true, DidLoop = true, Paused = true, Resumed = true,
}

local function newInstance(className, name, extra)
	local object = setmetatable({}, InstanceMeta)
	local defaults = {}
	local current = className
	while current do
		local build = DEFAULTS[current]
		if build then
			for key, value in pairs(build()) do
				if defaults[key] == nil then defaults[key] = value end
			end
		end
		current = CLASS_PARENTS[current]
	end
	state[object] = {
		class = className, props = { Name = name or className }, defaults = defaults, children = {},
		attrs = {}, signals = {}, attrSignals = {}, propSignals = {}, extra = extra or {}, parent = nil,
	}
	return object
end
H.newInstance = newInstance

local function signalOf(s, key)
	local signal = s.signals[key]
	if not signal then
		signal = Signal.new()
		s.signals[key] = signal
	end
	return signal
end

local function fullName(object)
	local s = state[object]
	local parts = {}
	while object and state[object] and state[object].class ~= "DataModel" do
		table.insert(parts, 1, state[object].props.Name)
		object = state[object].parent
	end
	return #parts > 0 and table.concat(parts, ".") or (s and s.props.Name or "?")
end
H.fullName = fullName

InstanceMeta.__tostring = function(object)
	return state[object].props.Name
end

InstanceMeta.__index = function(object, key)
	local s = state[object]
	if key == "Parent" then return s.parent end
	if key == "ClassName" then return s.class end
	local value = s.props[key]
	if value ~= nil then return value end
	if key == "CFrame" and isA(s.class, "BasePart") then
		-- Peças do cenário têm Position e Orientation (graus), como no Rojo.
		local o = s.props.Orientation or Vector3.zero
		local rotation = CFrame.fromOrientation(math.rad(o.X), math.rad(o.Y), math.rad(o.Z))
		return rotation + (s.props.Position or Vector3.zero)
	end
	local extra = s.extra[key]
	if extra ~= nil then return extra end
	local method = methods[key]
	if method then return method end
	for _, child in ipairs(s.children) do
		if state[child].props.Name == key then return child end
	end
	if EVENTS[key] then return signalOf(s, key) end
	local default = s.defaults[key]
	if default ~= nil then return default end
	return nil
end

local function fireDescendantAdded(ancestor, object)
	while ancestor do
		local s = state[ancestor]
		if s.signals.DescendantAdded then s.signals.DescendantAdded:Fire(object) end
		ancestor = s.parent
	end
end

local function setParent(object, parent)
	local s = state[object]
	if s.destroyed and parent ~= nil then
		error("The Parent property of " .. s.props.Name .. " is locked (Destroy)", 3)
	end
	if parent ~= nil then
		assert(state[parent], "Parent deve ser uma instância")
		local check = parent
		while check do
			assert(check ~= object, "Parent circular")
			check = state[check].parent
		end
	end
	local old = s.parent
	if old == parent then return end
	if old then
		local list = state[old].children
		local index = table.find(list, object)
		if index then table.remove(list, index) end
		if state[old].signals.ChildRemoved then state[old].signals.ChildRemoved:Fire(object) end
	end
	s.parent = parent
	if parent then
		table.insert(state[parent].children, object)
		if state[parent].signals.ChildAdded then state[parent].signals.ChildAdded:Fire(object) end
		fireDescendantAdded(parent, object)
		local function deep(node)
			for _, child in ipairs(state[node].children) do
				fireDescendantAdded(parent, child)
				deep(child)
			end
		end
		deep(object)
	end
	if s.signals.AncestryChanged then s.signals.AncestryChanged:Fire(object, parent) end
end

InstanceMeta.__newindex = function(object, key, value)
	local s = state[object]
	if key == "Parent" then
		setParent(object, value)
		return
	end
	if key == "ClassName" then error("ClassName é somente leitura", 2) end
	if type(key) ~= "string" then error("Chave inválida em instância", 2) end
	-- Tipos básicos: atribuir um tipo diferente do padrão é um erro no Roblox.
	local default = s.defaults[key]
	if default ~= nil and value ~= nil then
		local expected, received = H.typeof(default), H.typeof(value)
		-- Texto aceita número (o Roblox converte), como em label.Text = 10.
		local converted = expected == "string" and received == "number"
		if not converted and expected ~= received then
			error(string.format("Tipo inválido para %s.%s: esperado %s, recebido %s", s.class, key, expected, received), 2)
		end
	end
	if key == "CFrame" and getmetatable(value) == CF then
		s.props.Position = value.p
	elseif key == "Position" and getmetatable(value) == V3 and s.props.CFrame then
		s.props.CFrame = cf(value, s.props.CFrame.m)
	end
	local old = s.props[key]
	s.props[key] = value
	if old ~= value then
		local signal = s.propSignals[key]
		if signal then signal:Fire() end
		-- ValueBase.Changed entrega o novo valor; nas demais classes, o nome da propriedade.
		if s.signals.Changed then
			if isA(s.class, "ValueBase") then
				if key == "Value" then s.signals.Changed:Fire(value) end
			else
				s.signals.Changed:Fire(key)
			end
		end
	end
end

-- Métodos comuns de Instance
function methods.FindFirstChild(self, name, recursive)
	for _, child in ipairs(state[self].children) do
		if state[child].props.Name == name then return child end
	end
	if recursive then
		for _, child in ipairs(state[self].children) do
			local found = methods.FindFirstChild(child, name, true)
			if found then return found end
		end
	end
	return nil
end
function methods.WaitForChild(self, name, timeout)
	assert(type(name) == "string", "WaitForChild espera um nome")
	local child = methods.FindFirstChild(self, name)
	if child then return child end
	local start = now
	local warned = false
	while true do
		task.wait()
		child = methods.FindFirstChild(self, name)
		if child then return child end
		if timeout and now - start >= timeout then return nil end
		if not timeout and not warned and now - start > 5 then
			warned = true
			local message = "Infinite yield possible on '" .. fullName(self) .. ":WaitForChild(\"" .. name .. "\")'"
			table.insert(H.warnings, message)
			H.infiniteYields = (H.infiniteYields or 0) + 1
			print("[AVISO] " .. message)
		end
	end
end
function methods.FindFirstChildOfClass(self, className)
	for _, child in ipairs(state[self].children) do
		if state[child].class == className then return child end
	end
	return nil
end
function methods.FindFirstChildWhichIsA(self, className, recursive)
	for _, child in ipairs(state[self].children) do
		if isA(state[child].class, className) then return child end
	end
	if recursive then
		for _, child in ipairs(state[self].children) do
			local found = methods.FindFirstChildWhichIsA(child, className, true)
			if found then return found end
		end
	end
	return nil
end
function methods.FindFirstAncestor(self, name)
	local current = state[self].parent
	while current do
		if state[current].props.Name == name then return current end
		current = state[current].parent
	end
	return nil
end
function methods.FindFirstAncestorWhichIsA(self, className)
	local current = state[self].parent
	while current do
		if isA(state[current].class, className) then return current end
		current = state[current].parent
	end
	return nil
end
methods.FindFirstAncestorOfClass = methods.FindFirstAncestorWhichIsA
function methods.GetChildren(self)
	return table.clone(state[self].children)
end
function methods.GetDescendants(self)
	local list = {}
	local function walk(node)
		for _, child in ipairs(state[node].children) do
			table.insert(list, child)
			walk(child)
		end
	end
	walk(self)
	return list
end
function methods.IsA(self, className)
	return isA(state[self].class, className)
end
function methods.IsDescendantOf(self, ancestor)
	local current = state[self].parent
	while current do
		if current == ancestor then return true end
		current = state[current].parent
	end
	return false
end
function methods.IsAncestorOf(self, descendant)
	return methods.IsDescendantOf(descendant, self)
end
function methods.Destroy(self)
	local s = state[self]
	if s.signals.Destroying then s.signals.Destroying:Fire() end
	for _, child in ipairs(table.clone(s.children)) do methods.Destroy(child) end
	setParent(self, nil)
	s.destroyed = true
end
function methods.ClearAllChildren(self)
	for _, child in ipairs(table.clone(state[self].children)) do methods.Destroy(child) end
end
function methods.Clone(self)
	local s = state[self]
	local copy = newInstance(s.class, s.props.Name, s.extra)
	local cs = state[copy]
	for key, value in pairs(s.props) do cs.props[key] = value end
	for key, value in pairs(s.attrs) do cs.attrs[key] = value end
	cs.source, cs.path = s.source, s.path
	for _, child in ipairs(s.children) do
		local childCopy = methods.Clone(child)
		setParent(childCopy, copy)
	end
	return copy
end
function methods.GetFullName(self)
	return fullName(self)
end
local ATTRIBUTE_TYPES = { number = true, string = true, boolean = true, Vector3 = true, Vector2 = true, Color3 = true,
	CFrame = true, UDim = true, UDim2 = true, NumberRange = true, ColorSequence = true, NumberSequence = true,
	EnumItem = true, Rect = true, Font = true }
function methods.SetAttribute(self, name, value)
	assert(type(name) == "string", "SetAttribute espera um nome")
	if value ~= nil and not ATTRIBUTE_TYPES[H.typeof(value)] then
		error("SetAttribute: tipo não suportado (" .. H.typeof(value) .. ") em " .. name, 2)
	end
	local s = state[self]
	local old = s.attrs[name]
	s.attrs[name] = value
	if old ~= value then
		local signal = s.attrSignals[name]
		if signal then signal:Fire() end
		if s.signals.AttributeChanged then s.signals.AttributeChanged:Fire(name) end
	end
end
function methods.GetAttribute(self, name)
	return state[self].attrs[name]
end
function methods.GetAttributes(self)
	return table.clone(state[self].attrs)
end
function methods.GetAttributeChangedSignal(self, name)
	local s = state[self]
	local signal = s.attrSignals[name]
	if not signal then
		signal = Signal.new()
		s.attrSignals[name] = signal
	end
	return signal
end
function methods.GetPropertyChangedSignal(self, name)
	local s = state[self]
	local signal = s.propSignals[name]
	if not signal then
		signal = Signal.new()
		s.propSignals[name] = signal
	end
	return signal
end
function methods.GetPivot(self)
	local s = state[self]
	if s.props.CFrame then return s.props.CFrame end
	local position = s.props.Position
	if position and getmetatable(position) == V3 then return InstanceMeta.__index(self, "CFrame") end
	for _, child in ipairs(s.children) do
		if isA(state[child].class, "BasePart") then return methods.GetPivot(child) end
	end
	return CFrame.new()
end
function methods.PivotTo(self, target)
	local s = state[self]
	if isA(s.class, "BasePart") then
		InstanceMeta.__newindex(self, "CFrame", target)
	end
end
function methods.GetBoundingBox(self)
	return methods.GetPivot(self), Vector3.new(4, 4, 4)
end
function methods.GetExtentsSize() return Vector3.new(4, 4, 4) end
-- RemoteEvent / BindableEvent
function methods.FireClient(self, player, ...)
	assert(state[player] and state[player].class == "Player", "FireClient espera um Player")
	H.sent[player] = H.sent[player] or {}
	table.insert(H.sent[player], { remote = state[self].props.Name, args = table.pack(...) })
	if H.onFireClient then H.onFireClient(self, player, ...) end
end
function methods.FireAllClients(self, ...)
	for _, player in ipairs(methods.GetChildren(H.Players)) do methods.FireClient(self, player, ...) end
end
function methods.FireServer(self, ...)
	if H.onFireServer then H.onFireServer(self, ...) end
end
function methods.Fire(self, ...)
	signalOf(state[self], "Event"):Fire(...)
end
function methods.Kick(self, message)
	H.kicked[self] = message or true
end
-- Física / animação / som: sem efeito
local function noop() end
for _, name in ipairs({ "Play", "Stop", "Pause", "Resume", "Cancel", "Emit", "BreakJoints", "SetNetworkOwner",
	"ApplyImpulse", "MoveTo", "ChangeState", "SetStateEnabled", "LoadCharacter", "CaptureFocus", "ReleaseFocus",
	"TweenPosition", "TweenSize", "TweenSizeAndPosition", "InputHoldBegin", "InputHoldEnd", "Preload" }) do
	methods[name] = noop
end
function methods.GetMass() return 1 end

-- Construtor público Instance.new
H.Instance = {
	new = function(className, parent)
		assert(type(className) == "string", "Instance.new espera o nome da classe")
		local object = newInstance(className)
		if className == "BindableEvent" then
			-- garante o sinal Event
			local _ = object.Event
		end
		if parent then setParent(object, parent) end
		return object
	end,
}

function H.typeof(value)
	if state[value] then return "Instance" end
	local meta = getmetatable(value)
	if meta and typeOfMeta[meta] then return typeOfMeta[meta] end
	if getmetatable(value) == Signal then return "RBXScriptSignal" end
	if getmetatable(value) == Connection then return "RBXScriptConnection" end
	return type(value)
end
H.state = state
H.isA = isA

-- ---------- Relógio virtual ----------
function H.now()
	return now
end

function H.step(dt)
	now += dt
	if H.RunService then
		local s = state[H.RunService]
		if s.signals.Stepped then s.signals.Stepped:Fire(now, dt) end
		if s.signals.Heartbeat then s.signals.Heartbeat:Fire(dt) end
		if s.signals.RenderStepped then s.signals.RenderStepped:Fire(dt) end
		if s.signals.PreRender then s.signals.PreRender:Fire(dt) end
	end
	local due = {}
	for index = #queue, 1, -1 do
		if queue[index].at <= now then
			table.insert(due, table.remove(queue, index))
		end
	end
	table.sort(due, function(a, b) return a.at < b.at end)
	for _, item in ipairs(due) do
		resume(item.co, table.unpack(item.args, 1, item.args.n))
	end
end

function H.advance(seconds)
	local target = now + seconds
	while now < target - 1e-9 do
		H.step(math.min(1 / 30, target - now))
	end
end

H.baseEnv = baseEnv
return H
