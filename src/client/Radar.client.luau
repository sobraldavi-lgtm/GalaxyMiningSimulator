-- Radar da HUD: mostra a direção e a distância relativa dos pontos principais
-- do planeta atual (Terra Nova ou Workspace.Planets.<Id>), girando com a câmera.
-- Visual de instrumento de painel: mostrador carvão, aro grafite, marcas de
-- escala e legenda em fonte de instrumento. Só apresentação.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local C = Theme.Color
-- Paleta "Companhia de Mineração Orion" (chaves novas do tema, com reserva).
local P = {
	Charcoal = C.Charcoal or Color3.fromHex("#1F2326"),
	Graphite = C.Graphite or Color3.fromHex("#2C3236"),
	Bone = C.Bone or Color3.fromHex("#E9E1CF"),
	Ink = C.Ink,
	Chalk = C.Chalk or Color3.fromHex("#F2EDE3"),
	Dust = C.Dust or Color3.fromHex("#A39E92"),
	Orange = C.Orange,
	Mustard = C.Gold,
	Moss = C.Moss or Color3.fromHex("#6BA34A"),
	Teal = C.Teal or Color3.fromHex("#2F7F86"),
	Brick = C.Brick or Color3.fromHex("#C2412D"),
	Plum = C.Plum,
	Shadow = C.Shadow or Color3.fromHex("#121416"),
}
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local MONO = Theme.Font.Mono or pickFont("RobotoMono", Enum.Font.Code)

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca com cantos pouco arredondados e contorno fino escuro.
local function plate(object, color, radius)
	object.BackgroundColor3 = color or P.Graphite
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, radius or 4)
	return edge(object, P.Shadow, 1)
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = parent
	return label
end
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RADIUS = 56 -- raio útil em pixels
local RANGE = 170 -- studs até a borda do radar

-- Quinto campo: só aparece com meteoro chegando ou no chão.
-- Caminhos a partir de TerraNova; ou, nos outros planetas, a partir de Planets.<Id>.
local terraPoints = {
	{ "Mina", { "MiningAreas", "MiningPlatform" }, P.Orange, "pickaxe" },
	{ "Loja", { "Shop", "Floor" }, P.Bone, "shop" },
	{ "Venda", { "SaleStation", "Counter" }, P.Mustard, "coin" },
	{ "OVNI pequeno", { "PetShopSmall", "Terminal" }, P.Moss, "egg" },
	{ "OVNI médio", { "PetShop", "Terminal" }, P.Moss, "egg" },
	{ "OVNI grande", { "PetShopBig", "Terminal" }, P.Moss, "egg" },
	{ "Fusão", { "FusionMachine", "Terminal" }, P.Plum, "fusion" },
	{ "Hangar", { "Hangar", "LandingPad" }, P.Teal, "rocket" },
	{ "Posto leste", { "SalePosts", "PostEast", "Counter" }, P.Mustard, "coin" },
	{ "Posto oeste", { "SalePosts", "PostWest", "Counter" }, P.Mustard, "coin" },
	{ "Cratera", { "MeteorSite", "Pad" }, P.Brick, "meteor", true },
	{ "Gongo", { "MeteorSite", "Gong" }, P.Mustard, "crown" },
	{ "Buraco", { "Pit", "Lever" }, P.Plum, "pit" },
}
local planetPoints = {
	{ "Mina", { "MiningPlatform" }, P.Orange, "pickaxe" },
	{ "Loja", { "ShopTerminal" }, P.Bone, "shop" },
	{ "Venda", { "SaleStation", "Counter" }, P.Mustard, "coin" },
	{ "OVNI pequeno", { "PetShopSmall", "Terminal" }, P.Moss, "egg" },
	{ "OVNI médio", { "PetShop", "Terminal" }, P.Moss, "egg" },
	{ "OVNI grande", { "PetShopBig", "Terminal" }, P.Moss, "egg" },
	{ "Fusão", { "FusionMachine", "Terminal" }, P.Plum, "fusion" },
	{ "Nave", { "ShipTerminal" }, P.Teal, "rocket" },
	{ "Cratera", { "MeteorSite", "Pad" }, P.Brick, "meteor", true },
	{ "Gongo", { "MeteorSite", "Gong" }, P.Mustard, "crown" },
	{ "Buraco", { "Pit", "Lever" }, P.Plum, "pit" },
}

-- Planeta atual (atributo do servidor; sem ele, pela posição do personagem).
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end
local function currentPlanet(root)
	local attribute = player:GetAttribute("CurrentPlanet")
	if type(attribute) == "string" and planetById[attribute] then return attribute end
	for _, planet in ipairs(Config.Planets) do
		local offset = Vector2.new(root.Position.X - planet.Origin[1], root.Position.Z - planet.Origin[2])
		if planet.Id ~= "TerraNova" and offset.Magnitude <= 220 then return planet.Id end
	end
	return "TerraNova"
end

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyRadar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local dial = Instance.new("Frame")
dial.Name = "Radar"
-- Abaixo da missão, da próxima compra e das faixas de evento: o canto de baixo é do chat.
dial.AnchorPoint = Vector2.new(1, 0)
dial.Position = UDim2.new(1, -14, 0, 250)
dial.Size = UDim2.fromOffset(RADIUS * 2 + 16, RADIUS * 2 + 16)
local bezel = plate(dial, P.Charcoal, 999)
bezel.Color = P.Graphite
bezel.Thickness = 4
dial.Parent = gui
local rim = Instance.new("Frame")
rim.Name = "Rim"
rim.Size = UDim2.fromScale(1, 1)
rim.BackgroundTransparency = 1
Theme.round(rim, 999)
edge(rim, P.Shadow, 1)
rim.Parent = dial
-- Marcas de escala a cada 30°, mais longas nos pontos cardeais.
for step = 0, 11 do
	local major = step % 3 == 0
	local angle = math.rad(step * 30)
	local reach = RADIUS + 3
	local mark = Instance.new("Frame")
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.new(0.5, math.sin(angle) * reach, 0.5, -math.cos(angle) * reach)
	mark.Size = UDim2.fromOffset(2, major and 7 or 4)
	mark.Rotation = step * 30
	mark.BackgroundColor3 = major and P.Chalk or P.Dust
	mark.BorderSizePixel = 0
	mark.ZIndex = 2
	mark.Parent = dial
end

-- Anéis de distância e marcador do jogador (aponta para onde a câmera olha).
for _, scale in ipairs({ 0.5, 1 }) do
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(RADIUS * 2 * scale, RADIUS * 2 * scale)
	ring.BackgroundTransparency = 1
	Theme.round(ring, 999)
	edge(ring, P.Dust, 1).Transparency = scale < 1 and 0.55 or 0.3
	ring.Parent = dial
end
local me = Instance.new("Frame")
me.AnchorPoint = Vector2.new(0.5, 0.5)
me.Position = UDim2.fromScale(0.5, 0.5)
me.Size = UDim2.fromOffset(10, 10)
me.Rotation = 45
me.BackgroundColor3 = P.Orange
me.BorderSizePixel = 0
me.ZIndex = 4
Theme.round(me, 1)
edge(me, P.Shadow, 2)
me.Parent = dial
-- "F" = frente (o mostrador gira com a câmera).
local north = text(dial, "F", 10, P.Chalk, MONO)
north.AnchorPoint = Vector2.new(0.5, 0)
north.Position = UDim2.new(0.5, 0, 0, 9)
north.Size = UDim2.fromOffset(14, 12)
north.ZIndex = 3

local dots = {}
for _, list in ipairs({ terraPoints, planetPoints }) do
	for _, point in ipairs(list) do
		local dot = Theme.badge(dial, point[4], point[3], 22)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.ZIndex = 3
		dot.Visible = false
		dots[point] = dot
	end
end

-- Legenda do ponto mais próximo, abaixo do radar.
local caption = text(gui, "", 12, P.Chalk, MONO)
caption.AnchorPoint = Vector2.new(1, 0)
caption.Position = UDim2.new(1, -14, 0, 250 + (RADIUS * 2 + 16) + 6)
caption.Size = UDim2.fromOffset(RADIUS * 2 + 16, 18)
caption.TextWrapped = false
plate(caption, P.Charcoal, 3)
caption:SetAttribute("ClickThrough", true) -- não bloqueia o golpe no mundo

local function visible()
	local size = gui.AbsoluteSize
	-- Desligado de início (Ajustes > Radar). Só em telas largas e altas e fora de menus.
	return playerGui:GetAttribute("GalaxyShowRadar") == true and size.X >= 900 and size.Y >= 640 and not playerGui:GetAttribute("GalaxyMenuOpen")
end

local elapsed = 0
RunService.RenderStepped:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 20 then return end
	elapsed = 0
	local show = visible()
	dial.Visible = show
	caption.Visible = show
	if not show then return end
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not camera or not root then return end
	local planetId = currentPlanet(root)
	local world, points, hidden
	if planetId == "TerraNova" then
		world, points, hidden = workspace:FindFirstChild("TerraNova"), terraPoints, planetPoints
	else
		local planets = workspace:FindFirstChild("Planets")
		world, points, hidden = planets and planets:FindFirstChild(planetId), planetPoints, terraPoints
	end
	for _, point in ipairs(hidden) do dots[point].Visible = false end
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then return end
	local forward = look.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local nearest, nearestDistance
	for _, point in ipairs(points) do
		local anchor = world
		for _, name in ipairs(point[2]) do
			anchor = anchor and anchor:FindFirstChild(name)
		end
		if anchor and not anchor:IsA("BasePart") then anchor = nil end
		if anchor and point[5] then
			local meteor = anchor.Parent:GetAttribute("State")
			if meteor ~= "warning" and meteor ~= "landed" then anchor = nil end
		end
		local dot = dots[point]
		dot.Visible = anchor ~= nil
		if anchor then
			local offset = (anchor.Position - root.Position) * Vector3.new(1, 0, 1)
			local distance = offset.Magnitude
			local x, y = offset:Dot(right), -offset:Dot(forward)
			local reach = math.min(distance / RANGE, 1) * RADIUS
			local scale = distance > 0.01 and reach / distance or 0
			dot.Position = UDim2.new(0.5, x * scale, 0.5, y * scale)
			-- Na borda (fora do alcance) o ícone fica menor e translúcido.
			dot.BackgroundTransparency = distance > RANGE and 0.4 or 0
			if not nearestDistance or distance < nearestDistance then
				nearest, nearestDistance = point, distance
			end
		end
	end
	if not nearest then
		caption.Text = ""
		caption.Visible = false
	else
		caption.Text = nearest[1] .. "  " .. math.floor(nearestDistance) .. " m"
		caption.TextColor3 = nearest[3]:Lerp(P.Chalk, 0.4)
	end
end)
