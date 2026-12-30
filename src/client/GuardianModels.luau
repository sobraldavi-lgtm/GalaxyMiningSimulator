-- Bichos gigantes (só apresentação):
--  * GuardianModels.build(guardião) desenha o chefão de um mundo: o bicho que o
--    jogador já conhece, com cara de bravo e um adereço só dele. Mesmo contrato de
--    PetModels.build (modelo, kit, peça raiz);
--  * GuardianModels.enlarge(modelo, kit, escala) amplia qualquer bicho e devolve as
--    peças com a posição de descanso relativa ao chão (também usado nas estátuas).
-- Frente = -Z. Nenhuma peça colide nem recebe clique.
local PetModels = require(script.Parent:WaitForChild("PetModels"))

local GuardianModels = {}
local function hex(value) return Color3.fromHex(value) end
local INK, GOLD, RUBY, WHITE = hex("#1B1A20"), hex("#F2B632"), hex("#E23B5A"), hex("#FFFDF8")
local Smooth, Metal = Enum.Material.SmoothPlastic, Enum.Material.Metal
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

-- Altura do topo da cabeça perto do eixo dela.
local function crownSpot(model, root)
	local at = root.Position
	local top = at.Y
	for _, part in ipairs(model:GetChildren()) do
		local offset = part.Position - at
		if math.abs(offset.X) < 0.3 and math.abs(offset.Z) < 0.45 and part.Transparency < 0.9 then
			local frame, half = part.CFrame, part.Size / 2
			local reach = math.abs(frame.RightVector.Y) * half.X + math.abs(frame.UpVector.Y) * half.Y + math.abs(frame.LookVector.Y) * half.Z
			top = math.max(top, part.Position.Y + math.min(reach, 0.9))
		end
	end
	return v(at.X, top, at.Z)
end

local function crown(k, at, size)
	local base = cf(at) * rot(-6, 0, 5)
	k.part("Coroa", v(0.3, 0.98, 0.98) * size, base * cf(0, 0.1 * size, 0) * rot(0, 0, 90), GOLD, Metal, Enum.PartType.Cylinder)
	for index = 1, 6 do
		local turn = base * rot(0, index * 60, 0)
		k.part("Coroa", v(0.2, 0.34, 0.08) * size, turn * cf(0, 0.36 * size, -0.44 * size), GOLD, Metal)
		k.part("Coroa", v(0.14, 0.14, 0.09) * size, turn * cf(0, 0.54 * size, -0.44 * size) * rot(0, 0, 45), index % 2 == 0 and RUBY or WHITE)
	end
end

local GEAR = {
	-- Mãe do Gato: bobes no cabelo e colar de pérolas.
	cat = function(k, at, root)
		for index, x in ipairs({ -0.36, 0, 0.36 }) do
			local bob = cf(at) * cf(x, 0.1 - math.abs(x) * 0.2, 0.12)
			k.part("Bobe", v(0.3, 0.34, 0.34), bob, index == 2 and hex("#7FD8E8") or hex("#FF7EB6"), Smooth, Enum.PartType.Cylinder)
			k.part("Bobe", v(0.34, 0.12, 0.12), bob, WHITE, Smooth, Enum.PartType.Cylinder)
		end
		for index = -3, 3 do
			k.oval("Perola", v(0.2, 0.2, 0.2), cf(root.Position + v(index * 0.19, -0.74 - (9 - index * index) * 0.018, -0.52)), WHITE)
		end
	end,
	-- Urso Geleira: touca de dormir com pompom.
	bear = function(k, at)
		local cap, stripe = hex("#3E6FB8"), hex("#F4F6FA")
		for index, piece in ipairs({ { 1.1, 0.2, 0 }, { 0.9, 0.26, 0.2 }, { 0.66, 0.26, 0.42 }, { 0.42, 0.26, 0.62 } }) do
			k.part("Touca", v(piece[2], piece[1], piece[1]), cf(at) * cf((index - 1) * 0.09, piece[3], (index - 1) * 0.05) * rot(0, 0, 90 - (index - 1) * 9),
				index % 2 == 1 and stripe or cap, Enum.Material.Fabric, Enum.PartType.Cylinder)
		end
		k.oval("Pompom", v(0.34, 0.34, 0.34), cf(at) * cf(0.42, 0.84, 0.16), stripe, Enum.Material.Fabric)
	end,
}
-- Estes já têm coroa ou topo próprio no desenho original.
local PLAIN = { coxinha = true, cake = true }

function GuardianModels.build(guardian)
	local model, k, root = PetModels.build({ Name = guardian.Name, Look = guardian.Look, Rarity = "Comum" })
	-- Sobrancelhas bravas, uma sobre cada olho.
	local index = 0
	for _, eye in ipairs(table.clone(k.eyes)) do
		if eye.Name == "Olho" then
			index += 1
			local side = index % 2 == 1 and -1 or 1
			local size = eye.Size.Y / 0.48
			k.part("Sobrancelha", v(0.56, 0.15, 0.16) * size, eye.CFrame * cf(0, 0.27 * size, -0.05 * size) * rot(0, 0, side * 20), INK)
		end
	end
	local at = crownSpot(model, root)
	if GEAR[guardian.Look] then GEAR[guardian.Look](k, at, root) elseif not PLAIN[guardian.Look] then crown(k, at, 1) end
	return model, k, root
end

-- Medidas do modelo em pé: chão, topo e meia largura.
local function measure(model)
	local bottom, top, wide = math.huge, -math.huge, 0
	for _, part in ipairs(model:GetChildren()) do
		local frame, half = part.CFrame, part.Size / 2
		local reach = math.abs(frame.RightVector.Y) * half.X + math.abs(frame.UpVector.Y) * half.Y + math.abs(frame.LookVector.Y) * half.Z
		bottom, top = math.min(bottom, frame.Position.Y - reach), math.max(top, frame.Position.Y + reach)
		wide = math.max(wide, math.abs(frame.Position.X) + half.X)
	end
	return bottom, top, wide
end
GuardianModels.measure = measure

-- Amplia as peças. Cada item: { part, rest (descanso, com o chão em y = 0), swing?, center? }.
function GuardianModels.enlarge(model, k, scale)
	local bottom, top = measure(model)
	local lift = cf(0, -bottom * scale, 0)
	local giant = { model = model, items = {}, moving = {}, height = (top - bottom) * scale, scale = scale }
	for _, part in ipairs(model:GetChildren()) do
		local swing = k.motion[part]
		part.Size *= scale
		part.CastShadow = false
		local item = { part = part, size = part.Size, rest = lift * (part.CFrame.Rotation + part.CFrame.Position * scale) }
		if swing then
			item.swing, item.center = swing, lift * cf(swing.center * scale)
			table.insert(giant.moving, item)
		end
		table.insert(giant.items, item)
	end
	return giant
end

-- Descanso de um item com o balanço de caudas, asas e braços no instante `now`.
function GuardianModels.sway(item, now, speed, amount)
	local swing = item.swing
	if not swing then return item.rest end
	local turn = CFrame.fromAxisAngle(swing.axis, math.sin(now * swing.speed * speed + swing.phase) * swing.amp * amount)
	return item.center * turn * item.center:Inverse() * item.rest
end

return GuardianModels
