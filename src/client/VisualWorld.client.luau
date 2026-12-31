-- Atmosfera do mundo no cliente: poeira fina no ar, cenário vivo e céu.
-- Direção de arte 9 ("turno da noite na fronteira"): o gigante gasoso Asterion
-- domina o céu; neon só em luzes pequenas do cenário.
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
	SaleStation = true, PetShop = true, PetShopSmall = true, PetShopBig = true, FusionMachine = true, MiningPlatform = true }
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
-- cliente: os planetas distantes giram e as ilhas flutuam.
-- Minérios, balcões e terminais nunca são movidos.
local movers = {}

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
end)

-- ---------- Céu espacial (só neste cliente) ----------
-- Um protagonista em vez de muitos pontos: Asterion, o gigante gasoso com anel que
-- domina o horizonte, duas luas e o tráfego de cargueiros da Companhia.
-- Peças locais, sem colisão e sem consulta: não interferem na mineração.
local skyFolder = Instance.new("Folder")
skyFolder.Name = "GalaxySky"
skyFolder.Parent = workspace

local STARLIGHT = Color3.fromHex("#F2EDE3") -- giz
local COLD_ARM = Color3.fromHex("#AFC0D4")
local random = Random.new(42)

local function skyPart(cframe, size, color, material, shape, transparency)
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material or Enum.Material.SmoothPlastic
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = skyFolder
	return part
end

-- Asterion: discos empilhados formam a esfera; cada faixa de latitude tem uma cor.
local ASTERION = CFrame.new(-560, 330, -980) * CFrame.Angles(math.rad(14), 0, math.rad(-19))
local ASTERION_RADIUS = 270
local BANDS = { "#C98F62", "#E0B384", "#B8744C", "#EBCBA0", "#D39A6A", "#9C5A3E", "#E3B98C", "#C07F55", "#F0D6B0", "#A9694A" }
local SLICES = 44
for slice = 0, SLICES - 1 do
	local from = -1 + slice * 2 / SLICES
	local middle = from + 1 / SLICES
	local radius = math.sqrt(math.max(0.004, 1 - middle * middle)) * ASTERION_RADIUS
	-- Faixas de larguras diferentes: o índice avança em passos irregulares.
	local band = math.floor(slice * 0.43 + math.sin(slice * 1.7) * 0.7) % #BANDS + 1
	local color = Color3.fromHex(BANDS[band]):Lerp(Color3.fromHex("#8A5A46"), math.abs(middle) * 0.45)
	skyPart(ASTERION * CFrame.new(0, middle * ASTERION_RADIUS, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(ASTERION_RADIUS * 2 / SLICES + 0.6, radius * 2, radius * 2), color, nil, Enum.PartType.Cylinder)
end
-- Anel: três faixas de placas, com um vão entre elas.
for _, ring in ipairs({ { 372, 44, "#CDB798", 0.25 }, { 428, 40, "#A98F76", 0.4 }, { 492, 26, "#DCCBB0", 0.55 } }) do
	local count = 56
	local length = 2 * math.pi * ring[1] / count + 3
	for index = 1, count do
		local angle = index / count * math.pi * 2
		skyPart(ASTERION * CFrame.Angles(0, angle, 0) * CFrame.new(ring[1], 0, 0),
			Vector3.new(ring[2], 1.5, length),
			Color3.fromHex(ring[3]):Lerp(Color3.fromHex("#6E5A4C"), random:NextNumber(0, 0.3)), nil,
			Enum.PartType.Block, ring[4])
	end
end
-- Duas luas, com crateras chapadas.
for _, moon in ipairs({ { Vector3.new(420, 360, -900), 92, "#A8A39A" }, { Vector3.new(-1080, 250, 180), 58, "#8FA3AD" } }) do
	local color = Color3.fromHex(moon[3])
	skyPart(CFrame.new(moon[1]), Vector3.one * moon[2], color)
	for _ = 1, 6 do
		local direction = (-moon[1].Unit + Vector3.new(random:NextNumber(-0.8, 0.8), random:NextNumber(-0.8, 0.8),
			random:NextNumber(-0.8, 0.8))).Unit
		skyPart(CFrame.new(moon[1] + direction * moon[2] * 0.41), Vector3.one * moon[2] * random:NextNumber(0.14, 0.26),
			color:Lerp(Color3.fromHex("#3A3F44"), 0.3))
	end
end

-- Em Nebulon (vazio estrelado) e nos mundos divertidos o céu vai para a origem do planeta; em
-- Vulkar e Cryon ele sai da cena para não brigar com a névoa local.
local SKY_PLANETS = { TerraNova = true, Nebulon = true, Lanchonia = true, Banhonia = true, Recreio = true,
	Pixelonia = true, Pijamia = true, Festolandia = true, Brainrot = true }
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

-- Cargueiros da Companhia cruzando o céu, bem alto, com luzes de navegação.
local HULL = { Color3.fromHex("#E2D8C3"), Color3.fromHex("#6B7176"), Color3.fromHex("#E8641A") }
local freighters = {}
for index, route in ipairs({ { 330, 150, 0.021 }, { 420, 205, -0.014 }, { 260, 240, 0.017 } }) do
	local parts = {}
	local function add(offset, size, color, material, shape)
		table.insert(parts, { part = skyPart(CFrame.new(0, route[2], 0), size, color, material, shape), offset = offset })
	end
	add(CFrame.new(0, 0, 0), Vector3.new(7, 5, 34), HULL[2], Enum.Material.Metal, Enum.PartType.Block)
	for box = 0, 3 do
		add(CFrame.new(0, 4.5, -10 + box * 7.5), Vector3.new(8, 5, 6.6), HULL[(box + index) % 3 + 1], Enum.Material.Metal,
			Enum.PartType.Block)
	end
	add(CFrame.new(0, 3, -19), Vector3.new(6, 7, 6), HULL[1], Enum.Material.Metal, Enum.PartType.Block)
	add(CFrame.new(0, 5, -22.1), Vector3.new(4.6, 1.4, 0.3), Color3.fromHex("#FFB36B"), Enum.Material.Neon, Enum.PartType.Block)
	for side = -1, 1, 2 do
		add(CFrame.new(side * 3, 0, 17.6) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(1, 3.6, 3.6),
			Color3.fromHex("#FFC58A"), Enum.Material.Neon, Enum.PartType.Cylinder)
	end
	table.insert(freighters, { parts = parts, radius = route[1], height = route[2], speed = route[3], phase = index * 2.1 })
end

local trafficClock = 0
RunService.Heartbeat:Connect(function(dt)
	trafficClock += dt
	if trafficClock < 1 / 30 or playerGui:GetAttribute("GalaxyReduceMotion")
		or playerGui:GetAttribute("GalaxyLowGraphics") or not skyFolder.Parent then return end
	trafficClock = 0
	local parts, frames = {}, {}
	for _, ship in ipairs(freighters) do
		local angle = os.clock() * ship.speed + ship.phase
		local heading = ship.speed > 0 and 0 or math.pi
		local base = CFrame.new(skyOffset) * CFrame.Angles(0, -angle, 0) * CFrame.new(ship.radius, ship.height, 0)
			* CFrame.Angles(0, math.pi + heading, 0)
		for _, entry in ipairs(ship.parts) do
			table.insert(parts, entry.part)
			table.insert(frames, base * entry.offset)
		end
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
	local star = skyPart(CFrame.new(start), Vector3.one * 3, STARLIGHT, Enum.Material.Neon, nil, 0.1)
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
