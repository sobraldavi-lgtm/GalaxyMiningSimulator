-- OVNIs de pets: o ovo se abre na própria nave, sem menu.
-- Perto do balcão aparece, ao lado do ovo, o painel com os bichos, as chances e as duas teclas
-- (abrir 1, abrir 3); o ovo desenhado gira no feixe de luz. Só apresentação: os prompts são
-- do servidor, que cobra, sorteia e entrega (InventoryService, `hatch`).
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
local StandPanel = require(script.Parent:WaitForChild("StandPanel"))
local C = Theme.Color
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MONO = Theme.Font.Mono
local text = StandPanel.text
local INFO, KEYS = 146, 62
local HEIGHT = INFO + 6 + KEYS

local state
local panels = {} -- [Id do ovo] = painel já montado (só do mundo atual)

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
		key.note.Text = Theme.compact(cost) .. " Cr"
		key.face.BackgroundColor3 = can and (key.amount == 1 and C.Orange or C.Gold) or C.Gray
		key.action.TextColor3 = can and C.Ink or C.Chalk
		key.note.TextColor3 = can and C.Ink or C.Chalk
	end
end

local function build(egg, terminal)
	local color = Color3.fromHex(egg.Color)
	local width = #egg.Odds > 3 and 384 or 330
	local panel = StandPanel.new("GalaxyEgg" .. egg.Id, terminal.Parent:FindFirstChild("Egg") or terminal, color, width, HEIGHT, INFO)
	local face = panel.face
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
	desk.Parent = panel.root
	panel.egg, panel.odds, panel.pity, panel.allRare = egg, odds, pity, allRare
	panel.keys = {}
	for index, amount in ipairs({ 1, Config.MultiOpen }) do
		panel.keys[index] = StandPanel.key(desk, "Key" .. amount, UDim2.new((index - 1) * 0.5, index == 1 and 0 or 4, 0, 0), UDim2.new(0.5, -4, 1, 0), "Abrir " .. amount)
		panel.keys[index].amount = amount
	end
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
	key.letter.Text = StandPanel.letter(prompt, inputType, "x" .. key.amount)
	if not panel.gui.Enabled then
		refresh(panel)
		StandPanel.follow(panel)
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
		if panel.gui.Enabled then StandPanel.follow(panel) end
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
