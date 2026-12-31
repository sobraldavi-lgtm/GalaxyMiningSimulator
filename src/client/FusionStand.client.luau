-- Máquina de Fusão: tudo acontece nela, sem menu.
-- Os repetidos guardados do pet da vez ficam em cima dos cinco pratos que giram em volta da
-- câmara. Perto do balcão aparece o painel (antes, depois e quanto falta) com a tecla; ao
-- fundir, os cinco entram na câmara e o pet novo aparece lá dentro. Só apresentação: quem
-- escolhe o pet, confere os repetidos e sobe o nível é o servidor (InventoryModel:Fuse).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("MiningConfig"))
local PetFusion = require(Shared:WaitForChild("PetFusion"))
local PetShips = require(Shared:WaitForChild("PetShips"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local StandPanel = require(script.Parent:WaitForChild("StandPanel"))
local C = Theme.Color
local text = StandPanel.text
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local COPIES = Config.PetFusion.Copies
local GLOW = Color3.fromHex("#B86BFF")
local INFO, KEYS, WIDTH = 148, 54, 330
local RADIUS, FLOOR = 3.5, 1 -- pratos: distância do centro e altura
local GATHER, SHOW = 1.2, 4.6 -- segundos: entrando na câmara e pet novo à mostra
local NEAR = 100

local folder = Instance.new("Folder")
folder.Name = "GalaxyFusion"
folder.Parent = workspace

local state
local stand -- { terminal, chamber, center = CFrame no chão da máquina, panel, plates, guests, key }
local ritual -- fusão em andamento: { start, result, born }

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end

-- ---------- Bichos em miniatura ----------
-- Modelo do pet em outra escala, com os pés na origem: { model, parts, places }.
local function guest(id, level, fit)
	local model = Portrait.model("Pet", id, level)
	local parts, low, high, wide = {}, math.huge, -math.huge, 0
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("PointLight") then
			part:Destroy()
		elseif part:IsA("BasePart") then
			table.insert(parts, part)
			if part.Name ~= "Faisca" then
				low, high = math.min(low, part.Position.Y - part.Size.Y / 2), math.max(high, part.Position.Y + part.Size.Y / 2)
				wide = math.max(wide, math.abs(part.Position.X) + part.Size.X / 2, math.abs(part.Position.Z) + part.Size.Z / 2)
			end
		end
	end
	local size = math.min(fit.Y / (high - low), fit.X / wide / 2)
	local places = {}
	for index, part in ipairs(parts) do
		places[index] = part.CFrame.Rotation + (part.Position - Vector3.new(0, low, 0)) * size
		part.Size *= size
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	end
	model.Parent = folder
	return { model = model, parts = parts, places = places, frames = table.create(#parts) }
end

local function move(entry, frame)
	for index, place in ipairs(entry.places) do entry.frames[index] = frame * place end
	workspace:BulkMoveTo(entry.parts, entry.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function clearGuests()
	for _, entry in ipairs(stand.guests) do entry.model:Destroy() end
	table.clear(stand.guests)
	stand.key = nil
end

-- Põe nos pratos os repetidos do pet da vez (só refaz quando muda).
local function seat()
	local turn = state and state.NextFusion
	local level = turn and state.PetLevels[turn.PetId] or 0
	local key = turn and turn.PetId .. level or ""
	if stand.key ~= key then
		clearGuests()
		stand.key = key
	end
	local count = turn and turn.Copies or 0
	while #stand.guests > count do table.remove(stand.guests).model:Destroy() end
	while #stand.guests < count do table.insert(stand.guests, guest(turn.PetId, level, Vector2.new(1.7, 1.7))) end
	for index, plate in ipairs(stand.plates) do plate.Color = index <= count and Color3.fromHex("#FFD24A") or Color3.fromHex("#4A4458") end
end

-- ---------- Painel ----------
local function makeCell(parent, x)
	local cell = Instance.new("Frame")
	cell.BackgroundTransparency = 1
	cell.Position = UDim2.fromOffset(x, 36)
	cell.Size = UDim2.fromOffset(112, 104)
	cell.Parent = parent
	local name = text(cell, "", 14, C.Chalk, Theme.Font.Body)
	name.Name = "PetName"
	name.Position = UDim2.fromOffset(0, 65)
	name.Size = UDim2.new(1, 0, 0, 18)
	local bonus = text(cell, "", 15, C.Moss, Theme.Font.Mono)
	bonus.Name = "Bonus"
	bonus.Position = UDim2.fromOffset(0, 83)
	bonus.Size = UDim2.new(1, 0, 0, 18)
	return { frame = cell, name = name, bonus = bonus }
end

local function fillCell(cell, pet, level)
	cell.frame.Visible = pet ~= nil
	if not pet then return end
	local step = PetFusion.step(Config, level)
	cell.name.Text = (pet.Short or pet.Name:match("%S+")) .. (step and " " .. step.Name or "")
	cell.name.TextColor3 = Color3.fromHex(step and step.Color or "#F2EDE3")
	cell.bonus.Text = "+" .. math.round(PetFusion.bonus(Config, pet, level) * 100) .. "%"
	local key = pet.Id .. level
	if cell.key == key then return end
	cell.key = key
	if cell.shot then cell.shot:Destroy() end
	cell.shot = Portrait.show(cell.frame, "Pet", pet.Id, { Size = 62, Level = level, Color = Color3.fromHex(step and step.Color or pet.Color) })
	cell.shot.AnchorPoint = Vector2.new(0.5, 0)
	cell.shot.Position = UDim2.fromScale(0.5, 0)
end

local function buildPanel()
	local panel = StandPanel.new("GalaxyFusion", stand.chamber, GLOW, WIDTH, INFO + 6 + KEYS, INFO)
	panel.reach = 3.2
	local title = text(panel.face, "Máquina de Fusão", 20, C.Chalk, Theme.Font.Display)
	title.Name = "MachineName"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(12, 5)
	title.Size = UDim2.new(1, -130, 0, 26)
	panel.more = text(panel.face, "", 13, C.Gold, Theme.Font.Mono)
	panel.more.TextXAlignment = Enum.TextXAlignment.Right
	panel.more.Position = UDim2.new(1, -118, 0, 8)
	panel.more.Size = UDim2.fromOffset(106, 20)
	panel.before, panel.after = makeCell(panel.face, 10), makeCell(panel.face, WIDTH - 125)
	-- No meio: quantos repetidos já há e a seta.
	local middle = Instance.new("Frame")
	middle.BackgroundTransparency = 1
	middle.Position = UDim2.fromOffset(122, 36)
	middle.Size = UDim2.fromOffset(WIDTH - 247, 104)
	middle.Parent = panel.face
	panel.count = text(middle, "", 19, C.Chalk, Theme.Font.Mono)
	panel.count.Name = "Copies"
	panel.count.Size = UDim2.new(1, 0, 0, 24)
	panel.count.Position = UDim2.fromOffset(0, 6)
	local pips, setPips = Theme.pips(middle, 9, COPIES)
	pips.AnchorPoint = Vector2.new(0.5, 0)
	pips.Position = UDim2.new(0.5, 0, 0, 32)
	panel.setPips, panel.middle = setPips, middle
	local arrow = Theme.badge(middle, "fusion", GLOW, 34)
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 54)
	panel.empty = text(panel.face, "Cada pet repetido que sai nos ovos fica guardado aqui. Com 5 iguais, eles viram um só, bem mais forte.", 16, C.Chalk, Theme.Font.Body)
	panel.empty.TextWrapped = true
	panel.empty.Position = UDim2.fromOffset(16, 38)
	panel.empty.Size = UDim2.new(1, -32, 0, 92)
	local desk = Instance.new("Frame")
	desk.BackgroundTransparency = 1
	desk.Position = UDim2.new(0, 0, 1, -KEYS)
	desk.Size = UDim2.new(1, 0, 0, KEYS)
	desk.Parent = panel.root
	panel.button = StandPanel.key(desk, "KeyFuse", UDim2.new(), UDim2.new(1, -3, 1, 0), "Fundir")
	return panel
end

local function refresh()
	local panel = stand and stand.panel
	if not panel or not state then return end
	local turn = state.NextFusion
	local pet = turn and ArtStyle.pet(turn.PetId)
	local level = turn and state.PetLevels[turn.PetId] or 0
	local ready = turn ~= nil and turn.Copies >= COPIES
	local note
	if ritual then
		-- Durante a fusão o painel conta esta fusão, não a próxima.
		local result = ritual.result
		pet, level, ready = ArtStyle.pet(result.PetId), result.Level - 1, false
		note = ritual.born and PetFusion.title(Config, pet, result.Level) .. "!" .. (result.Equipped and " Já está em campo." or "") or "Fundindo..."
	end
	panel.low = ritual ~= nil
	panel.empty.Visible = pet == nil
	panel.middle.Visible = pet ~= nil
	fillCell(panel.before, pet, level)
	fillCell(panel.after, pet, level + 1)
	local count = ritual and COPIES or turn and turn.Copies or 0
	panel.count.Text = count .. "/" .. COPIES
	panel.setPips(count)
	panel.more.Text = not ritual and turn and turn.Ready > 1 and turn.Ready .. " prontos" or ""
	local missing = COPIES - count
	panel.button.note.Text = note or not pet and "sem repetidos ainda" or ready and "5 repetidos viram 1 melhor"
		or missing == 1 and "falta 1 repetido" or "faltam " .. missing .. " repetidos"
	panel.button.face.BackgroundColor3 = ready and C.Gold or C.Gray
	panel.button.action.TextColor3 = ready and C.Ink or C.Chalk
	panel.button.note.TextColor3 = ready and C.Ink or C.Chalk
end

-- ---------- A máquina do mundo atual ----------
local function leave()
	if not stand then return end
	clearGuests()
	if stand.newborn then stand.newborn.model:Destroy() end
	for _, plate in ipairs(stand.plates) do plate:Destroy() end
	if stand.panel then stand.panel.gui:Destroy() end
	stand.chamber.Transparency = stand.glass
	stand = nil
end

local function find()
	local model = PetShips.model(workspace, player:GetAttribute("CurrentPlanet") or "TerraNova")
	local machine = model and model:FindFirstChild("FusionMachine")
	local terminal, chamber = machine and machine:FindFirstChild("Terminal"), machine and machine:FindFirstChild("Chamber")
	if stand and stand.terminal == terminal then return end
	leave()
	if not terminal or not chamber then return end
	local plates = {}
	for index = 1, COPIES do
		local plate = Instance.new("Part")
		plate.Name = "Prato"
		plate.Shape = Enum.PartType.Cylinder
		plate.Size = Vector3.new(0.16, 1.5, 1.5)
		plate.Material = Enum.Material.Neon
		plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.CastShadow = true, false, false, false, false
		plate.Parent = folder
		plates[index] = plate
	end
	stand = { terminal = terminal, chamber = chamber, glass = chamber.Transparency, plates = plates, guests = {},
		center = terminal.CFrame.Rotation + Vector3.new(chamber.Position.X, FLOOR, chamber.Position.Z), dirty = true }
end

-- Clarão na câmara: some sozinho.
local function flash()
	local ball = Instance.new("Part")
	ball.Name = "Clarao"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 1.5
	ball.CFrame = stand.chamber.CFrame
	ball.Color = Color3.fromHex("#F6E2FF")
	ball.Material = Enum.Material.Neon
	ball.Transparency = 0.1
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Parent = folder
	local tween = TweenService:Create(ball, TweenInfo.new(0.45), { Size = Vector3.one * 9, Transparency = 1 })
	tween.Completed:Once(function() ball:Destroy() end)
	tween:Play()
end

local function finish()
	ritual = nil
	if stand then
		if stand.newborn then stand.newborn.model:Destroy() end
		stand.newborn = nil
		stand.chamber.Transparency = stand.glass
		stand.dirty = true
	end
	refresh()
end

local function born()
	local result = ritual.result
	ritual.born = true
	clearGuests()
	for _, plate in ipairs(stand.plates) do plate.Color = Color3.fromHex("#4A4458") end
	stand.newborn = guest(result.PetId, result.Level, Vector2.new(3.1, 3.4))
	stand.chamber.Transparency = 0.88
	if not reduced() then flash() end
	Sound.play(result.Level == #Config.PetFusion.Levels and "victory" or "reward")
	refresh()
	-- Missão cumprida e nível novo esperam o pet aparecer (Progression.client).
	task.delay(1.2, function() playerGui:SetAttribute("GalaxyHatching", false) end)
end

local turnAngle, looked = 0, 0
RunService.Heartbeat:Connect(function(dt)
	looked -= dt
	if looked <= 0 then
		looked = 1
		find()
	end
	if not stand then return end
	if stand.panel and stand.panel.gui.Enabled then StandPanel.follow(stand.panel) end
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - stand.center.Position).Magnitude > NEAR then return end
	if stand.dirty and not ritual and state then
		stand.dirty = false
		seat()
	end
	local still = reduced()
	local age = ritual and os.clock() - ritual.start or 0
	local gather = ritual and not still and math.clamp(age / GATHER, 0, 1) or 0
	if not still then turnAngle += dt * (0.35 + gather * gather * 11) end
	local inward = gather * gather
	for index, plate in ipairs(stand.plates) do
		local spoke = stand.center * CFrame.Angles(0, turnAngle + index / COPIES * math.pi * 2, 0)
		plate.CFrame = spoke * CFrame.new(0, 0.1, -RADIUS) * CFrame.Angles(0, 0, math.pi / 2)
		local entry = stand.guests[index]
		if entry then
			local hop = still and 0 or math.abs(math.sin(turnAngle * 5 + index)) * 0.12
			move(entry, spoke * CFrame.new(0, 0.18 + hop + inward * 3, -RADIUS * (1 - inward * 0.92)))
		end
	end
	if ritual and not ritual.born and (still or age >= GATHER) then born() end
	if stand.newborn then
		local since = age - (still and 0 or GATHER)
		move(stand.newborn, stand.center * CFrame.Angles(0, still and 0 or since * 1.6, 0) * CFrame.new(0, 1.65 + (still and 0 or math.sin(since * 2) * 0.12), 0))
		if since > SHOW then finish() end
	end
end)

-- ---------- Prompt e estado ----------
ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Name ~= "FusePets" then return end
	find()
	if not stand or prompt.Parent ~= stand.terminal then return end
	if not stand.panel then stand.panel = buildPanel() end
	stand.panel.button.prompt = prompt
	stand.panel.button.letter.Text = StandPanel.letter(prompt, inputType, "OK")
	refresh()
	StandPanel.follow(stand.panel)
	stand.panel.gui.Enabled = true
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompt.Name ~= "FusePets" or not stand or not stand.panel or prompt.Parent ~= stand.terminal then return end
	stand.panel.button.prompt = nil
	stand.panel.gui.Enabled = false
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "FusePets" or not stand or not stand.panel then return end
	Sound.play("click", 0.9)
	Theme.pop(stand.panel.button.face, 0.05)
end)

player:GetAttributeChangedSignal("CurrentPlanet"):Connect(function()
	if ritual then playerGui:SetAttribute("GalaxyHatching", false) end
	ritual = nil
	leave()
	find()
end)

ClientState.Subscribe(function(snapshot)
	state = snapshot
	if stand then stand.dirty = true end
	if snapshot.Fusion and stand then
		if ritual then finish() end
		ritual = { start = os.clock(), result = snapshot.Fusion }
		playerGui:SetAttribute("GalaxyHatching", true)
		Sound.play("open", 0.8)
	end
	refresh()
end)
