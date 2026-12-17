-- Detalhes do mapa (só neste cliente): flora alienígena no chão aberto e
-- títulos de zona ao entrar em cada área. Nada colide nem recebe cliques.
-- Respeita "Efeitos do cenário" (modo de desempenho) e "Movimento reduzido".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local C = Theme.Color
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local world = workspace:WaitForChild("TerraNova")

-- ---------- Flora alienígena ----------
local flora = Instance.new("Folder")
flora.Name = "GalaxyFlora"

local function piece(cframe, size, color, material, shape, transparency)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = flora
	return part
end

local VERTICAL = CFrame.Angles(0, 0, math.rad(90))
local CAPS = { Color3.fromHex("#5B3FD1"), Color3.fromHex("#2BA6A0"), Color3.fromHex("#B0408F"), Color3.fromHex("#3D6FD8") }
local GRASS = { Color3.fromHex("#2D6E70"), Color3.fromHex("#4B3B8F"), Color3.fromHex("#2F5C8A") }
local GLOW = { Color3.fromHex("#7CF3E6"), Color3.fromHex("#FF8AD8"), Color3.fromHex("#9EB7FF") }

local lanterns = {} -- bulbos que ganham vagalumes (declarado antes de kinds.lantern usar)
local kinds = {}
function kinds.mushrooms(at, rng)
	for _ = 1, rng:NextInteger(2, 4) do
		local offset = Vector3.new(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.4, 1.4))
		local height = rng:NextNumber(0.8, 2.2)
		local base = at + offset
		piece(CFrame.new(base + Vector3.new(0, height / 2, 0)) * VERTICAL, Vector3.new(height, 0.28, 0.28),
			Color3.fromHex("#D9D2F2"))
		local capSize = rng:NextNumber(1.1, 2)
		local cap = CAPS[rng:NextInteger(1, #CAPS)]
		piece(CFrame.new(base + Vector3.new(0, height, 0)), Vector3.new(capSize, capSize * 0.5, capSize), cap,
			Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		-- Pintas brilhantes: acento pequeno de neon.
		for _ = 1, 2 do
			local angle = rng:NextNumber(0, math.pi * 2)
			piece(CFrame.new(base + Vector3.new(math.cos(angle) * capSize * 0.28, height + capSize * 0.18,
				math.sin(angle) * capSize * 0.28)), Vector3.new(0.18, 0.12, 0.18), GLOW[rng:NextInteger(1, #GLOW)],
				Enum.Material.Neon, Enum.PartType.Ball)
		end
	end
end
function kinds.grass(at, rng)
	local color = GRASS[rng:NextInteger(1, #GRASS)]
	for _ = 1, rng:NextInteger(5, 8) do
		local height = rng:NextNumber(0.8, 1.8)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local lean = rng:NextNumber(10, 30)
		piece(CFrame.new(at + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8)))
			* CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.new(0, height / 2, 0),
			Vector3.new(0.14, height, 0.3), color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.15)))
	end
end
function kinds.crystals(at, rng)
	local color = GLOW[rng:NextInteger(1, #GLOW)]
	for _ = 1, rng:NextInteger(2, 3) do
		local height = rng:NextNumber(0.8, 1.8)
		local frame = CFrame.new(at + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)))
			* CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-20, 20)))
			* CFrame.new(0, height / 2, 0)
		local crystal = piece(frame * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.4, height, 0.4),
			color:Lerp(Color3.fromHex("#1A1440"), 0.3), Enum.Material.Glass, nil, 0.2)
		crystal.Reflectance = 0.3
		piece(frame * CFrame.new(0, height / 2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
			Vector3.new(0.26, 0.26, 0.26), color, Enum.Material.Neon)
	end
end
function kinds.lantern(at, rng)
	local height = rng:NextNumber(2.4, 3.6)
	piece(CFrame.new(at + Vector3.new(0, height / 2, 0)) * VERTICAL, Vector3.new(height, 0.16, 0.16), Color3.fromHex("#2D6E70"))
	for side = -1, 1, 2 do
		piece(CFrame.new(at + Vector3.new(side * 0.35, height * 0.45, 0)) * CFrame.Angles(0, 0, math.rad(side * -50)),
			Vector3.new(0.12, 0.5, 0.35), Color3.fromHex("#3F8F7A"))
	end
	local color = GLOW[rng:NextInteger(1, #GLOW)]
	local bulb = piece(CFrame.new(at + Vector3.new(0, height + 0.3, 0)), Vector3.new(0.7, 0.85, 0.7), color,
		Enum.Material.Neon, Enum.PartType.Ball, 0.15)
	table.insert(lanterns, bulb)
	if rng:NextNumber() < 0.35 then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 9
		light.Brightness = 0.7
		light.Parent = bulb
	end
end
local kindList = { "mushrooms", "mushrooms", "grass", "grass", "grass", "crystals", "lantern" }

-- Áreas ocupadas: caixa orientada (3D) de cada peça, num índice por células de 16 studs.
-- O teste em 3D funciona para qualquer rotação (discos e cilindros deitados inclusive).
local CELL = 16
local occupied = {}
local function cellKey(x, z) return math.floor(x / CELL) .. ":" .. math.floor(z / CELL) end
local function index(part)
	local size = part.Size
	-- O chão e os grandes anéis/faixas/penhascos do terreno (diagonal > 140) não
	-- bloqueiam: são discos decorativos cuja caixa cobriria o mapa inteiro.
	-- Caminhos (~105), crateras e construções continuam bloqueando.
	if part.Name == "Surface" or size.Magnitude > 140 then return end
	local radius = size.Magnitude / 2 + 3
	local position = part.Position
	for cx = math.floor((position.X - radius) / CELL), math.floor((position.X + radius) / CELL) do
		for cz = math.floor((position.Z - radius) / CELL), math.floor((position.Z + radius) / CELL) do
			local key = cx .. ":" .. cz
			occupied[key] = occupied[key] or {}
			table.insert(occupied[key], part)
		end
	end
end
local function blocked(point)
	local list = occupied[cellKey(point.X, point.Z)]
	if not list then return false end
	for _, part in ipairs(list) do
		if part.Parent then
			local localPoint = part.CFrame:PointToObjectSpace(point)
			local half = part.Size / 2 + Vector3.new(2.5, 2.5, 2.5)
			if math.abs(localPoint.X) < half.X and math.abs(localPoint.Y) < half.Y and math.abs(localPoint.Z) < half.Z then
				return true
			end
		end
	end
	return false
end

-- ---------- Estátua do ORBI (marco perto da praça) ----------
-- Procura um ponto livre perto do centro e monta o robô de frente para a praça.
local function areaFree(center, radius)
	for dx = -radius, radius, 2 do
		for dz = -radius, radius, 2 do
			if dx * dx + dz * dz <= radius * radius and blocked(center + Vector3.new(dx, 1, dz)) then
				return false
			end
		end
	end
	return true
end

local function buildStatue(params)
	local spot
	for _, radius in ipairs({ 42, 52, 64, 78 }) do
		for step = 0, 23 do
			local angle = step * math.pi / 12 + 0.3
			local probe = Vector3.new(math.cos(angle) * radius, 120, math.sin(angle) * radius)
			local hit = workspace:Raycast(probe, Vector3.new(0, -240, 0), params)
			if hit and hit.Instance.Name == "Surface" and areaFree(hit.Position, 7) then
				spot = hit.Position
				break
			end
		end
		if spot then break end
	end
	if not spot then return end
	local facing = CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0))
	local function at(x, y, z) return facing * CFrame.new(x, y, z) end
	local FROST = Color3.fromHex("#E6ECFF")
	local METAL = Color3.fromHex("#2A2147")
	local CYAN = Color3.fromHex("#5CF0FF")
	local parts = {}
	local function add(cframe, size, color, material, shape, solid)
		local part = piece(cframe, size, color, material, shape)
		part.CanCollide = solid == true -- colisão local: o personagem não atravessa a estátua
		table.insert(parts, part)
		return part
	end
	add(at(0, 0.6, 0) * VERTICAL, Vector3.new(1.2, 10, 10), METAL, Enum.Material.Metal, Enum.PartType.Cylinder, true)
	add(at(0, 1.6, 0) * VERTICAL, Vector3.new(0.8, 8, 8), METAL:Lerp(FROST, 0.15), Enum.Material.Metal, Enum.PartType.Cylinder, true)
	add(at(0, 2.05, 0) * VERTICAL, Vector3.new(0.1, 8.2, 8.2), CYAN, Enum.Material.Neon, Enum.PartType.Cylinder)
	add(at(0, 4.6, 0), Vector3.new(4, 4.4, 3.4), FROST, Enum.Material.SmoothPlastic, Enum.PartType.Ball, true)
	add(at(0, 4.4, -1.55), Vector3.new(1.6, 1.2, 0.3), CYAN:Lerp(METAL, 0.5), Enum.Material.SmoothPlastic)
	add(at(0, 8.2, 0), Vector3.new(4.6, 3.8, 3.8), FROST, Enum.Material.SmoothPlastic, Enum.PartType.Ball, true)
	add(at(0, 8.2, -1.75), Vector3.new(3.4, 1.7, 0.45), Color3.fromHex("#120A26"), Enum.Material.Glass)
	for side = -1, 1, 2 do
		add(at(side * 0.75, 8.25, -2.02), Vector3.new(0.55, 0.7, 0.2), CYAN, Enum.Material.Neon, Enum.PartType.Ball)
		-- Braços: um acenando para quem chega na praça.
		local arm = side == 1 and at(2.6, 6.4, -0.3) * CFrame.Angles(0, 0, math.rad(-35))
			or at(-2.4, 4.4, 0) * CFrame.Angles(0, 0, math.rad(15))
		add(arm, Vector3.new(0.9, 2.6, 0.9), FROST:Lerp(METAL, 0.12), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	add(at(0, 10.6, 0) * VERTICAL, Vector3.new(1.4, 0.18, 0.18), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
	local tip = add(at(0, 11.45, 0), Vector3.new(0.6, 0.6, 0.6), CYAN, Enum.Material.Neon, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = CYAN
	light.Range = 14
	light.Brightness = 1
	light.Parent = tip
	table.insert(lanterns, tip)
	local plaque = Instance.new("BillboardGui")
	plaque.Size = UDim2.fromOffset(240, 46)
	plaque.StudsOffset = Vector3.new(0, 3, 0)
	plaque.MaxDistance = 70
	plaque.LightInfluence = 0
	plaque.Parent = tip
	local name = Theme.title(plaque, "ORBI", 24, C.Cyan)
	name.Size = UDim2.new(1, 0, 0, 26)
	local role = Theme.title(plaque, "Guardião de Terra Nova", 14, C.Muted)
	role.Position = UDim2.fromOffset(0, 24)
	role.Size = UDim2.new(1, 0, 0, 18)
	for _, part in ipairs(parts) do index(part) end -- a flora não nasce dentro da estátua
end

-- ---------- Agulhas de rocha na borda do mapa ----------
-- Grupos de pedras altas com cristal no topo emolduram o horizonte.
local function buildSpires(params)
	local rng = Random.new(21)
	local ROCK = Color3.fromHex("#241B3A")
	for cluster = 0, 17 do
		local angle = cluster * math.pi / 9 + rng:NextNumber(-0.12, 0.12)
		local radius = rng:NextNumber(232, 240)
		local hit = workspace:Raycast(Vector3.new(math.cos(angle) * radius, 120, math.sin(angle) * radius),
			Vector3.new(0, -240, 0), params)
		if hit and hit.Instance.Name == "Surface" and not blocked(hit.Position + Vector3.new(0, 1, 0)) then
			local tint = GLOW[rng:NextInteger(1, #GLOW)]
			local made = {}
			for spire = 1, rng:NextInteger(2, 4) do
				local height = rng:NextNumber(10, 26) * (spire == 1 and 1 or 0.6)
				local width = rng:NextNumber(3, 5.5) * (spire == 1 and 1 or 0.75)
				local base = hit.Position + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
				local frame = CFrame.new(base) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, 6),
					math.rad(rng:NextNumber(-8, 8)))
				local lower = piece(frame * CFrame.new(0, height * 0.3, 0), Vector3.new(width, height * 0.6, width),
					ROCK:Lerp(tint, 0.06), Enum.Material.Rock)
				local upper = piece(frame * CFrame.new(0, height * 0.75, 0) * CFrame.Angles(0, math.rad(25), 0),
					Vector3.new(width * 0.65, height * 0.5, width * 0.65), ROCK:Lerp(tint, 0.12), Enum.Material.Rock)
				lower.CanCollide = true
				upper.CanCollide = true
				table.insert(made, lower)
				-- Cristal no topo: vidro escuro com ponta brilhante pequena.
				local crystal = piece(frame * CFrame.new(0, height + 0.8, 0) * CFrame.Angles(0, math.rad(45), 0),
					Vector3.new(width * 0.35, 2.6, width * 0.35), tint:Lerp(ROCK, 0.3), Enum.Material.Glass, nil, 0.15)
				crystal.Reflectance = 0.3
				piece(frame * CFrame.new(0, height + 2.2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
					Vector3.new(0.7, 0.7, 0.7), tint, Enum.Material.Neon)
			end
			for _, part in ipairs(made) do index(part) end
		end
	end
end

-- ---------- Aurora no horizonte ----------
-- Faixas verticais muito translúcidas formando uma cortina ondulada ao longe.
local function buildAurora()
	local colors = { Color3.fromHex("#3DFFC2"), Color3.fromHex("#4FC3FF"), Color3.fromHex("#9B6BFF") }
	for band = 0, 1 do
		local start = band * math.pi + 0.6
		for step = 0, 23 do
			local angle = start + step * 0.045
			local radius = 620 + math.sin(step * 0.6) * 45
			local position = Vector3.new(math.cos(angle) * radius, 250 + math.sin(step * 0.9) * 18, math.sin(angle) * radius)
			local height = 90 + math.sin(step * 1.3) * 30
			piece(CFrame.lookAt(position, Vector3.new(0, position.Y, 0)), Vector3.new(30, height, 1),
				colors[(step // 3 + band) % #colors + 1], Enum.Material.Neon, nil, 0.9)
		end
	end
end

local function growFlora()
	for _, descendant in ipairs(world:GetDescendants()) do
		if descendant:IsA("BasePart") then index(descendant) end
	end
	local statueParams = RaycastParams.new()
	statueParams.FilterType = Enum.RaycastFilterType.Include
	statueParams.FilterDescendantsInstances = { world }
	buildStatue(statueParams)
	buildSpires(statueParams)
	buildAurora()
	local rng = Random.new(7)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world }
	local placed, attempts = 0, 0
	while placed < 140 and attempts < 1400 do
		attempts += 1
		if attempts % 120 == 0 then task.wait() end -- espalha o trabalho entre quadros
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(36, 228)
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -240, 0), params)
		-- Testa um ponto logo acima do chão (pega caminhos, crateras e bases de objetos).
		if hit and hit.Instance.Name == "Surface" and not blocked(hit.Position + Vector3.new(0, 1, 0)) then
			kinds[kindList[rng:NextInteger(1, #kindList)]](hit.Position, rng)
			placed += 1
		end
	end
end

local function applyQuality()
	-- (não usar "cond and nil or x": nil faz a expressão cair sempre em x)
	if playerGui:GetAttribute("GalaxyLowGraphics") then
		flora.Parent = nil
	else
		flora.Parent = workspace
	end
end
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(applyQuality)
task.spawn(function()
	task.wait(2) -- deixa o cenário terminar de carregar
	growFlora()
	applyQuality()
	-- Vagalumes subindo de algumas lanternas.
	for i, bulb in ipairs(lanterns) do
		if i % 2 == 1 then
			local motes = Instance.new("ParticleEmitter")
			motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			motes.Color = ColorSequence.new(bulb.Color, Color3.new(1, 1, 1))
			motes.LightEmission = 1
			motes.Rate = 1.5
			motes.Lifetime = NumberRange.new(2.5, 4)
			motes.Speed = NumberRange.new(0.4, 1)
			motes.SpreadAngle = Vector2.new(60, 60)
			motes.Acceleration = Vector3.new(0, 0.3, 0)
			motes.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.4, 0.22),
				NumberSequenceKeypoint.new(1, 0),
			})
			motes.Parent = bulb
		end
	end
end)

-- Lanternas e cogumelos "respiram" devagar (só o brilho).
local glowing = {}
task.delay(4, function()
	for _, part in ipairs(flora:GetDescendants()) do
		if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
			table.insert(glowing, { part = part, base = part.Transparency, phase = math.random() * 6.28 })
		end
	end
end)
local pulseClock = 0
RunService.Heartbeat:Connect(function(dt)
	pulseClock += dt
	if pulseClock < 1 / 10 or not flora.Parent or playerGui:GetAttribute("GalaxyReduceMotion") then return end
	pulseClock = 0
	local t = os.clock()
	for _, entry in ipairs(glowing) do
		entry.part.Transparency = math.clamp(entry.base + (math.sin(t * 1.3 + entry.phase) + 1) * 0.15, 0, 1)
	end
end)

-- ---------- Títulos de zona ----------
local zones = {
	{ "Praça Central", "Ponto de chegada de Terra Nova", { "Arrival", "LandingPad" }, 20, C.Cyan },
	-- A caverna vem antes da mina: fica dentro do raio da mina.
	{ "Caverna Azul", "Um sinal estranho ecoa aqui", { "Cave", "BackWall" }, 14, C.Blue },
	{ "Mina de Terra Nova", "Ferro, cobre e cristais", { "MiningAreas", "MiningPlatform" }, 38, C.Cyan },
	{ "Loja Orion", "Ferramentas, mochilas e ovos", { "Shop", "Floor" }, 30, C.Gold },
	{ "Estação de Venda", "Troque minérios por Créditos", { "SaleStation", "Counter" }, 22, C.Gold },
	{ "Estação de Pets", "OVNI de resgate e ovos alienígenas", { "PetShop", "Terminal" }, 30, C.Pink },
	{ "Hangar Orion", "A Orion Scout aguarda", { "Hangar", "LandingPad" }, 34, C.Violet },
}
-- Áreas desbloqueáveis: nome e cor vêm de MiningConfig.Zones.
local zoneAnchors = { East = { "Expansion", "DeepMines", "PlatformEast" },
	West = { "Expansion", "DeepMines", "PlatformWest" } }
for _, zone in ipairs(Config.Zones) do
	local path = zoneAnchors[zone.Id]
	if path then
		local ores = {}
		for _, oreId in ipairs(zone.Ores) do
			local ore = Config.Ores[oreId]
			table.insert(ores, ore and ore.Name or oreId)
		end
		table.insert(zones, { zone.Name, table.concat(ores, ", "), path, 26, Color3.fromHex(zone.Color) })
	end
end

-- ---------- Planetas (Workspace.Planets.<Id>) ----------
-- Instalações de cada planeta: nome, subtítulo, caminho, raio e intensidade do feixe.
-- Os planetas podem ainda não existir: tudo é procurado com FindFirstChild.
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end

local function planetModel(planetId)
	local planets = workspace:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(planetId)
end

local planetZones = {} -- [planetId] = lista de zonas do planeta
for _, planet in ipairs(Config.Planets) do
	if planet.Id ~= "TerraNova" then
		local color = Color3.fromHex(planet.Color)
		local ores = {}
		for _, zone in ipairs(Config.Zones) do
			if zone.Id == planet.Zone then
				for _, oreId in ipairs(zone.Ores) do
					local ore = Config.Ores[oreId]
					table.insert(ores, ore and ore.Name or oreId)
				end
			end
		end
		local list = {
			{ "Pouso de " .. planet.Name, "A nave leva de volta ao Hangar", { "ArrivalPad" }, 14, color },
			{ "Mina de " .. planet.Name, #ores > 0 and table.concat(ores, ", ") or planet.Subtitle,
				{ "MiningPlatform" }, 40, color },
			{ "Venda de " .. planet.Name, "Troque minérios por Créditos", { "SaleStation", "Counter" }, 16, color },
			{ "Loja de " .. planet.Name, "Ferramentas e mochilas", { "ShopTerminal" }, 16, color },
		}
		for _, zone in ipairs(list) do
			zone[6] = planet.Id -- raiz do caminho: Workspace.Planets.<Id>
			table.insert(zones, zone)
		end
		planetZones[planet.Id] = list
	end
end

-- Segue o caminho de nomes a partir de TerraNova (ex.: Expansion/DeepMines/PlatformEast)
-- ou, nas zonas de planeta, a partir de Workspace.Planets.<Id>.
local function anchorOf(zone)
	local node = world
	if zone[6] then node = planetModel(zone[6]) end
	for _, name in ipairs(zone[3]) do
		node = node and node:FindFirstChild(name)
	end
	return node
end

-- Planeta atual: atributo do servidor; sem ele, pela posição do personagem.
local function currentPlanet(position)
	local attribute = player:GetAttribute("CurrentPlanet")
	if type(attribute) == "string" and planetById[attribute] then return attribute end
	for _, planet in ipairs(Config.Planets) do
		local offset = Vector2.new(position.X - planet.Origin[1], position.Z - planet.Origin[2])
		if planet.Id ~= "TerraNova" and offset.Magnitude <= 220 then return planet.Id end
	end
	return "TerraNova"
end

-- ---------- Feixes de luz sobre os prédios ----------
-- Colunas finas e translúcidas na cor de cada área, visíveis de longe.
local function lightBeam(anchor, color, faint)
	local base = anchor.Position + Vector3.new(0, 24, 0)
	local extra = faint and 0.06 or 0
	piece(CFrame.new(base + Vector3.new(0, 70, 0)) * VERTICAL, Vector3.new(140, 2.2, 2.2), color,
		Enum.Material.Neon, Enum.PartType.Cylinder, 0.84 + extra)
	piece(CFrame.new(base + Vector3.new(0, 70, 0)) * VERTICAL, Vector3.new(140, 5, 5), color,
		Enum.Material.Neon, Enum.PartType.Cylinder, 0.95 + extra * 0.5)
end

task.spawn(function()
	task.wait(3)
	for _, zone in ipairs(zones) do
		local anchor = not zone[6] and anchorOf(zone)
		if anchor and anchor:IsA("BasePart") and zone[1] ~= "Praça Central" and zone[1] ~= "Caverna Azul" then
			lightBeam(anchor, zone[5], false)
		end
	end
	-- Planetas: reavalia a cada 5 s (o mapa pode chegar depois) até todas as
	-- instalações terem o feixe na cor do planeta.
	local lit = {}
	while true do
		local pending = false
		for _, list in pairs(planetZones) do
			for index, zone in ipairs(list) do
				local anchor = anchorOf(zone)
				if anchor and anchor:IsA("BasePart") then
					if not lit[anchor] then
						lit[anchor] = true
						lightBeam(anchor, zone[5], index == 1) -- pouso: feixe mais discreto
					end
				else
					pending = true
				end
			end
		end
		if not pending then break end
		task.wait(5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyZone"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local banner = Instance.new("Frame")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0.2, 0)
banner.Size = UDim2.new(0.92, 0, 0, 80) -- largura relativa: cabe em celular em pé
local bannerLimit = Instance.new("UISizeConstraint")
bannerLimit.MaxSize = Vector2.new(520, 80)
bannerLimit.Parent = banner
banner.BackgroundTransparency = 1
banner.Visible = false
banner.Parent = gui
local zoneTitle = Theme.title(banner, "", 40, C.White)
zoneTitle.Font = Theme.Font.Hero
zoneTitle.Size = UDim2.new(1, 0, 0, 48)
Theme.fitText(zoneTitle, 40, 18)
local zoneSubtitle = Theme.title(banner, "", 18, C.Muted)
zoneSubtitle.Position = UDim2.fromOffset(0, 48)
zoneSubtitle.Size = UDim2.new(1, 0, 0, 24)
local line = Instance.new("Frame")
line.AnchorPoint = Vector2.new(0.5, 0)
line.Position = UDim2.new(0.5, 0, 0, 46)
line.Size = UDim2.fromOffset(220, 3)
line.BorderSizePixel = 0
Theme.round(line, 2)
line.Parent = banner

local currentZone
local bannerToken = 0
local function showZone(zone)
	bannerToken += 1
	local token = bannerToken
	zoneTitle.Text = string.upper(zone[1])
	zoneTitle.TextColor3 = zone[5]:Lerp(C.White, 0.35)
	zoneSubtitle.Text = zone[2]
	line.BackgroundColor3 = zone[5]
	for _, label in ipairs({ zoneTitle, zoneSubtitle }) do
		label.TextTransparency = 0
		label.TextStrokeTransparency = 0
	end
	line.BackgroundTransparency = 0
	banner.Visible = true
	if not Theme.reducedMotion(banner) then
		line.Size = UDim2.fromOffset(0, 3)
		TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(220, 3) }):Play()
		Theme.pop(zoneTitle, 0.15)
	end
	task.delay(2.6, function()
		if token ~= bannerToken then return end
		local fade = TweenInfo.new(0.8)
		for _, label in ipairs({ zoneTitle, zoneSubtitle }) do
			Theme.tween(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		Theme.tween(line, fade, { BackgroundTransparency = 1 })
		task.delay(0.85, function()
			if token == bannerToken then banner.Visible = false end
		end)
	end)
end

local zoneClock = 0
local lastPlanet
RunService.Heartbeat:Connect(function(dt)
	zoneClock += dt
	if zoneClock < 0.25 then return end
	zoneClock = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or playerGui:GetAttribute("GalaxyMenuOpen") then return end
	-- Chegada a outro planeta: o título do planeta vem antes do título do pouso.
	local planetId = currentPlanet(root.Position)
	local arrived = lastPlanet ~= nil and planetId ~= lastPlanet
	lastPlanet = planetId
	local found
	for _, zone in ipairs(zones) do
		local anchor = anchorOf(zone)
		if anchor and anchor:IsA("BasePart") then
			local offset = root.Position - anchor.Position
			if Vector2.new(offset.X, offset.Z).Magnitude <= zone[4] then
				found = zone
				break
			end
		end
	end
	if arrived then
		local planet = planetById[planetId]
		if planet then
			showZone({ planet.Name, planet.Subtitle, {}, 0, Color3.fromHex(planet.Color) })
		end
		currentZone = found -- não substitui o título do planeta pelo da zona de pouso
		return
	end
	-- Só anuncia ao entrar numa zona nova (sair para o campo aberto não mostra nada).
	if found and found ~= currentZone then
		showZone(found)
	end
	currentZone = found
end)
