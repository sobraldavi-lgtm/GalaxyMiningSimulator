-- Atmosfera do mundo no cliente: poeira fina no ar, cenário vivo e céu.
-- Direção de arte 8.0 ("Companhia de Mineração Orion"): céu espacial frio e
-- sóbrio, sem nebulosas neon; neon só em luzes pequenas do cenário.
-- Só apresentação; respeita "Movimento reduzido" e o modo de desempenho.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Planeta atual (atributo do servidor; sem ele, pela posição do personagem).
-- A poeira e o céu galáctico são de Terra Nova: em outro planeta a
-- ambientação vem de PlanetAmbience.client.
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end
local function currentPlanet()
	local attribute = player:GetAttribute("CurrentPlanet")
	if type(attribute) == "string" and planetById[attribute] then return attribute end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, planet in ipairs(Config.Planets) do
			local offset = Vector2.new(root.Position.X - planet.Origin[1], root.Position.Z - planet.Origin[2])
			if planet.Id ~= "TerraNova" and offset.Magnitude <= 220 then return planet.Id end
		end
	end
	return "TerraNova"
end
local activePlanet = currentPlanet()

-- Poeira fina ao redor da câmera (grãos foscos, quase sem brilho)
local anchor = Instance.new("Part")
anchor.Name = "CosmicDustAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.new(90, 24, 90)
anchor.Parent = workspace

local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromHex("#CFC3AE"), Color3.fromHex("#A39E92"))
dust.LightEmission = 0.05
dust.LightInfluence = 1
dust.Rate = 12
dust.Lifetime = NumberRange.new(5, 8)
dust.Speed = NumberRange.new(0.3, 0.9)
dust.Rotation = NumberRange.new(0, 360)
dust.SpreadAngle = Vector2.new(180, 180)
dust.Acceleration = Vector3.new(0.25, -0.05, 0.1) -- deriva leve, como poeira levantada pelo vento
dust.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0.16),
	NumberSequenceKeypoint.new(1, 0),
})
dust.Transparency = NumberSequence.new(0.55)
dust.Shape = Enum.ParticleEmitterShape.Box
dust.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
dust.Parent = anchor

RunService.Heartbeat:Connect(function()
	local camera = workspace.CurrentCamera
	if camera then
		anchor.Position = camera.CFrame.Position + Vector3.new(0, 4, 0)
	end
	dust.Enabled = activePlanet == "TerraNova" and not playerGui:GetAttribute("GalaxyReduceMotion")
		and not playerGui:GetAttribute("GalaxyHideDust") and not playerGui:GetAttribute("GalaxyLowGraphics")
end)

local world = workspace:WaitForChild("TerraNova")

-- ---------- Orçamento de neon ----------
-- O cenário já vem pintado (tools/restyle_retro.py). Esta rede de segurança
-- pega neon grande que apareça depois: vira tinta fosca na mesma cor, só neste
-- cliente. Depósitos de minério e peças mineráveis não são alterados.
local NEON_MAX_SIZE = 6
local function tame(part)
	if not part:IsA("BasePart") or part.Material ~= Enum.Material.Neon then return end
	-- Sem esperar OreDeposits: a checagem é feita na hora, para não atrasar o cenário.
	local deposits = world:FindFirstChild("OreDeposits")
	if part:GetAttribute("Mineable") or (deposits and part:IsDescendantOf(deposits)) then return end
	local size = part.Size
	if math.max(size.X, size.Y, size.Z) > NEON_MAX_SIZE then
		part.Material = Enum.Material.SmoothPlastic
		part.Color = part.Color:Lerp(Color3.fromHex("#2C3236"), 0.25)
	end
end
for _, descendant in ipairs(world:GetDescendants()) do tame(descendant) end
world.DescendantAdded:Connect(tame)

-- Planetas (Workspace.Planets.<Id>): mesmo orçamento, mais tolerante (lava,
-- aurora e cristais são a identidade visual deles). Nunca mexe em depósitos,
-- peças mineráveis, terminais, pouso ou piso da mina.
local PLANET_NEON_MAX = 20
local PROTECTED = { OreDeposits = true, ArrivalPad = true, ShipTerminal = true, ShopTerminal = true,
	SaleStation = true, MiningPlatform = true }
local function tamePlanet(part, planetModel)
	if not part:IsA("BasePart") or part.Material ~= Enum.Material.Neon or part:GetAttribute("Mineable")
		or part:GetAttribute("KeepNeon") then return end
	local name = part.Name
	if name:find("Lava") or name:find("Magma") or name:find("Aurora") then return end
	local node = part
	while node and node.Parent ~= planetModel do node = node.Parent end
	if not node or PROTECTED[node.Name] then return end
	local size = part.Size
	if math.max(size.X, size.Y, size.Z) > PLANET_NEON_MAX and part.Transparency < 0.5 then
		part.Material = Enum.Material.SmoothPlastic
		part.Color = part.Color:Lerp(Color3.fromHex("#2C3236"), 0.2)
	end
end
local watchedPlanets = {}
local function watchPlanet(planetModel)
	if watchedPlanets[planetModel] or not planetById[planetModel.Name] then return end
	watchedPlanets[planetModel] = true
	for _, descendant in ipairs(planetModel:GetDescendants()) do tamePlanet(descendant, planetModel) end
	planetModel.DescendantAdded:Connect(function(descendant) tamePlanet(descendant, planetModel) end)
end
local function watchPlanetsFolder(folder)
	for _, child in ipairs(folder:GetChildren()) do watchPlanet(child) end
	folder.ChildAdded:Connect(watchPlanet)
end
-- Os planetas podem ainda não existir: espera a pasta sem travar o script.
local planetsFolder = workspace:FindFirstChild("Planets")
if planetsFolder then
	watchPlanetsFolder(planetsFolder)
else
	local connection
	connection = workspace.ChildAdded:Connect(function(child)
		if child.Name == "Planets" then
			connection:Disconnect()
			watchPlanetsFolder(child)
		end
	end)
end

-- Sinaleiro do transmissor da caverna: pisca como luz de obstáculo (1 s aceso,
-- 1 s apagado). Sem pulsar os enfeites: o resto do cenário fica parado.
task.spawn(function()
	local cave = world:WaitForChild("Cave", 30)
	local beacon = cave and cave:WaitForChild("TransmitterBeacon", 10)
	if not beacon or not beacon:IsA("BasePart") then return end
	local base = beacon.Transparency
	local lit = true
	while beacon.Parent do
		task.wait(1)
		if playerGui:GetAttribute("GalaxyReduceMotion") then
			lit = true
		else
			lit = not lit
		end
		beacon.Transparency = lit and base or 0.85
	end
end)

-- ---------- Cenário vivo ----------
-- Só peças decorativas sem colisão da Expansion se movem, e apenas neste
-- cliente: planetas giram, ilhas e boias flutuam, nuvens de poeira derivam e
-- as estrelas pintadas dos postes giram devagar, como cata-ventos.
-- Minérios, balcões e terminais nunca são movidos.
local movers = {}
local flickers = {}

local function bobOffset(t, amplitude, speed, phase)
	return Vector3.new(0, math.sin(t * speed + phase) * amplitude, 0)
end

local function spinY(base, angle)
	return CFrame.new(base.Position) * CFrame.Angles(0, angle, 0) * base.Rotation
end

local function classify(part, folderName)
	local name = part.Name
	local index
	if folderName == "Backdrop" then
		index = name:match("^Island%a+(%d+)$")
		if index then
			local phase = tonumber(index)
			return function(base, t) return base + bobOffset(t, 2.5, 0.5, phase) end
		end
		index = name:match("^TreeTrunk(1%d%d)$") or name:match("^TreeCap(1%d%d)_%d$")
		if index then
			local phase = tonumber(index) - 100
			return function(base, t) return base + bobOffset(t, 2.5, 0.5, phase) end
		end
		index = name:match("^Cloud(%d+)_%d+$")
		if index then
			local phase = tonumber(index)
			-- Nuvens de poeira alta: cinza-areia e cinza-azulado, bem translúcidas.
			local haze = { Color3.fromHex("#8D8478"), Color3.fromHex("#6F7478"), Color3.fromHex("#7E766B"),
				Color3.fromHex("#5F666C") }
			part.Color = haze[phase % #haze + 1]
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0.62
			return function(base, t) return base + Vector3.new(math.sin(t * 0.04 + phase) * 14, 0, 0) end
		end
		if name:match("^PlanetRing%d+$") then
			return function(base, t) return spinY(base, t * 0.05) end
		end
		index = name:match("^PlanetSpot(%d+)$")
		if index then
			-- A mancha gira em volta do centro do planeta: parece que ele roda.
			local planet = part.Parent:FindFirstChild("Planet" .. index)
			if planet then
				local center = planet.Position
				return function(base, t)
					return CFrame.new(center) * CFrame.Angles(0, t * 0.06, 0) * (CFrame.new(-center) * base)
				end
			end
		end
	elseif folderName == "Props" then
		index = name:match("^PlanetBall(%d+)$")
		if index then
			local phase = tonumber(index)
			return function(base, t) return base + bobOffset(t, 0.5, 1.2, phase) end
		end
		index = name:match("^PlanetRing(%d+)$")
		if index then
			local phase = tonumber(index)
			return function(base, t) return spinY(base, t * 0.6) + bobOffset(t, 0.5, 1.2, phase) end
		end
		if name:match("^StarTop") then
			return function(base, t) return spinY(base, t * 0.35) end
		end
		if name:match("^RocketFlame%d+$") then
			table.insert(flickers, part)
		end
	elseif folderName == "PlazaOrbs" then
		index = name:match("^Orb(%d+)$")
		if index then
			local phase = tonumber(index)
			return function(base, t)
				local position = base.Position
				local radius = Vector2.new(position.X, position.Z).Magnitude
				local angle = math.atan2(position.Z, position.X) + t * 0.25
				return CFrame.new(math.cos(angle) * radius, position.Y + math.sin(t * 1.5 + phase) * 0.8,
					math.sin(angle) * radius) * base.Rotation
			end
		end
	elseif folderName == "Rim" then
		index = name:match("^PylonOrb(%d+)$")
		if index then
			local phase = tonumber(index)
			return function(base, t) return base + bobOffset(t, 0.6, 1.4, phase) end
		end
	end
	return nil
end

local function register(part)
	if not part:IsA("BasePart") or part.CanCollide or movers[part] then return end
	local folder = part.Parent
	if not folder or not folder.Parent or folder.Parent.Name ~= "Expansion" then return end
	local motion = classify(part, folder.Name)
	if motion then
		movers[part] = { base = part.CFrame, motion = motion }
	end
end

local expansion = world:WaitForChild("Expansion", 30)
if expansion then
	for _, descendant in ipairs(expansion:GetDescendants()) do register(descendant) end
	expansion.DescendantAdded:Connect(register)
end

local resting = false
local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 1 / 30 then return end
	accumulator = 0
	-- Movimento reduzido ou modo de desempenho: tudo volta à posição original.
	local reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true
		or playerGui:GetAttribute("GalaxyLowGraphics") == true
	if reduced then
		-- Movimento reduzido: tudo volta à posição original uma única vez.
		if not resting then
			resting = true
			local parts, frames = {}, {}
			for part, entry in pairs(movers) do
				if part.Parent then
					table.insert(parts, part)
					table.insert(frames, entry.base)
				end
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		return
	end
	resting = false
	local t = os.clock()
	local parts, frames = {}, {}
	for part, entry in pairs(movers) do
		if part.Parent then
			table.insert(parts, part)
			table.insert(frames, entry.motion(entry.base, t))
		else
			movers[part] = nil
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, flame in ipairs(flickers) do
		flame.Transparency = 0.1 + math.random() * 0.35
	end
end)

-- ---------- Céu espacial (só neste cliente) ----------
-- Céu frio e sóbrio: uma galáxia distante e pálida girando devagar, poeira
-- interestelar escura no horizonte, uma faixa estelar fraca e estrelas
-- cadentes raras. Nada de rosa/violeta/ciano saturado.
-- Peças locais, sem colisão e sem consulta: não interferem na mineração.
local skyFolder = Instance.new("Folder")
skyFolder.Name = "GalaxySky"
skyFolder.Parent = workspace

local function skyPart(position, size, color, transparency, material)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material or Enum.Material.Neon
	part.Size = Vector3.new(size, size, size)
	part.Position = position
	part.Color = color
	part.Transparency = transparency
	part.Parent = skyFolder
	return part
end

local random = Random.new(42)
local STARLIGHT = Color3.fromHex("#F2EDE3") -- giz
local WARM_CORE = Color3.fromHex("#E9D6B0")
local COLD_ARM = Color3.fromHex("#AFC0D4")
local DEEP_ARM = Color3.fromHex("#7F8EA3")
local DUST_DARK = Color3.fromHex("#1C2128")
local DUST_WARM = Color3.fromHex("#2E2A27")

-- Galáxia espiral voltada para o centro do mapa (núcleo morno, braços frios).
local galaxyCenter = Vector3.new(-620, 540, -860)
local normal = (Vector3.new(0, 120, 0) - galaxyCenter).Unit
local axisA = normal:Cross(Vector3.yAxis).Unit
local axisB = normal:Cross(axisA).Unit
local galaxy = {}
local function addStar(offset, size, color, transparency)
	local part = skyPart(galaxyCenter + offset, size, color, transparency)
	table.insert(galaxy, { part = part, offset = offset })
end
for _ = 1, 18 do
	local angle = random:NextNumber(0, math.pi * 2)
	local radius = random:NextNumber(0, 40)
	addStar(axisA * math.cos(angle) * radius + axisB * math.sin(angle) * radius,
		random:NextNumber(18, 30), WARM_CORE:Lerp(STARLIGHT, random:NextNumber(0, 0.5)), random:NextNumber(0.68, 0.82))
end
for arm = 0, 1 do
	for k = 1, 80 do
		local progress = k / 80
		local angle = arm * math.pi + progress * math.pi * 3.2
		local radius = 45 + progress * 380
		local jitter = (1 - progress * 0.4) * 34
		local offset = axisA * (math.cos(angle) * radius + random:NextNumber(-jitter, jitter))
			+ axisB * (math.sin(angle) * radius + random:NextNumber(-jitter, jitter))
			+ normal * random:NextNumber(-12, 12)
		local color = WARM_CORE:Lerp(COLD_ARM, math.min(progress * 2, 1)):Lerp(DEEP_ARM, math.max(progress - 0.5, 0))
		addStar(offset, random:NextNumber(6, 14) * (1.2 - progress * 0.5), color, random:NextNumber(0.72, 0.9))
	end
end

-- Poeira interestelar escura ao redor do horizonte (fosca, sem brilho).
for index = 1, 6 do
	local angle = index / 6 * math.pi * 2 + random:NextNumber(-0.3, 0.3)
	local distance = random:NextNumber(950, 1300)
	skyPart(Vector3.new(math.cos(angle) * distance, random:NextNumber(220, 520), math.sin(angle) * distance),
		random:NextNumber(380, 600), index % 2 == 0 and DUST_DARK or DUST_WARM, 0.94, Enum.Material.SmoothPlastic)
end

-- Faixa estelar fraca cruzando o céu.
for k = 0, 50 do
	local progress = k / 50
	local angle = progress * math.pi
	local position = Vector3.new(math.cos(angle) * 1100, 380 + math.sin(angle) * 520, 300 - progress * 600)
		+ Vector3.new(random:NextNumber(-60, 60), random:NextNumber(-40, 40), random:NextNumber(-60, 60))
	skyPart(position, random:NextNumber(40, 80), STARLIGHT:Lerp(COLD_ARM, random:NextNumber(0.2, 0.7)),
		random:NextNumber(0.95, 0.975))
end

-- Em Nebulon (vazio estrelado) o céu é levado para a origem do planeta; em
-- Vulkar e Cryon ele sai da cena para não brigar com a névoa local.
local SKY_PLANETS = { TerraNova = true, Nebulon = true }
local skyOffset = Vector3.zero
local function placeSky(planetId)
	local planet = planetById[planetId]
	local target = planet and Vector3.new(planet.Origin[1], 0, planet.Origin[2]) or Vector3.zero
	local delta = target - skyOffset
	if delta.Magnitude < 1 then return end
	skyOffset = target
	local parts, frames = {}, {}
	for _, part in ipairs(skyFolder:GetChildren()) do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(frames, part.CFrame + delta)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Modo de desempenho: o céu galáctico inteiro sai da cena.
local function applyQuality()
	-- (não usar "cond and nil or x": nil faz a expressão cair sempre em x)
	if playerGui:GetAttribute("GalaxyLowGraphics") or not SKY_PLANETS[activePlanet] then
		skyFolder.Parent = nil
	else
		placeSky(activePlanet)
		skyFolder.Parent = workspace
	end
end
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(applyQuality)
applyQuality()

-- Reavalia o planeta a cada 0,5 s (e na hora, quando o atributo muda).
local function refreshPlanet()
	local planetId = currentPlanet()
	if planetId ~= activePlanet then
		activePlanet = planetId
		applyQuality()
	end
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(refreshPlanet)
task.spawn(function()
	while true do
		task.wait(0.5)
		refreshPlanet()
	end
end)

local galaxyClock = 0
RunService.Heartbeat:Connect(function(dt)
	galaxyClock += dt
	if galaxyClock < 1 / 20 or playerGui:GetAttribute("GalaxyReduceMotion")
		or playerGui:GetAttribute("GalaxyLowGraphics") or not skyFolder.Parent then return end
	galaxyClock = 0
	local rotation = CFrame.fromAxisAngle(normal, os.clock() * 0.015)
	local parts, frames = {}, {}
	for _, star in ipairs(galaxy) do
		table.insert(parts, star.part)
		table.insert(frames, CFrame.new(galaxyCenter + skyOffset + rotation:VectorToWorldSpace(star.offset)))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)

-- Estrelas cadentes de tempos em tempos.
local function shootingStar()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local origin = camera.CFrame.Position
	local start = origin + Vector3.new(random:NextNumber(-500, 500), random:NextNumber(260, 420), random:NextNumber(-500, 500))
	local heading = Vector3.new(random:NextNumber(-1, 1), -0.35, random:NextNumber(-1, 1)).Unit
	local star = skyPart(start, 3, STARLIGHT, 0.1)
	local head = Instance.new("Attachment")
	head.Position = Vector3.new(0, 1.5, 0)
	head.Parent = star
	local tail = Instance.new("Attachment")
	tail.Position = Vector3.new(0, -1.5, 0)
	tail.Parent = star
	local trail = Instance.new("Trail")
	trail.Attachment0 = head
	trail.Attachment1 = tail
	trail.Lifetime = 0.45
	trail.LightEmission = 0.6
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(STARLIGHT, COLD_ARM)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = star
	local tween = TweenService:Create(star, TweenInfo.new(1.3, Enum.EasingStyle.Linear), {
		Position = start + heading * 420,
		Transparency = 1,
	})
	tween.Completed:Once(function() star:Destroy() end)
	tween:Play()
end

task.spawn(function()
	while true do
		task.wait(random:NextNumber(10, 22)) -- raras: um evento, não um enfeite constante
		if not playerGui:GetAttribute("GalaxyReduceMotion") and not playerGui:GetAttribute("GalaxyLowGraphics")
			and skyFolder.Parent then
			shootingStar()
		end
	end
end)
