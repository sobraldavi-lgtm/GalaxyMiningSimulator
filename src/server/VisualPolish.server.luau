-- Polimento visual das amostras (Sample0..2) dos depósitos: material, brilho, luz e
-- partículas, coerentes com os kits de OreArt.client. Não altera regras de jogo.
-- A cor vem de MiningConfig para combinar com os ícones da HUD.
-- Terra Nova: Workspace.TerraNova.OreDeposits.<OreId>; planetas:
-- Workspace.Planets.<Planet>.OreDeposits.<OreId>. Nada aqui trava: cada pasta é
-- esperada com tempo limite numa tarefa própria e também pega por DescendantAdded.
-- Desempenho (celular): no máximo 1 PointLight por grupo de minério (na Sample1),
-- Range pequeno, sem sombras; metais e gelo ficam sem luz.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

local WHITE = Color3.new(1, 1, 1)
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local WAIT_TIMEOUT = 60

-- material/transparency/reflectance da amostra; tint = mistura de cor (cor, fração);
-- light = brilho da luz única do grupo (nil = sem luz); rate = faíscas por segundo;
-- rise = partículas sobem (brasas); dark = partículas escuras (vazio).
local looks = {
	-- Terra Nova
	Iron = { material = Enum.Material.Metal, reflectance = 0.1, tint = { "#5C6878", 0.4 }, rate = 1 },
	Copper = { material = Enum.Material.Metal, reflectance = 0.25, rate = 2 },
	Crystal = { material = Enum.Material.Neon, transparency = 0.15, light = 1.2, rate = 4 },
	Silver = { material = Enum.Material.Metal, reflectance = 0.5, tint = { "#FFFFFF", 0.2 }, rate = 3 },
	Gold = { material = Enum.Material.Metal, reflectance = 0.4, rate = 5 },
	Emerald = { material = Enum.Material.Neon, transparency = 0.15, light = 1.4, rate = 4 },
	Ruby = { material = Enum.Material.Neon, transparency = 0.15, light = 1.6, rate = 6 },
	Obsidian = { material = Enum.Material.Neon, transparency = 0.15, light = 1.4, rate = 4 },
	Diamond = { material = Enum.Material.Neon, transparency = 0.15, light = 1.8, rate = 7 },
	-- Vulkar: basalto com brasas, lava rachada, chama dourada.
	Emberite = { material = Enum.Material.Basalt, tint = { "#2A1F1B", 0.45 }, light = 1.2, rate = 4, rise = true },
	Magmite = { material = Enum.Material.CrackedLava, light = 1.6, rate = 5, rise = true },
	Pyronium = { material = Enum.Material.Neon, light = 2, rate = 8, rise = true },
	-- Cryon: gelo translúcido, geleira, aurora neon.
	Frostite = { material = Enum.Material.Ice, transparency = 0.2, reflectance = 0.2, rate = 3 },
	Cryolite = { material = Enum.Material.Glacier, reflectance = 0.2, rate = 4 },
	Aurorium = { material = Enum.Material.Neon, transparency = 0.2, light = 1.8, rate = 8 },
	-- Nebulon: prisma de vidro, vazio escuro, estrela.
	Prismite = { material = Enum.Material.Glass, transparency = 0.1, reflectance = 0.4, light = 1.4, rate = 8 },
	Voidstone = { material = Enum.Material.Slate, tint = { "#120C24", 0.45 }, light = 1.6, rate = 5, dark = true },
	Asterite = { material = Enum.Material.Neon, light = 2.4, rate = 10 },
}

local function emitter(part, look, color)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "OreSparkle"
	sparkle.Texture = SPARKLES
	sparkle.Color = ColorSequence.new(look.dark and color or color:Lerp(WHITE, 0.3))
	sparkle.LightEmission = look.dark and 0.3 or 1
	sparkle.Rate = look.rate or 2
	sparkle.Lifetime = NumberRange.new(1, 2)
	sparkle.Speed = NumberRange.new(0.3, 1)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	if look.rise then
		-- Brasas: sobem devagar.
		sparkle.Acceleration = Vector3.new(0, 2.5, 0)
	elseif look.dark then
		-- Vazio: partículas caem para o centro (giram e somem).
		sparkle.Speed = NumberRange.new(0.1, 0.4)
		sparkle.RotSpeed = NumberRange.new(-90, 90)
	end
	sparkle.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkle.Parent = part
end

local function polish(part, oreType)
	if part:GetAttribute("GalaxyPolished") then return end
	local ore = Config.Ores[oreType]
	local look = looks[oreType]
	if not ore or not look then return end
	part:SetAttribute("GalaxyPolished", true)
	local color = Color3.fromHex(ore.Color or "#FFFFFF")
	if look.tint then
		color = color:Lerp(Color3.fromHex(look.tint[1]), look.tint[2])
	end
	part.Color = color
	part.Material = look.material
	part.Transparency = look.transparency or 0
	part.Reflectance = look.reflectance or 0
	emitter(part, look, Color3.fromHex(ore.Color or "#FFFFFF"))
	-- Uma luz por grupo (só na amostra do meio).
	if look.light and part.Name == "Sample1" then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(ore.Color or "#FFFFFF")
		light.Brightness = look.light
		light.Range = 10
		light.Shadows = false
		light.Parent = part
	end
end

local function consider(object)
	if not object:IsA("BasePart") or not object.Name:match("^Sample%d+$") then return end
	local group = object.Parent
	if not group or not group.Parent or group.Parent.Name ~= "OreDeposits" then return end
	polish(object, object:GetAttribute("OreType") or group.Name)
end

local function watchDeposits(deposits)
	deposits.DescendantAdded:Connect(consider)
	for _, object in ipairs(deposits:GetDescendants()) do consider(object) end
end

-- Terra Nova.
task.spawn(function()
	local world = workspace:WaitForChild("TerraNova", WAIT_TIMEOUT)
	local deposits = world and world:WaitForChild("OreDeposits", WAIT_TIMEOUT)
	if deposits then
		watchDeposits(deposits)
	else
		warn("[VisualPolish] TerraNova.OreDeposits não encontrado")
	end
end)

-- Planetas (podem ser montados depois ou nem existir).
task.spawn(function()
	local planets = workspace:WaitForChild("Planets", WAIT_TIMEOUT)
	if not planets then return end
	local function watchPlanet(planet)
		task.spawn(function()
			local deposits = planet:WaitForChild("OreDeposits", WAIT_TIMEOUT)
			if deposits then watchDeposits(deposits) end
		end)
	end
	planets.ChildAdded:Connect(watchPlanet)
	for _, planet in ipairs(planets:GetChildren()) do watchPlanet(planet) end
end)
