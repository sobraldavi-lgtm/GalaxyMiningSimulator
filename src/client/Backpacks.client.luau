-- Mochila de Poeira Cósmica visível nas costas de cada jogador (só apresentação).
-- Cada cliente desenha a mochila de todos a partir do atributo EquippedBackpack.
-- O visual evolui com o nível da mochila, e o tamanho cresce de leve (90% → 125%):
--   1–3   lona com bolso;            4–7   + cápsulas laterais de poeira;
--   8–11  corpo metálico e antena;   12–15 + propulsores;   16–20 lendária com halo.
-- Mochilas de planeta (campo Planet), detalhe crescendo dentro do planeta:
--   Vulkar  = tanque de basalto com janela de magma e aletas de calor;
--   Cryon   = cápsula de gelo com tampa de neve, cristais e pingentes;
--   Nebulon = placa do vazio com núcleo prismático flutuante, anel e luas.
-- A cápsula/janela/núcleo mostra a carga real do jogador local (outros: meia carga).
-- Peças locais sem colisão/consulta/toque e sem massa; no máximo 25 por mochila.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyBackpacks"
folder.Parent = workspace

local MAX_PARTS = 25
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local STRAP = Color3.fromHex("#1C1430")
local GOLD = Color3.fromHex("#FFC531")
local VERTICAL = CFrame.Angles(0, 0, math.rad(90)) -- eixo do cilindro na vertical
local FACING = CFrame.Angles(0, math.rad(90), 0) -- eixo do cilindro para fora das costas
local cylinder, ball, block = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Nível, escala e posição dentro do planeta de cada mochila.
local tiers = {}
local count = #Config.Backpacks
for index, backpack in ipairs(Config.Backpacks) do
	local rank = 1
	if backpack.Planet then
		for _, other in ipairs(Config.Backpacks) do
			if other.Planet == backpack.Planet and other.Price < backpack.Price then rank += 1 end
		end
	end
	tiers[backpack.Id] = { Index = index, Color = Color3.fromHex(backpack.Color or "#9AA3B5"), Name = backpack.Name,
		Planet = backpack.Planet, Rank = math.clamp(rank, 1, 3),
		Scale = 0.9 + 0.35 * (index - 1) / math.max(1, count - 1) }
end

-- Peças em coordenadas das costas: +Z para fora, +Y para cima (sem escala).
-- Campos extras: fill (indicador de carga), role (animação), emit (partículas).
local function design(info)
	local parts = {}
	local color = info.Color
	local tier = info.Index
	local rank = info.Rank
	local function add(name, cframe, size, partColor, material, shape, transparency, extra)
		local spec = { name = name, cframe = cframe, size = size, color = partColor,
			material = material or Enum.Material.SmoothPlastic, shape = shape or block,
			transparency = transparency or 0 }
		if extra then
			for key, value in pairs(extra) do spec[key] = value end
		end
		table.insert(parts, spec)
	end

	-- Alças por cima dos ombros e chaveiro em todas.
	for _, side in ipairs({ -1, 1 }) do
		add("Strap", CFrame.new(side * 0.5, 0.95, -0.05), Vector3.new(0.2, 0.18, 0.75), STRAP, Enum.Material.Fabric)
	end
	add("Charm", CFrame.new(-0.6, -0.8, 0.9) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.2, 0.2, 0.06),
		info.Planet and color:Lerp(WHITE, 0.3) or GOLD, Enum.Material.Neon)

	if info.Planet == "Vulkar" then
		local basalt, iron = Color3.fromHex("#2B1F1C"), Color3.fromHex("#45302A")
		add("Plate", CFrame.new(0, 0, 0.06), Vector3.new(1.3, 1.7, 0.12), Color3.fromHex("#241A18"), Enum.Material.Metal)
		add("Tank", CFrame.new(0, 0, 0.68) * VERTICAL, Vector3.new(1.8, 1.15, 1.15), basalt, Enum.Material.Basalt, cylinder)
		for _, y in ipairs({ -0.92, 0.92 }) do
			add("TankCap", CFrame.new(0, y, 0.68) * VERTICAL, Vector3.new(0.16, 1.27, 1.27), iron, Enum.Material.Metal, cylinder)
		end
		-- Chaminé com brasa acesa (solta faíscas para cima).
		add("Vent", CFrame.new(0.3, 1.15, 0.68) * VERTICAL, Vector3.new(0.4, 0.4, 0.4), iron, Enum.Material.Metal, cylinder)
		add("Flame", CFrame.new(0.3, 1.38, 0.68), Vector3.new(0.3, 0.3, 0.3), color, Enum.Material.Neon, ball, 0.15,
			{ role = "flame", emit = "ember" })
		-- Janela de magma: o nível do magma é a carga.
		for _, side in ipairs({ -1, 1 }) do
			add("WindowRail", CFrame.new(side * 0.27, 0, 1.25), Vector3.new(0.08, 1.45, 0.1), Color3.fromHex("#1A1210"),
				Enum.Material.Metal)
		end
		add("Magma", CFrame.new(0, -0.65, 1.26), Vector3.new(0.42, 0.6, 0.05), color, Enum.Material.Neon, nil, 0,
			{ fill = { kind = "block", min = 0.06, max = 1.3 } })
		add("WindowGlass", CFrame.new(0, 0, 1.3), Vector3.new(0.46, 1.3, 0.04), Color3.fromHex("#FFB070"),
			Enum.Material.Glass, nil, 0.6)
		-- Veios incandescentes nas laterais do tanque.
		for _, side in ipairs({ -1, 1 }) do
			add("Vein", CFrame.new(side * 0.5, 0, 0.98) * CFrame.Angles(0, math.rad(side * 60), 0),
				Vector3.new(0.06, 1.5, 0.06), color:Lerp(Color3.fromHex("#FF3B1F"), 0.4), Enum.Material.Neon)
		end
		-- Aletas de calor: mais aletas nas melhores; pontas aquecidas.
		local finColor = iron:Lerp(color, 0.15 * rank)
		for _, side in ipairs({ -1, 1 }) do
			for fin = 1, rank + 1 do
				add("Fin", CFrame.new(side * 0.72, 0.6 - (fin - 1) * 0.32, 0.68), Vector3.new(0.45, 0.07, 0.7), finColor,
					Enum.Material.Metal)
			end
		end
		if rank >= 2 then
			for _, side in ipairs({ -1, 1 }) do
				add("Flame", CFrame.new(side * 0.3, -1.12, 0.68), Vector3.new(0.24, 0.24, 0.24), Color3.fromHex("#FFB03A"),
					Enum.Material.Neon, ball, 0.2, { role = "flame" })
			end
		end
	elseif info.Planet == "Cryon" then
		local steel = Color3.fromHex("#7FA6C8")
		add("Plate", CFrame.new(0, 0, 0.06), Vector3.new(1.2, 1.7, 0.12), Color3.fromHex("#2D4A66"), Enum.Material.Metal)
		add("Capsule", CFrame.new(0, 0, 0.66) * VERTICAL, Vector3.new(1.6, 1.1, 1.1), Color3.fromHex("#CFF3FF"),
			Enum.Material.Ice, cylinder, 0.45)
		add("Frost", CFrame.new(0, 0.85, 0.66) * VERTICAL, Vector3.new(0.22, 1.2, 1.2), Color3.fromHex("#F4FBFF"),
			Enum.Material.Snow, cylinder, 0, { emit = "snow" })
		add("BottomCap", CFrame.new(0, -0.85, 0.66) * VERTICAL, Vector3.new(0.18, 1.18, 1.18), steel, Enum.Material.Metal,
			cylinder)
		-- Poeira gelada brilhando dentro da cápsula.
		add("Dust", CFrame.new(0, -0.74, 0.66), Vector3.new(0.6, 0.8, 0.8), color:Lerp(WHITE, 0.2), Enum.Material.Neon,
			cylinder, 0.2, { fill = { kind = "cylinder", min = 0.08, max = 1.48 } })
		for _, y in ipairs({ -0.35, 0.35 }) do
			add("Band", CFrame.new(0, y, 0.66) * VERTICAL, Vector3.new(0.08, 1.16, 1.16), steel, Enum.Material.Metal, cylinder)
		end
		-- Cristais de gelo saindo da tampa e das laterais (mais nas melhores).
		local crystals = {
			{ Vector3.new(-0.25, 1.15, 0.6), -20, 0.8 }, { Vector3.new(0.2, 1.1, 0.75), 25, 0.6 },
			{ Vector3.new(0.62, 0.55, 0.66), 55, 0.55 }, { Vector3.new(-0.62, 0.3, 0.66), -55, 0.5 },
			{ Vector3.new(0.02, 1.2, 0.45), 5, 0.9 }, { Vector3.new(0.6, -0.2, 0.7), 70, 0.45 },
		}
		for index = 1, rank + 3 do
			local spot = crystals[index]
			add("Crystal", CFrame.new(spot[1]) * CFrame.Angles(0, math.rad(45), math.rad(-spot[2])),
				Vector3.new(0.2, spot[3], 0.2), color:Lerp(WHITE, 0.45), Enum.Material.Glass, nil, 0.2)
		end
		-- Pingentes de gelo sob a cápsula.
		for _, x in ipairs({ -0.3, 0.05, 0.35 }) do
			add("Icicle", CFrame.new(x, -1.1, 0.7) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.1, 0.35, 0.1),
				Color3.fromHex("#BFF0FF"), Enum.Material.Ice, nil, 0.15)
		end
	elseif info.Planet == "Nebulon" then
		local pink, violet = Color3.fromHex("#FF7BF2"), Color3.fromHex("#8A5CFF")
		add("Plate", CFrame.new(0, 0, 0.11), Vector3.new(1.35, 1.7, 0.22), Color3.fromHex("#1A1030"), Enum.Material.Slate)
		for _, side in ipairs({ -1, 1 }) do
			add("Trim", CFrame.new(side * 0.6, 0, 0.23), Vector3.new(0.06, 1.5, 0.04), pink, Enum.Material.Neon)
		end
		add("Projector", CFrame.new(0, 0.1, 0.28) * FACING, Vector3.new(0.12, 0.6, 0.6), violet, Enum.Material.Neon, cylinder, 0.2)
		-- Núcleo prismático flutuando na frente da placa (sem tocar o corpo).
		local center = CFrame.new(0, 0.1, 1.05)
		add("PrismOuter", center * CFrame.Angles(math.rad(45), math.rad(45), 0), Vector3.new(0.75, 0.75, 0.75), pink,
			Enum.Material.Glass, nil, 0.35, { role = "float" })
		add("PrismInner", center * CFrame.Angles(0, math.rad(45), math.rad(45)), Vector3.new(0.55, 0.55, 0.55), violet,
			Enum.Material.Glass, nil, 0.3, { role = "float" })
		add("Core", center, Vector3.new(0.35, 0.35, 0.35), color:Lerp(WHITE, 0.35), Enum.Material.Neon, ball, 0,
			{ role = "float", fill = { kind = "grow", min = 0.18, max = 0.52 }, emit = "prism" })
		local ringSize = 1.6 + 0.1 * rank
		local tilt = center * CFrame.Angles(math.rad(70), math.rad(15), 0)
		add("Ring", tilt * VERTICAL, Vector3.new(0.05, ringSize, ringSize), Color3.fromHex("#C08CFF"), Enum.Material.Neon,
			cylinder, 0.65, { role = "float" })
		-- Luas em órbita no plano do anel.
		for index = 1, rank + 1 do
			local phase = (index - 1) * 2 * math.pi / (rank + 1)
			add("Moon", tilt * CFrame.new(math.cos(phase) * ringSize / 2, 0, math.sin(phase) * ringSize / 2),
				Vector3.new(0.16, 0.16, 0.16), index % 2 == 0 and violet or Color3.fromHex("#FFF4B0"), Enum.Material.Neon, ball,
				0, { role = "orbit", orbit = { center = tilt, radius = ringSize / 2, phase = phase } })
		end
		-- Lascas prismáticas soltas.
		local shards = { Vector3.new(-0.75, 0.75, 0.75), Vector3.new(0.75, -0.55, 0.8), Vector3.new(0.7, 0.85, 0.6),
			Vector3.new(-0.7, -0.6, 0.7) }
		for index = 1, rank + 1 do
			add("Shard", CFrame.new(shards[index]) * CFrame.Angles(math.rad(30 * index), math.rad(45), 0),
				Vector3.new(0.16, 0.34, 0.16), index % 2 == 0 and violet or pink, Enum.Material.Glass, nil, 0.25,
				{ role = "float" })
		end
	else
		-- Terra Nova (1–20).
		local metal = tier >= 8
		local bodyMaterial = metal and Enum.Material.Metal or tier >= 4 and Enum.Material.SmoothPlastic or Enum.Material.Fabric
		add("Body", CFrame.new(0, 0, 0.35), Vector3.new(1.6, 1.9, 0.7), color:Lerp(STRAP, 0.15), bodyMaterial)
		add("Flap", CFrame.new(0, 0.82, 0.4), Vector3.new(1.68, 0.42, 0.8), color:Lerp(STRAP, 0.4), bodyMaterial)
		add("Pocket", CFrame.new(0, -0.35, 0.8), Vector3.new(1.05, 0.7, 0.22), color:Lerp(WHITE, 0.15), bodyMaterial)
		add("Buckle", CFrame.new(0, 0.55, 0.83), Vector3.new(0.28, 0.2, 0.06), GOLD, Enum.Material.Metal)
		if tier < 8 then
			-- Mochilas de tecido: saco de dormir enrolado no topo e zíper.
			add("Bedroll", CFrame.new(0, 1.2, 0.4), Vector3.new(1.5, 0.48, 0.48), color:Lerp(WHITE, 0.35),
				Enum.Material.Fabric, cylinder)
			for _, side in ipairs({ -1, 1 }) do
				add("BedrollStrap", CFrame.new(side * 0.45, 1.2, 0.4), Vector3.new(0.1, 0.52, 0.52), STRAP,
					Enum.Material.Fabric, cylinder)
			end
			add("Zipper", CFrame.new(0, 0.22, 0.715), Vector3.new(1.3, 0.05, 0.04), Color3.fromHex("#C9D4E8"), Enum.Material.Metal)
		end
		if tier < 4 then
			-- Bolsos laterais (nas seguintes, o lugar é das cápsulas de poeira).
			for _, side in ipairs({ -1, 1 }) do
				add("SidePocket", CFrame.new(side * 0.88, -0.4, 0.35), Vector3.new(0.22, 0.8, 0.55), color:Lerp(STRAP, 0.3),
					bodyMaterial)
			end
		else
			-- Cápsulas de poeira cósmica: vidro com o enchimento colorido dentro.
			for _, side in ipairs({ -1, 1 }) do
				add("Capsule", CFrame.new(side * 0.98, -0.05, 0.4) * VERTICAL, Vector3.new(1.4, 0.48, 0.48),
					WHITE, Enum.Material.Glass, cylinder, 0.55)
				add("CapsuleCap", CFrame.new(side * 0.98, 0.72, 0.4) * VERTICAL, Vector3.new(0.12, 0.56, 0.56),
					color:Lerp(STRAP, 0.3), Enum.Material.Metal, cylinder)
				add("Dust", CFrame.new(side * 0.98, -0.7, 0.4), Vector3.new(1.3, 0.38, 0.38),
					color:Lerp(WHITE, 0.25), Enum.Material.Neon, cylinder, 0.15,
					{ fill = { kind = "cylinder", min = 0.08, max = 1.3 } })
			end
		end
		if tier >= 8 then
			add("Antenna", CFrame.new(0.55, 1.45, 0.3), Vector3.new(0.08, 0.9, 0.08), Color3.fromHex("#C9D4E8"), Enum.Material.Metal)
			add("AntennaTip", CFrame.new(0.55, 1.95, 0.3), Vector3.new(0.2, 0.2, 0.2), color:Lerp(WHITE, 0.3), Enum.Material.Neon,
				ball, 0, { role = "blink" })
			add("Panel", CFrame.new(0, 0.15, 0.715), Vector3.new(1.2, 0.08, 0.04), color:Lerp(WHITE, 0.4), Enum.Material.Neon)
		end
		if tier >= 12 then
			for _, side in ipairs({ -1, 1 }) do
				add("Thruster", CFrame.new(side * 0.45, -1.15, 0.4) * VERTICAL, Vector3.new(0.45, 0.42, 0.42),
					Color3.fromHex("#3A3550"), Enum.Material.Metal, cylinder)
				add("Flame", CFrame.new(side * 0.45, -1.45, 0.4), Vector3.new(0.28, 0.28, 0.28),
					Color3.fromHex("#FFB03A"), Enum.Material.Neon, ball, 0.2, { role = "flame" })
			end
		end
		if tier >= 16 then
			add("Halo", CFrame.new(0, 0.2, 0.4) * CFrame.Angles(math.rad(90), 0, 0) * VERTICAL,
				Vector3.new(0.06, 2.6, 2.6), color:Lerp(WHITE, 0.4), Enum.Material.Neon, cylinder, 0.35)
			add("Gem", CFrame.new(0, -0.35, 0.93) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.3, 0.3, 0.1),
				Color3.fromHex("#FFE066"), Enum.Material.Neon)
		end
	end
	-- Segurança: nunca passa do limite de peças.
	while #parts > MAX_PARTS do table.remove(parts) end
	return parts
end

-- Aplica a escala da mochila mantendo a rotação (a base continua colada nas costas).
local function scaled(cframe, scale)
	return CFrame.new(cframe.Position * scale) * cframe.Rotation
end

local rigs = {}
local localRatio = 0.5

local function clear(player)
	local rig = rigs[player]
	if rig then
		rig.model:Destroy()
		rigs[player] = nil
	end
end

-- Ajusta o indicador de carga (0–1): poeira nas cápsulas, magma na janela,
-- tamanho do núcleo prismático.
local function setFill(rig, ratio)
	ratio = math.clamp(ratio, 0, 1)
	local scale = rig.scale
	for _, entry in ipairs(rig.dust) do
		local fill = entry.fill
		local length = (fill.min + (fill.max - fill.min) * ratio) * scale
		local part = entry.part
		if fill.kind == "grow" then
			part.Size = Vector3.new(length, length, length)
		elseif fill.kind == "block" then
			part.Size = Vector3.new(part.Size.X, length, part.Size.Z)
			entry.weld.C0 = entry.base * CFrame.new(0, length / 2, 0)
		else
			-- Cilindro deitado no eixo X local; a base fica no fundo.
			part.Size = Vector3.new(length, part.Size.Y, part.Size.Z)
			entry.weld.C0 = entry.base * CFrame.new(0, length / 2, 0) * VERTICAL
		end
	end
end

local function addEmitter(part, kind, color)
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = SPARKLE
	particles.LightEmission = 1
	particles.SpreadAngle = Vector2.new(30, 30)
	if kind == "ember" then
		particles.Color = ColorSequence.new(Color3.fromHex("#FFD23F"), Color3.fromHex("#FF3B1F"))
		particles.Rate = 6
		particles.Speed = NumberRange.new(1, 2)
		particles.Acceleration = Vector3.new(0, 2, 0)
		particles.Lifetime = NumberRange.new(0.5, 1)
		particles.Size = NumberSequence.new(0.2, 0)
	elseif kind == "snow" then
		particles.Color = ColorSequence.new(WHITE, Color3.fromHex("#9FE8FF"))
		particles.LightEmission = 0.4
		particles.Rate = 4
		particles.Speed = NumberRange.new(0.2, 0.5)
		particles.Acceleration = Vector3.new(0, -1.5, 0)
		particles.Lifetime = NumberRange.new(0.8, 1.4)
		particles.Size = NumberSequence.new(0.15, 0.05)
		particles.SpreadAngle = Vector2.new(180, 180)
	else
		particles.Color = ColorSequence.new(color, Color3.fromHex("#8A5CFF"))
		particles.Rate = 6
		particles.Speed = NumberRange.new(0.3, 0.8)
		particles.Lifetime = NumberRange.new(0.4, 0.9)
		particles.Size = NumberSequence.new(0.2, 0)
		particles.SpreadAngle = Vector2.new(180, 180)
	end
	particles.Parent = part
end

local function attach(player)
	clear(player)
	local character = player.Character
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not torso or not torso:IsA("BasePart") then return end
	-- Id desconhecido usa a mochila inicial, sem erro.
	local info = tiers[player:GetAttribute("EquippedBackpack")] or tiers[Config.StartingBackpack]
	if not info then return end
	local ok, specs = pcall(design, info)
	if not ok then
		info = tiers[Config.StartingBackpack]
		specs = design(info)
	end
	local scale = info.Scale
	local low = lowGraphics()
	local model = Instance.new("Model")
	model.Name = player.Name .. "_Backpack"
	local root = CFrame.new(0, 0.1, torso.Size.Z / 2)
	local back = torso.CFrame * root
	local rig = { model = model, scale = scale, dust = {}, flames = {}, tips = {}, floaters = {}, orbiters = {} }
	for _, spec in ipairs(specs) do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Shape = spec.shape
		part.Size = spec.size * scale
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		-- Weld manual: permite mover poeira, núcleo e luas depois.
		local localCFrame = scaled(spec.cframe, scale)
		local weld = Instance.new("Weld")
		weld.Part0 = torso
		weld.Part1 = part
		weld.C0 = root * localCFrame
		weld.Parent = part
		part.CFrame = back * localCFrame
		if spec.fill then
			-- Base do indicador: ponto inferior (ou centro, no núcleo) sem a rotação do cilindro.
			table.insert(rig.dust, { part = part, weld = weld, fill = spec.fill,
				base = root * CFrame.new(localCFrame.Position) })
		end
		if spec.role == "flame" then
			table.insert(rig.flames, part)
		elseif spec.role == "blink" then
			table.insert(rig.tips, part)
		elseif spec.role == "float" then
			table.insert(rig.floaters, { weld = weld, base = weld.C0 })
		elseif spec.role == "orbit" then
			table.insert(rig.orbiters, { weld = weld, center = root * scaled(spec.orbit.center, scale),
				radius = spec.orbit.radius * scale, phase = spec.orbit.phase })
		end
		if spec.emit and not low then addEmitter(part, spec.emit, info.Color) end
	end
	if info.Planet and not low then
		-- Brilho suave do tema (magma, gelo ou prisma).
		local light = Instance.new("PointLight")
		light.Color = info.Color
		light.Range = 6
		light.Brightness = 0.8
		light.Parent = model:FindFirstChild("Magma") or model:FindFirstChild("Dust") or model:FindFirstChild("Core")
	end
	model.Parent = folder
	rigs[player] = rig
	setFill(rig, player == localPlayer and localRatio or 0.5)
end

local function track(player)
	-- Espera o torso existir (R15 ou R6), inclusive para personagens já no jogo.
	local function onCharacter(character)
		local torso = character:WaitForChild("UpperTorso", 5) or character:FindFirstChild("Torso")
		if torso then attach(player) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	player:GetAttributeChangedSignal("EquippedBackpack"):Connect(function() attach(player) end)
	if player.Character then task.spawn(onCharacter, player.Character) end
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)

-- Gráficos reduzidos liga/desliga luzes e partículas: redesenha todas.
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for player in pairs(rigs) do
		if player.Parent then attach(player) end
	end
end)

-- Carga do jogador local enche o indicador.
ClientState.Subscribe(function(snapshot)
	if not snapshot.Capacity or snapshot.Capacity <= 0 then return end
	localRatio = (snapshot.Weight or 0) / snapshot.Capacity
	local rig = rigs[localPlayer]
	if rig then setFill(rig, localRatio) end
end)

-- Chamas tremulam, antena pisca, núcleo flutua e luas orbitam (leve, 15 Hz).
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 15 then return end
	elapsed = 0
	if playerGui:GetAttribute("GalaxyReduceMotion") or lowGraphics() then return end
	local t = os.clock()
	local bob = CFrame.new(0, math.sin(t * 2) * 0.08, 0)
	for _, rig in pairs(rigs) do
		for _, flame in ipairs(rig.flames) do
			flame.Transparency = 0.1 + math.random() * 0.4
		end
		for _, tip in ipairs(rig.tips) do
			tip.Transparency = (math.floor(t * 2) % 2 == 0) and 0 or 0.7
		end
		for _, floater in ipairs(rig.floaters) do
			floater.weld.C0 = bob * floater.base
		end
		for _, orbiter in ipairs(rig.orbiters) do
			local angle = orbiter.phase + t * 1.2
			orbiter.weld.C0 = bob * orbiter.center
				* CFrame.new(math.cos(angle) * orbiter.radius, 0, math.sin(angle) * orbiter.radius)
		end
	end
end)
