-- Janela "Céu": constelações (estrelas compradas com Núcleos), expedições de pets e o
-- diário achado no Buraco Sem Fundo. Só apresentação: o servidor confere saldo, ordem
-- das estrelas, vagas e horários (ações LightStar, SendPet e ClaimPet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ClientState.Remote
local C = Theme.Color
local CORE, NIGHT = Color3.fromHex("#B58CFF"), Color3.fromHex("#171A3A")
local LEFT, MIDDLE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center
local TABS = { { "Constelações", "sky" }, { "Expedições", "map" }, { "Diário", "book" } }

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxySky"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local window = Theme.window(gui, "Céu", { Accent = Color3.fromHex("#4B4FA8"), MaxSize = Vector2.new(880, 560), Icon = "sky" })
local tabs = Instance.new("Frame")
tabs.BackgroundTransparency = 1
tabs.Size = UDim2.new(1, 0, 0, 42)
tabs.Parent = window.Body
local content = Instance.new("ScrollingFrame")
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 6
content.ScrollBarImageColor3 = C.Dust
content.CanvasSize = UDim2.new()
content.Parent = window.Body
local footer = Instance.new("Frame")
footer.BackgroundTransparency = 1
footer.AnchorPoint = Vector2.new(0, 1)
footer.Position = UDim2.fromScale(0, 1)
footer.Parent = window.Body

local current = "Constelações"
local state, clockOffset = nil, 0
local chosenStar, chosenPet
local ticking = {} -- atualizações por segundo da aba aberta
local render, close

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end
local function frame(parent, color, radius)
	local object = Instance.new("Frame")
	object.BorderSizePixel = 0
	object.BackgroundColor3 = color or C.Graphite
	object.BackgroundTransparency = color and 0 or 1
	if radius then Theme.round(object, radius) end
	object.Parent = parent
	return object
end
local function words(parent, text, size, color, font, align, minimum)
	local label = Theme.label(parent, text, size, color)
	label.Font = font or Theme.Font.Label
	label.TextXAlignment = align or LEFT
	label.TextWrapped = true
	Theme.fitText(label, size, minimum or math.max(7, size // 2))
	return label
end
local function serverTime() return os.time() + clockOffset end
local function clear(parent)
	for _, child in ipairs(parent:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
end
-- Altura do rodapé (0 = sem) e do conteúdo rolável.
local function arrange(footerHeight, canvas)
	footer.Size = UDim2.new(1, 0, 0, footerHeight)
	content.Position = UDim2.fromOffset(0, 50)
	content.Size = UDim2.new(1, 0, 1, -50 - (footerHeight > 0 and footerHeight + 8 or 0))
	content.CanvasSize = UDim2.fromOffset(0, canvas)
end

-- ---------- Constelações ----------
-- Pontos de cada desenho (0 a 1) na ordem de compra; a linha fecha no primeiro.
local SHAPES = {
	Cat = { { 0.16, 0.16 }, { 0.36, 0.33 }, { 0.64, 0.33 }, { 0.84, 0.16 }, { 0.8, 0.76 }, { 0.2, 0.76 } },
	Mole = { { 0.24, 0.34 }, { 0.5, 0.13 }, { 0.76, 0.34 }, { 0.86, 0.68 }, { 0.5, 0.86 }, { 0.14, 0.68 } },
	Pig = { { 0.2, 0.18 }, { 0.5, 0.29 }, { 0.8, 0.18 }, { 0.87, 0.6 }, { 0.5, 0.86 }, { 0.13, 0.6 } },
}
local function segment(parent, from, to, color, thickness, transparency)
	local line = frame(parent, color)
	line.BackgroundTransparency = transparency or 0
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	local delta = to - from
	line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
	line.Size = UDim2.fromOffset(delta.Magnitude, thickness)
	line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	return line
end
local function blot(parent, x, y, width, height, color, transparency)
	local piece = frame(parent, color, 999)
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Position = UDim2.fromOffset(x, y)
	piece.Size = UDim2.fromOffset(width, height)
	piece.BackgroundTransparency = transparency or 0
	return piece
end
-- Rosto que aparece quando a constelação fica completa.
local function drawFace(parent, id, w, h, color)
	for _, x in ipairs({ 0.36, 0.64 }) do blot(parent, w * x, h * 0.52, 12, 16, color) end
	if id == "Cat" then
		blot(parent, w * 0.5, h * 0.61, 12, 8, C.Pink)
		for _, side in ipairs({ -1, 1 }) do
			for row = 0, 1 do segment(parent, Vector2.new(w * (0.5 + side * 0.14), h * (0.61 + row * 0.05)), Vector2.new(w * (0.5 + side * 0.34), h * (0.58 + row * 0.1)), color, 2, 0.2) end
		end
	elseif id == "Mole" then
		blot(parent, w * 0.5, h * 0.64, 30, 22, C.Pink)
		blot(parent, w * 0.5, h * 0.27, 20, 20, C.Gold)
	else
		local snout = blot(parent, w * 0.5, h * 0.65, 56, 36, C.Pink)
		for _, x in ipairs({ 0.32, 0.68 }) do blot(snout, 56 * x, 18, 9, 14, NIGHT) end
	end
end

local function litCount(group)
	local count = 0
	for _, star in ipairs(group.Stars) do if state.Sky[star.Id] then count += 1 end end
	return count
end
-- Próxima estrela de cada constelação e a mais barata de todas.
local function cheapest()
	local best
	for _, group in ipairs(Config.Sky) do
		local star = group.Stars[litCount(group) + 1]
		if star and (not best or star.Cost < best.Cost) then best = star end
	end
	return best and best.Id
end
local function findStar(id)
	for _, group in ipairs(Config.Sky) do
		for index, star in ipairs(group.Stars) do if star.Id == id then return star, group, index end end
	end
	return nil
end

local freshStar -- estrela acesa agora: brilha ao redesenhar
local function drawSky()
	local width = content.AbsoluteSize.X - 8
	local columns = width >= 620 and 3 or 1
	local panelWidth = (width - (columns - 1) * 10) / columns
	local panelHeight = columns == 3 and math.clamp(content.AbsoluteSize.Y - 4, 200, 340) or 270
	if not chosenStar or state.Sky[chosenStar] and freshStar == chosenStar then chosenStar = cheapest() or "Cat6" end
	for column, group in ipairs(Config.Sky) do
		local color = Color3.fromHex(group.Color)
		local lit = litCount(group)
		local whole = lit == #group.Stars
		local panel = frame(content, NIGHT, 8)
		panel.ClipsDescendants = true
		panel.Position = columns == 3 and UDim2.fromOffset((column - 1) * (panelWidth + 10), 0) or UDim2.fromOffset(0, (column - 1) * (panelHeight + 10))
		panel.Size = UDim2.fromOffset(panelWidth, panelHeight)
		Theme.stroke(panel, whole and color or C.Edge, whole and 3 or 1)
		for index = 1, 34 do -- estrelinhas de fundo, sempre no mesmo lugar
			local dot = blot(panel, (index * 73 + column * 31) % panelWidth, (index * 47 + column * 59) % panelHeight, index % 5 == 0 and 3 or 2, index % 5 == 0 and 3 or 2, C.White, 0.45 + (index % 4) * 0.12)
			dot.ZIndex = 1
		end
		local title = words(panel, group.Name, 22, color, Theme.Font.Hero)
		title.Position = UDim2.fromOffset(12, 6)
		title.Size = UDim2.new(1, -78, 0, 26)
		title.ZIndex = 4
		local detail = words(panel, group.Detail, 13, C.Bone, Theme.Font.Body)
		detail.Position = UDim2.fromOffset(12, 30)
		detail.Size = UDim2.new(1, -78, 0, 16)
		detail.ZIndex = 4
		local count = words(panel, lit .. "/" .. #group.Stars, 18, C.White, Theme.Font.Mono, MIDDLE)
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.new(1, -10, 0, 9)
		count.Size = UDim2.fromOffset(48, 24)
		local bonus = words(panel, "Completa: " .. group.Complete.Text, 13, whole and color or C.Dust, Theme.Font.Body, MIDDLE)
		bonus.AnchorPoint = Vector2.new(0, 1)
		bonus.Position = UDim2.new(0, 6, 1, -4)
		bonus.Size = UDim2.new(1, -12, 0, 17)
		-- O desenho.
		local map = frame(panel)
		local side = math.min(panelWidth - 16, (panelHeight - 74) * 1.35)
		local w, h = side, panelHeight - 74
		map.Position = UDim2.fromOffset((panelWidth - w) / 2, 48)
		map.Size = UDim2.fromOffset(w, h)
		map.ZIndex = 2
		local points = {}
		for index, point in ipairs(SHAPES[group.Id]) do points[index] = Vector2.new(point[1] * w, point[2] * h) end
		for index = 1, #points do
			local following = index % #points + 1
			local on = index < lit or index == #points and whole
			segment(map, points[index], points[following], on and color or C.Gray, on and 4 or 2, on and 0 or 0.55)
		end
		if whole then drawFace(map, group.Id, w, h, color) end
		for index, star in ipairs(group.Stars) do
			local owned, following = state.Sky[star.Id] == true, index == lit + 1
			local button = Instance.new("TextButton")
			button.Name = star.Id
			button.Text = ""
			button.AutoButtonColor = false
			button.BackgroundTransparency = 1
			button.AnchorPoint = Vector2.new(0.5, 0.5)
			button.Position = UDim2.fromOffset(points[index].X, points[index].Y)
			button.Size = UDim2.fromOffset(46, 46)
			button.ZIndex = 5
			button.Parent = map
			local size = owned and 24 or following and 20 or 13
			if owned then blot(button, 23, 23, 42, 42, color, 0.72) end
			for turn = 0, 1 do
				local piece = frame(button, owned and color:Lerp(C.White, 0.45) or following and C.Bone or C.Gray, 2)
				piece.AnchorPoint = Vector2.new(0.5, 0.5)
				piece.Position = UDim2.fromScale(0.5, 0.5)
				piece.Size = UDim2.fromOffset(size * 0.8, size * 0.8)
				piece.Rotation = turn * 45
				piece.ZIndex = 3
			end
			if chosenStar == star.Id then
				local ring = frame(button, nil, 999)
				ring.AnchorPoint = Vector2.new(0.5, 0.5)
				ring.Position = UDim2.fromScale(0.5, 0.5)
				ring.Size = UDim2.fromOffset(38, 38)
				Theme.stroke(ring, C.Gold, 3)
			end
			if following then
				local price = words(button, Theme.compact(star.Cost), 13, state.Cores >= star.Cost and C.Gold or C.Dust, Theme.Font.Mono, MIDDLE)
				price.AnchorPoint = Vector2.new(0.5, 0)
				price.Position = UDim2.new(0.5, 0, 1, -3)
				price.Size = UDim2.fromOffset(60, 16)
				price.TextStrokeColor3 = NIGHT
				price.TextStrokeTransparency = 0
				price.ZIndex = 6
			end
			if freshStar == star.Id and not reduced() then
				local wave = blot(button, 23, 23, 20, 20, C.White, 0.2)
				TweenService:Create(wave, TweenInfo.new(0.6), { Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1 }):Play()
			end
			button.Activated:Connect(function()
				chosenStar = star.Id
				Sound.play("click")
				render()
			end)
		end
	end
	freshStar = nil
	-- Rodapé: saldo, o que a estrela dá e o botão.
	local star, group, index = findStar(chosenStar)
	local owned, lit = state.Sky[star.Id] == true, litCount(group)
	local narrow = columns == 1
	local wallet = frame(footer, C.Graphite, 6)
	wallet.Size = UDim2.new(narrow and 0.34 or 0.2, -6, 1, 0)
	local badge = Theme.badge(wallet, "core", CORE, 36)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 8, 0.5, 0)
	local amount = words(wallet, Theme.compact(state.Cores), 24, C.White, Theme.Font.Hero, nil, 10)
	amount.Position = UDim2.fromOffset(52, 6)
	amount.Size = UDim2.new(1, -56, 0, 28)
	local unit = words(wallet, "Núcleos", 13, C.Dust, Theme.Font.Body)
	unit.Position = UDim2.fromOffset(52, 34)
	unit.Size = UDim2.new(1, -56, 0, 17)
	local info = words(footer, star.Text, 19, Color3.fromHex(group.Color), Theme.Font.Label, nil, 9)
	info.Position = UDim2.new(narrow and 0.34 or 0.2, 4, 0, 4)
	info.Size = UDim2.new(narrow and 0.36 or 0.52, -8, 0, 28)
	local why = words(footer, owned and "Já brilha para sempre." or index > lit + 1 and "Acenda a anterior antes." or state.Cores >= star.Cost and "Vale para sempre, até depois de renascer."
		or "Faltam " .. Theme.format(star.Cost - state.Cores) .. " Núcleos. Desça o Buraco.", 14, C.Bone, Theme.Font.Body)
	why.Position = UDim2.new(narrow and 0.34 or 0.2, 4, 0, 31)
	why.Size = UDim2.new(narrow and 0.36 or 0.52, -8, 0, 24)
	local can = not owned and index == lit + 1 and state.Cores >= star.Cost
	local action = Theme.action(footer, owned and "Acesa" or "Acender: " .. Theme.compact(star.Cost), can and CORE or C.Gray, { TextSize = 19, Name = "Light" })
	action.AnchorPoint = Vector2.new(1, 0)
	action.Position = UDim2.fromScale(1, 0)
	action.Size = UDim2.new(narrow and 0.3 or 0.28, -4, 1, 0)
	action.Activated:Connect(function() if can then remote:FireServer("LightStar", star.Id) end end)
	arrange(58, columns == 3 and panelHeight or 3 * panelHeight + 20)
end

-- ---------- Expedições ----------
local petById = {}
for _, pet in ipairs(Config.Pets) do petById[pet.Id] = pet end
local optionById = {}
for _, option in ipairs(Config.Expeditions.Options) do optionById[option.Id] = option end
local function duration(minutes)
	return minutes < 60 and minutes .. " min" or minutes // 60 .. " h"
end
local function remaining(seconds)
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then return string.format("%d h %02d min", seconds // 3600, seconds % 3600 // 60) end
	return string.format("%d min %02d s", seconds // 60, seconds % 60)
end

local function drawTrips()
	local width = content.AbsoluteSize.X - 8
	local settings = Config.Expeditions
	if not (state.Zones and state.Zones[settings.Zone]) then
		local note = words(content, "As expedições abrem junto com o Abismo do Oeste. Seus pets guardados vão trabalhar sozinhos, até com você fora do jogo.", 18, C.Bone, Theme.Font.Body, MIDDLE)
		note.Position = UDim2.fromOffset(10, 40)
		note.Size = UDim2.new(1, -20, 0, 90)
		arrange(0, 0)
		return
	end
	local slots = state.ExpeditionSlots
	local columns = width >= 560 and math.max(slots, 2) or 1
	local tall = window.Body.AbsoluteSize.Y >= 300 and 92 or 50 -- vaga baixa no celular deitado
	local cell = (width - (columns - 1) * 8) / columns
	local away = {}
	for index = 1, slots do
		local trip = state.Expeditions[index]
		local card = frame(content, trip and C.Graphite or C.Track, 6)
		card.Position = UDim2.fromOffset(((index - 1) % columns) * (cell + 8), ((index - 1) // columns) * (tall + 8))
		card.Size = UDim2.fromOffset(cell, tall)
		Theme.stroke(card, C.Edge, 1)
		if not trip then
			local free = words(card, "Vaga livre: escolha um pet embaixo", 16, C.Dust, Theme.Font.Body, MIDDLE)
			free.Position = UDim2.fromOffset(8, 0)
			free.Size = UDim2.new(1, -16, 1, 0)
			continue
		end
		away[trip.Pet] = true
		local pet, option = petById[trip.Pet], optionById[trip.Option]
		local portrait = Portrait.show(card, "Pet", trip.Pet, { Level = state.PetLevels[trip.Pet], Size = tall == 92 and 74 or 40, Color = Color3.fromHex(pet.Color or "#7CE7FF") })
		portrait.Position = tall == 92 and UDim2.fromOffset(9, 9) or UDim2.fromOffset(26, 5)
		local name = words(card, pet.Name .. " · " .. option.Name, 17, C.White, Theme.Font.Label, nil, 9)
		name.Position = UDim2.fromOffset(92, tall == 92 and 6 or 3)
		name.Size = UDim2.new(1, -100, 0, 22)
		local pay = words(card, "+" .. Theme.compact(trip.Credits) .. " Cr e " .. trip.Cores .. (trip.Cores == 1 and " Núcleo" or " Núcleos"), 14, C.Gold, Theme.Font.Mono)
		pay.Position = UDim2.fromOffset(92, 28)
		pay.Size = UDim2.new(1, -100, 0, 18)
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(92, tall == 92 and 56 or 27)
		bar.Size = UDim2.new(1, -102, 0, tall == 92 and 22 or 16)
		bar.Parent = card
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = C.Teal
		fill.Parent = bar
		Theme.meter(bar, fill)
		local left = words(bar, "", 14, C.White, Theme.Font.Mono, MIDDLE)
		left.Size = UDim2.fromScale(1, 1)
		left.ZIndex = 5
		local claim = Theme.action(card, "Receber", C.Orange, { TextSize = 18, Name = "Claim" })
		claim.Position = UDim2.fromOffset(92, tall == 92 and 48 or 2)
		claim.Size = UDim2.new(1, -102, 0, tall == 92 and 38 or 42)
		claim.Activated:Connect(function() remote:FireServer("ClaimPet", trip.Pet) end)
		local function tick()
			local seconds = trip.EndsAt - serverTime()
			claim.Visible, bar.Visible = seconds <= 0, seconds > 0
			name.Visible, pay.Visible = tall == 92 or seconds > 0, tall == 92
			fill.Size = UDim2.fromScale(math.clamp(1 - seconds / (option.Minutes * 60), 0, 1), 1)
			left.Text = remaining(seconds)
		end
		table.insert(ticking, tick)
		tick()
	end
	local y = math.ceil(slots / columns) * (tall + 8) + 4
	local head = words(content, "Quem vai? Um pet em viagem não dá bônus até voltar.", 15, C.Bone, Theme.Font.Body)
	head.Position = UDim2.fromOffset(2, y)
	head.Size = UDim2.fromOffset(width - 4, 20)
	head.Visible = tall == 92
	if head.Visible then y += 26 end
	-- Do mais forte para o mais fraco; quem está em uso vai para o fim.
	local list = {}
	for _, pet in ipairs(Config.Pets) do if state.OwnedPets[pet.Id] and not away[pet.Id] then table.insert(list, pet) end end
	table.sort(list, function(a, b)
		local usedA, usedB = table.find(state.EquippedPets, a.Id) ~= nil, table.find(state.EquippedPets, b.Id) ~= nil
		if usedA ~= usedB then return usedB end
		return a.Bonus > b.Bonus
	end)
	if chosenPet and (away[chosenPet] or not state.OwnedPets[chosenPet]) then chosenPet = nil end
	chosenPet = chosenPet or list[1] and list[1].Id
	local each = math.max(4, width // 92)
	local tile = (width - (each - 1) * 6) / each
	for index, pet in ipairs(list) do
		local used = table.find(state.EquippedPets, pet.Id) ~= nil
		local button = Instance.new("TextButton")
		button.Name = "Trip" .. pet.Id
		button.Text = ""
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		button.BackgroundColor3 = chosenPet == pet.Id and C.Teal or C.Graphite
		button.Position = UDim2.fromOffset((index - 1) % each * (tile + 6), y + (index - 1) // each * 104)
		button.Size = UDim2.fromOffset(tile, 98)
		Theme.round(button, 6)
		Theme.stroke(button, chosenPet == pet.Id and C.Gold or C.Edge, chosenPet == pet.Id and 3 or 1)
		button.Parent = content
		local portrait = Portrait.show(button, "Pet", pet.Id, { Level = state.PetLevels[pet.Id], Size = 60, Color = Color3.fromHex(pet.Color or "#7CE7FF") })
		portrait.AnchorPoint = Vector2.new(0.5, 0)
		portrait.Position = UDim2.new(0.5, 0, 0, 6)
		local name = words(button, used and "em uso" or pet.Name, 13, used and C.Dust or C.White, Theme.Font.Label, MIDDLE, 7)
		name.Position = UDim2.fromOffset(3, 68)
		name.Size = UDim2.new(1, -6, 0, 28)
		button.Activated:Connect(function()
			chosenPet = pet.Id
			Sound.play("click")
			render()
		end)
	end
	if #list == 0 then
		local none = words(content, "Todos os pets estão viajando. Abra mais ovos no OVNI.", 16, C.Dust, Theme.Font.Body, MIDDLE)
		none.Position = UDim2.fromOffset(0, y)
		none.Size = UDim2.fromOffset(width, 40)
	end
	-- Rodapé: para onde o pet escolhido vai.
	local free = #state.Expeditions < slots
	local pet = chosenPet and petById[chosenPet]
	for index, option in ipairs(settings.Options) do
		local worth = pet and settings.RarityPay[pet.Rarity] + (state.PetLevels[pet.Id] or 0) * settings.LevelPay or 1
		local credits = math.floor(state.TripOre * option.Minutes * option.Rate * settings.OresPerMinute * worth)
		local cores = math.floor(option.Cores * worth)
		local button = Theme.action(footer, "", free and pet and C.Bone or C.Gray, { Radius = 6, Name = "Send" .. option.Id })
		button.Position = UDim2.new((index - 1) / 4, index > 1 and 3 or 0, 0, 0)
		button.Size = UDim2.new(1 / 4, -4, 1, 0)
		Theme.getLabel(button).Visible = false
		local face = button:FindFirstChild("Face")
		for row, line in ipairs({ { option.Name, 17, C.Ink, Theme.Font.Label }, { duration(option.Minutes), 15, C.Brick, Theme.Font.Mono }, { "+" .. Theme.compact(credits) .. " Cr", 13, C.Ink, Theme.Font.Mono },
			{ "+" .. cores .. (cores == 1 and " Núcleo" or " Núcleos"), 13, C.Violet, Theme.Font.Mono } }) do
			local label = words(face, line[1], line[2], line[3], line[4], MIDDLE, 7)
			label.Position = UDim2.fromOffset(3, ({ 3, 23, 42, 58 })[row])
			label.Size = UDim2.new(1, -6, 0, 18)
			label.ZIndex = 3
		end
		button.Activated:Connect(function()
			if free and pet then remote:FireServer("SendPet", pet.Id, option.Id) end
		end)
	end
	arrange(82, y + math.ceil(#list / each) * 104)
end

-- ---------- Diário ----------
-- Parte da Vó: a panela com os doze ingredientes, o pedido aberto e os bilhetes. Aparece
-- do andar 250 em diante e devolve a altura usada.
local function drawGrandma(width)
	local item, have, wait = ArtStyle.potRequest(state)
	local done, items = state.Pot.Done, Config.Pot.Items
	local head = words(content, Config.Pot.Name .. " · " .. done .. "/" .. #items, 20, C.Gold, Theme.Font.Hero)
	head.Position = UDim2.fromOffset(4, 0)
	head.Size = UDim2.fromOffset(width - 8, 26)
	local y = 32
	-- Pedido aberto (ou quanto falta para o telefone tocar).
	local card = frame(content, C.Brick, 6)
	card.Position = UDim2.fromOffset(0, y)
	card.Size = UDim2.fromOffset(width, 96)
	local badge = Theme.badge(card, item and "pot" or "scarf", C.Bone, 62)
	badge.Position = UDim2.fromOffset(12, 17)
	local open = item and wait == 0
	local title = words(card, open and item.Name .. ": " .. have .. "/" .. item.Count .. " " .. Config.Ores[item.Ore].Name or item and "A Vó está mexendo a panela" or "Panela completa. Que cheiro bom!", 20, C.White, Theme.Font.Hero)
	title.Position = UDim2.fromOffset(86, 6)
	title.Size = UDim2.new(1, open and -226 or -98, 0, 28)
	Theme.fitText(title, 20, 10)
	local text = words(card, open and "“" .. item.Say .. "”" or item and "Ela liga de novo depois de uns minutos de jogo." or "O prato já está na mesa. O chapéu de panela é seu: troque na janela do desafio do dia.", 16, C.Bone, Theme.Font.Body, nil, 9)
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Position = UDim2.fromOffset(86, 36)
	text.Size = UDim2.new(1, open and -226 or -98, 0, 54)
	if open then
		local go = Theme.action(card, playerGui:GetAttribute("GalaxyPotGuide") and "Guiando" or "Me leve lá", C.Orange, { TextSize = 17, Name = "PotGuide" })
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -10, 0.5, 0)
		go.Size = UDim2.fromOffset(118, 48)
		go.Activated:Connect(function()
			playerGui:SetAttribute("GalaxyPotGuide", true)
			close()
		end)
	end
	y += 106
	local columns = width >= 620 and 6 or 4
	for index, entry in ipairs(items) do
		local ready = index <= done
		local cell = frame(content, ready and C.Moss or index == done + 1 and C.Brick or C.Track, 5)
		cell.Position = UDim2.fromOffset((index - 1) % columns * (width / columns), y + (index - 1) // columns * 44)
		cell.Size = UDim2.fromOffset(width / columns - 6, 38)
		local ore = Config.Ores[entry.Ore]
		local dot = frame(cell, ready and Color3.fromHex(ore.Color) or C.Gray, 7)
		dot.Position = UDim2.fromOffset(8, 12)
		dot.Size = UDim2.fromOffset(14, 14)
		local label = words(cell, (ready or index == done + 1) and entry.Name or "?", 14, ready and C.White or C.Bone, Theme.Font.Label, nil, 7)
		label.Position = UDim2.fromOffset(28, 2)
		label.Size = UDim2.new(1, -32, 1, -4)
	end
	y += math.ceil(#items / columns) * 44 + 12
	local notes = Config.Pit.Notes
	local found = 0
	for _, note in ipairs(notes) do if state.PitBest >= note.Depth then found += 1 end end
	local title2 = words(content, "Bilhetes na parede · " .. found .. "/" .. #notes, 20, C.Gold, Theme.Font.Hero)
	title2.Position = UDim2.fromOffset(4, y)
	title2.Size = UDim2.fromOffset(width - 8, 26)
	y += 32
	local wide = width >= 620 and 4 or 2
	for index, note in ipairs(notes) do
		local open2 = state.PitBest >= note.Depth
		local paper = frame(content, open2 and Color3.fromHex("#FFF6DC") or C.Track, 3)
		paper.Position = UDim2.fromOffset((index - 1) % wide * (width / wide), y + (index - 1) // wide * 116)
		paper.Size = UDim2.fromOffset(width / wide - 8, 108)
		local where = words(paper, "Andar " .. note.Depth, 14, open2 and C.Brick or C.Gray, Theme.Font.Label, not open2 and MIDDLE or nil)
		where.Position = UDim2.fromOffset(10, open2 and 5 or 42)
		where.Size = UDim2.new(1, -20, 0, 18)
		if open2 then
			local body = words(paper, note.Text, 15, C.Ink, Theme.Font.Body, nil, 8)
			body.TextYAlignment = Enum.TextYAlignment.Top
			body.Position = UDim2.fromOffset(10, 25)
			body.Size = UDim2.new(1, -18, 1, -30)
		end
	end
	return y + math.ceil(#notes / wide) * 116 + 12
end

local function drawDiary()
	local width = content.AbsoluteSize.X - 8
	local rooms, step = Config.Pit.Rooms, Config.Pit.Boss
	local found = math.min(#rooms, state.PitBest // step)
	local columns = width >= 620 and 3 or width >= 420 and 2 or 1
	local cell = (width - (columns - 1) * 10) / columns
	local top = state.PitBest >= Config.Pot.From and drawGrandma(width) or 0
	local intro = words(content, found == #rooms and "Diário completo. O feijão já está no fogo." or "Cada Rochedo guarda uma página. Você achou " .. found .. " de " .. #rooms .. ".", 16, C.Bone, Theme.Font.Body, MIDDLE)
	intro.Position = UDim2.fromOffset(0, top)
	intro.Size = UDim2.fromOffset(width, 24)
	top += 32
	for index, room in ipairs(rooms) do
		local open = index <= found
		local paper = frame(content, open and C.Bone or C.Track, 4)
		paper.Position = UDim2.fromOffset((index - 1) % columns * (cell + 10), top + (index - 1) // columns * 142)
		paper.Size = UDim2.fromOffset(cell, 132)
		if open then
			for row = 1, 5 do -- pauta do caderno
				local rule = frame(paper, C.Blue)
				rule.BackgroundTransparency = 0.78
				rule.Position = UDim2.new(0, 10, 0, 22 + row * 19)
				rule.Size = UDim2.new(1, -20, 0, 1)
			end
			local margin = frame(paper, C.Brick)
			margin.BackgroundTransparency = 0.5
			margin.Position = UDim2.fromOffset(34, 0)
			margin.Size = UDim2.new(0, 1, 1, 0)
			local icon = Theme.illustration(paper, index == #rooms and "scarf" or ArtStyle.planetIcon(room.World), C.Brick)
			icon.Position = UDim2.fromOffset(1, 3)
			local iconScale = Instance.new("UIScale")
			iconScale.Scale = 0.9
			iconScale.Parent = icon
			local title = words(paper, room.Title, 18, C.Brick, Theme.Font.Hero)
			title.Position = UDim2.fromOffset(42, 6)
			title.Size = UDim2.new(1, -50, 0, 24)
			local text = words(paper, room.Text, 15, C.Ink, Theme.Font.Body, nil, 9)
			text.TextYAlignment = Enum.TextYAlignment.Top
			text.Position = UDim2.fromOffset(42, 34)
			text.Size = UDim2.new(1, -52, 1, -40)
		else
			local lock = Theme.badge(paper, index == found + 1 and "pit" or "lock", index == found + 1 and CORE or C.Gray, 44)
			lock.AnchorPoint = Vector2.new(0.5, 0)
			lock.Position = UDim2.new(0.5, 0, 0, 22)
			local text = words(paper, index == found + 1 and "Rochedo do andar " .. index * step or "Andar " .. index * step, 16, index == found + 1 and C.Bone or C.Gray, Theme.Font.Label, MIDDLE)
			text.Position = UDim2.fromOffset(6, 76)
			text.Size = UDim2.new(1, -12, 0, 24)
			if index == #rooms then
				local gift = words(paper, "Dizem que tem um presente lá", 13, C.Dust, Theme.Font.Body, MIDDLE)
				gift.Position = UDim2.fromOffset(6, 100)
				gift.Size = UDim2.new(1, -12, 0, 18)
			end
		end
	end
	arrange(0, top + math.ceil(#rooms / columns) * 142)
end

-- ---------- Janela ----------
local PAGES = { ["Constelações"] = drawSky, ["Expedições"] = drawTrips, ["Diário"] = drawDiary }
local tabButtons = {}
local function tripReady(s)
	for _, trip in ipairs(s.Expeditions or {}) do if trip.EndsAt <= serverTime() then return true end end
	return false
end
local function starReady(s)
	for _, group in ipairs(Config.Sky) do
		for _, star in ipairs(group.Stars) do
			if not s.Sky[star.Id] then
				if s.Cores >= star.Cost then return true end
				break
			end
		end
	end
	return false
end
for index, tab in ipairs(TABS) do
	local button = Theme.action(tabs, tab[1], C.Graphite, { TextSize = 17, Name = "Tab" .. index, Icon = tab[2], IconAccent = CORE, Radius = 6 })
	button.Position = UDim2.new((index - 1) / 3, index > 1 and 3 or 0, 0, 0)
	button.Size = UDim2.new(1 / 3, -4, 1, 0)
	button.Activated:Connect(function()
		if current == tab[1] then return end
		current = tab[1]
		content.CanvasPosition = Vector2.zero
		render()
	end)
	tabButtons[tab[1]] = button
end

function render()
	if not state or not window.Overlay.Visible then return end
	clear(content)
	clear(footer)
	table.clear(ticking)
	local narrow = window.Body.AbsoluteSize.X < 440
	for name, button in pairs(tabButtons) do
		Theme.setTint(button, name == current and Color3.fromHex("#4B4FA8") or C.Graphite)
		local label = Theme.getLabel(button)
		label.Position = narrow and UDim2.fromOffset(6, 0) or UDim2.fromOffset(46, 0)
		label.Size = UDim2.new(1, narrow and -12 or -54, 1, 0)
		button.Face.Illustration.Visible = not narrow
	end
	content.Position = UDim2.fromOffset(0, 50)
	content.Size = UDim2.new(1, 0, 1, -50 - (current == "Constelações" and 66 or current == "Expedições" and 90 or 0))
	PAGES[current]()
end
window.Body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if window.Overlay.Visible and not window.Closing then render() end end)

function close()
	Theme.closeWindow(window, function()
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		playerGui:SetAttribute("GalaxyHangarOpen", false)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
	end)
end
local function open(tab)
	if window.Overlay.Visible or not state or playerGui:GetAttribute("GalaxyCutscene") or playerGui:GetAttribute("GalaxyPit") then return end
	if playerGui:GetAttribute("GalaxyMenuOpen") or playerGui:GetAttribute("GalaxyShopOpen") then return end
	-- Sem pedido de aba, abre na que tem algo pronto.
	current = tab ~= "" and tab or starReady(state) and "Constelações" or tripReady(state) and "Expedições" or current
	chosenStar = cheapest()
	playerGui:SetAttribute("GalaxyMenuOpen", true)
	playerGui:SetAttribute("GalaxyHangarOpen", true)
	Theme.openWindow(window)
	render()
	if UserInputService:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = tabButtons[current] end
end
window.Close.Activated:Connect(close)
window.Overlay.Activated:Connect(close)
-- Quem pede: teclado da HUD (Inventory.client) e o resultado da descida. "Aba#marca".
playerGui:GetAttributeChangedSignal("GalaxySkyRequest"):Connect(function()
	local tab = tostring(playerGui:GetAttribute("GalaxySkyRequest") or ""):match("^([^#]*)")
	open(PAGES[tab] and tab or "")
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.ButtonB and window.Overlay.Visible then close() return end
	if processed or UserInputService:GetFocusedTextBox() or input.KeyCode ~= Enum.KeyCode.C then return end
	if window.Overlay.Visible then close() else open("") end
end)

-- Aviso no botão da HUD: estrela ao alcance ou pet esperando com a mochila cheia.
local function updateAlert()
	local mission = state and Config.Missions[state.MissionIndex]
	local asked = mission and (mission.Kind == "Sky" or mission.Kind == "Expedition")
	playerGui:SetAttribute("GalaxySkyReady", state ~= nil and (asked or starReady(state) or tripReady(state)) or nil)
end
ClientState.Subscribe(function(snapshot)
	state = snapshot
	if snapshot.ServerTime then clockOffset = snapshot.ServerTime - os.time() end
	if snapshot.StarLit then
		freshStar = snapshot.StarLit.Id
		Sound.play(snapshot.StarLit.Complete and "victory" or "reward", snapshot.StarLit.Complete and 1 or 1.5)
		if snapshot.StarLit.Complete and window.Overlay.Visible then Theme.confetti(gui, 50) end
	end
	if snapshot.PotDone then playerGui:SetAttribute("GalaxyPotGuide", nil) end
	if snapshot.TripDone and window.Overlay.Visible then
		Theme.confetti(gui, 16)
		Sound.play("reward", 1.2)
	end
	updateAlert()
	render()
end)
task.spawn(function()
	while true do
		task.wait(1)
		if window.Overlay.Visible then
			for _, tick in ipairs(ticking) do tick() end
		end
		updateAlert()
	end
end)
