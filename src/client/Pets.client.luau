-- Companheiros visuais dos pets equipados — de todos os jogadores.
-- Cada cliente desenha os pets de cada jogador a partir do atributo
-- EquippedPets (publicado pelo servidor). O bônus é aplicado só no servidor.
-- Só apresentação: nenhuma peça colide, recebe toque ou intercepta cliques.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyPets"
folder.Parent = workspace

local INK = Color3.fromHex("#140B24")
local WHITE = Color3.new(1, 1, 1)
local CHEEK = Color3.fromHex("#FF7FC4")
local GOLD = Color3.fromHex("#FFC531")
local Ball, Block, Cylinder, Wedge = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Wedge
local Smooth, Neon, Glass = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass
local FRONT = Vector3.new(0, 0, -1)

-- Espécies que pairam no ar (as demais andam no chão com passinhos).
local FLOATERS = { cloud = true, sun = true, phoenix = true, prism = true, wisp = true, whale = true }

local function findPet(id)
	for _, pet in ipairs(Config.Pets) do
		if pet.Id == id then return pet end
	end
	return nil
end

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Superfície usada para assentar olhos, bochechas e boca:
-- elipsoide (centro e semi-eixos) ou plano frontal (z fixo).
local function ellipsoid(center, size)
	return { center = center, radii = size / 2 }
end
local function flat(z)
	return { flat = z }
end
local function surfaceZ(head, x, y)
	if head.flat then return head.flat end
	local c, r = head.center, head.radii
	local dx, dy = (x - c.X) / r.X, (y - c.Y) / r.Y
	return c.Z - r.Z * math.sqrt(math.max(0.05, 1 - dx * dx - dy * dy))
end
-- Quadro na superfície, com -Z apontando para fora (quase de frente).
local function surfaceFrame(head, x, y, lift)
	local z = surfaceZ(head, x, y)
	local position = Vector3.new(x, y, z)
	local normal = FRONT
	if not head.flat then
		local c, r = head.center, head.radii
		local n = Vector3.new((x - c.X) / (r.X * r.X), (y - c.Y) / (r.Y * r.Y), (z - c.Z) / (r.Z * r.Z))
		if n.Magnitude > 1e-3 then normal = (n.Unit + FRONT * 1.5).Unit end
	end
	return CFrame.lookAt(position + normal * lift, position + normal * (lift + 1))
end

-- Construtor com peças posicionadas em relação ao centro do modelo (frente = -Z).
local function kit(model)
	local self = { model = model, eyes = {}, motion = {}, effects = {}, rings = {} }
	function self.part(name, shape, size, offset, color, material, transparency)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape
		part.Size = size
		part.CFrame = offset
		part.Color = color
		part.Material = material or Smooth
		part.Transparency = transparency or 0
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
	-- Olhos grandes de desenho (branco, pupila, brilho), bochechas e boca,
	-- assentados na superfície da cabeça para nunca ficarem enterrados.
	-- options.mouth: "line" (padrão), "open" ou false (bico/focinho no lugar).
	function self.face(head, y, spread, scale, options)
		scale = scale or 1
		options = options or {}
		for _, side in ipairs({ -1, 1 }) do
			local frame = surfaceFrame(head, side * spread, y, 0.03 * scale)
			local white = self.part("EyeWhite", Ball, Vector3.new(0.42, 0.52, 0.2) * scale, frame, WHITE)
			local pupil = self.part("Pupil", Ball, Vector3.new(0.27, 0.36, 0.14) * scale,
				frame * CFrame.new(0, -0.03 * scale, -0.06 * scale), INK)
			local shine = self.part("Shine", Ball, Vector3.new(0.1, 0.1, 0.06) * scale,
				frame * CFrame.new(0.06 * scale, 0.08 * scale, -0.12 * scale), WHITE, Neon)
			table.insert(self.eyes, { white = white, pupil = pupil, shine = shine })
			if options.cheeks ~= false then
				self.part("Cheek", Ball, Vector3.new(0.24, 0.14, 0.08) * scale,
					surfaceFrame(head, side * (spread + 0.18 * scale), y - 0.26 * scale, 0), CHEEK, Smooth, 0.15)
			end
		end
		local mouth = options.mouth
		if mouth == nil then mouth = "line" end
		if mouth == "line" then
			self.part("Mouth", Block, Vector3.new(0.18, 0.05, 0.05) * scale,
				surfaceFrame(head, 0, y - 0.3 * scale, 0.01), INK)
		elseif mouth == "open" then
			self.part("Mouth", Ball, Vector3.new(0.2, 0.14, 0.08) * scale,
				surfaceFrame(head, 0, y - 0.3 * scale, 0.01), INK)
		end
	end
	-- Par de pés (nome "Foot": balançam ao andar). z e tamanho opcionais.
	function self.feet(y, spread, color, z, size)
		for _, side in ipairs({ -1, 1 }) do
			self.part("Foot", Ball, size or Vector3.new(0.42, 0.26, 0.5), CFrame.new(side * spread, y, z or -0.1), color)
		end
	end
	function self.emit(parent, color, rate, size)
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(color, WHITE)
		sparkle.LightEmission = 1
		sparkle.Rate = rate
		sparkle.Lifetime = NumberRange.new(0.5, 1)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(size or 0.25, 0)
		sparkle.Parent = parent
		table.insert(self.effects, sparkle)
		return sparkle
	end
	function self.light(parent, color, range, brightness)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = range
		light.Brightness = brightness
		light.Parent = parent
		table.insert(self.effects, light)
		return light
	end
	-- Giro contínuo em torno de um eixo que passa por "center".
	function self.spin(part, axis, speed, center)
		self.motion[part] = { kind = "spin", axis = axis, speed = speed, center = center or Vector3.zero }
	end
	-- Balanço (asas, caudas, nadadeiras). walk = só enquanto o dono anda.
	function self.swing(part, hinge, axis, amp, speed, phase, walk)
		self.motion[part] = { kind = "swing", axis = axis, amp = amp, speed = speed, phase = phase or 0,
			center = hinge, walk = walk }
	end
	-- Anel fino desenhado com dois feixes (Beam): sem peças e sem bloquear cliques.
	function self.ring(center, radius, tilt, color, width, emission)
		table.insert(self.rings, { center = center, radius = radius, tilt = tilt or CFrame.new(), color = color,
			width = width or 0.08, emission = emission or 1 })
	end
	return self
end

local builders = {}

-- ---------- Terra Nova (revisados) ----------

function builders.blob(k, color)
	local body = k.part("Corpo", Ball, Vector3.new(1.7, 1.55, 1.55), CFrame.new(), color)
	-- Barriga mais baixa: antes cobria a boca.
	k.part("Barriga", Ball, Vector3.new(0.95, 0.7, 0.5), CFrame.new(0, -0.38, -0.5), color:Lerp(WHITE, 0.45))
	k.face(ellipsoid(Vector3.zero, body.Size), 0.2, 0.33)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Antena", Block, Vector3.new(0.1, 0.6, 0.1),
			CFrame.new(side * 0.35, 0.95, 0) * CFrame.Angles(0, 0, math.rad(-side * 18)), color:Lerp(INK, 0.3))
		local tip = k.part("PontaAntena", Ball, Vector3.new(0.32, 0.32, 0.32), CFrame.new(side * 0.47, 1.28, 0),
			color:Lerp(WHITE, 0.4), Neon)
		k.emit(tip, color, 2, 0.15)
	end
	k.feet(-0.75, 0.42, color:Lerp(INK, 0.25))
	return body
end

function builders.rock(k, color)
	local body = k.part("Corpo", Block, Vector3.new(1.6, 1.4, 1.45), CFrame.Angles(0, 0, math.rad(4)), color, Enum.Material.Slate)
	k.part("Topo", Block, Vector3.new(1.3, 0.4, 1.2), CFrame.new(0, 0.82, 0.05) * CFrame.Angles(0, math.rad(8), 0),
		color:Lerp(WHITE, 0.15), Enum.Material.Slate)
	k.face(flat(-0.725), 0.1, 0.32)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Sobrancelha", Block, Vector3.new(0.34, 0.08, 0.06),
			CFrame.new(side * 0.32, 0.45, -0.75) * CFrame.Angles(0, 0, math.rad(side * 12)), INK)
	end
	for index, x in ipairs({ -0.4, 0.05, 0.45 }) do
		local crystal = k.part("Cristal", Block, Vector3.new(0.26, 0.5 + index * 0.15, 0.26),
			CFrame.new(x, 1.2 + index * 0.05, 0.25) * CFrame.Angles(math.rad(-12), math.rad(45), math.rad(10 * (index - 2))),
			Color3.fromHex(index == 2 and "#FFC531" or "#FF8A1F"), Neon)
		if index == 2 then k.emit(crystal, Color3.fromHex("#FFC531"), 3, 0.2) end
	end
	k.feet(-0.75, 0.45, color:Lerp(INK, 0.3))
	return body
end

function builders.cloud(k, color)
	local body = k.part("Corpo", Ball, Vector3.new(1.55, 1.3, 1.35), CFrame.new(), color:Lerp(WHITE, 0.15), Smooth, 0.05)
	for _, spec in ipairs({ { -0.7, -0.1, 1.0 }, { 0.7, -0.1, 1.0 }, { -0.35, 0.45, 0.85 }, { 0.4, 0.5, 0.8 } }) do
		k.part("Nuvem", Ball, Vector3.new(spec[3], spec[3] * 0.85, spec[3] * 0.85), CFrame.new(spec[1], spec[2], 0.15),
			color:Lerp(WHITE, 0.3), Smooth, 0.1)
	end
	k.face(ellipsoid(Vector3.zero, body.Size), 0.08, 0.3)
	k.emit(body, color:Lerp(WHITE, 0.4), 6, 0.3)
	return body
end

function builders.bolt(k, color)
	local body = k.part("Corpo", Ball, Vector3.new(1.4, 1.4, 1.4), CFrame.new(), color)
	k.part("Barriga", Ball, Vector3.new(0.8, 0.6, 0.45), CFrame.new(0, -0.32, -0.42), color:Lerp(WHITE, 0.5))
	k.face(ellipsoid(Vector3.zero, body.Size), 0.14, 0.29)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Orelha", Block, Vector3.new(0.22, 0.65, 0.18),
			CFrame.new(side * 0.42, 0.9, 0) * CFrame.Angles(0, 0, math.rad(-side * 22)), color)
		k.part("Raio", Block, Vector3.new(0.2, 0.5, 0.16),
			CFrame.new(side * 0.6, 1.33, 0) * CFrame.Angles(0, 0, math.rad(side * 28)), color:Lerp(WHITE, 0.3), Neon)
	end
	local tail = k.part("Cauda", Block, Vector3.new(0.2, 0.7, 0.2),
		CFrame.new(0.25, 0.1, 0.85) * CFrame.Angles(math.rad(40), 0, math.rad(-30)), color:Lerp(WHITE, 0.3), Neon)
	k.swing(tail, Vector3.new(0, -0.1, 0.6), Vector3.yAxis, 0.35, 5)
	k.emit(body, color, 10, 0.3)
	k.feet(-0.65, 0.36, color:Lerp(INK, 0.25))
	return body
end

function builders.ice(k, color)
	local body = k.part("Corpo", Block, Vector3.new(1.4, 1.4, 1.4), CFrame.new(), color, Glass, 0.25)
	k.part("Nucleo", Ball, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 0, 0.1), color:Lerp(WHITE, 0.3), Smooth, 0.1)
	k.face(flat(-0.7), 0.12, 0.3)
	for index, spec in ipairs({ { 0, 0.75 }, { -0.4, 0.55 }, { 0.4, 0.55 } }) do
		k.part("Pico", Block, Vector3.new(0.28, spec[2], 0.28),
			CFrame.new(spec[1], 0.7 + spec[2] / 2, 0) * CFrame.Angles(0, math.rad(45), math.rad((index - 2) * -15)),
			Color3.fromHex("#E6FCFF"), Neon)
	end
	k.emit(body, Color3.fromHex("#CFF7FF"), 5, 0.22)
	k.feet(-0.75, 0.38, color:Lerp(WHITE, 0.3))
	return body
end

function builders.sun(k, color)
	local body = k.part("Corpo", Ball, Vector3.new(1.55, 1.55, 1.55), CFrame.new(), color, Smooth)
	k.face(ellipsoid(Vector3.zero, body.Size), 0.12, 0.32)
	-- Anel de Saturno inclinado (antes era um disco que cortava o rosto).
	k.ring(Vector3.zero, 1.25, CFrame.Angles(math.rad(-25), 0, 0), Color3.fromHex("#FFE278"), 0.14, 0.6)
	for index = 0, 7 do
		local angle = index * math.pi / 4
		local flame = k.part("Chama", Block, Vector3.new(0.3, 0.45, 0.3),
			CFrame.new(math.cos(angle) * 1.0, math.sin(angle) * 1.0, 0.2) * CFrame.Angles(0, 0, angle - math.pi / 2)
				* CFrame.Angles(0, math.rad(45), 0),
			Color3.fromHex("#FFB03A"), Neon)
		k.spin(flame, Vector3.zAxis, 1.5)
	end
	k.light(body, color, 12, 1.5)
	k.emit(body, color, 8, 0.35)
	return body
end

-- ---------- Vulkar ----------

-- Salamandra laranja de quatro patas, crista e cauda de brasa.
function builders.salamander(k, color)
	local crest = Color3.fromHex("#FFC531")
	local body = k.part("Corpo", Ball, Vector3.new(1.2, 0.9, 1.6), CFrame.new(0, -0.15, 0.2), color)
	local head = k.part("Cabeca", Ball, Vector3.new(1.25, 1.05, 1.05), CFrame.new(0, 0.25, -0.55), color)
	k.part("Barriga", Ball, Vector3.new(0.85, 0.5, 1.2), CFrame.new(0, -0.4, 0.1), color:Lerp(crest, 0.6))
	k.face(ellipsoid(head.Position, head.Size), 0.33, 0.27, 0.85)
	for index, spec in ipairs({ { 0.78, -0.55 }, { 0.32, 0.05 }, { 0.27, 0.5 } }) do
		local size = index == 1 and 0.32 or 0.26
		k.part("Crista", Block, Vector3.new(0.14, size, size),
			CFrame.new(0, spec[1], spec[2]) * CFrame.Angles(math.rad(45), 0, 0), crest, Neon)
	end
	for _, spec in ipairs({ { -0.28, 0.2 }, { 0.3, 0.55 } }) do
		k.part("Pinta", Ball, Vector3.new(0.3, 0.12, 0.3), CFrame.new(spec[1], 0.25, spec[2]), color:Lerp(INK, 0.35))
	end
	local hinge = Vector3.new(0, -0.2, 0.8)
	local tail = k.part("Cauda", Ball, Vector3.new(0.45, 0.4, 0.85), CFrame.new(0, -0.25, 1.15) * CFrame.Angles(math.rad(-15), 0, 0), color)
	local ember = k.part("Brasa", Ball, Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, -0.1, 1.6), Color3.fromHex("#FF8A1F"), Neon)
	k.swing(tail, hinge, Vector3.yAxis, 0.35, 4)
	k.swing(ember, hinge, Vector3.yAxis, 0.35, 4)
	k.emit(ember, Color3.fromHex("#FF8A1F"), 4, 0.18)
	local feet = color:Lerp(INK, 0.3)
	k.feet(-0.6, 0.42, feet, -0.25, Vector3.new(0.32, 0.22, 0.38))
	k.feet(-0.6, 0.42, feet, 0.6, Vector3.new(0.32, 0.22, 0.38))
	return body
end

-- Golem de basalto com topo de lava e rachaduras incandescentes.
function builders.golem(k, color)
	local rock = Color3.fromHex("#3A2A33")
	local glow = Color3.fromHex("#FF8A1F")
	local body = k.part("Corpo", Block, Vector3.new(1.5, 1.3, 1.2), CFrame.new(), rock, Enum.Material.Basalt)
	local cap = k.part("Topo", Ball, Vector3.new(1.0, 0.4, 0.85), CFrame.new(0, 0.66, 0.05), color, Enum.Material.CrackedLava)
	k.emit(cap, glow, 4, 0.2)
	k.face(flat(-0.6), 0.15, 0.32, 0.95, { mouth = "open" })
	for _, side in ipairs({ -1, 1 }) do
		k.part("Sobrancelha", Block, Vector3.new(0.36, 0.09, 0.06),
			CFrame.new(side * 0.32, 0.5, -0.63) * CFrame.Angles(0, 0, math.rad(side * 14)), rock:Lerp(WHITE, 0.2))
		local shoulder = CFrame.new(side * 0.92, 0.32, 0.05) * CFrame.Angles(math.rad(15), math.rad(20), math.rad(side * 12))
		k.part("Ombro", Block, Vector3.new(0.62, 0.62, 0.62), shoulder, rock:Lerp(WHITE, 0.08), Enum.Material.Basalt)
		k.part("Fenda", Block, Vector3.new(0.42, 0.06, 0.08), shoulder * CFrame.new(0, 0.31, 0), color, Neon)
		local arm = k.part("Braco", Block, Vector3.new(0.48, 0.75, 0.5), CFrame.new(side * 0.98, -0.3, -0.02),
			rock, Enum.Material.Basalt)
		k.swing(arm, Vector3.new(side * 0.98, 0.1, 0), Vector3.xAxis, 0.4, 12, side * math.pi / 2, true)
	end
	for _, spec in ipairs({ { -0.45, -0.38, 0.5, 0.42 }, { -0.28, -0.42, -0.5, 0.3 }, { 0.42, -0.35, 0.35, 0.4 } }) do
		k.part("Fenda", Block, Vector3.new(0.07, spec[4], 0.04), CFrame.new(spec[1], spec[2], -0.61) * CFrame.Angles(0, 0, spec[3]),
			color, Neon)
	end
	k.feet(-0.7, 0.42, rock:Lerp(INK, 0.3), -0.05, Vector3.new(0.5, 0.3, 0.55))
	return body
end

-- Fênix dourada: asas que batem, crista e cauda de chamas.
function builders.phoenix(k, color)
	local flame = Color3.fromHex("#FF7A1F")
	local ember = Color3.fromHex("#FF3B1F")
	local body = k.part("Corpo", Ball, Vector3.new(1.3, 1.3, 1.25), CFrame.new(), color)
	local head = ellipsoid(Vector3.zero, body.Size)
	k.part("Peito", Ball, Vector3.new(0.85, 0.7, 0.45), CFrame.new(0, -0.3, -0.42), color:Lerp(WHITE, 0.55))
	k.face(head, 0.18, 0.27, 0.85, { mouth = false })
	k.part("Bico", Wedge, Vector3.new(0.22, 0.18, 0.3), CFrame.new(0, 0.0, surfaceZ(head, 0, 0) - 0.1), flame)
	for _, side in ipairs({ -1, 0, 1 }) do
		local height = side == 0 and 0.6 or 0.45
		k.part("Crista", Block, Vector3.new(0.14, height, 0.14),
			CFrame.new(side * 0.15, 0.6 + height / 2, 0.05) * CFrame.Angles(0, 0, -side * 0.4), side == 0 and flame or color, Neon)
	end
	for _, side in ipairs({ -1, 1 }) do
		local hinge = Vector3.new(side * 0.55, 0.1, 0.15)
		local wing = k.part("Asa", Ball, Vector3.new(0.9, 0.16, 0.7),
			CFrame.new(side * 0.95, 0.15, 0.15) * CFrame.Angles(0, 0, side * 0.35), color:Lerp(flame, 0.25))
		local tip = k.part("PenaAsa", Block, Vector3.new(0.5, 0.12, 0.3),
			CFrame.new(side * 1.42, 0.35, 0.25) * CFrame.Angles(0, 0, side * 0.6), flame, Neon)
		k.swing(wing, hinge, Vector3.zAxis, side * 0.45, 7)
		k.swing(tip, hinge, Vector3.zAxis, side * 0.45, 7)
	end
	local tailHinge = Vector3.new(0, -0.2, 0.55)
	for _, side in ipairs({ -1, 0, 1 }) do
		local length = side == 0 and 1.0 or 0.8
		local feather = k.part("Cauda", Block, Vector3.new(0.16, 0.12, length),
			CFrame.new(side * 0.15, -0.4, 0.6 + length * 0.42) * CFrame.Angles(0, side * 0.35, 0) * CFrame.Angles(0.5, 0, 0),
			side == 0 and ember or flame, Neon)
		k.swing(feather, tailHinge, Vector3.xAxis, 0.12, 3, side * 0.4)
		if side == 0 then k.emit(feather, flame, 6, 0.2) end
	end
	for _, side in ipairs({ -1, 1 }) do
		k.part("Garra", Ball, Vector3.new(0.2, 0.16, 0.24), CFrame.new(side * 0.2, -0.66, -0.05), flame)
	end
	return body
end

-- ---------- Cryon ----------

-- Pinguim azul-gelo com rosto branco, bico, cachecol e nadadeiras.
function builders.penguin(k, color)
	local back = color:Lerp(Color3.fromHex("#1E3A7A"), 0.55)
	local orange = Color3.fromHex("#FFA53A")
	local scarf = Color3.fromHex("#FF4F6D")
	local body = k.part("Corpo", Ball, Vector3.new(1.35, 1.65, 1.3), CFrame.new(), back)
	local patch = k.part("Rosto", Ball, Vector3.new(1.15, 1.4, 0.75), CFrame.new(0, -0.02, -0.33), Color3.fromHex("#F4FBFF"))
	local head = ellipsoid(patch.Position, patch.Size)
	k.face(head, 0.42, 0.24, 0.85, { mouth = false })
	k.part("Bico", Wedge, Vector3.new(0.22, 0.16, 0.26), CFrame.new(0, 0.22, surfaceZ(head, 0, 0.22) - 0.08), orange)
	k.part("Cachecol", Cylinder, Vector3.new(0.2, 1.5, 1.5), CFrame.new(0, -0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), scarf)
	k.part("PontaCachecol", Block, Vector3.new(0.26, 0.5, 0.1),
		CFrame.new(0.32, -0.32, surfaceZ(head, 0.32, -0.32) - 0.06) * CFrame.Angles(0, 0, 0.12), scarf)
	k.part("Topete", Block, Vector3.new(0.16, 0.3, 0.16), CFrame.new(0, 0.9, 0) * CFrame.Angles(0, math.rad(45), math.rad(20)),
		Color3.fromHex("#E6FCFF"), Neon)
	for _, side in ipairs({ -1, 1 }) do
		local flipper = k.part("Nadadeira", Ball, Vector3.new(0.2, 0.8, 0.42),
			CFrame.new(side * 0.7, -0.05, 0.05) * CFrame.Angles(0, 0, side * 0.3), back)
		k.swing(flipper, Vector3.new(side * 0.6, 0.3, 0.05), Vector3.zAxis, side * 0.25, 5)
	end
	k.feet(-0.8, 0.3, orange)
	return body
end

-- Yeti branco e peludo com rosto azulado, presinhas e chifres de gelo.
function builders.yeti(k, color)
	local skin = Color3.fromHex("#A9C4E6")
	local body = k.part("Corpo", Ball, Vector3.new(1.6, 1.6, 1.45), CFrame.new(), color)
	local patch = k.part("Rosto", Ball, Vector3.new(1.0, 0.78, 0.5), CFrame.new(0, 0.1, -0.56), skin)
	local head = ellipsoid(patch.Position, patch.Size)
	k.face(head, 0.2, 0.26, 0.85, { mouth = "open" })
	for _, side in ipairs({ -1, 1 }) do
		k.part("Presa", Block, Vector3.new(0.06, 0.08, 0.04), CFrame.new(side * 0.05, -0.02, surfaceZ(head, 0, -0.02) - 0.05), WHITE)
	end
	for _, spec in ipairs({ { -0.28, 0.72, 0.08 }, { 0.05, 0.8, 0.05 }, { 0.32, 0.7, 0.1 } }) do
		k.part("Pelo", Ball, Vector3.new(0.45, 0.4, 0.45), CFrame.new(spec[1], spec[2], spec[3]), color)
	end
	for _, side in ipairs({ -1, 1 }) do
		k.part("Chifre", Block, Vector3.new(0.22, 0.45, 0.22),
			CFrame.new(side * 0.6, 0.74, 0.05) * CFrame.Angles(0, 0, -side * 0.45), Color3.fromHex("#8FD8FF"), Enum.Material.Ice)
		k.part("PontaChifre", Block, Vector3.new(0.16, 0.3, 0.16),
			CFrame.new(side * 0.68, 1.09, 0.05) * CFrame.Angles(0, 0, side * 0.15), Color3.fromHex("#DFFBFF"), Neon)
		local arm = k.part("Braco", Ball, Vector3.new(0.45, 0.8, 0.5),
			CFrame.new(side * 0.82, -0.12, 0) * CFrame.Angles(0, 0, side * 0.25), color)
		k.swing(arm, Vector3.new(side * 0.8, 0.25, 0), Vector3.xAxis, 0.35, 12, side * math.pi / 2, true)
	end
	k.feet(-0.75, 0.38, skin, -0.1, Vector3.new(0.5, 0.28, 0.58))
	return body
end

-- Raposa da aurora: pelo claro, orelhas pontudas e cauda verde-ciano brilhante.
function builders.fox(k, color)
	local fur = color:Lerp(WHITE, 0.55)
	local cyan = Color3.fromHex("#5CE8FF")
	local body = k.part("Corpo", Ball, Vector3.new(1.0, 0.9, 1.35), CFrame.new(0, -0.25, 0.3), fur)
	local headPart = k.part("Cabeca", Ball, Vector3.new(1.25, 1.1, 1.05), CFrame.new(0, 0.3, -0.3), fur)
	local head = ellipsoid(headPart.Position, headPart.Size)
	k.part("Peito", Ball, Vector3.new(0.62, 0.55, 0.4), CFrame.new(0, -0.2, -0.32), WHITE)
	k.part("Focinho", Ball, Vector3.new(0.5, 0.36, 0.5), CFrame.new(0, 0.12, -0.8), WHITE)
	k.part("Nariz", Ball, Vector3.new(0.16, 0.12, 0.1), CFrame.new(0, 0.2, -1.04), INK)
	k.face(head, 0.5, 0.28, 0.85, { mouth = false })
	for _, side in ipairs({ -1, 1 }) do
		local ear = CFrame.new(side * 0.36, 0.86, -0.25) * CFrame.Angles(0, 0, -side * 0.25) * CFrame.Angles(0, 0, math.pi / 4)
		k.part("Orelha", Block, Vector3.new(0.38, 0.38, 0.12), ear, fur)
		k.part("OrelhaInterna", Block, Vector3.new(0.22, 0.22, 0.06), ear * CFrame.new(0, 0, -0.07), color, Neon)
	end
	local hinge = Vector3.new(0, -0.15, 0.75)
	local tail = k.part("Cauda", Ball, Vector3.new(0.55, 0.55, 1.0), CFrame.new(0, 0.08, 1.26) * CFrame.Angles(-0.6, 0, 0), color)
	local tip = k.part("PontaCauda", Ball, Vector3.new(0.48, 0.48, 0.6), CFrame.new(0, 0.45, 1.62) * CFrame.Angles(-0.9, 0, 0), cyan, Neon)
	k.swing(tail, hinge, Vector3.yAxis, 0.35, 4)
	k.swing(tip, hinge, Vector3.yAxis, 0.35, 4)
	k.emit(tip, color, 5, 0.2)
	local socks = color:Lerp(INK, 0.2)
	k.feet(-0.65, 0.28, socks, -0.05, Vector3.new(0.3, 0.22, 0.36))
	k.feet(-0.65, 0.28, socks, 0.6, Vector3.new(0.3, 0.22, 0.36))
	return body
end

-- ---------- Nebulon ----------

-- Criatura-prisma: losango de vidro rosa com casco facetado que gira atrás.
function builders.prism(k, color)
	local body = k.part("Corpo", Block, Vector3.new(1.15, 1.15, 0.9), CFrame.Angles(0, 0, math.pi / 4), color, Glass, 0.2)
	local shell = k.part("Casco", Block, Vector3.new(1.4, 1.4, 0.5), CFrame.new(0, 0, 0.25) * CFrame.Angles(0, 0, math.pi / 4),
		color:Lerp(Color3.fromHex("#6B2BD9"), 0.45))
	k.spin(shell, Vector3.zAxis, 0.8)
	k.part("Nucleo", Ball, Vector3.new(0.55, 0.55, 0.55), CFrame.new(0, 0, 0.1), color:Lerp(WHITE, 0.4), Neon)
	k.face(flat(-0.45), 0.1, 0.26, 0.85)
	local crown = k.part("Coroa", Block, Vector3.new(0.32, 0.32, 0.32),
		CFrame.new(0, 1.05, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4), Color3.fromHex("#9EF6FF"), Neon)
	k.spin(crown, Vector3.yAxis, 1.2)
	for index, hex in ipairs({ "#FFB8F8", "#7CF6FF", "#C9A6FF" }) do
		local angle = (index - 1) * math.pi * 2 / 3
		local shard = k.part("Lasca", Block, Vector3.new(0.22, 0.4, 0.22),
			CFrame.new(math.cos(angle) * 1.15, -0.5, math.sin(angle) * 1.15) * CFrame.Angles(0, math.pi / 4, 0), Color3.fromHex(hex), Neon)
		k.spin(shard, Vector3.yAxis, 1.6)
	end
	for _, side in ipairs({ -1, 1 }) do
		local fin = k.part("Aleta", Block, Vector3.new(0.35, 0.35, 0.2),
			CFrame.new(side * 0.8, -0.15, 0.05) * CFrame.Angles(0, 0, math.pi / 4), color:Lerp(WHITE, 0.3), Glass, 0.1)
		k.swing(fin, Vector3.new(side * 0.6, -0.15, 0.05), Vector3.zAxis, side * 0.2, 3)
	end
	return body
end

-- Espírito do vazio: corpo violeta escuro, aura de campo de força, cauda de fumaça e órbitas.
function builders.wisp(k, color)
	local void = Color3.fromHex("#22164A"):Lerp(color, 0.35)
	local body = k.part("Corpo", Ball, Vector3.new(1.3, 1.35, 1.2), CFrame.new(), void)
	k.part("Aura", Ball, Vector3.new(1.75, 1.8, 1.65), CFrame.new(), color, Enum.Material.ForceField, 0.3)
	k.face(ellipsoid(Vector3.zero, body.Size), 0.15, 0.27, 0.9, { mouth = "open" })
	local hinge = Vector3.new(0, -0.4, 0.1)
	local tail = k.part("Cauda", Ball, Vector3.new(0.85, 0.75, 0.8), CFrame.new(0, -0.75, 0.1), void)
	local wisp = k.part("PontaCauda", Ball, Vector3.new(0.45, 0.5, 0.45), CFrame.new(0.05, -1.15, 0.2), color, Neon)
	k.swing(tail, hinge, Vector3.zAxis, 0.2, 3)
	k.swing(wisp, hinge, Vector3.zAxis, 0.3, 3)
	k.part("Chama", Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.78, 0.05) * CFrame.Angles(0, math.pi / 4, math.pi / 4),
		color:Lerp(WHITE, 0.3), Neon)
	for index, spec in ipairs({ { 0.62, "#B58CFF" }, { -0.5, "#FF7BF2" }, { -0.65, "#7CF6FF" } }) do
		local angle = (index - 1) * math.pi * 2 / 3
		local orb = k.part("Orbita", Ball, Vector3.new(0.26, 0.26, 0.26),
			CFrame.new(math.cos(angle) * 1.15, spec[1], math.sin(angle) * 1.15), Color3.fromHex(spec[2]), Neon)
		k.spin(orb, Vector3.yAxis, 1.4 + index * 0.2)
	end
	k.emit(body, color, 4, 0.2)
	return body
end

-- Baleia estelar dourada-branca que nada no ar, com estrelas no dorso.
function builders.whale(k, color)
	local star = Color3.fromHex("#FFD23F")
	local body = k.part("Corpo", Ball, Vector3.new(1.6, 1.35, 2.4), CFrame.new(0, 0, 0.25), color)
	k.part("Barriga", Ball, Vector3.new(1.15, 0.75, 2.0), CFrame.new(0, -0.32, 0.15), WHITE)
	k.face(ellipsoid(body.Position, body.Size), 0.12, 0.36, 0.9)
	for _, side in ipairs({ -1, 1 }) do
		local fin = k.part("Nadadeira", Ball, Vector3.new(0.65, 0.1, 0.38),
			CFrame.new(side * 0.9, -0.3, -0.1) * CFrame.Angles(0, 0, -side * 0.45), color:Lerp(star, 0.4))
		k.swing(fin, Vector3.new(side * 0.65, -0.25, -0.1), Vector3.zAxis, side * 0.25, 2.5)
	end
	local hinge = Vector3.new(0, 0.05, 1.2)
	local stem = k.part("Cauda", Ball, Vector3.new(0.6, 0.5, 0.9), CFrame.new(0, 0.15, 1.5) * CFrame.Angles(-0.25, 0, 0), color)
	k.swing(stem, hinge, Vector3.xAxis, 0.2, 2.2)
	for _, side in ipairs({ -1, 1 }) do
		local fluke = k.part("Barbatana", Ball, Vector3.new(0.75, 0.1, 0.42),
			CFrame.new(side * 0.38, 0.28, 1.95) * CFrame.Angles(0, -side * 0.5, 0), color:Lerp(star, 0.6))
		k.swing(fluke, hinge, Vector3.xAxis, 0.2, 2.2)
	end
	for index, spec in ipairs({ { -0.25, 0.63, 0.0 }, { 0.2, 0.66, 0.4 }, { -0.05, 0.6, 0.85 } }) do
		local dot = k.part("Estrela", Ball, Vector3.new(0.18, 0.18, 0.18), CFrame.new(spec[1], spec[2], spec[3]), star, Neon)
		if index == 1 then k.emit(dot, star, 4, 0.18) end
	end
	return body
end

-- ---------- Montagem ----------

-- Caixa vertical das peças (para assentar no chão, sombra, etiqueta e halo).
local function measure(model)
	local bottom, top, width = math.huge, -math.huge, 0
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local cf, size = part.CFrame, part.Size
			local half = (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y
				+ math.abs(cf.LookVector.Y) * size.Z) / 2
			bottom = math.min(bottom, cf.Position.Y - half)
			top = math.max(top, cf.Position.Y + half)
			width = math.max(width, math.abs(cf.Position.X) + size.X / 2)
		end
	end
	return bottom, top, width * 2
end

-- Anel (dois feixes curvos em semicírculo) preso ao corpo.
local function makeRing(root, rootOffset, spec, effects)
	local axis = spec.tilt:VectorToWorldSpace(Vector3.zAxis)
	local curve = spec.radius * 4 / 3
	local attachments = {}
	for _, side in ipairs({ -1, 1 }) do
		local position = spec.center + Vector3.new(side * spec.radius, 0, 0)
		local attachment = Instance.new("Attachment")
		attachment.Name = "Anel"
		attachment.CFrame = rootOffset:Inverse() * CFrame.fromMatrix(position, axis, spec.tilt:VectorToWorldSpace(Vector3.yAxis))
		attachment.Parent = root
		table.insert(attachments, attachment)
	end
	for _, sign in ipairs({ -1, 1 }) do
		local beam = Instance.new("Beam")
		beam.Attachment0 = attachments[1]
		beam.Attachment1 = attachments[2]
		beam.CurveSize0 = sign * curve
		beam.CurveSize1 = -sign * curve
		beam.Segments = 12
		beam.Width0 = spec.width
		beam.Width1 = spec.width
		beam.FaceCamera = true
		beam.LightEmission = spec.emission
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(spec.color)
		beam.Transparency = NumberSequence.new(0.15)
		beam.Parent = root
		table.insert(effects, beam)
	end
end

-- Sombra no chão e etiqueta com o nome.
local function decorate(model, root, pet, owner, tagHeight, width)
	local shadow = Instance.new("Part")
	shadow.Name = "Sombra"
	shadow.Shape = Cylinder
	local diameter = math.clamp(width * 0.85, 1.4, 2.6)
	shadow.Size = Vector3.new(0.05, diameter, diameter)
	shadow.Color = Color3.new(0, 0, 0)
	shadow.Material = Smooth
	shadow.Transparency = 0.6
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = model
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 40)
	tag.StudsOffset = Vector3.new(0, tagHeight, 0)
	tag.MaxDistance = 45
	tag.LightInfluence = 0
	tag.Parent = root
	local color = Color3.fromHex(pet.Color)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 22)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 20
	label.Text = pet.Name
	label.TextColor3 = color:Lerp(WHITE, 0.35)
	label.TextStrokeColor3 = Color3.fromHex("#05030F")
	label.TextStrokeTransparency = 0
	label.Parent = tag
	local bonus = Instance.new("TextLabel")
	bonus.Position = UDim2.fromOffset(0, 21)
	bonus.Size = UDim2.new(1, 0, 0, 16)
	bonus.BackgroundTransparency = 1
	bonus.Font = Enum.Font.FredokaOne
	bonus.TextSize = 13
	bonus.RichText = true
	bonus.Text = (owner == localPlayer and "" or owner.DisplayName .. " · ")
		.. string.format('<font color="%s">%s</font> · +%d%%', Config.Rarities[pet.Rarity] or "#FFFFFF", pet.Rarity,
			math.round(pet.Bonus * 100))
	bonus.TextColor3 = Color3.fromHex("#2EE59D")
	bonus.TextStrokeColor3 = Color3.fromHex("#05030F")
	bonus.TextStrokeTransparency = 0
	bonus.Parent = tag
	return shadow
end

-- ---------- Companheiros: um por espaço equipado ----------
local companions = {} -- [player] = lista de entradas (uma por pet equipado)
-- Posição de cada espaço em relação ao dono (direita, esquerda, atrás, laterais).
local SLOT_OFFSETS = {
	Vector3.new(2.8, 0, 2), Vector3.new(-2.8, 0, 2), Vector3.new(0, 0, 3.8),
	Vector3.new(4.6, 0, 0.6), Vector3.new(-4.6, 0, 0.6),
}

local function applyQuality(entry)
	local enabled = not lowGraphics()
	for _, effect in ipairs(entry.effects) do
		effect.Enabled = enabled
	end
end

-- Monta o modelo; Look desconhecido ou erro no construtor caem no "blob".
local function assemble(pet, look)
	local model = Instance.new("Model")
	local k = kit(model)
	local builder = builders[look] or builders.blob
	local ok, root = pcall(builder, k, Color3.fromHex(pet.Color or "#55B5FF"))
	if not ok or typeof(root) ~= "Instance" then
		model:Destroy()
		if look == "blob" then return nil end
		warn("[Pets] falha ao montar o formato", look, root)
		return assemble(pet, "blob")
	end
	return model, k, root
end

local function buildOne(player, pet, slot)
	local look = builders[pet.Look] and pet.Look or "blob"
	local model, k, root = assemble(pet, look)
	if not model then return nil end
	model.Name = player.Name .. "_" .. pet.Name
	model.PrimaryPart = root
	local rootOffset = root.CFrame
	local bottom, top, width = measure(model)
	local shadow = decorate(model, root, pet, player, top - rootOffset.Position.Y + 0.9, width)
	local rarityColor = Color3.fromHex(Config.Rarities[pet.Rarity] or "#FFFFFF")
	-- Raridade legível: Incomum e Raro brilham com faíscas; Épico ganha círculo e luz;
	-- Lendário ganha círculo dourado, halo, faíscas douradas e luz.
	if pet.Rarity == "Incomum" then
		k.emit(root, rarityColor, 2, 0.15)
	elseif pet.Rarity == "Raro" then
		k.emit(root, rarityColor, 5, 0.22)
	elseif pet.Rarity == "Épico" or pet.Rarity == "Lendário" then
		local legendary = pet.Rarity == "Lendário"
		local auraColor = legendary and GOLD or rarityColor
		local auraY = FLOATERS[look] and bottom - 0.3 or bottom + 0.04
		k.part("Aura", Cylinder, Vector3.new(0.06, 2.4, 2.4), CFrame.new(0, auraY, 0) * CFrame.Angles(0, 0, math.rad(90)),
			auraColor, Neon, legendary and 0.55 or 0.45)
		k.emit(root, auraColor, legendary and 6 or 8, legendary and 0.22 or 0.3)
		k.light(root, auraColor, legendary and 9 or 8, legendary and 0.9 or 0.8)
		if legendary then
			k.ring(Vector3.new(0, top + 0.3, 0), 0.42, CFrame.Angles(math.rad(-12), 0, 0), GOLD, 0.08, 1)
		end
	end
	for _, spec in ipairs(k.rings) do makeRing(root, rootOffset, spec, k.effects) end
	-- Rastro colorido atrás dos pets Raros, Épicos e Lendários.
	if pet.Rarity == "Raro" or pet.Rarity == "Épico" or pet.Rarity == "Lendário" then
		local top0 = Instance.new("Attachment")
		top0.Position = Vector3.new(0, 0.4, 0.5)
		top0.Parent = root
		local bottom0 = Instance.new("Attachment")
		bottom0.Position = Vector3.new(0, -0.4, 0.5)
		bottom0.Parent = root
		local trail = Instance.new("Trail")
		trail.Attachment0 = top0
		trail.Attachment1 = bottom0
		trail.Lifetime = pet.Rarity == "Raro" and 0.45 or 0.7
		trail.LightEmission = 0.3
		trail.Color = ColorSequence.new(pet.Rarity == "Lendário" and GOLD or rarityColor, Color3.fromHex(pet.Color))
		trail.Transparency = NumberSequence.new(0.45, 1)
		trail.Parent = root
		table.insert(k.effects, trail)
	end
	-- Guarda o desenho original de cada peça (relativo ao centro) para animar.
	local layout, parts = {}, {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= shadow then
			layout[part] = part.CFrame
			table.insert(parts, part)
		end
	end
	table.insert(parts, shadow)
	-- Contorno escuro de desenho animado (ligado só nos pets mais próximos).
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = INK
	outline.OutlineTransparency = 0.3
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = model
	-- Pés: passada alternada (quatro patas: diagonais juntas).
	local feet = {}
	for part, offset in pairs(layout) do
		if part.Name == "Foot" then
			local side = offset.Position.X >= 0 and 1 or -1
			feet[part] = offset.Position.Z > 0.2 and -side or side
		end
	end
	local entry = {
		slot = SLOT_OFFSETS[slot] or SLOT_OFFSETS[1],
		outline = outline, feet = feet, floating = FLOATERS[look] == true, motion = k.motion,
		rest = -bottom, pitch = look == "whale" and 0.1 or 0, effects = k.effects,
		model = model, layout = layout, parts = parts, cframes = table.create(#parts), shadow = shadow,
		eyes = k.eyes, root = root, phase = math.random() * 6.28, current = nil,
		nextBlink = os.clock() + math.random(2, 5),
	}
	applyQuality(entry)
	-- Pequeno "pulo" de chegada.
	entry.arrival = os.clock()
	return entry
end

local function clearPlayer(player)
	for _, entry in ipairs(companions[player] or {}) do entry.model:Destroy() end
	companions[player] = nil
end

-- Atributo EquippedPets = "Id1,Id2,…" (publicado pelo servidor); EquippedPet é o formato antigo.
local function build(player)
	clearPlayer(player)
	local text = player:GetAttribute("EquippedPets")
	if type(text) ~= "string" then text = player:GetAttribute("EquippedPet") or "" end
	local list = {}
	for id in string.gmatch(text, "[^,]+") do
		local pet = findPet(id)
		if pet and #list < #SLOT_OFFSETS then
			local entry = buildOne(player, pet, #list + 1)
			if entry then table.insert(list, entry) end
		end
	end
	if #list > 0 then companions[player] = list end
end

local function track(player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function() build(player) end)
	build(player)
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clearPlayer)

playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for _, list in pairs(companions) do
		for _, entry in ipairs(list) do applyQuality(entry) end
	end
end)

local function blink(entry)
	for _, eye in ipairs(entry.eyes) do
		for _, part in ipairs({ eye.white, eye.pupil, eye.shine }) do
			local size = part.Size
			part.Size = Vector3.new(size.X, size.Y * 0.15, size.Z)
			TweenService:Create(part, TweenInfo.new(0.12), { Size = size }):Play()
		end
	end
end

-- Deslocamento animado de uma peça (giro ou balanço em torno de uma dobradiça).
local function motionFrame(motion, t, phase, moving)
	local angle
	if motion.kind == "spin" then
		angle = t * motion.speed
	else
		if motion.walk and not moving then return nil end
		angle = math.sin(t * motion.speed + motion.phase + phase) * motion.amp
	end
	return CFrame.new(motion.center) * CFrame.fromAxisAngle(motion.axis, angle) * CFrame.new(-motion.center)
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.RespectCanCollide = true -- ignora etiquetas invisíveis e peças sem colisão

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true
	local exclude = { folder }
	for player in pairs(companions) do
		if player.Character then table.insert(exclude, player.Character) end
	end
	ground.FilterDescendantsInstances = exclude
	for player, list in pairs(companions) do
		for _, entry in ipairs(list) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				entry.model.Parent = nil
				entry.current = nil
				continue
			end
			local planar = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			local moving = planar.Magnitude > 1
			local bounce
			if entry.floating then
				-- Flutuantes pairam acima do chão, num vaivém lento.
				bounce = reduced and 0 or math.sin(t * 1.6 + entry.phase) * 0.35
			else
				bounce = (reduced or not moving) and 0 or math.abs(math.sin(t * 8 + entry.phase)) * 0.35
			end
			local hop = 0
			if entry.arrival and not reduced then
				local age = t - entry.arrival
				if age < 0.6 then hop = math.sin(age / 0.6 * math.pi) * 1.4 else entry.arrival = nil end
			end
			-- Pulinho de comemoração a cada golpe do dono (só o pet do jogador local).
			if entry.cheer and not reduced then
				local age = t - entry.cheer
				if age < 0.3 then hop += math.sin(age / 0.3 * math.pi) * 0.6 else entry.cheer = nil end
			end
			-- Assenta no chão sob o espaço do pet (andantes pisam; flutuantes pairam).
			local slotFrame = root.CFrame * CFrame.new(entry.slot.X, 0, entry.slot.Z)
			local hit = workspace:Raycast(Vector3.new(slotFrame.X, root.Position.Y + 1, slotFrame.Z), Vector3.new(0, -14, 0), ground)
			local height
			if hit then
				height = hit.Position.Y + entry.rest + (entry.floating and 1.4 or 0) + bounce + hop
			else
				height = root.Position.Y + 0.6 + (entry.floating and 1 or 0) + bounce + hop
			end
			local goal = slotFrame.Rotation + Vector3.new(slotFrame.X, height, slotFrame.Z)
			-- Parado, o pet olha para a câmera (seu pet) ou para o dono (pets dos outros).
			if not moving then
				local camera = workspace.CurrentCamera
				local focus = (player == localPlayer and camera) and camera.CFrame.Position or root.Position
				local flatFocus = Vector3.new(focus.X, goal.Position.Y, focus.Z)
				if (flatFocus - goal.Position).Magnitude > 0.5 then
					goal = CFrame.lookAt(goal.Position, flatFocus)
				end
			end
			if not entry.current or (entry.current.Position - goal.Position).Magnitude > 24 then
				entry.current = goal
			else
				entry.current = entry.current:Lerp(goal, 1 - math.exp(-8 * dt))
			end
			-- Inclinação suave para os lados (e arfagem da baleia ao "nadar").
			local tilt = CFrame.new()
			if not reduced then
				tilt = CFrame.Angles(math.sin(t * 1.6 + entry.phase) * entry.pitch, 0, math.sin(t * 2 + entry.phase) * 0.08)
			end
			local pivot = entry.current * tilt
			local cframes = entry.cframes
			for index, part in ipairs(entry.parts) do
				local offset = entry.layout[part]
				if not offset then
					-- Sombra presa ao chão logo abaixo do pet.
					if hit then
						entry.shadow.Transparency = 0.55
							+ math.clamp((pivot.Position.Y - entry.rest - hit.Position.Y) / 8, 0, 0.4)
						cframes[index] = CFrame.new(pivot.X, hit.Position.Y + 0.05, pivot.Z) * CFrame.Angles(0, 0, math.rad(90))
					else
						entry.shadow.Transparency = 1
						cframes[index] = part.CFrame
					end
					continue
				end
				local motion = not reduced and entry.motion[part]
				local animated = motion and motionFrame(motion, t, entry.phase, moving)
				if animated then
					cframes[index] = pivot * animated * offset
				elseif entry.feet[part] and moving and not reduced then
					-- Passinhos: pés sobem e descem alternados.
					local step = math.max(0, math.sin(t * 12 + entry.feet[part] * math.pi / 2)) * 0.18
					cframes[index] = pivot * CFrame.new(0, step, 0) * offset
				else
					cframes[index] = pivot * offset
				end
			end
			workspace:BulkMoveTo(entry.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
			if not reduced and t > entry.nextBlink then
				entry.nextBlink = t + math.random(25, 55) / 10
				blink(entry)
			end
			if not entry.model.Parent then entry.model.Parent = folder end
		end
	end
end)

playerGui:GetAttributeChangedSignal("GalaxySwing"):Connect(function()
	for _, entry in ipairs(companions[localPlayer] or {}) do entry.cheer = os.clock() end
end)

-- Orçamento de contornos: só os pets mais próximos da câmera (limite de Highlights).
task.spawn(function()
	while true do
		task.wait(0.5)
		local camera = workspace.CurrentCamera
		if camera then
			local budget = lowGraphics() and 4 or 12
			local list = {}
			for _, entries in pairs(companions) do
				for _, entry in ipairs(entries) do
					if entry.model.Parent and entry.current then
						table.insert(list, { entry = entry, distance = (entry.current.Position - camera.CFrame.Position).Magnitude })
					else
						entry.outline.Enabled = false
					end
				end
			end
			table.sort(list, function(a, b) return a.distance < b.distance end)
			for index, item in ipairs(list) do
				item.entry.outline.Enabled = index <= budget and item.distance < 80
			end
		end
	end
end)
