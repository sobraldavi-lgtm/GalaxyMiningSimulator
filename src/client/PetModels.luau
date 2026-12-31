-- Modelos 3D dos pets (só apresentação). Usado pelos companheiros no mundo
-- (Pets.client) e pelos retratos da interface (Portrait).
-- Animais que todo jogador de simulador reconhece, com desenho próprio deste
-- jogo: cabeça grande de cantos chanfrados, corpinho curto, olhos enormes.
-- Frente = -Z. Unidade: studs. Nenhuma peça colide, recebe toque ou clique.
--
-- Atenção: Part com Shape = Ball e medidas diferentes vira uma esfera da MENOR
-- medida. Formas ovais usam bloco + SpecialMesh Sphere (função `oval`).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

local Characters = require(script.Parent:WaitForChild("CharacterModels"))

local PetModels = {}

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE = hex("#1B1A20"), hex("#FFFDF8")
local PINK, BLUSH = hex("#F28CA6"), hex("#F7A3A3")
local GOLD = hex("#F2B632")
local Smooth, Neon, Metal, Fabric = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

-- Os que voam ou boiam (os demais andam no chão).
PetModels.Floaters = { phoenix = true, owl = true, capybara = true, dragon = true, cowrocket = true }

-- ---------- Peças ----------
local function kit(model)
	local k = { model = model, eyes = {}, motion = {}, effects = {} }
	function k.part(name, size, frame, color, material, shape)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = frame
		part.Color = color
		part.Material = material or Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end
	function k.oval(name, size, frame, color, material)
		local part = k.part(name, size, frame, color, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	function k.rod(name, length, width, frame, color, material) -- cilindro em pé
		return k.part(name, v(length, width, width), frame * rot(0, 0, 90), color, material, Enum.PartType.Cylinder)
	end
	-- Bloco de cantos chanfrados: três caixas cruzadas.
	function k.soft(name, size, frame, color, bevel, material)
		local b = bevel or math.min(size.X, size.Y, size.Z) * 0.16
		local first = k.part(name, v(size.X, size.Y - 2 * b, size.Z - 2 * b), frame, color, material)
		k.part(name, v(size.X - 2 * b, size.Y, size.Z - 2 * b), frame, color, material)
		k.part(name, v(size.X - 2 * b, size.Y - 2 * b, size.Z), frame, color, material)
		return first
	end
	-- Balanço em torno de uma dobradiça (cauda, asas). walk = só andando.
	function k.swing(parts, hinge, axis, amp, speed, phase, walk)
		for _, part in ipairs(parts) do
			k.motion[part] = { axis = axis, amp = amp, speed = speed, phase = phase or 0, center = hinge, walk = walk }
		end
	end
	-- Olhos: oval preto com dois brilhos. front = quadro no plano do rosto (-Z para fora).
	-- options: size, lid (cor da pálpebra: olhar sonolento), iris (cor em volta).
	function k.look(front, spread, options)
		options = options or {}
		local s = options.size or 1
		for _, side in ipairs({ -1, 1 }) do
			local eye = front * cf(side * spread, 0, 0)
			if options.iris then k.oval("Iris", v(0.5, 0.58, 0.1) * s, eye * cf(0, 0, 0.02), options.iris) end
			local pupil = k.oval("Olho", v(0.34, 0.48, 0.12) * s, eye * cf(0, 0, -0.02), INK)
			local shine = k.oval("Brilho", v(0.14, 0.17, 0.06) * s, eye * cf(-0.06 * s, 0.11 * s, -0.07 * s), WHITE)
			k.oval("Brilho", v(0.07, 0.08, 0.05) * s, eye * cf(0.07 * s, -0.11 * s, -0.06 * s), WHITE)
			table.insert(k.eyes, pupil)
			table.insert(k.eyes, shine)
			if options.lid then
				k.part("Palpebra", v(0.42, 0.24, 0.12) * s, eye * cf(0, 0.17 * s, -0.045 * s) * rot(0, 0, side * -4), options.lid)
			end
		end
	end
	function k.blush(front, spread, y, color)
		for _, side in ipairs({ -1, 1 }) do
			k.oval("Bochecha", v(0.26, 0.15, 0.05), front * cf(side * spread, y, 0), color or BLUSH)
		end
	end
	-- Sorriso em "w": dois tracinhos inclinados.
	function k.smile(front, y, width, color)
		for _, side in ipairs({ -1, 1 }) do
			k.part("Boca", v(width or 0.15, 0.045, 0.04), front * cf(side * (width or 0.15) * 0.45, y, -0.01) * rot(0, 0, side * 24), color or INK)
		end
	end
	-- Orelha pontuda: quadrado girado 45° meio enterrado na cabeça.
	function k.ear(at, size, color, inner, tilt)
		local frame = cf(at) * rot(0, 0, tilt or 0)
		k.part("Orelha", v(size, size, 0.26), frame * rot(0, 0, 45), color)
		if inner then k.part("OrelhaDentro", v(size * 0.58, size * 0.58, 0.06), frame * cf(0, -size * 0.04, -0.13) * rot(0, 0, 45), inner) end
	end
	function k.feet(y, spread, z, color, size)
		for _, side in ipairs({ -1, 1 }) do
			k.part("Foot", size or v(0.38, 0.42, 0.42), cf(side * spread, y, z), color)
		end
	end
	return k
end

-- Bicho de quatro patas: cabeça grande na frente, corpo curto atrás. Devolve a
-- peça raiz, o quadro do rosto (altura dos olhos) e a frente da cabeça.
local HEAD, BODY = v(0, 0.42, -0.28), v(0, -0.5, 0.32)
local function critter(k, spec)
	local size = spec.head or v(1.7, 1.42, 1.35)
	local root = k.soft("Cabeca", size, cf(HEAD), spec.fur, spec.bevel)
	local bodySize = spec.body or v(1.12, 0.86, 1.3)
	k.soft("Corpo", bodySize, cf(BODY), spec.coat or spec.fur)
	if spec.belly then
		k.part("Peito", v(bodySize.X * 0.62, bodySize.Y * 0.72, 0.1), cf(0, BODY.Y - 0.04, BODY.Z - bodySize.Z / 2 - 0.01), spec.belly)
	end
	local paws = spec.paws or spec.fur
	k.feet(-1.06, 0.34, -0.08, paws)
	k.feet(-1.06, 0.34, 0.72, paws)
	return root, cf(0, HEAD.Y + 0.02, HEAD.Z - size.Z / 2)
end

local builders = {}

-- ---------- Terra Nova ----------

-- Gato laranja rajado, rabo em pé.
function builders.cat(k)
	local fur, dark, light = hex("#F59B42"), hex("#D9722A"), hex("#FFF1DC")
	local root, front = critter(k, { fur = fur, belly = light, paws = light })
	k.look(front * cf(0, 0.06, 0), 0.4)
	k.soft("Focinho", v(0.62, 0.36, 0.2), front * cf(0, -0.34, -0.02), light, 0.07)
	k.part("Nariz", v(0.17, 0.1, 0.08), front * cf(0, -0.22, -0.13), PINK)
	k.smile(front * cf(0, 0, -0.12), -0.36, 0.14)
	k.blush(front, 0.62, -0.26)
	for index, x in ipairs({ -0.27, 0, 0.27 }) do -- listras da testa, a do meio mais comprida
		k.part("Listra", v(0.13, index == 2 and 0.36 or 0.24, 0.5), cf(x, 1.0, -0.82) , dark)
	end
	for _, side in ipairs({ -1, 1 }) do
		k.ear(v(side * 0.52, 1.14, -0.24), 0.62, fur, PINK, side * -10)
		for _, y in ipairs({ -0.27, -0.42 }) do
			k.part("Bigode", v(0.42, 0.035, 0.035), front * cf(side * 0.84, y, 0.06) * rot(0, side * 18, side * (y + 0.34) * 80), light)
		end
		k.part("Listra", v(0.05, 0.42, 0.16), cf(side * 0.57, -0.4, 0.3), dark)
		k.part("Listra", v(0.05, 0.34, 0.16), cf(side * 0.57, -0.4, 0.66), dark)
	end
	local base = k.part("Cauda", v(0.26, 0.3, 0.62), cf(0, -0.28, 1.12) * rot(-32, 0, 0), fur)
	local up = k.part("Cauda", v(0.26, 0.72, 0.26), cf(0, 0.2, 1.42) * rot(8, 0, 0), dark)
	local tip = k.part("Cauda", v(0.27, 0.28, 0.27), cf(0, 0.64, 1.48) * rot(8, 0, 0), light)
	k.swing({ base, up, tip }, v(0, -0.4, 0.9), Vector3.yAxis, 0.35, 2.6)
	return root
end

-- Corgi: orelhões, língua de fora e bumbum de coração.
function builders.corgi(k)
	local fur, light = hex("#E0934B"), hex("#FFF6E8")
	local root, front = critter(k, { fur = fur, belly = light, paws = light, body = v(1.16, 0.82, 1.55) })
	k.part("Faixa", v(0.36, 1.0, 0.06), front * cf(0, 0.22, -0.01), light)
	k.look(front * cf(0, 0.06, -0.02), 0.43)
	k.soft("Focinho", v(0.76, 0.46, 0.4), front * cf(0, -0.33, -0.1), light, 0.09)
	k.oval("Nariz", v(0.27, 0.19, 0.16), front * cf(0, -0.17, -0.3), INK)
	k.part("Lingua", v(0.24, 0.32, 0.07), front * cf(0.05, -0.58, -0.27) * rot(-8, 0, 0), PINK)
	k.blush(front, 0.66, -0.22)
	for _, side in ipairs({ -1, 1 }) do
		k.soft("Orelha", v(0.5, 0.84, 0.24), cf(side * 0.62, 1.3, -0.24) * rot(0, 0, side * -14), fur, 0.09)
		k.part("OrelhaDentro", v(0.26, 0.52, 0.06), cf(side * 0.61, 1.27, -0.37) * rot(0, 0, side * -14), PINK)
		k.oval("Bumbum", v(0.56, 0.56, 0.2), cf(side * 0.24, -0.46, 1.1), light)
	end
	local tail = k.oval("Cauda", v(0.36, 0.36, 0.36), cf(0, -0.12, 1.16), fur)
	k.swing({ tail }, v(0, -0.12, 0.95), Vector3.yAxis, 0.7, 9)
	return root
end

-- Coelho branco: uma orelha em pé, outra dobrada, dois dentões.
function builders.bunny(k)
	local fur, shade = hex("#FBF7F2"), hex("#E7DDE4")
	local root, front = critter(k, { fur = fur, belly = shade, body = v(1.05, 0.92, 1.12) })
	k.look(front * cf(0, 0.02, 0), 0.42)
	k.oval("Focinho", v(0.5, 0.32, 0.22), front * cf(0, -0.33, 0), shade)
	k.part("Nariz", v(0.17, 0.11, 0.08), front * cf(0, -0.23, -0.12), PINK)
	k.part("Dentes", v(0.2, 0.18, 0.05), front * cf(0, -0.52, -0.05), WHITE)
	k.part("RiscoDente", v(0.02, 0.18, 0.055), front * cf(0, -0.52, -0.052), shade)
	k.blush(front, 0.62, -0.24, PINK)
	k.soft("Orelha", v(0.42, 1.3, 0.26), cf(-0.38, 1.68, -0.2) * rot(0, 0, 7), fur, 0.09)
	k.part("OrelhaDentro", v(0.2, 0.95, 0.06), cf(-0.38, 1.68, -0.34) * rot(0, 0, 7), PINK)
	k.soft("Orelha", v(0.42, 0.72, 0.26), cf(0.42, 1.4, -0.2) * rot(0, 0, -10), fur, 0.09)
	k.soft("Orelha", v(0.4, 0.66, 0.24), cf(0.66, 1.6, -0.36) * rot(20, 0, -118), fur, 0.08)
	local tail = k.oval("Cauda", v(0.52, 0.52, 0.52), cf(0, -0.38, 1.02), WHITE)
	k.swing({ tail }, v(0, -0.38, 0.8), Vector3.yAxis, 0.3, 7)
	return root
end

-- Axolote rosa: cabeça larga, seis brânquias e sorrisão.
function builders.axolotl(k)
	local skin, gill, belly = hex("#F9A9C4"), hex("#E0557F"), hex("#FFDCE6")
	local root, front = critter(k, { fur = skin, belly = belly, head = v(1.95, 1.22, 1.25), body = v(0.98, 0.72, 1.35) })
	k.look(front * cf(0, 0.02, 0), 0.62, { size = 0.86 })
	k.part("Boca", v(0.62, 0.05, 0.05), front * cf(0, -0.24, 0), hex("#A8385A"))
	for _, side in ipairs({ -1, 1 }) do
		k.part("Boca", v(0.18, 0.05, 0.05), front * cf(side * 0.37, -0.19, 0) * rot(0, 0, side * 42), hex("#A8385A"))
		for index, spec in ipairs({ { 0.96, 44 }, { 0.6, 14 }, { 0.22, -16 } }) do
			local frame = cf(side * 0.92, spec[1], -0.1 + index * 0.05) * rot(0, side * -18, side * spec[2])
			local stalk = k.part("Branquia", v(0.66, 0.17, 0.17), frame * cf(side * 0.3, 0, 0), gill)
			local tuft = k.part("Branquia", v(0.3, 0.36, 0.14), frame * cf(side * 0.6, 0, 0) * rot(0, 0, 45), hex("#F27FA2"))
			k.swing({ stalk, tuft }, frame.Position, Vector3.zAxis, 0.1, 2.4, index * 0.8)
		end
	end
	k.blush(front, 0.86, -0.24, hex("#F0799B"))
	for index, z in ipairs({ -0.5, -0.1 }) do k.oval("Pinta", v(0.18, 0.06, 0.18), cf(index == 1 and -0.3 or 0.34, 1.03, z), gill) end
	local tail = k.part("Cauda", v(0.2, 0.42, 0.9), cf(0, -0.44, 1.35), skin)
	local fin = k.part("Barbatana", v(0.08, 0.74, 0.95), cf(0, -0.38, 1.42), hex("#F7C3D4"))
	k.swing({ tail, fin }, v(0, -0.44, 0.95), Vector3.yAxis, 0.4, 3.2)
	return root
end

-- Panda mastigando bambu.
function builders.panda(k)
	local fur, black = hex("#FAF7F0"), hex("#2B2A31")
	local root, front = critter(k, { fur = fur, coat = fur, paws = black, body = v(1.3, 0.98, 1.3), head = v(1.8, 1.45, 1.35) })
	k.part("Faixa", v(1.34, 0.72, 0.5), cf(0, -0.42, -0.02), black)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Mancha", v(0.56, 0.68, 0.1), front * cf(side * 0.43, 0.0, 0.0) * rot(0, 0, side * 24), black)
		k.oval("Orelha", v(0.58, 0.58, 0.36), cf(side * 0.68, 1.16, -0.2), black)
	end
	k.look(front * cf(0, 0.05, -0.05), 0.4, { size = 0.84, iris = WHITE })
	k.oval("Focinho", v(0.56, 0.38, 0.2), front * cf(0, -0.36, 0), hex("#EFE8DC"))
	k.oval("Nariz", v(0.22, 0.14, 0.12), front * cf(0, -0.27, -0.1), INK)
	k.rod("Bambu", 1.0, 0.15, front * cf(0.12, -0.5, -0.1) * rot(0, 0, 66), hex("#7DB548"))
	k.rod("NoBambu", 0.07, 0.19, front * cf(-0.02, -0.55, -0.1) * rot(0, 0, 66), hex("#5C8F33"))
	for index = 0, 1 do
		k.part("Folha", v(0.4, 0.15, 0.03), front * cf(0.7, -0.24 + index * 0.2, -0.1) * rot(0, 0, 20 + index * 45), hex("#8FCB57"))
	end
	local tail = k.oval("Cauda", v(0.4, 0.4, 0.34), cf(0, -0.3, 1.04), black)
	k.swing({ tail }, v(0, -0.3, 0.9), Vector3.yAxis, 0.25, 5)
	return root
end

-- Unicórnio: chifre dourado em espiral e crina de três cores.
function builders.unicorn(k)
	local fur, hoof = hex("#FFF9FC"), hex("#C9A6E8")
	local mane = { hex("#FF8FC7"), hex("#A98BF0"), hex("#6FC8F2") }
	local root, front = critter(k, { fur = fur, paws = hoof, head = v(1.5, 1.4, 1.35) })
	k.look(front * cf(0, 0.1, 0), 0.4, { size = 0.95 })
	k.soft("Focinho", v(0.98, 0.5, 0.42), front * cf(0, -0.38, -0.1), hex("#FFE3EE"), 0.1)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Narina", v(0.09, 0.12, 0.05), front * cf(side * 0.2, -0.3, -0.31), hex("#D98BAA"))
		k.ear(v(side * 0.5, 1.14, -0.1), 0.46, fur, PINK, side * -12)
	end
	k.smile(front * cf(0, 0, -0.3), -0.49, 0.13, hex("#B9607F"))
	k.blush(front, 0.58, -0.12, PINK)
	for index, spec in ipairs({ { 0.34, 0 }, { 0.26, 0.24 }, { 0.18, 0.46 }, { 0.1, 0.66 } }) do
		k.rod("Chifre", 0.26, spec[1], cf(0, 1.24, -0.72) * rot(-22, index * 30, 0) * cf(0, spec[2], 0), index % 2 == 1 and GOLD or hex("#FFD978"), Metal)
	end
	for index, spec in ipairs({ { 1.2, -0.42, 0.5 }, { 1.12, 0.02, 0.56 }, { 0.72, 0.38, 0.54 }, { 0.22, 0.52, 0.48 }, { -0.14, 0.62, 0.4 } }) do
		k.soft("Crina", v(0.4, spec[3], spec[3]), cf((index % 2 == 0 and 0.09 or -0.05), spec[1], spec[2]) * rot(20 * index, 0, 0), mane[(index - 1) % 3 + 1], 0.09)
	end
	k.soft("Franja", v(0.46, 0.3, 0.2), front * cf(-0.3, 0.58, -0.04) * rot(0, 0, 24), mane[1], 0.07)
	local tail = {}
	for index = 1, 3 do
		table.insert(tail, k.soft("Cauda", v(0.34, 0.6, 0.34), cf((index - 2) * 0.17, -0.5 - index * 0.05, 1.16 + index * 0.05) * rot(-26, 0, (index - 2) * 12), mane[index], 0.08))
	end
	k.swing(tail, v(0, -0.2, 0.95), Vector3.yAxis, 0.3, 2.4)
	return root
end

-- ---------- Vulkar ----------

-- Dinossauro bípede: bocão, bracinhos e placas laranja nas costas.
function builders.dino(k)
	local skin, belly, plate = hex("#6CBF5A"), hex("#F3E6A9"), hex("#F2762E")
	local root = k.soft("Cabeca", v(1.42, 1.0, 1.5), cf(0, 0.7, -0.3), skin)
	k.soft("Corpo", v(1.25, 1.35, 1.1), cf(0, -0.4, 0.2), skin)
	k.soft("Barriga", v(0.82, 1.0, 0.2), cf(0, -0.45, -0.34), belly, 0.07)
	k.soft("Mandibula", v(1.18, 0.3, 1.2), cf(0, 0.13, -0.34), hex("#58A648"), 0.08)
	local front = cf(0, 0.82, -1.05)
	k.look(front, 0.42)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Narina", v(0.1, 0.08, 0.05), front * cf(side * 0.16, -0.3, 0), hex("#3E7A33"))
		for index = 0, 1 do
			k.part("Dente", v(0.13, 0.13, 0.1), front * cf(side * (0.2 + index * 0.26), -0.55, 0.06) * rot(0, 0, 45), WHITE)
		end
		local arm = k.part("Braco", v(0.2, 0.2, 0.46), cf(side * 0.62, -0.22, -0.42) * rot(18, side * -14, 0), hex("#58A648"))
		k.swing({ arm }, v(side * 0.62, -0.2, -0.2), Vector3.xAxis, 0.3, 8, side)
	end
	k.blush(front, 0.6, -0.26, hex("#F0A06A"))
	for index, spec in ipairs({ { 1.26, -0.32, 0.36 }, { 1.14, 0.26, 0.46 }, { 0.42, 0.74, 0.52 }, { -0.2, 0.86, 0.46 } }) do
		k.part("Placa", v(0.16, spec[3], spec[3]), cf(0, spec[1], spec[2]) * rot(45 + index * 4, 0, 0), plate)
	end
	local tail = k.soft("Cauda", v(0.7, 0.56, 0.8), cf(0, -0.72, 1.0), skin)
	local tip = k.part("Cauda", v(0.36, 0.34, 0.7), cf(0, -0.78, 1.6), skin)
	k.swing({ tail, tip }, v(0, -0.7, 0.7), Vector3.yAxis, 0.25, 3.4)
	k.feet(-1.2, 0.36, 0.05, hex("#58A648"), v(0.48, 0.32, 0.64))
	return root
end

-- Cérbero filhote: três cabeças, cada uma com um humor.
function builders.cerberus(k)
	local fur, inner, lava = hex("#3A2F3D"), hex("#F2762E"), hex("#FF7A2A")
	local root
	for index, spec in ipairs({ { 0, 0.62, -0.42, 1, 0 }, { -0.98, 0.34, -0.12, 0.78, 14 }, { 0.98, 0.34, -0.12, 0.78, -14 } }) do
		local s = spec[4]
		local head = cf(spec[1], spec[2], spec[3]) * rot(0, spec[5], spec[5] * -0.5)
		local part = k.soft("Cabeca", v(1.12, 1.0, 0.98) * s, head, fur)
		root = root or part
		local front = head * cf(0, 0.04, -0.49 * s)
		k.look(front * cf(0, 0.08 * s, 0), 0.27 * s, { size = 0.68 * s, iris = hex("#FFC23D"), lid = index == 2 and fur or nil })
		k.soft("Focinho", v(0.52, 0.3, 0.28) * s, front * cf(0, -0.27 * s, -0.08 * s), hex("#57475A"), 0.06)
		k.oval("Nariz", v(0.18, 0.13, 0.1) * s, front * cf(0, -0.17 * s, -0.23 * s), INK)
		if index == 3 then k.part("Lingua", v(0.17, 0.24, 0.05), front * cf(0.04, -0.38, -0.12), PINK) end
		if index == 1 then
			for _, side in ipairs({ -1, 1 }) do
				k.part("Dente", v(0.09, 0.09, 0.06), front * cf(side * 0.16, -0.42, -0.18) * rot(0, 0, 45), WHITE)
			end
		end
		for _, side in ipairs({ -1, 1 }) do
			local ear = head * cf(side * 0.36 * s, 0.56 * s, 0.05) * rot(0, 0, side * -14 + 45)
			k.part("Orelha", v(0.4, 0.4, 0.2) * s, ear, fur)
			k.part("OrelhaDentro", v(0.22, 0.22, 0.05) * s, ear * cf(0, 0, -0.1 * s), inner)
		end
	end
	k.soft("Corpo", v(1.35, 0.9, 1.35), cf(0, -0.5, 0.36), fur)
	k.part("Coleira", v(1.4, 0.16, 0.5), cf(0, -0.16, -0.05), hex("#C2412D"))
	for _, side in ipairs({ -1, 1 }) do
		k.part("Cravo", v(0.15, 0.15, 0.15), cf(side * 0.4, -0.16, -0.32) * rot(45, 45, 0), hex("#D8DADD"), Metal)
		for index = 0, 1 do
			k.part("Fenda", v(0.05, 0.1, 0.46), cf(side * 0.68, -0.44 - index * 0.2, 0.3 + index * 0.3) * rot(20 - index * 44, 0, 0), lava, Neon)
		end
	end
	local tail = k.part("Cauda", v(0.22, 0.22, 0.7), cf(0, -0.1, 1.2) * rot(-38, 0, 0), fur)
	local flame = k.part("Cauda", v(0.3, 0.3, 0.3), cf(0, 0.2, 1.52) * rot(45, 0, 45), lava, Neon)
	k.swing({ tail, flame }, v(0, -0.3, 0.95), Vector3.yAxis, 0.4, 6)
	k.feet(-1.08, 0.42, -0.04, hex("#57475A"))
	k.feet(-1.08, 0.42, 0.78, hex("#57475A"))
	return root
end

-- Fênix: passarinho em degradê vermelho → ouro, topete e cauda de chamas.
function builders.phoenix(k)
	local red, orange, gold = hex("#E8432B"), hex("#F7852A"), hex("#FFC93C")
	local root = k.soft("Corpo", v(1.45, 1.4, 1.35), cf(0, 0, 0), red)
	k.soft("Barriga", v(0.95, 0.85, 0.2), cf(0, -0.24, -0.62), gold, 0.08)
	local front = cf(0, 0.2, -0.675)
	k.look(front, 0.38)
	k.part("Bico", v(0.3, 0.3, 0.3), front * cf(0, -0.22, -0.02) * rot(45, 0, 0) * rot(0, 0, 0), gold)
	k.part("Bico", v(0.22, 0.1, 0.24), front * cf(0, -0.36, -0.03), orange)
	k.blush(front, 0.58, -0.24, orange)
	for index, spec in ipairs({ { -0.26, 0.5, 20 }, { 0, 0.78, 0 }, { 0.26, 0.5, -20 } }) do
		k.part("Topete", v(0.2, spec[2], 0.2), cf(spec[1], 0.72 + spec[2] / 2, -0.12) * rot(10, 45, spec[3]), index == 2 and gold or orange)
	end
	for _, side in ipairs({ -1, 1 }) do
		local parts = {}
		for index, spec in ipairs({ { 0.5, 0.95, red }, { 0.86, 0.75, orange }, { 1.18, 0.5, gold } }) do
			table.insert(parts, k.soft("Asa", v(0.42, spec[2], 0.2), cf(side * (0.42 + spec[1]), 0.14 - index * 0.04, 0.14) * rot(0, 0, side * (18 + index * 8)), spec[3], 0.06))
		end
		k.swing(parts, v(side * 0.68, 0.3, 0.14), Vector3.zAxis, side * 0.5, 6)
		k.part("Garra", v(0.22, 0.18, 0.3), cf(side * 0.28, -0.76, -0.1), gold)
	end
	local tail = {}
	for index, spec in ipairs({ { -0.36, 0.95, orange, 20 }, { 0, 1.3, red, 0 }, { 0.36, 0.95, orange, -20 } }) do
		local plume = cf(spec[1] * 0.6, -0.35, 0.62) * rot(24, spec[4], 0)
		table.insert(tail, k.part("Cauda", v(0.26, 0.14, spec[2]), plume * cf(0, 0, spec[2] / 2), spec[3]))
		table.insert(tail, k.part("Cauda", v(0.3, 0.15, 0.3), plume * cf(0, 0, spec[2]) * rot(0, 45, 0), gold, Neon))
	end
	k.swing(tail, v(0, -0.3, 0.6), Vector3.xAxis, 0.16, 2.6)
	return root
end

-- ---------- Cryon ----------

-- Pinguim de gorro de lã.
function builders.penguin(k)
	local navy, belly, orange, wool = hex("#2F3E5C"), hex("#FBFAF5"), hex("#F79A2B"), hex("#D6402F")
	local root = k.soft("Corpo", v(1.5, 1.9, 1.35), cf(0, 0, 0), navy)
	k.soft("Barriga", v(1.08, 1.02, 0.2), cf(0, -0.38, -0.62), belly, 0.09)
	local front = cf(0, 0.36, -0.675)
	for _, side in ipairs({ -1, 1 }) do k.oval("Rosto", v(0.68, 0.74, 0.14), front * cf(side * 0.31, 0, 0), belly) end
	k.look(front * cf(0, 0, -0.05), 0.33, { size = 0.92 })
	k.part("Bico", v(0.34, 0.16, 0.36), front * cf(0, -0.2, -0.14), orange)
	k.part("Bico", v(0.26, 0.09, 0.26), front * cf(0, -0.31, -0.09), hex("#D97E17"))
	k.blush(front, 0.58, -0.24)
	k.soft("Gorro", v(1.44, 0.5, 1.3), cf(0, 1.06, 0), wool, 0.14, Fabric)
	k.part("BarraGorro", v(1.6, 0.26, 1.46), cf(0, 0.84, 0), belly, Fabric)
	k.oval("Pompom", v(0.46, 0.46, 0.46), cf(0.05, 1.46, 0.02), belly, Fabric)
	for _, side in ipairs({ -1, 1 }) do
		local wing = k.soft("Nadadeira", v(0.2, 1.0, 0.56), cf(side * 0.84, -0.16, 0.04) * rot(0, 0, side * 14), navy, 0.05)
		k.swing({ wing }, v(side * 0.74, 0.3, 0.04), Vector3.zAxis, side * 0.28, 5)
	end
	k.feet(-1.02, 0.36, -0.16, orange, v(0.5, 0.2, 0.62))
	return root
end

-- Urso-polar de cachecol.
function builders.bear(k)
	local fur, shade, scarf = hex("#F4F8FB"), hex("#D5E2EC"), hex("#2F8FA8")
	local root, front = critter(k, { fur = fur, belly = shade, head = v(1.8, 1.42, 1.3), body = v(1.4, 1.02, 1.42) })
	k.look(front * cf(0, 0.1, 0), 0.44, { size = 0.84 })
	k.soft("Focinho", v(0.82, 0.5, 0.42), front * cf(0, -0.32, -0.12), shade, 0.1)
	k.oval("Nariz", v(0.32, 0.22, 0.16), front * cf(0, -0.17, -0.34), INK)
	k.smile(front * cf(0, 0, -0.33), -0.42, 0.15)
	k.blush(front, 0.7, -0.18)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Orelha", v(0.52, 0.52, 0.32), cf(side * 0.68, 1.12, -0.2), fur)
		k.oval("OrelhaDentro", v(0.3, 0.3, 0.1), cf(side * 0.68, 1.12, -0.36), hex("#A9C3D6"))
	end
	k.soft("Cachecol", v(1.34, 0.34, 1.12), cf(0, -0.28, 0.04), scarf, 0.08, Fabric)
	k.part("Cachecol", v(0.36, 0.7, 0.12), cf(0.38, -0.6, -0.5) * rot(-6, 0, 6), scarf, Fabric)
	k.part("FranjaCachecol", v(0.37, 0.12, 0.13), cf(0.41, -0.84, -0.53) * rot(-6, 0, 6), hex("#F2D36B"), Fabric)
	local tail = k.oval("Cauda", v(0.36, 0.36, 0.3), cf(0, -0.28, 1.12), fur)
	k.swing({ tail }, v(0, -0.28, 0.95), Vector3.yAxis, 0.3, 5)
	return root
end

-- Raposa boreal: cinco caudas com as pontas nas cores da aurora.
function builders.fox(k)
	local fur, deep = hex("#EAF7F6"), hex("#5FC7BC")
	local root, front = critter(k, { fur = fur, belly = WHITE, paws = deep, head = v(1.7, 1.3, 1.25) })
	k.look(front * cf(0, 0.06, 0), 0.43, { iris = hex("#A7F0DF"), size = 0.86 })
	for _, side in ipairs({ -1, 1 }) do
		k.soft("Bochechao", v(0.52, 0.44, 0.16), front * cf(side * 0.52, -0.4, 0.04) * rot(0, 0, side * 18), WHITE, 0.06)
		k.ear(v(side * 0.54, 1.14, -0.22), 0.74, fur, deep, side * -10)
		k.part("Marca", v(0.1, 0.24, 0.05), front * cf(side * 0.2, 0.46, 0) * rot(0, 0, side * -28), deep)
	end
	k.soft("Focinho", v(0.46, 0.3, 0.34), front * cf(0, -0.34, -0.1), WHITE, 0.07)
	k.oval("Nariz", v(0.18, 0.13, 0.11), front * cf(0, -0.24, -0.28), INK)
	local tips = { hex("#7CE8B5"), hex("#6CD3E8"), hex("#A58BF2"), hex("#6CD3E8"), hex("#7CE8B5") }
	for index = 1, 5 do
		local spread = (index - 3) * 27
		local base = cf(0, -0.3, 0.95) * rot(0, 0, spread) * rot(-28 + math.abs(index - 3) * 5, 0, 0)
		local stem = k.soft("Cauda", v(0.36, 1.0, 0.36), base * cf(0, 0.62, 0.1), fur, 0.09)
		local tip = k.part("Cauda", v(0.32, 0.32, 0.32), base * cf(0, 1.2, 0.1) * rot(0, 45, 45), tips[index])
		k.swing({ stem, tip }, v(0, -0.3, 0.95), Vector3.zAxis, 0.1, 1.9, index * 0.7)
	end
	return root
end

-- ---------- Nebulon ----------

-- Coruja de olhos enormes, peito estrelado.
function builders.owl(k)
	local plum, light, orange = hex("#7B56B8"), hex("#E9D8FF"), hex("#F7A733")
	local root = k.soft("Corpo", v(1.6, 1.75, 1.3), cf(0, 0, 0), plum)
	k.soft("Barriga", v(1.08, 0.8, 0.2), cf(0, -0.42, -0.6), light, 0.09)
	local front = cf(0, 0.34, -0.66)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Disco", v(0.82, 0.82, 0.14), front * cf(side * 0.37, 0, 0), light)
		k.ear(v(side * 0.56, 0.98, -0.2), 0.5, hex("#5F3F96"), nil, side * -20)
		local wing = k.soft("Asa", v(0.24, 1.15, 0.9), cf(side * 0.88, -0.12, 0.08) * rot(0, 0, side * 9), hex("#5F3F96"), 0.07)
		k.swing({ wing }, v(side * 0.78, 0.42, 0.08), Vector3.zAxis, side * 0.4, 5)
		k.part("Garra", v(0.3, 0.16, 0.36), cf(side * 0.32, -0.92, -0.2), orange)
	end
	k.look(front * cf(0, 0, -0.05), 0.36, { iris = GOLD, size = 1.05 })
	k.part("Bico", v(0.24, 0.24, 0.2), front * cf(0, -0.26, -0.06) * rot(0, 0, 45), orange)
	for _, spec in ipairs({ { -0.3, -0.24 }, { 0.02, -0.44 }, { 0.32, -0.26 }, { -0.2, -0.62 }, { 0.22, -0.64 } }) do
		k.part("Estrela", v(0.12, 0.12, 0.03), cf(spec[1], spec[2], -0.71) * rot(0, 0, 45), hex("#9C74E0"))
	end
	local tail = k.soft("Cauda", v(0.7, 0.18, 0.6), cf(0, -0.7, 0.8) * rot(22, 0, 0), hex("#5F3F96"), 0.05)
	k.swing({ tail }, v(0, -0.6, 0.6), Vector3.xAxis, 0.15, 2.4)
	return root
end

-- Capivara: calma absoluta, boia de piscina e uma tangerina na cabeça.
function builders.capybara(k)
	local fur, dark = hex("#A9754A"), hex("#7E5232")
	local root = k.soft("Cabeca", v(1.3, 1.15, 1.25), cf(0, 0.56, -0.3), fur)
	k.soft("Focinho", v(1.1, 0.82, 0.62), cf(0, 0.44, -1.06), fur, 0.14)
	k.soft("Nariz", v(0.72, 0.34, 0.12), cf(0, 0.66, -1.36), dark, 0.05)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Narina", v(0.12, 0.13, 0.05), cf(side * 0.17, 0.67, -1.43), INK)
		k.oval("Orelha", v(0.32, 0.34, 0.2), cf(side * 0.54, 1.18, 0.02), dark)
		table.insert(k.eyes, k.oval("Olho", v(0.12, 0.36, 0.34), cf(side * 0.66, 0.76, -0.62), INK))
		k.oval("Brilho", v(0.06, 0.12, 0.12), cf(side * 0.71, 0.82, -0.7), WHITE)
		k.part("Palpebra", v(0.16, 0.14, 0.44), cf(side * 0.665, 0.95, -0.62), dark)
		k.oval("Bochecha", v(0.05, 0.16, 0.26), cf(side * 0.56, 0.38, -1.0), BLUSH)
		k.part("Foot", v(0.34, 0.3, 0.44), cf(side * 0.4, -0.78, -0.45), dark)
	end
	k.part("Boca", v(0.4, 0.045, 0.04), cf(0, 0.28, -1.38), INK)
	k.soft("Corpo", v(1.35, 1.2, 1.7), cf(0, -0.32, 0.42), fur)
	k.oval("Tangerina", v(0.5, 0.42, 0.5), cf(0.06, 1.32, -0.3), hex("#F7902B"))
	k.part("FolhaTangerina", v(0.28, 0.04, 0.14), cf(0.18, 1.55, -0.3) * rot(0, 20, 18), hex("#6CB043"))
	-- Boia: oito gomos em volta do corpo, alternando as cores.
	for index = 0, 9 do
		local angle = index / 10 * math.pi * 2
		k.soft("Boia", v(0.62, 0.46, 0.46), cf(math.cos(angle) * 1.12, -0.42, 0.42 + math.sin(angle) * 1.22) * CFrame.Angles(0, -angle + math.pi / 2, 0),
			index % 2 == 0 and hex("#FF6FA5") or WHITE, 0.11)
	end
	return root
end

-- Dragão galáctico: asas de noite estrelada, chifres e barriga dourados.
function builders.dragon(k)
	local skin, deep, gold, wingColor = hex("#5B3FA8"), hex("#3B2879"), GOLD, hex("#8E6BE8")
	local root, front = critter(k, { fur = skin, paws = deep, head = v(1.6, 1.3, 1.35), body = v(1.25, 1.0, 1.45) })
	k.look(front * cf(0, 0.12, 0), 0.42, { iris = hex("#FFE08A"), size = 0.92 })
	k.soft("Focinho", v(1.0, 0.5, 0.46), front * cf(0, -0.32, -0.12), skin, 0.1)
	k.soft("Barriga", v(0.84, 0.76, 0.18), cf(0, -0.52, -0.42), hex("#FFE3A0"), 0.06)
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Narina", v(0.11, 0.09, 0.05), front * cf(side * 0.2, -0.22, -0.36), deep)
		k.part("Dente", v(0.12, 0.12, 0.07), front * cf(side * 0.32, -0.56, -0.28) * rot(0, 0, 45), WHITE)
		k.rod("Chifre", 0.5, 0.3, cf(side * 0.5, 1.22, 0.05) * rot(30, 0, side * -16), gold)
		k.rod("Chifre", 0.36, 0.19, cf(side * 0.6, 1.52, 0.26) * rot(48, 0, side * -10), hex("#FFD978"))
		-- Asa: braço e duas membranas em degraus.
		local hinge = v(side * 0.55, -0.1, 0.45)
		local base = cf(hinge) * rot(0, side * -16, side * 26)
		local arm = k.part("Asa", v(1.5, 0.16, 0.18), base * cf(side * 0.72, 0.42, 0), deep)
		local inner = k.part("Asa", v(0.72, 0.86, 0.09), base * cf(side * 0.42, 0.02, 0.02), wingColor)
		local middle = k.part("Asa", v(0.46, 0.62, 0.09), base * cf(side * 0.98, 0.13, 0.02), wingColor)
		local outer = k.part("Asa", v(0.28, 0.36, 0.09), base * cf(side * 1.33, 0.25, 0.02), wingColor)
		local star = k.part("Estrela", v(0.15, 0.15, 0.12), base * cf(side * 0.46, 0.04, 0.02) * rot(0, 0, 45), hex("#FFF3C4"), Neon)
		local star2 = k.part("Estrela", v(0.1, 0.1, 0.12), base * cf(side * 0.98, 0.16, 0.02) * rot(0, 0, 45), hex("#FFF3C4"), Neon)
		k.swing({ arm, inner, middle, outer, star, star2 }, hinge, Vector3.zAxis, side * 0.4, 4)
	end
	for index, spec in ipairs({ { 1.12, -0.3, 0.34 }, { 1.02, 0.18, 0.4 }, { 0.12, 0.62, 0.42 }, { 0.04, 1.0, 0.36 } }) do
		k.part("Espinho", v(0.15, spec[3], spec[3]), cf(0, spec[1], spec[2]) * rot(45 + index * 3, 0, 0), gold)
	end
	local tail = k.soft("Cauda", v(0.52, 0.46, 0.8), cf(0, -0.56, 1.32), skin, 0.1)
	local thin = k.part("Cauda", v(0.3, 0.28, 0.66), cf(0, -0.5, 1.9) * rot(-14, 0, 0), skin)
	local tip = k.part("Cauda", v(0.42, 0.12, 0.42), cf(0, -0.4, 2.26) * rot(0, 45, 0), gold)
	k.swing({ tail, thin, tip }, v(0, -0.5, 1.0), Vector3.yAxis, 0.3, 2.2)
	return root
end

-- ---------- Brainrot ----------
-- Desenhados com o pincel de BrainrotModels (frente em +Z, por isso o giro de 180°).
local FLIP = rot(0, 180, 0)
local function gaze(k, b, x, y, z, spread, size, turn)
	k.look(b.frame(x, y, z, turn) * FLIP, spread * b.scale, { size = size * 2 * b.scale, iris = WHITE })
end
local function brainrot(k, scale)
	local recent = {}
	local b = Characters.brush(function(name, size, frame, color, material, shape, extra)
		local part = extra and extra.oval and k.oval(name, size, frame, color, material) or k.part(name, size, frame, color, material, shape)
		if extra and extra.transparency then part.Transparency = extra.transparency end
		table.insert(recent, part)
		return part
	end, FLIP, scale or 1)
	b.eyes = false -- os olhos dos pets piscam: vêm de k.look
	-- Peças criadas desde a última chamada (para animar juntas).
	function b.take()
		local list = recent
		recent = {}
		return list
	end
	function b.child(x, y, z, turn, s)
		local child = Characters.brush(b.sink, b.frame(x, y, z, turn), b.scale * (s or 1))
		child.eyes = false
		return child
	end
	function b.at3(x, y, z) return b.frame(x, y, z).Position end
	-- Cabeça de personagem com olhos que piscam.
	function b.head(look, x, y, z, s)
		local child, e = b.child(x, y, z, nil, s), Characters.eyes[look]
		Characters.heads[look](child)
		gaze(k, child, e[1], e[2], e[3], e[4], e[5])
		return child
	end
	return b
end

-- Pombolini Tenisini: pombo de peito estufado, corrente de ouro e tênis de marca nenhuma.
function builders.pigeon(k)
	local b = brainrot(k)
	local plume, dark = hex("#8C93A8"), hex("#565D73")
	local root = b.soft("Corpo", { 0, -0.12, -0.08 }, { 1.35, 1.2, 1.35 }, plume, nil, 0.22)
	b.oval("Peito", { 0, -0.06, 0.5 }, { 1.12, 1.12, 0.5 }, hex("#C9CEDC"))
	for index = -2, 2 do b.box("Corrente", { index * 0.19, 0.24 - (4 - index * index) * 0.05, 0.72 }, { 0.17, 0.17, 0.1 }, GOLD, rot(0, 0, 45), Metal) end
	local head = b.child(0, 1.06, 0.18, nil, 1.12)
	Characters.heads.pigeon(head)
	gaze(k, head, 0, 0.1, 0.46, 0.25, 0.42)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Perna", { side * 0.32, -0.86, 0 }, 0.44, 0.12, hex("#F0808A"))
		b.shoe({ side * 0.34, -1.5, 0.12 }, side < 0 and hex("#E2453C") or hex("#3F6FE0"), 0.98)
		b.take()
		b.soft("Asa", { side * 0.78, -0.08, -0.12 }, { 0.24, 0.9, 1.1 }, dark, rot(0, 0, side * 6), 0.07)
		b.box("AsaFaixa", { side * 0.89, -0.2, -0.3 }, { 0.08, 0.7, 0.14 }, INK, rot(12, 0, side * 6))
		b.box("AsaFaixa", { side * 0.89, -0.2, -0.54 }, { 0.08, 0.6, 0.12 }, INK, rot(12, 0, side * 6))
		k.swing(b.take(), b.at3(side * 0.7, 0.3, -0.1), Vector3.zAxis, side * -0.4, 7)
	end
	for index = -1, 1 do b.soft("Cauda", { index * 0.26, -0.24, -1.02 }, { 0.34, 0.14, 0.72 }, index == 0 and plume or dark, rot(18, index * -16, 0), 0.04) end
	k.swing(b.take(), b.at3(0, -0.2, -0.7), Vector3.xAxis, 0.16, 5)
	return root
end

-- Sapoleone Torradini: sapo-general que mora numa torradeira de quatro patas.
function builders.toaster(k)
	local b = brainrot(k)
	local cream, frog = hex("#F6ECD6"), hex("#6CC24A")
	local root = b.soft("Torradeira", { 0, -0.42, 0 }, { 1.8, 1.05, 1.3 }, cream, nil, 0.18)
	b.box("Base", { 0, -0.9, 0 }, { 1.66, 0.14, 1.26 }, hex("#2B2F36"))
	b.box("Faixa", { 0, -0.66, 0 }, { 1.83, 0.12, 1.33 }, hex("#E2453C"))
	b.box("Alavanca", { 1.0, -0.2, 0.1 }, { 0.24, 0.12, 0.3 }, hex("#2B2F36"))
	b.rod("Botao", { 0.55, -0.46, 0.67 }, 0.08, 0.32, hex("#2B2F36"), rot(90, 0, 0))
	b.box("Botao", { 0.55, -0.41, 0.72 }, { 0.05, 0.15, 0.04 }, WHITE, rot(0, 0, -30))
	local head = b.child(0, 0.34, 0.24, nil, 0.98)
	Characters.heads.toaster(head)
	gaze(k, head, 0, 0.42, 0.45, 0.42, 0.48)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Mao", { side * 0.44, -0.02, 0.68 }, { 0.32, 0.22, 0.2 }, frog, nil, 0.05)
		k.part("Foot", v(0.5, 0.18, 0.6), b.frame(side * 0.55, -1.08, 0.36), frog)
		k.part("Foot", v(0.44, 0.18, 0.5), b.frame(side * 0.55, -1.08, -0.42), frog)
		b.take()
		-- Torradas pulando, uma de cada vez.
		local turn = rot(0, 0, side * -10)
		b.box("Torrada", { side * 0.62, 0.5, -0.42 }, { 0.68, 0.84, 0.2 }, hex("#B9742F"), turn)
		b.box("Torrada", { side * 0.62, 0.5, -0.42 }, { 0.5, 0.64, 0.24 }, hex("#F2C777"), turn)
		if side > 0 then b.box("Manteiga", { 0.64, 0.62, -0.28 }, { 0.22, 0.2, 0.06 }, hex("#FFF1A0"), rot(0, 0, 12)) end
		k.swing(b.take(), b.at3(side * 0.62, -0.2, -0.42), Vector3.xAxis, 0.16, 3.4, side)
	end
	return root
end

-- Polvorino Espaguetini: anda sobre tentáculos de macarrão com molho.
function builders.octopus(k)
	local b = brainrot(k)
	local skin, pasta = hex("#E2574C"), hex("#F5CF6B")
	local head = b.child(0, 0.36, 0, nil, 1.12)
	Characters.heads.octopus(head)
	local root = k.model:GetChildren()[1]
	gaze(k, head, 0, 0.06, 0.66, 0.32, 0.52)
	b.take()
	for index = 0, 7 do
		local angle = index * 45 + 22.5
		local turn = rot(0, angle, 0)
		local function limb(name, reach, y, size, tone, tilt)
			local at = turn * v(0, 0, reach)
			b.soft(name, { at.X, y, at.Z }, size, tone, turn * rot(tilt or 0, 0, 0), 0.07)
		end
		local tone = index % 2 == 0 and skin or pasta
		limb("Tentaculo", 0.52, -0.56, { 0.32, 0.62, 0.3 }, tone, -18)
		limb("Tentaculo", 0.76, -0.94, { 0.28, 0.26, 0.6 }, tone, 10)
		limb("Tentaculo", 1.08, -0.9, { 0.24, 0.3, 0.22 }, index % 2 == 0 and hex("#FF8F80") or hex("#FFE08F"), -20)
		k.swing(b.take(), b.at3(0, -0.4, 0), Vector3.yAxis, 0.12, 4, index * 1.6)
	end
	-- Garfo espetado numa almôndega, na mão direita.
	b.rod("Garfo", { 1.12, 0.1, 0.5 }, 1.2, 0.1, hex("#C9CED6"), rot(0, 0, -14), Metal)
	b.box("Garfo", { 1.28, 0.74, 0.5 }, { 0.38, 0.1, 0.09 }, hex("#C9CED6"), rot(0, 0, -14), Metal)
	for index = -1, 1 do b.box("Garfo", { 1.33 + index * 0.14, 0.92 - index * 0.035, 0.5 }, { 0.06, 0.34, 0.07 }, hex("#C9CED6"), rot(0, 0, -14), Metal) end
	b.oval("Almondega", { 1.36, 1.06, 0.5 }, { 0.44, 0.42, 0.44 }, hex("#7A4327"))
	k.swing(b.take(), b.at3(1.0, -0.4, 0.5), Vector3.zAxis, 0.22, 3)
	return root
end

-- Vacalini Foguetini: metade vaca, metade foguete, toda atrasada.
function builders.cowrocket(k)
	local b = brainrot(k)
	local cow, spot, red = hex("#F6F3EC"), hex("#2A2730"), hex("#E2453C")
	local root = b.soft("Corpo", { 0, -0.18, -0.5 }, { 1.3, 1.2, 2.0 }, cow, nil, 0.24)
	b.box("Mancha", { 0.36, 0.1, -0.2 }, { 0.62, 0.68, 0.6 }, spot)
	b.box("Mancha", { -0.4, -0.3, -0.9 }, { 0.54, 0.66, 0.7 }, spot)
	b.box("Mancha", { 0.3, -0.44, -1.1 }, { 0.72, 0.4, 0.4 }, spot)
	b.box("Cinta", { 0, -0.18, -1.36 }, { 1.38, 1.28, 0.2 }, red)
	b.soft("Ubere", { 0, -0.84, -0.55 }, { 0.6, 0.24, 0.6 }, hex("#FFB3C7"), nil, 0.07)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -0.4, -0.7 }) do b.rod("Teta", { side * 0.16, -1.02, z }, 0.18, 0.12, hex("#FF8FAE")) end
		b.box("Aleta", { side * 0.86, -0.2, -1.2 }, { 0.62, 0.14, 0.66 }, red, rot(0, side * 24, side * -8))
		b.box("Pata", { side * 0.42, -0.82, 0.2 }, { 0.3, 0.3, 0.5 }, cow, rot(30, 0, 0))
		b.box("Casco", { side * 0.42, -1.0, 0.44 }, { 0.32, 0.2, 0.24 }, spot, rot(30, 0, 0))
	end
	b.box("Aleta", { 0, 0.68, -1.2 }, { 0.14, 0.66, 0.66 }, red, rot(-24, 0, 0))
	b.rod("Bocal", { 0, -0.18, -1.6 }, 0.34, 0.92, hex("#2B2F36"), rot(90, 0, 0), Metal)
	local head = b.child(0, 0.42, 0.62, nil, 1.12)
	Characters.heads.cowrocket(head)
	gaze(k, head, 0, 0.12, 0.54, 0.27, 0.42)
	b.rod("Sino", { 0, -0.36, 0.72 }, 0.26, 0.3, GOLD, nil, Metal)
	b.take()
	for index, spec in ipairs({ { 0.7, 0.4, "#FF9A2E" }, { 0.5, 0.7, "#FFD21F" }, { 0.3, 0.98, "#FFF6C8" } }) do
		b.box("Chama", { 0, -0.18, -1.78 - spec[2] * 0.7 }, { spec[1], spec[1], 0.42 }, hex(spec[3]), rot(0, 0, 45 * index), Neon)
	end
	k.swing(b.take(), b.at3(0, -0.18, -1.6), Vector3.xAxis, 0.22, 16)
	return root
end

-- Don Sessentassete: o 6 mafioso e o 7 de corrente, fazendo o gesto sem parar.
function builders.sixseven(k)
	local b = brainrot(k)
	local yellow, pink = GOLD, hex("#FF7EB6")
	local root = k.part("Cinto", v(1.5, 0.24, 0.34), b.frame(0, -0.56, -0.04), INK)
	b.box("Fivela", { 0, -0.56, 0.16 }, { 0.32, 0.3, 0.08 }, GOLD, nil, Metal)
	b.take()
	for index, side in ipairs({ -1, 1 }) do
		local number = b.child(side * 0.62, -0.62, 0, rot(0, 0, side * -5), 1.9)
		Characters.digit(number, index == 1 and 6 or 7, 0, 0.3, index == 1 and yellow or pink, INK, index == 1 and hex("#FFF6B8") or hex("#FFE0F0"))
		if index == 1 then
			-- Chapéu de gângster no alto do 6.
			number.box("Chapeu", { 0.03, 1.02, 0 }, { 0.56, 0.05, 0.46 }, hex("#5A4A8A"))
			number.soft("Chapeu", { 0.03, 1.12, 0 }, { 0.36, 0.18, 0.32 }, hex("#5A4A8A"), nil, 0.04)
			number.box("Fita", { 0.03, 1.07, 0 }, { 0.375, 0.05, 0.335 }, hex("#E2453C"))
			gaze(k, number, 0, 0.35, 0.17, 0.11, 0.21)
			number.box("Boca", { 0.01, 0.13, 0.17 }, { 0.16, 0.04, 0.02 }, INK, rot(0, 0, 8))
		else
			gaze(k, number, 0, 0.88, 0.17, 0.12, 0.21)
			for _, brow in ipairs({ -1, 1 }) do number.box("Sobrancelha", { brow * 0.12, 1.02, 0.18 }, { 0.17, 0.045, 0.05 }, INK, rot(0, 0, brow * -16)) end
			number.box("Boca", { 0.17, 0.64, 0.17 }, { 0.14, 0.04, 0.02 }, INK, rot(0, 0, -10))
		end
		b.shoe({ side * 0.6, -1.36, 0 }, index == 1 and hex("#E2453C") or hex("#3F6FE0"), 1.02)
		b.rod("Perna", { side * 0.6, -0.74, -0.06 }, 0.3, 0.16, INK)
		b.take()
		-- Braço dobrado com a palma para cima: sobe um enquanto o outro desce.
		b.soft("Braco", { side * 1.36, -0.16, 0.14 }, { 0.62, 0.17, 0.17 }, INK, rot(0, 0, side * 12), 0.04)
		b.soft("Luva", { side * 1.74, 0, 0.26 }, { 0.48, 0.17, 0.46 }, WHITE, nil, 0.05)
		b.box("Luva", { side * 1.54, 0.14, 0.26 }, { 0.14, 0.24, 0.15 }, WHITE, rot(0, 0, side * -20))
		k.swing(b.take(), b.at3(side * 1.06, -0.2, 0.1), Vector3.zAxis, 0.42, 6)
	end
	return root
end

-- ---------- Mundos divertidos ----------
-- De Lanchônia a Festolândia: o desenho mora no módulo de cada mundo.
for look, draw in pairs(Characters.pets) do
	builders[look] = function(k) return draw(k, brainrot(k)) end
end

-- ---------- Montagem ----------

-- Medalha de raridade: placa redonda no peito; nada a mais nos comuns.
local function medal(k, pet, root)
	if pet.Rarity == "Comum" then return end
	local color = hex(Config.Rarities[pet.Rarity] or "#FFFFFF")
	-- Fica logo abaixo da cabeça, na frente de tudo que houver ali.
	local front = 0
	for _, part in ipairs(k.model:GetChildren()) do
		local at, size = part.Position, part.Size
		if math.abs(at.X) < 0.35 and at.Y - size.Y / 2 < -0.28 and at.Y + size.Y / 2 > -0.42 then
			front = math.min(front, at.Z - size.Z / 2)
		end
	end
	local at = cf(0, -0.36, front - 0.03)
	k.part("Medalha", v(0.07, 0.34, 0.34), at * rot(0, 90, 0), color, Metal, Enum.PartType.Cylinder)
	k.part("Medalha", v(0.14, 0.14, 0.05), at * cf(0, 0, -0.035) * rot(0, 0, 45), WHITE)
	if pet.Rarity == "Lendário" or pet.Rarity == "Secreto" then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 7
		light.Brightness = 0.6
		light.Shadows = false
		light.Parent = root
		table.insert(k.effects, light)
	end
end

-- Devolve modelo, kit (olhos, movimento, efeitos) e peça raiz.
PetModels.kit = kit -- as mesmas peças, para outros bichos (PitModels)

-- Pet fundido: a mesma escultura noutro material. Cada cor vira um tom do metal conforme o quanto
-- é clara, então o desenho continua legível; olhos, boca e medalha ficam como são. Uma faísca
-- por nível gira em volta.
local FUSED = {
	{ dark = hex("#8A4F00"), mid = hex("#F7B21B"), light = hex("#FFF2B0"), spark = hex("#FFE27A"), shine = 0.12 },
	{ dark = hex("#1C5A94"), mid = hex("#5CCBF5"), light = hex("#EFFCFF"), spark = hex("#BFF3FF"), shine = 0.22 },
	{ dark = hex("#1B0D42"), mid = hex("#7A3DE0"), light = hex("#EDB9FF"), spark = hex("#FF8CF0"), shine = 0.1 },
}
local KEEP = { Olho = true, Brilho = true, Iris = true, Boca = true, Medalha = true }
local function fuse(k, level, root)
	local tone = FUSED[level]
	if not tone then return end
	for _, part in ipairs(k.model:GetChildren()) do
		if part:IsA("BasePart") and not KEEP[part.Name] then
			local color = part.Color
			local bright = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
			local metal = bright < 0.5 and tone.dark:Lerp(tone.mid, bright * 2) or tone.mid:Lerp(tone.light, bright * 2 - 1)
			part.Color = metal:Lerp(color, 0.08)
			if part.Material ~= Neon then
				part.Material = Smooth
				part.Reflectance = tone.shine
			end
		end
	end
	for index = 1, level do
		local angle = index / level * 360 - 37 -- parado (retrato), nenhuma fica na frente do rosto
		local spark = k.part("Faisca", v(0.2, 0.2, 0.2), rot(0, angle, 0) * cf(0, 0.6 + index * 0.2, -1.5) * rot(45, 0, 45), tone.spark, Neon)
		k.motion[spark] = { axis = Vector3.yAxis, speed = 1.5, phase = 0, center = Vector3.zero, spin = true }
	end
	if level == #FUSED and not root:FindFirstChildOfClass("PointLight") then
		local light = Instance.new("PointLight")
		light.Color = tone.spark
		light.Range = 8
		light.Brightness = 0.7
		light.Shadows = false
		light.Parent = root
		table.insert(k.effects, light)
	end
end

-- level: nível de fusão (Config.PetFusion); vazio ou 0 = pet normal.
function PetModels.build(pet, level)
	local model = Instance.new("Model")
	model.Name = pet.Name
	local k = kit(model)
	local builder = builders[pet.Look] or builders.cat
	local root = builder(k)
	medal(k, pet, root)
	fuse(k, level or 0, root)
	model.PrimaryPart = root
	return model, k, root
end

return PetModels
