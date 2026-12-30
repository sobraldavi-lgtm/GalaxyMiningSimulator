-- Polimento visual das amostras (Sample0..2) dos depósitos: material e cor,
-- coerentes com os kits de OreArt.client. Não altera regras de jogo.
-- A cor vem de MiningConfig para combinar com os ícones da HUD.
-- Direção de arte 8.0: as amostras são pedaços de minério de verdade (metal,
-- vidro, gelo, basalto), sem Neon, sem partículas e sem luz — este script roda
-- no servidor e não enxerga o modo de gráficos reduzidos do cliente. O pouco
-- brilho que existe (veios, pontas de cristal, emissor e luz dos minérios mais
-- valiosos) fica em OreArt.client, que respeita GalaxyLowGraphics.
-- Terra Nova: Workspace.TerraNova.OreDeposits.<OreId>; planetas:
-- Workspace.Planets.<Planet>.OreDeposits.<OreId>. Nada aqui trava: cada pasta é
-- esperada com tempo limite numa tarefa própria e também pega por DescendantAdded.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

local WAIT_TIMEOUT = 60

-- material/transparency/reflectance da amostra; tint = mistura de cor (cor, fração)
-- para tirar a saturação de "neon" das cores da HUD sem perder a leitura.
local looks = {
	-- Terra Nova
	Iron = { material = Enum.Material.Metal, reflectance = 0.05, tint = { "#6E7276", 0.55 } },
	Copper = { material = Enum.Material.Metal, reflectance = 0.15, tint = { "#8A4F2C", 0.25 } },
	Crystal = { material = Enum.Material.Glass, transparency = 0.15, reflectance = 0.2, tint = { "#2C3E52", 0.15 } },
	Silver = { material = Enum.Material.Metal, reflectance = 0.4, tint = { "#8E9296", 0.2 } },
	Gold = { material = Enum.Material.Metal, reflectance = 0.3, tint = { "#8A6A1E", 0.2 } },
	Emerald = { material = Enum.Material.Glass, transparency = 0.15, reflectance = 0.2, tint = { "#1E3A2A", 0.2 } },
	Ruby = { material = Enum.Material.Glass, transparency = 0.15, reflectance = 0.2, tint = { "#3A1418", 0.15 } },
	Obsidian = { material = Enum.Material.Glass, reflectance = 0.25, tint = { "#16121B", 0.7 } },
	Diamond = { material = Enum.Material.Glass, transparency = 0.2, reflectance = 0.45, tint = { "#FFFFFF", 0.25 } },
	-- Vulkar: basalto com brasa, crosta de lava, cristal âmbar.
	Emberite = { material = Enum.Material.Basalt, tint = { "#2A1F1B", 0.45 } },
	Magmite = { material = Enum.Material.CrackedLava, tint = { "#3A1E14", 0.2 } },
	Pyronium = { material = Enum.Material.Glass, transparency = 0.1, reflectance = 0.2, tint = { "#C8741E", 0.3 } },
	-- Cryon: gelo translúcido, geleira, cristal claro.
	Frostite = { material = Enum.Material.Ice, transparency = 0.2, reflectance = 0.15 },
	Cryolite = { material = Enum.Material.Glacier, reflectance = 0.15 },
	Aurorium = { material = Enum.Material.Glass, transparency = 0.2, reflectance = 0.25, tint = { "#E4ECF0", 0.3 } },
	-- Nebulon: prisma de vidro, vazio escuro, cristal dourado-claro.
	Prismite = { material = Enum.Material.Glass, transparency = 0.15, reflectance = 0.35, tint = { "#9A86C8", 0.2 } },
	Voidstone = { material = Enum.Material.Slate, tint = { "#17131F", 0.5 } },
	Asterite = { material = Enum.Material.Glass, transparency = 0.1, reflectance = 0.35, tint = { "#D8B65A", 0.35 } },
	-- Lanchônia, Banhônia e Recreio: plástico de brinquedo.
	Queijita = { material = Enum.Material.SmoothPlastic }, Ketchupita = { material = Enum.Material.SmoothPlastic, reflectance = 0.08 },
	Baconio = { material = Enum.Material.SmoothPlastic }, Sabonita = { material = Enum.Material.SmoothPlastic, reflectance = 0.08 },
	Espumita = { material = Enum.Material.SmoothPlastic }, Patolita = { material = Enum.Material.SmoothPlastic, reflectance = 0.12 },
	Borrachita = { material = Enum.Material.SmoothPlastic }, Gizita = { material = Enum.Material.Plaster }, Notadez = { material = Enum.Material.SmoothPlastic },
	-- Pixelônia: moeda, cubo aceso e coração; Pijâmia: pano; Festolândia: papel, borracha e chocolate.
	Moedita = { material = Enum.Material.Metal, reflectance = 0.15 }, Pixelita = { material = Enum.Material.SmoothPlastic, reflectance = 0.1 },
	Vidaextrita = { material = Enum.Material.SmoothPlastic, reflectance = 0.1 },
	Travesseirita = { material = Enum.Material.Fabric }, Cobertita = { material = Enum.Material.Fabric }, Sonhonita = { material = Enum.Material.SmoothPlastic, reflectance = 0.08 },
	Confetita = { material = Enum.Material.SmoothPlastic }, Balonita = { material = Enum.Material.SmoothPlastic, reflectance = 0.2 },
	Brigadeirita = { material = Enum.Material.Slate },
	-- Brainrot: casca de banana, vidro violeta e plástico chiclete.
	Bananite = { material = Enum.Material.SmoothPlastic },
	Auralite = { material = Enum.Material.Glass, transparency = 0.1, reflectance = 0.3 },
	SixSevenium = { material = Enum.Material.SmoothPlastic, reflectance = 0.05 },
}

-- Restos da versão anterior (partículas e luzes nas amostras) são removidos.
local function strip(part)
	for _, child in ipairs(part:GetChildren()) do
		if (child:IsA("ParticleEmitter") and child.Name == "OreSparkle") or child:IsA("PointLight") then
			child:Destroy()
		end
	end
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
	strip(part)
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
