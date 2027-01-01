-- Cenas da página do jogo: cinco mundos, a fusão e o mascote do ícone, com os modelos reais.
-- Uso: python3 tools/simulador/simular.py arte/pagina/cenas.luau <pasta>; depois node arte/pagina/montar.cjs <pasta> <Oswald-700.woff2>
Sim.viewport = Vector2.new(620, 1080)
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Config = require(game:GetService("ReplicatedStorage").Shared.MiningConfig)
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
for _, zone in ipairs(Config.Zones) do inventory.zones[zone.Id] = true end
Inventory.Publish(player)
local scripts = player.PlayerScripts
local PetModels = require(scripts:FindFirstChild("PetModels", true))
local GuardianModels = require(scripts:FindFirstChild("GuardianModels", true))
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
local pets = {}
for _, pet in ipairs(Config.Pets) do pets[pet.Id] = pet end
local placed = {}
local function pose(id, level, at, toward, height)
	local model, k = PetModels.build(pets[id], level)
	local probe = GuardianModels.enlarge(model, k, 1)
	local scale = height / probe.height
	model:Destroy()
	model, k = PetModels.build(pets[id], level)
	local giant = GuardianModels.enlarge(model, k, scale)
	local flat = Vector3.new(toward.X, at.Y, toward.Z)
	local ground = CFrame.lookAt(at, flat)
	for _, item in ipairs(giant.items) do item.part.CFrame = ground * item.rest item.part.CastShadow = true end
	model.Parent = workspace
	table.insert(placed, model)
end
local function shot(name)
	for _, g in ipairs(gui:GetChildren()) do if g:IsA("LayerCollector") then g.Enabled = false end end
	local stats = workspace:FindFirstChild("GalaxyPets") if stats then stats:ClearAllChildren() end
	Sim.shot(name)
	for _, m in ipairs(placed) do m:Destroy() end
	table.clear(placed)
end
local function floorAt(p)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(p + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), params)
	return hit and hit.Position or p
end
local function go(id)
	player:SetAttribute("CurrentPlanet", id)
	local model = id == "TerraNova" and workspace.TerraNova or workspace.Planets[id]
	local base = id == "TerraNova" and workspace.SpawnLocation or model.ArrivalPad
	player.Character:PivotTo(CFrame.new(base.Position + Vector3.new(0, 3.5, 0)))
	Sim.run(2.2)
	return model, base.Position
end
for _, entry in ipairs({ { "Vulkar", "Fenix" }, { "Cryon", "Yetin" }, { "Lanchonia", "Hipoburger" }, { "Pixelonia", "Miaupixel" }, { "Brainrot", "SixSeven" } }) do
	local model, arrival = go(entry[1])
	local ship = model:FindFirstChild("PetShop")
	local center = ship:GetPivot().Position
	for _, name in ipairs({ "SignBoard", "SignPost", "Sign" }) do local sign = ship:FindFirstChild(name) if sign then sign:Destroy() end end
	for _, item in ipairs(ship:GetDescendants()) do if item:IsA("SurfaceGui") and item.Parent and not item.Parent.Name:find("^Logo") then local p = item.Parent item.Parent:Destroy() end end
	local out = (arrival - center) * Vector3.new(1, 0, 1)
	out = out.Unit
	local spot = floorAt(center + out * 15)
	local eye = Vector3.new(center.X + out.X * 27.5, spot.Y + 3.4, center.Z + out.Z * 27.5)
	player.Character:PivotTo(CFrame.new(arrival + Vector3.new(0, 300, 0)))
	pose(entry[2], 0, spot, eye, 5.6)
	camera.FieldOfView = 58
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(spot.X, spot.Y + 5.2, spot.Z))
	shot("mundo_" .. entry[1])
end
-- Fusão: o mesmo pet nos quatro níveis, com a máquina no meio.
Sim.viewport = Vector2.new(1920, 1080)
do
	local model, arrival = go("Recreio")
	local center = model.FusionMachine:GetPivot().Position
	local out = ((arrival - center) * Vector3.new(1, 0, 1)).Unit
	local right = Vector3.new(-out.Z, 0, out.X)
	local eye = floorAt(center + out * 22) + Vector3.new(0, 3.4, 0)
	local sign = model.FusionMachine:FindFirstChild("SignBoard", true)
	if sign then sign:Destroy() end
	for _, item in ipairs(model.FusionMachine:GetDescendants()) do if item.Name:find("Post") then item:Destroy() end end
	player.Character:PivotTo(CFrame.new(arrival + Vector3.new(0, 300, 0)))
	for index, side in ipairs({ -6.9, -3.1, 3.1, 6.9 }) do
		local level = index - 1
		pose("Lumini", level, floorAt(center + out * (10.5 - math.abs(side) * 0.1) - right * side), eye, 3 + level * 0.45)
	end
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(center.X, eye.Y + 2.5, center.Z))
	shot("fusao")
end
-- Mascote com a picareta, solto no ar: vira recorte no ícone.
local Gear = require(scripts:FindFirstChild("GearModels", true))
local Art = require(scripts:FindFirstChild("ArtStyle", true))
Sim.viewport = Vector2.new(1024, 1024)
local high = Vector3.new(0, 3000, 0)
pose("Lumini", 0, high, high + Vector3.new(2.6, 0, -10), 6)
local tool = Gear.assemble((Gear.tool(Art.tool("Tool02"))))
local grip, middle, scale = CFrame.new(high + Vector3.new(-2.6, 3.3, -1.5)) * CFrame.Angles(0, 0, math.rad(24)), Vector3.new(0, 0.76, -0.25), 1.6
for _, part in ipairs(tool:GetChildren()) do
	local rest = part.CFrame - middle
	part.Size *= scale
	part.CFrame = grip * (rest.Rotation + rest.Position * scale)
end
tool.Parent = workspace
camera.FieldOfView = 32
camera.CFrame = CFrame.lookAt(high + Vector3.new(0.6, 4.2, -18), high + Vector3.new(-0.9, 3.3, 0))
shot("icone")
