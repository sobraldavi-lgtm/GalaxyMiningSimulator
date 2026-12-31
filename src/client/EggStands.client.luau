-- OVNIs de pets: o ovo se abre na própria nave, sem menu.
-- Perto do balcão aparece, ao lado do ovo, o painel com os bichos, as chances e as duas teclas
-- (abrir 1, abrir 3); o ovo desenhado gira no feixe de luz. Só apresentação: os prompts são
-- do servidor, que cobra, sorteia e entrega (InventoryService, `hatch`).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetShips = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetShips"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local C = Theme.Color
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MONO = Theme.Font.Mono
local INFO, KEYS = 146, 62
local HEIGHT = INFO + 6 + KEYS

local folder = Instance.new("Folder")
folder.Name = "GalaxyEggStands"
folder.Parent = playerGui

local state
local panels = {} -- [Id do ovo] = painel já montado (só do mundo atual)

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color
	label.TextSize = size
	label.Parent = parent
	Theme.fitText(label, size, 7)
	return label
end

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = object
	return stroke
end

-- O painel fica ao lado do ovo, para não cobrir o ovo nem o personagem; no celular em pé não há
-- lado livre, e ele sobe. Em qualquer tela ele desvia dos cartões do alto e das bordas.
local HUD = { { "GalaxyHUD", "Currencies" }, { "GalaxyHUD", "NextGoal" }, { "GalaxyProgress", "Experience" }, { "GalaxyProgress", "MissionTracker" } }
local function follow(panel)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local view = camera.ViewportSize
	local narrow = view.X < 700
	local zoom = math.clamp(math.min(view.Y / 620, view.X / (panel.width + 36)), 0.7, narrow and 0.85 or 1.1)
	local width, height = panel.width * zoom, HEIGHT * zoom
	if panel.scale.Scale ~= zoom then
		panel.scale.Scale = zoom
		panel.gui.Size = UDim2.fromOffset(width, height)
	end
	local egg = camera:WorldToScreenPoint(panel.gui.Adornee.Position)
	local x, y = egg.X + width / 2 + 44, egg.Y + height * 0.12
	if narrow then x, y = egg.X, egg.Y - height / 2 - 40 end
	x = math.clamp(x, width / 2 + 8, math.max(view.X - width / 2 - 8, width / 2 + 8))
	local top = 8
	for _, path in ipairs(HUD) do
		local screen = playerGui:FindFirstChild(path[1])
		local card = screen and screen:FindFirstChild(path[2])
		if card and card.Visible then
			local from, size = card.AbsolutePosition, card.AbsoluteSize
			if from.X < x + width / 2 and from.X + size.X > x - width / 2 and from.Y < view.Y * 0.4 then top = math.max(top, from.Y + size.Y + 8) end
		end
	end
	y = math.max(math.min(y, view.Y - GuiService:GetGuiInset().Y - height / 2 - 8), top + height / 2)
	-- Em unidades do próprio painel; para cima é positivo.
	local offset = Vector2.new((x - egg.X) / width, (egg.Y - y) / height)
	if (offset - panel.offset).Magnitude > 0.004 then
		panel.offset = offset
		panel.gui.SizeOffset = offset
	end
end

-- Tecla do painel: capa de tecla, "Abrir N" e o preço. No toque, a tecla inteira é o botão.
local function makeKey(root, index, amount)
	local key = Instance.new("TextButton")
	key.Name = "Key" .. amount
	key.Text = ""
	key.AutoButtonColor = false
	key.BackgroundTransparency = 1
	key.Position = UDim2.new((index - 1) * 0.5, index == 1 and 0 or 4, 0, 0)
	key.Size = UDim2.new(0.5, -4, 1, 0)
	key.Parent = root
	local base = Instance.new("Frame")
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = C.Shadow
	base.BorderSizePixel = 0
	Theme.round(base, 7)
	base.Parent = key
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -5)
	face.BorderSizePixel = 0
	Theme.round(face, 7)
	edge(face, C.Shadow, 2)
	face.Parent = key
	local cap = Instance.new("Frame")
	cap.Position = UDim2.new(0, 7, 0.5, -20)
	cap.Size = UDim2.fromOffset(40, 40)
	cap.BackgroundColor3 = C.Bone
	cap.BorderSizePixel = 0
	Theme.round(cap, 6)
	edge(cap, C.Shadow, 1.5)
	cap.Parent = face
	local letter = text(cap, "", 22, C.Ink, MONO)
	letter.Size = UDim2.fromScale(1, 1)
	local action = text(face, "Abrir " .. amount, 17, C.Ink)
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.Position = UDim2.new(0, 55, 0.5, -20)
	action.Size = UDim2.new(1, -61, 0, 21)
	local price = text(face, "", 14, C.Ink, MONO)
	price.TextXAlignment = Enum.TextXAlignment.Left
	price.Position = UDim2.new(0, 55, 0.5, 1)
	price.Size = UDim2.new(1, -61, 0, 17)
	local entry = { face = face, letter = letter, price = price, action = action, amount = amount }
	key.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 4)
		if entry.prompt then entry.prompt:InputHoldBegin() end
	end)
	local function release()
		face.Position = UDim2.fromOffset(0, 0)
		if entry.prompt then entry.prompt:InputHoldEnd() end
	end
	key.MouseButton1Up:Connect(release)
	key.MouseLeave:Connect(release)
	return entry
end

local function refresh(panel)
	if not state then return end
	local egg = panel.egg
	for _, entry in ipairs(panel.odds) do entry.got.Visible = state.OwnedPets[entry.id] == true end
	-- Garantia: quantas aberturas faltam para um Raro+ garantido.
	local left = math.max(Config.PityOpens - (state.Pity and state.Pity[egg.Id] or 0), 1)
	panel.pity.Text = panel.allRare and "sempre raro+" or left == 1 and "raro garantido" or "raro em " .. left
	for _, key in ipairs(panel.keys) do
		local cost = egg.Price * key.amount
		local can = state.Credits >= cost
		key.price.Text = Theme.compact(cost) .. " Cr"
		key.face.BackgroundColor3 = can and (key.amount == 1 and C.Orange or C.Gold) or C.Gray
		key.action.TextColor3 = can and C.Ink or C.Chalk
		key.price.TextColor3 = can and C.Ink or C.Chalk
	end
end

local function build(egg, terminal)
	local color = Color3.fromHex(egg.Color)
	local width = #egg.Odds > 3 and 384 or 330
	local gui = Instance.new("BillboardGui")
	gui.Name = egg.Id
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = terminal.Parent:FindFirstChild("Egg") or terminal
	gui.Enabled = false
	gui.Parent = folder
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(width, HEIGHT)
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local shadow = Instance.new("Frame")
	shadow.Position = UDim2.fromOffset(3, 3)
	shadow.Size = UDim2.new(1, -3, 0, INFO - 3)
	shadow.BackgroundColor3 = C.Shadow
	shadow.BorderSizePixel = 0
	Theme.round(shadow, 8)
	shadow.Parent = root
	local face = Instance.new("Frame")
	face.Size = UDim2.new(1, -3, 0, INFO - 3)
	face.BackgroundColor3 = C.Graphite:Lerp(color, 0.16)
	face.BorderSizePixel = 0
	Theme.round(face, 8)
	edge(face, color, 2)
	face.Parent = root
	local name = text(face, egg.Name, 20, C.Chalk, Theme.Font.Display)
	name.Name = "EggName"
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(12, 6)
	name.Size = UDim2.new(1, -140, 0, 26)
	local pity = text(face, "", 13, C.Gold, MONO)
	pity.TextXAlignment = Enum.TextXAlignment.Right
	pity.Position = UDim2.new(1, -128, 0, 9)
	pity.Size = UDim2.fromOffset(116, 20)

	-- Cada bicho que pode sair, com a chance na cor da raridade.
	local odds, allRare = {}, true
	local step = math.min((width - 15) / #egg.Odds, 78)
	local start = (width - 3 - step * #egg.Odds) / 2
	for index, entry in ipairs(egg.Odds) do
		local pet = ArtStyle.pet(entry[1])
		if not Config.PityRarities[pet.Rarity] then allRare = false end
		local cell = Instance.new("Frame")
		cell.Name = pet.Id
		cell.BackgroundTransparency = 1
		cell.Position = UDim2.fromOffset(start + (index - 1) * step, 38)
		cell.Size = UDim2.fromOffset(step, 100)
		cell.Parent = face
		local shot = Portrait.show(cell, "Pet", pet.Id, { Size = 58, Color = color })
		shot.AnchorPoint = Vector2.new(0.5, 0)
		shot.Position = UDim2.fromScale(0.5, 0)
		local chance = text(cell, entry[2] .. "%", 17, Color3.fromHex(Config.Rarities[pet.Rarity] or "#FFFFFF"), MONO)
		chance.Name = "Chance"
		chance.Position = UDim2.fromOffset(0, 60)
		chance.Size = UDim2.new(1, 0, 0, 20)
		local label = text(cell, pet.Short or pet.Name:match("%S+"), 13, C.Chalk, Theme.Font.Body)
		label.Position = UDim2.fromOffset(2, 80)
		label.Size = UDim2.new(1, -4, 0, 16)
		-- Marca de quem já está na coleção.
		local got = Theme.badge(cell, "check", C.Moss, 20)
		got.Name = "Got"
		got.AnchorPoint = Vector2.new(1, 0)
		got.Position = UDim2.new(0.5, 33, 0, -4)
		got.ZIndex = 5
		got.Visible = false
		table.insert(odds, { id = pet.Id, got = got })
	end

	local desk = Instance.new("Frame")
	desk.BackgroundTransparency = 1
	desk.Position = UDim2.new(0, 0, 1, -KEYS)
	desk.Size = UDim2.new(1, 0, 0, KEYS)
	desk.Parent = root
	local keys = { makeKey(desk, 1, 1), makeKey(desk, 2, Config.MultiOpen) }
	local panel = { egg = egg, gui = gui, width = width, offset = Vector2.zero, scale = scale, odds = odds, pity = pity, allRare = allRare, keys = keys }
	refresh(panel)
	return panel
end

-- ---------- Prompts ----------
local AMOUNT = { OpenPets = 1, OpenPetsMany = 2 } -- posição da tecla
local function eggOf(prompt)
	for _, egg in ipairs(Config.Eggs) do
		if PetShips.terminal(workspace, egg) == prompt.Parent then return egg end
	end
	return nil
end
local function keyName(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Touch then return "x" .. (prompt.Name == "OpenPets" and 1 or Config.MultiOpen) end
	if inputType == Enum.ProximityPromptInputType.Gamepad then return (prompt.GamepadKeyCode.Name:gsub("^Button", "")) end
	return prompt.KeyboardKeyCode.Name
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	local slot = AMOUNT[prompt.Name]
	local egg = slot and eggOf(prompt)
	if not egg then return end
	local panel = panels[egg.Id]
	if not panel then
		panel = build(egg, prompt.Parent)
		panels[egg.Id] = panel
	end
	local key = panel.keys[slot]
	key.prompt = prompt
	key.letter.Text = keyName(prompt, inputType)
	if not panel.gui.Enabled then
		refresh(panel)
		follow(panel)
		panel.gui.Enabled = true
	end
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	local slot = AMOUNT[prompt.Name]
	local egg = slot and eggOf(prompt)
	local panel = egg and panels[egg.Id]
	if not panel then return end
	panel.keys[slot].prompt = nil
	for _, key in ipairs(panel.keys) do
		if key.prompt then return end
	end
	panel.gui.Enabled = false
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local slot = AMOUNT[prompt.Name]
	local egg = slot and eggOf(prompt)
	local panel = egg and panels[egg.Id]
	if panel then
		Sound.play("click", 1.2)
		Theme.pop(panel.keys[slot].face, 0.06)
	end
end)

ClientState.Subscribe(function(snapshot)
	state = snapshot
	for _, panel in pairs(panels) do refresh(panel) end
end)

-- ---------- O ovo de verdade no feixe de luz ----------
-- No mundo atual, a peça simples do cenário dá lugar ao desenho do ovo (coroa, faixas, óculos).
local floating = {}
local models = Instance.new("Folder")
models.Name = "GalaxyEggs"
models.Parent = workspace

local function place(entry, now)
	local target = entry.face * CFrame.Angles(0, now * 0.7, 0) + entry.at + Vector3.new(0, math.sin(now * 1.6 + entry.phase) * 0.12, 0)
	for index, part in ipairs(entry.parts) do part.CFrame = target * entry.places[index] end
end

local function dress(world)
	for _, entry in ipairs(floating) do
		for _, part in ipairs(entry.hidden) do part.Transparency = 0 end
	end
	models:ClearAllChildren()
	table.clear(floating)
	for id, panel in pairs(panels) do
		if PetShips.world(panel.egg) ~= world then
			panel.gui:Destroy()
			panels[id] = nil
		end
	end
	for _, ship in ipairs(Config.PetShips) do
		local egg = PetShips.sold(Config, world, ship.Id)
		local terminal = PetShips.terminal(workspace, egg)
		local simple = terminal and terminal.Parent:FindFirstChild("Egg")
		if simple then
			local band = terminal.Parent:FindFirstChild("EggBand")
			local hidden = band and { simple, band } or { simple }
			for _, part in ipairs(hidden) do part.Transparency = 1 end
			local model = Portrait.model("Egg", egg.Id)
			model.Name = egg.Id
			local entry = { at = simple.Position, face = terminal.CFrame.Rotation, hidden = hidden, phase = #floating * 1.7, parts = {}, places = {} }
			local size = simple.Size.Y / 2.7 -- o ovo do retrato tem 2,7 de altura, com o centro na origem
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
					part.Size *= size
					table.insert(entry.parts, part)
					table.insert(entry.places, part.CFrame.Rotation + part.CFrame.Position * size)
				end
			end
			place(entry, 0)
			model.Parent = models
			table.insert(floating, entry)
		end
	end
end
local function world() return player:GetAttribute("CurrentPlanet") or "TerraNova" end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(function() dress(world()) end)
-- O cenário pode chegar aos poucos: tenta de novo até os três OVNIs do mundo aparecerem.
task.spawn(function()
	for _ = 1, 30 do
		if #floating < #Config.PetShips then dress(world()) end
		if #floating == #Config.PetShips then break end
		task.wait(1)
	end
end)
local waited = 0
RunService.Heartbeat:Connect(function(dt)
	for _, panel in pairs(panels) do
		if panel.gui.Enabled then follow(panel) end
	end
	waited += dt
	if waited < 1 / 30 or playerGui:GetAttribute("GalaxyReduceMotion") then return end
	waited = 0
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for _, entry in ipairs(floating) do
		if camera and (camera.CFrame.Position - entry.at).Magnitude < 110 then
			place(entry, now)
		end
	end
end)
