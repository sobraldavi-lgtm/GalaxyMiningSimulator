-- Roblox simulado para o Luau CLI: instâncias, CFrame, eventos, relógio e tweens.
-- Só o necessário para executar os scripts do jogo fora do Studio.
-- NÃO é o Roblox: física, renderização e rede são aproximações. Propriedade ou
-- método que não existe na API real gera erro, como no Studio.
-- Entrada (globais definidos por simular.py): CLASSES, SCENE, SOURCES.
local realClock, realTypeof, realPrint = os.clock, typeof, print
getfenv() -- desliga atalhos do compilador para os globais trocados abaixo

-- ---------- Tipos de valor ----------
local function valueType(name)
	local meta = { __type = name }
	return meta
end
local V3, V2, CF, C3, UD, UD2 = valueType("Vector3"), valueType("Vector2"), valueType("CFrame"),
	valueType("Color3"), valueType("UDim"), valueType("UDim2")
local function num(v, what)
	if type(v) ~= "number" then error((what or "número") .. " esperado, recebeu " .. type(v), 3) end
	return v
end
local function v3(x, y, z) return setmetatable({ X = num(x or 0), Y = num(y or 0), Z = num(z or 0) }, V3) end
local function v2(x, y) return setmetatable({ X = num(x or 0), Y = num(y or 0) }, V2) end
Vector3 = { new = v3, zero = v3(), one = v3(1, 1, 1), xAxis = v3(1), yAxis = v3(0, 1), zAxis = v3(0, 0, 1) }
Vector2 = { new = v2, zero = v2(), one = v2(1, 1), xAxis = v2(1), yAxis = v2(0, 1) }
local v3m = {}
function v3m.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function v3m.Cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function v3m.Min(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
function v3m.Max(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end
function v3m.Lerp(a, b, t) return v3(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end
V3.__index = function(self, key)
	if key == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
	if key == "Unit" then local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) return v3(self.X / m, self.Y / m, self.Z / m) end
	return v3m[key] or error("Vector3 não tem " .. tostring(key), 2)
end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end
local v2m = {}
function v2m.Lerp(a, b, t) return v2(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
V2.__index = function(self, key)
	if key == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2) end
	if key == "Unit" then local m = math.sqrt(self.X ^ 2 + self.Y ^ 2) return v2(self.X / m, self.Y / m) end
	return v2m[key] or error("Vector2 não tem " .. tostring(key), 2)
end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b)
	if type(a) == "number" then return v2(a * b.X, a * b.Y) end
	return type(b) == "number" and v2(a.X * b, a.Y * b) or v2(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a, b) return type(b) == "number" and v2(a.X / b, a.Y / b) or v2(a.X / b.X, a.Y / b.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end

-- CFrame: x y z + matriz de rotação por linhas.
local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x, y, z, a or 1, b or 0, c or 0, d or 0, e or 1, f or 0, g or 0, h or 0, i or 1 }, CF)
end
local function cfMul(p, q)
	local r = {}
	for row = 0, 2 do
		local a, b, c = p[4 + row * 3], p[5 + row * 3], p[6 + row * 3]
		r[row + 1] = p[row + 1] + a * q[1] + b * q[2] + c * q[3]
		for col = 0, 2 do r[4 + row * 3 + col] = a * q[4 + col] + b * q[7 + col] + c * q[10 + col] end
	end
	return setmetatable(r, CF)
end
local function cfVec(p, v) return v3(p[1] + p[4] * v.X + p[5] * v.Y + p[6] * v.Z, p[2] + p[7] * v.X + p[8] * v.Y + p[9] * v.Z, p[3] + p[10] * v.X + p[11] * v.Y + p[12] * v.Z) end
local function cfRot(p, v) return v3(p[4] * v.X + p[5] * v.Y + p[6] * v.Z, p[7] * v.X + p[8] * v.Y + p[9] * v.Z, p[10] * v.X + p[11] * v.Y + p[12] * v.Z) end
local cfm = {}
function cfm.Inverse(p)
	local r = cf(0, 0, 0, p[4], p[7], p[10], p[5], p[8], p[11], p[6], p[9], p[12])
	local t = cfRot(r, v3(p[1], p[2], p[3]))
	r[1], r[2], r[3] = -t.X, -t.Y, -t.Z
	return r
end
function cfm.PointToWorldSpace(p, v) return cfVec(p, v) end
function cfm.VectorToWorldSpace(p, v) return cfRot(p, v) end
function cfm.PointToObjectSpace(p, v) return cfVec(cfm.Inverse(p), v) end
function cfm.VectorToObjectSpace(p, v) return cfRot(cfm.Inverse(p), v) end
function cfm.ToWorldSpace(p, q) return cfMul(p, q) end
function cfm.ToObjectSpace(p, q) return cfMul(cfm.Inverse(p), q) end
function cfm.GetComponents(p) return table.unpack(p) end
function cfm.ToOrientation(p)
	return math.asin(math.clamp(-p[9], -1, 1)), math.atan2(p[6], p[12]), math.atan2(p[7], p[8])
end
local function axisAngle(axis, t)
	local u, c, s = axis.Unit, math.cos(t), math.sin(t)
	local x, y, z, k = u.X, u.Y, u.Z, 1 - c
	return cf(0, 0, 0, c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k,
		y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k)
end
function cfm.Lerp(p, q, t)
	local d = cfMul(cfm.Inverse(p), q)
	local angle = math.acos(math.clamp((d[4] + d[8] + d[12] - 1) / 2, -1, 1))
	local rot = cf(0, 0, 0)
	if angle > 1e-4 then
		local axis = v3(d[11] - d[9], d[6] - d[10], d[7] - d[5])
		if axis.Magnitude < 1e-5 then axis = v3(0, 1, 0) end
		rot = axisAngle(axis, angle * t)
	end
	local r = cfMul(cf(0, 0, 0, table.unpack(p, 4, 12)), rot)
	r[1], r[2], r[3] = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t
	return r
end
CF.__index = function(p, key)
	if key == "Position" or key == "p" then return v3(p[1], p[2], p[3]) end
	if key == "X" then return p[1] elseif key == "Y" then return p[2] elseif key == "Z" then return p[3] end
	if key == "Rotation" then return cf(0, 0, 0, table.unpack(p, 4, 12)) end
	if key == "LookVector" then return v3(-p[6], -p[9], -p[12]) end
	if key == "RightVector" then return v3(p[4], p[7], p[10]) end
	if key == "UpVector" then return v3(p[5], p[8], p[11]) end
	return cfm[key] or error("CFrame não tem " .. tostring(key), 2)
end
CF.__mul = function(p, q) return getmetatable(q) == V3 and cfVec(p, q) or cfMul(p, q) end
CF.__add = function(p, v) return cf(p[1] + v.X, p[2] + v.Y, p[3] + v.Z, table.unpack(p, 4, 12)) end
CF.__sub = function(p, v) return cf(p[1] - v.X, p[2] - v.Y, p[3] - v.Z, table.unpack(p, 4, 12)) end
CF.__eq = function(p, q) for i = 1, 12 do if p[i] ~= q[i] then return false end end return true end
local function lookAt(at, target, up)
	local back = at - target
	if back.Magnitude < 1e-6 then return cf(at.X, at.Y, at.Z) end
	back = back.Unit
	local right = v3m.Cross(up or v3(0, 1, 0), back)
	if right.Magnitude < 1e-6 then right = v3(1, 0, 0) end
	right = right.Unit
	local top = v3m.Cross(back, right)
	return cf(at.X, at.Y, at.Z, right.X, top.X, back.X, right.Y, top.Y, back.Y, right.Z, top.Z, back.Z)
end
local function rx(a) local c, s = math.cos(a), math.sin(a) return cf(0, 0, 0, 1, 0, 0, 0, c, -s, 0, s, c) end
local function ry(a) local c, s = math.cos(a), math.sin(a) return cf(0, 0, 0, c, 0, s, 0, 1, 0, -s, 0, c) end
local function rz(a) local c, s = math.cos(a), math.sin(a) return cf(0, 0, 0, c, -s, 0, s, c, 0, 0, 0, 1) end
CFrame = {
	identity = cf(0, 0, 0),
	new = function(x, y, z, ...)
		if x == nil then return cf(0, 0, 0) end
		if type(x) == "table" then
			if y then return lookAt(x, y) end
			return cf(x.X, x.Y, x.Z)
		end
		return cf(num(x), num(y), num(z), ...)
	end,
	Angles = function(a, b, c) return cfMul(cfMul(rx(num(a)), ry(num(b))), rz(num(c))) end,
	fromOrientation = function(a, b, c) return cfMul(cfMul(ry(b), rx(a)), rz(c)) end,
	fromAxisAngle = axisAngle, lookAt = lookAt,
	lookAlong = function(at, dir, up) return lookAt(at, at + dir, up) end,
	fromMatrix = function(at, r, u, b)
		b = b or v3m.Cross(r, u)
		return cf(at.X, at.Y, at.Z, r.X, u.X, b.X, r.Y, u.Y, b.Y, r.Z, u.Z, b.Z)
	end,
}
CFrame.fromEulerAnglesXYZ = CFrame.Angles
CFrame.fromEulerAnglesYXZ = CFrame.fromOrientation

local function c3(r, g, b) return setmetatable({ R = num(r or 0), G = num(g or 0), B = num(b or 0) }, C3) end
local c3m = {}
function c3m.Lerp(a, b, t) return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
function c3m.ToHex(a) return string.format("%02x%02x%02x", math.round(a.R * 255), math.round(a.G * 255), math.round(a.B * 255)) end
function c3m.ToHSV(a)
	local hi, lo = math.max(a.R, a.G, a.B), math.min(a.R, a.G, a.B)
	local d, h = hi - lo, 0
	if d > 0 then
		if hi == a.R then h = ((a.G - a.B) / d) % 6 elseif hi == a.G then h = (a.B - a.R) / d + 2 else h = (a.R - a.G) / d + 4 end
	end
	return h / 6, hi == 0 and 0 or d / hi, hi
end
C3.__index = function(_, key) return c3m[key] or error("Color3 não tem " .. tostring(key), 2) end
C3.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
Color3 = {
	new = c3,
	fromRGB = function(r, g, b) return c3(r / 255, g / 255, b / 255) end,
	fromHex = function(hex)
		hex = hex:gsub("#", "")
		assert(#hex == 6 and hex:match("^%x+$"), "cor hex inválida: " .. hex)
		return c3(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255)
	end,
	fromHSV = function(h, s, v)
		local function f(n) local k = (n + h * 6) % 6 return v - v * s * math.max(0, math.min(k, 4 - k, 1)) end
		return c3(f(5), f(3), f(1))
	end,
}
UD.__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end
UDim = { new = function(s, o) return setmetatable({ Scale = num(s or 0), Offset = num(o or 0) }, UD) end }
local function ud2(a, b, c, d) return setmetatable({ X = UDim.new(a, b), Y = UDim.new(c, d) }, UD2) end
UD2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
UD2.__index = function(self, key)
	if key == "Width" then return self.X elseif key == "Height" then return self.Y end
	if key == "Lerp" then return function(a, b, t)
		return ud2(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t,
			a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t)
	end end
	error("UDim2 não tem " .. tostring(key), 2)
end
UD2.__add = function(a, b) return ud2(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
UD2.__sub = function(a, b) return ud2(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end
UDim2 = {
	new = function(a, b, c, d) if type(a) == "table" then return ud2(a.Scale, a.Offset, b.Scale, b.Offset) end return ud2(a, b, c, d) end,
	fromScale = function(x, y) return ud2(x, 0, y, 0) end, fromOffset = function(x, y) return ud2(0, x, 0, y) end,
}
local function plain(name)
	local meta = valueType(name)
	meta.__index = function(_, key) error(name .. " não tem " .. tostring(key), 2) end
	return meta
end
local NR, NSK, NS, CSK, CS, TI, FT, RP, RR, RAY =
	plain("NumberRange"), plain("NumberSequenceKeypoint"), plain("NumberSequence"), plain("ColorSequenceKeypoint"),
	plain("ColorSequence"), plain("TweenInfo"), plain("Font"), valueType("RaycastParams"), plain("RaycastResult"), plain("Ray")
NumberRange = { new = function(a, b) return setmetatable({ Min = num(a), Max = num(b or a) }, NR) end }
NumberSequenceKeypoint = { new = function(t, v, e) return setmetatable({ Time = num(t), Value = num(v), Envelope = e or 0 }, NSK) end }
ColorSequenceKeypoint = { new = function(t, v) return setmetatable({ Time = num(t), Value = v }, CSK) end }
local function sequence(meta, key, check)
	return { new = function(a, b)
		local points = a
		if typeof(a) ~= "table" then points = { key.new(0, a), key.new(1, b == nil and a or b) } end
		assert(#points >= 2 and points[1].Time == 0 and points[#points].Time == 1, "sequência precisa ir de 0 a 1")
		for i, p in ipairs(points) do check(p.Value); assert(i == 1 or p.Time >= points[i - 1].Time, "sequência fora de ordem") end
		return setmetatable({ Keypoints = points }, meta)
	end }
end
TweenInfo = { new = function(t, style, dir, count, reverses, delay)
	return setmetatable({ Time = t or 1, EasingStyle = style or Enum.EasingStyle.Quad,
		EasingDirection = dir or Enum.EasingDirection.Out, RepeatCount = count or 0, Reverses = reverses or false, DelayTime = delay or 0 }, TI)
end }
Font = {
	new = function(family, weight, style) return setmetatable({ Family = family, Weight = weight or Enum.FontWeight.Regular, Style = style or Enum.FontStyle.Normal }, FT) end,
	fromEnum = function(e) return setmetatable({ Family = e.Name, Weight = Enum.FontWeight.Regular, Style = Enum.FontStyle.Normal }, FT) end,
}
RaycastParams = { new = function() return setmetatable({ FilterType = Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, IgnoreWater = false, CollisionGroup = "Default", RespectCanCollide = false }, RP) end }
local R3 = plain("Region3")
Region3 = { new = function(a, b) return setmetatable({ Min = a, Max = b, Size = b - a }, R3) end }
local RNG = valueType("Random")
local rngm = {}
RNG.__index = rngm
function rngm.NextNumber(self, a, b)
	self.s = (self.s * 48271) % 2147483647
	local u = self.s / 2147483647
	return a and a + (b - a) * u or u
end
function rngm.NextInteger(self, a, b) assert(b >= a) return a + math.floor(self:NextNumber() * (b - a + 1)) end
Random = { new = function(seed) return setmetatable({ s = ((seed or 12345) * 7919 + 104729) % 2147483646 + 1 }, RNG) end }

-- ---------- Enum ----------
local ENUMI = { __type = "EnumItem" }
ENUMI.__index = function(self, key) error("EnumItem não tem " .. tostring(key), 2) end
ENUMI.__tostring = function(self) return "Enum." .. self.EnumType .. "." .. self.Name end
Enum = setmetatable({}, { __index = function(self, kind)
	local members = ENUMS[kind] or error("Enum." .. kind .. " não existe", 2)
	local group = {}
	for name, value in pairs(members) do
		group[name] = setmetatable({ Name = name, Value = value, EnumType = kind }, ENUMI)
	end
	group.GetEnumItems = function() local list = {} for name in pairs(members) do table.insert(list, group[name]) end return list end
	setmetatable(group, { __index = function(_, key) error(tostring(key) .. " não existe em Enum." .. kind, 2) end })
	rawset(self, kind, group)
	return group
end })
NumberSequence = sequence(NS, NumberSequenceKeypoint, num)
ColorSequence = sequence(CS, ColorSequenceKeypoint, function(c) assert(getmetatable(c) == C3, "ColorSequence precisa de Color3") end)

function typeof(value)
	if type(value) == "table" then
		local meta = getmetatable(value)
		if meta and meta.__type then return meta.__type end
	end
	return realTypeof(value)
end

-- ---------- Relógio e tarefas ----------
Sim = { now = 0, errors = {}, warnings = {}, log = {}, frame = 0 }
local realOs = os
os = { clock = function() return Sim.now end, date = realOs.date,
	time = function(t) return t and realOs.time(t) or 1798000000 + math.floor(Sim.now) end }
local sleepers = {}
-- Fila por horário (Sim.events): com muitos bots, o relógio salta de evento em
-- evento em vez de percorrer todas as tarefas a cada quadro.
local heap, order = nil, 0
local function before(a, b) return a.at < b.at or a.at == b.at and a.n < b.n end
local function sleep(item)
	if not heap then table.insert(sleepers, item) return end
	order += 1
	item.n = order
	local i = #heap + 1
	while i > 1 do
		local up = i // 2
		if before(heap[up], item) then break end
		heap[i] = heap[up]
		i = up
	end
	heap[i] = item
end
local function popSleeper()
	local top, last = heap[1], table.remove(heap)
	local size = #heap
	if size > 0 then
		local i = 1
		while true do
			local child = i * 2
			if child > size then break end
			if child < size and before(heap[child + 1], heap[child]) then child += 1 end
			if before(last, heap[child]) then break end
			heap[i] = heap[child]
			i = child
		end
		heap[i] = last
	end
	return top
end
local function report(co, err)
	local text = tostring(err) .. "\n" .. debug.traceback(co)
	table.insert(Sim.errors, text)
end
local function resume(co, ...)
	if coroutine.status(co) == "dead" then return end
	local ok, err = coroutine.resume(co, ...)
	if not ok then report(co, err) end
end
local function toThread(f) return type(f) == "thread" and f or coroutine.create(f) end
task = {
	spawn = function(f, ...) local co = toThread(f) resume(co, ...) return co end,
	defer = function(f, ...) local co = toThread(f) sleep({ at = Sim.now, co = co, args = { ... } }) return co end,
	delay = function(t, f, ...) local co = toThread(f) sleep({ at = Sim.now + (t or 0), co = co, args = { ... } }) return co end,
	wait = function(t)
		local start = Sim.now
		sleep({ at = Sim.now + math.max(t or 0, heap and 1 / 60 or 1e-4), co = coroutine.running(), args = {} })
		coroutine.yield()
		return Sim.now - start
	end,
	cancel = function(co) for i = #sleepers, 1, -1 do if sleepers[i].co == co then table.remove(sleepers, i) end end end,
}
wait, spawn, delay = nil, nil, nil
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end table.insert(Sim.log, table.concat(t, " ")) end
warn = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end table.insert(Sim.warnings, table.concat(t, " ")) end

local SIG = { __type = "RBXScriptSignal" }
SIG.__index = SIG
local CONN = { __type = "RBXScriptConnection" }
CONN.__index = CONN
function CONN:Disconnect() self.Connected = false end
local function signal() return setmetatable({ list = {} }, SIG) end
function SIG:Connect(f)
	assert(type(f) == "function", "Connect precisa de função")
	local c = setmetatable({ Connected = true, f = f }, CONN)
	table.insert(self.list, c)
	if self.queue then local q = self.queue self.queue = nil for _, args in ipairs(q) do task.defer(f, table.unpack(args, 1, args.n)) end end
	return c
end
function SIG:Once(f) local c c = self:Connect(function(...) c:Disconnect() f(...) end) return c end
function SIG:Wait() local co = coroutine.running() self:Once(function(...) resume(co, ...) end) return coroutine.yield() end
local function fire(sig, ...)
	if #sig.list == 0 then return end
	local alive = {}
	for _, c in ipairs(sig.list) do if c.Connected then table.insert(alive, c) end end
	sig.list = alive
	for _, c in ipairs(table.clone(alive)) do if c.Connected then resume(coroutine.create(c.f), ...) end end
end
Sim.signal, Sim.fire = signal, fire

-- ---------- Instâncias ----------
local INST = { __type = "Instance" }
local data = setmetatable({}, { __mode = "k" }) -- instância -> { class, props, children, parent, attrs, sig }
local methods, readers = {}, {}
local DEFAULT = {
	Transparency = 0, BackgroundTransparency = 0, Visible = true, Enabled = true, Active = false, ZIndex = 1,
	CanCollide = true, CanTouch = true, CanQuery = true, CastShadow = true, Anchored = false, TextTransparency = 0,
	ImageTransparency = 0, TextSize = 14, Text = "", Scale = 1, MaxTextSize = 100, MinTextSize = 1, Thickness = 1,
	GroupTransparency = 0, FieldOfView = 70, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, Rate = 20, Volume = 0.5, PlaybackSpeed = 1,
	Range = 8, Brightness = 1, Health = 100, MaxHealth = 100, HipHeight = 2, Rotation = 0, FillTransparency = 0.5, OutlineTransparency = 0,
	Reflectance = 0, LayoutOrder = 0, ResetOnSpawn = true, DisplayOrder = 0, PixelsPerStud = 50, LightInfluence = 1, StarCount = 3000,
	ScrollingEnabled = true, HoldDuration = 0, MaxActivationDistance = 10, RequiresLineOfSight = true, AutoButtonColor = true,
	GlobalShadows = true, ClockTime = 14, MaxDistance = 0, CharacterAutoLoads = true, Gravity = 196.2, Interactable = true, TextStrokeTransparency = 1, WaitForChild = nil,
}
local function defaultOf(class, key, kind)
	if DEFAULT[key] ~= nil and typeof(DEFAULT[key]) == kind then return DEFAULT[key] end
	if key == "Size" then return kind == "UDim2" and ud2(0, 0, 0, 0) or kind == "Vector3" and v3(4, 1.2, 2) or kind == "NumberSequence" and NumberSequence.new(1) or nil end
	if key == "Material" then return Enum.Material.Plastic elseif key == "Shape" and class == "Part" then return Enum.PartType.Block end
	if key == "Font" then return Enum.Font.SourceSans elseif key == "FontFace" then return Font.fromEnum(Enum.Font.SourceSans) end
	if key == "SortOrder" then return Enum.SortOrder.LayoutOrder elseif key == "FillDirection" then return Enum.FillDirection.Vertical end
	if kind == "number" then return 0 elseif kind == "boolean" then return false elseif kind == "string" or kind == "ContentId" then return "" end
	if kind == "Vector3" then return v3() elseif kind == "Vector2" then return v2() elseif kind == "CFrame" then return cf(0, 0, 0) end
	if kind == "Color3" then return (key == "BackgroundColor3" or key == "Color") and c3(0.64, 0.64, 0.64) or c3() end
	if kind == "UDim2" then return ud2(0, 0, 0, 0) elseif kind == "UDim" then return UDim.new(0, 0) end
	if kind == "NumberSequence" then return NumberSequence.new(0) elseif kind == "ColorSequence" then return ColorSequence.new(c3(1, 1, 1)) end
	if kind == "NumberRange" then return NumberRange.new(5, 10) end
	return nil
end
local function propType(class, key)
	local at = class
	while at do
		local entry = CLASSES[at]
		if entry.p[key] then return entry.p[key] end
		at = entry.s
	end
end
local function isA(class, want)
	while class do if class == want then return true end class = CLASSES[class].s end
	return false
end
local function getSig(self, key)
	local d = data[self]
	if not d.sig[key] then d.sig[key] = signal() end
	return d.sig[key]
end
local function changed(self, key) local s = data[self].sig["$" .. key] if s then fire(s) end end
local function fits(kind, value)
	local got = typeof(value)
	if value == nil then return not (kind == "number" or kind == "boolean" or kind == "string" or kind:match("^[CUV]") and #kind < 8) end
	if kind == got or kind == "any" then return true end
	if kind:sub(1, 4) == "Enum" then return got == "EnumItem" and "Enum" .. value.EnumType == kind end
	if got == "Instance" then return CLASSES[kind] == nil or isA(data[value].class, kind) end
	if kind == "ContentId" or kind == "string" then return got == "string" or got == "number" end
	return kind == "Content" or kind == "BrickColor"
end
local setParent
INST.__index = function(self, key)
	local d = data[self]
	local v = d.props[key]
	if v ~= nil then return v end
	if key == "Parent" then return d.parent elseif key == "ClassName" then return d.class elseif key == "Name" then return d.class end
	-- Só vale o método que a classe tem no Roblox: Folder:GetPivot() quebra lá e tem de quebrar aqui.
	if methods[key] and propType(d.class, key) == "method" then return methods[key] end
	if readers[key] then local r = readers[key](self, d) if r ~= nil then return r end end
	local kind = propType(d.class, key)
	if kind == "signal" then return getSig(self, key) end
	if kind and kind ~= "method" then return defaultOf(d.class, key, kind) end
	local child = methods.FindFirstChild(self, key)
	if child then return child end
	error((kind == "method" and not methods[key] and "método sem simulação: " or "") .. tostring(key) .. " is not a valid member of " .. d.class .. ' "' .. methods.GetFullName(self) .. '"', 2)
end
INST.__newindex = function(self, key, value)
	local d = data[self]
	if key == "Parent" then return setParent(self, value) end
	if d.destroyed and false then return end
	local kind = key == "Name" and "string" or propType(d.class, key)
	if not kind or kind == "method" then error(tostring(key) .. " is not a valid member of " .. d.class, 2) end
	if kind == "signal" then
		error("não dá para atribuir " .. key, 2)
	end
	if kind ~= "callback" and not fits(kind, value) then
		error("propriedade " .. d.class .. "." .. key .. " espera " .. kind .. ", recebeu " .. typeof(value), 2)
	end
	if key == "Position" and isA(d.class, "BasePart") then
		key, value = "CFrame", cf(value.X, value.Y, value.Z, table.unpack(self.CFrame, 4, 12))
	elseif key == "Orientation" and isA(d.class, "BasePart") then
		local p = self.CFrame
		key, value = "CFrame", CFrame.new(p.X, p.Y, p.Z) * CFrame.fromOrientation(math.rad(value.X), math.rad(value.Y), math.rad(value.Z))
	end
	if d.props[key] == value and value ~= nil then return end
	if key == "CFrame" and isA(d.class, "BasePart") and d.props.CFrame then Sim.moved(self, value) end
	d.props[key] = value
	-- Objetos de valor (NumberValue…): Changed dispara com o valor novo.
	if key == "Value" and d.sig.Changed then fire(d.sig.Changed, value) end
	if next(d.sig) then changed(self, key); if key == "CFrame" then changed(self, "Position") end end
end
INST.__tostring = function(self) return self.Name end
readers.Position = function(self, d) if isA(d.class, "BasePart") then return self.CFrame.Position end end
readers.Orientation = function(self, d) if isA(d.class, "BasePart") then local a, b, c = self.CFrame:ToOrientation() return v3(math.deg(a), math.deg(b), math.deg(c)) end end
readers.AbsoluteSize = function(self) local s = Sim.layout(self) return v2(s.w, s.h) end
readers.AbsolutePosition = function(self) local s = Sim.layout(self) return v2(s.x, s.y - (Sim.inset(self) and 58 or 0)) end
readers.AbsoluteContentSize = function(self) return Sim.contentSize(self) end
readers.TextBounds = function(self) return v2(#self.Text * self.TextSize * 0.5, self.TextSize) end
readers.TextFits = function() return true end -- fonte aproximada: o corte de texto só se vê no Studio
readers.FloorMaterial = function(self)
	local root = self.Parent and self.Parent:FindFirstChild("HumanoidRootPart")
	local hit = root and workspace:Raycast(root.Position, v3(0, -6, 0))
	return hit and Enum.Material.Plastic or Enum.Material.Air
end
readers.ViewportSize = function() return Sim.viewport end
readers.WorldPosition = function(self, d) if d.class == "Attachment" and d.parent then return d.parent.CFrame * d.props.Position end end
readers.MoveDirection = function() return v3() end

function setParent(self, parent)
	local d = data[self]
	if d.parent == parent then return end
	if d.destroyed and parent then error("The Parent property of " .. self.Name .. " is locked", 3) end
	local old = d.parent
	if old then
		local list = data[old].children
		local at = table.find(list, self)
		if at then table.remove(list, at) end
		if data[old].sig.ChildRemoved then fire(data[old].sig.ChildRemoved, self) end
		local up = old
		while up do local s = data[up].sig.DescendantRemoving if s then fire(s, self) end up = data[up].parent end
	end
	d.parent = parent
	if parent then
		table.insert(data[parent].children, self)
		if data[parent].sig.ChildAdded then fire(data[parent].sig.ChildAdded, self) end
		local up = parent
		while up do
			local s = data[up].sig.DescendantAdded
			if s and #s.list > 0 then fire(s, self) for _, x in ipairs(methods.GetDescendants(self)) do fire(s, x) end end
			up = data[up].parent
		end
	end
	if d.sig.AncestryChanged then fire(d.sig.AncestryChanged, self, parent) end
	changed(self, "Parent")
end
local function create(class, name)
	assert(CLASSES[class], "classe desconhecida: " .. tostring(class))
	local self = setmetatable({}, INST)
	data[self] = { class = class, props = { Name = name or class }, children = {}, attrs = {}, sig = {} }
	if isA(class, "BasePart") then data[self].props.CFrame = cf(0, 0, 0) end
	return self
end
Instance = { new = function(class, parent)
	local self = create(class)
	if parent then self.Parent = parent end
	return self
end }
Sim.data, Sim.create, Sim.isA = data, create, isA

function methods.GetServerTimeNow(self) assert(data[self].class == "Workspace") return 1798000000 + Sim.now end
function methods.GetChildren(self) return table.clone(data[self].children) end
function methods.GetDescendants(self)
	local out = {}
	local function walk(x) for _, c in ipairs(data[x].children) do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function methods.IsA(self, class) assert(CLASSES[class], "classe desconhecida em IsA: " .. tostring(class)) return isA(data[self].class, class) end
function methods.FindFirstChild(self, name, recursive)
	for _, c in ipairs(data[self].children) do if data[c].props.Name == name then return c end end
	if recursive then for _, c in ipairs(methods.GetDescendants(self)) do if data[c].props.Name == name then return c end end end
	return nil
end
function methods.FindFirstChildOfClass(self, class) for _, c in ipairs(data[self].children) do if data[c].class == class then return c end end return nil end
function methods.FindFirstChildWhichIsA(self, class, recursive)
	for _, c in ipairs(recursive and methods.GetDescendants(self) or data[self].children) do if isA(data[c].class, class) then return c end end
	return nil
end
function methods.FindFirstAncestorOfClass(self, class) local p = data[self].parent while p do if data[p].class == class then return p end p = data[p].parent end return nil end
function methods.FindFirstAncestorWhichIsA(self, class) local p = data[self].parent while p do if isA(data[p].class, class) then return p end p = data[p].parent end return nil end
function methods.FindFirstAncestor(self, name) local p = data[self].parent while p do if p.Name == name then return p end p = data[p].parent end return nil end
function methods.IsDescendantOf(self, other) local p = data[self].parent while p do if p == other then return true end p = data[p].parent end return false end
function methods.IsAncestorOf(self, other) return methods.IsDescendantOf(other, self) end
function methods.WaitForChild(self, name, timeout)
	local start = Sim.now
	while true do
		local c = methods.FindFirstChild(self, name)
		if c then return c end
		if timeout and Sim.now - start >= timeout then return nil end
		if not timeout and Sim.now - start > 5 and Sim.now - start < 5.04 then warn("Infinite yield possible on '" .. methods.GetFullName(self) .. ":WaitForChild(\"" .. name .. "\")'") end
		task.wait()
	end
end
function methods.GetFullName(self) local t, p = {}, self while p and p ~= game do table.insert(t, 1, data[p].props.Name) p = data[p].parent end return table.concat(t, ".") end
function methods.GetAttribute(self, key) return data[self].attrs[key] end
function methods.GetAttributes(self) return table.clone(data[self].attrs) end
function methods.SetAttribute(self, key, value)
	local kind = typeof(value)
	assert(kind ~= "Instance" and kind ~= "table" and kind ~= "function", "atributo com tipo inválido: " .. kind)
	local d = data[self]
	if d.attrs[key] == value then return end
	d.attrs[key] = value
	if d.sig["@" .. key] then fire(d.sig["@" .. key]) end
	if d.sig.AttributeChanged then fire(d.sig.AttributeChanged, key) end
end
function methods.GetAttributeChangedSignal(self, key) return getSig(self, "@" .. key) end
function methods.GetPropertyChangedSignal(self, key)
	assert(propType(data[self].class, key), key .. " não é propriedade de " .. data[self].class)
	return getSig(self, "$" .. key)
end
function methods.Destroy(self)
	local d = data[self]
	if d.destroyed then return end
	if d.sig.Destroying then fire(d.sig.Destroying) end
	setParent(self, nil)
	d.destroyed = true
	for _, c in ipairs(table.clone(d.children)) do methods.Destroy(c) end
	for _, s in pairs(d.sig) do for _, c in ipairs(s.list) do c.Connected = false end end
end
function methods.ClearAllChildren(self) for _, c in ipairs(table.clone(data[self].children)) do methods.Destroy(c) end end
function methods.Clone(self)
	local d, map = data[self], {}
	local function copy(x)
		if data[x].props.Archivable == false then return nil end -- como no Roblox: não se clona
		local n = create(data[x].class)
		data[n].props = table.clone(data[x].props)
		data[n].attrs = table.clone(data[x].attrs)
		map[x] = n
		for _, c in ipairs(data[x].children) do local child = copy(c) if child then setParent(child, n) end end
		return n
	end
	local root = copy(self)
	for _, n in pairs(map) do for k, v in pairs(data[n].props) do if type(v) == "table" and map[v] then data[n].props[k] = map[v] end end end
	return root
end
function methods.GetPivot(self)
	if isA(data[self].class, "BasePart") then return self.CFrame end
	local primary = data[self].props.PrimaryPart or methods.FindFirstChildWhichIsA(self, "BasePart", true)
	return primary and primary.CFrame or cf(0, 0, 0)
end
function methods.PivotTo(self, target)
	local offset = target * methods.GetPivot(self):Inverse()
	local list = methods.GetDescendants(self)
	table.insert(list, self)
	Sim.moving = true
	for _, p in ipairs(list) do if isA(data[p].class, "BasePart") then p.CFrame = offset * p.CFrame end end
	-- A peça do pivô recebe o alvo exato: sem isso o arredondamento dobra a cada teleporte.
	local primary = data[self].props.PrimaryPart
	if primary then primary.CFrame = target end
	Sim.moving = false
end
-- Peça soldada não ancorada acompanha quem a carrega (só Weld/WeldConstraint).
function Sim.moved(part, target)
	if Sim.moving then return end
	local links = Sim.links and Sim.links[part]
	if not links then return end
	Sim.moving = true
	local delta = target * part.CFrame:Inverse()
	local seen = { [part] = true }
	local queue = { part }
	while #queue > 0 do
		local at = table.remove(queue)
		for _, other in ipairs(Sim.links[at] or {}) do
			if not seen[other] and not other.Anchored then
				seen[other] = true
				other.CFrame = delta * other.CFrame
				table.insert(queue, other)
			end
		end
	end
	Sim.moving = false
end
function Sim.weld()
	Sim.links = {}
	local function link(a, b) Sim.links[a] = Sim.links[a] or {} table.insert(Sim.links[a], b) end
	for _, w in ipairs(workspace:GetDescendants()) do
		local class = data[w].class
		if class == "Weld" or class == "WeldConstraint" or class == "Motor6D" then
			local a, b = data[w].props.Part0, data[w].props.Part1
			if a and b then
				if class ~= "WeldConstraint" then
					local frame = a.CFrame * w.C0 * w.C1:Inverse()
					if not b.Anchored then Sim.moving = true b.CFrame = frame Sim.moving = false end
				end
				link(a, b)
				link(b, a)
			end
		end
	end
end
methods.Play = function(self) if data[self].tween then return Sim.playTween(self) end end
methods.Stop = function() end
methods.Emit = function(self, count) num(count or 16) data[self].emitted = Sim.now end
methods.Cancel = function(self) local t = data[self].tween if t and t.playing then t.playing = false fire(getSig(self, "Completed"), Enum.PlaybackState.Cancelled) end end
methods.FireServer = function(self, ...)
	local args = table.pack(...)
	task.defer(function() fire(getSig(self, "OnServerEvent"), LocalPlayer, table.unpack(args, 1, args.n)) end)
end
methods.FireClient = function(self, player, ...)
	assert(typeof(player) == "Instance", "FireClient precisa de Player")
	if player ~= LocalPlayer then
		local hear = data[player].hear
		if hear then hear(self, ...) end
		return
	end
	local sig, args = getSig(self, "OnClientEvent"), table.pack(...)
	if #sig.list == 0 then sig.queue = sig.queue or {} table.insert(sig.queue, args) return end
	task.defer(function() fire(sig, table.unpack(args, 1, args.n)) end)
end
methods.FireAllClients = function(self, ...) methods.FireClient(self, LocalPlayer, ...) end
methods.Fire = function(self, ...) fire(getSig(self, "Event"), ...) end
methods.ChangeState = function(self, state) data[self].state = state end
-- Toque na tela: prompt sem tempo de espera dispara na hora, no servidor e no cliente.
methods.InputHoldBegin = function(self)
	if (self.HoldDuration or 0) > 0 then return end
	Sim.fire(self.Triggered, LocalPlayer)
	Sim.fire(game:GetService("ProximityPromptService").PromptTriggered, self, LocalPlayer)
end
methods.InputHoldEnd = function(self) end

-- Terreno: guarda topo, base e material de cada coluna de 4 studs (o jogo só
-- escreve relevos em forma de mapa de alturas, sem cavernas).
Sim.ground = {}
local function groundKey(x, z) return math.floor(x / 4) * 100003 + math.floor(z / 4) end
function methods.WriteVoxels(self, region, resolution, materials, occupancy)
	assert(data[self].class == "Terrain" and resolution == 4, "WriteVoxels: resolução precisa ser 4")
	local low, size = region.Min, region.Size / 4
	assert(low.X % 4 == 0 and low.Y % 4 == 0 and low.Z % 4 == 0, "WriteVoxels: região fora da grade de 4 studs")
	assert(#materials == size.X and #materials[1] == size.Y and #materials[1][1] == size.Z and #occupancy == size.X, "WriteVoxels: tamanho das tabelas não bate com a região")
	assert(size.X * size.Y * size.Z <= 4194304, "WriteVoxels: região grande demais")
	for x = 1, size.X do
		for z = 1, size.Z do
			local top, bottom, material
			for y = 1, size.Y do
				local filled = occupancy[x][y][z]
				if filled > 0 then
					local floor = low.Y + (y - 1) * 4
					bottom = bottom or floor + 4 - filled * 4
					top, material = floor + filled * 4, materials[x][y][z]
				end
			end
			if top then Sim.ground[groundKey(low.X + x * 4 - 4, low.Z + z * 4 - 4)] = { low.X + x * 4 - 2, low.Z + z * 4 - 2, top, bottom, material.Name } end
		end
	end
end
Sim.groundColors = {}
function methods.SetMaterialColor(self, material, color) Sim.groundColors[material.Name] = color end
function Sim.groundAt(x, z) local c = Sim.ground[groundKey(x, z)] return c and c[3], c and c[4], c end
local function rayGround(origin, direction, limit)
	local length = direction.Magnitude
	if length < 0.01 then return nil end
	local steps = math.ceil(math.min(length, 600) / 1.5)
	for i = 0, steps do
		local t = math.min(i * 1.5 / length, 1)
		if t > limit then return nil end
		local x, y, z = origin.X + direction.X * t, origin.Y + direction.Y * t, origin.Z + direction.Z * t
		if y < 130 then
			local top, bottom, c = Sim.groundAt(x, z)
			if top and y <= top and y >= bottom then return t, c[5] end
		end
	end
	return nil
end
-- Raio contra caixas orientadas (cilindros e esferas usam a caixa).
local function filterOf(params)
	local list = params and params.FilterDescendantsInstances or {}
	local include = params and params.FilterType == Enum.RaycastFilterType.Include
	return function(part)
		for _, x in ipairs(list) do if part == x or part:IsDescendantOf(x) then return include end end
		return not include
	end
end
function methods.Raycast(self, origin, direction, params)
	local pass = filterOf(params)
	local best, bestT, bestN
	for _, part in ipairs(Sim.parts()) do
		local d = data[part].props
		if d.CanQuery ~= false then
			local c, s = d.CFrame, d.Size or v3(4, 1.2, 2)
			local dx, dy, dz = origin.X - c[1], origin.Y - c[2], origin.Z - c[3]
			local lo, hi, normal, ok = 0, 1, nil, true
			local half = { s.X / 2, s.Y / 2, s.Z / 2 }
			for a = 0, 2 do
				local ax, ay, az = c[4 + a], c[7 + a], c[10 + a]
				local o, v = dx * ax + dy * ay + dz * az, direction.X * ax + direction.Y * ay + direction.Z * az
				if math.abs(v) < 1e-9 then
					if math.abs(o) > half[a + 1] then ok = false break end
				else
					local t1, t2 = (-half[a + 1] - o) / v, (half[a + 1] - o) / v
					local sign = -1
					if t1 > t2 then t1, t2, sign = t2, t1, 1 end
					if t1 > lo then lo = t1 normal = v3(ax * sign, ay * sign, az * sign) end
					if t2 < hi then hi = t2 end
					if lo > hi then ok = false break end
				end
			end
			if ok and normal and (not bestT or lo < bestT) and pass(part) then best, bestT, bestN = part, lo, normal end
		end
	end
	if pass(workspace.Terrain) then
		local t, material = rayGround(origin, direction, bestT or 1)
		if t then
			return setmetatable({ Instance = workspace.Terrain, Position = origin + direction * t, Normal = v3(0, 1, 0), Distance = t * direction.Magnitude, Material = Enum.Material[material] }, RR)
		end
	end
	if not best then return nil end
	return setmetatable({ Instance = best, Position = origin + direction * bestT, Normal = bestN, Distance = bestT * direction.Magnitude, Material = best.Material }, RR)
end
-- Mundo parado: guarda as peças numa grade e lembra o resultado de cada raio. Só os
-- personagens são conferidos sempre. Chamar antes de entrar qualquer jogador.
function Sim.freezeWorld()
	local CELL, grid, memo = 24, {}, {}
	local slow = methods.Raycast
	for _, part in ipairs(Sim.parts()) do
		local d = data[part].props
		if d.CanQuery ~= false then
			local c, s = d.CFrame, d.Size or v3(4, 1.2, 2)
			local rx = (math.abs(c[4]) * s.X + math.abs(c[5]) * s.Y + math.abs(c[6]) * s.Z) / 2
			local rz = (math.abs(c[10]) * s.X + math.abs(c[11]) * s.Y + math.abs(c[12]) * s.Z) / 2
			for x = (c[1] - rx) // CELL, (c[1] + rx) // CELL do
				for z = (c[3] - rz) // CELL, (c[3] + rz) // CELL do
					local key = x * 100003 + z
					grid[key] = grid[key] or {}
					table.insert(grid[key], part)
				end
			end
		end
	end
	local pool
	Sim.parts = function() return pool end
	methods.Raycast = function(self, origin, direction, params)
		local key = string.format("%.3f,%.3f,%.3f,%.3f,%.3f,%.3f", origin.X, origin.Y, origin.Z, direction.X, direction.Y, direction.Z)
		local hit = memo[key]
		if hit == nil then
			local seen = {}
			pool = {}
			local x1, x2, z1, z2 = origin.X, origin.X + direction.X, origin.Z, origin.Z + direction.Z
			for x = math.min(x1, x2) // CELL, math.max(x1, x2) // CELL do
				for z = math.min(z1, z2) // CELL, math.max(z1, z2) // CELL do
					for _, part in ipairs(grid[x * 100003 + z] or {}) do
						if not seen[part] then seen[part] = true table.insert(pool, part) end
					end
				end
			end
			hit = slow(self, origin, direction, params) or false
			memo[key] = hit
		end
		-- Corpos entre a cabeça e o ponto.
		pool = {}
		local own = params.FilterDescendantsInstances
		local skip = {}
		for _, x in ipairs(own) do skip[x] = true end
		for _, p in ipairs(Sim.crowd) do
			local body = data[p].props.Character
			local root = body and data[body].props.PrimaryPart
			if root and not skip[body] then
				local c = data[root].props.CFrame
				if math.abs(c[1] - origin.X) < 20 and math.abs(c[3] - origin.Z) < 20 then
					for _, part in ipairs(data[body].children) do if data[part].props.Size then table.insert(pool, part) end end
				end
			end
		end
		if #pool > 0 then
			local terrain = workspace.Terrain
			table.insert(own, terrain)
			local bodyHit = slow(self, origin, direction, params)
			table.remove(own)
			if bodyHit and (not hit or bodyHit.Distance < hit.Distance) then return bodyHit end
		end
		return hit or nil
	end
end
function Sim.parts()
	if Sim.partFrame ~= Sim.frame then
		Sim.partFrame = Sim.frame
		Sim.partCache = {}
		for _, x in ipairs(workspace:GetDescendants()) do if isA(data[x].class, "BasePart") then table.insert(Sim.partCache, x) end end
	end
	return Sim.partCache
end
function methods.BulkMoveTo(self, parts, frames) assert(#parts == #frames) for i, p in ipairs(parts) do p.CFrame = frames[i] end end
function methods.ViewportPointToRay(self, x, y)
	local size, c = Sim.viewport, self.CFrame
	local h = math.tan(math.rad(self.FieldOfView) / 2)
	local dir = c:VectorToWorldSpace(v3((x / size.X * 2 - 1) * h * size.X / size.Y, (1 - y / size.Y * 2) * h, -1).Unit)
	return setmetatable({ Origin = c.Position, Direction = dir }, RAY)
end
-- Igual ao anterior, mas descontando a barra superior (coordenadas de toque e de GUI).
function methods.ScreenPointToRay(self, x, y) return methods.ViewportPointToRay(self, x, y + 58) end
function methods.WorldToViewportPoint(self, point)
	local p, size = self.CFrame:PointToObjectSpace(point), Sim.viewport
	local h = math.tan(math.rad(self.FieldOfView) / 2)
	local depth = -p.Z
	local x, y = (p.X / (depth * h * size.X / size.Y) + 1) / 2 * size.X, (1 - p.Y / (depth * h)) / 2 * size.Y
	return v3(x, y, depth), depth > 0 and x >= 0 and x <= size.X and y >= 0 and y <= size.Y
end
-- Como AbsolutePosition: conta a partir de baixo da barra do topo.
function methods.WorldToScreenPoint(self, point)
	local at, inside = methods.WorldToViewportPoint(self, point)
	return v3(at.X, at.Y - 58, at.Z), inside
end

-- ---------- Interface: tamanho e posição ----------
Sim.viewport = v2(1280, 720)
function Sim.inset(self)
	local g = isA(data[self].class, "LayerCollector") and self or methods.FindFirstAncestorWhichIsA(self, "LayerCollector")
	return g and data[g].class == "ScreenGui" and not g.IgnoreGuiInset
end
local function pad(self)
	local p = methods.FindFirstChildOfClass(self, "UIPadding")
	return p
end
-- Aproximação sem layouts (o desenho final é feito em quadro.html).
function Sim.layout(self, guard)
	if isA(data[self].class, "LayerCollector") then
		if data[self].class ~= "ScreenGui" then return { x = 0, y = 0, w = 200, h = 60 } end
		local inset = Sim.inset(self) and 58 or 0
		return { x = 0, y = inset, w = Sim.viewport.X, h = Sim.viewport.Y - inset }
	end
	local parent = data[self].parent
	if not parent or not isA(data[parent].class, "GuiBase2d") then return { x = 0, y = 0, w = 0, h = 0 } end
	local p = Sim.layout(parent)
	local pad = methods.FindFirstChildOfClass(parent, "UIPadding")
	if pad then
		local left, right, top, bottom = pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom
		local l, r = left and left.Offset or 0, right and right.Offset or 0
		local u, d = top and top.Offset or 0, bottom and bottom.Offset or 0
		p = { x = p.x + l, y = p.y + u, w = p.w - l - r, h = p.h - u - d }
	end
	local s, at, anchor = self.Size, self.Position, self.AnchorPoint
	local w, h = p.w * s.X.Scale + s.X.Offset, p.h * s.Y.Scale + s.Y.Offset
	local limit = methods.FindFirstChildOfClass(self, "UISizeConstraint")
	if limit then
		local max = data[limit].props.MaxSize
		if max then w, h = math.min(w, max.X), math.min(h, max.Y) end
		w, h = math.max(w, limit.MinSize.X), math.max(h, limit.MinSize.Y)
	end
	return { x = p.x + p.w * at.X.Scale + at.X.Offset - w * anchor.X, y = p.y + p.h * at.Y.Scale + at.Y.Offset - h * anchor.Y, w = w, h = h }
end
function Sim.contentSize(self)
	local parent = data[self].parent
	if not parent then return v2() end
	local w, h, count = 0, 0, 0
	local area = Sim.layout(parent)
	if data[self].class == "UIGridLayout" then
		for _, c in ipairs(data[parent].children) do if isA(data[c].class, "GuiObject") and c.Visible then count += 1 end end
		local cw, ch = area.w * self.CellSize.X.Scale + self.CellSize.X.Offset, self.CellSize.Y.Offset
		local px = self.CellPadding.X.Offset
		local columns = math.max(1, math.floor((area.w + px) / math.max(cw + px, 1)))
		local rows = math.ceil(count / columns)
		return v2(columns * (cw + px) - px, rows * (ch + self.CellPadding.Y.Offset) - self.CellPadding.Y.Offset)
	end
	local vertical = self.FillDirection == Enum.FillDirection.Vertical
	for _, c in ipairs(data[parent].children) do
		if isA(data[c].class, "GuiObject") and c.Visible then
			local s = Sim.layout(c)
			count += 1
			if vertical then h += s.h w = math.max(w, s.w) else w += s.w h = math.max(h, s.h) end
		end
	end
	local gap = self.Padding.Offset * math.max(0, count - 1)
	return vertical and v2(w, h + gap) or v2(w + gap, h)
end

-- ---------- Tweens ----------
local ease = {
	Linear = function(t) return t end, Quad = function(t) return t * t end, Cubic = function(t) return t ^ 3 end,
	Quart = function(t) return t ^ 4 end, Quint = function(t) return t ^ 5 end,
	Sine = function(t) return 1 - math.cos(t * math.pi / 2) end,
	Exponential = function(t) return t <= 0 and 0 or 2 ^ (10 * (t - 1)) end,
	Circular = function(t) return 1 - math.sqrt(math.max(0, 1 - t * t)) end,
	Back = function(t) return t * t * (2.70158 * t - 1.70158) end,
	Elastic = function(t) if t <= 0 or t >= 1 then return math.clamp(t, 0, 1) end return -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3) end,
	Bounce = function(t)
		t = 1 - t
		local r
		if t < 1 / 2.75 then r = 7.5625 * t * t elseif t < 2 / 2.75 then t -= 1.5 / 2.75 r = 7.5625 * t * t + 0.75
		elseif t < 2.5 / 2.75 then t -= 2.25 / 2.75 r = 7.5625 * t * t + 0.9375 else t -= 2.625 / 2.75 r = 7.5625 * t * t + 0.984375 end
		return 1 - r
	end,
}
local function easing(t, style, dir)
	local f = ease[style.Name] or error("estilo sem simulação: " .. style.Name)
	if dir.Name == "In" then return f(t) elseif dir.Name == "Out" then return 1 - f(1 - t) end
	return t < 0.5 and f(t * 2) / 2 or 1 - f(2 - t * 2) / 2
end
local function lerp(a, b, t)
	if type(a) == "number" then return a + (b - a) * t end
	if type(a) == "boolean" then return b end
	if getmetatable(a) == UD then return UDim.new(a.Scale + (b.Scale - a.Scale) * t, a.Offset + (b.Offset - a.Offset) * t) end
	return a:Lerp(b, t)
end
local tweens = {}
function Sim.playTween(self)
	local t = data[self].tween
	t.playing, t.start, t.from = true, Sim.now, {}
	for key in pairs(t.goal) do t.from[key] = t.object[key] end
	for _, other in ipairs(tweens) do -- tween novo na mesma propriedade cancela o antigo
		if other ~= t and other.playing and other.object == t.object then
			for key in pairs(t.goal) do if other.goal[key] ~= nil then other.playing = false fire(getSig(other.self, "Completed"), Enum.PlaybackState.Cancelled) break end end
		end
	end
	if not table.find(tweens, t) then table.insert(tweens, t) end
end
local function stepTweens()
	for i = #tweens, 1, -1 do
		local t = tweens[i]
		if t.playing and data[t.object].destroyed then t.playing = false end
		if t.playing then
			local info = t.info
			local elapsed = Sim.now - t.start - info.DelayTime
			if elapsed >= 0 then
				local span = math.max(info.Time, 1e-4)
				local cycle = info.Reverses and span * 2 or span
				local total = info.RepeatCount < 0 and math.huge or cycle * (info.RepeatCount + 1)
				local done = elapsed >= total
				local at = done and cycle or elapsed % cycle
				local k = at / span
				if k > 1 then k = 2 - k end
				if done and info.Reverses then k = 0 end
				local e = easing(math.clamp(k, 0, 1), info.EasingStyle, info.EasingDirection)
				for key, goal in pairs(t.goal) do t.object[key] = (k >= 1) and goal or lerp(t.from[key], goal, e) end
				if done then t.playing = false fire(getSig(t.self, "Completed"), Enum.PlaybackState.Completed) end
			end
		end
		if not t.playing then local at = table.find(tweens, t) if at then table.remove(tweens, at) end end
	end
end

-- ---------- Serviços ----------
game = create("DataModel", "game")
local services = {}
local function service(name)
	if services[name] then return services[name] end
	local s = create(name, name)
	services[name] = s
	data[s].parent = game
	table.insert(data[game].children, s)
	return s
end
local own = {} -- métodos específicos por classe
methods.GetService = function(_, name) return service(name) end
methods.IsLoaded = function() return Sim.now >= (Sim.loadTime or 1) end
workspace = service("Workspace")
do
	local terrain = Instance.new("Terrain")
	terrain.Name = "Terrain"
	terrain.Parent = workspace
	data[workspace].props.Terrain = terrain
end
data[game].props.JobId, data[game].props.PlaceId, data[game].props.GameId, data[game].props.CreatorId, data[game].props.PrivateServerId = "sim", 0, 0, 1, ""
data[game].props.CreatorType = Enum.CreatorType.User
methods.BindToClose = function(_, f) Sim.close = f end
readers.CurrentCamera = function(self, d) end
local run = service("RunService")
methods.IsStudio = function() return true end
methods.IsClient = function() return true end
methods.IsServer = function() return true end
methods.IsRunning = function() return true end
local bound = {}
methods.BindToRenderStep = function(_, name, priority, f) table.insert(bound, { name = name, priority = priority, f = f }) table.sort(bound, function(a, b) return a.priority < b.priority end) end
methods.UnbindFromRenderStep = function(_, name) for i = #bound, 1, -1 do if bound[i].name == name then table.remove(bound, i) return end end error("RenderStep " .. name .. " não registrado") end
methods.Create = function(_, object, info, goal)
	assert(typeof(info) == "TweenInfo", "TweenInfo esperado")
	for key, value in pairs(goal) do
		local kind = propType(data[object].class, key)
		if not kind then error("TweenService:Create no property named '" .. tostring(key) .. "' for object '" .. object.Name .. "'", 2) end
		if typeof(object[key]) ~= typeof(value) then error("tween de " .. key .. " com tipo " .. typeof(value), 2) end
	end
	local self = create("Tween")
	data[self].tween = { self = self, object = object, info = info, goal = goal }
	data[self].props.PlaybackState = Enum.PlaybackState.Begin
	return self
end
methods.AddItem = function(_, object, seconds) assert(typeof(object) == "Instance") task.delay(seconds or 10, function() object:Destroy() end) end
methods.RemoveDefaultLoadingScreen = function() end
methods.PreloadAsync = function(_, list, callback) for _, item in ipairs(list) do if callback then callback(item, Enum.AssetFetchStatus.Success) end end end
-- Loja do Roblox de mentira: conhece os IDs do próprio projeto. Sim.shop troca as respostas.
local function shopItem(id, infoType)
	if Sim.shop then return Sim.shop(id, infoType.Name) end
	local catalog = require(service("ReplicatedStorage").Shared.Monetization)
	for index, item in ipairs(infoType.Name == "GamePass" and catalog.GamePasses or infoType.Name == "Product" and catalog.Products or {}) do
		if item.Id == id then return { Name = item.Name, PriceInRobux = index * 10 } end
	end
	return nil
end
methods.GetProductInfoAsync = function(_, id, infoType) return shopItem(id, infoType) or error("HTTP 400 (simulado): ID " .. id .. " desconhecido") end
methods.UserOwnsGamePassAsync = function(_, _, id) return Sim.ownedPasses ~= nil and Sim.ownedPasses[id] == true end
methods.PromptGamePassPurchase = function(_, _, id) Sim.prompt = { Kind = "GamePass", Id = id } end
methods.PromptProductPurchase = function(_, _, id) Sim.prompt = { Kind = "Product", Id = id } end
methods.InvokeServer = function(self, ...) return data[self].props.OnServerInvoke(LocalPlayer, ...) end
methods.SetCoreGuiEnabled = function(_, kind, on) assert(typeof(kind) == "EnumItem") Sim.core = Sim.core or {} Sim.core[kind.Name] = on end
methods.GetCoreGuiEnabled = function(_, kind) return not Sim.core or Sim.core[kind.Name] ~= false end
methods.SetCore = function() end
methods.GetGuiInset = function() return v2(0, 58), v2(0, 0) end
methods.IsTenFootInterface = function() return false end
methods.GetLastInputType = function() return Sim.inputType or Enum.UserInputType.MouseMovement end
methods.GetFocusedTextBox = function() return nil end
methods.GetMouseLocation = function() return Sim.mouse or v2(640, 360) end
methods.IsKeyDown = function() return false end
methods.GetGuiObjectsAtPosition = function() return {} end
methods.LogOnboardingFunnelStepEvent = function() end
-- Medição: guarda o que iria para o painel e confere os limites da documentação.
Sim.analytics = {}
local function measured(kind, name, value, fields)
	assert(type(name) == "string" and #name > 0 and #name <= 50, "nome de evento inválido: " .. tostring(name))
	assert(type(value) == "number", "valor de evento inválido em " .. name)
	local count = 0
	for key, text in pairs(fields or {}) do
		count += 1
		assert(ENUMS.AnalyticsCustomFieldKeys and table.find(ENUMS.AnalyticsCustomFieldKeys, key) or string.match(key, "^CustomField0[1-3]$"), "campo inválido: " .. tostring(key))
		assert(type(text) == "string", "campo sem texto em " .. name)
	end
	assert(count <= 3, "campos demais em " .. name)
	table.insert(Sim.analytics, { Kind = kind, Name = name, Value = value, Fields = fields })
end
methods.LogCustomEvent = function(_, player, name, value, fields) assert(player, "sem jogador") measured("custom", name, value or 1, fields) end
methods.LogFunnelStepEvent = function(_, player, funnel, session, step, stepName, fields)
	assert(player and type(session) == "string" and step >= 1 and step <= 100, "passo de funil inválido")
	measured("funnel", funnel, step, fields)
	Sim.analytics[#Sim.analytics].Step, Sim.analytics[#Sim.analytics].Session = stepName, session
end
local guid = 0
methods.GenerateGUID = function() guid += 1 return string.format("sim-%08d", guid) end
methods.LogEconomyEvent = function() end
methods.PromptPurchase = function() end
methods.GetNameFromUserIdAsync = function(_, id) return Sim.names[id] or "Minerador" end
Sim.names = {}
methods.GetUserInfosByUserIdsAsync = function(_, ids)
	assert(#ids <= 200, "GetUserInfosByUserIdsAsync aceita até 200 ids")
	local out = {}
	for _, id in ipairs(ids) do table.insert(out, { Id = id, Username = Sim.names[id] or "Minerador", DisplayName = Sim.names[id] or "Minerador", HasVerifiedBadge = false }) end
	return out
end
-- JSON: o que o jogo usa (texto, número, booleano, lista e objeto).
local function encode(v)
	local kind = type(v)
	if kind == "string" then return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"' end
	if kind == "number" then return v == math.floor(v) and math.abs(v) < 1e15 and string.format("%d", v) or string.format("%.17g", v) end
	if kind == "boolean" then return tostring(v) end
	assert(kind == "table", "JSONEncode: tipo " .. kind)
	local out = {}
	if #v > 0 or next(v) == nil then
		for i, x in ipairs(v) do out[i] = encode(x) end
		return "[" .. table.concat(out, ",") .. "]"
	end
	for k, x in pairs(v) do table.insert(out, encode(tostring(k)) .. ":" .. encode(x)) end
	return "{" .. table.concat(out, ",") .. "}"
end
local function decodeJson(s)
	local at = 1
	local value
	local function skip() at = s:find("[^ \t\r\n]", at) or #s + 1 end
	local function text()
		local out = {}
		at += 1
		while true do
			local stop = s:find('["\\]', at)
			assert(stop, "JSON inválido")
			table.insert(out, s:sub(at, stop - 1))
			if s:sub(stop, stop) == '"' then at = stop + 1 return table.concat(out) end
			local c = s:sub(stop + 1, stop + 1)
			if c == "u" then
				table.insert(out, utf8.char(tonumber(s:sub(stop + 2, stop + 5), 16)))
				at = stop + 6
			else
				table.insert(out, ({ n = "\n", t = "\t", r = "\r" })[c] or c)
				at = stop + 2
			end
		end
	end
	function value()
		skip()
		local c = s:sub(at, at)
		if c == '"' then return text() end
		if c == "{" or c == "[" then
			local out, close = {}, c == "{" and "}" or "]"
			at += 1
			skip()
			while s:sub(at, at) ~= close do
				local key
				if c == "{" then skip() key = text() skip() assert(s:sub(at, at) == ":", "JSON inválido") at += 1 end
				local v = value()
				if key then out[key] = v else table.insert(out, v) end
				skip()
				if s:sub(at, at) == "," then at += 1 else assert(s:sub(at, at) == close, "JSON inválido") end
			end
			at += 1
			return out
		end
		local word = s:match("^[%w%+%-%.]+", at)
		assert(word, "JSON inválido")
		at += #word
		if word == "true" then return true elseif word == "false" then return false elseif word == "null" then return nil end
		return assert(tonumber(word), "JSON inválido")
	end
	return value()
end
methods.JSONEncode = function(_, v) return encode(v) end
methods.JSONDecode = function(_, s) return decodeJson(s) end
-- DataStore: desligado por padrão (Studio sem API). Com Sim.stores = {} vira um
-- armazenamento em memória; os ordenados aceitam só inteiros, como o real.
local function copyData(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copyData(x) end
	return out
end
local STORE = { __type = "DataStore" }
STORE.__index = STORE
function STORE:GetAsync(key) return copyData(self.values[key]) end
function STORE:SetAsync(key, value)
	if self.ordered then assert(type(value) == "number" and value == math.floor(value) and value >= 0 and value < 2 ^ 63, "OrderedDataStore só guarda inteiros") end
	Sim.storeWrites = (Sim.storeWrites or 0) + 1
	self.values[key] = copyData(value)
end
function STORE:UpdateAsync(key, transform)
	local value = transform(copyData(self.values[key]))
	if value ~= nil then self.values[key] = copyData(value) end
	return copyData(value)
end
function STORE:GetSortedAsync(ascending, size)
	assert(self.ordered and size >= 1 and size <= 100, "GetSortedAsync: página de 1 a 100")
	local list = {}
	for key, value in pairs(self.values) do table.insert(list, { key = key, value = value }) end
	table.sort(list, function(a, b) if ascending then return a.value < b.value end return a.value > b.value end)
	return { GetCurrentPage = function() return table.move(list, 1, math.min(size, #list), 1, {}) end }
end
local function openStore(name, ordered)
	if not Sim.stores then error("You must publish this place to the web to access DataStore. (simulado)") end
	local key = (ordered and "ordered/" or "") .. name
	Sim.stores[key] = Sim.stores[key] or setmetatable({ values = {}, ordered = ordered }, STORE)
	return Sim.stores[key]
end
methods.GetDataStore = function(_, name) return openStore(name, false) end
methods.GetOrderedDataStore = function(_, name) return openStore(name, true) end
methods.GetRequestBudgetForRequestType = function() return 100 end
methods.Kick = function(_, why) table.insert(Sim.warnings, "KICK " .. tostring(why)) end
local players = service("Players")
Sim.crowd = {} -- jogadores extras (Sim.addPlayer)
methods.GetPlayers = function()
	local list = table.clone(Sim.crowd)
	if LocalPlayer and data[LocalPlayer].parent then table.insert(list, 1, LocalPlayer) end
	return list
end
methods.GetPlayerByUserId = function(self, id) for _, p in ipairs(methods.GetPlayers(self)) do if p.UserId == id then return p end end return nil end
methods.GetPlayerFromCharacter = function(self, c) for _, p in ipairs(methods.GetPlayers(self)) do if p.Character == c then return p end end return nil end
data[players].props.RespawnTime = 5

-- ---------- Cena vinda do Rojo ----------
local decode = {
	N = function(raw)
		local n, keys = raw:split(","), {}
		for i = 1, #n - 2, 3 do table.insert(keys, NumberSequenceKeypoint.new(tonumber(n[i]), tonumber(n[i + 1]), tonumber(n[i + 2]))) end
		return NumberSequence.new(keys)
	end,
	C = function(raw)
		local n, keys = raw:split(","), {}
		for i = 1, #n - 4, 5 do table.insert(keys, ColorSequenceKeypoint.new(tonumber(n[i]), Color3.new(tonumber(n[i + 1]), tonumber(n[i + 2]), tonumber(n[i + 3])))) end
		return ColorSequence.new(keys)
	end,
	n = tonumber, b = function(v) return v == "1" end, s = function(v) return (v:gsub("\\n", "\n"):gsub("\\t", "\t")) end,
	v = function(v) local p = v:split(",") return v3(tonumber(p[1]), tonumber(p[2]), tonumber(p[3])) end,
	w = function(v) local p = v:split(",") return v2(tonumber(p[1]), tonumber(p[2])) end,
	c = function(v) local p = v:split(",") return c3(tonumber(p[1]), tonumber(p[2]), tonumber(p[3])) end,
	f = function(v) local p = v:split(",") for i = 1, 12 do p[i] = tonumber(p[i]) end return cf(table.unpack(p)) end,
	o = function(v)
		local p = v:split(",")
		return CFrame.new(tonumber(p[1]), tonumber(p[2]), tonumber(p[3]))
			* CFrame.fromOrientation(math.rad(tonumber(p[4])), math.rad(tonumber(p[5])), math.rad(tonumber(p[6])))
	end,
	u = function(v) local p = v:split(",") return ud2(tonumber(p[1]), tonumber(p[2]), tonumber(p[3]), tonumber(p[4])) end,
	d = function(v) local p = v:split(",") return UDim.new(tonumber(p[1]), tonumber(p[2])) end,
	F = function(v) local p = v:split("|") return Font.new(p[1]) end,
	R = function(v) local p = v:split(",") return NumberRange.new(tonumber(p[1]), tonumber(p[2])) end,
}
local byId = {}
local scripts = {}
for line in SCENE:gmatch("[^\n]+") do
	local fields = line:split("\t")
	local id, parentId, class, name = fields[1], fields[2], fields[3], fields[4]
	local self
	if parentId == "0" then self = service(class) else self = create(class, name) end
	byId[id] = self
	local d = data[self]
	local position
	for i = 5, #fields do
		local key, kind, raw = fields[i]:match("^([^:]+):(.):(.*)$")
		if key == "$source" then
			d.source = raw
			table.insert(scripts, self)
		elseif key:sub(1, 1) == "@" then
			d.attrs[key:sub(2)] = decode[kind](raw)
		else
			local value
			if kind == "e" then
				local enum = propType(class, key)
				if enum and enum:sub(1, 4) == "Enum" then
					for item, number in pairs(ENUMS[enum:sub(5)]) do if number == tonumber(raw) then value = Enum[enum:sub(5)][item] end end
				end
			else
				value = decode[kind](raw)
			end
			if value ~= nil then d.props[key] = value end
		end
	end
	if parentId ~= "0" then setParent(self, byId[parentId]) end
end
SCENE = nil

-- ---------- Scripts ----------
local loaded = {}
require = function(module)
	assert(typeof(module) == "Instance" and data[module].class == "ModuleScript", "require precisa de ModuleScript")
	local entry = loaded[module]
	if not entry then
		entry = { waiting = {} }
		loaded[module] = entry
		local source = data[module].source
		local f, err = loadstring(SOURCES[source], "=" .. source)
		assert(f, err)
		setfenv(f, setmetatable({ script = module }, { __index = getfenv(0) }))
		entry.value = f()
		if Sim.catalog and module.Name == "Monetization" then entry.value = Sim.catalog(entry.value) end -- só no cenário da loja
	end
	assert(entry.value ~= nil, "módulo sem retorno: " .. module.Name)
	return entry.value
end
function Sim.runScript(self)
	local source = data[self].source
	local f, err = loadstring(SOURCES[source], "=" .. source)
	if not f then table.insert(Sim.errors, err) return end
	setfenv(f, setmetatable({ script = self }, { __index = getfenv(0) }))
	task.spawn(f)
end
local function runUnder(ancestor, class)
	for _, s in ipairs(scripts) do if data[s].class == class and s:IsDescendantOf(ancestor) then Sim.runScript(s) end end
end

-- ---------- Passo do relógio ----------
Sim.dt = 1 / 30
function Sim.step(dt)
	dt = dt or Sim.dt
	Sim.now += dt
	Sim.frame += 1
	stepTweens()
	for _, b in ipairs(table.clone(bound)) do resume(coroutine.create(b.f), dt) end
	fire(getSig(run, "RenderStepped"), dt)
	fire(getSig(run, "PreRender"), dt)
	fire(getSig(run, "PreSimulation"), dt)
	fire(getSig(run, "Stepped"), Sim.now, dt)
	local ready, rest = {}, {}
	for _, s in ipairs(sleepers) do table.insert(s.at <= Sim.now and ready or rest, s) end
	sleepers = rest
	table.sort(ready, function(a, b) return a.at < b.at end)
	for _, s in ipairs(ready) do resume(s.co, table.unpack(s.args)) end
	fire(getSig(run, "Heartbeat"), dt)
	fire(getSig(run, "PostSimulation"), dt)
end
-- Avança o relógio de evento em evento (sem quadros, animações nem Heartbeat).
function Sim.events(untilTime, stop)
	if not heap then
		heap = {}
		for _, s in ipairs(sleepers) do sleep(s) end
		sleepers = {}
	end
	while #heap > 0 and heap[1].at <= untilTime and not (stop and stop()) do
		local s = popSleeper()
		if s.at > Sim.now then Sim.now = s.at end
		resume(s.co, table.unpack(s.args))
	end
end
function Sim.run(seconds) local stop = Sim.now + seconds while Sim.now < stop do Sim.step() end end

-- ---------- Entrada do jogador ----------
local function limb(model, name, size, at, color)
	local p = create("Part", name)
	p.Size, p.CFrame, p.Color, p.CanCollide = size, at, color, false
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end
function Sim.spawnCharacter(at, owner)
	owner = owner or LocalPlayer
	-- Como no Roblox: a cada nascimento só ficam na PlayerGui as telas que estão direto nela e
	-- não pedem para recomeçar (ResetOnSpawn). Pastas, valores e sinais somem com tudo dentro.
	local screens = owner == LocalPlayer and owner:FindFirstChild("PlayerGui")
	for _, child in ipairs(screens and screens:GetChildren() or {}) do
		if not child:IsA("LayerCollector") or child.ResetOnSpawn then child:Destroy() end
	end
	local model = create("Model", owner.Name)
	local skin, shirt, trousers = c3(0.92, 0.76, 0.6), c3(0.2, 0.32, 0.46), c3(0.22, 0.23, 0.26)
	local root = limb(model, "HumanoidRootPart", v3(2, 2, 1), at, skin)
	root.Transparency = 1
	local parts = {
		limb(model, "Torso", v3(2, 2, 1), at, shirt), limb(model, "Head", v3(1.2, 1.2, 1.2), at * CFrame.new(0, 1.6, 0), skin),
		limb(model, "Left Arm", v3(1, 2, 1), at * CFrame.new(-1.5, 0, 0), skin), limb(model, "Right Arm", v3(1, 2, 1), at * CFrame.new(1.5, 0, 0), skin),
		limb(model, "Left Leg", v3(1, 2, 1), at * CFrame.new(-0.5, -2, 0), trousers), limb(model, "Right Leg", v3(1, 2, 1), at * CFrame.new(0.5, -2, 0), trousers),
	}
	for _, p in ipairs(parts) do local w = create("WeldConstraint") w.Part0 = root w.Part1 = p w.Parent = p end
	create("Humanoid").Parent = model
	model.PrimaryPart = root
	data[owner].props.Character = model
	model.Parent = workspace
	fire(getSig(owner, "CharacterAdded"), model)
	return model
end
-- Jogador extra (bot). hear(remote, ...) recebe o que o servidor manda com FireClient.
function Sim.addPlayer(name, id, hear)
	local p = create("Player", name)
	data[p].props.UserId, data[p].props.DisplayName, data[p].props.MembershipType = id, name, Enum.MembershipType.None
	data[p].hear = hear
	Sim.names[id] = name
	setParent(p, players)
	table.insert(Sim.crowd, p)
	fire(getSig(players, "PlayerAdded"), p)
	local spawnAt = workspace:FindFirstChild("SpawnLocation")
	Sim.spawnCharacter(CFrame.new((spawnAt and spawnAt.Position or v3()) + v3((#Sim.crowd % 7 - 3) * 1.1, 3.5, (#Sim.crowd % 5 - 2) * 1.4)), p)
	return p
end
function Sim.removePlayer(p)
	fire(getSig(players, "PlayerRemoving"), p)
	table.remove(Sim.crowd, table.find(Sim.crowd, p))
	if p.Character then p.Character:Destroy() end
	setParent(p, nil)
end
function Sim.fireServer(remote, from, ...) fire(getSig(remote, "OnServerEvent"), from, ...) end
-- Só o servidor, sem jogador local (cenário com muitos bots).
function Sim.startServer()
	runUnder(service("ServerScriptService"), "Script")
end
function Sim.start(options)
	options = options or {}
	local camera = create("Camera", "Camera")
	camera.Parent = workspace
	workspace.CurrentCamera = camera
	camera.CameraType = Enum.CameraType.Custom
	LocalPlayer = create("Player", "Minerador")
	data[LocalPlayer].props.UserId = 1
	data[LocalPlayer].props.DisplayName = "Minerador"
	data[LocalPlayer].props.MembershipType = Enum.MembershipType.None
	local playerGui = create("PlayerGui")
	setParent(playerGui, LocalPlayer)
	local scriptsFolder = create("PlayerScripts")
	setParent(scriptsFolder, LocalPlayer)
	runUnder(service("ServerScriptService"), "Script")
	Sim.step()
	data[players].props.LocalPlayer = LocalPlayer
	setParent(LocalPlayer, players)
	fire(getSig(players, "PlayerAdded"), LocalPlayer)
	Sim.step()
	if options.before then options.before(playerGui) end
	runUnder(service("ReplicatedFirst"), "LocalScript")
	Sim.run(options.connect or 0.6)
	local spawnAt = workspace:FindFirstChild("SpawnLocation")
	local base = spawnAt and spawnAt.Position or v3()
	Sim.spawnCharacter(CFrame.new(base + v3(0, 3.5, 0)))
	for _, child in ipairs(methods.GetChildren(service("StarterPlayer").StarterPlayerScripts)) do setParent(child, scriptsFolder) end
	runUnder(scriptsFolder, "LocalScript")
end
-- Câmera de terceira pessoa quando nenhum script a controla.
function Sim.followCamera(back, up)
	local camera = workspace.CurrentCamera
	if camera.CameraType == Enum.CameraType.Scriptable then return end
	local root = LocalPlayer.Character.HumanoidRootPart
	local focus = root.Position + v3(0, 1.5, 0)
	camera.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, up or 6, back or 14)).Position, focus)
end

-- ---------- Exportação ----------
local parts = {}
local function esc(s) return (s:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end)) end
local function json(v)
	local kind = type(v)
	if kind == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return v == math.huge and "1e9" or "0" end
		return (string.format("%.4f", v):gsub("%.?0+$", ""))
	end
	if kind == "string" then return '"' .. esc(v) .. '"' elseif kind == "boolean" then return tostring(v) end
	local meta = getmetatable(v)
	if meta == V3 then return "[" .. json(v.X) .. "," .. json(v.Y) .. "," .. json(v.Z) .. "]" end
	if meta == V2 then return "[" .. json(v.X) .. "," .. json(v.Y) .. "]" end
	if meta == C3 then return "[" .. json(v.R) .. "," .. json(v.G) .. "," .. json(v.B) .. "]" end
	if meta == UD then return "[" .. json(v.Scale) .. "," .. json(v.Offset) .. "]" end
	if meta == UD2 then return "[" .. json(v.X.Scale) .. "," .. json(v.X.Offset) .. "," .. json(v.Y.Scale) .. "," .. json(v.Y.Offset) .. "]" end
	if meta == ENUMI then return '"' .. v.Name .. '"' end
	if meta == FT then return '"' .. esc(v.Family) .. '"' end
	if meta == CF or (not meta and #v > 0) then local t = {} for i, x in ipairs(v) do t[i] = json(x) end return "[" .. table.concat(t, ",") .. "]" end
	if meta == NS or meta == CS then local t = {} for i, x in ipairs(v.Keypoints) do t[i] = "[" .. json(x.Time) .. "," .. json(x.Value) .. "]" end return "[" .. table.concat(t, ",") .. "]" end
	if meta == NR then return "[" .. json(v.Min) .. "," .. json(v.Max) .. "]" end
	if meta then return "null" end
	local t = {}
	for k, x in pairs(v) do table.insert(t, '"' .. esc(tostring(k)) .. '":' .. json(x)) end
	return "{" .. table.concat(t, ",") .. "}"
end
local viewport
local function tree(self)
	local d = data[self]
	if d.class == "ViewportFrame" then
		local out = {}
		for k, v in pairs(d.props) do if type(v) ~= "function" and typeof(v) ~= "Instance" then table.insert(out, '"' .. k .. '":' .. json(v)) end end
		return '{"class":"ViewportFrame","p":{' .. table.concat(out, ",") .. '},"c":[],"vp":' .. viewport(self) .. "}"
	end
	local out = {}
	for k, v in pairs(d.props) do if type(v) ~= "function" and typeof(v) ~= "Instance" then table.insert(out, '"' .. k .. '":' .. json(v)) end end
	local kids = {}
	for _, c in ipairs(d.children) do
		-- Placas presas a peças não fazem parte da tela, mesmo quando são filhas de um ScreenGui.
		if data[c].class ~= "BillboardGui" and data[c].class ~= "SurfaceGui" then table.insert(kids, tree(c)) end
	end
	return '{"class":"' .. d.class .. '","p":{' .. table.concat(out, ",") .. '},"c":[' .. table.concat(kids, ",") .. "]}"
end
-- SurfaceGui e BillboardGui na PlayerGui com Adornee aparecem na peça, como no jogo.
local worn, floating = {}, {}
local function wear()
	table.clear(worn)
	table.clear(floating)
	for _, g in ipairs(LocalPlayer and LocalPlayer.PlayerGui:GetDescendants() or {}) do
		local at = data[g].class == "SurfaceGui" and g.Enabled and g.Adornee
		if at then
			worn[at] = worn[at] or {}
			table.insert(worn[at], tree(g))
		end
		local over = data[g].class == "BillboardGui" and g.Enabled and g.Adornee
		if over then
			-- Preso num Attachment: vale a peça dele, com a distância até ela.
			local part = data[over].class == "Attachment" and over.Parent or over
			if part and data[part].class ~= "Model" then
				floating[part] = ',"bill":' .. tree(g) .. (part ~= over and ',"at":' .. json(over.WorldPosition - part.Position) or "")
			end
		end
	end
end
local function partJson(p)
	local d = data[p]
	local extra, guis = floating[p] or "", worn[p] and table.clone(worn[p]) or {}
	local t = 1 - (1 - p.Transparency) * (1 - p.LocalTransparencyModifier)
	for _, c in ipairs(d.children) do
		local class = data[c].class
		if class == "SpecialMesh" then extra ..= ',"mesh":' .. json(c.MeshType) .. ',"ms":' .. json((c.Scale == nil or c.Scale == v3()) and v3(1, 1, 1) or c.Scale)
		elseif class == "SurfaceGui" and c.Enabled then table.insert(guis, tree(c))
		elseif class == "BillboardGui" and c.Enabled then extra ..= ',"bill":' .. tree(c)
		elseif class == "ParticleEmitter" and c.Enabled then
			extra ..= ',"fx":' .. json({ c = c.Color, r = c.Rate, s = c.Size, t = c.Transparency, l = c.Lifetime, v = c.Speed, e = c.LightEmission, a = c.Acceleration })
		elseif isA(class, "Light") and c.Enabled then extra ..= ',"light":' .. json({ c = c.Color, r = c.Range, b = c.Brightness }) end
	end
	return '{"n":' .. json(d.props.Name) .. ',"k":"' .. d.class .. '","f":' .. json(p.CFrame) .. ',"s":' .. json(p.Size) .. ',"c":' .. json(p.Color)
		.. ',"m":' .. json(p.Material) .. ',"h":' .. (d.class == "Part" and json(p.Shape) or '"' .. d.class .. '"') .. ',"t":' .. json(t)
		.. ',"r":' .. json(p.Reflectance) .. ',"sh":' .. json(p.CastShadow) .. (#guis > 0 and ',"gui":[' .. table.concat(guis, ",") .. "]" or "") .. extra .. "}"
end
local function litParts(root)
	local out = {}
	if not root then wear() end
	for _, p in ipairs((root or workspace):GetDescendants()) do
		local d = data[p]
		if d.class ~= "Terrain" and isA(d.class, "BasePart") and (p.Transparency < 1 or #d.children > 0) then table.insert(out, partJson(p)) end
	end
	return "[" .. table.concat(out, ",") .. "]"
end
-- Cena de um ViewportFrame: peças e câmera próprias.
function viewport(self)
	local camera = self.CurrentCamera
	if not camera then return "null" end
	return '{"cam":' .. json(camera.CFrame) .. ',"fov":' .. json(camera.FieldOfView) .. ',"parts":' .. litParts(self) .. "}"
end
-- Colunas de terreno perto da câmera: [x, z, topo, base, material].
local function groundJson(at)
	local out = {}
	for _, c in pairs(Sim.ground) do
		if math.abs(c[1] - at.X) < 900 then
			table.insert(out, string.format('[%d,%d,%.2f,%.2f,"%s"]', c[1], c[2], c[3], c[4], c[5]))
		end
	end
	return "[" .. table.concat(out, ",") .. "]"
end
-- Escreve um quadro completo (mundo + luz + interface) como uma linha JSON.
function Sim.shot(name)
	local camera = workspace.CurrentCamera
	local gui, light = {}, {}
	for _, g in ipairs(LocalPlayer.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then table.insert(gui, tree(g)) end
	end
	local L = service("Lighting")
	local fx = {}
	for _, c in ipairs(L:GetChildren()) do table.insert(fx, tree(c)) end
	for _, c in ipairs(camera:GetChildren()) do if c:IsA("PostEffect") then table.insert(fx, tree(c)) end end
	local colors = {}
	for name, color in pairs(Sim.groundColors) do table.insert(colors, '"' .. name .. '":' .. json(color)) end
	realPrint("QUADRO\t" .. name .. '\t{"cam":' .. json(camera.CFrame) .. ',"fov":' .. json(camera.FieldOfView) .. ',"view":' .. json(Sim.viewport)
		.. ',"light":' .. tree(L):gsub('"c":%[.*$', '"c":[' .. table.concat(fx, ",") .. "]}") .. ',"parts":' .. litParts() .. ',"ground":' .. groundJson(camera.CFrame.Position) .. ',"groundColors":{' .. table.concat(colors, ",") .. "}"
		.. ',"gui":[' .. table.concat(gui, ",") .. "]}")
end
function Sim.finish()
	for _, l in ipairs(Sim.log) do realPrint("LOG\t" .. l) end
	for _, w in ipairs(Sim.warnings) do realPrint("AVISO\t" .. w) end
	for _, e in ipairs(Sim.errors) do realPrint("ERRO\t" .. e) end
	realPrint("FIM\t" .. #Sim.errors)
end
