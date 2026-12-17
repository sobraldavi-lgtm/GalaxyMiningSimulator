-- Loja Orion v5: janela com categorias e grade de cartões 3D.
-- O cliente só apresenta e pede ações; saldo, preços e posse são validados no servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Theme = require(script.Parent.VisualTheme)
local Sound = require(script.Parent.Sound)
local ArtStyle = require(script.Parent.ArtStyle)
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local remote = ClientState.Remote
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local C = Theme.Color

-- ---------- Catálogo (derivado da configuração compartilhada) ----------
local categories = {
	{ Id = "Backpacks", Name = "Mochilas", Icon = "pack", Accent = C.Violet },
	{ Id = "Tools", Name = "Ferramentas", Icon = "drill", Accent = C.Cyan },
	{ Id = "Pets", Name = "Ovos", Icon = "egg", Accent = C.Mint },
	{ Id = "Perks", Name = "Fragmentos", Icon = "star", Accent = C.Pink },
}

local items = {}
for index, backpack in ipairs(Config.Backpacks) do
	table.insert(items, {
		Id = backpack.Id, Category = "Backpacks", Kind = "Backpack", Order = index,
		Name = backpack.Name, Color = Color3.fromHex(backpack.Color), Icon = "pack",
		Price = backpack.Price, Capacity = backpack.Capacity, PowerCap = backpack.PowerCap,
		Planet = backpack.Planet,
	})
end
local tools = {}
for id, upgrade in pairs(Config.Upgrades) do
	table.insert(tools, { id = id, upgrade = upgrade })
end
table.sort(tools, function(a, b) return a.upgrade.Price < b.upgrade.Price end)
for index, entry in ipairs(tools) do
	table.insert(items, {
		Id = entry.id, Category = "Tools", Kind = "Tool", Order = index,
		Name = entry.upgrade.Name, Color = Color3.fromHex(entry.upgrade.Color or "#22E1FF"),
		Icon = ArtStyle.ToolIcon[ArtStyle.toolFamily(entry.upgrade.Name)],
		Price = entry.upgrade.Price, Power = entry.upgrade.Power,
		Planet = entry.upgrade.Planet,
	})
end
-- Ovos de pet (gacha): o sorteio acontece no servidor; aqui mostramos as chances.
-- Ovos com Zone exigem a área/planeta liberado (validado no servidor).
local zoneById, zonePlanet = {}, {}
for _, zone in ipairs(Config.Zones) do
	zoneById[zone.Id] = zone
	zonePlanet[zone.Id] = zone.Planet
end
for index, egg in ipairs(Config.Eggs) do
	table.insert(items, {
		Id = egg.Id, Category = "Pets", Kind = "Egg", Order = index,
		Name = egg.Name, Color = Color3.fromHex(egg.Color), Icon = "egg",
		Price = egg.Price, Odds = egg.Odds,
		Zone = egg.Zone, Planet = egg.Zone and zonePlanet[egg.Zone] or nil,
	})
end

-- Melhorias permanentes compradas com Fragmentos Estelares (valem em qualquer lugar).
for index, perk in ipairs(Config.Perks) do
	table.insert(items, {
		Id = perk.Id, Category = "Perks", Kind = "Perk", Order = index,
		Name = perk.Name, Color = Color3.fromHex(perk.Color), Icon = perk.Icon,
		Price = 0, Costs = perk.Costs, PerLevel = perk.PerLevel, Effect = perk.Short,
	})
end

-- ---------- Janela ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyShop"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local shop = Theme.window(gui, "LOJA ORION", { MaxSize = Vector2.new(860, 520), Accent = C.Gold, Icon = "shop" })
local header = shop.Header
local body = shop.Body

-- Saldo no cabeçalho
local pill = Instance.new("Frame")
pill.AnchorPoint = Vector2.new(1, 0.5)
pill.Position = UDim2.new(1, -62, 0.5, 0)
pill.Size = UDim2.fromOffset(170, 38)
pill.BackgroundColor3 = C.Ink
pill.BackgroundTransparency = 0.15
pill.BorderSizePixel = 0
pill.ZIndex = 3
Theme.round(pill, 19)
Theme.stroke(pill, C.Ink, 3)
pill.Parent = header
local coin = Theme.badge(pill, "coin", C.Gold, 42)
coin.AnchorPoint = Vector2.new(0, 0.5)
coin.Position = UDim2.new(0, -10, 0.5, 0)
local creditsLabel = Theme.title(pill, "0", 22, C.Gold)
creditsLabel.TextXAlignment = Enum.TextXAlignment.Left
creditsLabel.Position = UDim2.fromOffset(38, 0)
creditsLabel.Size = UDim2.new(1, -46, 1, 0)
Theme.fitText(creditsLabel, 22, 10)
shop.Title.Size = UDim2.new(1, -300, 1, -4)

-- Categorias
-- Rolável: em telas baixas as quatro categorias não cabem de uma vez.
local sidebar = Instance.new("ScrollingFrame")
sidebar.BackgroundTransparency = 1
sidebar.BorderSizePixel = 0
sidebar.Size = UDim2.new(0, 122, 1, 0)
sidebar.CanvasSize = UDim2.new()
sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
sidebar.ScrollBarThickness = 0
sidebar.Parent = body
local sidePadding = Instance.new("UIPadding")
sidePadding.PaddingTop = UDim.new(0, 8)
sidePadding.PaddingBottom = UDim.new(0, 8)
sidePadding.PaddingLeft = UDim.new(0, 2)
sidePadding.PaddingRight = UDim.new(0, 10)
sidePadding.Parent = sidebar
local sideList = Instance.new("UIListLayout")
sideList.Padding = UDim.new(0, 12)
sideList.SortOrder = Enum.SortOrder.LayoutOrder
sideList.Parent = sidebar

-- Grade de itens
local panel = Instance.new("Frame")
panel.Position = UDim2.fromOffset(124, 0)
panel.Size = UDim2.new(1, -124, 1, -42)
Theme.well(panel, 18)
panel.Parent = body

local scroller = Instance.new("ScrollingFrame")
scroller.BackgroundTransparency = 1
scroller.BorderSizePixel = 0
scroller.Size = UDim2.fromScale(1, 1)
scroller.CanvasSize = UDim2.new()
scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroller.ScrollBarThickness = 6
scroller.ScrollBarImageColor3 = C.Frost
scroller.Parent = panel
Theme.padding(scroller, 10)
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(156, 226)
grid.CellPadding = UDim2.fromOffset(12, 12)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.Parent = scroller

-- Faixa inferior: mensagem do servidor ou dica
local toast = Instance.new("Frame")
toast.AnchorPoint = Vector2.new(0, 1)
toast.Position = UDim2.new(0, 124, 1, 0)
toast.Size = UDim2.new(1, -124, 0, 34)
toast.Visible = false
Theme.panel(toast, C.Gold, 17)
local toastStroke = toast:FindFirstChildOfClass("UIStroke")
toast.Parent = body
local toastText = Theme.title(toast, "", 15, C.Gold)
toastText.Position = UDim2.fromOffset(12, 0)
toastText.Size = UDim2.new(1, -24, 1, 0)
Theme.fitText(toastText, 15, 9)

local hint = Theme.label(body, "Compras no balcão da Loja Orion  ·  pets no OVNI de resgate", 12, C.Muted)
hint.Font = Theme.Font.Body
hint.AnchorPoint = Vector2.new(0, 1)
hint.Position = UDim2.new(0, 124, 1, 0)
hint.Size = UDim2.new(1, -124, 0, 34)
Theme.fitText(hint, 12, 8)

-- ---------- Estado ----------
local state
local function zoneUnlocked(zoneId)
	local zone = zoneById[zoneId]
	if not zone or (zone.Price == 0 and not zone.Requires) then return true end
	return state ~= nil and state.Zones ~= nil and state.Zones[zoneId] == true
end
local selected = "Backpacks"
local cards = {}
local tabs = {}
local toastId = 0
local toneColors = { success = C.Mint, error = C.Red, warning = C.Amber, sale = C.Gold }

local function say(message, tone)
	toastId += 1
	local id = toastId
	local color = toneColors[tone] or C.Gold
	toastText.Text = message
	toastText.TextColor3 = color
	toastStroke.Color = color
	toast.Visible = true
	hint.Visible = false
	Theme.pop(toast, 0.08)
	if tone == "success" then
		Sound.play("reward", 1.1)
		Theme.confetti(gui, 30)
	end
	task.delay(2.8, function()
		if id == toastId then
			toast.Visible = false
			hint.Visible = true
		end
	end)
end

local function textLine(parent, y, size, color)
	local label = Theme.label(parent, "", size, color)
	label.Font = Theme.Font.Display
	label.TextStrokeTransparency = 0.2
	label.Position = UDim2.fromOffset(6, y)
	label.Size = UDim2.new(1, -12, 0, size + 4)
	label.RichText = true
	Theme.fitText(label, size, 8)
	return label
end

-- Cartão 3D: base escura + face colorida que recebe o conteúdo.
local function makeCard(item)
	local card = Instance.new("Frame")
	card.Name = item.Id
	card.LayoutOrder = item.Order
	card.BackgroundTransparency = 1
	local base = Instance.new("Frame")
	base.Name = "Base"
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = item.Color:Lerp(C.Ink, 0.6)
	base.BorderSizePixel = 0
	base.ZIndex = 1
	Theme.round(base, 18)
	Theme.stroke(base, C.Ink, 3)
	base.Parent = card
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -6)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	Theme.round(face, 18)
	local edge = Theme.stroke(face, C.Ink, 3)
	Theme.gradient(face, item.Color:Lerp(C.White, 0.15):Lerp(C.Royal, 0.35), item.Color:Lerp(C.Ink, 0.7))
	face.Parent = card

	local rays = Theme.rays(face, { Color = item.Color:Lerp(C.White, 0.4), Alt = C.Gold, Length = 130, Width = 14,
		Position = UDim2.new(0.5, 0, 0, 62), Transparency = 0.55 })
	rays.Visible = false

	local number = Theme.title(face, "Nº " .. item.Order, 11, C.White)
	number.BackgroundColor3 = C.Ink
	number.BackgroundTransparency = 0.3
	number.Position = UDim2.fromOffset(7, 7)
	number.Size = UDim2.fromOffset(38, 18)
	number.ZIndex = 3
	Theme.round(number, 9)

	local ribbon = Theme.title(face, "PRÓXIMA", 11, C.Ink)
	ribbon.TextStrokeTransparency = 1
	ribbon.BackgroundColor3 = C.Gold
	ribbon.AnchorPoint = Vector2.new(1, 0)
	ribbon.Position = UDim2.new(1, -7, 0, 7)
	ribbon.Size = UDim2.fromOffset(68, 18)
	ribbon.Visible = false
	ribbon.ZIndex = 3
	Theme.round(ribbon, 9)
	Theme.stroke(ribbon, C.Ink, 2)

	local badge = Theme.badge(face, item.Icon, item.Color:Lerp(C.White, 0.2), 76)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0.5, 0, 0, 62)
	badge.ZIndex = 2

	-- Selo do planeta de origem (itens e ovos de planeta).
	if item.Planet then
		local planet = ArtStyle.planet(item.Planet)
		local seal = Theme.badge(face, ArtStyle.planetIcon(item.Planet), planet and Color3.fromHex(planet.Color) or item.Color, 30)
		seal.Name = "PlanetSeal"
		seal.AnchorPoint = Vector2.new(0.5, 0.5)
		seal.Position = UDim2.new(0.5, 34, 0, 88)
		seal.ZIndex = 3
	end
	-- Cadeado dos ovos de planeta ainda não liberado.
	local zoneLock
	if item.Zone then
		zoneLock = Theme.badge(face, "lock", C.Gray, 30)
		zoneLock.AnchorPoint = Vector2.new(0.5, 0.5)
		zoneLock.Position = UDim2.new(0.5, -34, 0, 88)
		zoneLock.ZIndex = 3
		zoneLock.Visible = false
	end

	local name = Theme.title(face, item.Name, 16, C.White)
	name.Position = UDim2.fromOffset(4, 104)
	name.Size = UDim2.new(1, -8, 0, 22)
	Theme.fitText(name, 16, 9)

	local primary = textLine(face, 128, 14, C.White)
	local secondary = textLine(face, 147, 12, C.Muted)
	if item.Kind == "Egg" then
		-- Lista de chances (até 4 linhas) no lugar das duas linhas de atributo.
		primary.Position = UDim2.fromOffset(8, 124)
		primary.Size = UDim2.new(1, -16, 0, 44)
		primary.TextYAlignment = Enum.TextYAlignment.Top
		Theme.fitText(primary, 12, 7)
		secondary.Visible = false
	elseif item.Kind == "Perk" then
		secondary.TextColor3 = C.White
	end

	-- Progresso até poder comprar (só quando falta saldo).
	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 12, 1, -57)
	track.Size = UDim2.new(1, -24, 0, 6)
	track.Visible = false
	track.Parent = face
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = C.Gold
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	Theme.meter(track, fill)
	if item.Kind == "Perk" then
		-- Nível, barra de nível e efeito, empilhados sem encostar no botão.
		primary.Position = UDim2.fromOffset(6, 124)
		track.Position = UDim2.new(0, 12, 0, 144)
		secondary.Position = UDim2.fromOffset(6, 153)
	end

	local button = Theme.action(face, "", C.Blue, { Size = UDim2.new(1, -16, 0, 42), TextSize = 17, Radius = 12 })
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -8)
	button.ZIndex = 3

	-- Ovos: segundo botão para abrir vários de uma vez (lado a lado).
	local multiButton
	if item.Kind == "Egg" then
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.new(0, 8, 1, -8)
		button.Size = UDim2.new(0.55, -10, 0, 42)
		multiButton = Theme.action(face, "", C.Violet, { Size = UDim2.new(0.45, -6, 0, 42), TextSize = 16, Radius = 12 })
		multiButton.AnchorPoint = Vector2.new(1, 1)
		multiButton.Position = UDim2.new(1, -8, 1, -8)
		multiButton.ZIndex = 3
		multiButton.Activated:Connect(function()
			if item.Zone and not zoneUnlocked(item.Zone) then return end
			if state and state.Credits >= item.Price * Config.MultiOpen then
				remote:FireServer("HatchEgg", item.Id, Config.MultiOpen)
			end
		end)
		number.Size = UDim2.fromOffset(96, 18)
	end

	-- Brilho abaixo do botão para não cobrir o preço.
	local shimmer = Theme.shimmer(face, 18)
	shimmer.ZIndex = 2
	shimmer.Visible = false

	button.Activated:Connect(function()
		if not state then return end
		if item.Kind == "Backpack" then
			if state.BackpackId == item.Id then return end
			remote:FireServer(state.OwnedBackpacks[item.Id] and "EquipBackpack" or "BuyBackpack", item.Id)
		elseif item.Kind == "Egg" then
			if item.Zone and not zoneUnlocked(item.Zone) then
				say("Libere " .. (zoneById[item.Zone] and zoneById[item.Zone].Name or item.Zone)
					.. " no Hangar para abrir este ovo.", "warning")
			elseif state.Credits >= item.Price then
				remote:FireServer("HatchEgg", item.Id)
			end
		elseif item.Kind == "Perk" then
			local cost = item.Costs[((state.Perks and state.Perks[item.Id]) or 0) + 1]
			if cost and state.Fragments >= cost then
				remote:FireServer("BuyPerk", item.Id)
			end
		elseif not state.OwnedUpgrades[item.Id] then
			remote:FireServer("BuyUpgrade", item.Id)
		end
	end)
	card.Parent = scroller
	return {
		item = item, frame = card, button = button, edge = edge, ribbon = ribbon, rays = rays, shimmer = shimmer,
		multiButton = multiButton, number = number, zoneLock = zoneLock,
		primary = primary, secondary = secondary, track = track, fill = fill,
	}
end

-- Diferença em relação ao equipamento atual, em verde quando melhora.
local function delta(value, current, suffix)
	local difference = value - current
	if difference == 0 then return "" end
	local color = difference > 0 and "#5CFF9D" or "#FF7A85"
	return string.format(' <font color="%s">(%s%s%s)</font>', color, difference > 0 and "+" or "-",
		Theme.format(math.abs(difference)), suffix or "")
end

local function isOwned(item)
	if not state then return false end
	if item.Kind == "Backpack" then return state.OwnedBackpacks[item.Id] == true end
	-- Ovos se repetem; o primeiro só é "meta" enquanto o jogador não tem pets.
	if item.Kind == "Egg" then return next(state.OwnedPets) ~= nil end
	if item.Kind == "Perk" then return ((state.Perks and state.Perks[item.Id]) or 0) >= #item.Costs end
	return state.OwnedUpgrades[item.Id] == true or (item.Power ~= nil and item.Power <= state.ToolPower)
end

-- Primeiro item ainda não obtido da categoria: a "próxima" meta do jogador.
local function nextGoal(category)
	local best
	for _, card in ipairs(cards) do
		local item = card.item
		if item.Category == category and not isOwned(item) and (not best or item.Order < best.item.Order) then
			best = card
		end
	end
	return best
end

-- Dica do rodapé: no terminal de loja de um planeta, lembra que ovos ficam em Terra Nova.
local function shopHint()
	local planet = ArtStyle.planet(player:GetAttribute("CurrentPlanet"))
	if planet and planet.Id ~= "TerraNova" then
		return "Terminal de loja de " .. planet.Name .. "  ·  mesmo catálogo da Loja Orion  ·  ovos no OVNI de Terra Nova"
	end
	return "Compras no balcão da Loja Orion  ·  pets no OVNI de resgate"
end

local function refresh()
	creditsLabel.Text = Theme.compact(state and state.Credits or 0)
	hint.Text = selected == "Perks"
		and ("Você tem ◆ " .. Theme.format(state and state.Fragments or 0) .. " Fragmentos  ·  melhorias permanentes, mantidas ao renascer")
		or shopHint()
	local goal = nextGoal(selected)
	for _, card in ipairs(cards) do
		local item = card.item
		card.frame.Visible = item.Category == selected
		if state and card.frame.Visible then
			local text, color
			local highlight = false
			if item.Kind == "Backpack" then
				card.primary.Text = "Carga " .. Theme.format(item.Capacity) .. delta(item.Capacity, state.Capacity)
				card.secondary.Text = "Treino máx. +" .. item.PowerCap .. delta(item.PowerCap, state.PowerCap)
				if state.BackpackId == item.Id then
					text, color, highlight = "✔ EQUIPADA", C.Gold, true
				elseif state.OwnedBackpacks[item.Id] then
					text, color = "EQUIPAR", C.Blue
				end
			elseif item.Kind == "Egg" then
				-- Chances sempre visíveis, na cor da raridade; ✔ marca pets já obtidos.
				local lines = {}
				for _, entry in ipairs(item.Odds) do
					local pet = ArtStyle.pet(entry[1])
					local hex = Config.Rarities[pet.Rarity] or "#FFFFFF"
					table.insert(lines, string.format('<font color="%s">%s%s</font>  %d%%', hex,
						state.OwnedPets[pet.Id] and "✔ " or "", pet.Name, entry[2]))
				end
				card.primary.Text = table.concat(lines, "\n")
				card.secondary.Text = ""
				text = "ABRIR ✦ " .. Theme.compact(item.Price)
				color = state.Credits >= item.Price and C.Mint or C.Gray
				local multiPrice = item.Price * Config.MultiOpen
				Theme.setText(card.multiButton, "×" .. Config.MultiOpen .. " ✦ " .. Theme.compact(multiPrice))
				Theme.setTint(card.multiButton, state.Credits >= multiPrice and C.Violet or C.Gray)
				-- Selo da garantia: quantas aberturas faltam para um Raro+ garantido.
				local opened = state.Pity and state.Pity[item.Id] or 0
				local left = math.max(Config.PityOpens - opened, 1)
				local allRare = true
				for _, entry in ipairs(item.Odds) do
					if not Config.PityRarities[ArtStyle.pet(entry[1]).Rarity] then allRare = false end
				end
				card.number.Text = allRare and "SEMPRE RARO+" or left == 1 and "RARO GARANTIDO!" or ("Raro em " .. left)
				card.number.TextColor3 = (allRare or left == 1) and C.Gold or C.White
				-- Ovo de planeta bloqueado: cadeado e motivo no lugar do preço.
				local zoneLocked = item.Zone ~= nil and not zoneUnlocked(item.Zone)
				if card.zoneLock then card.zoneLock.Visible = zoneLocked end
				if zoneLocked then
					local zone = zoneById[item.Zone]
					text, color = "LIBERE " .. string.upper(zone and zone.Name or item.Zone), C.Gray
					Theme.setText(card.multiButton, "BLOQUEADO")
					Theme.setTint(card.multiButton, C.Gray)
					card.number.Text = "Exige " .. (zone and zone.Name or item.Zone)
					card.number.TextColor3 = C.Muted
				end
			else
				card.primary.Text = "Poder " .. Theme.format(item.Power) .. delta(item.Power, state.ToolPower)
				card.secondary.Text = "Ferramenta"
				if state.OwnedUpgrades[item.Id] then
					local current = state.ToolPower == item.Power
					text, color, highlight = current and "✔ EM USO" or "✔ ADQUIRIDA", C.Gold, current
				elseif item.Power <= state.ToolPower then
					text, color = "SUPERADA", C.Gray
				end
			end
			local affordable = state.Credits >= item.Price
			if item.Kind == "Perk" then
				local level = (state.Perks and state.Perks[item.Id]) or 0
				local cost = item.Costs[level + 1]
				local percent = math.round(level * item.PerLevel * 100)
				local nextPercent = math.round((level + 1) * item.PerLevel * 100)
				card.primary.Text = "Nível " .. level .. " / " .. #item.Costs
				card.secondary.Text = cost and string.format('+%d%% <font color="#5CFF9D">→ +%d%%</font> %s', percent,
					nextPercent, item.Effect) or ("+" .. percent .. "% " .. item.Effect)
				if cost then
					text, color = "◆ " .. cost, state.Fragments >= cost and C.Mint or C.Gray
					affordable = true -- sem barra de Créditos; o preço é em Fragmentos
				else
					text, color, highlight = "✔ MÁXIMO", C.Gold, true
				end
			end
			if not text then
				text = item.Price == 0 and "GRÁTIS" or ("✦ " .. Theme.compact(item.Price))
				color = affordable and C.Mint or C.Gray
			end
			Theme.setText(card.button, text)
			Theme.setTint(card.button, color)
			local isGoal = card == goal
			-- Nos ovos o selo da garantia ocupa o topo; o destaque fica na borda e no brilho.
			card.ribbon.Visible = isGoal and item.Kind ~= "Egg"
			card.shimmer.Visible = isGoal or highlight
			card.rays.Visible = isGoal or highlight
			card.edge.Color = highlight and C.Gold or isGoal and C.White or C.Ink
			card.edge.Thickness = (highlight or isGoal) and 4 or 3
			-- Ovos usam o espaço da barra para a lista de chances.
			local showProgress = not highlight and not affordable and item.Kind ~= "Egg" and not isOwned(item)
			card.track.Visible = showProgress
			if showProgress then
				card.fill.BackgroundColor3 = C.Gold
				card.fill.Size = UDim2.fromScale(math.clamp(state.Credits / math.max(item.Price, 1), 0, 1), 1)
			end
			if item.Kind == "Perk" then
				-- A barra mostra o nível da melhoria.
				local level = (state.Perks and state.Perks[item.Id]) or 0
				card.track.Visible = true
				card.fill.BackgroundColor3 = item.Color
				card.fill.Size = UDim2.fromScale(level / #item.Costs, 1)
			end
		end
	end
	for id, tab in pairs(tabs) do
		Theme.setTint(tab.button, id == selected and tab.accent or tab.accent:Lerp(C.Plum, 0.65))
		if state then
			local owned, total = 0, 0
			for _, card in ipairs(cards) do
				if card.item.Category == id then
					total += 1
					local item = card.item
					local has = (item.Kind == "Backpack" and state.OwnedBackpacks[item.Id])
						or (item.Kind == "Tool" and state.OwnedUpgrades[item.Id])
					if has then owned += 1 end
				end
			end
			if id == "Perks" then
				owned, total = 0, 0
				for _, perk in ipairs(Config.Perks) do
					total += #perk.Costs
					owned += (state.Perks and state.Perks[perk.Id]) or 0
				end
			end
			if id == "Pets" then
				-- Na aba de ovos, o contador mostra a coleção de pets.
				owned, total = 0, #Config.Pets
				for _ in pairs(state.OwnedPets) do owned += 1 end
			end
			tab.count.Text = owned .. "/" .. total
		end
	end
end

-- Rola a grade até a próxima meta depois que o layout se ajusta.
local function scrollToGoal()
	scroller.CanvasPosition = Vector2.zero
	local goal = nextGoal(selected)
	if not goal then return end
	task.defer(function()
		local offset = goal.frame.AbsolutePosition.Y - scroller.AbsolutePosition.Y + scroller.CanvasPosition.Y
		scroller.CanvasPosition = Vector2.new(0, math.max(0, offset - 14))
	end)
end

for _, item in ipairs(items) do
	table.insert(cards, makeCard(item))
end
for index, category in ipairs(categories) do
	local button = Theme.navigationAction(sidebar, category.Name, category.Icon, category.Accent)
	button.LayoutOrder = index
	button.Size = UDim2.new(1, 0, 0, 86)
	local face = button:FindFirstChild("Face")
	local icon = face and face:FindFirstChild("Illustration")
	local iconScale = icon and icon:FindFirstChild("IconScale")
	if iconScale then iconScale.Scale = 1.5 end
	local count = Theme.title(button, "", 12, C.Ink)
	count.Name = "Count"
	count.TextStrokeTransparency = 1
	count.BackgroundColor3 = C.Frost
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, 6, 0, -6)
	count.Size = UDim2.fromOffset(44, 20)
	count.ZIndex = 10
	Theme.round(count, 10)
	Theme.stroke(count, C.Ink, 2)
	tabs[category.Id] = { button = button, accent = category.Accent, count = count }
	button.Activated:Connect(function()
		selected = category.Id
		refresh()
		scrollToGoal()
	end)
end

-- ---------- Abrir / fechar ----------
local function open()
	if shop.Overlay.Visible or playerGui:GetAttribute("GalaxyMenuOpen") then return end
	playerGui:SetAttribute("GalaxyMenuOpen", true)
	playerGui:SetAttribute("GalaxyShopOpen", true)
	toast.Visible = false
	hint.Visible = true
	refresh()
	Theme.openWindow(shop)
	scrollToGoal()
	if UserInputService:GetLastInputType().Name:match("^Gamepad") then
		task.defer(function()
			GuiService.SelectedObject = tabs[selected] and tabs[selected].button or nil
		end)
	end
end

local function close()
	Theme.closeWindow(shop, function()
		playerGui:SetAttribute("GalaxyShopOpen", false)
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end)
end

shop.Close.Activated:Connect(close)
shop.Overlay.Activated:Connect(close)
-- A tecla L abre e fecha a loja; com um menu da HUD aberto, a HUD faz a troca.
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.ButtonB and shop.Overlay.Visible then
		close()
	elseif input.KeyCode == Enum.KeyCode.L and not processed and not UserInputService:GetFocusedTextBox() then
		if shop.Overlay.Visible then
			close()
		elseif not playerGui:GetAttribute("GalaxyMenuOpen") then
			open()
		end
	end
end)
playerGui:GetAttributeChangedSignal("GalaxyShopRequest"):Connect(function()
	-- A HUD pode pedir uma aba específica (ex.: Ovos, a partir do cartão de meta).
	local category = playerGui:GetAttribute("GalaxyShopCategory")
	if category and tabs[category] and not shop.Overlay.Visible then
		selected = category
	end
	playerGui:SetAttribute("GalaxyShopCategory", nil)
	open()
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer ~= player then return end
	if prompt.Name == "OpenShop" then
		selected = "Backpacks"
		open()
	elseif prompt.Name == "OpenPets" then
		selected = "Pets"
		open()
	end
end)

ClientState.Subscribe(function(snapshot)
	state = snapshot
	if shop.Overlay.Visible then
		refresh()
		if snapshot.Message and snapshot.Tone ~= "pickup" and snapshot.Tone ~= "power" then
			-- Abertura de ovo tem animação própria (som e confete): a loja só mostra o texto.
			say(snapshot.Message, snapshot.Hatch and "info" or snapshot.Tone)
		end
	end
end)

refresh()
