-- Radar da HUD: mostra a direção e a distância relativa dos pontos principais
-- do planeta atual (Terra Nova ou Workspace.Planets.<Id>), girando com a câmera.
-- Só apresentação.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local C = Theme.Color
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RADIUS = 56 -- raio útil em pixels
local RANGE = 170 -- studs até a borda do radar

-- Caminhos a partir de TerraNova; ou, nos outros planetas, a partir de Planets.<Id>.
local terraPoints = {
	{ "Mina", { "MiningAreas", "MiningPlatform" }, C.Cyan, "pickaxe" },
	{ "Loja", { "Shop", "Floor" }, C.Gold, "shop" },
	{ "Venda", { "SaleStation", "Counter" }, C.Mint, "coin" },
	{ "Pets", { "PetShop", "Terminal" }, C.Pink, "egg" },
	{ "Hangar", { "Hangar", "LandingPad" }, C.Violet, "rocket" },
}
local planetPoints = {
	{ "Mina", { "MiningPlatform" }, C.Cyan, "pickaxe" },
	{ "Loja", { "ShopTerminal" }, C.Gold, "shop" },
	{ "Venda", { "SaleStation", "Counter" }, C.Mint, "coin" },
	{ "Nave", { "ShipTerminal" }, C.Violet, "rocket" },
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
dial.AnchorPoint = Vector2.new(1, 1)
dial.Position = UDim2.new(1, -14, 1, -42)
dial.Size = UDim2.fromOffset(RADIUS * 2 + 16, RADIUS * 2 + 16)
Theme.panel(dial, C.Cyan, 999)
dial.BackgroundTransparency = 0.15
dial.Parent = gui

-- Anéis de distância e marcador do jogador (aponta para onde a câmera olha).
for _, scale in ipairs({ 0.5, 1 }) do
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(RADIUS * 2 * scale, RADIUS * 2 * scale)
	ring.BackgroundTransparency = 1
	Theme.round(ring, 999)
	Theme.stroke(ring, C.White, 1, 0.85)
	ring.Parent = dial
end
local me = Instance.new("Frame")
me.AnchorPoint = Vector2.new(0.5, 0.5)
me.Position = UDim2.fromScale(0.5, 0.5)
me.Size = UDim2.fromOffset(10, 10)
me.Rotation = 45
me.BackgroundColor3 = C.White
me.BorderSizePixel = 0
me.ZIndex = 4
Theme.round(me, 2)
Theme.stroke(me, C.Ink, 2)
me.Parent = dial
local north = Theme.title(dial, "▲", 10, C.White)
north.AnchorPoint = Vector2.new(0.5, 0)
north.Position = UDim2.new(0.5, 0, 0, 2)
north.Size = UDim2.fromOffset(14, 12)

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
local caption = Theme.title(gui, "", 12, C.White)
caption.AnchorPoint = Vector2.new(1, 1)
caption.Position = UDim2.new(1, -14, 1, -42 - (RADIUS * 2 + 16) - 2)
caption.Size = UDim2.fromOffset(RADIUS * 2 + 16, 16)

local function visible()
	local size = gui.AbsoluteSize
	-- Só em telas largas e altas (não disputa espaço em celulares) e fora de menus.
	return size.X >= 900 and size.Y >= 640 and not playerGui:GetAttribute("GalaxyMenuOpen")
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
	else
		caption.Text = nearest[1] .. " · " .. math.floor(nearestDistance) .. " m"
		caption.TextColor3 = nearest[3]:Lerp(C.White, 0.3)
	end
end)
