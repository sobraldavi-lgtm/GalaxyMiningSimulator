-- Bichos, ferramentas e mochilas do planeta Brainrot (só apresentação).
-- Personagens originais deste jogo, no espírito dos memes "brainrot": um pombo de
-- tênis, um sapo-general numa torradeira, um polvo de espaguete, uma vaca-foguete e
-- o 67. Usado por PetModels, GearModels e OreArt, para todos terem a mesma cara.
--
-- Tudo aqui é desenhado com a frente em +Z (o que o espectador vê), +X à direita
-- dele e +Y para cima. Quem usa gira o quadro.
--   sink(name, size, cframe, color, material, shape, extra) cria uma peça;
--   extra: oval (elipse), transparency, role e fill (mochilas).
local BrainrotModels = {}

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, CREAM = hex("#1B1A20"), hex("#FFFDF8"), hex("#F6ECD6")
local PINK, BLUSH, GOLD = hex("#FF7EB6"), hex("#F7A3A3"), hex("#FFC93C")
local STEEL, DARK, WOOD = hex("#C9CED6"), hex("#2B2F36"), hex("#8A5A34")
local RED, GREEN, FROG = hex("#E2453C"), hex("#4E9A3B"), hex("#6CC24A")
local PASTA, SAUCE, MEAT = hex("#F5CF6B"), hex("#D8402B"), hex("#7A4327")
local OCTO, COW, SPOT = hex("#E2574C"), hex("#F6F3EC"), hex("#2A2730")
local PLUME, PLUME_DARK = hex("#8C93A8"), hex("#565D73")
local Smooth, Metal, Neon, Fabric = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Fabric
local Cylinder = Enum.PartType.Cylinder
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
local STAND = rot(0, 0, 90)

-- Pincel preso a um quadro e a uma escala.
local function brush(sink, at, s)
	s = s or 1
	local b = { at = at, scale = s, eyes = true, sink = sink }
	function b.frame(x, y, z, turn) return at * cf(x * s, y * s, z * s) * (turn or CFrame.identity) end
	function b.box(name, p, size, color, turn, material, extra)
		return sink(name, v(size[1], size[2], size[3]) * s, b.frame(p[1], p[2], p[3], turn), color, material or Smooth, Enum.PartType.Block, extra)
	end
	function b.oval(name, p, size, color, turn, material)
		return sink(name, v(size[1], size[2], size[3]) * s, b.frame(p[1], p[2], p[3], turn), color, material or Smooth, Enum.PartType.Block, { oval = true })
	end
	function b.rod(name, p, length, width, color, turn, material, extra) -- cilindro em pé
		return sink(name, v(length, width, width) * s, b.frame(p[1], p[2], p[3], (turn or CFrame.identity) * STAND), color, material or Smooth, Cylinder, extra)
	end
	-- Bloco de cantos chanfrados (três caixas cruzadas).
	function b.soft(name, p, size, color, turn, bevel, material)
		local x, y, z = size[1], size[2], size[3]
		local e = bevel or math.min(x, y, z) * 0.16
		local first = b.box(name, p, { x, y - 2 * e, z - 2 * e }, color, turn, material)
		b.box(name, p, { x - 2 * e, y, z - 2 * e }, color, turn, material)
		b.box(name, p, { x - 2 * e, y - 2 * e, z }, color, turn, material)
		return first
	end
	-- Olhos esbugalhados. iris = branco em volta (padrão). look = desvio da pupila.
	function b.look(p, spread, size, look)
		if not b.eyes then return end
		look = look or 0
		for _, side in ipairs({ -1, 1 }) do
			local x = p[1] + side * spread
			b.oval("Branco", { x, p[2], p[3] }, { size, size * 1.1, size * 0.3 }, WHITE)
			b.oval("Olho", { x + look * size * 0.16, p[2] - size * 0.03, p[3] + size * 0.1 }, { size * 0.56, size * 0.66, size * 0.26 }, INK)
			b.oval("Brilho", { x + (look - 0.7) * size * 0.16, p[2] + size * 0.15, p[3] + size * 0.21 }, { size * 0.2, size * 0.22, size * 0.1 }, WHITE)
		end
	end
	-- Tênis de cano alto (a peça se chama Foot: é o que os pets animam ao andar).
	function b.shoe(p, color, size)
		size = size or 1
		local x, y, z = p[1], p[2], p[3]
		b.box("Foot", { x, y + 0.07 * size, z + 0.08 * size }, { 0.5 * size, 0.14 * size, 0.9 * size }, WHITE)
		b.box("Foot", { x, y + 0.27 * size, z - 0.06 * size }, { 0.44 * size, 0.28 * size, 0.58 * size }, color)
		b.box("Foot", { x, y + 0.21 * size, z + 0.36 * size }, { 0.42 * size, 0.16 * size, 0.3 * size }, WHITE)
		b.box("Foot", { x, y + 0.5 * size, z - 0.17 * size }, { 0.42 * size, 0.24 * size, 0.36 * size }, color)
		b.box("Foot", { x, y + 0.42 * size, z + 0.16 * size }, { 0.24 * size, 0.05 * size, 0.22 * size }, WHITE, rot(24, 0, 0))
		for _, side in ipairs({ -1, 1 }) do
			b.box("Foot", { x + side * 0.225 * size, y + 0.29 * size, z - 0.02 * size }, { 0.03 * size, 0.09 * size, 0.36 * size }, WHITE, rot(-22, 0, 0))
		end
	end
	-- Traço grosso por uma lista de pontos no plano XY.
	function b.stroke(name, points, z, width, depth, color, material)
		for index = 1, #points - 1 do
			local from, to = points[index], points[index + 1]
			local dx, dy = to[1] - from[1], to[2] - from[2]
			b.box(name, { (from[1] + to[1]) / 2, (from[2] + to[2]) / 2, z }, { math.sqrt(dx * dx + dy * dy) + width * 0.34, width, depth - index % 2 * 0.012 }, color,
				rot(0, 0, math.deg(math.atan2(dy, dx))), material)
		end
	end
	return b
end
BrainrotModels.brush = brush
-- Pincel filho: mesmo destino, quadro deslocado e escala própria.
function BrainrotModels.child(b, x, y, z, turn, s)
	local inner = brush(b.sink, b.frame(x, y, z, turn), b.scale * (s or 1))
	inner.eyes = b.eyes
	return inner
end

-- ---------- O 6 e o 7 ----------
-- Altura 1, base em y = 0, centro em x = 0. edge = contorno escuro, visível dos dois lados.
local SIX, SEVEN = {}, { { -0.27, 0.88 }, { 0.27, 0.88 }, { 0.12, 0.5 }, { -0.04, 0.1 } }
for _, point in ipairs({ { 0.2, 0.86 }, { 0, 0.9 }, { -0.18, 0.76 }, { -0.27, 0.54 } }) do table.insert(SIX, point) end
for step = 0, 8 do
	local angle = rad(180 + step * 45)
	table.insert(SIX, { math.cos(angle) * 0.24, 0.32 + math.sin(angle) * 0.23 })
end
BrainrotModels.SIX, BrainrotModels.SEVEN = SIX, SEVEN

function BrainrotModels.digit(b, which, z, depth, color, edge, inlay, name)
	local points = which == 6 and SIX or SEVEN
	name = name or "Numero"
	if edge then b.stroke(name, points, z, 0.27, depth * 0.62, edge) end
	b.stroke(name, points, z, 0.19, depth, color)
	if inlay then b.stroke(name, points, z, 0.055, depth + 0.03, inlay) end
end

-- ---------- Cabeças ----------
local heads = {}
BrainrotModels.heads = heads

-- Pombo: cabecinha, pescoço furta-cor e olhar de quem quer pão.
function heads.pigeon(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 0.92, 0.84, 0.88 }, PLUME)
	b.box("Pescoco", { 0, -0.5, -0.02 }, { 0.8, 0.22, 0.8 }, hex("#4FA58A"), nil, Metal)
	b.box("Pescoco", { 0, -0.7, -0.03 }, { 0.92, 0.22, 0.9 }, hex("#8A5BB0"), nil, Metal)
	b.look({ 0, 0.1, 0.44 }, 0.25, 0.42, 0)
	b.box("Bico", { 0, -0.13, 0.56 }, { 0.2, 0.14, 0.34 }, hex("#3C3F4C"), rot(12, 0, 0))
	b.oval("Bico", { 0, -0.03, 0.48 }, { 0.3, 0.14, 0.2 }, WHITE)
	b.box("Topete", { 0.05, 0.5, -0.05 }, { 0.12, 0.3, 0.12 }, PLUME_DARK, rot(0, 0, -20))
	b.box("Topete", { -0.08, 0.47, -0.05 }, { 0.12, 0.22, 0.12 }, PLUME_DARK, rot(0, 0, 18))
end

-- Sapo-general: bocão, olhos no alto e chapéu de duas pontas.
function heads.toaster(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.5, 0.82, 1.05 }, FROG)
	b.box("Papo", { 0, -0.27, 0.46 }, { 1.1, 0.24, 0.18 }, hex("#D9F0A8"))
	b.box("Boca", { 0, -0.13, 0.535 }, { 1.12, 0.06, 0.03 }, hex("#2E5A22"))
	for _, side in ipairs({ -1, 1 }) do
		b.box("Boca", { side * 0.6, -0.08, 0.53 }, { 0.16, 0.06, 0.03 }, hex("#2E5A22"), rot(0, 0, side * 40))
		b.oval("Orbita", { side * 0.42, 0.4, 0.16 }, { 0.6, 0.6, 0.6 }, FROG)
		b.oval("Bochecha", { side * 0.58, -0.28, 0.5 }, { 0.2, 0.13, 0.06 }, PINK)
	end
	b.look({ 0, 0.42, 0.42 }, 0.42, 0.48, 0)
	-- Chapéu: aba em três blocos (as pontas sobem), cocar e galão.
	local navy = hex("#2A3560")
	b.box("Chapeu", { 0, 0.76, -0.1 }, { 0.9, 0.46, 0.4 }, navy)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Chapeu", { side * 0.62, 0.72, -0.1 }, { 0.6, 0.34, 0.36 }, navy, rot(0, 0, side * 14))
		b.box("Galao", { side * 0.62, 0.58, 0.09 }, { 0.62, 0.07, 0.04 }, GOLD, rot(0, 0, side * 14), Metal)
	end
	b.box("Galao", { 0, 0.57, 0.11 }, { 0.8, 0.07, 0.04 }, GOLD, nil, Metal)
	b.oval("Cocar", { 0, 0.82, 0.12 }, { 0.26, 0.26, 0.1 }, RED)
	b.oval("Cocar", { 0, 0.82, 0.16 }, { 0.13, 0.13, 0.08 }, WHITE)
end

-- Polvo cozinheiro: cabeça de molho, bigodão e cabelo de espaguete com almôndegas.
function heads.octopus(b)
	b.oval("Cabeca", { 0, 0.06, 0 }, { 1.5, 1.5, 1.35 }, OCTO)
	b.soft("Rosto", { 0, -0.2, 0.06 }, { 1.36, 0.84, 1.16 }, OCTO)
	b.look({ 0, 0.06, 0.63 }, 0.32, 0.52, 0)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Bigode", { side * 0.2, -0.28, 0.68 }, { 0.38, 0.14, 0.1 }, MEAT, rot(0, 0, side * -14))
		b.box("Bigode", { side * 0.43, -0.25, 0.66 }, { 0.22, 0.1, 0.09 }, MEAT, rot(0, 0, side * 42))
		b.oval("Bochecha", { side * 0.55, -0.18, 0.6 }, { 0.22, 0.14, 0.08 }, hex("#FF9C8A"))
	end
	for index, spec in ipairs({ { -0.5, 0.62, 0.3, 16 }, { -0.18, 0.76, 0.42, -8 }, { 0.2, 0.74, 0.4, 14 }, { 0.52, 0.6, 0.26, -18 }, { 0, 0.82, 0, 90 }, { -0.36, 0.76, -0.22, 40 }, { 0.38, 0.74, -0.24, -40 } }) do
		b.box("Espaguete", { spec[1], spec[2], spec[3] }, { 0.5, 0.13, 0.2 }, index % 2 == 0 and PASTA or hex("#FFE08F"), rot(0, spec[4], (index % 3 - 1) * 16))
	end
	b.oval("Almondega", { -0.14, 0.96, 0.1 }, { 0.42, 0.4, 0.42 }, MEAT)
	b.oval("Almondega", { 0.28, 0.9, -0.08 }, { 0.34, 0.32, 0.34 }, MEAT)
	b.box("Manjericao", { -0.02, 1.16, 0.12 }, { 0.3, 0.05, 0.16 }, GREEN, rot(0, 30, 16))
	b.box("Manjericao", { -0.24, 1.15, 0.06 }, { 0.26, 0.05, 0.15 }, GREEN, rot(0, -30, -16))
end

-- Vaca piloto: óculos de aviador, chifres e focinho rosa.
function heads.cowrocket(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.15, 1.02, 0.95 }, COW)
	b.box("Mancha", { 0.3, 0.16, 0.02 }, { 0.58, 0.72, 0.97 }, SPOT)
	b.soft("Focinho", { 0, -0.32, 0.5 }, { 0.92, 0.46, 0.4 }, hex("#FFB3C7"), nil, 0.09)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.2, -0.28, 0.69 }, { 0.14, 0.17, 0.08 }, hex("#B85C7A"))
		b.box("Orelha", { side * 0.74, 0.16, -0.05 }, { 0.42, 0.24, 0.14 }, side > 0 and SPOT or COW, rot(0, 0, side * -18))
		b.rod("Chifre", { side * 0.4, 0.62, -0.05 }, 0.3, 0.2, CREAM, rot(0, 0, side * -26))
		b.rod("Chifre", { side * 0.5, 0.82, -0.05 }, 0.22, 0.12, GOLD, rot(0, 0, side * 10), Metal)
		b.rod("Oculos", { side * 0.27, 0.12, 0.47 }, 0.1, 0.56, WOOD, rot(90, 0, 0))
	end
	b.box("Oculos", { 0, 0.12, -0.02 }, { 1.2, 0.16, 1 }, WOOD)
	b.look({ 0, 0.12, 0.52 }, 0.27, 0.42, 0)
	b.box("Boca", { 0, -0.47, 0.7 }, { 0.3, 0.04, 0.03 }, hex("#B85C7A"))
end

-- O 6 e o 7 lado a lado, cada um com sua cara (6 de chapéu, 7 de sobrancelha).
function heads.sixseven(b, colors)
	colors = colors or {}
	local six = brush(b.sink, b.frame(-0.42, -0.5, 0, rot(0, 0, 5)), b.scale)
	local seven = brush(b.sink, b.frame(0.42, -0.5, 0, rot(0, 0, -5)), b.scale)
	six.eyes, seven.eyes = b.eyes, b.eyes
	BrainrotModels.digit(six, 6, 0, 0.3, colors[1] or GOLD, colors[3] or INK)
	BrainrotModels.digit(seven, 7, 0, 0.3, colors[2] or PINK, colors[3] or INK)
	six.look({ 0, 0.36, 0.16 }, 0.1, 0.2, 1)
	seven.look({ 0, 0.88, 0.16 }, 0.11, 0.2, -1)
	return six, seven
end

-- ---------- Ferramentas (+Y = ao longo do cabo, frente em +Z) ----------
-- Devolvem a altura da cabeça e as três pontas usadas pelo golpe e pelo rastro.
local tools = {}

local function handle(b, long, accent)
	if long then
		b.rod("Handle", { 0, 0.55, 0 }, 3.1, 0.28, WOOD, nil, Enum.Material.Wood)
		for index = 0, 3 do
			b.rod("Fita", { 0, -0.55 + index * 0.33, 0 }, 0.26, 0.36, index % 2 == 0 and accent or WHITE, rot(index * 5 - 6, 0, 0), Fabric)
		end
		b.rod("Virola", { 0, 1.74, 0 }, 0.3, 0.44, GOLD, nil, Metal)
	else
		b.rod("Handle", { 0, 0.05, 0 }, 1.5, 0.32, DARK)
		for index = 0, 2 do b.rod("Fita", { 0, -0.4 + index * 0.38, 0 }, 0.14, 0.37, accent) end
	end
end

BrainrotModels.handle = handle

-- Martelo Sapoleone: a torradeira é a marreta, com as torradas saindo por cima.
function tools.toaster(b)
	handle(b, true, FROG)
	b.shoe({ 0, -1.42, 0 }, RED, 0.62)
	b.soft("Torradeira", { 0, 2.45, 0 }, { 1.9, 1.05, 1.1 }, CREAM, nil, 0.16)
	b.box("Base", { 0, 1.96, 0 }, { 1.8, 0.14, 1.14 }, DARK)
	b.box("Faixa", { 0, 2.32, 0 }, { 1.93, 0.14, 1.13 }, RED)
	for _, side in ipairs({ -1, 1 }) do
		-- Faces de impacto: chapa de sanduicheira.
		b.soft("Face", { side * 1.12, 2.45, 0 }, { 0.36, 1.2, 1.2 }, STEEL, nil, 0.09, Metal)
		for index = -1, 1 do b.box("Grelha", { side * 1.31, 2.45, index * 0.32 }, { 0.05, 0.94, 0.12 }, DARK, nil, Metal) end
		-- Torradas com casca, saltando.
		b.box("Torrada", { side * 0.58, 3.22, -0.12 }, { 0.62, 0.72, 0.2 }, hex("#B9742F"), rot(0, 0, side * -12))
		b.box("Torrada", { side * 0.58, 3.22, -0.12 }, { 0.46, 0.56, 0.23 }, hex("#F2C777"), rot(0, 0, side * -12))
	end
	b.box("Manteiga", { -0.58, 3.26, 0.02 }, { 0.22, 0.2, 0.06 }, hex("#FFF1A0"), rot(0, 0, 24))
	b.box("Alavanca", { 0.98, 2.62, 0.62 }, { 0.24, 0.12, 0.14 }, DARK)
	local head = brush(b.sink, b.frame(0, 2.78, 0.34), b.scale * 0.72)
	heads.toaster(head)
	for _, side in ipairs({ -1, 1 }) do -- mãozinhas na borda
		b.soft("Mao", { side * 0.4, 2.4, 0.6 }, { 0.28, 0.24, 0.18 }, FROG, nil, 0.05)
	end
	return 2.45, v(1.3, 2.45, 0), v(-1.2, 2.45, 0), v(1.2, 2.45, 0)
end

-- Broca Espaguetini: um garfo enrolando macarrão, com o polvo no motor.
function tools.octopus(b)
	handle(b, false, SAUCE)
	b.rod("Panela", { 0, 1.02, 0 }, 0.5, 1.2, STEEL, nil, Metal)
	b.rod("Panela", { 0, 1.3, 0 }, 0.12, 1.34, DARK, nil, Metal)
	for _, side in ipairs({ -1, 1 }) do b.box("Alca", { side * 0.76, 1.1, 0 }, { 0.34, 0.14, 0.24 }, DARK) end
	local head = brush(b.sink, b.frame(0, 1.8, 0.16), b.scale * 0.72)
	heads.octopus(head)
	b.rod("Garfo", { 0, 2.9, -0.1 }, 1.7, 0.2, STEEL, nil, Metal)
	-- Macarrão enrolado: anéis tortos que afinam até a ponta.
	for index = 0, 5 do
		local width = 1.02 - index * 0.12
		b.rod("Espaguete", { 0, 2.72 + index * 0.23, -0.1 }, 0.2, width, index % 2 == 0 and PASTA or hex("#FFE08F"), rot(index % 2 == 0 and 9 or -9, index * 50, 6))
	end
	b.oval("Molho", { 0, 2.78, 0.16 }, { 0.82, 0.32, 0.72 }, SAUCE)
	for index = -1, 1 do b.box("Dente", { index * 0.17, 4.22, -0.1 }, { 0.09, 0.62, 0.1 }, STEEL, nil, Metal) end
	b.oval("Almondega", { 0, 4.12, -0.02 }, { 0.5, 0.46, 0.5 }, MEAT)
	-- Tentáculos abraçando a panela.
	for index = 0, 5 do
		local turn = rot(0, index * 60 + 30, 0)
		local at = turn * v(0, 0, 0.68)
		b.soft("Tentaculo", { at.X, 1.14, at.Z }, { 0.3, 0.72, 0.24 }, OCTO, turn, 0.06)
		local tip = turn * v(0.08, 0, 0.8)
		b.oval("Ventosa", { tip.X, 0.86, tip.Z }, { 0.18, 0.18, 0.18 }, hex("#FFC2B4"))
	end
	return 1.8, v(0, 4.5, 0), v(0, 2.6, 0), v(0, 4.5, 0)
end

-- Emissor Vacalini: um foguete malhado que dispara leite radioativo.
function tools.cowrocket(b)
	handle(b, false, SPOT)
	b.rod("Bocal", { 0, 0.98, 0 }, 0.34, 0.8, DARK, nil, Metal)
	b.rod("Chama", { 0, 0.8, 0 }, 0.12, 0.6, hex("#FF9A2E"), nil, Neon)
	b.rod("Casco", { 0, 2.0, 0 }, 1.8, 1.16, COW)
	b.rod("Casco", { 0, 3.02, 0 }, 0.3, 0.98, RED)
	b.rod("Casco", { 0, 3.28, 0 }, 0.26, 0.74, RED)
	b.rod("Cano", { 0, 3.62, 0 }, 0.6, 0.38, STEEL, nil, Metal)
	b.rod("Cano", { 0, 3.94, 0 }, 0.14, 0.52, GOLD, nil, Metal)
	b.oval("Leite", { 0, 4.06, 0 }, { 0.4, 0.4, 0.4 }, hex("#D8FFE9"), nil, Neon)
	for _, spec in ipairs({ { 0.36, 1.4, 0.38, 0.5, 0.42 }, { -0.42, 2.6, 0.32, 0.44, 0.5 }, { -0.44, 1.5, -0.3, 0.5, 0.6 }, { 0.44, 2.3, -0.32, 0.46, 0.7 } }) do
		b.soft("Mancha", { spec[1], spec[2], spec[3] }, { spec[4], spec[5], 0.36 }, SPOT, rot(0, math.deg(math.atan2(spec[1], spec[3])), 14), 0.08)
	end
	for index = 0, 2 do -- aletas
		local turn = rot(0, 60 + index * 120, 0)
		local at = turn * v(0, 0, 0.74)
		b.box("Aleta", { at.X, 1.36, at.Z }, { 0.12, 0.9, 0.5 }, RED, turn * rot(-16, 0, 0))
	end
	local head = brush(b.sink, b.frame(0, 2.22, 0.52), b.scale * 0.76)
	heads.cowrocket(head)
	b.rod("Sino", { 0, 1.52, 0.68 }, 0.28, 0.3, GOLD, nil, Metal)
	b.oval("Sino", { 0, 1.36, 0.68 }, { 0.14, 0.14, 0.14 }, DARK)
	return 2.2, v(0, 4.2, 0), v(0, 2.6, 0), v(0, 4.2, 0)
end

-- Picareta 67: o 6 e o 7 são a cabeça da picareta; as pontas de aço saem deles.
function tools.sixseven(b)
	handle(b, true, PINK)
	b.shoe({ 0, -1.5, 0 }, hex("#3F6FE0"), 0.7)
	b.soft("Encaixe", { 0, 1.98, 0 }, { 0.86, 0.34, 0.6 }, DARK, nil, 0.08, Metal)
	local size = 2.1
	local six = brush(b.sink, b.frame(-0.76, 1.94, 0, rot(0, 0, 9)), b.scale * size)
	local seven = brush(b.sink, b.frame(0.76, 1.94, 0, rot(0, 0, -9)), b.scale * size)
	BrainrotModels.digit(six, 6, 0, 0.27, GOLD, INK, hex("#FFF6B8"))
	BrainrotModels.digit(seven, 7, 0, 0.27, PINK, INK, hex("#FFE0F0"))
	six.look({ 0, 0.34, 0.15 }, 0.115, 0.235, 1)
	seven.look({ 0, 0.88, 0.17 }, 0.115, 0.215, -1)
	seven.box("Boca", { 0.17, 0.62, 0.15 }, { 0.15, 0.04, 0.02 }, INK, rot(0, 0, 10))
	six.box("Boca", { 0, 0.13, 0.15 }, { 0.17, 0.045, 0.02 }, INK)
	-- Pontas: três gomos que afinam e caem para os lados, como numa picareta.
	for _, side in ipairs({ -1, 1 }) do
		local base = side < 0 and { -1.42, 3.0 } or { 1.62, 3.62 }
		for index, spec in ipairs({ { 0.1, 0, 0.52, 0.5, -14 }, { 0.5, -0.16, 0.5, 0.36, -28 }, { 0.84, -0.42, 0.46, 0.2, -44 } }) do
			b.box("Ponta", { base[1] + side * spec[1], base[2] + spec[2], 0 }, { spec[3], spec[4], spec[4] * 0.8 }, index == 1 and DARK or STEEL, rot(0, 0, side * spec[5]), Metal)
		end
	end
	-- Pombo de carona em cima do 6.
	local rider = brush(b.sink, b.frame(-0.92, 4.32, 0), b.scale * 0.5)
	heads.pigeon(rider)
	return 3, v(2.5, 3.1, 0), v(-2.3, 2.6, 0), v(2.5, 3.1, 0)
end

-- ---------- Mochilas (+Z = para fora das costas) ----------
local packs = {}
local LED = hex("#7FD05A")
local function gauge(b, p, color, width, height)
	local w, h = width or 0.46, height or 1.1
	b.box("Moldura", p, { w, h, 0.1 }, DARK, nil, Metal)
	b.box("Carga", { p[1], p[2] - h / 2 + 0.08, p[3] + 0.05 }, { w - 0.16, 0.5, 0.06 }, color, nil, Neon, { fill = { kind = "block", min = 0.05, max = h - 0.16 } })
	b.box("Vidro", { p[1], p[2], p[3] + 0.09 }, { w - 0.12, h - 0.14, 0.04 }, WHITE, nil, Enum.Material.Glass, { transparency = 0.7 })
	b.box("LED", { p[1], p[2] + h / 2 + 0.05, p[3] + 0.04 }, { 0.14, 0.1, 0.08 }, LED, nil, Neon, { role = "led" })
end
local function straps(b, color)
	for _, side in ipairs({ -1, 1 }) do b.box("Alca", { side * 0.5, 0.98, -0.08 }, { 0.24, 0.16, 0.8 }, color, rot(0, 0, side * 3), Fabric) end
end

BrainrotModels.gauge, BrainrotModels.straps = gauge, straps

-- Pombo gordo agarrado às costas, de corrente de ouro e tênis pendurado.
function packs.pigeon(b)
	straps(b, PLUME_DARK)
	b.soft("Corpo", { 0, -0.05, 0.52 }, { 1.6, 1.7, 0.95 }, PLUME, nil, 0.22)
	b.oval("Barriga", { 0, -0.2, 0.94 }, { 1.24, 1.36, 0.36 }, hex("#C9CEDC"))
	gauge(b, { 0, -0.22, 1.1 }, hex("#FFD21F"), 0.42, 0.92)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Asa", { side * 0.92, 0, 0.5 }, { 0.26, 1.35, 0.86 }, PLUME_DARK, rot(0, 0, side * 7), 0.07)
		b.box("AsaFaixa", { side * 1.04, -0.12, 0.54 }, { 0.12, 0.2, 0.8 }, INK, rot(0, 0, side * 7))
		b.box("AsaFaixa", { side * 1.08, -0.42, 0.56 }, { 0.12, 0.2, 0.74 }, INK, rot(0, 0, side * 7))
		b.rod("Perna", { side * 0.4, -1.02, 0.6 }, 0.36, 0.13, hex("#F0808A"))
		b.shoe({ side * 0.4, -1.55, 0.6 }, side < 0 and RED or hex("#3F6FE0"), 0.8)
	end
	for index = -3, 3 do -- corrente de elos
		b.box("Corrente", { index * 0.2, 0.42 - (9 - index * index) * 0.035, 1.0 + (9 - index * index) * 0.012 }, { 0.17, 0.17, 0.1 }, GOLD, rot(0, 0, 45), Metal)
	end
	local head = brush(b.sink, b.frame(0, 1.42, 0.5), b.scale * 1.05)
	heads.pigeon(head)
end

-- Torradeira nas costas, sapo-general na janela e torradas saltando.
function packs.toaster(b)
	straps(b, DARK)
	b.soft("Torradeira", { 0, -0.1, 0.55 }, { 1.95, 1.6, 1.1 }, CREAM, nil, 0.2)
	b.box("Base", { 0, -0.86, 0.55 }, { 1.8, 0.18, 1.14 }, DARK)
	b.box("Faixa", { 0, -0.42, 0.55 }, { 1.98, 0.16, 1.13 }, RED)
	gauge(b, { -0.6, 0.12, 1.12 }, hex("#FF8A2B"), 0.4, 0.8)
	b.rod("Botao", { 0.62, -0.02, 1.14 }, 0.12, 0.44, DARK, rot(90, 0, 0))
	b.box("Botao", { 0.62, 0.06, 1.22 }, { 0.06, 0.22, 0.05 }, WHITE, rot(0, 0, -30))
	b.box("Alavanca", { 1.04, 0.3, 0.6 }, { 0.2, 0.14, 0.3 }, DARK)
	for index, spec in ipairs({ { -0.66, 1.0, 10 }, { 0.66, 1.16, -10 } }) do
		local turn = rot(0, 0, spec[3])
		b.box("Torrada", { spec[1], spec[2], 0.34 }, { 0.72, 0.9, 0.2 }, hex("#B9742F"), turn)
		b.box("Torrada", { spec[1], spec[2], 0.34 }, { 0.54, 0.7, 0.24 }, hex("#F2C777"), turn)
		if index == 2 then b.box("Manteiga", { spec[1], spec[2] + 0.06, 0.48 }, { 0.26, 0.24, 0.06 }, hex("#FFF1A0"), rot(0, 0, 14)) end
	end
	local head = brush(b.sink, b.frame(0, 0.98, 0.7), b.scale * 0.9)
	heads.toaster(head)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Mao", { side * 0.42, 0.56, 1.1 }, { 0.34, 0.24, 0.2 }, FROG, nil, 0.05)
		b.shoe({ side * 0.55, -1.38, 0.6 }, hex("#2A3560"), 0.72)
	end
end

-- Panela de macarrão com o polvo dentro e tentáculos para fora.
function packs.octopus(b)
	straps(b, SAUCE)
	b.rod("Panela", { 0, -0.35, 0.72 }, 1.15, 1.7, STEEL, nil, Metal)
	b.rod("Borda", { 0, 0.24, 0.72 }, 0.16, 1.86, DARK, nil, Metal)
	b.rod("Fundo", { 0, -0.95, 0.72 }, 0.12, 1.5, DARK, nil, Metal)
	b.rod("Molho", { 0, 0.32, 0.72 }, 0.1, 1.6, SAUCE)
	for _, side in ipairs({ -1, 1 }) do b.box("Alca", { side * 1.0, -0.05, 0.72 }, { 0.36, 0.16, 0.36 }, DARK) end
	gauge(b, { 0, -0.36, 1.58 }, SAUCE, 0.42, 0.9)
	for index = 0, 6 do -- macarrão escorrendo pela borda
		local angle = 20 + index * 24
		local x, z = math.cos(rad(angle)) * 0.92, 0.72 + math.sin(rad(angle)) * 0.92
		if index ~= 3 then b.box("Espaguete", { x, 0.12 - index % 3 * 0.12, z }, { 0.13, 0.62 + index % 3 * 0.2, 0.13 }, index % 2 == 0 and PASTA or hex("#FFE08F"), rot(0, -angle, 0)) end
	end
	local head = brush(b.sink, b.frame(0, 0.98, 0.76), b.scale * 0.95)
	heads.octopus(head)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Tentaculo", { side * 0.9, 0.52, 0.98 }, { 0.62, 0.26, 0.26 }, OCTO, rot(0, 0, side * 22), 0.07)
		b.soft("Tentaculo", { side * 1.22, 0.82, 0.98 }, { 0.24, 0.5, 0.24 }, OCTO, rot(0, 0, side * -12), 0.06)
	end
	b.rod("Garfo", { 1.28, 1.28, 0.98 }, 0.9, 0.11, STEEL, nil, Metal) -- garfo na direita, almôndega na esquerda
	b.box("Garfo", { 1.28, 1.76, 0.98 }, { 0.4, 0.12, 0.1 }, STEEL, nil, Metal)
	for index = -1, 1 do b.box("Garfo", { 1.28 + index * 0.15, 1.98, 0.98 }, { 0.07, 0.4, 0.08 }, STEEL, nil, Metal) end
	b.oval("Almondega", { -1.28, 1.24, 0.98 }, { 0.56, 0.52, 0.56 }, MEAT)
end

-- Caixa de som com o 67 gigante em cima, de braços abertos.
function packs.sixseven(b)
	straps(b, INK)
	b.soft("Caixa", { 0, -0.42, 0.55 }, { 2.2, 1.15, 0.95 }, hex("#33254A"), nil, 0.14)
	b.box("Filete", { 0, 0.1, 0.55 }, { 2.1, 0.08, 1.0 }, GOLD, nil, Metal)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("AltoFalante", { side * 0.68, -0.44, 1.03 }, 0.1, 0.78, STEEL, rot(90, 0, 0), Metal)
		b.rod("AltoFalante", { side * 0.68, -0.44, 1.07 }, 0.1, 0.62, INK, rot(90, 0, 0))
		b.rod("AltoFalante", { side * 0.68, -0.44, 1.12 }, 0.08, 0.26, side < 0 and GOLD or PINK, rot(90, 0, 0), Neon)
		-- Braços de luva branca, um em cima e outro embaixo: o gesto do 67.
		local up = side < 0 and 0.34 or 0
		b.soft("Braco", { side * 1.42, 0.5 + up, 0.6 }, { 0.8, 0.18, 0.18 }, INK, rot(0, 0, side * (side < 0 and -24 or 6)), 0.05)
		b.soft("Luva", { side * 1.92, 0.66 + up * 1.6, 0.66 }, { 0.44, 0.18, 0.42 }, WHITE, nil, 0.06)
		b.box("Luva", { side * 1.74, 0.82 + up * 1.6, 0.66 }, { 0.13, 0.26, 0.14 }, WHITE, rot(0, 0, side * -20))
	end
	gauge(b, { 0, -0.44, 1.04 }, hex("#7CFFCB"), 0.44, 0.86)
	local pair = brush(b.sink, b.frame(0, 1.12, 0.55), b.scale * 1.95)
	heads.sixseven(pair)
	-- Coroa do 6 e boné do 7.
	for index = -1, 1 do b.box("Coroa", { -1.0 + index * 0.17, 2.18, 0.55 }, { 0.17, 0.3, 0.2 }, GOLD, rot(0, 0, 45), Metal) end
	b.box("Coroa", { -1.0, 2.08, 0.55 }, { 0.56, 0.16, 0.4 }, GOLD, nil, Metal)
	b.soft("Bone", { 0.98, 2.2, 0.55 }, { 0.72, 0.3, 0.62 }, hex("#3F6FE0"), rot(0, 0, -8), 0.09)
	b.box("Bone", { 0.98, 2.1, 0.98 }, { 0.64, 0.08, 0.42 }, hex("#3F6FE0"), rot(8, 0, -8))
end

BrainrotModels.tools, BrainrotModels.packs = tools, packs
-- Olhos de cada cabeça (os pets desenham os seus, que piscam): x, y, z, afastamento, tamanho.
BrainrotModels.eyes = { pigeon = { 0, 0.1, 0.46, 0.25, 0.42 }, toaster = { 0, 0.42, 0.45, 0.42, 0.48 },
	octopus = { 0, 0.06, 0.66, 0.32, 0.52 }, cowrocket = { 0, 0.12, 0.54, 0.27, 0.42 } }

return BrainrotModels
