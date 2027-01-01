-- Cenas do vídeo de divulgação, em pé (1080×1920), com os modelos reais do jogo.
-- Cada bicho leva um número no Reflectance (0,0011 × número), que não muda o desenho: é por ele
-- que arte/pagina/video.cjs sabe quais peças mover.
-- Uso: python3 tools/simulador/simular.py arte/pagina/cenas_video.luau <pasta>
Sim.viewport = Vector2.new(1080, 1920)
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
local Gear = require(scripts:FindFirstChild("GearModels", true))
local Art = require(scripts:FindFirstChild("ArtStyle", true))
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
local pets = {}
for _, pet in ipairs(Config.Pets) do pets[pet.Id] = pet end
local placed, mark = {}, 0
local function pose(id, level, at, toward, height)
	mark += 1
	local model, k = PetModels.build(pets[id], level)
	local probe = GuardianModels.enlarge(model, k, 1)
	local scale = height / probe.height
	model:Destroy()
	model, k = PetModels.build(pets[id], level)
	local giant = GuardianModels.enlarge(model, k, scale)
	local flat = Vector3.new(toward.X, at.Y, toward.Z)
	local ground = CFrame.lookAt(at, flat)
	for _, item in ipairs(giant.items) do item.part.CFrame = ground * item.rest item.part.CastShadow = true item.part.Reflectance = mark * 0.0011 end
	model.Parent = workspace
	table.insert(placed, model)
end
local function shot(name)
	for _, g in ipairs(gui:GetChildren()) do if g:IsA("LayerCollector") then g.Enabled = false end end
	local stats = workspace:FindFirstChild("GalaxyPets") if stats then stats:ClearAllChildren() end
	Sim.shot(name)
	for _, m in ipairs(placed) do m:Destroy() end
	table.clear(placed)
	mark = 0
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
local ONLY = nil -- lista de nomes para gerar só algumas cenas
local function wanted(name) return not ONLY or table.find(ONLY, name) ~= nil end
for _, entry in ipairs({
	-- { nome, mundo, pet, OVNI, altura }
	{ "mundo_TerraNova", "TerraNova", "Lumini" }, { "mundo_Vulkar", "Vulkar", "Fenix" }, { "mundo_Cryon", "Cryon", "Yetin" },
	{ "mundo_Lanchonia", "Lanchonia", "Hipoburger" }, { "mundo_Pixelonia", "Pixelonia", "Miaupixel" }, { "mundo_Brainrot", "Brainrot", "SixSeven" },
	{ "secreto_1", "Lanchonia", "ReiCoxinha", "PetShopBig" }, { "secreto_2", "Banhonia", "Chuveirante", "PetShopBig" },
	{ "secreto_3", "Recreio", "ProvaSurpresa", "PetShopBig" }, { "secreto_4", "Pixelonia", "ChefaoFinal", "PetShopBig" },
	{ "secreto_5", "Pijamia", "MonstroCama", "PetShopBig" }, { "secreto_6", "Festolandia", "Bolossal", "PetShopBig" },
	{ "secreto_7", "Brainrot", "SixSeven", "PetShopBig" },
	{ "planeta_0", "TerraNova", "Rokko" }, { "planeta_1", "Banhonia", "Patonildo" }, { "planeta_2", "Recreio", "Lapirafa" },
	{ "planeta_3", "Pijamia", "Contovelha" }, { "planeta_4", "Festolandia", "Bexigau" }, { "planeta_5", "Nebulon", "Astralis" },
	{ "planeta_6", "Brainrot", "Vacalini" },
}) do
	if not wanted(entry[1]) then continue end
	local model, arrival = go(entry[2])
	local ship = model:FindFirstChild(entry[4] or "PetShop")
	local center = ship:GetPivot().Position
	for _, name in ipairs({ "SignBoard", "SignPost", "Sign" }) do local sign = ship:FindFirstChild(name) if sign then sign:Destroy() end end
	for _, item in ipairs(ship:GetDescendants()) do if item:IsA("SurfaceGui") and item.Parent and not item.Parent.Name:find("^Logo") then local p = item.Parent item.Parent:Destroy() end end
	local out = (arrival - center) * Vector3.new(1, 0, 1)
	out = out.Unit
	local spot = floorAt(center + out * 15)
	local eye = Vector3.new(center.X + out.X * 27.5, spot.Y + 3.4, center.Z + out.Z * 27.5)
	player.Character:PivotTo(CFrame.new(arrival + Vector3.new(0, 300, 0)))
	pose(entry[3], 0, spot, eye, entry[5] or 5.6)
	if entry[1] == "mundo_TerraNova" then -- a picareta ao lado, para bater no chão no ritmo
		mark += 1
		local tool = Gear.assemble((Gear.tool(Art.tool("Tool02"))))
		local toward = CFrame.lookAt(spot, Vector3.new(eye.X, spot.Y, eye.Z))
		for _, part in ipairs(tool:GetChildren()) do
			local rest = part.CFrame
			part.Size *= 1.5
			part.CFrame = toward * CFrame.new(3.4, 1.6, -0.6) * (rest.Rotation + rest.Position * 1.5)
			part.Reflectance = mark * 0.0011
		end
		tool.Parent = workspace
		table.insert(placed, tool)
	end
	camera.FieldOfView = 58
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(spot.X, spot.Y + 5.2, spot.Z))
	shot(entry[1])
end
-- Fusão: cinco gatos iguais em volta da máquina e o de Ouro na frente.
if wanted("fusao") then
	local model, arrival = go("Recreio")
	local center = model.FusionMachine:GetPivot().Position
	local out = ((arrival - center) * Vector3.new(1, 0, 1)).Unit
	local eye = floorAt(center + out * 27) + Vector3.new(0, 4.2, 0)
	for _, item in ipairs(model.FusionMachine:GetDescendants()) do if item.Name:find("Sign") or item.Name:find("Post") then item:Destroy() end end
	player.Character:PivotTo(CFrame.new(arrival + Vector3.new(0, 300, 0)))
	local floor = floorAt(center + out * 8)
	for index = 1, 5 do
		local turn = (index - 1) / 5 * math.pi * 2
		pose("Lumini", 0, Vector3.new(center.X, floor.Y, center.Z) + Vector3.new(math.sin(turn), 0, math.cos(turn)) * 6.2, eye, 3.2)
	end
	pose("Lumini", 1, floorAt(center + out * 12), eye, 5.2)
	camera.FieldOfView = 58
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(center.X, eye.Y + 1.4, center.Z))
	print("MAQUINA", center)
	shot("fusao")
end
-- Os sete secretos juntos, em três fileiras.
if wanted("fila") then
	local model, arrival = go("Festolandia")
	local ship = model:FindFirstChild("PetShop")
	local center = ship:GetPivot().Position
	local out = ((arrival - center) * Vector3.new(1, 0, 1)).Unit
	local right = Vector3.new(-out.Z, 0, out.X)
	for _, item in ipairs(ship:GetDescendants()) do if item:IsA("SurfaceGui") and item.Parent and item.Parent ~= ship then item.Parent:Destroy() end end
	local ground = floorAt(center + out * 18)
	local eye = Vector3.new(center.X + out.X * 39, ground.Y + 12.5, center.Z + out.Z * 39)
	player.Character:PivotTo(CFrame.new(arrival + Vector3.new(0, 300, 0)))
	-- { pet, distância do OVNI, lado, altura }
	for _, spot in ipairs({ { "ReiCoxinha", 24, -2.3, 3.5 }, { "Chuveirante", 24, 2.3, 3.5 }, { "ProvaSurpresa", 18, -4.5, 4.1 }, { "ChefaoFinal", 18, 0, 4.1 },
		{ "MonstroCama", 18, 4.5, 4.1 }, { "Bolossal", 11.5, -3.3, 4.8 }, { "SixSeven", 11.5, 3.3, 4.8 } }) do
		pose(spot[1], 0, floorAt(center + out * spot[2] - right * spot[3]), eye, spot[4])
	end
	camera.FieldOfView = 58
	camera.CFrame = CFrame.lookAt(eye, Vector3.new(ground.X, ground.Y + 4.6, ground.Z))
	shot("fila")
end
