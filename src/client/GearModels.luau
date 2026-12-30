-- Desenho 3D das ferramentas e mochilas (só apresentação): lista de peças em
-- coordenadas locais. Usado por Gear.client e Backpacks.client (no personagem) e
-- por Portrait (retratos na loja e na mochila), para o item ser sempre o mesmo.
--   Ferramenta: +Y = ao longo do cabo, a mão segura em 0, frente visível = -Z.
--   Mochila: +Z = para fora das costas, +Y = para cima.
-- A família define a silhueta; o nível acrescenta peças; o planeta troca material
-- e enfeites. A cor de cada item (MiningConfig) aparece na pintura e na energia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local Characters = require(script.Parent:WaitForChild("CharacterModels"))

local GearModels = {}

local MAX_PARTS = 120
local function hex(value) return Color3.fromHex(value) end
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local DARK, STEEL, BARE = hex("#2B2F36"), hex("#868D96"), hex("#D3D8DC")
local RUBBER, WOOD, BRASS, BONE = hex("#1C1E22"), hex("#8A5A34"), hex("#E0A93B"), hex("#EFE7D6")
local Smooth, Metal, Neon, Glass = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass
local Fabric, Ice, Basalt = Enum.Material.Fabric, Enum.Material.Ice, Enum.Material.Basalt
local Cylinder, Ball = Enum.PartType.Cylinder, Enum.PartType.Ball
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
local UP = rot(0, 0, 90) -- cilindro em pé

local function rankInPlanet(list, own)
	if not own or not own.Planet then return 1 end
	local rank = 1
	for _, other in pairs(list) do
		if other.Planet == own.Planet and other.Price < own.Price then rank += 1 end
	end
	return math.clamp(rank, 1, 3)
end

-- Construtor comum às duas famílias de item.
local function kit()
	local k = { parts = {} }
	function k.add(name, frame, size, color, material, shape, transparency, extra)
		local spec = { name = name, cframe = frame, size = size, color = color, material = material or Smooth,
			shape = shape or Enum.PartType.Block, transparency = transparency or 0 }
		for key, value in pairs(extra or {}) do spec[key] = value end
		table.insert(k.parts, spec)
		return spec
	end
	function k.rod(name, frame, length, width, color, material, extra)
		return k.add(name, frame * UP, v(length, width, width), color, material, Cylinder, 0, extra)
	end
	-- Bloco chanfrado (duas caixas cruzadas em X/Y; bom para peças vistas de lado).
	function k.soft(name, frame, size, color, material, bevel)
		local b = bevel or math.min(size.X, size.Y) * 0.16
		k.add(name, frame, v(size.X, size.Y - 2 * b, size.Z - b), color, material)
		k.add(name, frame, v(size.X - 2 * b, size.Y, size.Z), color, material)
	end
	-- Personagens (CharacterModels): próprios, sem o limite de peças dos kits comuns.
	function k.sink(name, size, frame, color, material, shape, extra)
		return k.add(name, frame, size, color, material, shape, extra and extra.transparency, extra)
	end
	function k.done()
		while #k.parts > MAX_PARTS do table.remove(k.parts) end
		return k.parts
	end
	return k
end

-- ---------- Carinhas ----------
-- Todo item tem um bicho: nos planetas, um dos pets do lugar (o mais raro no item
-- mais caro); em Terra Nova, olhos esbugalhados no próprio equipamento.
local riders = {}
for _, pet in ipairs(Config.Pets) do
	if pet.Planet then
		riders[pet.Planet] = riders[pet.Planet] or {}
		table.insert(riders[pet.Planet], pet.Look)
	end
end
local function rider(k, planet, rank, frame, scale)
	local look = riders[planet] and riders[planet][rank]
	if look then Characters.head(Characters.brush(k.sink, frame, scale), look) end
end
-- mood varia de item para item: sobrancelha brava, sono, susto ou sorriso.
local function googly(k, frame, scale, mood)
	local b = Characters.brush(k.sink, frame, scale)
	b.look({ 0, 0, 0 }, 0.3, mood == 2 and 0.58 or 0.5, mood == 3 and 1 or 0)
	for _, side in ipairs({ -1, 1 }) do
		if mood == 0 then b.box("Sobrancelha", { side * 0.3, 0.32, 0.08 }, { 0.44, 0.12, 0.12 }, DARK, rot(0, 0, side * 18)) end
		if mood == 1 then b.box("Palpebra", { side * 0.3, 0.17, 0.06 }, { 0.54, 0.24, 0.24 }, STEEL, rot(0, 0, side * -6)) end
	end
	if mood == 2 then
		b.oval("Boca", { 0, -0.46, 0.04 }, { 0.2, 0.26, 0.1 }, DARK)
	else
		b.box("Boca", { 0, -0.42, 0.04 }, { 0.36, 0.08, 0.08 }, DARK)
		b.box("Boca", { 0.21, -0.37, 0.04 }, { 0.14, 0.08, 0.08 }, DARK, rot(0, 0, 40))
	end
end

-- ---------- Ferramentas ----------

local function toolStyle(info)
	local color = info.Color
	local luminance = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	local style = { paint = color, trim = DARK, blade = BARE, bladeMaterial = Metal, energy = color:Lerp(WHITE, 0.35),
		grip = RUBBER, shaft = STEEL, shaftMaterial = Metal, paintMaterial = Smooth, clear = 0 }
	if luminance < 0.3 then -- buraco negro, dimensional: carcaça escura, energia violeta
		style.paint, style.energy = hex("#3B3556"), hex("#A67CFF")
	end
	if info.Tier < 5 then
		style.shaft, style.shaftMaterial = WOOD, Enum.Material.Wood
	end
	if info.Tier >= 15 then style.trim, style.blade = hex("#23202E"), BRASS end
	if info.Planet == "Vulkar" then
		style.paint, style.paintMaterial = hex("#3A2B28"), Basalt
		style.trim, style.blade, style.bladeMaterial, style.energy = hex("#6E2A17"), hex("#FF8A2B"), Metal, hex("#FF7A1F")
	elseif info.Planet == "Cryon" then
		style.paint, style.trim, style.energy = hex("#EAF4FA"), hex("#2F6F93"), hex("#8CF0FF")
		style.blade, style.bladeMaterial, style.clear = hex("#9FDDF5"), Ice, 0.08
	elseif info.Planet == "Nebulon" then
		style.paint, style.trim, style.energy = hex("#3D2C6B"), hex("#1F1838"), color:Lerp(WHITE, 0.15)
		style.blade, style.bladeMaterial, style.clear = color:Lerp(WHITE, 0.2), Glass, 0.1
	end
	return style
end

local families = {}

-- Picareta: cabeça curva em gomos que afinam até a ponta.
function families.pickaxe(k, s, tier)
	k.soft("Cabeca", cf(0, 2.2, 0), v(0.62, 0.56, 0.56), s.trim, Metal)
	k.rod("Pino", cf(0, 2.2, 0) * rot(90, 0, 0), 0.64, 0.24, BRASS, Metal)
	for _, side in ipairs({ -1, 1 }) do
		for index, spec in ipairs({ { 0.5, 2.24, 0.52, 0.46, -8 }, { 0.94, 2.12, 0.5, 0.38, -22 }, { 1.32, 1.92, 0.46, 0.29, -36 }, { 1.62, 1.65, 0.42, 0.18, -50 } }) do
			local bare = index >= 3
			k.add(bare and "Ponta" or "Braco", cf(side * spec[1], spec[2], 0) * rot(0, 0, side * spec[5]), v(spec[3], spec[4], spec[4] * 0.92),
				bare and s.blade or s.paint, bare and s.bladeMaterial or s.paintMaterial, nil, bare and s.clear or 0)
		end
	end
	if tier >= 5 then k.add("Energia", cf(0, 2.5, 0), v(1.1, 0.08, 0.2), s.energy, Neon) end
	return v(1.7, 1.6, 0), v(-1.6, 1.8, 0), v(1.6, 1.8, 0)
end

-- Broca: motor com alça em D e ponta cônica com espiral.
function families.drill(k, s, tier)
	k.rod("Mandril", cf(0, 2.18, 0), 0.34, 0.86, s.trim, Metal)
	k.soft("Motor", cf(0, 1.45, 0), v(0.98, 1.2, 0.96), s.paint, s.paintMaterial, 0.14)
	k.add("Tampa", cf(0, 0.82, 0), v(0.8, 0.16, 0.8), s.trim, Metal)
	for _, side in ipairs({ -1, 1 }) do
		k.add("Grade", cf(side * 0.5, 1.5, 0), v(0.06, 0.66, 0.56), s.trim, Metal)
		for index = 0, 1 do k.add("Fresta", cf(side * 0.535, 1.36 + index * 0.28, 0), v(0.03, 0.09, 0.42), tier >= 5 and s.energy or RUBBER, tier >= 5 and Neon or Smooth) end
	end
	-- Punho lateral.
	k.rod("PunhoLateral", cf(0.86, 1.86, 0) * rot(0, 0, 90), 0.62, 0.2, s.grip, Smooth)
	k.rod("PunhoLateral", cf(1.12, 1.86, 0) * rot(0, 0, 90), 0.1, 0.3, BRASS, Metal)
	-- Cone em discos com pás giradas a cada degrau: lê como espiral.
	local steps = 7
	for index = 0, steps - 1 do
		local t = index / (steps - 1)
		local width = 0.82 - 0.7 * t
		local y = 2.44 + index * 0.25
		k.rod("Broca", cf(0, y, 0), 0.26, width * 0.82, index % 2 == 0 and STEEL or s.blade, Metal)
		if index < steps - 1 then
			k.add("Espiral", cf(0, y + 0.03, 0) * rot(0, index * 40, 0) * rot(0, 0, 13), v(width * 1.16, 0.1, width * 0.42), s.blade, s.bladeMaterial, nil, s.clear)
		end
	end
	k.add("Ponta", cf(0, 4.12, 0) * rot(45, 0, 45), v(0.14, 0.14, 0.14), s.blade, s.bladeMaterial)
	return v(0, 4.2, 0), v(0, 2.4, 0), v(0, 4.2, 0)
end

-- Marreta: cabeça pesada com face de impacto, cinta de energia e pistões.
function families.hammer(k, s, tier)
	k.soft("Cabeca", cf(0, 2.4, 0), v(1.1, 0.9, 0.9), s.paint, s.paintMaterial, 0.12)
	for _, side in ipairs({ -1, 1 }) do
		k.add("Cinta", cf(side * 0.6, 2.4, 0), v(0.14, 1.0, 1.0), s.trim, Metal)
		k.add("Energia", cf(side * 0.69, 2.4, 0), v(0.07, 0.8, 0.8), tier >= 4 and s.energy or BRASS, tier >= 4 and Neon or Metal)
		k.soft("Face", cf(side * 0.92, 2.4, 0), v(0.44, 1.08, 1.08), s.blade, s.bladeMaterial, 0.1)
		k.rod("Pistao", cf(side * 0.3, 1.78, 0) * rot(0, 0, side * 24), 0.62, 0.13, STEEL, Metal)
	end
	k.add("Marca", cf(0, 2.4, -0.47) * rot(0, 0, 45), v(0.4, 0.4, 0.05), s.energy, tier >= 4 and Neon or Smooth)
	k.add("Topo", cf(0, 2.92, 0), v(0.5, 0.18, 0.56), s.trim, Metal)
	return v(1.1, 2.4, 0), v(-1, 2.4, 0), v(1, 2.4, 0)
end

-- Lâmina: cortador largo em degraus, fio de energia de um lado e serra do outro.
function families.blade(k, s, tier)
	k.soft("Guarda", cf(0, 1.9, 0), v(1.3, 0.34, 0.44), s.paint, s.paintMaterial, 0.09)
	k.add("Gema", cf(0, 1.92, -0.2) * rot(0, 0, 45), v(0.26, 0.26, 0.14), s.energy, Neon)
	for index, spec in ipairs({ { 2.5, 0.82, 0.94 }, { 3.3, 0.7, 0.8 }, { 4.0, 0.52, 0.7 } }) do
		k.add("Lamina", cf(0.02 * index, spec[1], 0), v(spec[2], spec[3], 0.16), index == 2 and s.paint or s.blade,
			index == 2 and s.paintMaterial or s.bladeMaterial, nil, index == 2 and 0 or s.clear)
		k.add("Fio", cf(0.02 * index + spec[2] / 2 + 0.03, spec[1], 0), v(0.08, spec[3], 0.1), s.energy, Neon)
		k.add("Dente", cf(0.02 * index - spec[2] / 2, spec[1] + 0.12, 0) * rot(0, 0, 45), v(0.24, 0.24, 0.12), s.trim, Metal)
	end
	k.add("Ponta", cf(0.07, 4.42, 0) * rot(0, 0, 45), v(0.38, 0.38, 0.15), s.blade, s.bladeMaterial, nil, s.clear)
	return v(0.1, 4.6, 0), v(0, 2.2, 0), v(0.1, 4.6, 0)
end

-- Emissor: núcleo de energia entre duas carenagens, bobinas e três garras.
function families.laser(k, s, tier)
	k.soft("Base", cf(0, 1.05, 0), v(0.8, 0.5, 0.8), s.trim, Metal, 0.1)
	k.rod("Nucleo", cf(0, 1.72, 0), 0.95, 0.42, s.energy, Neon)
	for _, side in ipairs({ -1, 1 }) do
		k.soft("Carenagem", cf(side * 0.38, 1.75, 0), v(0.3, 1.2, 0.86), s.paint, s.paintMaterial, 0.08)
		k.add("Aleta", cf(side * 0.6, 1.5, 0) * rot(0, 0, side * -14), v(0.3, 0.6, 0.12), s.trim, Metal)
	end
	k.rod("Colar", cf(0, 2.42, 0), 0.18, 0.84, s.trim, Metal)
	k.rod("Cano", cf(0, 2.95, 0), 1.0, 0.3, STEEL, Metal)
	for index = 0, 2 do
		k.rod("Bobina", cf(0, 2.66 + index * 0.27, 0), 0.12, 0.66 - index * 0.07, index % 2 == 0 and BRASS or s.paint, Metal)
	end
	for index = 0, 2 do
		local turn = rot(0, index * 120, 0)
		k.add("Garra", cf(0, 3.5, 0) * turn * cf(0, 0, -0.3) * rot(-16, 0, 0), v(0.16, 0.6, 0.14), s.trim, Metal)
		k.add("Garra", cf(0, 3.88, 0) * turn * cf(0, 0, -0.27) * rot(28, 0, 0), v(0.13, 0.34, 0.12), s.blade, s.bladeMaterial)
	end
	k.add("Foco", cf(0, 3.72, 0), v(0.34, 0.34, 0.34), s.energy, Neon, Ball)
	return v(0, 4.0, 0), v(0, 2.4, 0), v(0, 4.0, 0)
end

-- Lugar da carinha: altura, distância do centro, escala do bicho e dos olhos.
local FACE_SEAT = { pickaxe = { 2.5, 0.42, 0.78, 0.86 }, drill = { 1.6, 0.6, 0.74, 0.84 }, hammer = { 2.5, 0.56, 0.8, 0.96 },
	blade = { 2.24, 0.36, 0.76, 0.84 }, laser = { 1.84, 0.56, 0.74, 0.84 } }
function GearModels.tool(info)
	local k = kit()
	if info.Look and Characters.tools[info.Look] then
		local anchors = Characters.tool(info.Look, k.sink)
		return k.parts, anchors
	end
	local s = toolStyle(info)
	local tier, family = info.Tier, families[info.Family] and info.Family or "pickaxe"
	local powered = family == "drill" or family == "laser" -- máquina de punho curto
	-- Peça 1 = Handle (cabo).
	if powered then
		k.rod("Handle", cf(0, 0.05, 0), 1.5, 0.3, s.grip, Smooth)
		k.add("Coronha", cf(0, -0.72, 0.1), v(0.44, 0.24, 0.66), s.paint, s.paintMaterial)
	else
		k.rod("Handle", cf(0, 0.65, 0), 3.3, 0.27, s.shaft, s.shaftMaterial)
		k.rod("Pomo", cf(0, -1.05, 0), 0.22, 0.42, s.trim, Metal)
		for index = 0, 2 do -- três voltas de fita no punho
			k.rod("Fita", cf(0, -0.45 + index * 0.4, 0) * rot(index * 5 - 4, 0, 0), 0.3, 0.35, index == 1 and s.paint or s.grip, Fabric)
		end
		k.rod("Virola", cf(0, 1.72, 0), 0.26, 0.42, s.trim, Metal)
	end
	local tip, trailA, trailB = families[family](k, s, tier)
	local head = v(0, powered and 1.5 or 2.3, 0)
	-- Enfeites do planeta, mais numerosos nas melhores.
	local rank = rankInPlanet(Config.Upgrades, Config.Upgrades[info.Id])
	if info.Planet == "Vulkar" then
		for index = 1, rank + 1 do
			local side = index % 2 == 0 and -1 or 1
			k.add("Brasa", cf(head + v(side * 0.36, index * 0.16 - 0.2, -0.42)) * rot(0, 0, side * 38), v(0.07, 0.42, 0.12), s.energy, Neon)
			k.add("Pedra", cf(head + v(side * 0.5, -0.3 + index * 0.1, 0.3)) * rot(20 * index, 35, 15), v(0.32, 0.28, 0.3), hex("#2B211F"), Basalt)
		end
	elseif info.Planet == "Cryon" then
		for index = 1, rank + 1 do
			local side = index % 2 == 0 and -1 or 1
			k.add("Cristal", cf(head + v(side * 0.46, 0.05 + index * 0.1, 0.26)) * rot(-18, 40, side * -(28 + index * 8)), v(0.2, 0.5 + index * 0.08, 0.2), hex("#BFEFFF"), Glass, nil, 0.1)
		end
		k.add("Neve", cf(head + v(0, -0.5, 0)), v(0.6, 0.16, 0.6), WHITE, Enum.Material.Snow)
	elseif info.Planet == "Nebulon" then
		for index = 1, rank + 1 do
			local turn = rot(0, index * 85, 0)
			k.add("Lasca", cf(head) * turn * cf(0, 0.15 * index - 0.1, -0.62) * rot(35, 0, 45), v(0.22, 0.22, 0.22), index % 2 == 0 and hex("#FFF4B0") or s.energy, Neon)
		end
	elseif tier >= 12 then
		-- Terra Nova, topo de linha: célula de energia e mangueira.
		k.rod("Celula", cf(0, powered and 0.62 or 1.2, 0.34), 0.62, 0.26, s.energy, Neon)
		for _, y in ipairs({ -0.34, 0.34 }) do k.rod("Celula", cf(0, (powered and 0.62 or 1.2) + y, 0.34), 0.1, 0.34, s.trim, Metal) end
	end
	-- Carinha na frente visível (-Z) da cabeça da ferramenta.
	local seat = FACE_SEAT[family]
	local frame = cf(0, seat[1], -seat[2]) * rot(0, 180, 0)
	if info.Planet then
		rider(k, info.Planet, rank, frame, seat[3])
	else
		googly(k, frame, seat[4], tier % 4)
	end
	return k.done(), { tip = tip, head = head, trailA = trailA, trailB = trailB, face = true }
end

-- ---------- Mochilas ----------

local packs = {}
for index, backpack in ipairs(Config.Backpacks) do
	packs[backpack.Id] = { Id = backpack.Id, Index = index, Color = hex(backpack.Color or "#9AA3B5"), Name = backpack.Name,
		Planet = backpack.Planet, Look = backpack.Look, Rank = rankInPlanet(Config.Backpacks, backpack),
		-- As de personagem já são grandes no desenho: escala fixa, sem tapar a cabeça.
		Scale = backpack.Look and 0.9 or backpack.Planet and 0.92 or 0.88 + 0.012 * index }
end
function GearModels.pack(id) return packs[id] or packs[Config.StartingBackpack] end

local function straps(k, color)
	for _, side in ipairs({ -1, 1 }) do
		k.add("Alca", cf(side * 0.5, 0.98, -0.08) * rot(0, 0, side * 3), v(0.24, 0.16, 0.8), color, Fabric)
	end
end
-- Visor de carga: vidro com o conteúdo subindo; LED muda de cor quando enche.
local function gauge(k, x, z, color, material)
	k.add("Moldura", cf(x, 0, z), v(0.46, 1.24, 0.1), DARK, Metal)
	k.add("Carga", cf(x, -0.52, z + 0.05), v(0.3, 0.5, 0.06), color, material or Neon, nil, 0, { fill = { kind = "block", min = 0.05, max = 1.04 } })
	k.add("Vidro", cf(x, 0, z + 0.09), v(0.34, 1.08, 0.04), WHITE, Glass, nil, 0.7)
end
local function led(k, frame)
	k.add("LED", frame, v(0.14, 0.14, 0.06), hex("#7FD05A"), Neon, nil, 0, { role = "led" })
end

local packBuilders = {}

-- 1–5: mochila escolar de lona com aba, bolso e saco de dormir.
local CANVAS = { hex("#8B8F96"), hex("#6673CC"), hex("#A8472E"), hex("#E08A3C"), hex("#2F86C9") }
function packBuilders.canvas(k, info)
	-- Cada lona tem tecido próprio: a primeira compra precisa aparecer nas costas.
	local color = CANVAS[info.Index] or info.Color:Lerp(hex("#8A7A5C"), 0.25)
	local deep = color:Lerp(BLACK, 0.28)
	straps(k, deep)
	k.soft("Corpo", cf(0, -0.05, 0.42), v(1.55, 1.75, 0.82), color, Fabric, 0.16)
	k.soft("Aba", cf(0, 0.6, 0.5), v(1.62, 0.7, 0.9), deep, Fabric, 0.12)
	k.soft("Bolso", cf(0, -0.45, 0.9), v(1.05, 0.68, 0.3), deep, Fabric, 0.1)
	k.add("Correia", cf(0, 0.3, 0.97), v(0.2, 0.62, 0.06), hex("#5A3A22"), Fabric)
	k.add("Fivela", cf(0, 0.12, 1.02), v(0.3, 0.2, 0.06), BRASS, Metal)
	if info.Index >= 2 then
		k.add("Rolo", cf(0, 1.12, 0.45), v(1.7, 0.5, 0.5), BONE, Fabric, Cylinder)
		for _, side in ipairs({ -1, 1 }) do k.add("Cinta", cf(side * 0.5, 1.12, 0.45), v(0.12, 0.54, 0.54), hex("#5A3A22"), Fabric, Cylinder) end
	end
	if info.Index >= 3 then
		k.rod("Cantil", cf(0.96, -0.35, 0.42), 0.72, 0.42, STEEL, Metal)
		k.rod("Cantil", cf(0.96, 0.08, 0.42), 0.16, 0.26, hex("#D6402F"), Smooth)
	end
	if info.Index >= 4 then
		k.add("Lanterna", cf(-0.95, 0.06, 0.5), v(0.3, 0.42, 0.3), DARK, Metal)
		k.add("Luz", cf(-0.95, 0.02, 0.5), v(0.32, 0.22, 0.32), hex("#FFD27A"), Neon)
	end
	if info.Index >= 5 then
		k.rod("PaCabo", cf(0.5, 0.1, 0.93) * rot(0, 0, 32), 1.5, 0.11, WOOD, Enum.Material.Wood)
		k.add("Pa", cf(0.95, 0.82, 0.93) * rot(0, 0, 32 - 45 + 45), v(0.36, 0.44, 0.08), STEEL, Metal)
	end
	led(k, cf(0.6, -0.72, 0.84))
end

-- 6–12: casco rígido com visor central e dois tanques.
function packBuilders.shell(k, info)
	local color, deep = info.Color, info.Color:Lerp(BLACK, 0.4)
	straps(k, DARK)
	k.soft("Casco", cf(0, 0, 0.42), v(1.6, 1.9, 0.78), color, Smooth, 0.2)
	k.add("Quilha", cf(0, 0, 0.84), v(0.78, 1.62, 0.12), DARK, Metal)
	gauge(k, 0, 0.9, info.Color:Lerp(WHITE, 0.25))
	for _, side in ipairs({ -1, 1 }) do
		k.rod("Tanque", cf(side * 0.98, -0.1, 0.44), 1.3, 0.48, deep, Metal)
		k.rod("TampaTanque", cf(side * 0.98, 0.62, 0.44), 0.2, 0.38, BRASS, Metal)
		k.rod("CintaTanque", cf(side * 0.98, -0.1, 0.44), 0.14, 0.53, STEEL, Metal)
		k.add("Friso", cf(side * 0.56, 0, 0.82), v(0.08, 1.3, 0.08), deep, Smooth)
	end
	k.soft("Topo", cf(0, 1.0, 0.42), v(1.0, 0.24, 0.6), DARK, Metal, 0.07)
	if info.Index >= 9 then
		k.rod("Antena", cf(0.62, 1.42, 0.3) * rot(0, 0, -8), 0.9, 0.08, STEEL, Metal)
		k.add("PontaAntena", cf(0.68, 1.9, 0.3), v(0.18, 0.18, 0.18), hex("#FF5A45"), Neon, Ball, 0, { role = "blink" })
	end
	led(k, cf(0.6, -0.78, 0.85))
end

-- 13–20: mochila a jato, com asas dobradas e propulsores.
function packBuilders.jet(k, info)
	local color = info.Color
	local dark = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B < 0.35
	local paint, energy = dark and hex("#3B3556") or color, dark and hex("#A67CFF") or color:Lerp(WHITE, 0.3)
	straps(k, DARK)
	k.soft("Casco", cf(0, 0.05, 0.42), v(1.35, 1.8, 0.8), DARK, Metal, 0.16)
	k.soft("Carenagem", cf(0, 0.42, 0.62), v(1.12, 0.95, 0.7), paint, Smooth, 0.14)
	gauge(k, 0, 0.98, energy)
	for _, side in ipairs({ -1, 1 }) do
		k.rod("Turbina", cf(side * 0.9, 0.05, 0.5), 1.35, 0.64, paint, Smooth)
		k.rod("Bico", cf(side * 0.9, 0.86, 0.5), 0.34, 0.42, BRASS, Metal)
		k.rod("Anel", cf(side * 0.9, -0.42, 0.5), 0.16, 0.72, BRASS, Metal)
		k.rod("Bocal", cf(side * 0.9, -0.82, 0.5), 0.36, 0.5, DARK, Metal)
		k.rod("Chama", cf(side * 0.9, -1.02, 0.5), 0.1, 0.36, energy, Neon)
		k.add("Asa", cf(side * 1.42, 0.12, 0.44) * rot(0, 0, side * -32), v(0.7, 0.34, 0.12), paint, Smooth)
		if info.Index >= 16 then k.add("Asa", cf(side * 1.46, -0.3, 0.44) * rot(0, 0, side * -44), v(0.6, 0.26, 0.1), BRASS, Metal) end
	end
	k.add("Crista", cf(0, 1.06, 0.5), v(0.2, 0.34, 0.6), BRASS, Metal)
	if info.Index >= 18 then
		k.add("Gema", cf(0, 1.42, 0.5) * rot(45, 0, 45), v(0.3, 0.3, 0.3), energy, Neon, nil, 0, { role = "float" })
	end
	led(k, cf(0.42, -0.72, 0.84))
end

-- Vulkar: caldeira de basalto com janela de lava e chaminés.
function packBuilders.Vulkar(k, info)
	local rock, iron, lava = hex("#33272A"), hex("#7A3A24"), hex("#FF7A1F")
	straps(k, DARK)
	k.soft("Caldeira", cf(0, 0, 0.5), v(1.6, 1.8, 0.95), rock, Basalt, 0.2)
	for _, y in ipairs({ -0.62, 0.62 }) do k.add("Cinta", cf(0, y, 0.5), v(1.7, 0.18, 1.05), iron, Metal) end
	gauge(k, 0, 1.0, lava)
	for index = 1, info.Rank do
		local x = (index - (info.Rank + 1) / 2) * 0.55
		k.rod("Chamine", cf(x, 1.2, 0.4), 0.7, 0.34, iron, Metal)
		k.rod("Brasa", cf(x, 1.53, 0.4), 0.06, 0.25, lava, Neon)
	end
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, info.Rank do
			k.add("Fenda", cf(side * (0.5 + index % 2 * 0.12), 0.32 - index * 0.28, 0.985) * rot(0, 0, side * (30 - index * 34)), v(0.07, 0.34, 0.05), lava, Neon)
		end
		k.add("Pedra", cf(side * 0.88, -0.2, 0.45) * rot(15, 30 * side, 20), v(0.44, 0.62, 0.5), rock:Lerp(BLACK, 0.2), Basalt)
	end
	led(k, cf(0.56, -0.62, 1.04))
end

-- Cryon: cápsula de gelo com pinguins de neve no topo e cristais nas laterais.
function packBuilders.Cryon(k, info)
	local ice, steel, snow = hex("#A9E4F7"), hex("#2F6F93"), hex("#F7FBFD")
	straps(k, steel)
	k.soft("Casco", cf(0, -0.05, 0.4), v(1.5, 1.75, 0.7), steel, Metal, 0.16)
	k.soft("Gelo", cf(0, 0, 0.72), v(1.2, 1.4, 0.5), ice, Ice, 0.12)
	gauge(k, 0, 0.98, hex("#6FE9FF"))
	k.soft("Neve", cf(0, 0.92, 0.5), v(1.66, 0.34, 0.95), snow, Enum.Material.Snow, 0.1)
	k.add("Neve", cf(-0.4, 0.68, 0.95), v(0.36, 0.3, 0.14), snow, Enum.Material.Snow)
	k.add("Neve", cf(0.46, 0.72, 0.95), v(0.24, 0.2, 0.14), snow, Enum.Material.Snow)
	for _, side in ipairs({ -1, 1 }) do
		for index = 1, info.Rank + 1 do
			k.add("Cristal", cf(side * (0.82 + index % 2 * 0.1), 0.72 - index * 0.36, 0.5) * rot(0, 40, side * -(38 + index * 9)), v(0.24, 0.5 + index % 2 * 0.24, 0.24), ice:Lerp(WHITE, 0.3), Glass, nil, 0.08)
		end
	end
	led(k, cf(0.5, -0.76, 0.78))
end

-- Nebulon: portal de cristal com prisma flutuante.
function packBuilders.Nebulon(k, info)
	local shell, glow, gold = hex("#3D2C6B"), info.Color:Lerp(WHITE, 0.15), hex("#E9C46A")
	straps(k, hex("#1F1838"))
	k.soft("Placa", cf(0, 0, 0.3), v(1.55, 1.85, 0.5), shell, Smooth, 0.2)
	k.add("Fundo", cf(0, 0.1, 0.56) * rot(0, 0, 45), v(0.98, 0.98, 0.08), hex("#150F2B"), Smooth)
	for index = 0, 3 do -- moldura dourada em losango
		k.add("Moldura", cf(0, 0.1, 0.6) * rot(0, 0, 45 + index * 90) * cf(0, 0.52, 0), v(1.14, 0.12, 0.14), gold, Metal)
	end
	local center = cf(0, 0.1, 0.92)
	k.add("Prisma", center * rot(45, 35, 45), v(0.5, 0.5, 0.5), glow, Glass, nil, 0.3, { role = "float" })
	k.add("Nucleo", center, v(0.3, 0.3, 0.3), glow, Neon, Ball, 0, { role = "float", fill = { kind = "grow", min = 0.16, max = 0.44 } })
	for index = 1, info.Rank * 2 do
		local side = index % 2 == 0 and -1 or 1
		local level = math.ceil(index / 2)
		k.add("Cristal", cf(side * (0.72 + level * 0.1), 1.0 - level * 0.42, 0.36) * rot(0, 40, side * -(20 + level * 24)), v(0.24, 0.9 - level * 0.12, 0.24), level == 2 and gold or glow, level == 2 and Metal or Neon)
	end
	led(k, cf(0.5, -0.74, 0.57))
end

local CANVAS_FACE = { "cat", "corgi", "bunny", "axolotl", "panda" }
function GearModels.backpack(info)
	local k = kit()
	if info.Look and Characters.packs[info.Look] then
		Characters.pack(info.Look, k.sink)
		return k.parts
	end
	local builder = info.Planet and packBuilders[info.Planet]
		or info.Index <= 5 and packBuilders.canvas or info.Index <= 12 and packBuilders.shell or packBuilders.jet
	builder(k, info)
	if info.Planet then
		rider(k, info.Planet, info.Rank, cf(0, 1.36, 0.62), 0.98)
	elseif builder == packBuilders.canvas then
		-- Mochila escolar de bichinho: a aba vira a cara do pet.
		Characters.head(Characters.brush(k.sink, cf(0, 0.62, 0.62), 1.02), CANVAS_FACE[info.Index])
	else
		googly(k, cf(0, 1.06, 0.92), 1.16, info.Index % 4)
	end
	local specs = k.done()
	-- As lonas crescem com a carga (da mochilinha escolar à cargueira).
	if builder == packBuilders.canvas then
		local scale = 0.76 + 0.08 * info.Index
		for _, spec in ipairs(specs) do
			spec.size *= scale
			spec.cframe = spec.cframe.Rotation + spec.cframe.Position * scale
		end
	end
	return specs
end

-- Peças ovais: bloco com malha de esfera (Part Ball só faz esferas perfeitas).
function GearModels.dress(part, spec)
	if not spec.oval then return end
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

-- Modelo solto (sem soldas), para retratos: peças ancoradas em volta da origem.
function GearModels.assemble(specs)
	local model = Instance.new("Model")
	for _, spec in ipairs(specs) do
		local part = Instance.new("Part")
		part.Anchored = true
		part.Shape = spec.shape
		part.Size = spec.fill and spec.fill.kind == "block" and v(spec.size.X, spec.fill.max * 0.6, spec.size.Z) or spec.size
		part.CFrame = spec.fill and spec.fill.kind == "block" and spec.cframe * cf(0, spec.fill.max * 0.3, 0) or spec.cframe
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		GearModels.dress(part, spec)
		part.Parent = model
	end
	return model
end

return GearModels
