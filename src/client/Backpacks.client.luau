-- Mochila de Poeira Cósmica visível nas costas de cada jogador (só apresentação).
-- Cada cliente desenha a mochila de todos a partir do atributo EquippedBackpack.
-- Direção de arte 8.0: equipamento usado da Companhia Orion — lona e chapa,
-- tinta laranja lascada, plaqueta de identificação, rebites. Neon só no LED de
-- carga (verde → mostarda → tijolo conforme enche) e na lâmpada da antena.
-- O visual evolui com o nível em engenharia, não em brilho (tamanho 90% → 125%):
--   1–3   lona com bolsos;               4–7   + cápsulas de amostra laterais;
--   8–11  armação metálica e antena;     12–15 + bocais de propulsão;
--   16–20 chapa reforçada com cantoneiras e plaqueta de série.
-- Mochilas de planeta (campo Planet), detalhe crescendo dentro do planeta:
--   Vulkar  = tanque de basalto com janela de magma (material, sem luz) e aletas;
--   Cryon   = cápsula de gelo com tampa de neve, cristais e pingentes;
--   Nebulon = placa de ardósia com prisma de vidro flutuante e lascas.
-- A cápsula/janela/prisma mostra a carga real do jogador local (outros: meia carga).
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
local WHITE = Color3.new(1, 1, 1)
local STRAP = Color3.fromHex("#1F2326")
local GRAPHITE = Color3.fromHex("#2C3236")
local STEEL = Color3.fromHex("#8E9296")
local BONE = Color3.fromHex("#E9E1CF")
local ORION = Color3.fromHex("#F26B1D")
local DUST = Color3.fromHex("#8C8478")
local CANVAS = Color3.fromHex("#6B6656")
-- LED de carga: Musgo (folga), Mostarda (quase cheia), Tijolo (cheia).
local LED_OK, LED_WARN, LED_FULL = Color3.fromHex("#7FD05A"), Color3.fromHex("#E8B42C"), Color3.fromHex("#C2412D")
local VERTICAL = CFrame.Angles(0, 0, math.rad(90)) -- eixo do cilindro na vertical
local FACING = CFrame.Angles(0, math.rad(90), 0) -- eixo do cilindro para fora das costas
local cylinder, ball, block = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local METAL, SMOOTH, FABRIC = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Fabric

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
-- Campos extras: fill (indicador de carga), role (animação: blink, float, led).
local function design(info)
	local parts = {}
	-- Cor da mochila como tinta/lona chapada (sem saturação de neon).
	local color = info.Color:Lerp(DUST, 0.35)
	local tier = info.Index
	local rank = info.Rank
	local function add(name, cframe, size, partColor, material, shape, transparency, extra)
		local spec = { name = name, cframe = cframe, size = size, color = partColor,
			material = material or SMOOTH, shape = shape or block,
			transparency = transparency or 0 }
		if extra then
			for key, value in pairs(extra) do spec[key] = value end
		end
		table.insert(parts, spec)
	end

	-- Alças por cima dos ombros e plaqueta de identificação Orion em todas.
	for _, side in ipairs({ -1, 1 }) do
		add("Strap", CFrame.new(side * 0.5, 0.95, -0.05) * CFrame.Angles(0, 0, math.rad(side * 3)), Vector3.new(0.2, 0.18, 0.75),
			STRAP, FABRIC)
	end
	add("Tag", CFrame.new(-0.62, -0.78, 0.9) * CFrame.Angles(0, 0, math.rad(11)), Vector3.new(0.22, 0.3, 0.04), BONE)
	add("TagStripe", CFrame.new(-0.6, -0.69, 0.925) * CFrame.Angles(0, 0, math.rad(11)), Vector3.new(0.22, 0.06, 0.02), ORION)
	-- LED de carga (único neon fixo): muda de cor conforme a mochila enche.
	add("ChargeLED", info.Planet and CFrame.new(0.45, -0.78, info.Planet == "Nebulon" and 0.24 or 0.14)
		or CFrame.new(0.62, 0.95, 0.82), Vector3.new(0.08, 0.08, 0.04), LED_OK,
		Enum.Material.Neon, block, 0, { role = "led" })

	if info.Planet == "Vulkar" then
		local basalt, iron = Color3.fromHex("#2B211D"), Color3.fromHex("#45302A")
		add("Plate", CFrame.new(0, 0, 0.06), Vector3.new(1.3, 1.7, 0.12), GRAPHITE, METAL)
		add("Tank", CFrame.new(0, 0, 0.68) * VERTICAL, Vector3.new(1.8, 1.15, 1.15), basalt, Enum.Material.Basalt, cylinder)
		for _, y in ipairs({ -0.92, 0.92 }) do
			add("TankCap", CFrame.new(0, y, 0.68) * VERTICAL, Vector3.new(0.16, 1.27, 1.27), iron, METAL, cylinder)
		end
		add("Vent", CFrame.new(0.3, 1.15, 0.68) * VERTICAL, Vector3.new(0.4, 0.4, 0.4), iron, METAL, cylinder)
		add("VentSoot", CFrame.new(0.3, 1.36, 0.68) * VERTICAL, Vector3.new(0.04, 0.3, 0.3), Color3.fromHex("#141110"), SMOOTH,
			cylinder)
		-- Janela de magma: o nível da lava solidificada (material, sem luz) é a carga.
		for _, side in ipairs({ -1, 1 }) do
			add("WindowRail", CFrame.new(side * 0.27, 0, 1.25), Vector3.new(0.08, 1.45, 0.1), Color3.fromHex("#1A1210"), METAL)
		end
		add("Magma", CFrame.new(0, -0.65, 1.26), Vector3.new(0.42, 0.6, 0.05), Color3.fromHex("#8A3A14"),
			Enum.Material.CrackedLava, nil, 0, { fill = { kind = "block", min = 0.06, max = 1.3 } })
		add("WindowGlass", CFrame.new(0, 0, 1.3), Vector3.new(0.46, 1.3, 0.04), Color3.fromHex("#B08A6A"), Enum.Material.Glass,
			nil, 0.65)
		-- Faixa laranja Orion no tanque, lascada.
		add("Paint", CFrame.new(0, 0.62, 0.68) * VERTICAL, Vector3.new(0.18, 1.17, 1.17), ORION, SMOOTH, cylinder)
		add("Chip", CFrame.new(-0.3, 0.63, 1.22) * CFrame.Angles(0, math.rad(-15), 0), Vector3.new(0.16, 0.12, 0.04), basalt,
			Enum.Material.Basalt)
		-- Aletas de calor: mais aletas nas melhores, pontas escurecidas de calor.
		for _, side in ipairs({ -1, 1 }) do
			for fin = 1, rank + 1 do
				add("Fin", CFrame.new(side * 0.72, 0.5 - (fin - 1) * 0.3, 0.68) * CFrame.Angles(0, 0, math.rad(side * fin * 2)),
					Vector3.new(0.45, 0.07, 0.7), iron:Lerp(Color3.fromHex("#6A4A3A"), 0.15 * rank), METAL)
			end
		end
	elseif info.Planet == "Cryon" then
		local steel = Color3.fromHex("#6E7F8C")
		add("Plate", CFrame.new(0, 0, 0.06), Vector3.new(1.2, 1.7, 0.12), GRAPHITE, METAL)
		add("Capsule", CFrame.new(0, 0, 0.66) * VERTICAL, Vector3.new(1.6, 1.1, 1.1), Color3.fromHex("#C9D8E0"),
			Enum.Material.Ice, cylinder, 0.45)
		add("Frost", CFrame.new(0, 0.85, 0.66) * VERTICAL, Vector3.new(0.22, 1.2, 1.2), Color3.fromHex("#E4ECF0"),
			Enum.Material.Snow, cylinder)
		add("BottomCap", CFrame.new(0, -0.85, 0.66) * VERTICAL, Vector3.new(0.18, 1.18, 1.18), steel, METAL, cylinder)
		-- Poeira gelada dentro da cápsula (material, sem luz).
		add("Dust", CFrame.new(0, -0.74, 0.66), Vector3.new(0.6, 0.8, 0.8), color:Lerp(WHITE, 0.2), Enum.Material.Glacier,
			cylinder, 0, { fill = { kind = "cylinder", min = 0.08, max = 1.48 } })
		add("Band", CFrame.new(0, -0.35, 0.66) * VERTICAL, Vector3.new(0.08, 1.16, 1.16), steel, METAL, cylinder)
		add("Band", CFrame.new(0, 0.35, 0.66) * VERTICAL, Vector3.new(0.1, 1.16, 1.16), ORION, SMOOTH, cylinder)
		-- Cristais de gelo saindo da tampa e das laterais (mais nas melhores).
		local crystals = {
			{ Vector3.new(-0.25, 1.15, 0.6), -20, 0.8 }, { Vector3.new(0.2, 1.1, 0.75), 25, 0.55 },
			{ Vector3.new(0.62, 0.55, 0.66), 55, 0.5 }, { Vector3.new(-0.62, 0.3, 0.66), -62, 0.42 },
			{ Vector3.new(0.02, 1.2, 0.45), 8, 0.9 }, { Vector3.new(0.6, -0.2, 0.7), 70, 0.38 },
		}
		for index = 1, rank + 3 do
			local spot = crystals[index]
			add("Crystal", CFrame.new(spot[1]) * CFrame.Angles(0, math.rad(40), math.rad(-spot[2])),
				Vector3.new(0.2, spot[3], 0.2), Color3.fromHex("#C4DCE6"), Enum.Material.Glass, nil, 0.2)
		end
		for _, spec in ipairs({ { -0.3, 0.3 }, { 0.05, 0.45 }, { 0.35, 0.22 } }) do
			add("Icicle", CFrame.new(spec[1], -1.05 - spec[2] / 2 + 0.17, 0.7) * CFrame.Angles(0, math.rad(45), 0),
				Vector3.new(0.1, spec[2], 0.1), Color3.fromHex("#C4DCE6"), Enum.Material.Ice, nil, 0.15)
		end
	elseif info.Planet == "Nebulon" then
		local slate, glass = Color3.fromHex("#2E2838"), Color3.fromHex("#B9A6D6")
		add("Plate", CFrame.new(0, 0, 0.11), Vector3.new(1.35, 1.7, 0.22), slate, Enum.Material.Slate)
		for _, side in ipairs({ -1, 1 }) do
			add("Trim", CFrame.new(side * 0.6, 0, 0.23), Vector3.new(0.08, 1.5, 0.05), STEEL, METAL)
		end
		add("Paint", CFrame.new(0, 0.72, 0.235), Vector3.new(1.1, 0.16, 0.03), ORION, SMOOTH)
		add("Chip", CFrame.new(0.32, 0.74, 0.25), Vector3.new(0.14, 0.1, 0.02), slate, Enum.Material.Slate)
		add("Projector", CFrame.new(0, 0.1, 0.28) * FACING, Vector3.new(0.12, 0.6, 0.6), GRAPHITE, METAL, cylinder)
		-- Prisma de vidro flutuando na frente da placa; o miolo cresce com a carga.
		local center = CFrame.new(0, 0.1, 1.05)
		add("PrismOuter", center * CFrame.Angles(math.rad(45), math.rad(45), 0), Vector3.new(0.75, 0.75, 0.75), color,
			Enum.Material.Glass, nil, 0.4, { role = "float" })
		add("Core", center, Vector3.new(0.35, 0.35, 0.35), glass, Enum.Material.Glass, ball, 0.1,
			{ role = "float", fill = { kind = "grow", min = 0.18, max = 0.52 } })
		-- Lascas prismáticas presas na placa (tortas, de tamanhos diferentes).
		local shards = { { Vector3.new(-0.62, 0.7, 0.35), 0.34 }, { Vector3.new(0.6, -0.55, 0.35), 0.26 },
			{ Vector3.new(0.58, 0.45, 0.35), 0.4 }, { Vector3.new(-0.6, -0.5, 0.35), 0.22 } }
		for index = 1, rank + 1 do
			add("Shard", CFrame.new(shards[index][1]) * CFrame.Angles(math.rad(25 * index), math.rad(40), math.rad(-15 * index)),
				Vector3.new(0.16, shards[index][2], 0.16), index % 2 == 0 and glass or color, Enum.Material.Glass, nil, 0.2)
		end
	else
		-- Terra Nova (1–20).
		local metal = tier >= 8
		local bodyMaterial = metal and METAL or FABRIC
		local body = metal and color:Lerp(GRAPHITE, 0.55) or color:Lerp(CANVAS, 0.45)
		add("Body", CFrame.new(0, 0, 0.35), Vector3.new(1.6, 1.9, 0.7), body, bodyMaterial)
		add("Flap", CFrame.new(0.02, 0.82, 0.4) * CFrame.Angles(0, 0, math.rad(-2)), Vector3.new(1.68, 0.42, 0.8),
			tier >= 4 and ORION or color:Lerp(CANVAS, 0.6), tier >= 4 and SMOOTH or FABRIC)
		if tier >= 4 then
			-- Tinta da aba lascada: mostra o material por baixo.
			add("Chip", CFrame.new(0.5, 0.88, 0.81), Vector3.new(0.22, 0.14, 0.02), body, bodyMaterial)
		end
		add("Pocket", CFrame.new(-0.04, -0.35, 0.8) * CFrame.Angles(0, 0, math.rad(2)), Vector3.new(1.05, 0.7, 0.22),
			color:Lerp(CANVAS, 0.6), FABRIC)
		add("Buckle", CFrame.new(0, 0.55, 0.83), Vector3.new(0.28, 0.2, 0.06), STEEL, METAL)
		if tier < 8 then
			add("Bedroll", CFrame.new(0, 1.2, 0.4) * CFrame.Angles(0, math.rad(3), math.rad(-2)),
				Vector3.new(1.5, 0.48, 0.48), color:Lerp(BONE, 0.3), FABRIC, cylinder)
			for _, side in ipairs({ -1, 1 }) do
				add("BedrollStrap", CFrame.new(side * 0.45, 1.2, 0.4), Vector3.new(0.1, 0.52, 0.52), STRAP, FABRIC, cylinder)
			end
		end
		if tier < 4 then
			for _, side in ipairs({ -1, 1 }) do
				add("SidePocket", CFrame.new(side * 0.88, -0.4, 0.35), Vector3.new(0.22, side < 0 and 0.8 or 0.65, 0.55),
					color:Lerp(CANVAS, 0.5), FABRIC)
			end
		else
			-- Cápsulas de amostra: vidro com a poeira (cor chapada) dentro.
			for _, side in ipairs({ -1, 1 }) do
				add("Capsule", CFrame.new(side * 0.98, -0.05, 0.4) * VERTICAL, Vector3.new(1.4, 0.48, 0.48),
					WHITE, Enum.Material.Glass, cylinder, 0.6)
				add("CapsuleCap", CFrame.new(side * 0.98, 0.72, 0.4) * VERTICAL, Vector3.new(0.12, 0.56, 0.56), GRAPHITE, METAL, cylinder)
				add("Dust", CFrame.new(side * 0.98, -0.7, 0.4), Vector3.new(1.3, 0.38, 0.38),
					info.Color:Lerp(DUST, 0.2), SMOOTH, cylinder, 0, { fill = { kind = "cylinder", min = 0.08, max = 1.3 } })
			end
		end
		if tier >= 8 then
			-- Armação metálica e antena com lâmpada piscando (pequena).
			for _, side in ipairs({ -1, 1 }) do
				add("Frame", CFrame.new(side * 0.78, 0, 0.74), Vector3.new(0.08, 1.85, 0.06), STEEL, METAL)
			end
			add("Antenna", CFrame.new(0.55, 1.45, 0.3) * CFrame.Angles(0, 0, math.rad(-6)), Vector3.new(0.06, 0.9, 0.06), STEEL, METAL)
			add("AntennaTip", CFrame.new(0.6, 1.92, 0.3), Vector3.new(0.12, 0.12, 0.12), Color3.fromHex("#C2412D"),
				Enum.Material.Neon, ball, 0, { role = "blink" })
		end
		if tier >= 12 then
			for _, side in ipairs({ -1, 1 }) do
				-- Bocal de propulsão de metal escurecido pelo calor (sem chama).
				add("Thruster", CFrame.new(side * 0.45, -1.2, 0.4) * VERTICAL, Vector3.new(0.5, 0.42, 0.42),
					GRAPHITE:Lerp(Color3.fromHex("#4A3226"), 0.4), METAL, cylinder)
			end
		end
		if tier >= 16 then
			-- Chapa reforçada: cantoneiras e plaqueta de série.
			for _, corner in ipairs({ { -1, 1 }, { 1, 1 } }) do
				add("Corner", CFrame.new(corner[1] * 0.74, corner[2] * 0.88, 0.71), Vector3.new(0.18, 0.18, 0.06), STEEL, METAL)
			end
			add("SerialPlate", CFrame.new(0.42, -0.35, 0.92) * CFrame.Angles(0, 0, math.rad(-4)), Vector3.new(0.34, 0.16, 0.02), BONE)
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
	if rig.led then
		rig.led.Color = ratio >= 0.98 and LED_FULL or ratio >= 0.75 and LED_WARN or LED_OK
	end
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
	local model = Instance.new("Model")
	model.Name = player.Name .. "_Backpack"
	local root = CFrame.new(0, 0.1, torso.Size.Z / 2)
	local back = torso.CFrame * root
	local rig = { model = model, scale = scale, dust = {}, tips = {}, floaters = {}, led = nil }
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
		-- Weld manual: permite mover poeira e prisma depois.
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
		if spec.role == "blink" then
			table.insert(rig.tips, part)
		elseif spec.role == "float" then
			table.insert(rig.floaters, { weld = weld, base = weld.C0 })
		elseif spec.role == "led" then
			rig.led = part
		end
	end
	-- Sem luzes nem partículas: o tema do planeta está no material.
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

-- Gráficos reduzidos para a lâmpada e o prisma: redesenha todas.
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

-- Lâmpada da antena pisca devagar e o prisma flutua (leve, 15 Hz); parados com
-- movimento reduzido ou gráficos reduzidos.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 15 then return end
	elapsed = 0
	if playerGui:GetAttribute("GalaxyReduceMotion") or lowGraphics() then return end
	local t = os.clock()
	local bob = CFrame.new(0, math.sin(t * 2) * 0.06, 0)
	for _, rig in pairs(rigs) do
		for _, tip in ipairs(rig.tips) do
			tip.Transparency = (math.floor(t) % 3 == 0) and 0 or 0.6
		end
		for _, floater in ipairs(rig.floaters) do
			floater.weld.C0 = bob * floater.base
		end
	end
end)
