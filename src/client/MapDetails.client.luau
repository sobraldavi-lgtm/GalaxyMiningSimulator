-- Detalhes do mapa (só neste cliente): vegetação rasteira, estacas de
-- topografia, a estátua do ORBI, agulhas de rocha e a placa de zona que
-- aparece ao entrar em cada área. Nada colide (exceto estátua e agulhas, só
-- localmente) nem recebe cliques.
-- Direção de arte 8.0 ("Companhia de Mineração Orion"): cores chapadas e
-- foscas, neon só em luzes pequenas; holofotes quentes e discretos.
-- Respeita "Efeitos do cenário" (modo de desempenho) e "Movimento reduzido".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local world = workspace:WaitForChild("TerraNova")

-- Paleta da direção de arte (docs/DIRECAO-DE-ARTE.md).
local PAL = {
	Orange = Color3.fromHex("#F26B1D"),
	Bone = Color3.fromHex("#E9E1CF"),
	Graphite = Color3.fromHex("#2C3236"),
	Charcoal = Color3.fromHex("#1F2326"),
	Ink = Color3.fromHex("#1A1C1E"),
	Outline = Color3.fromHex("#121416"),
	Mustard = Color3.fromHex("#E8B42C"),
	Moss = Color3.fromHex("#6BA34A"),
	Petrol = Color3.fromHex("#2F7F86"),
	Brick = Color3.fromHex("#C2412D"),
	Plum = Color3.fromHex("#7A4E9A"),
	Plate = Color3.fromHex("#5C6166"),
	Sodium = Color3.fromHex("#FFB36B"),
	Concrete = Color3.fromHex("#8C8880"),
	Rock = Color3.fromHex("#4E4740"),
	Wood = Color3.fromHex("#6E5039"),
}

-- Fontes: Oswald para títulos e etiquetas, com reserva segura.
local function fontFace(family, weight, fallback)
	local ok, face = pcall(Font.new, "rbxasset://fonts/families/" .. family .. ".json", weight)
	if ok and face then return face end
	return Font.fromEnum(fallback)
end
local TITLE_FONT = fontFace("Oswald", Enum.FontWeight.Bold, Enum.Font.GothamBold)
local BODY_FONT = fontFace("Nunito", Enum.FontWeight.SemiBold, Enum.Font.GothamMedium)
local CODE_FONT = fontFace("RobotoMono", Enum.FontWeight.Bold, Enum.Font.Code)

local function reducedMotion()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true
end

-- ---------- Vegetação e adereços ----------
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
-- Fungos e capim de planeta poeirento: tons secos, nada fluorescente.
local CAPS = { Color3.fromHex("#9C6B45"), Color3.fromHex("#7D5B7A"), Color3.fromHex("#B88A4A"), Color3.fromHex("#5F7266") }
local GRASS = { Color3.fromHex("#5E6B45"), Color3.fromHex("#6F6A48"), Color3.fromHex("#4E5F55") }
local STEMS = Color3.fromHex("#CFC3AA")
local CRYSTALS = { Color3.fromHex("#5E8A93"), Color3.fromHex("#8A7096"), Color3.fromHex("#7D8C6A") }

local kinds = {}
function kinds.mushrooms(at, rng)
	for _ = 1, rng:NextInteger(2, 4) do
		local offset = Vector3.new(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.4, 1.4))
		local height = rng:NextNumber(0.7, 1.9)
		local base = at + offset
		local lean = CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-8, 8)))
		piece(CFrame.new(base + Vector3.new(0, height / 2, 0)) * lean * VERTICAL, Vector3.new(height, 0.3, 0.3), STEMS)
		local capSize = rng:NextNumber(1, 1.9)
		local cap = CAPS[rng:NextInteger(1, #CAPS)]:Lerp(PAL.Bone, rng:NextNumber(0, 0.1))
		piece(CFrame.new(base + Vector3.new(0, height, 0)) * lean, Vector3.new(capSize, capSize * 0.45, capSize), cap,
			Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		-- Pintas foscas (sem brilho).
		local angle = rng:NextNumber(0, math.pi * 2)
		piece(CFrame.new(base + Vector3.new(math.cos(angle) * capSize * 0.28, height + capSize * 0.17,
			math.sin(angle) * capSize * 0.28)), Vector3.new(0.2, 0.1, 0.2), PAL.Bone, Enum.Material.SmoothPlastic,
			Enum.PartType.Ball)
	end
end
function kinds.grass(at, rng)
	local color = GRASS[rng:NextInteger(1, #GRASS)]
	for _ = 1, rng:NextInteger(5, 8) do
		local height = rng:NextNumber(0.7, 1.6)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local lean = rng:NextNumber(10, 30)
		piece(CFrame.new(at + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8)))
			* CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.new(0, height / 2, 0),
			Vector3.new(0.14, height, 0.3), color:Lerp(PAL.Bone, rng:NextNumber(0, 0.15)), Enum.Material.Grass)
	end
end
function kinds.crystals(at, rng)
	-- Cristal bruto meio enterrado: vidro fosco, sem ponta brilhante.
	local color = CRYSTALS[rng:NextInteger(1, #CRYSTALS)]
	for _ = 1, rng:NextInteger(2, 3) do
		local height = rng:NextNumber(0.7, 1.6)
		local frame = CFrame.new(at + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)))
			* CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-25, 25)))
			* CFrame.new(0, height / 2 - 0.2, 0)
		local crystal = piece(frame * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.45, height, 0.45),
			color, Enum.Material.Glass, nil, 0.15)
		crystal.Reflectance = 0.1
	end
	piece(CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
		Vector3.new(1.6, 0.4, 1.3), PAL.Rock, Enum.Material.Rock)
end
function kinds.stake(at, rng)
	-- Estaca de topografia: madeira, fita laranja e etiqueta numerada.
	local height = rng:NextNumber(1.8, 2.8)
	local tilt = CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-6, 6)))
	local base = CFrame.new(at) * tilt
	piece(base * CFrame.new(0, height / 2, 0), Vector3.new(0.22, height, 0.22), PAL.Wood, Enum.Material.Wood)
	piece(base * CFrame.new(0, height - 0.25, 0), Vector3.new(0.26, 0.3, 0.26), PAL.Orange, Enum.Material.SmoothPlastic)
	piece(base * CFrame.new(0.45, height - 0.35, 0) * CFrame.Angles(0, 0, math.rad(-12)),
		Vector3.new(0.8, 0.22, 0.04), PAL.Orange, Enum.Material.Fabric)
	piece(base * CFrame.new(0, height * 0.55, -0.13), Vector3.new(0.2, 0.3, 0.03), PAL.Bone, Enum.Material.SmoothPlastic)
end
local kindList = { "mushrooms", "mushrooms", "grass", "grass", "grass", "crystals", "stake" }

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

-- Placa pintada para BillboardGui: fundo osso, contorno fino e sombra sólida.
local function paintedPlate(parent, title, subtitle, accent)
	local shadow = Instance.new("Frame")
	shadow.Position = UDim2.fromOffset(3, 3)
	shadow.Size = UDim2.new(1, -3, 1, -3)
	shadow.BackgroundColor3 = PAL.Outline
	shadow.BorderSizePixel = 0
	shadow.Parent = parent
	local plate = Instance.new("Frame")
	plate.Size = UDim2.new(1, -3, 1, -3)
	plate.BackgroundColor3 = PAL.Bone
	plate.BorderSizePixel = 0
	plate.Parent = parent
	for _, frame in ipairs({ shadow, plate }) do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = frame
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = PAL.Outline
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = plate
	local tab = Instance.new("Frame")
	tab.Size = UDim2.new(0, 6, 1, 0)
	tab.BackgroundColor3 = accent
	tab.BorderSizePixel = 0
	tab.Parent = plate
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.new(0, 14, 0, 2)
	name.Size = UDim2.new(1, -20, 0.58, 0)
	name.FontFace = TITLE_FONT
	name.Text = title
	name.TextColor3 = PAL.Ink
	name.TextScaled = true
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = plate
	local role = Instance.new("TextLabel")
	role.BackgroundTransparency = 1
	role.Position = UDim2.new(0, 14, 0.58, 0)
	role.Size = UDim2.new(1, -20, 0.36, 0)
	role.FontFace = BODY_FONT
	role.Text = subtitle
	role.TextColor3 = PAL.Graphite
	role.TextScaled = true
	role.TextXAlignment = Enum.TextXAlignment.Left
	role.Parent = plate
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
	-- Leve giro: a estátua não fica perfeitamente alinhada à praça.
	local facing = CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0)) * CFrame.Angles(0, math.rad(7), 0)
	local function at(x, y, z) return facing * CFrame.new(x, y, z) end
	local BODY = PAL.Bone
	local TRIM = PAL.Orange
	local DARK = PAL.Graphite
	local parts = {}
	local function add(cframe, size, color, material, shape, solid)
		local part = piece(cframe, size, color, material, shape)
		part.CanCollide = solid == true -- colisão local: o personagem não atravessa a estátua
		table.insert(parts, part)
		return part
	end
	-- Pedestal de concreto com faixa pintada.
	add(at(0, 0.6, 0) * VERTICAL, Vector3.new(1.2, 10, 10), PAL.Concrete, Enum.Material.Concrete, Enum.PartType.Cylinder, true)
	add(at(0, 1.6, 0) * VERTICAL, Vector3.new(0.8, 8, 8), PAL.Concrete:Lerp(PAL.Ink, 0.12), Enum.Material.Concrete,
		Enum.PartType.Cylinder, true)
	add(at(0, 2.05, 0) * VERTICAL, Vector3.new(0.1, 8.2, 8.2), PAL.Mustard, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	-- Corpo em metal pintado.
	add(at(0, 4.6, 0), Vector3.new(4, 4.4, 3.4), BODY, Enum.Material.Metal, Enum.PartType.Ball, true)
	add(at(0, 4.4, -1.55), Vector3.new(1.6, 1.2, 0.3), TRIM, Enum.Material.Metal)
	add(at(0.5, 4.45, -1.72), Vector3.new(0.4, 0.4, 0.06), PAL.Ink, Enum.Material.SmoothPlastic) -- parafuso / número
	add(at(0, 8.2, 0), Vector3.new(4.6, 3.8, 3.8), BODY:Lerp(PAL.Concrete, 0.08), Enum.Material.Metal, Enum.PartType.Ball, true)
	add(at(0, 8.2, -1.75), Vector3.new(3.4, 1.7, 0.45), DARK, Enum.Material.SmoothPlastic)
	for side = -1, 1, 2 do
		-- Olhos: lâmpadas pequenas de sódio (luz de sinalização).
		add(at(side * 0.75, 8.25, -2.02), Vector3.new(0.5, 0.5, 0.2), PAL.Sodium, Enum.Material.Neon, Enum.PartType.Ball)
		-- Braços: um acenando para quem chega na praça.
		local arm = side == 1 and at(2.6, 6.4, -0.3) * CFrame.Angles(0, 0, math.rad(-35))
			or at(-2.4, 4.4, 0) * CFrame.Angles(0, 0, math.rad(15))
		add(arm, Vector3.new(0.9, 2.6, 0.9), TRIM, Enum.Material.Metal, Enum.PartType.Ball)
	end
	add(at(0, 10.6, 0) * VERTICAL, Vector3.new(1.4, 0.18, 0.18), DARK, Enum.Material.Metal, Enum.PartType.Cylinder)
	local tip = add(at(0, 11.45, 0), Vector3.new(0.5, 0.5, 0.5), PAL.Brick, Enum.Material.Neon, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = PAL.Sodium
	light.Range = 12
	light.Brightness = 0.8
	light.Parent = tip
	local plaque = Instance.new("BillboardGui")
	plaque.Size = UDim2.fromOffset(220, 58)
	plaque.StudsOffset = Vector3.new(0, 3, 0)
	plaque.MaxDistance = 70
	plaque.LightInfluence = 0.6
	plaque.Parent = tip
	paintedPlate(plaque, "ORBI  RB-01", "Guardião de Terra Nova", PAL.Orange)
	for _, part in ipairs(parts) do index(part) end -- a vegetação não nasce dentro da estátua
end

-- ---------- Agulhas de rocha na borda do mapa ----------
-- Grupos de pedras altas emolduram o horizonte; algumas têm um veio de cristal.
local function buildSpires(params)
	local rng = Random.new(21)
	for cluster = 0, 17 do
		local angle = cluster * math.pi / 9 + rng:NextNumber(-0.12, 0.12)
		local radius = rng:NextNumber(232, 240)
		local hit = workspace:Raycast(Vector3.new(math.cos(angle) * radius, 120, math.sin(angle) * radius),
			Vector3.new(0, -240, 0), params)
		if hit and hit.Instance.Name == "Surface" and not blocked(hit.Position + Vector3.new(0, 1, 0)) then
			local tint = CRYSTALS[rng:NextInteger(1, #CRYSTALS)]
			local made = {}
			for spire = 1, rng:NextInteger(2, 4) do
				local height = rng:NextNumber(10, 26) * (spire == 1 and 1 or 0.6)
				local width = rng:NextNumber(3, 5.5) * (spire == 1 and 1 or 0.75)
				local base = hit.Position + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
				local frame = CFrame.new(base) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), rng:NextNumber(0, 6),
					math.rad(rng:NextNumber(-8, 8)))
				local shade = rng:NextNumber(-0.06, 0.06)
				local rock = PAL.Rock:Lerp(shade > 0 and PAL.Bone or PAL.Ink, math.abs(shade))
				local lower = piece(frame * CFrame.new(0, height * 0.3, 0), Vector3.new(width, height * 0.6, width),
					rock, Enum.Material.Rock)
				local upper = piece(frame * CFrame.new(0, height * 0.75, 0) * CFrame.Angles(0, math.rad(25), 0),
					Vector3.new(width * 0.65, height * 0.5, width * 0.65), rock:Lerp(PAL.Concrete, 0.12), Enum.Material.Rock)
				lower.CanCollide = true
				upper.CanCollide = true
				table.insert(made, lower)
				if spire == 1 and rng:NextNumber() < 0.5 then
					-- Veio de cristal fosco na lateral (sem brilho).
					local crystal = piece(frame * CFrame.new(width * 0.45, height * 0.35, 0) * CFrame.Angles(0, 0, math.rad(-20)),
						Vector3.new(width * 0.3, 2.4, width * 0.3), tint, Enum.Material.Glass, nil, 0.1)
					crystal.Reflectance = 0.1
				end
			end
			for _, part in ipairs(made) do index(part) end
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
end)

-- ---------- Títulos de zona ----------
-- { nome, subtítulo, caminho, raio, cor da etiqueta, [planeta] }
local zones = {
	{ "Praça Orion", "Ponto de chegada de Terra Nova", { "Arrival", "LandingPad" }, 20, PAL.Petrol },
	-- A caverna vem antes da mina: fica dentro do raio da mina.
	{ "Caverna Azul", "Tem um sinal estranho aqui dentro", { "Cave", "BackWall" }, 14, PAL.Petrol },
	{ "Mina de Terra Nova", "Ferro, cobre e cristal", { "MiningAreas", "MiningPlatform" }, 38, PAL.Orange },
	{ "Loja Orion", "Ferramentas, mochilas e ovos", { "Shop", "Floor" }, 30, PAL.Mustard },
	{ "Estação de Venda", "Minério vira Créditos", { "SaleStation", "Counter" }, 22, PAL.Moss },
	{ "Estação de Pets", "OVNI de resgate e ovos", { "PetShop", "Terminal" }, 30, PAL.Plum },
	{ "Hangar Orion", "A Orion Scout aguarda", { "Hangar", "LandingPad" }, 34, PAL.Brick },
}
-- Cor de etiqueta: tom do MiningConfig, mais fosco (tinta, não neon).
local function paint(hex)
	return Color3.fromHex(hex):Lerp(PAL.Graphite, 0.22)
end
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
		table.insert(zones, { zone.Name, table.concat(ores, ", "), path, 26, paint(zone.Color) })
	end
end
-- Etiqueta numerada de cada área de Terra Nova (TN-01, TN-02…).
for number, zone in ipairs(zones) do
	zone.Code = string.format("TN-%02d", number)
end

-- ---------- Planetas (Workspace.Planets.<Id>) ----------
-- Instalações de cada planeta: nome, subtítulo, caminho, raio e cor.
-- Os planetas podem ainda não existir: tudo é procurado com FindFirstChild.
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end

local function planetModel(planetId)
	local planets = workspace:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(planetId)
end

local function planetCode(planet)
	return string.upper(string.sub(planet.Id, 1, 2))
end

local planetZones = {} -- [planetId] = lista de zonas do planeta
for _, planet in ipairs(Config.Planets) do
	if planet.Id ~= "TerraNova" then
		local color = paint(planet.Color)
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
			{ "Venda de " .. planet.Name, "Minério vira Créditos", { "SaleStation", "Counter" }, 16, color },
			{ "Loja de " .. planet.Name, "Ferramentas e mochilas", { "ShopTerminal" }, 16, color },
		}
		for number, zone in ipairs(list) do
			zone[6] = planet.Id -- raiz do caminho: Workspace.Planets.<Id>
			zone.Code = string.format("%s-%02d", planetCode(planet), number)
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

-- ---------- Holofotes sobre os prédios ----------
-- Um holofote de sódio por instalação: caixa de lâmpada e um facho quente,
-- fino e muito translúcido, levemente inclinado (cada um para um lado).
local function searchlight(anchor, faint, seed)
	local rng = Random.new(seed)
	local base = anchor.Position + Vector3.new(0, 24, 0)
	local tilt = CFrame.Angles(math.rad(rng:NextNumber(3, 7)), rng:NextNumber(0, math.pi * 2), 0)
	local frame = CFrame.new(base) * tilt
	piece(frame * CFrame.new(0, 0.6, 0), Vector3.new(1.6, 1.2, 1.6), PAL.Graphite, Enum.Material.Metal)
	piece(frame * CFrame.new(0, 1.25, 0), Vector3.new(1.3, 0.1, 1.3), PAL.Sodium, Enum.Material.Neon)
	piece(frame * CFrame.new(0, 31.3, 0) * VERTICAL, Vector3.new(60, 1.3, 1.3), PAL.Sodium,
		Enum.Material.Neon, Enum.PartType.Cylinder, faint and 0.96 or 0.93)
end

task.spawn(function()
	task.wait(3)
	for number, zone in ipairs(zones) do
		local anchor = not zone[6] and anchorOf(zone)
		if anchor and anchor:IsA("BasePart") and zone[1] ~= "Praça Orion" and zone[1] ~= "Caverna Azul" then
			searchlight(anchor, false, number)
		end
	end
	-- Planetas: reavalia a cada 5 s (o mapa pode chegar depois) até todas as
	-- instalações terem o holofote.
	local lit = {}
	while true do
		local pending = false
		for planetId, list in pairs(planetZones) do
			for number, zone in ipairs(list) do
				local anchor = anchorOf(zone)
				if anchor and anchor:IsA("BasePart") then
					if not lit[anchor] then
						lit[anchor] = true
						searchlight(anchor, number == 1, #planetId * 10 + number) -- pouso: facho mais discreto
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

-- ---------- Placa de zona (na tela) ----------
-- Placa pintada: fundo osso, contorno escuro de 1 px, sombra sólida deslocada,
-- etiqueta numerada na cor da área e título em Oswald (caixa normal).
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyZone"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local BANNER_Y = 0.17
local banner = Instance.new("CanvasGroup")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, BANNER_Y, 0)
banner.Size = UDim2.new(0.86, 0, 0, 76) -- largura relativa: cabe em celular em pé
banner.BackgroundTransparency = 1
banner.Visible = false
banner.Parent = gui
local bannerLimit = Instance.new("UISizeConstraint")
bannerLimit.MaxSize = Vector2.new(420, 76)
bannerLimit.Parent = banner

local bannerShadow = Instance.new("Frame")
bannerShadow.Position = UDim2.fromOffset(4, 4)
bannerShadow.Size = UDim2.new(1, -4, 1, -4)
bannerShadow.BackgroundColor3 = PAL.Outline
bannerShadow.BorderSizePixel = 0
bannerShadow.Parent = banner
local plate = Instance.new("Frame")
plate.Size = UDim2.new(1, -4, 1, -4)
plate.BackgroundColor3 = PAL.Bone
plate.BorderSizePixel = 0
plate.Parent = banner
for _, frame in ipairs({ bannerShadow, plate }) do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = frame
end
local plateStroke = Instance.new("UIStroke")
plateStroke.Color = PAL.Outline
plateStroke.Thickness = 1
plateStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
plateStroke.Parent = plate

-- Etiqueta numerada à esquerda (cor da área, texto tinta).
local tag = Instance.new("Frame")
tag.Size = UDim2.new(0, 64, 1, 0)
tag.BorderSizePixel = 0
tag.Parent = plate
local tagCorner = Instance.new("UICorner")
tagCorner.CornerRadius = UDim.new(0, 5)
tagCorner.Parent = tag
local tagEdge = Instance.new("Frame") -- deixa reto o lado que encosta no texto
tagEdge.AnchorPoint = Vector2.new(1, 0)
tagEdge.Position = UDim2.new(1, 0, 0, 0)
tagEdge.Size = UDim2.new(0, 6, 1, 0)
tagEdge.BorderSizePixel = 0
tagEdge.Parent = tag
local tagText = Instance.new("TextLabel")
tagText.BackgroundTransparency = 1
tagText.Size = UDim2.fromScale(1, 1)
tagText.FontFace = CODE_FONT
tagText.TextSize = 15
tagText.TextColor3 = PAL.Ink
tagText.Parent = tag

local zoneTitle = Instance.new("TextLabel")
zoneTitle.BackgroundTransparency = 1
zoneTitle.Position = UDim2.new(0, 76, 0, 6)
zoneTitle.Size = UDim2.new(1, -88, 0, 36)
zoneTitle.FontFace = TITLE_FONT
zoneTitle.TextSize = 30
zoneTitle.TextScaled = true
zoneTitle.TextColor3 = PAL.Ink
zoneTitle.TextXAlignment = Enum.TextXAlignment.Left
zoneTitle.Parent = plate
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = 30
titleLimit.MinTextSize = 16
titleLimit.Parent = zoneTitle
local zoneSubtitle = Instance.new("TextLabel")
zoneSubtitle.BackgroundTransparency = 1
zoneSubtitle.Position = UDim2.new(0, 76, 0, 42)
zoneSubtitle.Size = UDim2.new(1, -88, 0, 20)
zoneSubtitle.FontFace = BODY_FONT
zoneSubtitle.TextSize = 16
zoneSubtitle.TextColor3 = PAL.Graphite
zoneSubtitle.TextXAlignment = Enum.TextXAlignment.Left
zoneSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
zoneSubtitle.Parent = plate

local currentZone
local bannerToken = 0
local function showZone(zone)
	bannerToken += 1
	local token = bannerToken
	zoneTitle.Text = zone[1]
	zoneSubtitle.Text = zone[2]
	tagText.Text = zone.Code or "--"
	tag.BackgroundColor3 = zone[5]
	tagEdge.BackgroundColor3 = zone[5]
	-- Texto da etiqueta: tinta em cores claras, giz nas escuras.
	local _, _, value = zone[5]:ToHSV()
	tagText.TextColor3 = value > 0.62 and PAL.Ink or Color3.fromHex("#F2EDE3")
	banner.GroupTransparency = 0
	banner.Visible = true
	if not reducedMotion() then
		-- Desce 10 px e assenta (sem brilho nem pulsação).
		banner.Position = UDim2.new(0.5, 0, BANNER_Y, -10)
		banner.GroupTransparency = 1
		TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, BANNER_Y, 0), GroupTransparency = 0 }):Play()
	else
		banner.Position = UDim2.new(0.5, 0, BANNER_Y, 0)
	end
	task.delay(2.8, function()
		if token ~= bannerToken then return end
		local fade = TweenService:Create(banner, TweenInfo.new(reducedMotion() and 0.01 or 0.6), { GroupTransparency = 1 })
		fade:Play()
		fade.Completed:Once(function()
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
			local code = planet.Id == "TerraNova" and "TN-00" or planetCode(planet) .. "-00"
			showZone({ planet.Name, planet.Subtitle, {}, 0, paint(planet.Color), Code = code })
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
