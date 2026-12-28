-- Retratos 3D da interface: o próprio modelo do pet, da ferramenta, da mochila
-- ou do ovo dentro de um ViewportFrame (só apresentação).
--   Portrait.show(pai, "Pet" | "Tool" | "Backpack" | "Egg", id, opções) -> Frame, controle
-- opções: Size (px), Color (fundo), Bare (sem moldura).
-- controle:Silhouette(true) mostra só o contorno escuro (item ainda não obtido).
-- Montar dezenas de modelos de uma vez travaria a tela: cada retrato entra numa
-- fila e só é montado quando está visível, poucos por quadro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local PetModels = require(script.Parent:WaitForChild("PetModels"))
local GearModels = require(script.Parent:WaitForChild("GearModels"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))

local Portrait = {}
local PER_FRAME = 2 -- modelos montados por quadro
local FOV = 24
local v, cf, rad = Vector3.new, CFrame.new, math.rad

-- ---------- Ovo ----------
local EGG_STYLE = {
	StarEgg = "pintas", CometEgg = "faixas", NovaEgg = "pintas", MagmaEgg = "faixas", FrostEgg = "faixas", PrismEgg = "pintas",
	LancheEgg = "lanche", BanhoEgg = "espuma", RecreioEgg = "caderno", BrainrotEgg = "pintas",
}
local function eggModel(egg)
	local model = Instance.new("Model")
	local color = Color3.fromHex(egg.Color)
	local light, deep = color:Lerp(Color3.new(1, 1, 1), 0.65), color:Lerp(Color3.new(0, 0, 0), 0.3)
	local function oval(size, frame, tone)
		local part = Instance.new("Part")
		part.Anchored = true
		part.Size = size
		part.CFrame = frame
		part.Color = tone
		part.Material = Enum.Material.SmoothPlastic
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		part.Parent = model
	end
	-- Duas elipses: base larga e topo mais fino.
	oval(v(2, 2.05, 2), cf(0, -0.15, 0), color)
	oval(v(1.78, 2.6, 1.78), cf(0, 0.14, 0), color)
	if EGG_STYLE[egg.Id] == "faixas" then
		oval(v(2.04, 0.5, 2.04), cf(0, -0.22, 0), light)
		oval(v(1.86, 0.3, 1.86), cf(0, 0.42, 0), deep)
	elseif EGG_STYLE[egg.Id] == "lanche" then
		-- Ovo-hambúrguer: alface, queijo, carne e gergelim.
		oval(v(2.3, 0.4, 2.3), cf(0, -0.02, 0), Color3.fromHex("#7CC247"))
		oval(v(2.12, 0.5, 2.12), cf(0, -0.28, 0), Color3.fromHex("#6B3A22"))
		oval(v(2.2, 0.26, 2.2), cf(0, -0.52, 0), Color3.fromHex("#E2453C"))
		for _, spot in ipairs({ { 0, 44 }, { 34, 30 }, { -34, 32 }, { 12, 20 }, { -14, 62 }, { 62, 46 }, { -66, 50 } }) do
			local direction = (CFrame.Angles(0, rad(spot[1]), 0) * CFrame.Angles(rad(spot[2]), 0, 0)).LookVector
			local at = v(direction.X * 0.88, direction.Y * 1.3 + 0.14, direction.Z * 0.88)
			oval(v(0.16, 0.26, 0.1), CFrame.lookAt(at, at + direction), Color3.fromHex("#FFF1D0"))
		end
	elseif EGG_STYLE[egg.Id] == "espuma" then
		-- Touca de espuma no topo e um laguinho embaixo.
		for index = 0, 6 do
			local turn = rad(index * 51)
			oval(v(0.86, 0.8, 0.86), cf(math.sin(turn) * 0.56, 0.86 + index % 2 * 0.12, math.cos(turn) * 0.56), Color3.fromHex("#FAFEFF"))
		end
		oval(v(1.1, 0.96, 1.1), cf(0, 1.24, 0), Color3.fromHex("#FAFEFF"))
		oval(v(0.5, 0.5, 0.5), cf(-0.9, 1.5, -0.3), Color3.fromHex("#BFF1FB"))
		oval(v(2.04, 0.34, 2.04), cf(0, -0.4, 0), light)
	elseif EGG_STYLE[egg.Id] == "caderno" then
		-- Folha pautada: linhas azuis, margem vermelha.
		oval(v(1.84, 2.66, 1.84), cf(0, 0.14, 0), Color3.fromHex("#FDFBF2"))
		for index = -2, 2 do
			local y = index * 0.42
			local wide = 2.06 * math.sqrt(math.max(0.1, 1 - ((y - 0.02) / 1.5) ^ 2))
			oval(v(wide, 0.09, wide), cf(0, y, 0), color)
		end
		oval(v(0.09, 2.7, 1.9), cf(0.42, 0.14, -0.03), Color3.fromHex("#E2453C"))
	else
		for _, spot in ipairs({ { -18, 8, 0.62 }, { 26, 28, 0.44 }, { 22, -24, 0.5 }, { -34, -30, 0.36 }, { -22, 48, 0.32 }, { 62, 2, 0.5 }, { -66, 14, 0.46 } }) do
			local direction = (CFrame.Angles(0, rad(spot[1]), 0) * CFrame.Angles(rad(spot[2]), 0, 0)).LookVector
			local at = v(direction.X * 0.95, direction.Y * 1.3 + 0.05, direction.Z * 0.95)
			oval(v(spot[3], spot[3], 0.16), CFrame.lookAt(at, at + direction), light)
		end
	end
	return model
end

-- ---------- Modelos e enquadramento ----------
local function find(list, id)
	for _, entry in ipairs(list) do
		if entry.Id == id then return entry end
	end
	return nil
end

-- Devolve o modelo, a direção de onde a câmera olha e o giro do modelo.
local function build(kind, id)
	if kind == "Pet" then
		local pet = find(Config.Pets, id)
		if pet then return (PetModels.build(pet)), v(-0.42, 0.2, -1), nil end
	elseif kind == "Egg" then
		local egg = find(Config.Eggs, id)
		if egg then return eggModel(egg), v(-0.2, 0.18, -1), nil end
	elseif kind == "Backpack" then
		return GearModels.assemble(GearModels.backpack(GearModels.pack(id))), v(0.5, 0.25, 1), nil
	elseif kind == "Tool" then
		return GearModels.assemble((GearModels.tool(ArtStyle.tool(id)))), v(0.35, 0.12, -1), CFrame.Angles(0, 0, rad(38))
	end
	return nil
end

-- Câmera na distância exata em que o modelo cabe no quadro.
local function frameCamera(camera, model, direction)
	local look = CFrame.lookAt(Vector3.zero, -direction.Unit)
	local low, high, points = v(math.huge, math.huge, 0), v(-math.huge, -math.huge, 0), {}
	for _, part in ipairs(model:GetChildren()) do
		local frame, half = look:Inverse() * part.CFrame, part.Size / 2
		local r, u, b = frame.RightVector * half.X, frame.UpVector * half.Y, frame.LookVector * half.Z
		local extent = v(math.abs(r.X) + math.abs(u.X) + math.abs(b.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(b.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(b.Z))
		low, high = low:Min(frame.Position - extent), high:Max(frame.Position + extent)
		table.insert(points, frame.Position.Z + extent.Z)
	end
	local center = (low + high) / 2
	local reach = math.max(high.X - low.X, high.Y - low.Y) / 2
	local near = math.max(table.unpack(points))
	local distance = reach * 1.02 / math.tan(rad(FOV / 2)) + (near - center.Z) * 0.55
	camera.FieldOfView = FOV
	camera.CFrame = look * cf(center.X, center.Y, center.Z + distance)
end

-- ---------- Fila ----------
local waiting = {}

local function shown(object)
	while object do
		if object:IsA("GuiObject") and not object.Visible then return false end
		if object:IsA("ScreenGui") then return object.Enabled end
		object = object.Parent
	end
	return false
end

local function fill(entry)
	local model, direction, turn = build(entry.kind, entry.id)
	if not model then return end
	if turn then
		for _, part in ipairs(model:GetChildren()) do part.CFrame = turn * part.CFrame end
	end
	local camera = Instance.new("Camera")
	frameCamera(camera, model, direction)
	camera.Parent = entry.view
	entry.view.CurrentCamera = camera
	model.Parent = entry.view
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if #waiting == 0 or clock < 0.05 then return end
	clock = 0
	local built = 0
	for index = #waiting, 1, -1 do
		local entry = waiting[index]
		if entry.gone then
			table.remove(waiting, index)
		elseif shown(entry.view) then
			table.remove(waiting, index)
			fill(entry)
			built += 1
			if built >= PER_FRAME then break end
		end
	end
end)

-- ---------- Peça de interface ----------
function Portrait.show(parent, kind, id, options)
	local size = options.Size or 64
	local color = options.Color or Theme.Color.Bone
	local holder = Instance.new("Frame")
	holder.Name = "Portrait"
	holder.Size = UDim2.fromOffset(size, size)
	holder.BorderSizePixel = 0
	holder.BackgroundTransparency = options.Bare and 1 or 0
	holder.BackgroundColor3 = color:Lerp(Color3.fromHex("#20242A"), 0.62)
	if not options.Bare then
		Theme.round(holder, math.clamp(size // 9, 4, 8))
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Color3.fromHex("#14171B")
		edge.Thickness = size >= 56 and 2 or 1.5
		edge.Parent = holder
		-- Chão do palco: elipse clara atrás do modelo.
		local stage = Instance.new("Frame")
		stage.Name = "Palco"
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.fromScale(0.5, 0.52)
		stage.Size = UDim2.fromScale(0.8, 0.8)
		stage.BorderSizePixel = 0
		stage.BackgroundColor3 = color
		stage.BackgroundTransparency = 0.62
		Theme.round(stage, 999)
		stage.Parent = holder
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "Modelo"
	view.BackgroundTransparency = 1
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.Size = UDim2.fromScale(0.94, 0.94)
	view.Ambient = Color3.fromRGB(178, 182, 196)
	view.LightColor = Color3.fromRGB(255, 246, 228)
	-- A luz vem do lado da câmera (mochilas são vistas por trás, os demais de frente).
	view.LightDirection = kind == "Backpack" and v(-0.7, -1, -0.8) or v(0.6, -1, 0.9)
	view.ZIndex = 2
	view.Parent = holder
	holder.Parent = parent
	local entry = { view = view, kind = kind, id = id, gone = false }
	holder.Destroying:Connect(function() entry.gone = true end)
	table.insert(waiting, 1, entry)
	local control = {}
	function control:Silhouette(on)
		view.ImageColor3 = on and Color3.fromRGB(14, 16, 20) or Color3.new(1, 1, 1)
	end
	return holder, control
end

return Portrait
