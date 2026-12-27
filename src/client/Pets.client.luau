-- Companheiros visuais dos pets equipados — de todos os jogadores.
-- Cada cliente desenha os pets de cada jogador a partir do atributo
-- EquippedPets (publicado pelo servidor). O bônus é aplicado só no servidor.
-- Só apresentação: nenhuma peça colide, recebe toque ou intercepta cliques.
-- Direção de arte 8.0: criaturas com personalidade — silhuetas assimétricas,
-- cores chapadas, olhos simples, sem auras, halos, rastros ou faíscas. A
-- raridade aparece como detalhe físico de "animal registrado" da Companhia
-- Orion: plaqueta de identificação, coleira, anel na cauda e pedra no peito.
-- Só o Lendário tem um brilho leve (pedra acesa e luz fraca).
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

local INK = Color3.fromHex("#1A1C1E")
local WHITE = Color3.new(1, 1, 1)
local EYE = Color3.fromHex("#F2EDE3")
local BONE = Color3.fromHex("#E9E1CF")
local ORION = Color3.fromHex("#F26B1D")
local BRASS = Color3.fromHex("#B8902F")
local STEEL = Color3.fromHex("#8E9296")
local DUST = Color3.fromHex("#8C8478")
local Ball, Block, Cylinder, Wedge = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Wedge
local Smooth, Neon, Glass, Metal = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Metal
local FRONT = Vector3.new(0, 0, -1)

-- Espécies que pairam no ar (as demais andam no chão com passinhos).
local FLOATERS = { cloud = true, sun = true, phoenix = true, prism = true, wisp = true, whale = true }

-- Cores da etiqueta de raridade no nome (paleta Orion, legíveis sobre o mundo).
local RARITY_TONE = {
	Comum = "#A39E92", Incomum = "#8CC46A", Raro = "#5FB3BA", ["Épico"] = "#B48ACF", ["Lendário"] = "#E8B42C",
}

local function resolveFont(name, fallback)
	local ok, font = pcall(function() return Enum.Font[name] end)
	return ok and font or fallback
end
local TAG_FONT = resolveFont("Oswald", Enum.Font.GothamBold)
local TAG_SMALL = resolveFont("RobotoMono", Enum.Font.Code)

local function findPet(id)
	for _, pet in ipairs(Config.Pets) do
		if pet.Id == id then return pet end
	end
	return nil
end

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Superfície usada para assentar olhos, boca e acessórios:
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

-- Cor chapada: tira um pouco da saturação "de neon" das cores dos pets.
local function flatColor(color)
	return color:Lerp(DUST, 0.15)
end

-- Construtor com peças posicionadas em relação ao centro do modelo (frente = -Z).
local function kit(model)
	local self = { model = model, eyes = {}, motion = {}, effects = {}, chestFrame = nil, tailPart = nil }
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
	-- Olhos simples (branco osso + pupila tinta, sem brilho), assentados na
	-- superfície da cabeça. options: odd = escala do olho direito (assimetria),
	-- lid = lado (-1/1) com pálpebra caída (lidColor), raise = olho direito mais
	-- alto, look = desvio da pupila em x, mouth = "line" (padrão), "smirk",
	-- "open" ou false (bico/focinho no lugar).
	function self.face(head, y, spread, scale, options)
		scale = scale or 1
		options = options or {}
		for _, side in ipairs({ -1, 1 }) do
			local s = scale * (side == 1 and (options.odd or 1) or 1)
			local frame = surfaceFrame(head, side * spread, y + (side == 1 and (options.raise or 0) or 0), 0.02 * scale)
			local white = self.part("EyeWhite", Ball, Vector3.new(0.34, 0.4, 0.14) * s, frame, EYE)
			local pupil = self.part("Pupil", Ball, Vector3.new(0.19, 0.24, 0.1) * s,
				frame * CFrame.new((options.look or 0) * s, -0.03 * s, -0.04 * s), INK)
			table.insert(self.eyes, { white = white, pupil = pupil })
			if options.lid == side then
				-- Pálpebra meio fechada: cara de sono, desconfiança ou tédio.
				self.part("Palpebra", Block, Vector3.new(0.4, 0.16, 0.12) * s,
					frame * CFrame.new(0, 0.12 * s, -0.04 * s) * CFrame.Angles(0, 0, math.rad(side * 12)),
					options.lidColor or STEEL)
			end
		end
		local mouth = options.mouth
		if mouth == nil then mouth = "line" end
		if mouth == "line" then
			self.part("Mouth", Block, Vector3.new(0.16, 0.05, 0.05) * scale,
				surfaceFrame(head, 0, y - 0.3 * scale, 0.01), INK)
		elseif mouth == "smirk" then
			self.part("Mouth", Block, Vector3.new(0.2, 0.05, 0.05) * scale,
				surfaceFrame(head, 0.06 * scale, y - 0.28 * scale, 0.01) * CFrame.Angles(0, 0, math.rad(14)), INK)
		elseif mouth == "open" then
			self.part("Mouth", Ball, Vector3.new(0.2, 0.13, 0.08) * scale,
				surfaceFrame(head, 0.03 * scale, y - 0.3 * scale, 0.01), INK)
		end
	end
	-- Ponto onde ficam coleira e plaqueta (abaixo da boca, na frente do corpo).
	function self.chest(surface, x, y)
		self.chestFrame = surfaceFrame(surface, x, y, 0.02)
	end
	-- Par de pés (nome "Foot": balançam ao andar). z e tamanho opcionais.
	function self.feet(y, spread, color, z, size)
		for _, side in ipairs({ -1, 1 }) do
			self.part("Foot", Ball, size or Vector3.new(0.42, 0.26, 0.5), CFrame.new(side * spread, y, z or -0.1), color)
		end
	end
	function self.light(parent, color, range, brightness)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = range
		light.Brightness = brightness
		light.Shadows = false
		light.Parent = parent
		table.insert(self.effects, light)
		return light
	end
	-- Balanço (asas, caudas, nadadeiras). walk = só enquanto o dono anda.
	function self.swing(part, hinge, axis, amp, speed, phase, walk)
		self.motion[part] = { kind = "swing", axis = axis, amp = amp, speed = speed, phase = phase or 0,
			center = hinge, walk = walk }
	end
	return self
end

local builders = {}

-- ---------- Terra Nova ----------

-- Lumini: bolota curiosa, uma antena em pé e a outra dobrada.
function builders.blob(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Ball, Vector3.new(1.7, 1.55, 1.55), CFrame.new(), color)
	local belly = k.part("Barriga", Ball, Vector3.new(0.95, 0.7, 0.5), CFrame.new(0.06, -0.38, -0.5), color:Lerp(BONE, 0.5))
	k.face(ellipsoid(Vector3.zero, body.Size), 0.2, 0.33, 1, { odd = 1.15, look = 0.03 })
	local stalk = color:Lerp(INK, 0.35)
	k.part("Antena", Block, Vector3.new(0.1, 0.62, 0.1),
		CFrame.new(-0.35, 0.97, 0) * CFrame.Angles(0, 0, math.rad(14)), stalk)
	k.part("PontaAntena", Ball, Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.43, 1.3, 0), color:Lerp(BONE, 0.3))
	-- Antena direita torta, caída para o lado.
	k.part("Antena", Block, Vector3.new(0.1, 0.45, 0.1),
		CFrame.new(0.42, 0.9, 0.05) * CFrame.Angles(0, 0, math.rad(-52)), stalk)
	k.part("PontaAntena", Ball, Vector3.new(0.24, 0.24, 0.24), CFrame.new(0.62, 1.02, 0.05), color:Lerp(BONE, 0.3))
	k.chest(ellipsoid(belly.Position, belly.Size), 0.06, -0.3)
	k.feet(-0.75, 0.42, color:Lerp(INK, 0.3))
	return body
end

-- Rokko: pedra rabugenta, uma sobrancelha erguida, cristais tortos nas costas.
function builders.rock(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Block, Vector3.new(1.6, 1.4, 1.45), CFrame.Angles(0, 0, math.rad(4)), color, Enum.Material.Slate)
	k.part("Topo", Block, Vector3.new(1.25, 0.4, 1.15), CFrame.new(-0.08, 0.82, 0.05) * CFrame.Angles(0, math.rad(11), math.rad(-5)),
		color:Lerp(WHITE, 0.1), Enum.Material.Slate)
	k.face(flat(-0.725), 0.1, 0.32, 1, { odd = 0.85, mouth = "smirk" })
	k.part("Sobrancelha", Block, Vector3.new(0.34, 0.08, 0.06),
		CFrame.new(-0.32, 0.4, -0.75) * CFrame.Angles(0, 0, math.rad(-10)), INK)
	k.part("Sobrancelha", Block, Vector3.new(0.3, 0.08, 0.06),
		CFrame.new(0.33, 0.5, -0.75) * CFrame.Angles(0, 0, math.rad(22)), INK)
	for index, spec in ipairs({ { -0.45, 0.45, -18 }, { 0.0, 0.75, 6 }, { 0.42, 0.35, 24 } }) do
		k.part("Cristal", Block, Vector3.new(0.26, spec[2], 0.26),
			CFrame.new(spec[1], 1.0 + spec[2] / 2, 0.3) * CFrame.Angles(math.rad(-14), math.rad(40 + index * 7), math.rad(spec[3])),
			Color3.fromHex(index == 2 and "#D9A23A" or "#C8741E"), Glass, 0.05)
	end
	k.chest(flat(-0.725), -0.05, -0.36)
	k.feet(-0.75, 0.45, color:Lerp(INK, 0.35))
	return body
end

-- Nebbi: nuvem sonolenta, sempre com um olho caído.
function builders.cloud(k, color)
	color = flatColor(color):Lerp(BONE, 0.2)
	local body = k.part("Corpo", Ball, Vector3.new(1.55, 1.3, 1.35), CFrame.new(), color)
	for _, spec in ipairs({ { -0.72, -0.12, 1.05 }, { 0.65, -0.05, 0.85 }, { -0.3, 0.48, 0.9 }, { 0.42, 0.42, 0.7 } }) do
		k.part("Nuvem", Ball, Vector3.new(spec[3], spec[3] * 0.85, spec[3] * 0.85), CFrame.new(spec[1], spec[2], 0.15),
			color:Lerp(BONE, 0.25))
	end
	k.face(ellipsoid(Vector3.zero, body.Size), 0.08, 0.3, 1, { lid = 1, lidColor = color:Lerp(INK, 0.15), mouth = "smirk" })
	k.chest(ellipsoid(Vector3.zero, body.Size), 0, -0.36)
	return body
end

-- Zapi: bichinho elétrico agitado, uma orelha dobrada e raios pintados.
function builders.bolt(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Ball, Vector3.new(1.4, 1.4, 1.4), CFrame.new(), color)
	local belly = k.part("Barriga", Ball, Vector3.new(0.8, 0.6, 0.45), CFrame.new(0, -0.32, -0.42), color:Lerp(BONE, 0.55))
	k.face(ellipsoid(Vector3.zero, body.Size), 0.14, 0.29, 1, { odd = 1.1, raise = 0.04, mouth = "open" })
	k.part("Orelha", Block, Vector3.new(0.22, 0.65, 0.18),
		CFrame.new(-0.42, 0.9, 0) * CFrame.Angles(0, 0, math.rad(20)), color)
	k.part("Raio", Block, Vector3.new(0.18, 0.42, 0.16),
		CFrame.new(-0.58, 1.32, 0) * CFrame.Angles(0, 0, math.rad(-30)), INK:Lerp(color, 0.3))
	-- Orelha direita dobrada para trás.
	k.part("Orelha", Block, Vector3.new(0.22, 0.5, 0.18),
		CFrame.new(0.45, 0.88, 0.12) * CFrame.Angles(math.rad(38), 0, math.rad(-28)), color)
	local tail = k.part("Cauda", Block, Vector3.new(0.2, 0.7, 0.2),
		CFrame.new(0.25, 0.1, 0.85) * CFrame.Angles(math.rad(40), 0, math.rad(-30)), color:Lerp(INK, 0.2))
	k.swing(tail, Vector3.new(0, -0.1, 0.6), Vector3.yAxis, 0.35, 5)
	k.tailPart = tail
	k.chest(ellipsoid(belly.Position, belly.Size), 0, -0.3)
	k.feet(-0.65, 0.36, color:Lerp(INK, 0.3))
	return body
end

-- Glacio: cubo de gelo impassível, picos de gelo tortos.
function builders.ice(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Block, Vector3.new(1.4, 1.4, 1.4), CFrame.Angles(0, math.rad(-4), math.rad(-3)), color, Glass, 0.2)
	k.part("Nucleo", Ball, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0.05, -0.05, 0.1), color:Lerp(BONE, 0.3))
	k.face(flat(-0.72), 0.12, 0.3, 1, { lid = -1, lidColor = color:Lerp(BONE, 0.4), mouth = "line" })
	for index, spec in ipairs({ { -0.05, 0.8, -8 }, { -0.42, 0.45, 18 }, { 0.38, 0.6, -28 } }) do
		k.part("Pico", Block, Vector3.new(0.28, spec[2], 0.28),
			CFrame.new(spec[1], 0.68 + spec[2] / 2, index * 0.06) * CFrame.Angles(0, math.rad(40), math.rad(spec[3])),
			Color3.fromHex("#D6E6EC"), Enum.Material.Ice)
	end
	k.chest(flat(-0.72), 0, -0.4)
	k.feet(-0.75, 0.38, color:Lerp(INK, 0.25))
	return body
end

-- Solari: solzinho convencido, raios de comprimentos diferentes (parados).
function builders.sun(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Ball, Vector3.new(1.55, 1.55, 1.55), CFrame.new(), color)
	k.face(ellipsoid(Vector3.zero, body.Size), 0.12, 0.32, 1, { lid = -1, lidColor = color:Lerp(INK, 0.15), mouth = "smirk" })
	local lengths = { 0.5, 0.32, 0.45, 0.28, 0.55, 0.36, 0.42 }
	for index, length in ipairs(lengths) do
		local angle = (index - 1) / #lengths * math.pi * 2 + 0.3
		local radius = 0.72 + length / 2
		k.part("Raio", Block, Vector3.new(0.26, length, 0.26),
			CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius, 0.2) * CFrame.Angles(0, 0, angle - math.pi / 2)
				* CFrame.Angles(0, math.rad(45), 0),
			Color3.fromHex(index % 2 == 0 and "#C8741E" or "#D9A23A"))
	end
	k.chest(ellipsoid(Vector3.zero, body.Size), 0, -0.42)
	return body
end

-- ---------- Vulkar ----------

-- Pyrra: salamandra de quatro patas, crista torta e ponta da cauda queimada.
function builders.salamander(k, color)
	color = flatColor(color)
	local crest = Color3.fromHex("#D9A23A")
	local body = k.part("Corpo", Ball, Vector3.new(1.2, 0.9, 1.6), CFrame.new(0, -0.15, 0.2), color)
	local head = k.part("Cabeca", Ball, Vector3.new(1.25, 1.05, 1.05), CFrame.new(0, 0.25, -0.55), color)
	k.part("Barriga", Ball, Vector3.new(0.85, 0.5, 1.2), CFrame.new(0, -0.4, 0.1), color:Lerp(crest, 0.5))
	k.face(ellipsoid(head.Position, head.Size), 0.33, 0.27, 0.85, { odd = 0.85, look = -0.03, mouth = "smirk" })
	for index, spec in ipairs({ { 0.78, -0.55, 0.32 }, { 0.32, 0.05, 0.22 }, { 0.27, 0.5, 0.28 } }) do
		k.part("Crista", Block, Vector3.new(0.14, spec[3], spec[3]),
			CFrame.new(0.03 * index, spec[1], spec[2]) * CFrame.Angles(math.rad(40 + index * 6), 0, math.rad(index * 4)), crest)
	end
	for _, spec in ipairs({ { -0.28, 0.2, 0.3 }, { 0.3, 0.55, 0.22 } }) do
		k.part("Pinta", Ball, Vector3.new(spec[3], 0.12, spec[3]), CFrame.new(spec[1], 0.25, spec[2]), color:Lerp(INK, 0.35))
	end
	local hinge = Vector3.new(0, -0.2, 0.8)
	local tail = k.part("Cauda", Ball, Vector3.new(0.45, 0.4, 0.85), CFrame.new(0, -0.25, 1.15) * CFrame.Angles(math.rad(-15), 0, 0), color)
	local tip = k.part("PontaCauda", Ball, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, -0.12, 1.58), color:Lerp(INK, 0.45))
	k.swing(tail, hinge, Vector3.yAxis, 0.35, 4)
	k.swing(tip, hinge, Vector3.yAxis, 0.35, 4)
	k.tailPart = tail
	k.chest(ellipsoid(head.Position, head.Size), 0, -0.07)
	local feet = color:Lerp(INK, 0.3)
	k.feet(-0.6, 0.42, feet, -0.25, Vector3.new(0.32, 0.22, 0.38))
	k.feet(-0.6, 0.42, feet, 0.6, Vector3.new(0.32, 0.22, 0.38))
	return body
end

-- Magmor: golem de basalto mal-humorado, ombros desiguais, rachaduras pintadas.
function builders.golem(k, color)
	local rock = Color3.fromHex("#3A302C")
	local crack = flatColor(color):Lerp(Color3.fromHex("#C8741E"), 0.4)
	local body = k.part("Corpo", Block, Vector3.new(1.5, 1.3, 1.2), CFrame.Angles(0, 0, math.rad(-3)), rock, Enum.Material.Basalt)
	k.part("Topo", Ball, Vector3.new(1.0, 0.4, 0.85), CFrame.new(0.1, 0.66, 0.05), flatColor(color):Lerp(rock, 0.3),
		Enum.Material.CrackedLava)
	k.face(flat(-0.6), 0.15, 0.32, 0.95, { odd = 0.8, mouth = "open" })
	k.part("Sobrancelha", Block, Vector3.new(0.4, 0.1, 0.06),
		CFrame.new(-0.3, 0.46, -0.63) * CFrame.Angles(0, 0, math.rad(-18)), rock:Lerp(WHITE, 0.15))
	k.part("Sobrancelha", Block, Vector3.new(0.3, 0.09, 0.06),
		CFrame.new(0.33, 0.42, -0.63) * CFrame.Angles(0, 0, math.rad(8)), rock:Lerp(WHITE, 0.15))
	for _, side in ipairs({ -1, 1 }) do
		-- Ombro esquerdo maior que o direito.
		local size = side < 0 and 0.7 or 0.55
		local shoulder = CFrame.new(side * 0.92, 0.3 + (side < 0 and 0.05 or 0), 0.05)
			* CFrame.Angles(math.rad(15), math.rad(20 * side), math.rad(side * 12))
		k.part("Ombro", Block, Vector3.new(size, size, size), shoulder, rock:Lerp(WHITE, 0.06), Enum.Material.Basalt)
		local arm = k.part("Braco", Block, Vector3.new(0.48, side < 0 and 0.82 or 0.7, 0.5), CFrame.new(side * 0.98, -0.3, -0.02),
			rock, Enum.Material.Basalt)
		k.swing(arm, Vector3.new(side * 0.98, 0.1, 0), Vector3.xAxis, 0.4, 12, side * math.pi / 2, true)
	end
	for _, spec in ipairs({ { 0.48, -0.32, 0.35, 0.4 }, { -0.5, 0.2, -0.6, 0.28 } }) do
		k.part("Fenda", Block, Vector3.new(0.07, spec[4], 0.04), CFrame.new(spec[1], spec[2], -0.61) * CFrame.Angles(0, 0, spec[3]),
			crack)
	end
	k.chest(flat(-0.6), -0.05, -0.3)
	k.feet(-0.7, 0.42, rock:Lerp(INK, 0.3), -0.05, Vector3.new(0.5, 0.3, 0.55))
	return body
end

-- Fênix: ave pequena e orgulhosa, crista torta, asas de tamanhos diferentes.
function builders.phoenix(k, color)
	color = flatColor(color)
	local flame = Color3.fromHex("#D2651E")
	local ember = Color3.fromHex("#A8361C")
	local body = k.part("Corpo", Ball, Vector3.new(1.3, 1.3, 1.25), CFrame.new(), color)
	local head = ellipsoid(Vector3.zero, body.Size)
	local chest = k.part("Peito", Ball, Vector3.new(0.85, 0.7, 0.45), CFrame.new(0, -0.3, -0.42), color:Lerp(BONE, 0.5))
	k.face(head, 0.18, 0.27, 0.85, { lid = -1, lidColor = color:Lerp(flame, 0.3), mouth = false })
	k.part("Bico", Wedge, Vector3.new(0.22, 0.18, 0.3), CFrame.new(0.02, 0.0, surfaceZ(head, 0, 0) - 0.1), flame)
	for _, spec in ipairs({ { -0.16, 0.42, 0.5 }, { 0.02, 0.62, -0.1 }, { 0.2, 0.36, -0.6 } }) do
		k.part("Crista", Block, Vector3.new(0.14, spec[2], 0.14),
			CFrame.new(spec[1], 0.6 + spec[2] / 2, 0.08) * CFrame.Angles(0.2, 0, spec[3]), spec[1] > 0 and flame or color:Lerp(flame, 0.4))
	end
	for _, side in ipairs({ -1, 1 }) do
		local span = side < 0 and 1 or 0.85
		local hinge = Vector3.new(side * 0.55, 0.1, 0.15)
		local wing = k.part("Asa", Ball, Vector3.new(0.9 * span, 0.16, 0.7),
			CFrame.new(side * (0.55 + 0.4 * span), 0.15, 0.15) * CFrame.Angles(0, 0, side * 0.35), color:Lerp(flame, 0.3))
		local tip = k.part("PenaAsa", Block, Vector3.new(0.5 * span, 0.12, 0.3),
			CFrame.new(side * (0.55 + 0.87 * span), 0.35, 0.25) * CFrame.Angles(0, 0, side * 0.6), flame)
		k.swing(wing, hinge, Vector3.zAxis, side * 0.45, 7)
		k.swing(tip, hinge, Vector3.zAxis, side * 0.45, 7)
	end
	local tailHinge = Vector3.new(0, -0.2, 0.55)
	for _, side in ipairs({ -1, 0, 1 }) do
		local length = side == 0 and 1.0 or (side < 0 and 0.85 or 0.65)
		local feather = k.part("Cauda", Block, Vector3.new(0.16, 0.12, length),
			CFrame.new(side * 0.15, -0.4, 0.6 + length * 0.42) * CFrame.Angles(0, side * 0.35, 0) * CFrame.Angles(0.5, 0, 0),
			side == 0 and ember or flame)
		k.swing(feather, tailHinge, Vector3.xAxis, 0.12, 3, side * 0.4)
		if side == 0 then k.tailPart = feather end
	end
	for _, side in ipairs({ -1, 1 }) do
		k.part("Garra", Ball, Vector3.new(0.2, 0.16, 0.24), CFrame.new(side * 0.2, -0.66, -0.05), flame)
	end
	k.chest(ellipsoid(chest.Position, chest.Size), 0, -0.2)
	return body
end

-- ---------- Cryon ----------

-- Pinguix: pinguim de cachecol vermelho, topete arrepiado de um lado.
function builders.penguin(k, color)
	local back = flatColor(color):Lerp(Color3.fromHex("#22364F"), 0.6)
	local orange = Color3.fromHex("#D9862E")
	local scarf = Color3.fromHex("#B23A2E")
	local body = k.part("Corpo", Ball, Vector3.new(1.35, 1.65, 1.3), CFrame.new(), back)
	local patch = k.part("Rosto", Ball, Vector3.new(1.15, 1.4, 0.75), CFrame.new(0, -0.02, -0.33), BONE)
	local head = ellipsoid(patch.Position, patch.Size)
	k.face(head, 0.42, 0.24, 0.85, { odd = 1.12, look = 0.03, mouth = false })
	k.part("Bico", Wedge, Vector3.new(0.22, 0.16, 0.26), CFrame.new(0, 0.22, surfaceZ(head, 0, 0.22) - 0.08), orange)
	k.part("Cachecol", Cylinder, Vector3.new(0.2, 1.5, 1.5), CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(86)), scarf)
	k.part("PontaCachecol", Block, Vector3.new(0.26, 0.5, 0.1),
		CFrame.new(0.32, -0.28, surfaceZ(head, 0.32, -0.28) - 0.06) * CFrame.Angles(0, 0, 0.2), scarf)
	k.part("Topete", Block, Vector3.new(0.14, 0.32, 0.14), CFrame.new(0.08, 0.9, 0) * CFrame.Angles(0, math.rad(45), math.rad(-28)),
		back:Lerp(INK, 0.2))
	k.part("Topete", Block, Vector3.new(0.12, 0.22, 0.12), CFrame.new(-0.08, 0.86, 0.05) * CFrame.Angles(0, math.rad(45), math.rad(18)),
		back:Lerp(INK, 0.2))
	for _, side in ipairs({ -1, 1 }) do
		local flipper = k.part("Nadadeira", Ball, Vector3.new(0.2, 0.8, 0.42),
			CFrame.new(side * 0.7, -0.05, 0.05) * CFrame.Angles(0, 0, side * 0.3), back)
		k.swing(flipper, Vector3.new(side * 0.6, 0.3, 0.05), Vector3.zAxis, side * 0.25, 5)
	end
	k.chest(head, -0.12, -0.32)
	k.feet(-0.8, 0.3, orange)
	return body
end

-- Yetin: yeti grandalhão e tímido, um chifre quebrado.
function builders.yeti(k, color)
	color = flatColor(color):Lerp(BONE, 0.3)
	local skin = Color3.fromHex("#8FA3B8")
	local body = k.part("Corpo", Ball, Vector3.new(1.6, 1.6, 1.45), CFrame.new(), color)
	local patch = k.part("Rosto", Ball, Vector3.new(1.0, 0.78, 0.5), CFrame.new(0, 0.1, -0.56), skin)
	local head = ellipsoid(patch.Position, patch.Size)
	k.face(head, 0.2, 0.26, 0.85, { look = 0.04, raise = -0.03, mouth = "open" })
	k.part("Presa", Block, Vector3.new(0.06, 0.08, 0.04), CFrame.new(-0.02, -0.02, surfaceZ(head, 0, -0.02) - 0.05), BONE)
	for _, spec in ipairs({ { -0.3, 0.72, 0.08, 0.5 }, { 0.05, 0.8, 0.05, 0.4 }, { 0.3, 0.68, 0.1, 0.32 } }) do
		k.part("Pelo", Ball, Vector3.new(spec[4], spec[4] * 0.9, spec[4]), CFrame.new(spec[1], spec[2], spec[3]), color)
	end
	for _, side in ipairs({ -1, 1 }) do
		-- Chifre direito quebrado (curto e sem ponta).
		local broken = side > 0
		k.part("Chifre", Block, Vector3.new(0.22, broken and 0.26 or 0.45, 0.22),
			CFrame.new(side * 0.6, broken and 0.68 or 0.74, 0.05) * CFrame.Angles(0, 0, -side * 0.45), Color3.fromHex("#B8CCD6"),
			Enum.Material.Ice)
		if not broken then
			k.part("PontaChifre", Block, Vector3.new(0.15, 0.28, 0.15),
				CFrame.new(side * 0.68, 1.08, 0.05) * CFrame.Angles(0, 0, side * 0.15), Color3.fromHex("#D6E6EC"), Enum.Material.Ice)
		end
		local arm = k.part("Braco", Ball, Vector3.new(0.45, 0.8, 0.5),
			CFrame.new(side * 0.82, -0.12, 0) * CFrame.Angles(0, 0, side * 0.25), color)
		k.swing(arm, Vector3.new(side * 0.8, 0.25, 0), Vector3.xAxis, 0.35, 12, side * math.pi / 2, true)
	end
	k.chest(ellipsoid(Vector3.zero, body.Size), 0, -0.38)
	k.feet(-0.75, 0.38, skin, -0.1, Vector3.new(0.5, 0.28, 0.58))
	return body
end

-- Aurora: raposa esperta, uma orelha caída e cauda com ponta verde-água.
function builders.fox(k, color)
	local fur = flatColor(color):Lerp(BONE, 0.55)
	local tipColor = Color3.fromHex("#5FA89A")
	local body = k.part("Corpo", Ball, Vector3.new(1.0, 0.9, 1.35), CFrame.new(0, -0.25, 0.3), fur)
	local headPart = k.part("Cabeca", Ball, Vector3.new(1.25, 1.1, 1.05), CFrame.new(0, 0.3, -0.3), fur)
	local head = ellipsoid(headPart.Position, headPart.Size)
	local chest = k.part("Peito", Ball, Vector3.new(0.62, 0.55, 0.4), CFrame.new(0, -0.2, -0.32), BONE)
	k.part("Focinho", Ball, Vector3.new(0.5, 0.36, 0.5), CFrame.new(0, 0.12, -0.8), BONE)
	k.part("Nariz", Ball, Vector3.new(0.16, 0.12, 0.1), CFrame.new(0, 0.2, -1.04), INK)
	k.face(head, 0.5, 0.28, 0.85, { lid = 1, lidColor = fur:Lerp(INK, 0.15), look = -0.03, mouth = false })
	for _, side in ipairs({ -1, 1 }) do
		-- Orelha direita tombada para o lado.
		local droop = side > 0
		local ear = CFrame.new(side * (droop and 0.45 or 0.36), droop and 0.8 or 0.86, -0.25)
			* CFrame.Angles(0, 0, -side * (droop and 0.75 or 0.25)) * CFrame.Angles(0, 0, math.pi / 4)
		k.part("Orelha", Block, Vector3.new(0.38, 0.38, 0.12), ear, fur)
		k.part("OrelhaInterna", Block, Vector3.new(0.22, 0.22, 0.06), ear * CFrame.new(0, 0, -0.07), flatColor(color):Lerp(INK, 0.2))
	end
	local hinge = Vector3.new(0, -0.15, 0.75)
	local tail = k.part("Cauda", Ball, Vector3.new(0.55, 0.55, 1.0), CFrame.new(0, 0.08, 1.26) * CFrame.Angles(-0.6, 0, 0),
		flatColor(color))
	local tip = k.part("PontaCauda", Ball, Vector3.new(0.48, 0.48, 0.6), CFrame.new(0, 0.45, 1.62) * CFrame.Angles(-0.9, 0, 0), tipColor)
	k.swing(tail, hinge, Vector3.yAxis, 0.35, 4)
	k.swing(tip, hinge, Vector3.yAxis, 0.35, 4)
	k.tailPart = tail
	k.chest(ellipsoid(chest.Position, chest.Size), 0, -0.1)
	local socks = flatColor(color):Lerp(INK, 0.3)
	k.feet(-0.65, 0.28, socks, -0.05, Vector3.new(0.3, 0.22, 0.36))
	k.feet(-0.65, 0.28, socks, 0.6, Vector3.new(0.3, 0.22, 0.36))
	return body
end

-- ---------- Nebulon ----------

-- Prismo: losango de vidro meio torto, casco facetado atrás (parado), uma lasca
-- quebrada na coroa.
function builders.prism(k, color)
	color = flatColor(color)
	local body = k.part("Corpo", Block, Vector3.new(1.15, 1.15, 0.9), CFrame.Angles(0, 0, math.pi / 4 + 0.08), color, Glass, 0.15)
	k.part("Casco", Block, Vector3.new(1.4, 1.3, 0.5), CFrame.new(0.05, 0, 0.25) * CFrame.Angles(0, 0, math.pi / 4 - 0.12),
		color:Lerp(Color3.fromHex("#4A3A6A"), 0.5))
	k.part("Nucleo", Ball, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, 0.1), color:Lerp(BONE, 0.4))
	k.face(flat(-0.45), 0.1, 0.26, 0.85, { odd = 0.85, raise = 0.05 })
	k.part("Coroa", Block, Vector3.new(0.3, 0.3, 0.3),
		CFrame.new(-0.08, 1.02, 0) * CFrame.Angles(math.pi / 4, 0.3, math.pi / 4), Color3.fromHex("#B8CCD6"), Glass, 0.1)
	k.part("Coroa", Block, Vector3.new(0.18, 0.2, 0.18),
		CFrame.new(0.22, 0.9, 0) * CFrame.Angles(0.4, 0.2, -0.6), Color3.fromHex("#B8CCD6"), Glass, 0.1)
	for _, side in ipairs({ -1, 1 }) do
		local fin = k.part("Aleta", Block, Vector3.new(0.35, side < 0 and 0.4 or 0.3, 0.2),
			CFrame.new(side * 0.8, -0.15, 0.05) * CFrame.Angles(0, 0, math.pi / 4), color:Lerp(BONE, 0.3), Glass, 0.1)
		k.swing(fin, Vector3.new(side * 0.6, -0.15, 0.05), Vector3.zAxis, side * 0.2, 3)
	end
	k.chest(flat(-0.45), 0, -0.36)
	return body
end

-- Vazix: espírito do vazio, corpo escuro, um olho maior e cauda de fumaça.
function builders.wisp(k, color)
	local void = Color3.fromHex("#2A2238"):Lerp(color, 0.25)
	local body = k.part("Corpo", Ball, Vector3.new(1.3, 1.35, 1.2), CFrame.new(), void)
	k.face(ellipsoid(Vector3.zero, body.Size), 0.15, 0.27, 0.9, { odd = 1.3, look = 0.04, mouth = "open" })
	local hinge = Vector3.new(0, -0.4, 0.1)
	local tail = k.part("Cauda", Ball, Vector3.new(0.85, 0.75, 0.8), CFrame.new(0.05, -0.75, 0.1), void)
	local wisp = k.part("PontaCauda", Ball, Vector3.new(0.45, 0.5, 0.45), CFrame.new(0.18, -1.12, 0.2), void:Lerp(BONE, 0.2))
	k.swing(tail, hinge, Vector3.zAxis, 0.2, 3)
	k.swing(wisp, hinge, Vector3.zAxis, 0.3, 3)
	k.tailPart = tail
	k.part("Chama", Block, Vector3.new(0.3, 0.36, 0.3), CFrame.new(-0.1, 0.78, 0.05) * CFrame.Angles(0, math.pi / 4, math.pi / 4 + 0.3),
		flatColor(color))
	k.chest(ellipsoid(Vector3.zero, body.Size), 0, -0.34)
	return body
end

-- Astralis: baleia dourada-clara serena, olhos meio fechados, manchas no dorso.
function builders.whale(k, color)
	color = flatColor(color)
	local spot = Color3.fromHex("#C9A64A")
	local body = k.part("Corpo", Ball, Vector3.new(1.6, 1.35, 2.4), CFrame.new(0, 0, 0.25), color)
	local belly = k.part("Barriga", Ball, Vector3.new(1.15, 0.75, 2.0), CFrame.new(0, -0.32, 0.15), BONE)
	k.face(ellipsoid(body.Position, body.Size), 0.12, 0.36, 0.9, { lid = -1, lidColor = color:Lerp(INK, 0.1), mouth = "smirk" })
	for _, side in ipairs({ -1, 1 }) do
		local fin = k.part("Nadadeira", Ball, Vector3.new(side < 0 and 0.7 or 0.6, 0.1, 0.38),
			CFrame.new(side * 0.9, -0.3, -0.1) * CFrame.Angles(0, 0, -side * 0.45), color:Lerp(spot, 0.4))
		k.swing(fin, Vector3.new(side * 0.65, -0.25, -0.1), Vector3.zAxis, side * 0.25, 2.5)
	end
	local hinge = Vector3.new(0, 0.05, 1.2)
	local stem = k.part("Cauda", Ball, Vector3.new(0.6, 0.5, 0.9), CFrame.new(0, 0.15, 1.5) * CFrame.Angles(-0.25, 0, 0), color)
	k.swing(stem, hinge, Vector3.xAxis, 0.2, 2.2)
	k.tailPart = stem
	for _, side in ipairs({ -1, 1 }) do
		local fluke = k.part("Barbatana", Ball, Vector3.new(0.75, 0.1, 0.42),
			CFrame.new(side * 0.38, 0.28, 1.95) * CFrame.Angles(0, -side * 0.5, 0), color:Lerp(spot, 0.6))
		k.swing(fluke, hinge, Vector3.xAxis, 0.2, 2.2)
	end
	for _, spec in ipairs({ { -0.25, 0.63, 0.0, 0.22 }, { 0.22, 0.65, 0.45, 0.16 }, { -0.05, 0.6, 0.9, 0.12 } }) do
		k.part("Mancha", Ball, Vector3.new(spec[4], spec[4] * 0.6, spec[4]), CFrame.new(spec[1], spec[2], spec[3]), spot)
	end
	k.chest(ellipsoid(belly.Position, belly.Size), 0, -0.3)
	return body
end

-- ---------- Detalhe de raridade ----------

-- Animal registrado na Companhia Orion:
--   Comum    = plaqueta osso com faixa laranja;
--   Incomum  = + coleira laranja;
--   Raro     = coleira + plaqueta de aço + anel na cauda;
--   Épico    = coleira + pedra no peito (vidro) + anel na cauda;
--   Lendário = coleira de latão + pedra levemente acesa + anel de latão + luz fraca.
local function rarityDetail(k, pet, root)
	local rarity = pet.Rarity
	local legendary = rarity == "Lendário"
	local stoneColor = Color3.fromHex(Config.Rarities[rarity] or "#FFFFFF"):Lerp(DUST, 0.3)
	local chest = k.chestFrame or root.CFrame * CFrame.new(0, -root.Size.Y * 0.3, -root.Size.Z / 2 - 0.02)
	if rarity ~= "Comum" then
		k.part("Coleira", Block, Vector3.new(0.52, 0.1, 0.08), chest * CFrame.Angles(0, 0, math.rad(-5)),
			legendary and BRASS or ORION, legendary and Metal or Smooth)
	end
	local hang = chest * CFrame.new(0.05, -0.14, -0.01)
	if rarity == "Comum" or rarity == "Incomum" or rarity == "Raro" then
		local steel = rarity == "Raro"
		local tag = k.part("Plaqueta", Block, Vector3.new(0.2, 0.15, 0.04), hang * CFrame.Angles(0, 0, math.rad(9)),
			steel and STEEL or BONE, steel and Metal or Smooth)
		if not steel then
			k.part("FaixaPlaqueta", Block, Vector3.new(0.2, 0.035, 0.045), tag.CFrame * CFrame.new(0, 0.035, 0), ORION)
		end
	else
		local stone = k.part("PedraPeito", Block, Vector3.new(0.18, 0.18, 0.12), hang * CFrame.Angles(0, 0, math.rad(45)),
			legendary and stoneColor:Lerp(WHITE, 0.2) or stoneColor, legendary and Neon or Glass, legendary and 0.1 or 0.05)
		if legendary then k.light(stone, stoneColor, 5, 0.5) end
	end
	local tail = k.tailPart
	if tail and (rarity == "Raro" or rarity == "Épico" or legendary) then
		-- Anel em volta da cauda, perto da ponta; balança junto com ela.
		local size = tail.Size
		local frame, diameter
		if tail.Shape == Ball then
			-- Bola: anel deslocado para a ponta (fora do miolo), um pouco maior que a seção.
			frame = tail.CFrame * CFrame.new(0, 0, size.X * 0.22) * CFrame.Angles(0, math.rad(90), 0)
			diameter = size.X * 0.95 + 0.04
		elseif size.Z >= size.Y then
			frame = tail.CFrame * CFrame.new(0, 0, size.Z * 0.22) * CFrame.Angles(0, math.rad(90), 0)
			diameter = math.max(size.X, size.Y) * 1.45 + 0.04
		else
			frame = tail.CFrame * CFrame.new(0, size.Y * 0.22, 0) * CFrame.Angles(0, 0, math.rad(90))
			diameter = math.max(size.X, size.Z) * 1.45 + 0.04
		end
		local ring = k.part("AnelCauda", Cylinder, Vector3.new(0.09, diameter, diameter), frame, legendary and BRASS or STEEL, Metal)
		k.motion[ring] = k.motion[tail]
	end
end

-- ---------- Montagem ----------

-- Caixa vertical das peças (para assentar no chão, sombra e etiqueta).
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
	label.Font = TAG_FONT
	label.TextSize = 19
	label.Text = pet.Name
	label.TextColor3 = Color3.fromHex("#F2EDE3")
	label.TextStrokeColor3 = INK
	label.TextStrokeTransparency = 0
	label.Parent = tag
	local bonus = Instance.new("TextLabel")
	bonus.Position = UDim2.fromOffset(0, 21)
	bonus.Size = UDim2.new(1, 0, 0, 16)
	bonus.BackgroundTransparency = 1
	bonus.Font = TAG_SMALL
	bonus.TextSize = 12
	bonus.RichText = true
	bonus.Text = (owner == localPlayer and "" or owner.DisplayName .. " | ")
		.. string.format('<font color="%s">%s</font> +%d%%', RARITY_TONE[pet.Rarity] or "#A39E92", pet.Rarity,
			math.round(pet.Bonus * 100))
	bonus.TextColor3 = Color3.fromHex("#8CC46A")
	bonus.TextStrokeColor3 = INK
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
	-- Detalhe físico de raridade (plaqueta, coleira, anel, pedra); falha aqui não
	-- derruba o pet, só deixa de mostrar o detalhe.
	local detailOk, detailError = pcall(rarityDetail, k, pet, root)
	if not detailOk then warn("[Pets] detalhe de raridade", look, detailError) end
	local bottom, top, width = measure(model)
	local shadow = decorate(model, root, pet, player, top - rootOffset.Position.Y + 0.9, width)
	-- Guarda o desenho original de cada peça (relativo ao centro) para animar.
	local layout, parts = {}, {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= shadow then
			layout[part] = part.CFrame
			table.insert(parts, part)
		end
	end
	table.insert(parts, shadow)
	-- Contorno tinta fino, como nos ícones (ligado só nos pets mais próximos).
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = INK
	outline.OutlineTransparency = 0.35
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
		for _, part in ipairs({ eye.white, eye.pupil }) do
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
