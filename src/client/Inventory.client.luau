-- HUD principal v6 "Companhia de Mineração Orion": painel de instrumentos
-- (Créditos, carga, poder), teclado de menus, próxima compra, avisos, janelas
-- (Mochila, Missões, Ajustes...) e celebrações. Só apresenta e pede ações:
-- saldo, carga, poder e posse continuam decididos pelo servidor.
-- Linguagem visual: chapas opacas com contorno fino e sombra sólida embaixo;
-- cartões grafite com texto giz; etiquetas cor osso com texto tinta; laranja só
-- para a ação principal e mostarda só para Créditos e recompensas.
local Theme = require(script.Parent.VisualTheme)
local Sound = require(script.Parent.Sound)
local ArtStyle = require(script.Parent.ArtStyle)
local Portrait = require(script.Parent.Portrait)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local StarterGui = game:GetService("StarterGui")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetShips = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetShips"))
local PetFusion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetFusion"))
local Monetization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monetization"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local RankingView = require(script.Parent:WaitForChild("RankingView"))
local rankingData = ReplicatedStorage:WaitForChild("LeaderboardData")
local Build = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Build"))
local remote = ClientState.Remote
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local C = Theme.Color
local persistSettings -- definida na seção de Ajustes
local render -- definida depois dos construtores de janela

-- ---------- Paleta (chaves do Theme, com a cor da direção de arte como reserva) ----------
local function pick(key, hex)
	local value = C[key]
	return typeof(value) == "Color3" and value or Color3.fromHex(hex)
end
-- Plum já existiu como azul-escuro de fundo: só vale se for o tom claro de "raro".
local function pickLight(key, hex)
	local value = C[key]
	if typeof(value) == "Color3" and value.R + value.G + value.B > 0.8 then return value end
	return Color3.fromHex(hex)
end
local CHARCOAL = pick("Charcoal", "#1F2326") -- fundo de painel
local GRAPHITE = pick("Graphite", "#2C3236") -- cartões
local BONE = pick("Bone", "#E9E1CF") -- etiquetas
local INK = C.Ink -- texto sobre claro
local CHALK = pick("Chalk", "#F2EDE3") -- texto sobre escuro
local DUST = pick("Dust", "#A39E92") -- texto secundário
local ORANGE = pick("Orange", "#F26B1D") -- ação principal
local MUSTARD = pick("Mustard", "#E8B42C") -- Créditos e recompensas
local MOSS = pick("Moss", "#6BA34A") -- positivo
local TEAL = pick("Teal", "#2F7F86") -- informação e navegação
local BRICK = pick("Brick", "#C2412D") -- perigo, bloqueado
local PLUM = pickLight("Plum", "#7A4E9A") -- raro, premium
local STEEL = pick("SteelGray", "#5C6166") -- indisponível (decorativo)
local SHADOW = pick("Shadow", "#121416") -- contorno e sombra sólida
local EMPTY = CHARCOAL:Lerp(GRAPHITE, 0.35) -- cartão vazio ou já usado
local MONO = Theme.Font.Mono or Enum.Font.RobotoMono -- números de instrumento
local DISPLAY = Theme.Font.Display
local BODY = Theme.Font.Body

-- ---------- Peças básicas ----------
local function outline(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or SHADOW
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca: o próprio Frame é a sombra sólida e a "Plate" (ZIndex 0, abaixo
-- do conteúdo) é a face, 3 px mais curta. Não usar em TextLabel/TextButton.
local function plate(frame, color, lip, radius)
	lip = lip or 3
	radius = radius or 4
	frame.BackgroundColor3 = SHADOW
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0
	Theme.round(frame, radius)
	local stroke = outline(frame, SHADOW, 1)
	local face = Instance.new("Frame")
	face.Name = "Plate"
	face.BackgroundColor3 = color
	face.BorderSizePixel = 0
	face.Size = UDim2.new(1, 0, 1, -lip)
	face.ZIndex = 0
	Theme.round(face, radius)
	face.Parent = frame
	return face, stroke
end

-- Cartão padrão das listas: grafite com texto giz.
local function card(frame)
	return plate(frame, GRAPHITE, 3, 4)
end

-- Texto chapado (sem contorno), na fonte pedida.
local function text(parent, value, size, color, font)
	local label = Theme.label(parent, value, size, color or CHALK)
	label.Font = font or BODY
	label.TextStrokeTransparency = 1
	return label
end

-- Etiqueta curta (carimbo): fundo sólido, texto tinta.
local function stamp(parent, value, background, size)
	local label = text(parent, value, size or 11, INK, DISPLAY)
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = background or BONE
	Theme.round(label, 3)
	outline(label, SHADOW, 1)
	return label
end

local function credits(value)
	return Theme.compact(value) .. " Cr"
end

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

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
		table.insert(goals, { Kind = "Backpack", Id = backpack.Id, Name = backpack.Name, Price = backpack.Price, Capacity = backpack.Capacity,
			Icon = "pack", Color = Color3.fromHex(backpack.Color), Detail = "Mochila, carga " .. Theme.compact(backpack.Capacity) })
	end
end
for id, upgrade in pairs(Config.Upgrades) do
	table.insert(goals, { Kind = "Tool", Id = id, Name = upgrade.Name, Price = upgrade.Price, Power = upgrade.Power,
		Icon = ArtStyle.ToolIcon[ArtStyle.toolFamily(upgrade.Name)],
		Color = upgrade.Color and Color3.fromHex(upgrade.Color) or ORANGE, Detail = "Ferramenta, poder " .. Theme.compact(upgrade.Power) })
end
-- O primeiro ovo é meta até o jogador ter um pet (depois, ovos são opcionais).
do
	local egg = Config.Eggs[1]
	table.insert(goals, { Kind = "Egg", Id = egg.Id, Name = egg.Name, Price = egg.Price, Icon = "egg",
		Color = Color3.fromHex(egg.Color), Detail = "Ovo, primeiro pet garantido" })
end
table.sort(goals, function(a, b) return a.Price < b.Price end)

local function bestCapacity(s)
	local best = 0
	for _, backpack in ipairs(Config.Backpacks) do
		if s.OwnedBackpacks[backpack.Id] then best = math.max(best, backpack.Capacity) end
	end
	return best
end

-- Compra que mais ajuda agora: o ganho (ferramenta vale mais que mochila) dividido
-- pelo que ainda falta juntar. Com vários itens no saldo, ganha o mais forte.
local FIRST_PET_GAIN, BACKPACK_WEIGHT = 0.6, 0.45
local function toolFactor(level) return 1 + level * Config.Reinforce.Bonus end
-- O reforço da ferramenta em uso entra na conta como qualquer compra.
local function reinforceGoal(s)
	if not s.ReinforceCost then return nil end
	return { Kind = "Reinforce", Id = "Reinforce" .. s.ToolId .. s.ToolLevel, Name = "Reforço +" .. s.ToolLevel + 1, Price = s.ReinforceCost,
		Icon = ArtStyle.ToolIcon[ArtStyle.toolFamily(s.ToolName)], Portrait = s.ToolId, Color = MUSTARD,
		Detail = s.ToolName .. ", poder +" .. math.round((s.ToolLevel + 1) * Config.Reinforce.Bonus * 100) .. "%" }
end
local function nextGoal(s)
	local best, bestScore
	local function consider(goal, gain)
		local score = gain / (math.max(goal.Price - s.Credits, 0) + goal.Price * 0.05 + s.Credits * 0.1 + 1)
		if not best or score > bestScore then best, bestScore = goal, score end
	end
	local power = s.ToolPower * toolFactor(s.ToolLevel) + s.TrainingPower
	local reinforce = reinforceGoal(s)
	-- Na missão do reforço o cartão ensina o reforço, e não outra compra.
	local mission = Config.Missions[s.MissionIndex]
	if reinforce and mission and mission.Kind == "Reinforce" then return reinforce end
	if reinforce then consider(reinforce, math.log((s.ToolPower * toolFactor(s.ToolLevel + 1) + s.TrainingPower) / math.max(power, 1))) end
	for _, goal in ipairs(goals) do
		local owned
		if goal.Kind == "Backpack" then
			-- Mochila menor que a melhor já comprada não é meta de ninguém.
			owned = s.OwnedBackpacks[goal.Id] or goal.Capacity <= bestCapacity(s)
		elseif goal.Kind == "Egg" then
			owned = next(s.OwnedPets) ~= nil
		else
			owned = s.OwnedUpgrades[goal.Id] or goal.Power <= s.ToolPower
		end
		if not owned then
			local gain = goal.Kind == "Egg" and FIRST_PET_GAIN
				or goal.Kind == "Backpack" and BACKPACK_WEIGHT * math.log(goal.Capacity / math.max(bestCapacity(s), 1))
				or math.log((goal.Power + s.TrainingPower) / math.max(power, 1))
			consider(goal, gain)
		end
	end
	return best
end

local function isGamepad()
	return UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
end

-- ---------- Painel de instrumentos (canto superior) ----------
-- Uma chapa só, dividida em três mostradores: Créditos, carga e poder.
local currencies = Instance.new("Frame")
currencies.Name = "Currencies"
plate(currencies, CHARCOAL, 3, 5)
currencies.Parent = gui
local currencyLimit = Instance.new("UISizeConstraint")
currencyLimit.MaxSize = Vector2.new(640, 60)
currencyLimit.Parent = currencies
local gaugeRow = Instance.new("Frame")
gaugeRow.Name = "Gauges"
gaugeRow.BackgroundTransparency = 1
gaugeRow.Size = UDim2.new(1, 0, 1, -3)
gaugeRow.Parent = currencies
local currencyLayout = Instance.new("UIListLayout")
currencyLayout.FillDirection = Enum.FillDirection.Horizontal
currencyLayout.SortOrder = Enum.SortOrder.LayoutOrder
currencyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
currencyLayout.Parent = gaugeRow

local pills = {}
local function pill(order, name, accent, kind, width, valueColor)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(width, 0, 1, 0)
	frame.Parent = gaugeRow
	if order > 1 then
		-- Divisória riscada entre mostradores.
		local divider = Instance.new("Frame")
		divider.BackgroundColor3 = SHADOW
		divider.BorderSizePixel = 0
		divider.Position = UDim2.new(0, 0, 0, 8)
		divider.Size = UDim2.new(0, 2, 1, -16)
		divider.Parent = frame
	end
	local badge = Theme.badge(frame, kind, accent, 32)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)
	local caption = text(frame, name, 12, DUST, DISPLAY)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.Position = UDim2.fromOffset(50, 6)
	caption.Size = UDim2.new(1, -58, 0, 14)
	Theme.fitText(caption, 12, 8)
	local value = text(frame, "...", 24, valueColor or CHALK, MONO)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Position = UDim2.fromOffset(50, 20)
	value.Size = UDim2.new(1, -58, 0, 28)
	Theme.fitText(value, 24, 10)
	local entry = { frame = frame, badge = badge, caption = caption, value = value, accent = accent,
		valueColor = valueColor or CHALK }
	table.insert(pills, entry)
	return entry
end

-- Medidor de instrumento sob o número (barra segmentada do Theme).
local function pillMeter(entry, color)
	local track = Instance.new("Frame")
	track.Parent = entry.frame
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	Theme.meter(track, fill)
	entry.track = track
	return fill
end

local creditsPill = pill(1, "Créditos", MUSTARD, "coin", 0.4, MUSTARD)
local cargoPill = pill(2, "Carga", TEAL, "pack", 0.33)
local powerPill = pill(3, "Poder", ORANGE, "bolt", 0.27)
local cargoFill = pillMeter(cargoPill, TEAL)
local trainingFill = pillMeter(powerPill, DUST)

-- ---------- Teclado de menus ----------
local navigation = Instance.new("Frame")
navigation.Name = "Navigation"
plate(navigation, CHARCOAL, 3, 5)
navigation.Parent = gui
local navKeys = Instance.new("Frame")
navKeys.Name = "Keys"
navKeys.BackgroundTransparency = 1
navKeys.Parent = navigation
local navGrid = Instance.new("UIGridLayout")
navGrid.SortOrder = Enum.SortOrder.LayoutOrder
navGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
navGrid.VerticalAlignment = Enum.VerticalAlignment.Center
navGrid.Parent = navKeys

-- ---------- Próxima compra ----------
local goalCard = Instance.new("Frame")
goalCard.Name = "NextGoal"
local _, goalStroke = plate(goalCard, CHARCOAL, 3, 5)
goalCard.Visible = false
goalCard.Parent = gui
local goalBadgeHolder = Instance.new("Frame")
goalBadgeHolder.BackgroundTransparency = 1
goalBadgeHolder.Size = UDim2.fromOffset(48, 48)
goalBadgeHolder.Parent = goalCard
local goalName = text(goalCard, "", 17, CHALK, DISPLAY)
goalName.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(goalName, 17, 9)
local goalDetail = text(goalCard, "", 12, DUST)
goalDetail.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(goalDetail, 12, 8)
local goalTrack = Instance.new("Frame")
goalTrack.Parent = goalCard
local goalFill = Instance.new("Frame")
goalFill.BackgroundColor3 = MUSTARD
goalFill.Size = UDim2.fromScale(0, 1)
goalFill.Parent = goalTrack
Theme.meter(goalTrack, goalFill)
local goalAmount = text(goalTrack, "", 12, CHALK, MONO)
goalAmount.TextStrokeColor3 = SHADOW
goalAmount.TextStrokeTransparency = 0
goalAmount.Size = UDim2.fromScale(1, 1)
goalAmount.ZIndex = 3
local goalButton = Theme.action(goalCard, "Comprar", ORANGE, { Size = UDim2.new(1, -66, 0, 26), TextSize = 14 })
goalButton.ZIndex = 5
goalButton.Visible = false
-- O cartão inteiro responde ao toque; o botão só aparece quando há algo a fazer.
local goalTap = Instance.new("TextButton")
goalTap.Name = "Tap"
goalTap.Text = ""
goalTap.BackgroundTransparency = 1
goalTap.Size = UDim2.fromScale(1, 1)
goalTap.ZIndex = 4
goalTap.Parent = goalCard
local goalBadge
local goalBadgeKey
local goalMode = "goal"
local goalKind, goalEgg -- tipo do item da meta atual (Egg, Tool, Backpack, Reinforce) e, se for ovo, qual

-- ---------- Notificações empilhadas ----------
local toasts = Instance.new("Frame")
toasts.Name = "Toasts"
toasts.BackgroundTransparency = 1
toasts.ZIndex = 20
toasts.Parent = gui
local toastLayout = Instance.new("UIListLayout")
toastLayout.Padding = UDim.new(0, 8)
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
		local chip = Instance.new("Frame")
		chip.Name = product.Boost
		chip.LayoutOrder = index
		chip.Size = UDim2.fromOffset(160, 28)
		chip.Visible = false
		plate(chip, CHARCOAL, 2, 4)
		chip.Parent = boostBar
		local stripe = Instance.new("Frame")
		stripe.BackgroundColor3 = product.Boost == "Mining" and ORANGE or MUSTARD
		stripe.BorderSizePixel = 0
		stripe.Size = UDim2.new(0, 6, 1, -2)
		stripe.Parent = chip
		Theme.round(stripe, 3)
		local label = text(chip, "", 13, CHALK, MONO)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.fromOffset(14, 0)
		label.Size = UDim2.new(1, -20, 1, -2)
		Theme.fitText(label, 13, 8)
		boostChips[product.Boost] = { chip = chip, label = label, product = product }
	end
end
local function paintBoosts()
	local any = false
	for kind, entry in pairs(boostChips) do
		local left = boostRemaining[kind]
		local active = left ~= nil and left > 0
		entry.chip.Visible = active
		if active then
			any = true
			local minutes, seconds = math.floor(left) // 60, math.floor(left) % 60
			local label = entry.product.Boost == "Mining" and "mineração" or "venda"
			entry.label.Text = string.format("x%d %s %d:%02d", entry.product.Multiplier, label, minutes, seconds)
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

-- Cor da faixa lateral e ícone de cada tipo de aviso.
local tones = {
	success = { MOSS, "star" },
	error = { BRICK, "lock" },
	warning = { ORANGE, "pin" },
	sale = { MUSTARD, "coin" },
	power = { ORANGE, "bolt" },
	pet = { PLUM, "pet" },
	info = { TEAL, "robot" },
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
	-- Treino e venda já aparecem no painel de cima (número que sobe, moedas voando).
	if tone == "power" or tone == "sale" and (message:match("^Venda") or message:match("^Veio dourado")) then return end
	local style = tones[tone] or tones.info
	-- Números longos do servidor viram "88.000" ou "1,2 bi".
	message = message:gsub("%d%d%d%d+", function(digits) return Theme.compact(tonumber(digits)) end)
	toastOrder += 1
	local toast = Instance.new("Frame")
	toast.Name = "Toast"
	toast.LayoutOrder = toastOrder
	toast.Size = UDim2.new(1, -16, 0, 48)
	plate(toast, CHARCOAL, 3, 4)
	toast.Parent = toasts
	local stripe = Instance.new("Frame")
	stripe.BackgroundColor3 = style[1]
	stripe.BorderSizePixel = 0
	stripe.Size = UDim2.new(0, 6, 1, -3)
	stripe.Parent = toast
	Theme.round(stripe, 3)
	local badge = Theme.badge(toast, style[2], style[1], 28)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 16, 0.5, -1)
	local line = text(toast, message, 15, CHALK, Theme.Font.Label)
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.Position = UDim2.fromOffset(52, 4)
	line.Size = UDim2.new(1, -60, 1, -11)
	Theme.fitText(line, 15, 9)
	local scale = Instance.new("UIScale")
	scale.Parent = toast
	if not Theme.reducedMotion(toast) then
		scale.Scale = 0.85
		TweenService:Create(scale, Theme.Motion.Enter, { Scale = 1 }):Play()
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

-- Número que desce e some a partir de um mostrador (ganhos e coletas).
local function floatFrom(entry, value, color)
	local label = Theme.title(entry.frame, value, 17, color)
	label.Font = MONO
	label.TextStrokeColor3 = SHADOW
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 1, 4)
	label.Size = UDim2.new(1.5, 0, 0, 22)
	label.ZIndex = 8
	if Theme.reducedMotion(label) then
		Debris:AddItem(label, 1.2)
		return
	end
	TweenService:Create(label, Theme.Motion.Float, {
		Position = UDim2.new(0.5, 0, 1, 30),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(label, 1)
end

-- ---------- Janelas de menu ----------
-- Cada janela tem uma etiqueta numerada, como ficha de almoxarifado.
local windowStyles = {
	["Mochila"] = { Title = "Mochila", Accent = TEAL, Icon = "pack" },
	["Missões"] = { Title = "Missões", Accent = TEAL, Icon = "mission" },
	["Configurações"] = { Title = "Ajustes", Accent = STEEL, Icon = "settings" },
	["Renascer"] = { Title = "Renascer", Accent = PLUM, Icon = "rebirth" },
	["Prêmio"] = { Title = "Prêmio diário", Accent = MUSTARD, Icon = "gift" },
	["Áreas"] = { Title = "Áreas de mineração", Accent = TEAL, Icon = "pin" },
	["Premium"] = { Title = "Loja premium", Accent = PLUM, Icon = "star" },
	["Top 50"] = { Title = "Top 50 global", Accent = MUSTARD, Icon = "trophy" },
}
local windows = {}
local state
local currentMenu
local view = {}
local marker
local backpackTab = "Minérios"
local rankingTab = 1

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
		MaxSize = Vector2.new(664, 464), ZIndex = 5, Accent = style.Accent, Icon = style.Icon,
	})
	local tabsBar = Instance.new("Frame")
	tabsBar.Name = "Tabs"
	tabsBar.BackgroundTransparency = 1
	tabsBar.Size = UDim2.new(1, 0, 0, 46)
	tabsBar.ZIndex = 1
	tabsBar.Parent = parts.Body
	local tabsLayout = Instance.new("UIListLayout")
	tabsLayout.FillDirection = Enum.FillDirection.Horizontal
	tabsLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	tabsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabsLayout.Padding = UDim.new(0, 8)
	tabsLayout.Parent = tabsBar
	-- Linha do fichário: a aba ativa tem a mesma cor e parece "colada" nela.
	local tabRule = Instance.new("Frame")
	tabRule.Name = "TabRule"
	tabRule.BackgroundColor3 = GRAPHITE
	tabRule.BorderSizePixel = 0
	tabRule.Position = UDim2.fromOffset(0, 44)
	tabRule.Size = UDim2.new(1, 0, 0, 2)
	tabRule.ZIndex = 2
	tabRule.Parent = parts.Body
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.CanvasSize = UDim2.new()
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollBarThickness = 6
	content.ScrollBarImageColor3 = DUST
	content.Parent = parts.Body
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 0)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = content
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = content
	parts.Tabs = tabsBar
	parts.TabRule = tabRule
	parts.Content = content
	parts.Close.Activated:Connect(function() closeMenu() end)
	parts.Overlay.Activated:Connect(function() closeMenu() end)
	windows[name] = parts
	return parts
end

-- Aba de fichário: a ativa é mais alta, grafite e tem filete laranja no topo.
local function fileTab(parent, order, label, active, onPick)
	local tab = Instance.new("TextButton")
	tab.Name = label
	tab.LayoutOrder = order
	tab.Text = ""
	tab.AutoButtonColor = false
	tab.BorderSizePixel = 0
	tab.BackgroundColor3 = active and GRAPHITE or CHARCOAL:Lerp(SHADOW, 0.45)
	tab.Size = UDim2.new(0.5, -4, 0, active and 44 or 38)
	Theme.round(tab, 4)
	outline(tab, SHADOW, 1)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(200, 44)
	limit.Parent = tab
	if active then
		local strip = Instance.new("Frame")
		strip.BackgroundColor3 = ORANGE
		strip.BorderSizePixel = 0
		strip.Size = UDim2.new(1, 0, 0, 3)
		strip.Parent = tab
	end
	local caption = text(tab, label, 17, active and CHALK or DUST, DISPLAY)
	caption.Position = UDim2.fromOffset(8, 4)
	caption.Size = UDim2.new(1, -16, 1, -6)
	Theme.fitText(caption, 17, 10)
	tab.Activated:Connect(function()
		Sound.play("click")
		onPick()
	end)
	tab.Parent = parent
	return tab
end

local function locatePart(target, label, quiet)
	if not target then
		notify("Terminal longe demais. Chegue mais perto e tente de novo.", "warning")
		return
	end
	if marker then marker:Destroy() end
	local highlight = Instance.new("Highlight")
	highlight.Adornee = target
	highlight.FillColor = ORANGE
	highlight.OutlineColor = BONE
	highlight.FillTransparency = 0.6
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = target
	marker = highlight
	Debris:AddItem(highlight, 18)
	-- A linha do guia troca de destino até o jogador chegar.
	local guide = Players.LocalPlayer:FindFirstChild("GalaxyGuideTarget")
	if guide and target:IsA("BasePart") then
		guide:SetAttribute("Label", (label:gsub("^%l", string.upper)))
		guide.Value = target
	end
	closeMenu()
	if not quiet then notify("Siga a linha laranja até " .. label .. ".", "warning") end
end

local function locate(groupName, partName, label, quiet)
	-- Em outro planeta, a venda aponta para o balcão dali.
	local planet = ArtStyle.planet(Players.LocalPlayer:GetAttribute("CurrentPlanet"))
	if groupName == "SaleStation" and planet and planet.Id ~= "TerraNova" then
		local planets = workspace:FindFirstChild("Planets")
		local model = planets and planets:FindFirstChild(planet.Id)
		local group = model and model:FindFirstChild(groupName)
		local target = group and group:FindFirstChild(partName)
		if target then
			locatePart(target, "o terminal de venda de " .. planet.Name, quiet)
			return
		end
	end
	local world = workspace:FindFirstChild("TerraNova")
	local group = world and world:FindFirstChild(groupName)
	-- Venda: se um posto da mina estiver mais perto que a Estação, vai a ele.
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local posts = groupName == "SaleStation" and world and world:FindFirstChild("SalePosts")
	if root and posts then
		local best = group and group:FindFirstChild(partName)
		for _, post in ipairs(posts:GetChildren()) do
			local counter = post:FindFirstChild("Counter")
			if counter and (not best or (counter.Position - root.Position).Magnitude < (best.Position - root.Position).Magnitude) then
				best, label = counter, "o posto da mina"
			end
		end
		locatePart(best, label, quiet)
		return
	end
	locatePart(group and group:FindFirstChild(partName), label, quiet)
end

-- Caminho até o OVNI que vende um ovo. Se ele fica em outro mundo, primeiro a nave; ao
-- chegar lá, a linha continua até o OVNI.
local locateEgg
do
	local pending
	function locateEgg(egg, quiet)
		local here = Players.LocalPlayer:GetAttribute("CurrentPlanet") or "TerraNova"
		pending = nil
		if PetShips.world(egg) == here then
			locatePart(PetShips.terminal(workspace, egg), "o " .. PetShips.ship(Config, egg).Name, quiet)
			return
		end
		local model = PetShips.model(workspace, here)
		local hangar = model and model:FindFirstChild("Hangar")
		locatePart(hangar and hangar:FindFirstChild("Terminal") or model and model:FindFirstChild("ShipTerminal"),
			"a nave: o ovo fica no " .. PetShips.place(Config, egg), quiet)
		pending = egg
	end
	Players.LocalPlayer:GetAttributeChangedSignal("CurrentPlanet"):Connect(function()
		local egg = pending
		if egg and PetShips.world(egg) == Players.LocalPlayer:GetAttribute("CurrentPlanet") then
			task.delay(1.5, function() if pending == egg then locateEgg(egg) end end)
		end
	end)
end

-- Construtores de conteúdo (recebem o ScrollingFrame da janela).
local function sectionWell(body, order, height)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, height)
	card(frame)
	frame.Parent = body
	return frame
end

-- Título de seção: etiqueta curta + filete.
local function sectionHeader(body, order, value)
	local holder = Instance.new("Frame")
	holder.LayoutOrder = order
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 24)
	holder.Parent = body
	local label = text(holder, value, 15, DUST, DISPLAY)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 1, -4)
	local rule = Instance.new("Frame")
	rule.BackgroundColor3 = GRAPHITE
	rule.BorderSizePixel = 0
	rule.AnchorPoint = Vector2.new(0, 1)
	rule.Position = UDim2.fromScale(0, 1)
	rule.Size = UDim2.new(1, 0, 0, 2)
	rule.Parent = holder
	return label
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
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = holder
	return holder
end

local function wideAction(body, order, value, kind, tint, callback)
	local button = Theme.action(body, value, tint, { Size = UDim2.new(1, 0, 0, 48), Icon = kind, TextSize = 18 })
	button.LayoutOrder = order
	button.Activated:Connect(callback)
	return button
end

local function statBox(parent, order, caption, kind, accent, valueColor)
	local box = Instance.new("Frame")
	box.LayoutOrder = order
	box.Size = UDim2.new(1 / 3, -6, 1, 0)
	card(box)
	box.Parent = parent
	local badge = Theme.badge(box, kind, accent, 36)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 8, 0.5, -1)
	local cap = text(box, caption, 12, DUST, DISPLAY)
	cap.TextXAlignment = Enum.TextXAlignment.Left
	cap.Position = UDim2.fromOffset(52, 8)
	cap.Size = UDim2.new(1, -60, 0, 14)
	Theme.fitText(cap, 12, 8)
	local value = text(box, "...", 20, valueColor or CHALK, MONO)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Position = UDim2.fromOffset(52, 24)
	value.Size = UDim2.new(1, -60, 0, 32)
	Theme.fitText(value, 20, 9)
	return value, cap
end

-- Uma faixa por mundo com a grade de cartões embaixo; o mundo atual abre a lista.
local function worldGrids(body, order, list, planetOf, cell, make)
	local notes = {}
	for index, section in ipairs(ArtStyle.byWorld(list, planetOf, Players.LocalPlayer:GetAttribute("CurrentPlanet") or "TerraNova")) do
		local planet = section.planet
		local banner, note = Theme.worldBanner(body, planet.Name, ArtStyle.planetIcon(planet.Id), Color3.fromHex(planet.Color))
		banner.LayoutOrder = order + index * 2
		local holder = gridHolder(body, order + index * 2 + 1, cell)
		for position, entry in ipairs(section.list) do make(holder, position, entry, planet) end
		table.insert(notes, { label = note, list = section.list, here = section.here })
	end
	return notes
end

-- Bancada de reforço: a ferramenta da mão, os anéis que ela já tem e o próximo.
local function forgeRow(body, order)
	local row = Instance.new("Frame")
	row.Name = "Forge"
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 84)
	card(row)
	row.Parent = body
	local picture = Instance.new("Frame")
	picture.BackgroundTransparency = 1
	picture.Position = UDim2.fromOffset(12, 11)
	picture.Size = UDim2.fromOffset(56, 56)
	picture.Parent = row
	local name = text(row, "", 17, CHALK, DISPLAY)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(80, 8)
	name.Size = UDim2.new(1, -262, 0, 22)
	Theme.fitText(name, 17, 9)
	local rings, setRings = Theme.pips(row, 11, #Config.Reinforce.Costs)
	rings.Position = UDim2.fromOffset(80, 33)
	local detail = text(row, "", 13, DUST)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.Position = UDim2.fromOffset(80, 54)
	detail.Size = UDim2.new(1, -262, 0, 18)
	Theme.fitText(detail, 13, 8)
	local price = text(row, "", 14, MUSTARD, MONO)
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.new(1, -10, 0, 6)
	price.Size = UDim2.fromOffset(160, 20)
	Theme.fitText(price, 14, 8)
	local button = Theme.action(row, "Reforçar", ORANGE, { Size = UDim2.fromOffset(160, 44), TextSize = 16 })
	button.Name = "Reinforce"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -10, 1, -10)
	button.Activated:Connect(function()
		if state and state.ReinforceCost then remote:FireServer("Reinforce") end
	end)
	-- Tela estreita: o botão desce para uma linha só dele.
	local function fit()
		local narrow = row.AbsoluteSize.X > 0 and row.AbsoluteSize.X < 440
		row.Size = UDim2.new(1, 0, 0, narrow and 138 or 84)
		name.Size = UDim2.new(1, narrow and -92 or -262, 0, 22)
		detail.Size = UDim2.new(1, narrow and -92 or -262, 0, 18)
		button.Size = narrow and UDim2.new(1, -20, 0, 44) or UDim2.fromOffset(160, 44)
		price.Position = narrow and UDim2.new(1, -10, 0, 30) or UDim2.new(1, -10, 0, 6)
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	local shown
	return function(s)
		local maximum, bonus = #Config.Reinforce.Costs, Config.Reinforce.Bonus
		if shown ~= s.ToolId then
			shown = s.ToolId
			picture:ClearAllChildren()
			Portrait.show(picture, "Tool", s.ToolId, { Size = 56, Color = MUSTARD })
		end
		name.Text = s.ToolName .. (s.ToolLevel > 0 and " +" .. s.ToolLevel or "")
		setRings(s.ToolLevel)
		local open = s.Zones[Config.Reinforce.Zone] == true
		detail.Text = not open and "Reforço abre no Abismo do Oeste"
			or not Config.Upgrades[s.ToolId] and "Compre uma ferramenta na loja"
			or s.ToolLevel >= maximum and "No máximo: poder +" .. math.round(maximum * bonus * 100) .. "%"
			or string.format("Poder +%d%%, vai a +%d%%", math.round(s.ToolLevel * bonus * 100), math.round((s.ToolLevel + 1) * bonus * 100))
		price.Text = s.ReinforceCost and credits(s.ReinforceCost) or ""
		local ready = s.ReinforceCost ~= nil and s.Credits >= s.ReinforceCost
		Theme.setText(button, s.ReinforceCost and "Reforçar" or s.ToolLevel >= maximum and "Completa" or "Fechado")
		Theme.setTint(button, ready and ORANGE or C.Gray)
	end
end

-- ----- Mochila: Minérios -----
local function buildOres(body)
	local summary = Instance.new("Frame")
	summary.LayoutOrder = 1
	summary.BackgroundTransparency = 1
	summary.Size = UDim2.new(1, 0, 0, 64)
	summary.Parent = body
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = summary
	local cargoValue, cargoCaption = statBox(summary, 1, "Carga", "pack", TEAL)
	local worthValue = statBox(summary, 2, "Vale na venda", "coin", MUSTARD, MUSTARD)
	local gearValue = statBox(summary, 3, "Ferramenta", "drill", ORANGE)

	local slots = {}
	local notes = worldGrids(body, 10, oreList, function(entry) return ArtStyle.orePlanet(entry.id) end, UDim2.fromOffset(112, 136), function(holder, index, entry)
		local slot = Instance.new("Frame")
		slot.Name = entry.id
		slot.LayoutOrder = index
		local face = card(slot)
		slot.Parent = holder
		local badge = Theme.badge(slot, ArtStyle.oreIcon(entry.id), entry.color, 48)
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = UDim2.new(0.5, 0, 0, 8)
		local count = stamp(slot, "", BONE, 13)
		count.Font = MONO
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.new(1, -6, 0, 6)
		count.Size = UDim2.fromOffset(40, 18)
		count.ZIndex = 4
		local name = text(slot, entry.ore.Name, 14, CHALK, DISPLAY)
		name.Position = UDim2.fromOffset(4, 60)
		name.Size = UDim2.new(1, -8, 0, 28)
		Theme.fitText(name, 14, 8)
		local price = text(slot, Theme.compact(entry.ore.Value) .. " Cr/un", 12, MUSTARD, MONO)
		price.Position = UDim2.fromOffset(4, 90)
		price.Size = UDim2.new(1, -8, 0, 16)
		Theme.fitText(price, 12, 8)
		local weight = text(slot, "Peso " .. entry.ore.Weight, 11, DUST)
		weight.Position = UDim2.fromOffset(4, 108)
		weight.Size = UDim2.new(1, -8, 0, 16)
		slots[entry.id] = { frame = slot, face = face, count = count, badge = badge, name = name }
	end)
	wideAction(body, 2, "Ir vender", "pin", TEAL, function()
		locate("SaleStation", "Counter", "a Estação de Venda")
	end)
	local updateForge = forgeRow(body, 3)

	view.update = function(s)
		cargoValue.Text = Theme.compact(s.Weight) .. "/" .. Theme.compact(s.Capacity)
		cargoValue.TextColor3 = s.Full and BRICK or CHALK
		cargoCaption.Text = s.BackpackName or "Carga"
		local worth = 0
		for _, entry in ipairs(oreList) do
			local amount = s.Items[entry.id] or 0
			worth += amount * entry.ore.Value
			local slot = slots[entry.id]
			slot.count.Visible = amount > 0
			slot.count.Text = "x" .. Theme.compact(amount)
			slot.face.BackgroundColor3 = amount > 0 and GRAPHITE or EMPTY
			slot.name.TextColor3 = amount > 0 and CHALK or DUST
			slot.badge.BackgroundTransparency = amount > 0 and 0 or 0.5
		end
		for _, note in ipairs(notes) do
			local amount = 0
			for _, entry in ipairs(note.list) do amount += s.Items[entry.id] or 0 end
			note.label.Text = amount > 0 and Theme.compact(amount) .. " na carga" or note.here and "você está aqui" or "vazio"
		end
		worthValue.Text = credits(worth)
		gearValue.Text = s.ToolName
		updateForge(s)
	end
end

-- ----- Mochila: Pets -----
local function buildPets(body)
	local intro = sectionWell(body, 1, 64)
	local introText = text(intro, "", 14, CHALK)
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(16, 4)
	introText.Size = UDim2.new(1, -200, 1, -11)
	Theme.fitText(introText, 14, 9)
	-- Atalho: equipa o pet com maior bônus entre os obtidos.
	local best = Theme.action(intro, "Equipar os melhores", ORANGE, { Size = UDim2.fromOffset(168, 40), Icon = "star", TextSize = 14 })
	best.AnchorPoint = Vector2.new(1, 0.5)
	best.Position = UDim2.new(1, -8, 0.5, -2)
	best.Activated:Connect(function()
		if not state then return end
		remote:FireServer("EquipBestPets")
	end)

	local cards = {}
	local notes = worldGrids(body, 10, Config.Pets, function(pet) return pet.Planet end, UDim2.fromOffset(150, 200), function(holder, index, pet)
		local color = Color3.fromHex(pet.Color)
		local petCard = Instance.new("Frame")
		petCard.Name = pet.Id
		petCard.LayoutOrder = index
		local face, edge = card(petCard)
		-- Moldura da raridade: fundo tingido que escurece para baixo.
		local rarityColor = Color3.fromHex(Config.Rarities[pet.Rarity] or "#E9E1CF")
		face.BackgroundColor3 = GRAPHITE:Lerp(rarityColor, 0.42)
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(130, 130, 145)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(105, 105, 120)) })
		shade.Parent = face
		petCard.Parent = holder
		local portrait, look = Portrait.show(petCard, "Pet", pet.Id, { Size = 76, Color = color })
		portrait.AnchorPoint = Vector2.new(0.5, 0)
		portrait.Position = UDim2.new(0.5, 0, 0, 12)
		portrait.ZIndex = 2
		-- Ainda não obtido: silhueta do bicho com um cadeado pequeno no canto.
		local locked = Theme.badge(petCard, "lock", STEEL, 26)
		locked.AnchorPoint = Vector2.new(0.5, 0.5)
		locked.Position = UDim2.new(0.5, 34, 0, 82)
		locked.ZIndex = 3
		local name = text(petCard, pet.Name, 18, CHALK, DISPLAY)
		name.Position = UDim2.fromOffset(4, 88)
		name.Size = UDim2.new(1, -8, 0, 24)
		Theme.fitText(name, 18, 10)
		local bonus = text(petCard, "+" .. math.round(pet.Bonus * 100) .. "% de poder", 13, MOSS, MONO)
		bonus.Position = UDim2.fromOffset(4, 110)
		bonus.Size = UDim2.new(1, -8, 0, 16)
		local stars, setStars = Theme.pips(petCard, 8, Config.PetFusion.Copies)
		stars.AnchorPoint = Vector2.new(0.5, 0)
		stars.Position = UDim2.new(0.5, 0, 0, 128)
		local rarity = stamp(petCard, Theme.upper(pet.Rarity), rarityColor, 10)
		rarity.Position = UDim2.fromOffset(6, 6)
		rarity.Size = UDim2.fromOffset(72, 16)
		rarity.ZIndex = 4
		Theme.fitText(rarity, 10, 7) -- "LENDÁRIO" é o rótulo mais longo
		local inUse = stamp(petCard, "EM USO", ORANGE, 10)
		inUse.AnchorPoint = Vector2.new(1, 0)
		inUse.Position = UDim2.new(1, -6, 0, 6)
		inUse.Size = UDim2.fromOffset(52, 16)
		inUse.ZIndex = 4
		inUse.Visible = false
		-- Já tem os repetidos: falta só levar à máquina.
		local ready = stamp(petCard, "DÁ PARA FUNDIR", MUSTARD, 10)
		ready.AnchorPoint = Vector2.new(0.5, 0)
		ready.Position = UDim2.new(0.5, 0, 0, 127)
		ready.Size = UDim2.fromOffset(104, 16)
		ready.ZIndex = 5
		ready.Visible = false
		local button = Theme.action(petCard, "", ORANGE, { Size = UDim2.new(1, -16, 0, 40), TextSize = 15 })
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(0.5, 0, 1, -11)
		button.Activated:Connect(function()
			if not state then return end
			if not state.OwnedPets[pet.Id] then
				-- Diz o ovo, o OVNI e o mundo; mostra o caminho se o mundo já está liberado.
				local egg, chance = PetShips.best(Config, pet.Id)
				local open = not egg.Zone or state.Zones[egg.Zone]
				if open then locateEgg(egg, true) end
				notify(pet.Name .. ": " .. chance .. "% no " .. egg.Name .. ", " .. PetShips.place(Config, egg) .. "."
					.. (open and "" or " Libere esse mundo no Hangar."), "warning")
			elseif table.find(state.EquippedPets or {}, pet.Id) then
				remote:FireServer("UnequipPet", pet.Id)
			else
				remote:FireServer("EquipPet", pet.Id)
			end
		end)
		cards[pet.Id] = { pet = pet, look = look, locked = locked, button = button, edge = edge, name = name, inUse = inUse, bonus = bonus, stars = stars, setStars = setStars, ready = ready,
			rim = rarityColor:Lerp(SHADOW, 0.35) }
		if pet.Rarity == "Secreto" then
			-- Secreto: brilho que dá a volta na moldura.
			local shine = Instance.new("UIGradient")
			shine.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5FA8")), ColorSequenceKeypoint.new(0.35, Color3.fromHex("#FFD84A")),
				ColorSequenceKeypoint.new(0.65, Color3.fromHex("#6FE3FF")), ColorSequenceKeypoint.new(1, Color3.fromHex("#FF5FA8")) })
			shine.Parent = edge
			cards[pet.Id].rim, cards[pet.Id].secret = Color3.new(1, 1, 1), true
			if not playerGui:GetAttribute("GalaxyReduceMotion") then
				TweenService:Create(shine, TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()
			end
		end
	end)
	-- Os dois lugares do mapa que servem aos pets, lado a lado.
	local paths = Instance.new("Frame")
	paths.LayoutOrder = 2
	paths.BackgroundTransparency = 1
	paths.Size = UDim2.new(1, 0, 0, 48)
	paths.Parent = body
	local function path(side, value, kind, tint, callback)
		local button = Theme.action(paths, value, tint, { Size = UDim2.new(0.5, -4, 1, 0), Icon = kind, TextSize = 16 })
		button.Position = UDim2.new(side * 0.5, side * 4, 0, 0)
		button.Activated:Connect(callback)
	end
	path(0, "Ir ao OVNI mais perto", "egg", TEAL, function()
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local nearest, distance
		for _, ship in ipairs(Config.PetShips) do
			local egg = PetShips.sold(Config, Players.LocalPlayer:GetAttribute("CurrentPlanet") or "TerraNova", ship.Id)
			local terminal = egg and PetShips.terminal(workspace, egg)
			local far = root and terminal and (terminal.Position - root.Position).Magnitude
			if far and (not distance or far < distance) then nearest, distance = egg, far end
		end
		if nearest then locateEgg(nearest) end
	end)
	path(1, "Ir à Máquina de Fusão", "fusion", PLUM, function()
		local world = PetShips.model(workspace, Players.LocalPlayer:GetAttribute("CurrentPlanet") or "TerraNova")
		local machine = world and world:FindFirstChild("FusionMachine")
		locatePart(machine and machine:FindFirstChild("Terminal"), "a Máquina de Fusão")
	end)

	view.update = function(s)
		local used, slots = #(s.EquippedPets or {}), s.PetSlots or 1
		local nextSlot
		for _, step in ipairs(Config.PetSlots.ByLevel) do
			if not nextSlot and s.Level < step.Level then nextSlot = step end
		end
		introText.Text = string.format("Vagas %d/%d. Bônus +%d%% de poder.%s", used, slots, math.round((s.PetBonus or 0) * 100),
			(nextSlot and string.format("\nNova vaga no nível %d. ", nextSlot.Level) or "\n") .. "Com 5 repetidos, a Máquina de Fusão melhora o pet.")
		for _, note in ipairs(notes) do
			local owned = 0
			for _, pet in ipairs(note.list) do if s.OwnedPets[pet.Id] then owned += 1 end end
			note.label.Text = owned == #note.list and "completo!" or owned .. "/" .. #note.list .. (note.here and " · aqui" or "")
			note.label.TextColor3 = owned == #note.list and MUSTARD or CHALK
		end
		local away = {}
		for _, trip in ipairs(s.Expeditions or {}) do away[trip.Pet] = true end
		for id, entry in pairs(cards) do
			local owned = s.OwnedPets[id] == true
			local equipped = table.find(s.EquippedPets or {}, id) ~= nil
			entry.look:Silhouette(not owned)
			entry.locked.Visible = not owned
			entry.inUse.Visible = equipped
			-- Nível de fusão no nome, na cor e no bicho; os losangos contam os repetidos guardados.
			local level = s.PetLevels[id] or 0
			local step = PetFusion.step(Config, level)
			entry.look:Level(level)
			entry.name.Text = owned and PetFusion.title(Config, entry.pet, level) or "Não resgatado"
			entry.name.TextColor3 = step and Color3.fromHex(step.Color) or owned and CHALK or DUST
			local copies = math.min(s.PetCopies[id] or 0, Config.PetFusion.Copies)
			entry.stars.Visible = owned and level < #Config.PetFusion.Levels and copies < Config.PetFusion.Copies
			entry.setStars(copies)
			entry.ready.Visible = copies >= Config.PetFusion.Copies
			entry.bonus.Text = "+" .. math.round(PetFusion.bonus(Config, entry.pet, level) * 100) .. "% de poder"
			entry.edge.Color = entry.secret and entry.rim or equipped and ORANGE or entry.rim
			entry.edge.Thickness = (equipped or entry.secret) and 3 or 2
			if equipped then
				Theme.setText(entry.button, "Guardar")
				Theme.setTint(entry.button, GRAPHITE)
			elseif away[id] then
				Theme.setText(entry.button, "Viajando")
				Theme.setTint(entry.button, C.Gray)
			elseif owned and used >= slots then
				Theme.setText(entry.button, "Sem vaga")
				Theme.setTint(entry.button, C.Gray)
			elseif owned then
				Theme.setText(entry.button, "Equipar")
				Theme.setTint(entry.button, ORANGE)
			else
				local egg, chance = PetShips.best(Config, id)
				Theme.setText(entry.button, egg.Name .. ", " .. chance .. "%")
				Theme.setTint(entry.button, C.Gray)
			end
		end
	end
end

-- ----- Mochila: Relíquias (álbum dos guardiões vencidos) -----
local function buildRelics(body)
	local intro = sectionWell(body, 1, 64)
	local introText = text(intro, "", 14, CHALK)
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(16, 4)
	introText.Size = UDim2.new(1, -32, 1, -11)
	Theme.fitText(introText, 14, 9)
	local holder = gridHolder(body, 2, UDim2.fromOffset(150, 214))
	local cards = {}
	for index, guardian in ipairs(Config.Guardians) do
		local color = Color3.fromHex(guardian.Color)
		local planet = ArtStyle.planet(guardian.Id)
		local relicCard = Instance.new("Frame")
		relicCard.Name = guardian.Id
		relicCard.LayoutOrder = index
		local face, edge = card(relicCard)
		relicCard.Parent = holder
		local portrait, look = Portrait.show(relicCard, "Guardian", guardian.Id, { Size = 84, Color = color })
		portrait.AnchorPoint = Vector2.new(0.5, 0)
		portrait.Position = UDim2.new(0.5, 0, 0, 24)
		portrait.ZIndex = 2
		local where = stamp(relicCard, planet and planet.Name or guardian.Id, planet and Color3.fromHex(planet.Color) or BONE, 11)
		where.Position = UDim2.fromOffset(6, 5)
		where.Size = UDim2.new(1, -12, 0, 16)
		where.ZIndex = 4
		Theme.fitText(where, 11, 8)
		local name = text(relicCard, "", 16, CHALK, DISPLAY)
		name.Position = UDim2.fromOffset(4, 110)
		name.Size = UDim2.new(1, -8, 0, 20)
		Theme.fitText(name, 16, 9)
		local detail = text(relicCard, "", 12, DUST)
		detail.Position = UDim2.fromOffset(6, 130)
		detail.Size = UDim2.new(1, -12, 0, 30)
		Theme.fitText(detail, 12, 8)
		local button = Theme.action(relicCard, "", ORANGE, { Size = UDim2.new(1, -16, 0, 38), TextSize = 14 })
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(0.5, 0, 1, -11)
		button.Activated:Connect(function()
			local here = Players.LocalPlayer:GetAttribute("CurrentPlanet") or "TerraNova"
			local world = here == "TerraNova" and workspace:FindFirstChild("TerraNova")
				or workspace:FindFirstChild("Planets") and workspace.Planets:FindFirstChild(here)
			if here == guardian.Id then
				local site = world and world:FindFirstChild("MeteorSite")
				locatePart(site and site:FindFirstChild("Gong"), "o gongo da cratera")
			elseif here == "TerraNova" then
				locate("Hangar", "LandingPad", "o Hangar para ir a " .. (planet and planet.Name or guardian.Id))
			else
				locatePart(world and world:FindFirstChild("ShipTerminal"), "a nave para ir a " .. (planet and planet.Name or guardian.Id))
			end
		end)
		cards[guardian.Id] = { guardian = guardian, look = look, face = face, edge = edge, name = name, detail = detail, button = button, color = color }
	end
	view.update = function(s)
		local relics, owned, gilded = s.Relics or {}, 0, 0
		for id, entry in pairs(cards) do
			local tier = relics[id]
			local power = math.round((tier == 2 and Config.Guardian.GoldRelicPower or Config.Guardian.RelicPower) * 100)
			if tier then owned += 1 end
			if tier == 2 then gilded += 1 end
			entry.look:Silhouette(not tier)
			entry.name.Text = tier and entry.guardian.Relic or entry.guardian.Name
			entry.name.TextColor3 = tier == 2 and MUSTARD or tier and CHALK or DUST
			entry.detail.Text = tier and string.format("+%d%% de poder%s", power, tier == 2 and ", dourada" or ". Vença sem apanhar para dourar.")
				or (s.Lessons and s.Lessons[id]) and string.format("Você já aprendeu parte dos golpes: +%d%% nele.", math.round(s.Lessons[id] * Config.Guardian.LessonPower * 100))
				or "Toque o gongo da cratera."
			entry.detail.TextColor3 = tier and CHALK or DUST
			entry.edge.Color = tier == 2 and MUSTARD or tier and entry.color or SHADOW
			entry.edge.Thickness = tier and 2 or 1
			entry.face.BackgroundColor3 = tier and GRAPHITE:Lerp(entry.color, 0.25) or EMPTY
			Theme.setText(entry.button, tier == 2 and "Lutar de novo" or tier and "Dourar" or "Enfrentar")
			Theme.setTint(entry.button, tier and C.Gray or ORANGE)
		end
		introText.Text = string.format("Relíquias %d/%d, douradas %d. Juntas: +%d%% de poder para sempre.\nVencer o guardião de um mundo libera a licença do próximo.",
			owned, #Config.Guardians, gilded, math.round((s.RelicBonus or 0) * 100))
	end
end

-- ----- Prêmio diário (o servidor valida o dia e a sequência) -----
local function buildDaily(body)
	local header = sectionWell(body, 1, 72)
	local badge = Theme.badge(header, "gift", MUSTARD, 48)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 12, 0.5, -1)
	local streak = text(header, "", 20, MUSTARD, DISPLAY)
	streak.TextXAlignment = Enum.TextXAlignment.Left
	streak.Position = UDim2.fromOffset(72, 8)
	streak.Size = UDim2.new(1, -88, 0, 26)
	Theme.fitText(streak, 20, 10)
	local hint = text(header, "", 13, DUST)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Position = UDim2.fromOffset(72, 36)
	hint.Size = UDim2.new(1, -88, 0, 24)
	Theme.fitText(hint, 13, 8)

	-- O botão vem antes da grade: fica à vista em qualquer tamanho de tela.
	local claim = Theme.action(body, "Receber", ORANGE, { Size = UDim2.new(1, 0, 0, 60), Icon = "gift", TextSize = 24 })
	claim.LayoutOrder = 2
	local function claimToday()
		if state and state.DailyAvailable then
			remote:FireServer("ClaimDaily")
		end
	end
	claim.Activated:Connect(claimToday)

	-- Sete cartões numa linha só (a semana inteira de uma vez).
	local holder = gridHolder(body, 3, UDim2.fromOffset(80, 146))
	local cards = {}
	for day, reward in ipairs(Config.DailyRewards) do
		local dayCard = Instance.new("TextButton") -- tocar no cartão de hoje também recebe
		dayCard.Text = ""
		dayCard.AutoButtonColor = false
		dayCard.LayoutOrder = day
		dayCard.Activated:Connect(claimToday)
		local face, edge = card(dayCard)
		dayCard.Parent = holder
		local title = text(dayCard, "Dia " .. day, 15, CHALK, DISPLAY)
		title.Position = UDim2.fromOffset(4, 6)
		title.Size = UDim2.new(1, -8, 0, 18)
		local icon = Theme.badge(dayCard, day == #Config.DailyRewards and "gift" or reward.Fragments > 0 and "star" or "coin",
			MUSTARD, 40)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 28)
		local amount = text(dayCard, "", 14, MUSTARD, MONO)
		amount.Position = UDim2.fromOffset(4, 72)
		amount.Size = UDim2.new(1, -8, 0, 18)
		Theme.fitText(amount, 14, 8)
		local fragments = text(dayCard, reward.Fragments > 0 and ("+" .. reward.Fragments .. " frag.") or "", 12, CHALK, MONO)
		fragments.Position = UDim2.fromOffset(4, 90)
		fragments.Size = UDim2.new(1, -8, 0, 16)
		local status = stamp(dayCard, "", BONE, 11)
		status.AnchorPoint = Vector2.new(0.5, 1)
		status.Position = UDim2.new(0.5, 0, 1, -9)
		status.Size = UDim2.new(1, -10, 0, 20)
		cards[day] = { face = face, edge = edge, credits = amount, status = status, reward = reward }
	end

	local couldClaim = false
	view.update = function(s)
		-- Recebeu: mostra o carimbo um instante e devolve o jogo.
		if couldClaim and not s.DailyAvailable then
			task.delay(1.4, function()
				if currentMenu == "Prêmio" then closeMenu() end
			end)
		end
		couldClaim = s.DailyAvailable
		local continues = (s.DailyLastDay or 0) == (s.ServerDay or 0) - 1
		local nextStreak = s.DailyAvailable and (continues and s.DailyStreak + 1 or 1) or s.DailyStreak
		local current = (math.max(nextStreak, 1) - 1) % #Config.DailyRewards + 1
		for day, entry in ipairs(cards) do
			local claimed = day < current or (not s.DailyAvailable and day == current)
			local isToday = day == current
			entry.credits.Text = credits(math.floor(entry.reward.Credits * s.SaleMultiplier))
			if claimed then
				entry.status.Text = "RECEBIDO"
				entry.status.BackgroundColor3 = MOSS
			elseif isToday then
				entry.status.Text = "HOJE"
				entry.status.BackgroundColor3 = MUSTARD
			else
				entry.status.Text = "DEPOIS"
				entry.status.BackgroundColor3 = DUST
			end
			entry.edge.Color = (isToday and s.DailyAvailable) and ORANGE or SHADOW
			entry.edge.Thickness = (isToday and s.DailyAvailable) and 2 or 1
			entry.face.BackgroundColor3 = claimed and EMPTY or GRAPHITE
		end
		streak.Text = s.DailyStreak .. (s.DailyStreak == 1 and " dia seguido" or " dias seguidos")
		if s.DailyAvailable then
			hint.Text = continues and "Pegue hoje e volte amanhã para não zerar."
				or "Venha todo dia. O prêmio cresce."
			Theme.setText(claim, "Receber dia " .. current)
			Theme.setTint(claim, ORANGE)
		else
			hint.Text = "Já pegou hoje. O próximo sai à meia-noite UTC."
			Theme.setText(claim, "Volte amanhã")
			Theme.setTint(claim, C.Gray)
		end
	end
end

-- Texto de recompensa: Créditos e fragmentos.
local function rewardText(creditAmount, fragments)
	local partsList = {}
	if creditAmount > 0 then table.insert(partsList, credits(creditAmount)) end
	if fragments > 0 then table.insert(partsList, fragments .. " frag.") end
	return table.concat(partsList, " + ")
end

-- ----- Contratos da Orion na janela de Missões -----
local function buildContracts(body, order)
	sectionHeader(body, order, "Contratos Orion")
	local rows = {}
	for index = 1, Config.Contracts.Slots do
		local row = Instance.new("Frame")
		row.LayoutOrder = order + index
		row.Size = UDim2.new(1, 0, 0, 64)
		card(row)
		row.Parent = body
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, 8, 0.5, -1)
		holder.Size = UDim2.fromOffset(40, 40)
		holder.Parent = row
		local name = text(row, "", 16, CHALK, DISPLAY)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(56, 8)
		name.Size = UDim2.new(1, -184, 0, 22)
		Theme.fitText(name, 16, 9)
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(56, 36)
		track.Size = UDim2.new(1, -184, 0, 16)
		track.Parent = row
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = MUSTARD
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = track
		Theme.meter(track, fill)
		local amount = text(track, "", 11, CHALK, MONO)
		amount.TextStrokeColor3 = SHADOW
		amount.TextStrokeTransparency = 0.3
		amount.Size = UDim2.fromScale(1, 1)
		amount.ZIndex = 3
		local reward = text(row, "", 14, MUSTARD, MONO)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		reward.AnchorPoint = Vector2.new(1, 0.5)
		reward.Position = UDim2.new(1, -12, 0.5, -1)
		reward.Size = UDim2.fromOffset(112, 22)
		Theme.fitText(reward, 14, 8)
		rows[index] = { row = row, holder = holder, name = name, fill = fill, amount = amount, reward = reward }
	end
	local locked = text(body, "Os contratos abrem quando você reativar o transmissor da caverna.", 13, DUST)
	locked.LayoutOrder = order + Config.Contracts.Slots + 1
	locked.Size = UDim2.new(1, 0, 0, 24)
	return function(s)
		local list = s.Contracts or {}
		locked.Visible = #list == 0
		for index, entry in ipairs(rows) do
			local contract = list[index]
			entry.row.Visible = contract ~= nil
			if contract then
				local label, icon, color = ArtStyle.contract(contract)
				entry.name.Text = label
				local key = contract.Kind .. tostring(contract.Target) .. contract.Count
				if entry.key ~= key then
					entry.key = key
					entry.holder:ClearAllChildren()
					Theme.badge(entry.holder, icon, color, 40)
				end
				entry.fill.Size = UDim2.fromScale(math.clamp(contract.Progress / contract.Count, 0, 1), 1)
				entry.amount.Text = Theme.compact(contract.Progress) .. "/" .. Theme.compact(contract.Count)
				entry.reward.Text = rewardText(contract.Credits, contract.Fragments)
			end
		end
	end
end

-- ----- Missões de ORBI (dados do servidor) -----
local function buildMissions(body)
	local orbi = sectionWell(body, 1, 104)
	local badge = Theme.badge(orbi, "robot", TEAL, 64)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 12, 0.5, -1)
	local name = text(orbi, "ORBI, assistente de campo", 18, CHALK, DISPLAY)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(88, 8)
	name.Size = UDim2.new(1, -104, 0, 24)
	Theme.fitText(name, 18, 10)
	-- Bilhete cor osso: a fala do ORBI parece um recado preso no painel.
	local bubble = Instance.new("Frame")
	bubble.Position = UDim2.fromOffset(88, 36)
	bubble.Size = UDim2.new(1, -104, 0, 56)
	bubble.BackgroundColor3 = BONE
	bubble.BorderSizePixel = 0
	Theme.round(bubble, 3)
	outline(bubble, SHADOW, 1)
	bubble.Parent = orbi
	local speech = text(bubble, "", 14, INK, Theme.Font.Label)
	speech.TextXAlignment = Enum.TextXAlignment.Left
	speech.Position = UDim2.fromOffset(10, 4)
	speech.Size = UDim2.new(1, -20, 1, -8)
	Theme.fitText(speech, 14, 8)

	local rows = {}
	for index, mission in ipairs(Config.Missions) do
		local row = Instance.new("Frame")
		row.LayoutOrder = index + 1
		row.Size = UDim2.new(1, 0, 0, 72)
		local face = card(row)
		row.Parent = body
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Position = UDim2.new(0, 8, 0.5, -1)
		holder.Size = UDim2.fromOffset(48, 48)
		holder.Parent = row
		local title = text(row, index .. ". " .. mission.Title, 17, CHALK, DISPLAY)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Position = UDim2.fromOffset(64, 6)
		title.Size = UDim2.new(1, -184, 0, 22)
		Theme.fitText(title, 17, 9)
		local detail = text(row, mission.Goal, 12, DUST)
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.Position = UDim2.fromOffset(64, 28)
		detail.Size = UDim2.new(1, -184, 0, 16)
		Theme.fitText(detail, 12, 8)
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(64, 48)
		track.Size = UDim2.new(1, -184, 0, 12)
		track.Parent = row
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = TEAL
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = track
		Theme.meter(track, fill)
		local reward = text(row, rewardText(mission.Credits, mission.Fragments), 13, MUSTARD, MONO)
		reward.AnchorPoint = Vector2.new(1, 0)
		reward.Position = UDim2.new(1, -12, 0, 8)
		reward.Size = UDim2.fromOffset(112, 18)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		Theme.fitText(reward, 13, 8)
		local status = stamp(row, "", BONE, 12)
		status.AnchorPoint = Vector2.new(1, 1)
		status.Position = UDim2.new(1, -12, 1, -11)
		status.Size = UDim2.fromOffset(96, 22)
		rows[index] = { holder = holder, track = track, fill = fill, status = status, mission = mission, row = row, face = face }
	end

	local updateContracts = buildContracts(body, #Config.Missions + 4)
	view.update = function(s)
		updateContracts(s)
		local active = Config.Missions[s.MissionIndex]
		speech.Text = active and active.Orbi
			or "Campanha fechada. Você já pisou em todos os planetas do mapa. Os contratos seguem abertos."
		for index, entry in ipairs(rows) do
			local done = index < s.MissionIndex
			local current = index == s.MissionIndex
			local key = done and "done" or current and "active" or "locked"
			if entry.key ~= key then
				entry.key = key
				entry.holder:ClearAllChildren()
				local icon = done and "star" or current and ArtStyle.missionIcon(entry.mission.Kind) or "lock"
				local color = done and MOSS or current and TEAL or STEEL
				local badge = Theme.badge(entry.holder, icon, color, 48)
				badge.Position = UDim2.fromOffset(0, 0)
			end
			entry.status.Text = done and "FEITA" or current and "EM CURSO" or "TRAVADA"
			-- A missão atual abre a lista; as cumpridas descem para o fim, depois dos contratos.
			entry.row.LayoutOrder = done and #Config.Missions + 30 + index or index + 1
			entry.status.BackgroundColor3 = done and MOSS or current and MUSTARD or DUST
			entry.face.BackgroundColor3 = (current or done) and GRAPHITE or EMPTY
			local ratio = done and 1 or 0
			if current then
				local value, goal = ArtStyle.missionProgress(entry.mission, s)
				ratio = math.clamp(value / math.max(goal, 1), 0, 1)
			end
			entry.fill.Size = UDim2.fromScale(ratio, 1)
			entry.fill.BackgroundColor3 = done and MOSS or TEAL
		end
	end
end

-- ----- Renascer (o servidor valida custo e reinício) -----
local function buildRebirth(body)
	local hero = sectionWell(body, 1, 152)
	local badge = Theme.badge(hero, "rebirth", PLUM, 88)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0, 64, 0.5, -1)
	badge.ZIndex = 3
	local count = text(hero, "", 28, CHALK, DISPLAY)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Position = UDim2.fromOffset(128, 8)
	count.Size = UDim2.new(1, -144, 0, 34)
	Theme.fitText(count, 28, 12)
	local bonus = text(hero, "", 17, CHALK, MONO)
	bonus.RichText = true
	bonus.TextXAlignment = Enum.TextXAlignment.Left
	bonus.Position = UDim2.fromOffset(128, 48)
	bonus.Size = UDim2.new(1, -144, 0, 24)
	Theme.fitText(bonus, 17, 10)
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(128, 80)
	track.Size = UDim2.new(1, -144, 0, 24)
	track.Parent = hero
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = MUSTARD
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	Theme.meter(track, fill)
	local cost = text(track, "", 13, CHALK, MONO)
	cost.TextStrokeColor3 = SHADOW
	cost.TextStrokeTransparency = 0.3
	cost.Size = UDim2.fromScale(1, 1)
	cost.ZIndex = 3
	local note = text(hero, "", 13, DUST)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Position = UDim2.fromOffset(128, 112)
	note.Size = UDim2.new(1, -144, 0, 28)
	Theme.fitText(note, 13, 8)

	local columns = Instance.new("Frame")
	columns.LayoutOrder = 2
	columns.BackgroundTransparency = 1
	columns.Size = UDim2.new(1, 0, 0, 152)
	columns.Parent = body
	local function column(x, title, color, lines)
		local box = Instance.new("Frame")
		box.Position = UDim2.new(x, x > 0 and 4 or 0, 0, 0)
		box.Size = UDim2.new(0.5, -4, 1, 0)
		card(box)
		box.Parent = columns
		local head = stamp(box, title, color, 13)
		head.Position = UDim2.fromOffset(12, 10)
		head.Size = UDim2.fromOffset(72, 20)
		local list = text(box, table.concat(lines, "\n"), 14, CHALK)
		list.TextXAlignment = Enum.TextXAlignment.Left
		list.TextYAlignment = Enum.TextYAlignment.Top
		list.Position = UDim2.fromOffset(12, 40)
		list.Size = UDim2.new(1, -24, 1, -51)
		Theme.fitText(list, 14, 8)
	end
	column(0, "PERDE", BRICK, { "Créditos e carga", "Ferramentas", "Mochilas", "Treino da sessão" })
	column(0.5, "FICA", MOSS, { "Pets, fusões e relíquias", "Nível, licenças e missões", "Fragmentos e melhorias", "Bônus de venda, que soma" })

	local confirmUntil = 0
	local button = Theme.action(body, "Renascer", ORANGE, { Size = UDim2.new(1, 0, 0, 56), Icon = "rebirth", TextSize = 22 })
	button.LayoutOrder = 3
	local function paint(s)
		local ready = s.Credits >= s.RebirthCost
		if os.clock() < confirmUntil then
			Theme.setText(button, "Toque de novo para confirmar")
			Theme.setTint(button, BRICK)
		else
			Theme.setText(button, ready and "Renascer" or ("Faltam " .. credits(s.RebirthCost - s.Credits)))
			Theme.setTint(button, ready and ORANGE or C.Gray)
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
		count.Text = s.Rebirths == 0 and "Nenhum renascimento" or (s.Rebirths .. (s.Rebirths == 1 and " renascimento" or " renascimentos"))
		bonus.Text = string.format("Venda +%d%%, depois <font color=\"#%s\">+%d%%</font>", now, MUSTARD:ToHex(), now + nextBonus)
		local ratio = math.clamp(s.Credits / s.RebirthCost, 0, 1)
		fill.Size = UDim2.fromScale(ratio, 1)
		cost.Text = Theme.compact(s.Credits) .. "/" .. Theme.compact(s.RebirthCost) .. " Cr"
		note.Text = "Zera a partida. Em troca, toda venda paga mais para sempre."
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
	local terminal = model and model:FindFirstChild("AccessTerminal")
	if terminal then return terminal end
	-- Liberada: a cerca some, então o destino é o primeiro depósito da área.
	local ores = world and world:FindFirstChild("OreDeposits")
	local deposit = ores and ores:FindFirstChild(zone.Ores[1])
	return deposit and deposit:FindFirstChild("Base0")
end

-- Linhas com texto à esquerda e botão à direita; em telas estreitas (celular em
-- pé) o botão desce para baixo do texto, para nada se sobrepor.
local function responsiveRow(row, baseHeight, texts, button, price)
	local function apply()
		local narrow = row.AbsoluteSize.X > 0 and row.AbsoluteSize.X < 440
		row.Size = UDim2.new(1, 0, 0, narrow and baseHeight + 72 or baseHeight)
		for _, label in ipairs(texts) do
			label.Size = UDim2.new(1, narrow and -88 or -248, 0, label.Size.Y.Offset)
		end
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -8, 1, -11)
		if price then
			-- Estreito: preço numa faixa própria, entre o texto e o botão.
			price.AnchorPoint = Vector2.new(1, 0)
			price.Position = narrow and UDim2.new(1, -8, 0, baseHeight - 4) or UDim2.new(1, -8, 0, 8)
		end
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	task.defer(apply)
end

local function zoneOresText(zone)
	local names = {}
	for _, oreId in ipairs(zone.Ores) do table.insert(names, Config.Ores[oreId].Name) end
	return table.concat(names, ", ")
end

-- Faixa lateral com a cor de identidade (área, item), um pouco apagada.
local function idStripe(row, color)
	local stripe = Instance.new("Frame")
	stripe.Name = "Stripe"
	stripe.BackgroundColor3 = color:Lerp(GRAPHITE, 0.25)
	stripe.BorderSizePixel = 0
	stripe.Size = UDim2.new(0, 6, 1, -3)
	stripe.Parent = row
	Theme.round(stripe, 3)
	return stripe
end

local function buildZones(body)
	local intro = sectionWell(body, 0, 56)
	local introText = text(intro, "Área nova, minério melhor. O que você libera fica, mesmo depois de renascer.", 14, CHALK)
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(16, 4)
	introText.Size = UDim2.new(1, -32, 1, -11)
	Theme.fitText(introText, 14, 8)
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
		card(row)
		idStripe(row, color)
		row.Parent = body
		local badge = Theme.badge(row, "pin", color, 48)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 16, 0.5, -1)
		local lock = Theme.badge(row, "lock", STEEL, 48)
		lock.AnchorPoint = Vector2.new(0, 0.5)
		lock.Position = UDim2.new(0, 16, 0.5, -1)
		local name = text(row, zone.Name, 18, CHALK, DISPLAY)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(76, 8)
		name.Size = UDim2.new(1, -248, 0, 22)
		Theme.fitText(name, 18, 10)
		local ores = text(row, zoneOresText(zone), 13, CHALK)
		ores.TextXAlignment = Enum.TextXAlignment.Left
		ores.Position = UDim2.fromOffset(76, 32)
		ores.Size = UDim2.new(1, -248, 0, 28)
		Theme.fitText(ores, 13, 8)
		local requirement = text(row, "", 12, DUST, MONO)
		requirement.TextXAlignment = Enum.TextXAlignment.Left
		requirement.Position = UDim2.fromOffset(76, 64)
		requirement.Size = UDim2.new(1, -248, 0, 40)
		Theme.fitText(requirement, 12, 8)
		local button = Theme.action(row, "", ORANGE, { Size = UDim2.fromOffset(160, 48), TextSize = 15 })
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
					if other.Id == zone.Requires then table.insert(missing, "libere " .. other.Name .. " antes") end
				end
			end
			if (state.Level or 1) < zone.Level then
				table.insert(missing, "chegue ao nível " .. zone.Level)
			end
			local guardian, depth = ArtStyle.guardianInTheWay(zone, state), ArtStyle.depthInTheWay(zone, state)
			if guardian then table.insert(missing, "vença " .. guardian.Name) end
			if depth then table.insert(missing, "desça ao andar " .. depth .. " do Buraco") end
			if (state.Credits or 0) < zone.Price then
				table.insert(missing, "faltam " .. Theme.compact(zone.Price - (state.Credits or 0)) .. " Cr")
			end
			if #missing > 0 then
				notify(zone.Name .. " travada: " .. table.concat(missing, "; ") .. ".", "warning")
				return
			end
			-- Confirmação em dois toques: evita gastar Créditos sem querer.
			local now = os.clock()
			if zoneConfirm[zone.Id] and now - zoneConfirm[zone.Id] < 4 then
				zoneConfirm[zone.Id] = nil
				remote:FireServer("UnlockZone", zone.Id)
			else
				zoneConfirm[zone.Id] = now
				Theme.setText(button, "Confirmar?")
				Theme.setTint(button, BRICK)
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
		shortcut.Size = UDim2.new(1, 0, 0, 80)
		card(shortcut)
		idStripe(shortcut, PLUM)
		shortcut.Parent = body
		local badge = Theme.badge(shortcut, "rocket", PLUM, 48)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 16, 0.5, -1)
		local title = text(shortcut, "Outros planetas", 17, CHALK, DISPLAY)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Position = UDim2.fromOffset(76, 8)
		title.Size = UDim2.new(1, -248, 0, 22)
		Theme.fitText(title, 17, 10)
		local info = text(shortcut, planetCount .. " planetas com minério, ferramenta e pet próprios. Licença e viagem no Hangar.", 13, DUST)
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.Position = UDim2.fromOffset(76, 32)
		info.Size = UDim2.new(1, -248, 0, 36)
		Theme.fitText(info, 13, 8)
		local button = Theme.action(shortcut, "Abrir Hangar", TEAL, { Size = UDim2.fromOffset(160, 48), TextSize = 15, Icon = "rocket" })
		responsiveRow(shortcut, 80, { title, info }, button)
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
				entry.requirement.Text = "Liberada"
				entry.requirement.TextColor3 = MOSS
				Theme.setText(entry.button, "Mostrar caminho")
				Theme.setTint(entry.button, TEAL)
			else
				local function check(ok) return ok and " (ok)" or " (falta)" end
				local parts = { "Nível " .. zone.Level .. check(s.Level >= zone.Level),
					Theme.compact(zone.Price) .. " Cr" .. check(s.Credits >= zone.Price) }
				if zone.Requires and zone.Requires ~= "Starter" then
					for _, other in ipairs(Config.Zones) do
						if other.Id == zone.Requires then
							table.insert(parts, other.Name .. check(previousOk))
						end
					end
				end
				entry.requirement.Text = "Exige: " .. table.concat(parts, ", ")
				entry.requirement.TextColor3 = DUST
				local ready = previousOk and s.Level >= zone.Level and s.Credits >= zone.Price
				if not zoneConfirm[zone.Id] then
					Theme.setText(entry.button, ready and ("Liberar por " .. credits(zone.Price)) or "Travada")
					Theme.setTint(entry.button, ready and ORANGE or C.Gray)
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
		return string.format("+%d Fragmentos Estelares na hora, para as melhorias da aba Fragmentos. Não compram ovos.",
			product.Amount)
	end
	local effect = product.Boost == "Mining" and "poder de mineração" or "Créditos de venda"
	local active = s and s.Boosts and s.Boosts[product.Boost]
	return string.format("x%d em %s por %d min. %s Só corre com você no jogo e acumula até %d h.%s",
		product.Multiplier, effect, product.Duration // 60, product.Note, Monetization.MaxBoostSeconds // 3600,
		active and ("\nAtivo: faltam " .. formatDuration(active) .. ".") or "")
end

local function premiumRow(body, order, item, isPass)
	local color = Color3.fromHex(item.Color)
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 104)
	card(row)
	idStripe(row, color)
	row.Parent = body
	local badge = Theme.badge(row, item.Icon, color, 48)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 16, 0.5, -1)
	local name = text(row, item.Name, 17, CHALK, DISPLAY)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(76, 6)
	name.Size = UDim2.new(1, -248, 0, 22)
	Theme.fitText(name, 17, 10)
	local detail = text(row, isPass and item.Benefit or productDescription(item, state), 13, DUST)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextWrapped = true
	detail.Position = UDim2.fromOffset(76, 30)
	detail.Size = UDim2.new(1, -248, 0, 64)
	Theme.fitText(detail, 13, 8)
	local price = text(row, "", 15, CHALK, MONO)
	price.TextXAlignment = Enum.TextXAlignment.Right
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.new(1, -8, 0, 8)
	price.Size = UDim2.fromOffset(160, 20)
	Theme.fitText(price, 15, 9)
	local button = Theme.action(row, "", ORANGE, { Size = UDim2.fromOffset(160, 44), TextSize = 15 })
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -8, 1, -11)
	responsiveRow(row, 104, { name, detail }, button, price)
	local configured = type(item.Id) == "number" and item.Id > 0
	local infoType = isPass and Enum.InfoType.GamePass or Enum.InfoType.Product
	if configured then
		price.Text = "Consultando..."
		fetchPrice(item.Id, infoType, function(value)
			if price.Parent then
				price.Text = value and ("R$ " .. Theme.format(value)) or "Sem preço"
			end
		end)
	else
		price.Text = "Em breve"
		price.TextColor3 = DUST
	end
	button.Activated:Connect(function()
		if not configured then
			notify(item.Name .. " ainda não está à venda aqui.", "warning")
			return
		end
		if isPass and state and state.Passes and state.Passes[item.Key] then return end
		if pendingPurchase then
			notify("Termine a compra aberta primeiro.", "warning")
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
			notify("A compra não abriu. Tente de novo.", "error")
			render()
		end
	end)
	premiumButtons[item.Key] = { button = button, detail = detail, item = item, isPass = isPass, configured = configured }
end

local function buildPremium(body)
	table.clear(premiumButtons)
	local intro = sectionWell(body, 0, 64)
	local introText = text(intro, "Dá para fechar o jogo sem Robux. Nada aqui é sorteio: você vê o que leva. Preço direto do Roblox.", 14, CHALK)
	introText.TextXAlignment = Enum.TextXAlignment.Left
	introText.Position = UDim2.fromOffset(16, 4)
	introText.Size = UDim2.new(1, -32, 1, -11)
	Theme.fitText(introText, 14, 8)
	sectionHeader(body, 1, "Passes permanentes")
	for index, pass in ipairs(Monetization.GamePasses) do
		premiumRow(body, 1 + index, pass, true)
	end
	sectionHeader(body, 20, "Compras avulsas")
	for index, product in ipairs(Monetization.Products) do
		premiumRow(body, 20 + index, product, false)
	end
	view.update = function(s)
		for key, entry in pairs(premiumButtons) do
			local owned = entry.isPass and s.Passes and s.Passes[key]
			if not entry.isPass then entry.detail.Text = productDescription(entry.item, s) end
			if not entry.configured then
				Theme.setText(entry.button, "Indisponível")
				Theme.setTint(entry.button, C.Gray)
			elseif owned then
				Theme.setText(entry.button, "Ativo")
				Theme.setTint(entry.button, MOSS)
			elseif pendingPurchase == key then
				Theme.setText(entry.button, "Aguarde...")
				Theme.setTint(entry.button, C.Gray)
			else
				Theme.setText(entry.button, "Comprar")
				Theme.setTint(entry.button, ORANGE)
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
		notify("Pagamento enviado. Esperando o servidor confirmar.", "info")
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

local function buildRanking(body)
	local category = RankingView.Categories[rankingTab]
	local mine = text(body, "", 17, INK, DISPLAY)
	mine.LayoutOrder = 0
	mine.BackgroundTransparency = 0
	mine.BackgroundColor3 = RankingView.color(category)
	mine.Size = UDim2.new(1, 0, 0, 36)
	Theme.round(mine, 4)
	Theme.fitText(mine, 17, 9)
	local update = RankingView.standings(body, category, { Podium = 140, Row = 34, Dark = true })
	local note = text(body, "", 13, DUST)
	note.LayoutOrder = RankingView.Size + 1
	note.Size = UDim2.new(1, 0, 0, 34)
	Theme.fitText(note, 13, 8)
	view.update = function(snapshot)
		local list = RankingView.list(category)
		update(list)
		mine.Text = RankingView.mine(category, list, snapshot)
		note.Text = category.Detail .. (rankingData:GetAttribute("Global") == false and " · só este servidor (salvamento desligado)" or " · atualiza a cada 90 segundos") .. (category.Daily and " · recomeça todo dia" or "")
	end
end

local function buildSettings(body)
	local options = {
		{ "Movimento reduzido", "Menos animação em menus, números e cenário.", "GalaxyReduceMotion", false, "motion" },
		{ "Música", "Uma trilha para cada mundo, para o Buraco e para as lutas.", "GalaxyMuteMusic", true, "music" },
		{ "Efeitos sonoros", "Cliques, golpes e prêmios.", "GalaxyMute", true, "sound" },
		{ "Números de dano", "Dano de cada golpe em cima do minério.", "GalaxyHideDamage", true, "bolt" },
		{ "Placas dos minérios", "Nome, resistência e golpes que faltam.", "GalaxyHideOrePlates", true, "gem" },
		{ "Poeira cósmica", "Partículas flutuando em volta de você.", "GalaxyHideDust", true, "sparkle" },
		{ "Guia de objetivo", "Feixe e marcador até a missão atual.", "GalaxyHideGuide", true, "pin" },
		{ "Radar", "Mapinha redondo com mina, venda, loja, pets e nave (telas grandes).", "GalaxyShowRadar", false, "pin" },
		{ "Efeitos do cenário", "Céu, animações e enfeites dos minérios. Desligue em aparelho lento.",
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
		local row = Theme.toggle(body, "Rastro Nebuloso", "Cosmético do passe: rastro atrás de você.", not current, function(value)
			playerGui:SetAttribute("GalaxyHideTrail", not value)
			persistSettings()
		end, "sparkle")
		row.LayoutOrder = 14
	end
	-- Venda automática é regra do servidor (liberada por nível), não preferência local.
	if state and state.AutoSellUnlocked then
		local row = Theme.toggle(body, "Venda automática",
			"Vende tudo quando a mochila enche, onde você estiver, por " .. math.round(Config.AutoSell.Rate * 100)
			.. "% do valor.", state.AutoSell == true, function(value)
				remote:FireServer("SetAutoSell", value)
			end, "coin")
		row.LayoutOrder = 15
	else
		local lockedRow = sectionWell(body, 15, 56)
		local lock = Theme.badge(lockedRow, "lock", STEEL, 36)
		lock.AnchorPoint = Vector2.new(0, 0.5)
		lock.Position = UDim2.new(0, 12, 0.5, -1)
		local note = text(lockedRow, "Venda automática libera no nível " .. Config.AutoSell.Level
			.. ". Paga " .. math.round(Config.AutoSell.Rate * 100) .. "% do valor.", 14, DUST)
		note.TextXAlignment = Enum.TextXAlignment.Left
		note.Position = UDim2.fromOffset(60, 4)
		note.Size = UDim2.new(1, -72, 1, -11)
		Theme.fitText(note, 14, 8)
	end
	local keys = sectionWell(body, 20, 72)
	local keyText = text(keys,
		"Atalhos: L loja, B mochila, M missões, G prêmio, J áreas, C céu, R renascer, K premium, T Top 50, P ajustes. No controle, B fecha a janela.",
		13, CHALK, MONO)
	keyText.TextXAlignment = Enum.TextXAlignment.Left
	keyText.Position = UDim2.fromOffset(16, 6)
	keyText.Size = UDim2.new(1, -32, 1, -31)
	Theme.fitText(keyText, 13, 8)
	local version = text(keys, "Versão " .. Build.Version, 11, DUST, MONO)
	version.TextXAlignment = Enum.TextXAlignment.Left
	version.AnchorPoint = Vector2.new(0, 1)
	version.Position = UDim2.new(0, 16, 1, -7)
	version.Size = UDim2.new(1, -32, 0, 14)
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
	if playerGui:GetAttribute("GalaxyCutscene") then return end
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
	local hasTabs = name == "Mochila" or name == "Top 50"
	parts.Tabs.Visible = hasTabs
	parts.TabRule.Visible = hasTabs
	body.Position = UDim2.fromOffset(0, hasTabs and 48 or 0)
	body.Size = UDim2.new(1, 0, 1, hasTabs and -48 or 0)
	if name == "Top 50" then
		for index, category in ipairs(RankingView.Categories) do
			local tab = fileTab(parts.Tabs, index, category.Name, rankingTab == index, function()
				if rankingTab ~= index then
					rankingTab = index
					openMenu("Top 50")
				end
			end)
			tab.Size = UDim2.new(1 / #RankingView.Categories, -6, 0, tab.Size.Y.Offset)
		end
		buildRanking(body)
	elseif hasTabs then
		for index, tab in ipairs({ "Minérios", "Pets", "Relíquias" }) do
			local tabButton = fileTab(parts.Tabs, index, tab, backpackTab == tab, function()
				if backpackTab ~= tab then
					backpackTab = tab
					openMenu("Mochila")
				end
			end)
			tabButton.Size = UDim2.new(1 / 3, -6, 0, tabButton.Size.Y.Offset)
		end
		if backpackTab == "Minérios" then buildOres(body) elseif backpackTab == "Pets" then buildPets(body) else buildRelics(body) end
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

local function goalAction()
	if goalMode == "full" then
		locate("SaleStation", "Counter", "a Estação de Venda")
	elseif goalKind == "Reinforce" then
		-- O reforço é feito ali mesmo; sem saldo, mostra a ferramenta na Mochila.
		if state and state.ReinforceCost and state.Credits >= state.ReinforceCost then
			remote:FireServer("Reinforce")
		else
			toggleMenu("Mochila")
		end
	elseif goalKind == "Egg" then
		-- Ovo se abre no OVNI: mostra o caminho.
		locateEgg(PetShips.egg(Config, goalEgg))
	else
		-- Abre a loja já na aba do item da meta.
		local categories = { Tool = "Tools", Backpack = "Backpacks" }
		playerGui:SetAttribute("GalaxyShopCategory", goalKind and categories[goalKind] or nil)
		toggleMenu("Loja")
	end
end
goalButton.Activated:Connect(goalAction)
goalTap.Activated:Connect(goalAction)

-- Teclas do painel: ícone + rótulo curto; a cor fica só no desenho do ícone.
-- Na tela larga ficam à mostra só as três do dia a dia e a tecla Menu, que abre
-- o resto ao lado. O último número é o lugar na grade de três colunas.
local buttons = {}
local alertDots = {}
local MAIN = { Loja = true, ["Mochila"] = true, ["Missões"] = true }
local openSlot = {}
for index, entry in ipairs({
	{ "shop", "Loja", ORANGE, "L", 1 },
	{ "pack", "Mochila", TEAL, "B", 4 },
	{ "mission", "Missões", BONE, "M", 7 },
	{ "gift", "Prêmio", MUSTARD, "G", 2 },
	{ "pin", "Áreas", TEAL, "J", 5 },
	{ "sky", "Céu", Color3.fromHex("#B58CFF"), "C", 8 },
	{ "trophy", "Top 50", MUSTARD, "T", 11 },
	{ "rebirth", "Renascer", PLUM, "R", 3 },
	{ "star", "Premium", PLUM, "K", 6 },
	{ "settings", "Ajustes", STEEL, "P", 9 },
}) do
	local target = entry[2] == "Ajustes" and "Configurações" or entry[2]
	local button = Theme.navigationAction(navKeys, entry[2], entry[1], entry[3], entry[4])
	openSlot[button] = entry[5]
	button.Activated:Connect(function()
		if target == "Céu" then
			-- Janela própria (Sky.client): fecha a daqui, se houver, e pede a outra.
			if currentMenu then return end
			playerGui:SetAttribute("GalaxySkyRequest", "#" .. os.clock())
		else
			toggleMenu(target)
		end
	end)
	buttons[index] = button
	-- Etiqueta de aviso no canto: algo novo para fazer nesse menu.
	local dot = stamp(button, "!", BRICK, 13)
	dot.Name = "AlertDot"
	dot.TextColor3 = CHALK
	dot.AnchorPoint = Vector2.new(0, 0)
	dot.Position = UDim2.new(0, -4, 0, -4)
	dot.Size = UDim2.fromOffset(18, 18)
	dot.ZIndex = 11
	dot.Visible = false
	alertDots[target] = dot
end

-- Tecla Menu (tela larga): mostra e recolhe as outras sete.
local menuKey = Theme.navigationAction(navKeys, "Menu", "menu", STEEL, "N")
menuKey.LayoutOrder = 10
local menuDot = alertDots["Loja"]:Clone()
menuDot.Parent = menuKey
local listHint = text(navKeys, "Tab mostra os jogadores", 12, DUST)
listHint.Name = "ListHint"
listHint.LayoutOrder = 12

-- Telas pequenas: as teclas moram numa gaveta aberta por um botão só.
local drawerOpen = false
local layout
local drawerButton = Theme.action(gui, "Menu", BONE, { Size = UDim2.fromOffset(72, 48), TextSize = 18, Radius = 6 })
drawerButton.Name = "MenuDrawer"
drawerButton.Visible = false
local drawerDot = stamp(drawerButton, "!", BRICK, 13)
drawerDot.TextColor3 = CHALK
drawerDot.Position = UDim2.new(1, -12, 0, -6)
drawerDot.Size = UDim2.fromOffset(18, 18)
drawerDot.ZIndex = 11
drawerDot.Visible = false
local function setDrawer(open)
	drawerOpen = open
	layout()
	if menuKey.Visible and open then Theme.pop(navigation, 0.04) end
end
drawerButton.Activated:Connect(function() setDrawer(not drawerOpen) end)
menuKey.Activated:Connect(function() setDrawer(not drawerOpen) end)
playerGui:GetAttributeChangedSignal("GalaxyMenuOpen"):Connect(function()
	if drawerOpen and playerGui:GetAttribute("GalaxyMenuOpen") then setDrawer(false) end
end)
for _, button in ipairs(buttons) do
	button.Activated:Connect(function() if drawerOpen then setDrawer(false) end end)
end

-- O aviso só "salta" quando aparece; nada pulsa continuamente.
local menuOpened = false
local function setAlert(name, visible)
	local dot = alertDots[name]
	task.defer(function()
		local any, tucked = false, false
		for menu, other in pairs(alertDots) do
			any = any or other.Visible
			tucked = tucked or other.Visible and not MAIN[menu]
		end
		drawerDot.Visible = any
		menuDot.Visible = tucked and not menuOpened -- só avisa do que está escondido atrás dela
	end)
	if not dot then return end
	if visible and not dot.Visible then
		dot.Visible = true
		Theme.pop(dot, 0.3)
	elseif not visible then
		dot.Visible = false
	end
end

playerGui:GetAttributeChangedSignal("GalaxySkyReady"):Connect(function() setAlert("Céu", playerGui:GetAttribute("GalaxySkyReady") == true) end)
setAlert("Céu", playerGui:GetAttribute("GalaxySkyReady") == true)
rankingData.AttributeChanged:Connect(function()
	if currentMenu == "Top 50" then render() end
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

playerGui:GetAttributeChangedSignal("GalaxyMenuClose"):Connect(function() closeMenu() end)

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
		[Enum.KeyCode.T] = "Top 50",
	}
	if input.KeyCode == Enum.KeyCode.N and menuKey.Visible and not currentMenu then
		setDrawer(not drawerOpen)
		return
	end
	local target = shortcuts[input.KeyCode]
	-- Sem menu da HUD aberto, a própria loja trata a tecla L.
	if target == "Loja" and not currentMenu then return end
	if target then toggleMenu(target) end
end)

-- ---------- Layout responsivo ----------
-- O meio da tela é do jogo. Tela larga: instrumentos no canto superior esquerdo,
-- uma coluna de quatro teclas à esquerda e, à direita, missão e próxima compra em
-- duas linhas curtas. Estreita (celular): instrumentos numa faixa fina e o
-- teclado inteiro numa gaveta.
local wideLayout = true
function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	local split = not wide and size.X >= 560 -- celular deitado
	wideLayout = wide

	-- Instrumentos.
	currencies.AnchorPoint = (wide or split) and Vector2.new(0, 0) or Vector2.new(0.5, 0)
	currencies.Position = wide and UDim2.fromOffset(12, 8) or split and UDim2.fromOffset(8, 4) or UDim2.new(0.5, 0, 0, 8)
	currencies.Size = wide and UDim2.fromOffset(396, 48) or split and UDim2.new(0.5, -20, 0, 48) or UDim2.new(1, -24, 0, 56)

	-- Teclado: uma coluna de teclas 72x64, ou três com o Menu aberto (larga);
	-- gaveta de quatro colunas (estreita).
	playerGui:SetAttribute("GalaxyDrawerOpen", drawerOpen and not wide) -- na estreita, rádio e avisos saem da frente
	local columns = wide and (drawerOpen and 3 or 1) or 4
	local rows = wide and 4 or math.ceil(#buttons / columns)
	menuKey.Visible = wide
	navGrid.HorizontalAlignment = wide and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center
	menuOpened = wide and drawerOpen
	setAlert(nil) -- refaz o "!" da tecla Menu
	listHint.Visible = wide and drawerOpen and UserInputService.KeyboardEnabled
	Theme.setText(menuKey, drawerOpen and "Fechar" or "Menu")
	for index, button in ipairs(buttons) do
		button.Visible = not wide or drawerOpen or MAIN[button.Name] == true
		button.LayoutOrder = wide and openSlot[button] or index
	end
	local drawerTop = split and 58 or 72
	drawerButton.Visible = not wide
	drawerButton.Position = UDim2.fromOffset(split and 8 or 12, drawerTop)
	Theme.setText(drawerButton, drawerOpen and "Fechar" or "Menu")
	navigation.Visible = wide or drawerOpen
	toasts.Visible = wide or not drawerOpen -- avisos não cobrem a gaveta
	navigation.ZIndex = 4
	navigation.AnchorPoint = wide and Vector2.new(0, 0.5) or Vector2.zero
	navigation.Position = wide and UDim2.new(0, 12, 0.5, 16) or UDim2.fromOffset(split and 8 or 12, drawerTop + 54)
	navigation.Size = UDim2.fromOffset(columns * 72 + (columns - 1) * 8 + 16, rows * 64 + (rows - 1) * 8 + 19)
	navKeys.Position = UDim2.fromOffset(8, 8)
	navKeys.Size = UDim2.new(1, -16, 1, -19)
	navGrid.CellSize = UDim2.fromOffset(72, 64)
	navGrid.CellPadding = UDim2.fromOffset(8, 8)
	for _, button in ipairs(navKeys:GetChildren()) do
		local hint = button:FindFirstChild("KeyHint")
		if hint then hint.Visible = wide and not UserInputService.TouchEnabled end
		local face = button:FindFirstChild("Face")
		local icon = face and face:FindFirstChild("Illustration")
		local iconScale = icon and icon:FindFirstChild("IconScale")
		if iconScale then iconScale.Scale = 1.1 end
	end

	-- Larga: abaixo do nível. Celular: ao lado do botão Menu ou abaixo dele.
	boostBar.AnchorPoint = Vector2.new(0, 0)
	boostBar.Position = wide and UDim2.fromOffset(12, 88) or split and UDim2.fromOffset(88, 58) or UDim2.fromOffset(12, 164)
	boostBar.Size = wide and UDim2.fromOffset(396, 28) or UDim2.new(0.5, -20, 0, 28)
	boostLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	for _, entry in pairs(boostChips) do
		entry.chip.Size = UDim2.fromOffset(wide and 168 or 128, 28)
	end
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	local boss = playerGui:GetAttribute("GalaxyBossBar") and not wide and 66 or 0 -- a barra do guardião fica em cima
	toasts.Position = wide and UDim2.new(0.5, 0, 0, 96 + boss) or UDim2.new(0.5, 0, 0, (split and 94 or 168) + boss)
	toasts.Size = UDim2.new(1, -40, 0, 168)
	local toastLimit = toasts:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", toasts)
	toastLimit.MaxSize = Vector2.new(400, 168)

	-- Cartão de compra: uma linha logo abaixo da missão (tela larga) ou no topo.
	goalCard.AnchorPoint = (wide or split) and Vector2.new(1, 0) or Vector2.new(0.5, 0)
	-- Celular: o alerta ocupa o lugar do rastreador de missão.
	goalCard.Position = wide and UDim2.new(1, -14, 0, 74) or split and UDim2.new(1, -10, 0, 40)
		or UDim2.new(0.5, 34, 0, 106)
	goalCard.Size = wide and UDim2.fromOffset(250, 58) or split and UDim2.new(0.36, 0, 0, 52)
		or UDim2.new(1, -92, 0, 64)
	goalDetail.Visible = not split and not wide
	local cardLimit = goalCard:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", goalCard)
	cardLimit.MaxSize = Vector2.new(wide and 250 or 420, 64)
	goalBadgeHolder.Position = wide and UDim2.fromOffset(5, 4) or split and UDim2.fromOffset(6, 1)
		or UDim2.fromOffset(8, 6)
	local left = wide and 60 or 64
	goalName.Position = UDim2.fromOffset(left, wide and 3 or split and 4 or 6)
	goalName.Size = UDim2.new(1, -(left + 8), 0, 22)
	goalDetail.Position = UDim2.fromOffset(left, 26)
	goalDetail.Size = UDim2.new(1, -(left + 8), 0, 16)
	goalTrack.Position = UDim2.fromOffset(left, wide and 32 or split and 28 or 44)
	goalTrack.Size = UDim2.new(1, -(left + 12), 0, wide and 16 or 14)
	goalButton.Position = UDim2.fromOffset(left - 2, 26)

	-- Mostradores: ícone menor e sem o do poder em telas estreitas.
	local compact = currencies.AbsoluteSize.X < 470
	for _, entry in ipairs(pills) do
		local badgeSize = compact and 24 or 32
		entry.badge.Visible = not (compact and entry == powerPill)
		entry.badge.Size = UDim2.fromOffset(badgeSize, badgeSize)
		entry.badge.Position = UDim2.new(0, compact and 8 or 10, 0.5, 0)
		local icon = entry.badge:FindFirstChild("Illustration")
		local scale = icon and icon:FindFirstChildOfClass("UIScale")
		if scale then scale.Scale = (badgeSize * 0.72) / 32 end
		local inset = entry.badge.Visible and (compact and 38 or 50) or 10
		entry.caption.Position = UDim2.fromOffset(inset, compact and 4 or 6)
		entry.caption.Size = UDim2.new(1, -(inset + 6), 0, 14)
		local meterHeight = entry.track and 6 or 0
		entry.value.Position = UDim2.fromOffset(inset, compact and 17 or 20)
		entry.value.Size = UDim2.new(1, -(inset + 6), 0, (compact and 24 or 28) - meterHeight - (entry.track and 2 or 0))
		if entry.track then
			entry.track.Position = UDim2.new(0, inset, 1, -10)
			entry.track.Size = UDim2.new(1, -(inset + 10), 0, meterHeight)
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
currencies:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
playerGui:GetAttributeChangedSignal("GalaxyBossBar"):Connect(layout)

local function updateGoal(s)
	local full = s.Full == true
	local goal = nextGoal(s)
	local key
	if full then
		goalMode = "full"
		key = "full"
		goalName.Text = "Mochila cheia"
		goalDetail.Text = "Leve a carga à Estação de Venda."
		goalAmount.Text = Theme.compact(s.Weight) .. "/" .. Theme.compact(s.Capacity)
		goalFill.BackgroundColor3 = BRICK
		goalFill.Size = UDim2.fromScale(1, 1)
		goalStroke.Color = BRICK
		goalStroke.Thickness = 2
		Theme.setText(goalButton, "Ir vender")
		Theme.setTint(goalButton, ORANGE)
	elseif goal then
		goalMode = "goal"
		goalKind, goalEgg = goal.Kind, goal.Id
		key = goal.Id .. (s.Credits >= goal.Price and "+" or "") -- salta também quando passa a caber no saldo
		goalName.Text = goal.Name
		goalDetail.Text = goal.Detail
		local ratio = math.clamp(s.Credits / goal.Price, 0, 1)
		goalAmount.Text = ratio >= 1 and "Dá para comprar"
			or (Theme.compact(s.Credits) .. "/" .. Theme.compact(goal.Price) .. " Cr")
		goalFill.BackgroundColor3 = ratio >= 1 and MOSS or MUSTARD
		Theme.tween(goalFill, Theme.Motion.Enter, { Size = UDim2.fromScale(ratio, 1) })
		goalStroke.Color = ratio >= 1 and MOSS or SHADOW
		goalStroke.Thickness = ratio >= 1 and 2 or 1
		Theme.setText(goalButton, goal.Kind == "Reinforce" and "Reforçar" or goal.Kind == "Egg" and "Ir ao OVNI" or "Comprar")
		Theme.setTint(goalButton, ORANGE)
	else
		goalMode = "goal"
		key = "done"
		goalName.Text = "Nada mais na loja."
		goalDetail.Text = "A Orion agradece o serviço."
		goalAmount.Text = "100%"
		goalFill.Size = UDim2.fromScale(1, 1)
		goalFill.BackgroundColor3 = MUSTARD
		goalStroke.Color = SHADOW
		goalStroke.Thickness = 1
	end
	if key ~= goalBadgeKey then
		goalBadgeKey = key
		if goalBadge then goalBadge:Destroy() end
		local kind = full and "pack" or goal and goal.Icon or "star"
		local color = full and BRICK or goal and goal.Color or MUSTARD
		if goal and not full then
			goalBadge = Portrait.show(goalBadgeHolder, goal.Portrait and "Tool" or goal.Kind, goal.Portrait or goal.Id, { Size = 48, Color = color })
		else
			goalBadge = Theme.badge(goalBadgeHolder, kind, color, 48)
		end
		Theme.pop(goalCard, 0.05)
	end
	-- Na tela larga, a barra vira botão quando dá para agir. Na estreita, o
	-- cartão só aparece com a mochila cheia (e o toque nele mostra o caminho).
	goalButton.Visible = wideLayout and (full or goal ~= nil and s.Credits >= goal.Price)
	goalTrack.Visible = not goalButton.Visible
	goalCard.Visible = wideLayout or full
end

-- ---------- Boas-vindas (depois da tela de carregamento) ----------
-- Placa cor osso que desce, fica um instante e sobe de volta.
task.spawn(function()
	local waited = 0
	while playerGui:FindFirstChild("GalaxyLoading") and waited < 20 do
		waited += task.wait(0.2)
	end
	local sign = Instance.new("Frame")
	sign.Name = "Welcome"
	sign.AnchorPoint = Vector2.new(0.5, 0)
	sign.Size = UDim2.new(1, -48, 0, 104)
	plate(sign, BONE, 4, 5)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(400, 104)
	limit.Parent = sign
	local band = Instance.new("Frame")
	band.BackgroundColor3 = ORANGE
	band.BorderSizePixel = 0
	band.Size = UDim2.new(1, 0, 0, 8)
	band.Parent = sign
	Theme.round(band, 5)
	local tag = stamp(sign, "BASE T-01", CHARCOAL, 11)
	tag.TextColor3 = BONE
	tag.Position = UDim2.fromOffset(16, 16)
	tag.Size = UDim2.fromOffset(80, 18)
	local title = text(sign, "Terra Nova", 40, INK, DISPLAY)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(16, 36)
	title.Size = UDim2.new(1, -32, 0, 40)
	Theme.fitText(title, 40, 20)
	local subtitle = text(sign, "Companhia de Mineração Orion. Bom turno.", 14, INK)
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Position = UDim2.fromOffset(16, 76)
	subtitle.Size = UDim2.new(1, -32, 0, 18)
	Theme.fitText(subtitle, 14, 9)
	local shown = UDim2.new(0.5, 0, 0.18, 0)
	local hidden = UDim2.new(0.5, 0, 0, -140)
	local still = Theme.reducedMotion(stage)
	sign.Position = still and shown or hidden
	sign.Parent = stage
	if not still then
		TweenService:Create(sign, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = shown }):Play()
	end
	task.delay(3.8, function()
		if Theme.reducedMotion(stage) then
			sign:Destroy()
			return
		end
		TweenService:Create(sign, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = hidden }):Play()
		Debris:AddItem(sign, 0.4)
	end)
end)

-- ---------- Tutorial curto (só para perfis novos, uma vez) ----------
local tutorialShown = false
local function showTutorial()
	if tutorialShown then return end
	tutorialShown = true
	-- Só depois da cena de entrada (o contador de fechar sozinho começa aqui).
	while playerGui:GetAttribute("GalaxyCutscene") do task.wait(0.2) end
	task.wait(4) -- a placa de chegada aparece primeiro, sozinha
	local sheet = Instance.new("Frame")
	sheet.Name = "Tutorial"
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.55)
	sheet.Size = UDim2.new(0.9, 0, 0, 304)
	plate(sheet, CHARCOAL, 4, 5)
	sheet.Parent = stage
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(520, 304)
	limit.Parent = sheet
	local band = Instance.new("Frame")
	band.BackgroundColor3 = GRAPHITE
	band.BorderSizePixel = 0
	band.Size = UDim2.new(1, 0, 0, 44)
	band.Parent = sheet
	Theme.round(band, 5)
	local header = text(band, "Seu primeiro turno", 20, CHALK, DISPLAY)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Position = UDim2.fromOffset(16, 0)
	header.Size = UDim2.new(1, -32, 1, 0)
	Theme.fitText(header, 20, 12)
	local steps = {
		{ "gem", TEAL, UserInputService.TouchEnabled and "Siga a linha laranja até a mina, toque num minério e segure."
			or "Siga a linha laranja até a mina, clique num minério e segure." },
		{ "coin", MUSTARD, "Mochila cheia? A linha leva você até a venda." },
		{ "shop", ORANGE, "Gaste na Loja Orion: ferramenta e mochila melhores." },
		{ "egg", PLUM, "Abra um ovo no OVNI pequeno. O primeiro pet já dá bônus." },
	}
	for index, step in ipairs(steps) do
		local y = 52 + (index - 1) * 48
		local number = stamp(sheet, tostring(index), BONE, 13)
		number.Font = MONO
		number.Position = UDim2.fromOffset(16, y + 10)
		number.Size = UDim2.fromOffset(20, 20)
		local badge = Theme.badge(sheet, step[1], step[2], 40)
		badge.Position = UDim2.fromOffset(44, y)
		local line = text(sheet, step[3], 15, CHALK)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Position = UDim2.fromOffset(96, y)
		line.Size = UDim2.new(1, -112, 0, 40)
		Theme.fitText(line, 15, 9)
	end
	local ok = Theme.action(sheet, "Entendido", ORANGE, { Size = UDim2.fromOffset(176, 44), TextSize = 17 })
	ok.AnchorPoint = Vector2.new(0.5, 1)
	ok.Position = UDim2.new(0.5, 0, 1, -12)
	ok.Activated:Connect(function() sheet:Destroy() end)
	-- Abrir qualquer menu ou a loja fecha a folha: ela não pode cobrir o que o
	-- jogador pediu para ver.
	local watchers = {}
	for _, name in ipairs({ "GalaxyShopOpen", "GalaxyMenuOpen", "GalaxyHangarOpen" }) do
		table.insert(watchers, playerGui:GetAttributeChangedSignal(name):Connect(function()
			if playerGui:GetAttribute(name) then sheet:Destroy() end
		end))
	end
	sheet.Destroying:Connect(function()
		for _, watcher in ipairs(watchers) do watcher:Disconnect() end
	end)
	-- O rádio do ORBI espera esta folha ser fechada.
	playerGui:SetAttribute("GalaxyTutorialOpen", true)
	sheet.Destroying:Connect(function() playerGui:SetAttribute("GalaxyTutorialOpen", false) end)
	Theme.pop(sheet, 0.05)
	task.delay(40, function() if sheet.Parent then sheet:Destroy() end end)
end

-- ---------- Abertura de ovos (gacha) ----------
-- O resultado já vem sorteado do servidor; aqui só a apresentação:
-- os ovos tremem, racham num clarão e revelam os pets com a cor da raridade.
-- Funciona para 1 ou 3 ovos (lado a lado). Raios só para raro ou melhor.
local function findEgg(id)
	for _, egg in ipairs(Config.Eggs) do
		if egg.Id == id then return egg end
	end
	return nil
end

local rarityRank = { ["Comum"] = 1, ["Incomum"] = 2, ["Raro"] = 3, ["Épico"] = 4, ["Lendário"] = 5, Secreto = 6 }

local hatching = false
local hatchQueue = {}
local playHatch

local function slotX(index, count)
	if count == 1 then return 0.5 end
	return 0.5 + (index - (count + 1) / 2) * 0.3
end

local function buildShell(holder, egg, x, size)
	local shell = Portrait.show(holder, "Egg", egg.Id, { Size = size * 1.5, Bare = true })
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.fromScale(x, 0.42)
	shell.ZIndex = 3
	return shell
end

-- Revela um pet no lugar do ovo; `size` reduz tudo quando são 3.
local function revealOne(holder, hatch, x, size)
	local pet = findPet(hatch.PetId)
	if not pet then return end
	local color = Color3.fromHex(pet.Color)
	local rarityColor = Color3.fromHex(Config.Rarities[pet.Rarity] or "#E9E1CF")
	local scale = size / 150
	if not hatch.Duplicate and (rarityRank[pet.Rarity] or 1) >= 3 then
		Theme.rays(holder, { Color = rarityColor, Alt = color, Length = 380 * scale, Width = 26 * scale, Count = 10,
			Position = UDim2.fromScale(x, 0.42), Transparency = 0.55 })
	end
	local portrait = Portrait.show(holder, "Pet", pet.Id, { Size = size, Level = hatch.Level, Color = color })
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.Position = UDim2.fromScale(x, 0.42)
	portrait.ZIndex = 3
	Theme.pop(portrait, 0.3)
	local function line(value, textSize, textColor, y, height, background)
		local label = Theme.title(holder, value, textSize, background and INK or textColor)
		label.TextStrokeColor3 = SHADOW
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(x, 0, 0.42, y)
		label.Size = UDim2.fromOffset(math.max(size * 2.6, 150), height)
		label.ZIndex = 4
		Theme.fitText(label, textSize, 9)
		if background then
			label.TextStrokeTransparency = 1
			label.BackgroundTransparency = 0
			label.BackgroundColor3 = background
			label.Size = UDim2.fromOffset(size * 0.85, height)
			Theme.round(label, 3)
			outline(label, SHADOW, 1)
		end
		return label
	end
	local top = size * 0.56
	line(Theme.upper(pet.Rarity), 18 * scale + 4, INK, top, 26 * scale + 4, rarityColor)
	line(PetFusion.title(Config, pet, hatch.Level), 44 * scale + 6, CHALK, top + 32 * scale + 4, 48 * scale + 6)
	local detail = hatch.Copied and (hatch.Copies >= Config.PetFusion.Copies and "Repetido. Já dá para fundir!" or "Repetido " .. hatch.Copies .. " de " .. Config.PetFusion.Copies .. " para a fusão")
		or hatch.Duplicate and ("Repetido. +" .. Theme.compact(hatch.Refund) .. " Cr")
		or ("Novo. +" .. math.round(pet.Bonus * 100) .. "% de poder")
	local detailLabel = line(detail, 20 * scale + 4, hatch.Duplicate and not hatch.Copied and DUST or MUSTARD, top + 82 * scale + 8, 24 * scale + 6)
	detailLabel.Font = MONO
	if hatch.Copied then
		local stars, setStars = Theme.pips(holder, 14 * scale + 2, Config.PetFusion.Copies)
		stars.AnchorPoint = Vector2.new(0.5, 0)
		stars.Position = UDim2.new(x, 0, 0.42, size * 0.5 - 24 * scale - 4) -- sobre o pé do retrato: cabe no celular deitado
		stars.ZIndex = 5
		setStars(math.min(hatch.Copies, Config.PetFusion.Copies))
		Theme.pop(stars, 0.4)
	end
	if hatch.Pity then
		line("RARO GARANTIDO", 14 * scale + 4, INK, -size * 0.75, 22 * scale + 4, MUSTARD)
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
	-- Missão cumprida e nível novo esperam a revelação acabar (Progression.client).
	playerGui:SetAttribute("GalaxyHatching", true)
	local count = #list
	-- Fundo escuro na tela inteira: a revelação não disputa com a loja atrás.
	local curtain = Instance.new("Frame")
	curtain.Name = "HatchCurtain"
	curtain.Active = true
	curtain.BackgroundColor3 = SHADOW
	curtain.BackgroundTransparency = 0.12
	curtain.BorderSizePixel = 0
	curtain.Position = UDim2.fromOffset(0, -80)
	curtain.Size = UDim2.new(1, 0, 1, 160)
	curtain.Parent = stage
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
			curtain:Destroy()
			hatching = false
			local nextList = table.remove(hatchQueue, 1)
			if nextList then
				playHatch(nextList)
			else
				playerGui:SetAttribute("GalaxyHatching", false)
			end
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
			local rank = pet and rarityRank[pet.Rarity] or 1
			if not hatch.Duplicate then best = math.max(best, rank) end
			-- Com 3 ovos, um pequeno atraso entre cada revelação dá suspense.
			task.delay((index - 1) * (count > 1 and 0.35 or 0), function()
				if holder.Parent then revealOne(holder, hatch, slotX(index, count), size) end
			end)
		end
		Sound.play("reward", best >= 3 and 1.5 or best > 0 and 1.25 or 1)
		if best > 0 then Theme.confetti(stage, best >= 3 and 70 or 36) end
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
	local label = Theme.title(holder, (count > 1 and (count .. "x ") or "") .. egg.Name, 26, CHALK)
	label.TextStrokeColor3 = SHADOW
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
		flash.BackgroundColor3 = BONE
		flash.BackgroundTransparency = 0.2
		flash.BorderSizePixel = 0
		flash.ZIndex = 40
		flash.Parent = stage
		TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(flash, 0.4)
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
		local coin = Theme.badge(stage, "coin", MUSTARD, 28)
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
			if index == amount then Theme.pop(creditsPill.frame, 0.1) end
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
local wasFull = false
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
			elseif goal.Kind == "Backpack" and not s.OwnedBackpacks[goal.Id] and goal.Capacity > bestCapacity(s) then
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
	setAlert("Loja", #upgrades > 0 or perkReady)
	setAlert("Renascer", s.RebirthCost ~= nil and s.Credits >= s.RebirthCost)
	setAlert("Mochila", s.Full == true)
	setAlert("Prêmio", s.DailyAvailable == true)
	setAlert("Missões", false)
	local zoneReady = false
	for _, zone in ipairs(Config.Zones) do
		if zone.Price > 0 and not (s.Zones and s.Zones[zone.Id]) and s.Level >= zone.Level and s.Credits >= zone.Price
			and not ArtStyle.guardianInTheWay(zone, s) and not ArtStyle.depthInTheWay(zone, s) and (not zone.Requires or zone.Requires == "Starter" or (s.Zones and s.Zones[zone.Requires])) then
			zoneReady = true
		end
	end
	setAlert("Áreas", zoneReady)
	setAlert("Premium", false)
	-- Anuncia uma vez por sessão cada item que passa a caber no saldo
	-- (na primeira mensagem só registra, para não encher a tela ao entrar).
	local fresh
	for _, goal in ipairs(upgrades) do
		if not announced[goal.Id] then
			announced[goal.Id] = true
			fresh = fresh or goal
		end
	end
	-- Só fala do mesmo item que o cartão "Próxima compra": um conselho por vez.
	local goal = nextGoal(s)
	-- Na tela larga o próprio cartão vira botão: não precisa de aviso no meio.
	if fresh and alertsReady and not wideLayout and goal and goal.Id == fresh.Id then
		notify("Já dá para comprar: " .. fresh.Name .. "!", "success")
	end
	alertsReady = true
end

-- ---------- Lista de jogadores do Roblox ----------
-- No computador ela nasce aberta bem em cima da missão e da próxima compra.
-- Começa recolhida; a tecla Tab mostra e, daí em diante, o Roblox cuida dela.
if UserInputService.KeyboardEnabled then
	local wanted = false
	local function apply()
		if not playerGui:GetAttribute("GalaxyCutscene") then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, wanted)
		end
	end
	apply()
	-- A cena de entrada devolve a lista como a encontrou: recolhe de novo depois dela.
	playerGui:GetAttributeChangedSignal("GalaxyCutscene"):Connect(function() task.defer(apply) end)
	local waiting
	waiting = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.Tab or playerGui:GetAttribute("GalaxyCutscene") then return end
		waiting:Disconnect()
		wanted = true
		apply()
	end)
end

-- ---------- Chat do Roblox ----------
-- No computador ele abre em cima dos Créditos e das teclas. Aqui vai para o canto de
-- baixo à direita, menor. No celular fica como o Roblox entrega (fechado).
if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
	local function place(chat)
		if not chat:IsA("ChatWindowConfiguration") then return end
		chat.HorizontalAlignment = Enum.HorizontalAlignment.Right
		chat.VerticalAlignment = Enum.VerticalAlignment.Bottom
		chat.WidthScale, chat.HeightScale = 0.75, 0.6
	end
	local TextChatService = game:GetService("TextChatService")
	for _, child in ipairs(TextChatService:GetChildren()) do place(child) end
	TextChatService.ChildAdded:Connect(place)
end

local dailyPrompted = false
local settingsApplied = false
ClientState.Subscribe(function(snapshot)
	-- Pedido recusado por distância: mostra o caminho (o texto já veio do servidor).
	if snapshot.GoTo == "Shop" then
		local planet = Players.LocalPlayer:GetAttribute("CurrentPlanet")
		local planets = workspace:FindFirstChild("Planets")
		local model = planet and planets and planets:FindFirstChild(planet)
		local terminal = model and model:FindFirstChild("ShopTerminal")
		if terminal then
			locatePart(terminal, "a loja", true)
		else
			locate("Shop", "PurchaseDesk", "a Loja Orion", true)
		end
	end
	-- Prêmio diário: abre sozinho uma vez por sessão, depois da placa de entrada.
	if not dailyPrompted and snapshot.DailyAvailable then
		dailyPrompted = true
		task.delay(6, function()
			while playerGui:GetAttribute("GalaxyCutscene") do task.wait(0.25) end
			task.wait(6) -- deixa o jogador se situar depois da cena de entrada
			while playerGui:GetAttribute("GalaxyBossBar") do task.wait(1) end -- nunca no meio de uma luta
			if state and state.DailyAvailable and not currentMenu and not playerGui:GetAttribute("GalaxyMenuOpen")
				and not stage:FindFirstChild("Tutorial") then
				openMenu("Prêmio")
			end
		end)
	end
	if snapshot.DailyClaim then
		Theme.confetti(stage, 48)
		Sound.play("reward", 1.3)
	end
	local previous = state
	state = snapshot
	if not previous and snapshot.MissionIndex == 1 and snapshot.Xp == 0 then
		playerGui:SetAttribute("GalaxyTutorialOpen", true)
		task.delay(5, showTutorial) -- depois da placa de Terra Nova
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

	-- Créditos: contagem animada e "+N" nos ganhos (só quando o saldo muda).
	if lastCredits == nil or Theme.reducedMotion(gui) then
		if creditsTween then creditsTween:Cancel() end
		displayedCredits.Value = snapshot.Credits
		creditsPill.value.Text = Theme.compact(snapshot.Credits)
	elseif snapshot.Credits ~= lastCredits then
		if creditsTween then creditsTween:Cancel() end
		creditsTween = TweenService:Create(displayedCredits, Theme.Motion.Count, { Value = snapshot.Credits })
		creditsTween:Play()
		Theme.pop(creditsPill.frame, 0.08)
		local delta = snapshot.Credits - lastCredits
		floatFrom(creditsPill, (delta > 0 and "+" or "") .. Theme.compact(delta) .. " Cr", delta > 0 and MUSTARD or BRICK)
		if delta > 0 then Sound.play("reward") end
		if delta > 0 and snapshot.Tone == "sale" then coinBurst(math.clamp(delta // 20, 4, 12)) end
	end
	lastCredits = snapshot.Credits

	-- Carga: medidor, aviso de mochila cheia (uma vez, ao encher) e coletas.
	local full = snapshot.Full == true
	cargoPill.value.Text = Theme.compact(snapshot.Weight) .. "/" .. Theme.compact(snapshot.Capacity)
	cargoPill.value.TextColor3 = full and BRICK or CHALK
	cargoPill.caption.Text = full and "Mochila cheia" or "Carga"
	cargoPill.caption.TextColor3 = full and BRICK or DUST
	local ratio = snapshot.Capacity > 0 and snapshot.Weight / snapshot.Capacity or 0
	if ratio ~= cargoRatio then
		cargoRatio = ratio
		setFill(cargoFill, ratio)
	end
	cargoFill.BackgroundColor3 = full and BRICK or ratio >= 0.8 and ORANGE or TEAL
	if full and not wasFull and previous then
		Theme.pop(cargoPill.frame, 0.12)
	end
	wasFull = full

	-- Poder: valor total e progresso do treino até o limite da mochila.
	powerPill.value.Text = Theme.compact(snapshot.Power)
	local maxed = snapshot.TrainingPower >= snapshot.PowerCap
	-- Treino completo não precisa de contagem nem de barra: some até o limite subir.
	powerPill.caption.Text = maxed and "Poder" or string.format("Poder, treino %d/%d", snapshot.TrainingPower, snapshot.PowerCap)
	powerPill.track.Visible = not maxed
	setFill(trainingFill, maxed and 1 or snapshot.TrainingClicks / Config.TrainingClicksPerPoint)
	if previous and snapshot.Power > previous.Power then
		Theme.pop(powerPill.frame, 0.1)
	end

	table.clear(boostRemaining)
	for kind, left in pairs(snapshot.Boosts or {}) do boostRemaining[kind] = left end
	paintBoosts()

	-- Poder atual para as placas dos minérios (apresentação; o servidor calcula o dano).
	playerGui:SetAttribute("GalaxyPower", snapshot.Power)
	updateGoal(snapshot)
	updateAlerts(snapshot)

	-- Notificações: coletas já aparecem no contador; a loja mostra as próprias mensagens.
	if snapshot.Hatches and #snapshot.Hatches > 0 then
		playHatch(snapshot.Hatches)
	elseif snapshot.Message and snapshot.Tone ~= "pickup"
		and (snapshot.GoTo or not playerGui:GetAttribute("GalaxyShopOpen")) then
		-- A fusão conta o resultado no painel da própria máquina (FusionStand.client).
		if not snapshot.Fusion then notify(snapshot.Message, snapshot.Tone) end
	end
	render()
end)
-- O pedido do estado inicial (com novas tentativas) fica em ClientState.
