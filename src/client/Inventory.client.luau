-- HUD principal v5: moedas, navegação, próxima meta, notificações, menus
-- (Mochila, Missões e Ajustes) e celebrações. Só apresenta e pede ações:
-- saldo, carga, poder e posse continuam decididos pelo servidor.
local Theme = require(script.Parent.VisualTheme)
local Sound = require(script.Parent.Sound)
local ArtStyle = require(script.Parent.ArtStyle)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Monetization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monetization"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Build = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Build"))
local remote = ClientState.Remote
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local C = Theme.Color
local persistSettings -- definida na seção de Ajustes
local render -- definida depois dos construtores de janela

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- Vinheta escura nas bordas: deixa a cena com cara de espaço profundo.
-- Não intercepta cliques (a mineração ignora esta camada).
local vignette = Instance.new("ScreenGui")
vignette.Name = "GalaxyVignette"
vignette.IgnoreGuiInset = true
vignette.ResetOnSpawn = false
vignette.DisplayOrder = -1
vignette.Parent = playerGui
for _, edge in ipairs({
	{ Vector2.new(0, 0), UDim2.new(1, 0, 0.2, 0), 90 },
	{ Vector2.new(0, 1), UDim2.new(1, 0, 0.22, 0), -90 },
	{ Vector2.new(0, 0), UDim2.new(0.16, 0, 1, 0), 0 },
	{ Vector2.new(1, 0), UDim2.new(0.16, 0, 1, 0), 180 },
}) do
	local shade = Instance.new("Frame")
	shade.AnchorPoint = edge[1]
	shade.Position = UDim2.fromScale(edge[1].X, edge[1].Y)
	shade.Size = edge[2]
	shade.BackgroundColor3 = Color3.fromHex("#05030F")
	shade.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = edge[3]
	fade.Transparency = NumberSequence.new(0.35, 1)
	fade.Parent = shade
	shade.Parent = vignette
end

-- Camada acima da loja para celebrações e boas-vindas.
local stage = Instance.new("ScreenGui")
stage.Name = "GalaxyCelebration"
stage.ResetOnSpawn = false
stage.DisplayOrder = 30
stage.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
stage.Parent = playerGui

-- ---------- Catálogo para apresentação ----------
local oreList = {}
for id, ore in pairs(Config.Ores) do
	table.insert(oreList, { id = id, ore = ore, color = Color3.fromHex(ore.Color or "#FFFFFF") })
end
table.sort(oreList, function(a, b) return a.ore.Value < b.ore.Value end)

local findPet = ArtStyle.pet

local goals = {}
for _, backpack in ipairs(Config.Backpacks) do
	if backpack.Price > 0 then
		table.insert(goals, { Kind = "Backpack", Id = backpack.Id, Name = backpack.Name, Price = backpack.Price,
			Icon = "pack", Color = Color3.fromHex(backpack.Color), Detail = "Mochila · carga " .. Theme.format(backpack.Capacity) })
	end
end
for id, upgrade in pairs(Config.Upgrades) do
	table.insert(goals, { Kind = "Tool", Id = id, Name = upgrade.Name, Price = upgrade.Price, Power = upgrade.Power,
		Icon = ArtStyle.ToolIcon[ArtStyle.toolFamily(upgrade.Name)], Color = Color3.fromHex(upgrade.Color or "#22E1FF"), Detail = "Ferramenta · poder " .. Theme.format(upgrade.Power) })
end
-- O primeiro ovo é meta até o jogador ter um pet (depois, ovos são opcionais).
do
	local egg = Config.Eggs[1]
	table.insert(goals, { Kind = "Egg", Id = egg.Id, Name = egg.Name, Price = egg.Price, Icon = "egg",
		Color = Color3.fromHex(egg.Color), Detail = "Ovo de pet · primeiro pet garantido" })
end
table.sort(goals, function(a, b) return a.Price < b.Price end)

-- Item mais barato ainda não obtido (ferramentas só se forem melhores).
local function nextGoal(s)
	for _, goal in ipairs(goals) do
		local owned
		if goal.Kind == "Backpack" then
			owned = s.OwnedBackpacks[goal.Id]
		elseif goal.Kind == "Egg" then
			owned = next(s.OwnedPets) ~= nil
		else
			owned = s.OwnedUpgrades[goal.Id] or goal.Power <= s.ToolPower
		end
		if not owned then return goal end
	end
	return nil
end

local function isGamepad()
	return UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
end

-- ---------- Moedas (topo) ----------
local currencies = Instance.new("Frame")
currencies.Name = "Currencies"
currencies.BackgroundTransparency = 1
currencies.AnchorPoint = Vector2.new(0.5, 0)
currencies.Position = UDim2.new(0.5, 0, 0, 10)
currencies.Size = UDim2.new(1, -24, 0, 54)
currencies.Parent = gui
local currencyLimit = Instance.new("UISizeConstraint")
currencyLimit.MaxSize = Vector2.new(640, 54)
currencyLimit.Parent = currencies
local currencyPadding = Instance.new("UIPadding")
currencyPadding.PaddingLeft = UDim.new(0, 18)
currencyPadding.Parent = currencies
local currencyLayout = Instance.new("UIListLayout")
currencyLayout.FillDirection = Enum.FillDirection.Horizontal
currencyLayout.SortOrder = Enum.SortOrder.LayoutOrder
currencyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
currencyLayout.Padding = UDim.new(0, 24)
currencyLayout.Parent = currencies

local pills = {}
local function pill(order, name, accent, kind)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1 / 3, -18, 1, 0)
	Theme.panel(frame, accent, 27)
	frame.Parent = currencies
	local badge = Theme.badge(frame, kind, accent, 56)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, -18, 0.5, 0)
	badge.ZIndex = 3
	local caption = Theme.label(frame, name, 10, accent:Lerp(C.White, 0.2))
	caption.Font = Theme.Font.Display
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.Position = UDim2.fromOffset(44, 5)
	caption.Size = UDim2.new(1, -52, 0, 12)
	Theme.fitText(caption, 11, 7)
	local value = Theme.title(frame, "…", 26, C.White)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Position = UDim2.fromOffset(44, 16)
	value.Size = UDim2.new(1, -52, 0, 26)
	Theme.fitText(value, 26, 11)
	local entry = { frame = frame, badge = badge, caption = caption, value = value, accent = accent }
	table.insert(pills, entry)
	return entry
end

local function pillMeter(entry, color)
	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 44, 1, -11)
	track.Size = UDim2.new(1, -60, 0, 7)
	track.Parent = entry.frame
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	Theme.meter(track, fill)
	entry.track = track
	return fill
end

local creditsPill = pill(1, "CRÉDITOS", C.Gold, "coin")
local cargoPill = pill(2, "CARGA", C.Cyan, "pack")
local powerPill = pill(3, "PODER", C.Violet, "bolt")
local cargoFill = pillMeter(cargoPill, C.Cyan)
local trainingFill = pillMeter(powerPill, C.Violet)
local cargoStroke = cargoPill.frame:FindFirstChildOfClass("UIStroke")

-- ---------- Navegação ----------
local navigation = Instance.new("Frame")
navigation.Name = "Navigation"
navigation.BackgroundTransparency = 1
navigation.Parent = gui
local navGrid = Instance.new("UIGridLayout")
navGrid.SortOrder = Enum.SortOrder.LayoutOrder
navGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
navGrid.Parent = navigation

-- ---------- Próxima meta ----------
local goalCard = Instance.new("Frame")
goalCard.Name = "NextGoal"
Theme.panel(goalCard, C.Gold, 18)
goalCard.Visible = false
goalCard.Parent = gui
local goalStroke = goalCard:FindFirstChildOfClass("UIStroke")
local goalHeader = Theme.title(goalCard, "PRÓXIMA META", 13, C.Gold)
goalHeader.TextXAlignment = Enum.TextXAlignment.Left
local goalBadgeHolder = Instance.new("Frame")
goalBadgeHolder.BackgroundTransparency = 1
goalBadgeHolder.Size = UDim2.fromOffset(52, 52)
goalBadgeHolder.Parent = goalCard
local goalName = Theme.title(goalCard, "", 17, C.White)
goalName.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(goalName, 17, 9)
local goalDetail = Theme.label(goalCard, "", 11, C.Muted)
goalDetail.Font = Theme.Font.Body
goalDetail.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(goalDetail, 11, 7)
local goalTrack = Instance.new("Frame")
goalTrack.Parent = goalCard
local goalFill = Instance.new("Frame")
goalFill.BackgroundColor3 = C.Gold
goalFill.Size = UDim2.fromScale(0, 1)
goalFill.Parent = goalTrack
Theme.meter(goalTrack, goalFill)
local goalAmount = Theme.title(goalTrack, "", 12, C.White)
goalAmount.Size = UDim2.fromScale(1, 1)
goalAmount.ZIndex = 3
local goalButton = Theme.action(goalCard, "ABRIR LOJA", C.Gold, { Size = UDim2.new(1, -24, 0, 38), TextSize = 16 })
local goalBadge
local goalBadgeKey
local goalMode = "goal"
local goalKind -- tipo do item da meta atual (Egg, Tool, Backpack)

-- ---------- Notificações empilhadas ----------
local toasts = Instance.new("Frame")
toasts.Name = "Toasts"
toasts.BackgroundTransparency = 1
toasts.ZIndex = 20
toasts.Parent = gui
local toastLayout = Instance.new("UIListLayout")
toastLayout.Padding = UDim.new(0, 6)
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.Parent = toasts

-- ---------- Boosts ativos (tempo restante; o servidor é quem desconta) ----------
local boostBar = Instance.new("Frame")
boostBar.Name = "Boosts"
boostBar.BackgroundTransparency = 1
boostBar.Visible = false
boostBar.Parent = gui
local boostLayout = Instance.new("UIListLayout")
boostLayout.FillDirection = Enum.FillDirection.Horizontal
boostLayout.Padding = UDim.new(0, 8)
boostLayout.SortOrder = Enum.SortOrder.LayoutOrder
boostLayout.Parent = boostBar
local boostChips = {}
local boostRemaining = {}
for index, product in ipairs(Monetization.Products) do
	if product.Kind == "Boost" then
		local color = Color3.fromHex(product.Color)
		local chip = Theme.title(boostBar, "", 13, C.White)
		chip.LayoutOrder = index
		chip.Size = UDim2.fromOffset(170, 26)
		chip.BackgroundColor3 = color:Lerp(C.Ink, 0.45)
		chip.BackgroundTransparency = 0.1
		chip.Visible = false
		Theme.round(chip, 13)
		Theme.stroke(chip, color, 2)
		boostChips[product.Boost] = { label = chip, product = product }
	end
end
local function paintBoosts()
	local any = false
	for kind, entry in pairs(boostChips) do
		local left = boostRemaining[kind]
		local active = left ~= nil and left > 0
		entry.label.Visible = active
		if active then
			any = true
			local minutes, seconds = math.floor(left) // 60, math.floor(left) % 60
			local label = entry.product.Boost == "Mining" and "MINERAÇÃO" or "CRÉDITOS"
			entry.label.Text = string.format("×%d %s · %d:%02d", entry.product.Multiplier, label, minutes, seconds)
		end
	end
	boostBar.Visible = any
end
task.spawn(function()
	while true do
		task.wait(1)
		for kind, left in pairs(boostRemaining) do
			boostRemaining[kind] = left > 1 and left - 1 or nil
		end
		paintBoosts()
	end
end)

local tones = {
	success = { C.Mint, "star" },
	error = { C.Red, "lock" },
	warning = { C.Amber, "pin" },
	sale = { C.Gold, "coin" },
	power = { C.Violet, "bolt" },
	pet = { C.Pink, "pet" },
	info = { C.Cyan, "robot" },
}
local toastOrder = 0
local liveToasts = {}

local function dismiss(toast)
	if not toast.Parent then return end
	local scale = toast:FindFirstChildOfClass("UIScale")
	if scale and not Theme.reducedMotion(toast) then
		local tween = TweenService:Create(scale, Theme.Motion.Exit, { Scale = 0 })
		tween.Completed:Once(function() toast:Destroy() end)
		tween:Play()
	else
		toast:Destroy()
	end
end

local function notify(message, tone)
	if not message or message == "" then return end
	local style = tones[tone] or tones.info
	toastOrder += 1
	local toast = Instance.new("Frame")
	toast.Name = "Toast"
	toast.LayoutOrder = toastOrder
	toast.Size = UDim2.new(1, -20, 0, 46)
	Theme.panel(toast, style[1], 23)
	toast.Parent = toasts
	local badge = Theme.badge(toast, style[2], style[1], 48)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, -12, 0.5, 0)
	local text = Theme.title(toast, message, 15, C.White)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Position = UDim2.fromOffset(44, 4)
	text.Size = UDim2.new(1, -56, 1, -8)
	Theme.fitText(text, 15, 9)
	local scale = Instance.new("UIScale")
	scale.Parent = toast
	if not Theme.reducedMotion(toast) then
		scale.Scale = 0.5
		TweenService:Create(scale, Theme.Motion.Pop, { Scale = 1 }):Play()
	end
	table.insert(liveToasts, toast)
	while #liveToasts > 3 do
		dismiss(table.remove(liveToasts, 1))
	end
	task.delay(3.2, function()
		local index = table.find(liveToasts, toast)
		if index then table.remove(liveToasts, index) end
		dismiss(toast)
	end)
end

-- Texto que sobe e some a partir de uma pílula (ganhos e coletas).
local function floatFrom(entry, text, color)
	local label = Theme.title(entry.frame, text, 18, color)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 1, 2)
	label.Size = UDim2.new(1.5, 0, 0, 22)
	label.ZIndex = 8
	if Theme.reducedMotion(label) then
		Debris:AddItem(label, 1.2)
		return
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 1.4
	scale.Parent = label
	TweenService:Create(scale, Theme.Motion.Pop, { Scale = 1 }):Play()
	TweenService:Create(label, Theme.Motion.Float, {
		Position = UDim2.new(0.5, 0, 1, 34),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(label, 1)
end

-- ---------- Janelas de menu ----------
local windowStyles = {
	["Mochila"] = { Title = "MOCHILA", Accent = C.Cyan, Icon = "pack" },
	["Missões"] = { Title = "MISSÕES", Accent = C.Violet, Icon = "mission" },
	["Configurações"] = { Title = "AJUSTES", Accent = C.Mint, Icon = "settings" },
	["Renascer"] = { Title = "RENASCER", Accent = C.Pink, Icon = "rebirth" },
	["Prêmio"] = { Title = "PRÊMIO DIÁRIO", Accent = C.Gold, Icon = "gift" },
	["Áreas"] = { Title = "ÁREAS DE MINERAÇÃO", Accent = C.Cyan, Icon = "pin" },
	["Premium"] = { Title = "LOJA PREMIUM", Accent = C.Gold, Icon = "star" },
}
local windows = {}
local state
local currentMenu
local view = {}
local marker
local backpackTab = "Minérios"

local function closeMenu(onClosed)
	local parts = currentMenu and windows[currentMenu]
	if not parts or not parts.Overlay.Visible then
		if onClosed then onClosed() end
		return
	end
	Theme.closeWindow(parts, function()
		currentMenu = nil
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		if onClosed then onClosed() end
	end)
end

local function getWindow(name)
	if windows[name] then return windows[name] end
	local style = windowStyles[name]
	local parts = Theme.window(gui, style.Title, {
		MaxSize = Vector2.new(660, 460), ZIndex = 5, Accent = style.Accent, Icon = style.Icon,
	})
	local tabsBar = Instance.new("Frame")
	tabsBar.Name = "Tabs"
	tabsBar.BackgroundTransparency = 1
	tabsBar.Size = UDim2.new(1, 0, 0, 46)
	tabsBar.Parent = parts.Body
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.CanvasSize = UDim2.new()
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollBarThickness = 6
	content.ScrollBarImageColor3 = C.Frost
	content.Parent = parts.Body
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = content
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = content
	parts.Tabs = tabsBar
	parts.Content = content
	parts.Close.Activated:Connect(function() closeMenu() end)
	parts.Overlay.Activated:Connect(function() closeMenu() end)
	windows[name] = parts
	return parts
end

local function locatePart(target, label)
	if not target then
		notify("Terminal fora da área carregada. Aproxime-se e tente novamente.", "warning")
		return
	end
	if marker then marker:Destroy() end
	local highlight = Instance.new("Highlight")
	highlight.Adornee = target
	highlight.FillColor = C.Cyan
	highlight.OutlineColor = C.White
	highlight.FillTransparency = 0.6
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = target
	marker = highlight
	Debris:AddItem(highlight, 18)
	closeMenu()
	notify("Siga o destaque até " .. label .. ".", "warning")
end

local function locate(groupName, partName, label)
	-- Em outro planeta, a venda aponta para o terminal de venda local (mesma regra da Estação).
	local planet = ArtStyle.planet(Players.LocalPlayer:GetAttribute("CurrentPlanet"))
	if groupName == "SaleStation" and planet and planet.Id ~= "TerraNova" then
		local planets = workspace:FindFirstChild("Planets")
		local model = planets and planets:FindFirstChild(planet.Id)
		local group = model and model:FindFirstChild(groupName)
		local target = group and group:FindFirstChild(partName)
		if target then
			locatePart(target, "o terminal de venda de " .. planet.Name)
			return
		end
	end
	local world = workspace:FindFirstChild("TerraNova")
	local group = world and world:FindFirstChild(groupName)
	locatePart(group and group:FindFirstChild(partName), label)
end

-- Construtores de conteúdo (recebem o ScrollingFrame da janela).
local function sectionWell(body, order, height)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, height)
	Theme.panel(frame, C.Violet, 16)
	frame.Parent = body
	return frame
end

local function gridHolder(body, order, cell)
	local holder = Instance.new("Frame")
	holder.LayoutOrder = order
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Parent = body
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = cell
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = holder
	return holder
end

local function wideAction(body, order, text, kind, tint, callback)
	local button = Theme.action(body, text, tint, { Size = UDim2.new(1, 0, 0, 54), Icon = kind, TextSize = 19 })
	button.LayoutOrder = order
	button.Activated:Connect(callback)
	return button
end

local function statBox(parent, order, caption, kind, accent)
	local box = Instance.new("Frame")
	box.LayoutOrder = order
	box.Size = UDim2.new(1 / 3, -7, 1, 0)
	Theme.panel(box, accent, 16)
	box.Parent = parent
	local badge = Theme.badge(box, kind, accent, 42)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 8, 0.5, 0)
	local cap = Theme.label(box, caption, 10, accent:Lerp(C.White, 0.2))
	cap.Font = Theme.Font.Display
	cap.TextXAlignment = Enum.TextXAlignment.Left
	cap.Position = UDim2.fromOffset(56, 9)
	cap.Size = UDim2.new(1, -62, 0, 13)
	Theme.fitText(cap, 11, 7)
	local value = Theme.title(box, "…", 21, C.White)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Position = UDim2.fromOffset(56, 24)
	value.Size = UDim2.new(1, -62, 0, 30)
	Theme.fitText(value, 21, 9)
	return value, cap
end

-- ----- Mochila: Minérios -----
local function buildOres(body)
	local summary = Instance.new("Frame")
	summary.LayoutOrder = 1
	summary.BackgroundTransparency = 1
	summary.Size = UDim2.new(1, 0, 0, 66)
	summary.Parent = body
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = summary
	local cargoValue, cargoCaption = statBox(summary, 1, "CARGA", "pack", C.Cyan)
	local worthValue = statBox(summary, 2, "VALOR NA VENDA", "coin", C.Gold)
	local gearValue = statBox(summary, 3, "FERRAMENTA", "drill", C.Violet)

	local holder = gridHolder(body, 2, UDim2.fromOffset(112, 136))
	local slots = {}
	for index, entry in ipairs(oreList) do
		local slot = Instance.new("Frame")
		slot.Name = entry.id
		slot.LayoutOrder = index
		slot.BackgroundColor3 = Color3.new(1, 1, 1)
		slot.BorderSizePixel = 0
		Theme.round(slot, 16)
		Theme.stroke(slot, C.Ink, 3)
		Theme.gradient(slot, entry.color:Lerp(C.Plum, 0.55), C.Night)
		slot.Parent = holder
		local badge = Theme.badge(slot, ArtStyle.oreIcon(entry.id), entry.color, 54)
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = UDim2.new(0.5, 0, 0, 8)
		local count = Theme.title(slot, "", 15, C.White)
		count.BackgroundColor3 = C.Ink
		count.BackgroundTransparency = 0.2
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.new(1, -6, 0, 6)
		count.Size = UDim2.fromOffset(42, 20)
		count.ZIndex = 4
		Theme.round(count, 10)
		local name = Theme.title(slot, entry.ore.Name, 13, C.White)
		name.Position = UDim2.fromOffset(4, 66)
		name.Size = UDim2.new(1, -8, 0, 32)
		Theme.fitText(name, 13, 8)
		local price = Theme.label(slot, "✦ " .. Theme.format(entry.ore.Value) .. " cada", 11, C.Gold)
		price.Font = Theme.Font.Display
		price.Position = UDim2.fromOffset(4, 100)
		price.Size = UDim2.new(1, -8, 0, 16)
		local weight = Theme.label(slot, "Peso " .. entry.ore.Weight, 10, C.Muted)
		weight.Font = Theme.Font.Body
		weight.Position = UDim2.fromOffset(4, 116)
		weight.Size = UDim2.new(1, -8, 0, 14)
		slots[entry.id] = { frame = slot, count = count, badge = badge }
	end
	wideAction(body, 3, "IR ATÉ A ESTAÇÃO DE VENDA", "pin", C.Blue, function()
		locate("SaleStation", "Counter", "a Estação de Venda")
	end)

	view.update = function(s)
		cargoValue.Text = Theme.compact(s.Weight) .. "/" .. Theme.compact(s.Capacity)
		cargoValue.TextColor3 = s.Weight >= s.Capacity and C.Red or C.White
		cargoCaption.Text = string.upper(s.BackpackName or "CARGA")
		local worth = 0
		for _, entry in ipairs(oreList) do
			local amount = s.Items[entry.id] or 0
			worth += amount * entry.ore.Value
			local slot = slots[entry.id]
			slot.count.Visible = amount > 0
			slot.count.Text = "×" .. Theme.compact(amount)
			slot.frame.BackgroundTransparency = amount > 0 and 0 or 0.45
			slot.badge.BackgroundTransparency = amount > 0 and 0 or 0.5
		end
		worthValue.Text = "✦ " .. Theme.compact(worth)
		gearValue.Text = s.ToolName
	end
end

-- ----- Mochila: Pets -----
-- Em qual ovo cada pet pode nascer (o mais barato), para orientar o jogador.
local eggSourceOf = {}
for _, egg in ipairs(Config.Eggs) do
	for _, entry in ipairs(egg.Odds) do
		eggSourceOf[entry[1]] = eggSourceOf[entry[1]] or (egg.Name .. " · " .. entry[2] .. "%")
	end
end
local function buildPets(body)
	local intro = sectionWell(body, 1, 56)
	local introText = Theme.label(intro, "", 14, C.Frost)
	introText.Font = Theme.Font.Body
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(14, 4)
	introText.Size = UDim2.new(1, -196, 1, -8)
	Theme.fitText(introText, 14, 9)
	-- Atalho: equipa o pet com maior bônus entre os obtidos.
	local best = Theme.action(intro, "EQUIPAR MELHOR", C.Mint, { Size = UDim2.fromOffset(170, 42), Icon = "star", TextSize = 14 })
	best.AnchorPoint = Vector2.new(1, 0.5)
	best.Position = UDim2.new(1, -8, 0.5, -1)
	best.Activated:Connect(function()
		if not state then return end
		remote:FireServer("EquipBestPets")
	end)

	local holder = gridHolder(body, 2, UDim2.fromOffset(156, 196))
	local cards = {}
	for index, pet in ipairs(Config.Pets) do
		local color = Color3.fromHex(pet.Color)
		local card = Instance.new("Frame")
		card.Name = pet.Id
		card.LayoutOrder = index
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.BorderSizePixel = 0
		Theme.round(card, 18)
		local edge = Theme.stroke(card, C.Ink, 3)
		Theme.gradient(card, color:Lerp(C.Plum, 0.45), C.Night)
		card.Parent = holder
		local rays = Theme.rays(card, { Color = color, Alt = C.Gold, Length = 120, Width = 14, Position = UDim2.new(0.5, 0, 0, 46) })
		local portrait = Theme.badge(card, ArtStyle.petIcon(pet.Look), color, 74)
		portrait.AnchorPoint = Vector2.new(0.5, 0)
		portrait.Position = UDim2.new(0.5, 0, 0, 10)
		portrait.ZIndex = 2
		local locked = Theme.badge(card, "lock", C.Gray, 74)
		locked.AnchorPoint = Vector2.new(0.5, 0)
		locked.Position = UDim2.new(0.5, 0, 0, 10)
		locked.ZIndex = 2
		local name = Theme.title(card, pet.Name, 19, color:Lerp(C.White, 0.3))
		name.Position = UDim2.fromOffset(4, 88)
		name.Size = UDim2.new(1, -8, 0, 24)
		local bonus = Theme.title(card, "+" .. math.round(pet.Bonus * 100) .. "% de poder", 13, C.Mint)
		bonus.Position = UDim2.fromOffset(4, 112)
		bonus.Size = UDim2.new(1, -8, 0, 18)
		local rarityColor = Color3.fromHex(Config.Rarities[pet.Rarity] or "#FFFFFF")
		local rarity = Theme.title(card, string.upper(pet.Rarity), 10, C.Ink)
		rarity.TextStrokeTransparency = 1
		rarity.BackgroundColor3 = rarityColor
		rarity.Position = UDim2.fromOffset(6, 6)
		rarity.Size = UDim2.fromOffset(70, 16)
		rarity.ZIndex = 4
		Theme.fitText(rarity, 10, 7) -- "LENDÁRIO" é o rótulo mais longo
		Theme.round(rarity, 8)
		Theme.stroke(rarity, C.Ink, 2)
		local button = Theme.action(card, "", C.Blue, { Size = UDim2.new(1, -16, 0, 44), TextSize = 15 })
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(0.5, 0, 1, -8)
		button.Activated:Connect(function()
			if not state then return end
			if not state.OwnedPets[pet.Id] then
				locate("PetShop", "Terminal", "o OVNI de resgate")
			elseif table.find(state.EquippedPets or {}, pet.Id) then
				remote:FireServer("UnequipPet", pet.Id)
			else
				remote:FireServer("EquipPet", pet.Id)
			end
		end)
		cards[pet.Id] = { pet = pet, portrait = portrait, locked = locked, button = button, edge = edge, name = name, rays = rays }
	end
	wideAction(body, 3, "IR ATÉ O OVNI DE RESGATE", "pin", C.Violet, function()
		locate("PetShop", "Terminal", "o OVNI de resgate")
	end)

	view.update = function(s)
		local used, slots = #(s.EquippedPets or {}), s.PetSlots or 1
		local nextSlot
		for _, step in ipairs(Config.PetSlots.ByLevel) do
			if not nextSlot and s.Level < step.Level then nextSlot = step end
		end
		introText.Text = string.format("Espaços: %d/%d  ·  bônus total +%d%% (máx. +%d%%)%s", used, slots,
			math.round((s.PetBonus or 0) * 100), math.round(Config.PetSlots.BonusCap * 100),
			nextSlot and string.format("\nPróximo espaço no nível %d.", nextSlot.Level) or "")
		for id, entry in pairs(cards) do
			local owned = s.OwnedPets[id] == true
			local equipped = table.find(s.EquippedPets or {}, id) ~= nil
			entry.portrait.Visible = owned
			entry.locked.Visible = not owned
			entry.rays.Visible = equipped
			entry.name.Text = owned and entry.pet.Name or "???"
			entry.edge.Color = equipped and C.Gold or C.Ink
			entry.edge.Thickness = equipped and 5 or 3
			if equipped then
				Theme.setText(entry.button, "✔ GUARDAR")
				Theme.setTint(entry.button, C.Gold)
			elseif owned and used >= slots then
				Theme.setText(entry.button, "ESPAÇOS CHEIOS")
				Theme.setTint(entry.button, C.Gray)
			elseif owned then
				Theme.setText(entry.button, "EQUIPAR")
				Theme.setTint(entry.button, C.Blue)
			else
				Theme.setText(entry.button, eggSourceOf[entry.pet.Id] or "Em ovos no OVNI")
				Theme.setTint(entry.button, C.Gray)
			end
		end
	end
end

-- ----- Prêmio diário (o servidor valida o dia e a sequência) -----
local function buildDaily(body)
	local header = sectionWell(body, 1, 70)
	local badge = Theme.badge(header, "gift", C.Gold, 56)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)
	local streak = Theme.title(header, "", 20, C.Gold)
	streak.TextXAlignment = Enum.TextXAlignment.Left
	streak.Position = UDim2.fromOffset(78, 8)
	streak.Size = UDim2.new(1, -90, 0, 26)
	Theme.fitText(streak, 20, 10)
	local hint = Theme.label(header, "", 12, C.Muted)
	hint.Font = Theme.Font.Body
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Position = UDim2.fromOffset(78, 36)
	hint.Size = UDim2.new(1, -90, 0, 26)
	Theme.fitText(hint, 12, 8)

	local holder = gridHolder(body, 2, UDim2.fromOffset(116, 136))
	local cards = {}
	for day, reward in ipairs(Config.DailyRewards) do
		local card = Instance.new("Frame")
		card.LayoutOrder = day
		Theme.panel(card, C.Gold, 16)
		card.Parent = holder
		local edge = card:FindFirstChildOfClass("UIStroke")
		local title = Theme.title(card, "DIA " .. day, 15, C.White)
		title.Position = UDim2.fromOffset(4, 6)
		title.Size = UDim2.new(1, -8, 0, 18)
		local icon = Theme.badge(card, day == #Config.DailyRewards and "gift" or reward.Fragments > 0 and "star" or "coin",
			C.Gold, 46)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 26)
		local credits = Theme.title(card, "", 14, C.Gold)
		credits.Position = UDim2.fromOffset(4, 76)
		credits.Size = UDim2.new(1, -8, 0, 18)
		Theme.fitText(credits, 14, 8)
		local fragments = Theme.title(card, reward.Fragments > 0 and ("+" .. reward.Fragments .. " ◆") or "", 12, C.Cyan)
		fragments.Position = UDim2.fromOffset(4, 94)
		fragments.Size = UDim2.new(1, -8, 0, 16)
		local status = Theme.title(card, "", 11, C.Ink)
		status.TextStrokeTransparency = 1
		status.AnchorPoint = Vector2.new(0.5, 1)
		status.Position = UDim2.new(0.5, 0, 1, -6)
		status.Size = UDim2.new(1, -16, 0, 18)
		Theme.round(status, 9)
		cards[day] = { card = card, edge = edge, credits = credits, status = status, reward = reward }
	end

	local claim = Theme.action(body, "RESGATAR", C.Gold, { Size = UDim2.new(1, 0, 0, 58), Icon = "gift", TextSize = 22 })
	claim.LayoutOrder = 3
	claim.Activated:Connect(function()
		if state and state.DailyAvailable then
			remote:FireServer("ClaimDaily")
		end
	end)

	view.update = function(s)
		local continues = (s.DailyLastDay or 0) == (s.ServerDay or 0) - 1
		local nextStreak = s.DailyAvailable and (continues and s.DailyStreak + 1 or 1) or s.DailyStreak
		local current = (math.max(nextStreak, 1) - 1) % #Config.DailyRewards + 1
		for day, entry in ipairs(cards) do
			local claimed = day < current or (not s.DailyAvailable and day == current)
			local isToday = day == current
			entry.credits.Text = "✦ " .. Theme.compact(math.floor(entry.reward.Credits * s.SaleMultiplier))
			if claimed then
				entry.status.Text = "✔ RESGATADO"
				entry.status.BackgroundColor3 = C.Mint
			elseif isToday then
				entry.status.Text = "HOJE!"
				entry.status.BackgroundColor3 = C.Gold
			else
				entry.status.Text = "EM BREVE"
				entry.status.BackgroundColor3 = C.Gray
			end
			entry.edge.Color = (isToday and s.DailyAvailable) and C.Gold or C.Ink
			entry.edge.Thickness = (isToday and s.DailyAvailable) and 5 or 3
			entry.card.BackgroundTransparency = claimed and 0.35 or 0
		end
		streak.Text = "Sequência: " .. s.DailyStreak .. (s.DailyStreak == 1 and " dia" or " dias")
		if s.DailyAvailable then
			hint.Text = continues and "Resgate hoje e volte amanhã para manter a sequência!"
				or "Comece uma sequência: entre todo dia para prêmios maiores."
			Theme.setText(claim, "RESGATAR DIA " .. current)
			Theme.setTint(claim, C.Gold)
		else
			hint.Text = "Volte amanhã para o próximo prêmio (o dia vira à meia-noite UTC)."
			Theme.setText(claim, "VOLTE AMANHÃ")
			Theme.setTint(claim, C.Gray)
		end
	end
end

-- ----- Contratos da Orion na janela de Missões -----
local function buildContracts(body, order)
	local title = Theme.title(body, "CONTRATOS DA ORION", 18, C.Gold)
	title.LayoutOrder = order
	title.Size = UDim2.new(1, 0, 0, 26)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local rows = {}
	for index = 1, Config.Contracts.Slots do
		local row = Instance.new("Frame")
		row.LayoutOrder = order + index
		row.Size = UDim2.new(1, 0, 0, 66)
		Theme.well(row, 16)
		row.Parent = body
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, 10, 0.5, 0)
		holder.Size = UDim2.fromOffset(46, 46)
		holder.Parent = row
		local name = Theme.title(row, "", 16, C.White)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(66, 8)
		name.Size = UDim2.new(1, -190, 0, 22)
		Theme.fitText(name, 16, 9)
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(66, 36)
		track.Size = UDim2.new(1, -190, 0, 16)
		track.Parent = row
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = C.Gold
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = track
		Theme.meter(track, fill)
		local amount = Theme.title(track, "", 11, C.White)
		amount.Size = UDim2.fromScale(1, 1)
		amount.ZIndex = 3
		local reward = Theme.title(row, "", 14, C.Gold)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		reward.AnchorPoint = Vector2.new(1, 0.5)
		reward.Position = UDim2.new(1, -12, 0.5, 0)
		reward.Size = UDim2.fromOffset(110, 22)
		Theme.fitText(reward, 14, 8)
		rows[index] = { row = row, holder = holder, name = name, fill = fill, amount = amount, reward = reward }
	end
	local locked = Theme.label(body, "Os contratos repetíveis liberam ao concluir a campanha de ORBI.", 13, C.Muted)
	locked.Font = Theme.Font.Body
	locked.LayoutOrder = order + Config.Contracts.Slots + 1
	locked.Size = UDim2.new(1, 0, 0, 22)
	return function(s)
		local list = s.Contracts or {}
		locked.Visible = #list == 0
		for index, entry in ipairs(rows) do
			local contract = list[index]
			entry.row.Visible = contract ~= nil
			if contract then
				local text, icon, color = ArtStyle.contract(contract)
				entry.name.Text = text
				local key = contract.Kind .. tostring(contract.Target) .. contract.Count
				if entry.key ~= key then
					entry.key = key
					entry.holder:ClearAllChildren()
					Theme.badge(entry.holder, icon, color, 46)
				end
				entry.fill.Size = UDim2.fromScale(math.clamp(contract.Progress / contract.Count, 0, 1), 1)
				entry.amount.Text = Theme.compact(contract.Progress) .. " / " .. Theme.compact(contract.Count)
				entry.reward.Text = (contract.Credits > 0 and ("✦ " .. Theme.compact(contract.Credits) .. "  ") or "")
					.. "◆ " .. contract.Fragments
			end
		end
	end
end

-- ----- Missões de ORBI (dados do servidor) -----
local function buildMissions(body)
	local orbi = sectionWell(body, 1, 104)
	local badge = Theme.badge(orbi, "robot", C.Cyan, 76)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 12, 0.5, 0)
	local name = Theme.title(orbi, "ORBI · Assistente de exploração", 19, C.Cyan)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(100, 10)
	name.Size = UDim2.new(1, -112, 0, 24)
	Theme.fitText(name, 19, 10)
	local bubble = Instance.new("Frame")
	bubble.Position = UDim2.fromOffset(100, 38)
	bubble.Size = UDim2.new(1, -112, 0, 56)
	bubble.BackgroundColor3 = C.Frost
	bubble.BorderSizePixel = 0
	Theme.round(bubble, 14)
	Theme.stroke(bubble, C.Ink, 3)
	bubble.Parent = orbi
	local speech = Theme.label(bubble, "", 13, C.Ink)
	speech.Font = Theme.Font.Label
	speech.Position = UDim2.fromOffset(10, 4)
	speech.Size = UDim2.new(1, -20, 1, -8)
	Theme.fitText(speech, 13, 8)

	local rows = {}
	for index, mission in ipairs(Config.Missions) do
		local row = Instance.new("Frame")
		row.LayoutOrder = index + 1
		row.Size = UDim2.new(1, 0, 0, 74)
		Theme.well(row, 16)
		row.Parent = body
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, 10, 0.5, 0)
		holder.Size = UDim2.fromOffset(48, 48)
		holder.Parent = row
		local title = Theme.title(row, index .. ". " .. mission.Title, 17, C.White)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Position = UDim2.fromOffset(68, 8)
		title.Size = UDim2.new(1, -190, 0, 22)
		Theme.fitText(title, 17, 9)
		local detail = Theme.label(row, mission.Goal, 12, C.Muted)
		detail.Font = Theme.Font.Body
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.Position = UDim2.fromOffset(68, 30)
		detail.Size = UDim2.new(1, -190, 0, 16)
		Theme.fitText(detail, 12, 8)
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(68, 50)
		track.Size = UDim2.new(1, -190, 0, 12)
		track.Parent = row
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = C.Cyan
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = track
		Theme.meter(track, fill)
		local reward = Theme.title(row, "✦ " .. mission.Credits .. "  ◆ " .. mission.Fragments, 13, C.Gold)
		reward.AnchorPoint = Vector2.new(1, 0)
		reward.Position = UDim2.new(1, -12, 0, 10)
		reward.Size = UDim2.fromOffset(110, 18)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		local status = Theme.title(row, "", 12, C.Ink)
		status.TextStrokeTransparency = 1
		status.AnchorPoint = Vector2.new(1, 1)
		status.Position = UDim2.new(1, -12, 1, -10)
		status.Size = UDim2.fromOffset(104, 24)
		Theme.round(status, 12)
		Theme.stroke(status, C.Ink, 2)
		rows[index] = { holder = holder, track = track, fill = fill, status = status, mission = mission, row = row }
	end

	local updateContracts = buildContracts(body, 20)
	view.update = function(s)
		updateContracts(s)
		local active = Config.Missions[s.MissionIndex]
		speech.Text = active and active.Orbi
			or "Campanha concluída! Você reativou o transmissor. Novos sinais chegarão nas próximas expedições."
		for index, entry in ipairs(rows) do
			local done = index < s.MissionIndex
			local current = index == s.MissionIndex
			local key = done and "done" or current and "active" or "locked"
			if entry.key ~= key then
				entry.key = key
				entry.holder:ClearAllChildren()
				local icon = done and "star" or current and ArtStyle.missionIcon(entry.mission.Kind) or "lock"
				local color = done and C.Mint or current and C.Cyan or C.Gray
				local badge = Theme.badge(entry.holder, icon, color, 48)
				badge.Position = UDim2.fromOffset(0, 0)
			end
			entry.status.Text = done and "✔ CONCLUÍDA" or current and "EM ANDAMENTO" or "BLOQUEADA"
			entry.status.BackgroundColor3 = done and C.Mint or current and C.Gold or C.Gray
			entry.row.BackgroundTransparency = current and 0.1 or 0.35
			local ratio = done and 1 or current and math.clamp(s.MissionProgress / entry.mission.Count, 0, 1) or 0
			if current and entry.mission.Kind == "Transmitter" and s.Level < Config.Progression.CaveLevel then
				ratio = math.clamp(s.Level / Config.Progression.CaveLevel, 0, 1)
			end
			entry.fill.Size = UDim2.fromScale(ratio, 1)
			entry.fill.BackgroundColor3 = done and C.Mint or C.Cyan
		end
	end
end

-- ----- Renascer (o servidor valida custo e reinício) -----
local function buildRebirth(body)
	local hero = sectionWell(body, 1, 150)
	Theme.rays(hero, { Color = C.Pink, Alt = C.Violet, Length = 200, Width = 18, Position = UDim2.new(0, 70, 0.5, 0) })
	local badge = Theme.badge(hero, "rebirth", C.Pink, 96)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0, 70, 0.5, 0)
	badge.ZIndex = 3
	local count = Theme.title(hero, "", 30, C.White)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Position = UDim2.fromOffset(136, 12)
	count.Size = UDim2.new(1, -150, 0, 34)
	Theme.fitText(count, 30, 12)
	local bonus = Theme.title(hero, "", 18, C.Mint)
	bonus.RichText = true
	bonus.TextXAlignment = Enum.TextXAlignment.Left
	bonus.Position = UDim2.fromOffset(136, 50)
	bonus.Size = UDim2.new(1, -150, 0, 24)
	Theme.fitText(bonus, 18, 10)
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(136, 84)
	track.Size = UDim2.new(1, -150, 0, 24)
	track.Parent = hero
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = C.Pink
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	Theme.meter(track, fill)
	local cost = Theme.title(track, "", 13, C.White)
	cost.Size = UDim2.fromScale(1, 1)
	cost.ZIndex = 3
	local note = Theme.label(hero, "", 12, C.Muted)
	note.Font = Theme.Font.Body
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Position = UDim2.fromOffset(136, 114)
	note.Size = UDim2.new(1, -150, 0, 28)
	Theme.fitText(note, 12, 8)

	local columns = Instance.new("Frame")
	columns.LayoutOrder = 2
	columns.BackgroundTransparency = 1
	columns.Size = UDim2.new(1, 0, 0, 150)
	columns.Parent = body
	local function column(x, title, color, lines)
		local box = Instance.new("Frame")
		box.Position = UDim2.new(x, x > 0 and 5 or 0, 0, 0)
		box.Size = UDim2.new(0.5, -5, 1, 0)
		Theme.panel(box, color, 16)
		box.Parent = columns
		local head = Theme.title(box, title, 16, color)
		head.Position = UDim2.fromOffset(12, 8)
		head.Size = UDim2.new(1, -24, 0, 22)
		head.TextXAlignment = Enum.TextXAlignment.Left
		local text = Theme.label(box, table.concat(lines, "\n"), 13, C.Frost)
		text.Font = Theme.Font.Body
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextYAlignment = Enum.TextYAlignment.Top
		text.Position = UDim2.fromOffset(12, 34)
		text.Size = UDim2.new(1, -24, 1, -42)
		Theme.fitText(text, 13, 8)
	end
	column(0, "VOCÊ PERDE", C.Red, { "• Créditos e carga", "• Ferramentas compradas", "• Mochilas compradas", "• Treino da sessão" })
	column(0.5, "VOCÊ MANTÉM", C.Mint, { "• Pets resgatados", "• Nível e XP", "• Missões e Fragmentos", "• Bônus de venda (acumula!)" })

	local confirmUntil = 0
	local button = Theme.action(body, "RENASCER", C.Pink, { Size = UDim2.new(1, 0, 0, 60), Icon = "rebirth", TextSize = 24 })
	button.LayoutOrder = 3
	local function paint(s)
		local ready = s.Credits >= s.RebirthCost
		if os.clock() < confirmUntil then
			Theme.setText(button, "TOQUE DE NOVO PARA CONFIRMAR")
			Theme.setTint(button, C.Red)
		else
			Theme.setText(button, ready and "RENASCER" or ("FALTAM ✦ " .. Theme.compact(s.RebirthCost - s.Credits)))
			Theme.setTint(button, ready and C.Pink or C.Gray)
		end
	end
	button.Activated:Connect(function()
		if not state or state.Credits < state.RebirthCost then return end
		if os.clock() < confirmUntil then
			confirmUntil = 0
			remote:FireServer("Rebirth")
		else
			confirmUntil = os.clock() + 4
			task.delay(4.1, function() if state then paint(state) end end)
		end
		paint(state)
	end)

	view.update = function(s)
		local now = math.round((s.SaleMultiplier - 1) * 100)
		local nextBonus = math.round(Config.Rebirth.SaleBonus * 100)
		count.Text = s.Rebirths == 0 and "Nenhum renascimento ainda" or (s.Rebirths .. (s.Rebirths == 1 and " renascimento" or " renascimentos"))
		bonus.Text = string.format("Bônus de venda: +%d%%  →  <font color=\"#FFC531\">+%d%%</font>", now, now + nextBonus)
		local ratio = math.clamp(s.Credits / s.RebirthCost, 0, 1)
		fill.Size = UDim2.fromScale(ratio, 1)
		cost.Text = "✦ " .. Theme.compact(s.Credits) .. " / " .. Theme.compact(s.RebirthCost)
		note.Text = "Renascer reinicia sua partida em troca de um bônus permanente em todas as vendas."
		paint(s)
	end
end

-- ----- Áreas de mineração (o servidor valida nível, ordem e Créditos) -----
local zoneConfirm = {} -- [zoneId] = os.clock() do primeiro toque (confirmação em dois toques)
local function zoneTarget(zone)
	local world = workspace:FindFirstChild("TerraNova")
	if not zone.Center then
		local area = world and world:FindFirstChild("MiningAreas")
		return area and area:FindFirstChild("MiningPlatform")
	end
	local barriers = world and world:FindFirstChild("ZoneBarriers")
	local model = barriers and barriers:FindFirstChild(zone.Id)
	return model and model:FindFirstChild("AccessTerminal")
end

-- Linhas com texto à esquerda e botão à direita; em telas estreitas (celular em
-- pé) o botão desce para baixo do texto, para nada se sobrepor.
local function responsiveRow(row, baseHeight, texts, button, price)
	local function apply()
		local narrow = row.AbsoluteSize.X > 0 and row.AbsoluteSize.X < 440
		row.Size = UDim2.new(1, 0, 0, narrow and baseHeight + 76 or baseHeight)
		for _, label in ipairs(texts) do
			label.Size = UDim2.new(1, narrow and -86 or -250, 0, label.Size.Y.Offset)
		end
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -10, 1, -8)
		if price then
			-- Estreito: preço numa faixa própria, entre o texto e o botão.
			price.AnchorPoint = Vector2.new(1, 0)
			price.Position = narrow and UDim2.new(1, -10, 0, baseHeight) or UDim2.new(1, -10, 0, 8)
		end
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	task.defer(apply)
end

local function zoneOresText(zone)
	local names = {}
	for _, oreId in ipairs(zone.Ores) do table.insert(names, Config.Ores[oreId].Name) end
	return table.concat(names, " · ")
end

local function buildZones(body)
	local intro = sectionWell(body, 0, 52)
	local introText = Theme.label(intro, "Libere novas áreas para minerar minérios mais valiosos. Áreas liberadas continuam após renascer.", 13, C.Frost)
	introText.Font = Theme.Font.Body
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(14, 4)
	introText.Size = UDim2.new(1, -28, 1, -8)
	Theme.fitText(introText, 13, 8)
	local rows = {}
	-- Só as áreas de Terra Nova; planetas (zonas com Planet) ficam no Hangar.
	local planetCount = 0
	for _, zone in ipairs(Config.Zones) do
		if zone.Planet then planetCount += 1 end
	end
	for index, zone in ipairs(Config.Zones) do
		if zone.Planet then continue end
		local color = Color3.fromHex(zone.Color)
		local row = Instance.new("Frame")
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 112)
		Theme.panel(row, color, 16)
		row.Parent = body
		local badge = Theme.badge(row, "pin", color, 56)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 10, 0.5, 0)
		local lock = Theme.badge(row, "lock", C.Gray, 56)
		lock.AnchorPoint = Vector2.new(0, 0.5)
		lock.Position = UDim2.new(0, 10, 0.5, 0)
		local name = Theme.title(row, string.upper(zone.Name), 18, color:Lerp(C.White, 0.25))
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(76, 8)
		name.Size = UDim2.new(1, -250, 0, 22)
		Theme.fitText(name, 18, 10)
		local ores = Theme.label(row, zoneOresText(zone), 12, C.Frost)
		ores.Font = Theme.Font.Body
		ores.TextXAlignment = Enum.TextXAlignment.Left
		ores.Position = UDim2.fromOffset(76, 32)
		ores.Size = UDim2.new(1, -250, 0, 30)
		Theme.fitText(ores, 12, 8)
		local requirement = Theme.label(row, "", 12, C.Muted)
		requirement.Font = Theme.Font.Body
		requirement.TextXAlignment = Enum.TextXAlignment.Left
		requirement.Position = UDim2.fromOffset(76, 64)
		requirement.Size = UDim2.new(1, -250, 0, 40)
		Theme.fitText(requirement, 12, 8)
		local button = Theme.action(row, "", color, { Size = UDim2.fromOffset(160, 48), TextSize = 14 })
		responsiveRow(row, 112, { name, ores, requirement }, button)
		button.Activated:Connect(function()
			if not state then return end
			local unlocked = zone.Price == 0 and not zone.Requires or (state.Zones and state.Zones[zone.Id])
			if unlocked then
				locatePart(zoneTarget(zone), zone.Name)
				return
			end
			-- Requisitos faltando: explica o motivo em vez de pedir confirmação
			-- (o servidor valida de novo de qualquer forma).
			local missing = {}
			if zone.Requires and zone.Requires ~= "Starter" and not (state.Zones and state.Zones[zone.Requires]) then
				for _, other in ipairs(Config.Zones) do
					if other.Id == zone.Requires then table.insert(missing, "libere antes " .. other.Name) end
				end
			end
			if (state.Level or 1) < zone.Level then
				table.insert(missing, "chegue ao nível " .. zone.Level)
			end
			if (state.Credits or 0) < zone.Price then
				table.insert(missing, "faltam " .. Theme.format(zone.Price - (state.Credits or 0)) .. " Créditos")
			end
			if #missing > 0 then
				notify(zone.Name .. " bloqueada: " .. table.concat(missing, "; ") .. ".", "warning")
				return
			end
			-- Confirmação em dois toques: evita gastar Créditos sem querer.
			local now = os.clock()
			if zoneConfirm[zone.Id] and now - zoneConfirm[zone.Id] < 4 then
				zoneConfirm[zone.Id] = nil
				remote:FireServer("UnlockZone", zone.Id)
			else
				zoneConfirm[zone.Id] = now
				Theme.setText(button, "CONFIRMAR?")
				Theme.setTint(button, C.Amber)
				task.delay(4, function()
					if zoneConfirm[zone.Id] == now then
						zoneConfirm[zone.Id] = nil
						render()
					end
				end)
			end
		end)
		rows[zone.Id] = { zone = zone, badge = badge, lock = lock, requirement = requirement, button = button }
	end
	-- Atalho para os planetas: o Hangar (Progression.client) abre depois que esta janela fecha.
	if planetCount > 0 then
		local shortcut = Instance.new("Frame")
		shortcut.LayoutOrder = #Config.Zones + 1
		shortcut.Size = UDim2.new(1, 0, 0, 78)
		Theme.panel(shortcut, C.Violet, 16)
		shortcut.Parent = body
		local badge = Theme.badge(shortcut, "rocket", C.Violet, 52)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 10, 0.5, 0)
		local title = Theme.title(shortcut, "PLANETAS DA GALÁXIA", 17, C.White)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Position = UDim2.fromOffset(74, 8)
		title.Size = UDim2.new(1, -250, 0, 22)
		Theme.fitText(title, 17, 10)
		local info = Theme.label(shortcut, planetCount .. " planetas com minérios, ferramentas e pets próprios. Licenças e viagens no Hangar.", 12, C.Muted)
		info.Font = Theme.Font.Body
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Position = UDim2.fromOffset(74, 32)
		info.Size = UDim2.new(1, -250, 0, 36)
		Theme.fitText(info, 12, 8)
		local button = Theme.action(shortcut, "PLANETAS → HANGAR", C.Violet, { Size = UDim2.fromOffset(160, 48), TextSize = 14, Icon = "rocket" })
		responsiveRow(shortcut, 78, { title, info }, button)
		button.Activated:Connect(function()
			closeMenu(function()
				playerGui:SetAttribute("GalaxyHangarRequest", os.clock())
			end)
		end)
	end
	view.update = function(s)
		for _, entry in pairs(rows) do
			local zone = entry.zone
			local unlocked = zone.Price == 0 and not zone.Requires or (s.Zones and s.Zones[zone.Id]) == true
			local previousOk = not zone.Requires or (zone.Requires == "Starter") or (s.Zones and s.Zones[zone.Requires]) == true
			entry.badge.Visible = unlocked
			entry.lock.Visible = not unlocked
			if unlocked then
				entry.requirement.Text = "✔ Liberada"
				entry.requirement.TextColor3 = C.Mint
				Theme.setText(entry.button, "IR ATÉ A ÁREA")
				Theme.setTint(entry.button, Color3.fromHex(zone.Color))
			else
				local parts = { "Nível " .. zone.Level .. (s.Level >= zone.Level and " ✔" or " ✖"),
					Theme.format(zone.Price) .. " Créditos" .. (s.Credits >= zone.Price and " ✔" or " ✖") }
				if zone.Requires and zone.Requires ~= "Starter" then
					for _, other in ipairs(Config.Zones) do
						if other.Id == zone.Requires then
							table.insert(parts, "liberar " .. other.Name .. (previousOk and " ✔" or " ✖"))
						end
					end
				end
				entry.requirement.Text = "Requisitos: " .. table.concat(parts, "  ·  ")
				entry.requirement.TextColor3 = C.Muted
				local ready = previousOk and s.Level >= zone.Level and s.Credits >= zone.Price
				if not zoneConfirm[zone.Id] then
					Theme.setText(entry.button, ready and ("LIBERAR · " .. Theme.compact(zone.Price)) or "BLOQUEADA")
					Theme.setTint(entry.button, ready and C.Mint or C.Gray)
				end
			end
		end
	end
end

-- ----- Loja Premium (Robux) -----
-- Preços vêm do MarketplaceService; nada é concedido aqui. Passes são verificados e
-- produtos concedidos no servidor (ProcessReceipt). Itens com Id 0 ficam indisponíveis.
local priceCache = {}
local function fetchPrice(id, infoType, callback)
	local key = tostring(infoType) .. id
	if priceCache[key] ~= nil then
		callback(priceCache[key])
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			-- GetProductInfoAsync é a versão nova; GetProductInfo continua como alternativa.
			local hasAsync = pcall(function() return MarketplaceService.GetProductInfoAsync end)
			if hasAsync and MarketplaceService.GetProductInfoAsync then
				return MarketplaceService:GetProductInfoAsync(id, infoType)
			end
			return MarketplaceService:GetProductInfo(id, infoType)
		end)
		local price = ok and type(info) == "table" and info.PriceInRobux or false
		if price then priceCache[key] = price end
		callback(price)
	end)
end

local pendingPurchase -- chave do item aguardando a janela do Roblox
local premiumButtons = {}

local function formatDuration(seconds)
	seconds = math.max(0, math.floor(seconds))
	local hours = seconds // 3600
	local minutes = (seconds % 3600) // 60
	if hours > 0 then return string.format("%dh%02d", hours, minutes) end
	return string.format("%d:%02d", minutes, seconds % 60)
end

local function productDescription(product, s)
	if product.Kind == "Fragments" then
		return string.format("+%d Fragmentos Estelares na hora, para as melhorias permanentes da aba Fragmentos da Loja. Não compram ovos.",
			product.Amount)
	end
	local effect = product.Boost == "Mining" and "poder de mineração" or "Créditos ganhos em vendas"
	local active = s and s.Boosts and s.Boosts[product.Boost]
	return string.format("×%d de %s por %d minutos. O tempo corre só enquanto você está no jogo (pausa ao sair) e soma ao comprar de novo (máx. %d h).%s",
		product.Multiplier, effect, product.Duration // 60, Monetization.MaxBoostSeconds // 3600,
		active and ("\nAtivo: " .. formatDuration(active) .. " restantes.") or "")
end

local function premiumRow(body, order, item, isPass)
	local color = Color3.fromHex(item.Color)
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 104)
	Theme.panel(row, color, 16)
	row.Parent = body
	local badge = Theme.badge(row, item.Icon, color, 56)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)
	local name = Theme.title(row, string.upper(item.Name), 17, color:Lerp(C.White, 0.25))
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(76, 6)
	name.Size = UDim2.new(1, -250, 0, 22)
	Theme.fitText(name, 17, 10)
	local detail = Theme.label(row, isPass and item.Benefit or productDescription(item, state), 12, C.Frost)
	detail.Font = Theme.Font.Body
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextWrapped = true
	detail.Position = UDim2.fromOffset(76, 30)
	detail.Size = UDim2.new(1, -250, 0, 66)
	Theme.fitText(detail, 12, 8)
	local price = Theme.title(row, "", 14, C.Gold)
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.new(1, -10, 0, 8)
	price.Size = UDim2.fromOffset(160, 20)
	Theme.fitText(price, 14, 9)
	local button = Theme.action(row, "", color, { Size = UDim2.fromOffset(160, 46), TextSize = 14 })
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -10, 1, -8)
	responsiveRow(row, 104, { name, detail }, button, price)
	local configured = type(item.Id) == "number" and item.Id > 0
	local infoType = isPass and Enum.InfoType.GamePass or Enum.InfoType.Product
	if configured then
		price.Text = "Consultando preço…"
		fetchPrice(item.Id, infoType, function(value)
			if price.Parent then
				price.Text = value and ("R$ " .. Theme.format(value)) or "Preço indisponível"
			end
		end)
	else
		price.Text = "Em breve"
		price.TextColor3 = C.Muted
	end
	button.Activated:Connect(function()
		if not configured then
			notify(item.Name .. " ainda não está disponível neste servidor.", "warning")
			return
		end
		if isPass and state and state.Passes and state.Passes[item.Key] then return end
		if pendingPurchase then
			notify("Conclua a compra aberta antes de iniciar outra.", "warning")
			return
		end
		pendingPurchase = item.Key
		render()
		local ok = pcall(function()
			if isPass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.Id)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.Id)
			end
		end)
		if not ok then
			pendingPurchase = nil
			notify("Não foi possível abrir a compra agora. Tente novamente.", "error")
			render()
		end
	end)
	premiumButtons[item.Key] = { button = button, detail = detail, item = item, isPass = isPass, configured = configured }
end

local function premiumHeader(body, order, text)
	local label = Theme.title(body, text, 15, C.Gold)
	label.LayoutOrder = order
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 0, 22)
	return label
end

local function buildPremium(body)
	table.clear(premiumButtons)
	local intro = sectionWell(body, 0, 58)
	local introText = Theme.label(intro, "Todo o jogo pode ser concluído sem Robux. Estas compras são opcionais, não têm sorteio e mostram exatamente o que entregam. Preços vêm do Roblox.", 13, C.Frost)
	introText.Font = Theme.Font.Body
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(14, 4)
	introText.Size = UDim2.new(1, -28, 1, -8)
	Theme.fitText(introText, 13, 8)
	premiumHeader(body, 1, "PASSES PERMANENTES")
	for index, pass in ipairs(Monetization.GamePasses) do
		premiumRow(body, 1 + index, pass, true)
	end
	premiumHeader(body, 20, "COMPRAS AVULSAS")
	for index, product in ipairs(Monetization.Products) do
		premiumRow(body, 20 + index, product, false)
	end
	view.update = function(s)
		for key, entry in pairs(premiumButtons) do
			local owned = entry.isPass and s.Passes and s.Passes[key]
			if not entry.isPass then entry.detail.Text = productDescription(entry.item, s) end
			if not entry.configured then
				Theme.setText(entry.button, "INDISPONÍVEL")
				Theme.setTint(entry.button, C.Gray)
			elseif owned then
				Theme.setText(entry.button, "✔ ATIVO")
				Theme.setTint(entry.button, C.Mint)
			elseif pendingPurchase == key then
				Theme.setText(entry.button, "AGUARDANDO…")
				Theme.setTint(entry.button, C.Gray)
			else
				Theme.setText(entry.button, "COMPRAR")
				Theme.setTint(entry.button, Color3.fromHex(entry.item.Color))
			end
		end
	end
end

-- A janela do Roblox fechou: só limpa o estado de espera. A concessão é decidida no
-- servidor (passes: verificação de posse; produtos: ProcessReceipt) e avisada por ele.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, _, purchased)
	pendingPurchase = nil
	if not purchased then notify("Compra cancelada. Nada foi cobrado.", "info") end
	render()
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, _, purchased)
	pendingPurchase = nil
	if purchased then
		notify("Pagamento enviado. Aguardando confirmação do servidor…", "info")
	else
		notify("Compra cancelada. Nada foi cobrado.", "info")
	end
	render()
end)

-- ----- Ajustes (salvos no servidor junto com o progresso) -----
-- Envia as preferências com um pequeno atraso: vários toques viram um envio.
local settingsToken = 0
function persistSettings()
	settingsToken += 1
	local token = settingsToken
	task.delay(1.5, function()
		if token ~= settingsToken then return end
		local values = {}
		for _, key in ipairs(Config.ClientSettings) do
			values[key] = playerGui:GetAttribute(key) == true
		end
		remote:FireServer("SaveSettings", values)
	end)
end

local function buildSettings(body)
	local options = {
		{ "Movimento reduzido", "Desliga animações de menus, números e do cenário.", "GalaxyReduceMotion", false, "motion" },
		{ "Sons", "Cliques, golpes e recompensas.", "GalaxyMute", true, "sound" },
		{ "Números de dano", "Mostra o dano de cada golpe acima do minério.", "GalaxyHideDamage", true, "bolt" },
		{ "Placas dos minérios", "Nome, resistência e golpes necessários.", "GalaxyHideOrePlates", true, "gem" },
		{ "Poeira cósmica", "Partículas brilhantes flutuando ao seu redor.", "GalaxyHideDust", true, "sparkle" },
		{ "Guia de objetivo", "Feixe e marcador até o objetivo da missão atual.", "GalaxyHideGuide", true, "pin" },
		{ "Efeitos do cenário", "Galáxia, animações e decoração dos minérios. Desligue em aparelhos lentos.",
			"GalaxyLowGraphics", true, "star" },
	}
	for index, option in ipairs(options) do
		local attribute, inverted = option[3], option[4]
		local current = playerGui:GetAttribute(attribute) == true
		local row = Theme.toggle(body, option[1], option[2], if inverted then not current else current, function(value)
			playerGui:SetAttribute(attribute, if inverted then not value else value)
			persistSettings()
		end, option[5])
		row.LayoutOrder = index
	end
	-- Cosmético do passe Rastro Nebuloso (o servidor só mostra para quem possui o passe).
	if state and state.Passes and state.Passes.NebulaTrail then
		local current = playerGui:GetAttribute("GalaxyHideTrail") == true
		local row = Theme.toggle(body, "Rastro Nebuloso", "Cosmético do passe: rastro atrás do personagem.", not current, function(value)
			playerGui:SetAttribute("GalaxyHideTrail", not value)
			persistSettings()
		end, "sparkle")
		row.LayoutOrder = 14
	end
	-- Venda automática é regra do servidor (liberada por nível), não preferência local.
	if state and state.AutoSellUnlocked then
		local row = Theme.toggle(body, "Venda automática",
			"Vende tudo ao encher a mochila, em qualquer lugar, por " .. math.round(Config.AutoSell.Rate * 100)
			.. "% do valor.", state.AutoSell == true, function(value)
				remote:FireServer("SetAutoSell", value)
			end, "coin")
		row.LayoutOrder = 15
	else
		local lockedRow = sectionWell(body, 15, 56)
		local lock = Theme.badge(lockedRow, "lock", C.Gray, 40)
		lock.AnchorPoint = Vector2.new(0, 0.5)
		lock.Position = UDim2.new(0, 12, 0.5, 0)
		local text = Theme.label(lockedRow, "Venda automática: libera no nível " .. Config.AutoSell.Level
			.. " (vende por " .. math.round(Config.AutoSell.Rate * 100) .. "% do valor).", 13, C.Muted)
		text.Font = Theme.Font.Body
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Position = UDim2.fromOffset(62, 4)
		text.Size = UDim2.new(1, -74, 1, -8)
		Theme.fitText(text, 13, 8)
	end
	local keys = sectionWell(body, 20, 66)
	local text = Theme.label(keys,
		"Atalhos  ·  L Loja  ·  B Mochila  ·  M Missões  ·  G Prêmio  ·  J Áreas  ·  R Renascer  ·  K Premium  ·  P Ajustes\nNo controle, B fecha a janela aberta.  ·  Versão " .. Build.Version, 13, C.Frost)
	text.Font = Theme.Font.Body
	text.Position = UDim2.fromOffset(14, 4)
	text.Size = UDim2.new(1, -28, 1, -8)
	Theme.fitText(text, 13, 9)
end

function render()
	if state and view.update then
		view.update(state)
	end
end

local function clear(parts)
	for _, container in ipairs({ parts.Content, parts.Tabs }) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
	end
	table.clear(view)
end

local function openMenu(name)
	if name == "Loja" then
		-- A loja tem interface própria (Shop.client.luau).
		closeMenu(function()
			playerGui:SetAttribute("GalaxyShopRequest", os.clock())
		end)
		return
	end
	if playerGui:GetAttribute("GalaxyShopOpen") or playerGui:GetAttribute("GalaxyHangarOpen") then return end
	if currentMenu and currentMenu ~= name then
		-- Troca de menu: fecha o atual e abre o pedido em seguida.
		closeMenu(function() openMenu(name) end)
		return
	end
	local parts = getWindow(name)
	if parts.Closing then return end
	local wasOpen = parts.Overlay.Visible
	currentMenu = name
	clear(parts)
	local body = parts.Content
	body.CanvasPosition = Vector2.zero
	local hasTabs = name == "Mochila"
	parts.Tabs.Visible = hasTabs
	body.Position = UDim2.fromOffset(0, hasTabs and 54 or 0)
	body.Size = UDim2.new(1, 0, 1, hasTabs and -54 or 0)
	if hasTabs then
		for index, tab in ipairs({ { "Minérios", "gem" }, { "Pets", "pet" } }) do
			local active = backpackTab == tab[1]
			local button = Theme.action(parts.Tabs, string.upper(tab[1]), active and C.Cyan or C.Plum,
				{ Size = UDim2.new(0.5, -5, 1, 0), Icon = tab[2], TextSize = 19 })
			button.Position = UDim2.new((index - 1) * 0.5, index == 1 and 0 or 5, 0, 0)
			button.Activated:Connect(function()
				if backpackTab ~= tab[1] then
					backpackTab = tab[1]
					openMenu("Mochila")
				end
			end)
		end
		if backpackTab == "Minérios" then buildOres(body) else buildPets(body) end
	elseif name == "Missões" then
		buildMissions(body)
	elseif name == "Renascer" then
		buildRebirth(body)
	elseif name == "Prêmio" then
		buildDaily(body)
	elseif name == "Configurações" then
		buildSettings(body)
	elseif name == "Áreas" then
		buildZones(body)
	elseif name == "Premium" then
		buildPremium(body)
	end
	render()
	if not wasOpen then
		playerGui:SetAttribute("GalaxyMenuOpen", true)
		Theme.openWindow(parts)
	end
	if isGamepad() then
		task.defer(function()
			local first = parts.Tabs:FindFirstChildWhichIsA("TextButton") or body:FindFirstChildWhichIsA("TextButton", true)
			if first then GuiService.SelectedObject = first end
		end)
	end
end

local function toggleMenu(name)
	if currentMenu == name and windows[name] and windows[name].Overlay.Visible then
		closeMenu()
	else
		openMenu(name)
	end
end

goalButton.Activated:Connect(function()
	if goalMode == "full" then
		locate("SaleStation", "Counter", "a Estação de Venda")
	else
		-- Abre a loja já na aba do item da meta.
		local categories = { Egg = "Pets", Tool = "Tools", Backpack = "Backpacks" }
		playerGui:SetAttribute("GalaxyShopCategory", goalKind and categories[goalKind] or nil)
		toggleMenu("Loja")
	end
end)

local buttons = {}
local alertDots = {}
for index, entry in ipairs({
	{ "shop", "Loja", C.Gold, "L" },
	{ "pack", "Mochila", C.Cyan, "B" },
	{ "mission", "Missões", C.Violet, "M" },
	{ "gift", "Prêmio", C.Gold, "G" },
	{ "pin", "Áreas", C.Cyan, "J" },
	{ "rebirth", "Renascer", C.Pink, "R" },
	{ "star", "Premium", C.Gold, "K" },
	{ "settings", "Ajustes", C.Mint, "P" },
}) do
	local target = entry[2] == "Ajustes" and "Configurações" or entry[2]
	local button = Theme.navigationAction(navigation, entry[2], entry[1], entry[3], entry[4])
	button.LayoutOrder = index
	button.Activated:Connect(function() toggleMenu(target) end)
	buttons[index] = button
	-- Selo de aviso ("!") no canto: algo novo para fazer nesse menu.
	local dot = Theme.title(button, "!", 14, C.White)
	dot.Name = "AlertDot"
	dot.BackgroundColor3 = C.Red
	dot.AnchorPoint = Vector2.new(0, 0)
	dot.Position = UDim2.new(0, -6, 0, -6)
	dot.Size = UDim2.fromOffset(22, 22)
	dot.ZIndex = 11
	dot.Visible = false
	Theme.round(dot, 11)
	Theme.stroke(dot, C.Ink, 2)
	alertDots[target] = dot
end

-- Pulso contínuo e discreto dos selos visíveis.
task.spawn(function()
	while true do
		task.wait(1.2)
		for _, dot in pairs(alertDots) do
			if dot.Visible then Theme.pop(dot, 0.25) end
		end
	end
end)

-- Outros scripts pedem um menu com o atributo GalaxyMenuRequest = "Nome#marca".
playerGui:GetAttributeChangedSignal("GalaxyMenuRequest"):Connect(function()
	local request = tostring(playerGui:GetAttribute("GalaxyMenuRequest") or "")
	local name = request:match("^([^#]+)")
	if name and windowStyles[name] and not playerGui:GetAttribute("GalaxyShopOpen")
		and not playerGui:GetAttribute("GalaxyHangarOpen") then
		openMenu(name)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	-- B do controle fecha a janela mesmo quando a navegação de interface já usou a tecla.
	if input.KeyCode == Enum.KeyCode.ButtonB and currentMenu then
		closeMenu()
		return
	end
	if processed or UserInputService:GetFocusedTextBox() then return end
	-- Janelas próprias (loja e hangar) bloqueiam os atalhos da HUD.
	if playerGui:GetAttribute("GalaxyShopOpen") or playerGui:GetAttribute("GalaxyHangarOpen") then return end
	local shortcuts = {
		[Enum.KeyCode.L] = "Loja",
		[Enum.KeyCode.B] = "Mochila",
		[Enum.KeyCode.M] = "Missões",
		[Enum.KeyCode.P] = "Configurações",
		[Enum.KeyCode.R] = "Renascer",
		[Enum.KeyCode.G] = "Prêmio",
		[Enum.KeyCode.J] = "Áreas",
		[Enum.KeyCode.K] = "Premium",
	}
	local target = shortcuts[input.KeyCode]
	-- Sem menu da HUD aberto, a própria loja trata a tecla L.
	if target == "Loja" and not currentMenu then return end
	if target then toggleMenu(target) end
end)

-- ---------- Layout responsivo ----------
local wideLayout = true
local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	wideLayout = wide
	navigation.AnchorPoint = wide and Vector2.new(0, 0.5) or Vector2.new(0.5, 0)
	navigation.Position = wide and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0.5, 0, 0, 74)
	local rows = math.ceil(#buttons / 2)
	navigation.Size = wide and UDim2.fromOffset(182, rows * 86 + (rows - 1) * 10) or UDim2.new(1, -24, 0, 60)
	navGrid.CellSize = wide and UDim2.fromOffset(86, 86) or UDim2.new(1 / #buttons, -8, 1, 0)
	navGrid.CellPadding = UDim2.fromOffset(10, 10)
	for _, button in ipairs(buttons) do
		local hint = button:FindFirstChild("KeyHint")
		if hint then hint.Visible = wide and not UserInputService.TouchEnabled end
		local face = button:FindFirstChild("Face")
		local icon = face and face:FindFirstChild("Illustration")
		local iconScale = icon and icon:FindFirstChild("IconScale")
		if iconScale then iconScale.Scale = wide and 1.45 or 0.95 end
	end
	-- Tela larga: centralizado sob as moedas. Estreita: à esquerda, sob a navegação,
	-- para não cobrir o rastreador de missão (metade direita em celular deitado).
	boostBar.AnchorPoint = wide and Vector2.new(0.5, 0) or Vector2.new(0, 0)
	boostBar.Position = wide and UDim2.new(0.5, 0, 0, 70) or UDim2.new(0, 12, 0, 140)
	boostBar.Size = wide and UDim2.fromOffset(350, 26) or UDim2.new(0.5, -20, 0, 26)
	boostLayout.HorizontalAlignment = wide and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left
	for _, entry in pairs(boostChips) do
		entry.label.Size = UDim2.fromOffset(wide and 170 or 128, 26)
		Theme.fitText(entry.label, 13, 8)
	end
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	-- Em telas estreitas as notificações passam por cima da navegação (somem em 3 s
	-- e não bloqueiam toques), em vez de cair sobre o painel de mineração.
	toasts.Position = wide and UDim2.new(0.5, 0, 0, 108) or UDim2.new(0.5, 0, 0, 74)
	toasts.Size = UDim2.new(1, -40, 0, 160)
	local toastLimit = toasts:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", toasts)
	toastLimit.MaxSize = Vector2.new(400, 160)

	-- Cartão de meta: completo à direita (tela larga) ou compacto no topo.
	goalCard.AnchorPoint = wide and Vector2.new(1, 0.5) or Vector2.new(0.5, 0)
	-- Celular deitado: o alerta ocupa o lugar do rastreador de missão (metade direita).
	local split = not wide and size.X >= 560
	goalCard.Position = wide and UDim2.new(1, -14, 0.5, 30) or split and UDim2.new(0.75, 0, 0, 136)
		or UDim2.new(0.5, 0, 0, 176)
	goalCard.Size = wide and UDim2.fromOffset(250, 178) or split and UDim2.new(0.5, -16, 0, 50)
		or UDim2.new(1, -24, 0, 62)
	goalDetail.Visible = not split
	local cardLimit = goalCard:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", goalCard)
	cardLimit.MaxSize = Vector2.new(wide and 250 or 420, 178)
	goalHeader.Visible = wide
	goalButton.Visible = wide
	goalHeader.Position = UDim2.fromOffset(14, 8)
	goalHeader.Size = UDim2.new(1, -28, 0, 18)
	goalBadgeHolder.Position = wide and UDim2.fromOffset(12, 30) or split and UDim2.fromOffset(4, -1)
		or UDim2.fromOffset(6, 5)
	local left = wide and 74 or 62
	goalName.Position = UDim2.fromOffset(left, wide and 32 or split and 4 or 6)
	goalName.Size = UDim2.new(1, -(left + 10), 0, 22)
	goalDetail.Position = UDim2.fromOffset(left, wide and 54 or 26)
	goalDetail.Size = UDim2.new(1, -(left + 10), 0, 14)
	goalTrack.Position = wide and UDim2.fromOffset(14, 90) or UDim2.fromOffset(left, split and 28 or 42)
	goalTrack.Size = wide and UDim2.new(1, -28, 0, 20) or UDim2.new(1, -(left + 12), 0, 14)
	goalButton.AnchorPoint = Vector2.new(0.5, 1)
	goalButton.Position = UDim2.new(0.5, 0, 1, -12)

	-- Pílulas: ícones menores em telas estreitas.
	local compact = currencies.AbsoluteSize.X < 470
	currencyLayout.Padding = UDim.new(0, compact and 18 or 24)
	for _, entry in ipairs(pills) do
		local badgeSize = compact and 44 or 56
		entry.badge.Size = UDim2.fromOffset(badgeSize, badgeSize)
		entry.badge.Position = UDim2.new(0, compact and -14 or -18, 0.5, 0)
		local icon = entry.badge:FindFirstChild("Illustration")
		local scale = icon and icon:FindFirstChildOfClass("UIScale")
		if scale then scale.Scale = (badgeSize * 0.72) / 32 end
		local inset = compact and 34 or 44
		entry.caption.Position = UDim2.fromOffset(inset, 5)
		entry.caption.Size = UDim2.new(1, -(inset + 8), 0, 12)
		entry.value.Position = UDim2.fromOffset(inset, 16)
		entry.value.Size = UDim2.new(1, -(inset + 8), 0, 26)
		if entry.track then
			entry.track.Position = UDim2.new(0, inset, 1, -11)
			entry.track.Size = UDim2.new(1, -(inset + 14), 0, 7)
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
currencies:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local function updateGoal(s)
	local full = s.Weight >= s.Capacity
	local goal = nextGoal(s)
	local key
	if full then
		goalMode = "full"
		key = "full"
		goalHeader.Text = "MOCHILA CHEIA!"
		goalHeader.TextColor3 = C.Red
		goalName.Text = "Hora de vender!"
		goalDetail.Text = "Leve os minérios à Estação de Venda"
		goalAmount.Text = Theme.format(s.Weight) .. " / " .. Theme.format(s.Capacity)
		goalFill.BackgroundColor3 = C.Red
		goalFill.Size = UDim2.fromScale(1, 1)
		goalStroke.Color = C.Red
		Theme.setText(goalButton, "IR VENDER")
		Theme.setTint(goalButton, C.Red)
	elseif goal then
		goalMode = "goal"
		goalKind = goal.Kind
		key = goal.Id
		goalHeader.Text = "PRÓXIMA META"
		goalHeader.TextColor3 = C.Gold
		goalName.Text = goal.Name
		goalDetail.Text = goal.Detail
		local ratio = math.clamp(s.Credits / goal.Price, 0, 1)
		goalAmount.Text = ratio >= 1 and "PRONTO PARA COMPRAR!"
			or ("✦ " .. Theme.compact(s.Credits) .. " / " .. Theme.compact(goal.Price))
		goalFill.BackgroundColor3 = ratio >= 1 and C.Mint or C.Gold
		Theme.tween(goalFill, Theme.Motion.Enter, { Size = UDim2.fromScale(ratio, 1) })
		goalStroke.Color = ratio >= 1 and C.Mint or C.Gold
		Theme.setText(goalButton, ratio >= 1 and "COMPRAR AGORA" or "ABRIR LOJA")
		Theme.setTint(goalButton, ratio >= 1 and C.Mint or C.Gold)
	else
		goalMode = "goal"
		key = "done"
		goalHeader.Text = "COLEÇÃO COMPLETA"
		goalName.Text = "Tudo comprado!"
		goalDetail.Text = "Você é uma lenda de Terra Nova"
		goalAmount.Text = "100%"
		goalFill.Size = UDim2.fromScale(1, 1)
		goalFill.BackgroundColor3 = C.Gold
	end
	if key ~= goalBadgeKey then
		goalBadgeKey = key
		if goalBadge then goalBadge:Destroy() end
		local kind = full and "pack" or goal and goal.Icon or "star"
		local color = full and C.Red or goal and goal.Color or C.Gold
		goalBadge = Theme.badge(goalBadgeHolder, kind, color, 52)
		Theme.pop(goalCard, 0.06)
	end
	-- Em telas estreitas o cartão só aparece quando a mochila enche.
	goalCard.Visible = wideLayout or full
end

-- ---------- Boas-vindas (depois da tela de carregamento) ----------
task.spawn(function()
	local waited = 0
	while playerGui:FindFirstChild("GalaxyLoading") and waited < 20 do
		waited += task.wait(0.2)
	end
	local title = Theme.title(stage, "TERRA NOVA", 64, C.Gold)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.3)
	title.Size = UDim2.new(1, -40, 0, 74)
	Theme.fitText(title, 64, 26)
	local subtitle = Theme.title(stage, "Planeta inicial  ·  Galáxia de Asterion", 22, C.Cyan)
	subtitle.AnchorPoint = Vector2.new(0.5, 0)
	subtitle.Position = UDim2.new(0.5, 0, 0.3, 40)
	subtitle.Size = UDim2.new(1, -40, 0, 28)
	Theme.fitText(subtitle, 22, 12)
	local scale = Instance.new("UIScale")
	scale.Parent = title
	if not Theme.reducedMotion(title) then
		scale.Scale = 0.4
		TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(3.5, function()
		local fade = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, label in ipairs({ title, subtitle }) do
			Theme.tween(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		Debris:AddItem(title, 1.4)
		Debris:AddItem(subtitle, 1.4)
	end)
end)

-- ---------- Tutorial curto (só para perfis novos, uma vez) ----------
local tutorialShown = false
local function showTutorial()
	if tutorialShown then return end
	tutorialShown = true
	local card = Instance.new("Frame")
	card.Name = "Tutorial"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.55)
	card.Size = UDim2.new(0.9, 0, 0, 300)
	Theme.panel(card, C.Cyan, 22)
	card.Parent = stage
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(520, 300)
	limit.Parent = card
	local header = Theme.title(card, "COMO JOGAR", 22, C.Cyan)
	header.Position = UDim2.fromOffset(16, 10)
	header.Size = UDim2.new(1, -32, 0, 28)
	local steps = {
		{ "gem", "Clique ou toque nos minérios do Campo Inicial (ao norte) para minerar." },
		{ "coin", "Mochila cheia? Leve a carga à Estação de Venda (sudeste) e receba Créditos." },
		{ "shop", "Na Loja Orion (oeste), compre ferramentas e mochilas melhores." },
		{ "egg", "Pets no OVNI e novas áreas no menu Áreas aumentam seus ganhos." },
	}
	for index, step in ipairs(steps) do
		local badge = Theme.badge(card, step[1], C.Cyan, 40)
		badge.Position = UDim2.fromOffset(16, 40 + (index - 1) * 50)
		local text = Theme.label(card, step[2], 14, C.Frost)
		text.Font = Theme.Font.Body
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.Position = UDim2.fromOffset(66, 40 + (index - 1) * 50)
		text.Size = UDim2.new(1, -82, 0, 40)
		Theme.fitText(text, 14, 9)
	end
	local ok = Theme.action(card, "ENTENDI", C.Mint, { Size = UDim2.fromOffset(180, 46), TextSize = 17 })
	ok.AnchorPoint = Vector2.new(0.5, 1)
	ok.Position = UDim2.new(0.5, 0, 1, -10)
	ok.Activated:Connect(function() card:Destroy() end)
	Theme.pop(card, 0.08)
	task.delay(40, function() if card.Parent then card:Destroy() end end)
end

-- ---------- Abertura de ovos (gacha) ----------
-- O resultado já vem sorteado do servidor; aqui só a apresentação:
-- os ovos tremem, racham num clarão e revelam os pets com a cor da raridade.
-- Funciona para 1 ou 3 ovos (lado a lado).
local function findEgg(id)
	for _, egg in ipairs(Config.Eggs) do
		if egg.Id == id then return egg end
	end
	return nil
end

local hatching = false
local hatchQueue = {}
local playHatch

local function slotX(index, count)
	if count == 1 then return 0.5 end
	return 0.5 + (index - (count + 1) / 2) * 0.3
end

local function buildShell(holder, egg, x, size)
	local eggColor = Color3.fromHex(egg.Color)
	local shell = Instance.new("Frame")
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.fromScale(x, 0.42)
	shell.Size = UDim2.fromOffset(size, size * 1.27)
	shell.BackgroundColor3 = C.White
	shell.BorderSizePixel = 0
	shell.ZIndex = 3
	Theme.round(shell, 999)
	Theme.stroke(shell, C.Ink, 5)
	Theme.gradient(shell, eggColor:Lerp(C.White, 0.45), eggColor:Lerp(C.Ink, 0.45))
	shell.Parent = holder
	for _, spot in ipairs({ { 0.3, 0.35, 0.23 }, { 0.68, 0.55, 0.17 }, { 0.4, 0.75, 0.13 } }) do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(spot[1], spot[2])
		dot.Size = UDim2.fromOffset(size * spot[3], size * spot[3])
		dot.BackgroundColor3 = eggColor:Lerp(C.White, 0.7)
		dot.BackgroundTransparency = 0.25
		dot.BorderSizePixel = 0
		dot.ZIndex = 4
		Theme.round(dot, 99)
		dot.Parent = shell
	end
	return shell
end

-- Revela um pet no lugar do ovo; `size` reduz tudo quando são 3.
local function revealOne(holder, hatch, x, size)
	local pet = findPet(hatch.PetId)
	if not pet then return end
	local color = Color3.fromHex(pet.Color)
	local rarityColor = Color3.fromHex(Config.Rarities[pet.Rarity] or "#FFFFFF")
	local scale = size / 150
	Theme.rays(holder, { Color = rarityColor, Alt = color, Length = 380 * scale, Width = 26 * scale, Count = 10,
		Position = UDim2.fromScale(x, 0.42), Transparency = hatch.Duplicate and 0.78 or 0.45 })
	local portrait = Theme.badge(holder, ArtStyle.petIcon(pet.Look), color, size)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.Position = UDim2.fromScale(x, 0.42)
	portrait.ZIndex = 3
	Theme.pop(portrait, 0.5)
	local function line(text, textSize, textColor, y, height, background)
		local label = Theme.title(holder, text, textSize, background and C.Ink or textColor)
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(x, 0, 0.42, y)
		label.Size = UDim2.fromOffset(math.max(size * 2.6, 150), height)
		label.ZIndex = 4
		Theme.fitText(label, textSize, 9)
		if background then
			label.TextStrokeTransparency = 1
			label.BackgroundColor3 = background
			label.Size = UDim2.fromOffset(size * 0.85, height)
			Theme.round(label, height // 2)
			Theme.stroke(label, C.Ink, 3)
		end
		return label
	end
	local top = size * 0.56
	line(string.upper(pet.Rarity), 18 * scale + 4, C.Ink, top, 26 * scale + 4, rarityColor)
	line(pet.Name, 44 * scale + 6, color:Lerp(C.White, 0.35), top + 32 * scale + 4, 48 * scale + 6)
	local detail = hatch.Duplicate and ("REPETIDO · +" .. Theme.format(hatch.Refund) .. " ✦")
		or ("NOVO! · +" .. math.round(pet.Bonus * 100) .. "% de poder")
	line(detail, 20 * scale + 4, hatch.Duplicate and C.Muted or C.Gold, top + 82 * scale + 8, 24 * scale + 6)
	if hatch.Pity then
		line("GARANTIA DE RARO", 14 * scale + 4, C.Ink, -size * 0.75, 22 * scale + 4, C.Gold)
	end
end

function playHatch(list)
	if hatching then
		table.insert(hatchQueue, list)
		return
	end
	local egg = findEgg(list[1] and list[1].Egg)
	if not egg then return end
	hatching = true
	local count = #list
	local size = count == 1 and 150 or 104
	local holder = Instance.new("Frame")
	holder.Name = "Hatch"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.45)
	holder.Size = UDim2.fromOffset(count == 1 and 440 or 720, 440)
	holder.BackgroundTransparency = 1
	holder.Parent = stage
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(count == 1 and 440 or 720, 440)
	limit.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local function finish()
		local function done()
			holder:Destroy()
			hatching = false
			local nextList = table.remove(hatchQueue, 1)
			if nextList then playHatch(nextList) end
		end
		if Theme.reducedMotion(holder) then
			done()
			return
		end
		local out = TweenService:Create(scale, Theme.Motion.Exit, { Scale = 0 })
		out.Completed:Once(done)
		out:Play()
	end

	local function revealAll()
		local best = 0
		for index, hatch in ipairs(list) do
			local pet = findPet(hatch.PetId)
			local rank = pet and ({ ["Comum"] = 1, ["Incomum"] = 2, ["Raro"] = 3, ["Épico"] = 4, ["Lendário"] = 5 })[pet.Rarity] or 1
			if not hatch.Duplicate then best = math.max(best, rank) end
			-- Com 3 ovos, um pequeno atraso entre cada revelação dá suspense.
			task.delay((index - 1) * (count > 1 and 0.35 or 0), function()
				if holder.Parent then revealOne(holder, hatch, slotX(index, count), size) end
			end)
		end
		Sound.play("reward", best >= 3 and 1.5 or best > 0 and 1.25 or 1)
		if best > 0 then Theme.confetti(stage, best >= 3 and 90 or 50) end
		task.delay(2.6 + (count - 1) * 0.35, finish)
	end

	if Theme.reducedMotion(holder) then
		revealAll()
		return
	end

	local shells = {}
	for index = 1, count do
		table.insert(shells, buildShell(holder, egg, slotX(index, count), size))
	end
	local label = Theme.title(holder, (count > 1 and (count .. "× ") or "") .. egg.Name, 26, C.White)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0.42, size * 0.75)
	label.Size = UDim2.fromOffset(400, 30)
	scale.Scale = 0.3
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- Tremidas cada vez mais fortes, depois o clarão.
	task.spawn(function()
		task.wait(0.4)
		for step = 1, 6 do
			local angle = (step % 2 == 0 and -1 or 1) * (6 + step * 3)
			Sound.play("hit", 0.8 + step * 0.08)
			for index, shell in ipairs(shells) do
				TweenService:Create(shell, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					{ Rotation = angle * (index % 2 == 0 and -1 or 1) }):Play()
			end
			task.wait(0.16 - step * 0.012)
		end
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = C.White
		flash.BorderSizePixel = 0
		flash.ZIndex = 40
		flash.Parent = stage
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(flash, 0.55)
		for _, shell in ipairs(shells) do shell:Destroy() end
		label:Destroy()
		revealAll()
	end)
end

-- ---------- Moedas voando até o contador (vendas) ----------
local function coinBurst(amount)
	if Theme.reducedMotion(stage) then return end
	local target = creditsPill.badge.AbsolutePosition + creditsPill.badge.AbsoluteSize / 2
	local origin = stage.AbsoluteSize * Vector2.new(0.5, 0.72)
	for index = 1, amount do
		local coin = Theme.badge(stage, "coin", C.Gold, 30)
		coin.AnchorPoint = Vector2.new(0.5, 0.5)
		coin.ZIndex = 30
		coin.Position = UDim2.fromOffset(origin.X, origin.Y)
		-- Espalha num leque e depois voa para o contador.
		local spread = Vector2.new(math.random(-140, 140), math.random(-90, 40))
		local out = TweenService:Create(coin, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(origin.X + spread.X, origin.Y + spread.Y),
		})
		local fly = TweenService:Create(coin, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In,
			0, false, index * 0.03), {
			Position = UDim2.fromOffset(target.X, target.Y),
			Size = UDim2.fromOffset(16, 16),
		})
		out.Completed:Once(function() fly:Play() end)
		fly.Completed:Once(function()
			coin:Destroy()
			if index == amount then Theme.pop(creditsPill.frame, 0.15) end
		end)
		out:Play()
		Debris:AddItem(coin, 2)
	end
end

-- ---------- Estado vindo do servidor ----------
local displayedCredits = Instance.new("NumberValue")
displayedCredits.Changed:Connect(function(value)
	creditsPill.value.Text = Theme.compact(math.floor(value + 0.5))
end)
local creditsTween
local fullPulse
local cargoRatio
local lastCredits

local function setFill(fill, ratio)
	Theme.tween(fill, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1),
	})
end

-- ---------- Avisos de "algo novo" ----------
-- Itens melhores que cabem no saldo (ferramentas e mochilas ainda não obtidas).
local function affordableUpgrades(s)
	local list = {}
	for _, goal in ipairs(goals) do
		if goal.Price <= s.Credits then
			if goal.Kind == "Tool" and not s.OwnedUpgrades[goal.Id] and goal.Power > s.ToolPower then
				table.insert(list, goal)
			elseif goal.Kind == "Backpack" and not s.OwnedBackpacks[goal.Id] then
				table.insert(list, goal)
			elseif goal.Kind == "Egg" and next(s.OwnedPets) == nil then
				table.insert(list, goal)
			end
		end
	end
	return list
end

local announced = {}
local alertsReady = false
local function updateAlerts(s)
	local upgrades = affordableUpgrades(s)
	-- Também avisa quando há Fragmentos para uma melhoria permanente.
	local perkReady = false
	for _, perk in ipairs(Config.Perks) do
		local cost = perk.Costs[((s.Perks and s.Perks[perk.Id]) or 0) + 1]
		if cost and s.Fragments >= cost then perkReady = true end
	end
	alertDots["Loja"].Visible = #upgrades > 0 or perkReady
	alertDots["Renascer"].Visible = s.RebirthCost ~= nil and s.Credits >= s.RebirthCost
	alertDots["Mochila"].Visible = s.Weight >= s.Capacity
	alertDots["Prêmio"].Visible = s.DailyAvailable == true
	alertDots["Missões"].Visible = false
	local zoneReady = false
	for _, zone in ipairs(Config.Zones) do
		if zone.Price > 0 and not (s.Zones and s.Zones[zone.Id]) and s.Level >= zone.Level and s.Credits >= zone.Price
			and (not zone.Requires or zone.Requires == "Starter" or (s.Zones and s.Zones[zone.Requires])) then
			zoneReady = true
		end
	end
	alertDots["Áreas"].Visible = zoneReady
	alertDots["Premium"].Visible = false
	-- Anuncia uma vez por sessão cada item que passa a caber no saldo
	-- (na primeira mensagem só registra, para não encher a tela ao entrar).
	local fresh
	for _, goal in ipairs(upgrades) do
		if not announced[goal.Id] then
			announced[goal.Id] = true
			fresh = fresh or goal
		end
	end
	if fresh and alertsReady then
		notify("Já dá para comprar: " .. fresh.Name .. "! Abra a Loja (L).", "success")
	end
	alertsReady = true
end

local dailyPrompted = false
local settingsApplied = false
ClientState.Subscribe(function(snapshot)
	-- Prêmio diário: abre sozinho uma vez por sessão, depois da vinheta de entrada.
	if not dailyPrompted and snapshot.DailyAvailable then
		dailyPrompted = true
		task.delay(6, function()
			if state and state.DailyAvailable and not currentMenu and not playerGui:GetAttribute("GalaxyMenuOpen")
				and not stage:FindFirstChild("Tutorial") then
				openMenu("Prêmio")
			end
		end)
	end
	if snapshot.DailyClaim then
		Theme.confetti(stage, 60)
		Sound.play("reward", 1.3)
	end
	local previous = state
	state = snapshot
	if not previous and snapshot.MissionIndex == 1 and snapshot.Xp == 0 then
		task.delay(5, showTutorial) -- depois da vinheta TERRA NOVA
	end
	-- Primeira mensagem: aplica as preferências salvas (só chaves conhecidas).
	if not settingsApplied and snapshot.Settings then
		settingsApplied = true
		for _, key in ipairs(Config.ClientSettings) do
			if snapshot.Settings[key] ~= nil then
				playerGui:SetAttribute(key, snapshot.Settings[key] == true)
			end
		end
	end

	-- Créditos: contagem animada e "+N" flutuante nos ganhos.
	if lastCredits == nil or Theme.reducedMotion(gui) then
		if creditsTween then creditsTween:Cancel() end
		displayedCredits.Value = snapshot.Credits
		creditsPill.value.Text = Theme.compact(snapshot.Credits)
	elseif snapshot.Credits ~= lastCredits then
		if creditsTween then creditsTween:Cancel() end
		creditsTween = TweenService:Create(displayedCredits, Theme.Motion.Count, { Value = snapshot.Credits })
		creditsTween:Play()
		Theme.pop(creditsPill.frame, 0.12)
		local delta = snapshot.Credits - lastCredits
		floatFrom(creditsPill, (delta > 0 and "+" or "") .. Theme.format(delta), delta > 0 and C.Gold or C.Red)
		if delta > 0 then Sound.play("reward") end
		if delta > 0 and snapshot.Tone == "sale" then coinBurst(math.clamp(delta // 20, 6, 18)) end
	end
	lastCredits = snapshot.Credits

	-- Carga: medidor, aviso de mochila cheia e coletas.
	local full = snapshot.Weight >= snapshot.Capacity
	cargoPill.value.Text = Theme.compact(snapshot.Weight) .. "/" .. Theme.compact(snapshot.Capacity)
	cargoPill.value.TextColor3 = full and C.Red or C.White
	cargoPill.caption.Text = full and "CARGA · CHEIA!" or "CARGA"
	cargoPill.caption.TextColor3 = full and C.Red or C.Cyan:Lerp(C.White, 0.2)
	local ratio = snapshot.Capacity > 0 and snapshot.Weight / snapshot.Capacity or 0
	if ratio ~= cargoRatio then
		cargoRatio = ratio
		setFill(cargoFill, ratio)
	end
	cargoFill.BackgroundColor3 = full and C.Red or ratio >= 0.8 and C.Amber or C.Cyan
	if full and not fullPulse and not Theme.reducedMotion(gui) then
		fullPulse = TweenService:Create(cargoStroke,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Color = C.Red })
		fullPulse:Play()
	elseif not full and fullPulse then
		fullPulse:Cancel()
		fullPulse = nil
		cargoStroke.Color = C.Cyan
	end
	if previous then
		for _, entry in ipairs(oreList) do
			local gained = (snapshot.Items[entry.id] or 0) - (previous.Items[entry.id] or 0)
			if gained > 0 then
				floatFrom(cargoPill, "+" .. gained .. " " .. entry.ore.Name, entry.color:Lerp(C.White, 0.2))
				Theme.pop(cargoPill.frame, 0.07)
			end
		end
	end

	-- Poder: valor total e progresso do treino até o limite da mochila.
	powerPill.value.Text = Theme.format(snapshot.Power)
	local maxed = snapshot.TrainingPower >= snapshot.PowerCap
	powerPill.caption.Text = string.format("PODER · TREINO +%d/%d", snapshot.TrainingPower, snapshot.PowerCap)
	setFill(trainingFill, maxed and 1 or snapshot.TrainingClicks / Config.TrainingClicksPerPoint)
	trainingFill.BackgroundColor3 = maxed and C.Gold or C.Violet
	if previous and snapshot.Power > previous.Power then
		Theme.pop(powerPill.frame, 0.14)
	end

	table.clear(boostRemaining)
	for kind, left in pairs(snapshot.Boosts or {}) do boostRemaining[kind] = left end
	paintBoosts()

	playerGui:SetAttribute("GalaxyToolName", snapshot.ToolName)
	-- Poder atual para as placas dos minérios (apresentação; o servidor calcula o dano).
	playerGui:SetAttribute("GalaxyPower", snapshot.Power)
	updateGoal(snapshot)
	updateAlerts(snapshot)

	-- Notificações: coletas já aparecem no contador; a loja mostra as próprias mensagens.
	if snapshot.Hatches and #snapshot.Hatches > 0 then
		playHatch(snapshot.Hatches)
	elseif snapshot.Message and snapshot.Tone ~= "pickup" and not playerGui:GetAttribute("GalaxyShopOpen") then
		notify(snapshot.Message, snapshot.Tone)
	end
	render()
end)
-- O pedido do estado inicial (com novas tentativas) fica em ClientState.
