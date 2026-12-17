-- Barreiras das áreas de mineração (Config.Zones).
--  • Cria paredes de campo de força ao redor de cada área bloqueável, com placas
--    que mostram nome e requisitos. Para quem já liberou a área, o cliente torna as
--    paredes atravessáveis só localmente (Zones.client.luau).
--  • O servidor não confia nisso: recusa minérios de áreas bloqueadas
--    (Mining.server.luau) e devolve à entrada quem estiver dentro sem permissão.
--  • Um terminal na entrada abre o menu Áreas, onde o desbloqueio é confirmado.
--  • Planetas (NoWalls = true): sem paredes nem terminal; a ilha inteira (Center/Size)
--    é verificada e quem estiver lá sem licença volta para Terra Nova (Exit).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))

local WALL_HEIGHT = 18
local WALL_THICKNESS = 1.2
local CHECK_INTERVAL = 0.5
local MAX_HEIGHT = 60 -- áreas de Terra Nova: só conta abaixo desta altura (a ilha fica em y≈0)
-- Planetas: ilhas também em y≈0, mas cercadas de vazio; qualquer altura nesta faixa conta
-- como dentro (inclui quem tenta sobrevoar ou cair ao lado da ilha).
local PLANET_MIN_HEIGHT = -500
local PLANET_MAX_HEIGHT = 1000

local world = workspace:WaitForChild("TerraNova")
local folder = Instance.new("Folder")
folder.Name = "ZoneBarriers"

local function format(value)
	local text = tostring(math.floor(value))
	while true do
		local replaced, count = text:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
		text = replaced
		if count == 0 then break end
	end
	return text
end

local function sign(parent, face, zone)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 20
	surface.LightInfluence = 0
	surface.Name = "ZoneSign"
	surface.Parent = parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.45)
	label.Position = UDim2.fromScale(0, 0.18)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = "🔒 " .. string.upper(zone.Name) .. "\nNível " .. zone.Level .. " · " .. format(zone.Price) .. " Créditos"
	label.Parent = surface
end

local zones = {}
for _, zone in ipairs(Config.Zones) do
	if not zone.Center then continue end
	local cx, cz = zone.Center[1], zone.Center[2]
	local sx, sz = zone.Size[1], zone.Size[2]
	local exitX, exitZ = zone.Exit[1], zone.Exit[2]
	local entry = {
		zone = zone,
		minX = cx - sx / 2, maxX = cx + sx / 2,
		minZ = cz - sz / 2, maxZ = cz + sz / 2,
		minY = zone.Planet and PLANET_MIN_HEIGHT or -math.huge,
		maxY = zone.Planet and PLANET_MAX_HEIGHT or MAX_HEIGHT,
		exit = Vector3.new(exitX, 4, exitZ),
	}
	table.insert(zones, entry)
	if zone.NoWalls then continue end
	local color = Color3.fromHex(zone.Color)
	local model = Instance.new("Model")
	model.Name = zone.Id
	-- Quatro paredes: norte, sul, leste e oeste da plataforma.
	local walls = {
		{ Vector3.new(cx, WALL_HEIGHT / 2, cz - sz / 2), Vector3.new(sx + WALL_THICKNESS, WALL_HEIGHT, WALL_THICKNESS) },
		{ Vector3.new(cx, WALL_HEIGHT / 2, cz + sz / 2), Vector3.new(sx + WALL_THICKNESS, WALL_HEIGHT, WALL_THICKNESS) },
		{ Vector3.new(cx - sx / 2, WALL_HEIGHT / 2, cz), Vector3.new(WALL_THICKNESS, WALL_HEIGHT, sz) },
		{ Vector3.new(cx + sx / 2, WALL_HEIGHT / 2, cz), Vector3.new(WALL_THICKNESS, WALL_HEIGHT, sz) },
	}
	for index, spec in ipairs(walls) do
		local wall = Instance.new("Part")
		wall.Name = "Barrier" .. index
		wall.Anchored = true
		wall.CanCollide = true
		wall.CanQuery = false -- não bloqueia o raio de mineração de quem já liberou a área
		wall.CanTouch = false
		wall.CastShadow = false
		wall.Material = Enum.Material.ForceField
		wall.Color = color
		wall.Transparency = 0.35
		wall.Position = spec[1]
		wall.Size = spec[2]
		wall:SetAttribute("ZoneId", zone.Id)
		local long = spec[2].X > spec[2].Z
		sign(wall, long and Enum.NormalId.Front or Enum.NormalId.Right, zone)
		sign(wall, long and Enum.NormalId.Back or Enum.NormalId.Left, zone)
		wall.Parent = model
	end
	-- Terminal de acesso na entrada (lado da ponte, voltado para o centro do mapa).
	local terminal = Instance.new("Part")
	terminal.Name = "AccessTerminal"
	terminal.Anchored = true
	terminal.CanCollide = true
	terminal.Material = Enum.Material.Neon
	terminal.Color = color
	terminal.Size = Vector3.new(2.4, 3.4, 2.4)
	terminal.Position = Vector3.new(exitX, 2.4, exitZ + 6)
	terminal:SetAttribute("ZoneId", zone.Id)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenZones"
	prompt.ActionText = "Ver requisitos"
	prompt.ObjectText = zone.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = terminal
	terminal.Parent = model
	model.Parent = folder
end
folder.Parent = world

-- Verificação de posição: quem estiver dentro de uma área bloqueada volta à entrada.
local function inside(entry, position)
	return position.X > entry.minX and position.X < entry.maxX
		and position.Z > entry.minZ and position.Z < entry.maxZ
		and position.Y > entry.minY and position.Y < entry.maxY
end

task.spawn(function()
	while true do
		task.wait(CHECK_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			local inventory = Inventory.GetInventory(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not inventory or not root then continue end
			for _, entry in ipairs(zones) do
				if inside(entry, root.Position) and not inventory:IsZoneUnlocked(entry.zone.Id) then
					character:PivotTo(CFrame.new(entry.exit))
					if entry.zone.Planet then
						-- Devolvido a Terra Nova (Exit fica na praça central).
						player:SetAttribute("CurrentPlanet", "TerraNova")
						Inventory.Publish(player, entry.zone.Name .. " exige licença. Libere o planeta no Hangar.", "warning")
					else
						Inventory.Publish(player, entry.zone.Name .. " está bloqueada. Veja os requisitos no menu Áreas.", "warning")
					end
					break
				end
			end
		end
	end
end)
