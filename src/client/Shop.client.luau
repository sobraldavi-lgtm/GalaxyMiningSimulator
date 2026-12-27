-- Loja Orion v6: ficha de almoxarifado. Cada item é uma linha com código,
-- nome, dados em fonte de instrumento, preço em Créditos e botão de compra.
-- Ovos aparecem como caixotes etiquetados. Só apresentação: saldo, preços e
-- posse são validados no servidor.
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
-- Paleta "Companhia de Mineração Orion" (chaves novas do tema, com reserva).
local P = {
	Charcoal = C.Charcoal or Color3.fromHex("#1F2326"),
	Graphite = C.Graphite or Color3.fromHex("#2C3236"),
	Bone = C.Bone or Color3.fromHex("#E9E1CF"),
	Ink = C.Ink,
	Chalk = C.Chalk or Color3.fromHex("#F2EDE3"),
	Dust = C.Dust or Color3.fromHex("#A39E92"),
	Orange = C.Orange,
	Mustard = C.Gold,
	Moss = C.Moss or Color3.fromHex("#6BA34A"),
	Teal = C.Teal or Color3.fromHex("#2F7F86"),
	Brick = C.Brick or Color3.fromHex("#C2412D"),
	Plum = C.Plum,
	Shadow = C.Shadow or Color3.fromHex("#121416"),
}
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local MONO = Theme.Font.Mono or pickFont("RobotoMono", Enum.Font.Code)

-- ---------- Catálogo (derivado da configuração compartilhada) ----------
local categories = {
	{ Id = "Backpacks", Name = "Mochilas", Icon = "pack", Accent = P.Orange, Code = "MC" },
	{ Id = "Tools", Name = "Ferramentas", Icon = "drill", Accent = P.Bone, Code = "FR" },
	{ Id = "Pets", Name = "Ovos", Icon = "egg", Accent = P.Moss, Code = "OV" },
	{ Id = "Perks", Name = "Fragmentos", Icon = "star", Accent = P.Plum, Code = "FG" },
}
local categoryCode = {}
for _, category in ipairs(categories) do categoryCode[category.Id] = category.Code end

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

-- ---------- Peças de desenho ----------
local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Etiqueta curta (código, contador, carimbo): fundo chapado e texto tinta.
local function tag(parent, text, size, background, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = background or P.Bone
	label.BorderSizePixel = 0
	label.Font = font or MONO
	label.Text = text
	label.TextColor3 = color or P.Ink
	label.TextSize = size
	label.Parent = parent
	Theme.round(label, 2)
	edge(label, P.Shadow, 1)
	return label
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

-- Caixote de transporte (ovo): tábuas, cantoneiras e etiqueta de carga.
local function crate(parent, color, size)
	local box = Instance.new("Frame")
	box.Name = "Crate"
	box.Size = UDim2.fromOffset(size, size)
	box.BackgroundColor3 = color:Lerp(P.Graphite, 0.45)
	box.BorderSizePixel = 0
	box.Rotation = -2
	Theme.round(box, 3)
	edge(box, P.Shadow, 1.5)
	box.Parent = parent
	local dark = color:Lerp(P.Shadow, 0.55)
	for _, y in ipairs({ 0.22, 0.72 }) do
		local slat = Instance.new("Frame")
		slat.AnchorPoint = Vector2.new(0, 0.5)
		slat.Position = UDim2.fromScale(0, y)
		slat.Size = UDim2.new(1, 0, 0, math.max(2, size // 14))
		slat.BackgroundColor3 = dark
		slat.BorderSizePixel = 0
		slat.Parent = box
	end
	for _, x in ipairs({ 0, 1 }) do
		local post = Instance.new("Frame")
		post.AnchorPoint = Vector2.new(x, 0)
		post.Position = UDim2.fromScale(x, 0)
		post.Size = UDim2.new(0, math.max(3, size // 10), 1, 0)
		post.BackgroundColor3 = dark
		post.BorderSizePixel = 0
		post.Parent = box
	end
	local label = tag(box, "OVO", math.max(8, size // 5), P.Bone, P.Ink)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.47)
	label.Size = UDim2.new(0.62, 0, 0, math.max(10, size // 3.6))
	label.Rotation = 2
	return box
end

-- ---------- Janela ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyShop"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local shop = Theme.window(gui, "LJ-01  Loja Orion", { MaxSize = Vector2.new(860, 520), Accent = P.Orange, Icon = "shop" })
local header = shop.Header
local body = shop.Body

-- Saldo no cabeçalho: visor de instrumento com o ícone de Créditos.
local pill = Instance.new("Frame")
pill.AnchorPoint = Vector2.new(1, 0.5)
pill.Position = UDim2.new(1, -62, 0.5, 0)
pill.Size = UDim2.fromOffset(160, 32)
pill.BackgroundColor3 = P.Charcoal
pill.BorderSizePixel = 0
pill.ZIndex = 3
Theme.round(pill, 4)
edge(pill, P.Shadow, 1)
pill.Parent = header
local coin = Theme.badge(pill, "coin", P.Mustard, 26)
coin.AnchorPoint = Vector2.new(0, 0.5)
coin.Position = UDim2.new(0, 4, 0.5, 0)
coin.ZIndex = 4
local creditsLabel = text(pill, "0", 18, P.Mustard, MONO)
creditsLabel.TextXAlignment = Enum.TextXAlignment.Right
creditsLabel.Position = UDim2.fromOffset(34, 0)
creditsLabel.Size = UDim2.new(1, -42, 1, 0)
creditsLabel.ZIndex = 4
Theme.fitText(creditsLabel, 18, 10)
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
sideList.Padding = UDim.new(0, 10)
sideList.SortOrder = Enum.SortOrder.LayoutOrder
sideList.Parent = sidebar

-- Ficha de itens
local panel = Instance.new("Frame")
panel.Position = UDim2.fromOffset(124, 0)
panel.Size = UDim2.new(1, -124, 1, -42)
panel.BackgroundColor3 = P.Charcoal
panel.BorderSizePixel = 0
Theme.round(panel, 4)
edge(panel, P.Shadow, 1)
panel.Parent = body

local scroller = Instance.new("ScrollingFrame")
scroller.BackgroundTransparency = 1
scroller.BorderSizePixel = 0
scroller.Size = UDim2.fromScale(1, 1)
scroller.CanvasSize = UDim2.new()
scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroller.ScrollBarThickness = 6
scroller.ScrollBarImageColor3 = P.Dust
scroller.Parent = panel
Theme.padding(scroller, 10)
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scroller

-- Cabeçalho da ficha (colunas).
local columns = Instance.new("Frame")
columns.Name = "Columns"
columns.LayoutOrder = -1
columns.BackgroundTransparency = 1
columns.Size = UDim2.new(1, -8, 0, 16)
columns.Parent = scroller
local columnItem = text(columns, "CÓD.   ITEM", 11, P.Dust, MONO)
columnItem.Position = UDim2.fromOffset(60, 0)
columnItem.Size = UDim2.new(0.5, -60, 1, 0)
local columnPrice = text(columns, "PREÇO", 11, P.Dust, MONO)
columnPrice.AnchorPoint = Vector2.new(1, 0)
columnPrice.Position = UDim2.new(1, -136, 0, 0)
columnPrice.Size = UDim2.fromOffset(92, 16)
columnPrice.TextXAlignment = Enum.TextXAlignment.Right

-- Faixa inferior: mensagem do servidor ou dica
local toast = Instance.new("Frame")
toast.AnchorPoint = Vector2.new(0, 1)
toast.Position = UDim2.new(0, 124, 1, 0)
toast.Size = UDim2.new(1, -124, 0, 34)
toast.Visible = false
toast.BackgroundColor3 = P.Graphite
toast.BorderSizePixel = 0
Theme.round(toast, 4)
edge(toast, P.Shadow, 1)
toast.Parent = body
local toastStripe = Instance.new("Frame")
toastStripe.Size = UDim2.new(0, 6, 1, 0)
toastStripe.BackgroundColor3 = P.Mustard
toastStripe.BorderSizePixel = 0
toastStripe.Parent = toast
local toastText = text(toast, "", 15, P.Chalk)
toastText.Position = UDim2.fromOffset(16, 0)
toastText.Size = UDim2.new(1, -28, 1, 0)
toastText.TextTruncate = Enum.TextTruncate.None
Theme.fitText(toastText, 15, 9)

local hint = text(body, "Balcão da Loja Orion. Criaturas no OVNI de resgate.", 12, P.Dust, Theme.Font.Body)
hint.AnchorPoint = Vector2.new(0, 1)
hint.Position = UDim2.new(0, 128, 1, 0)
hint.Size = UDim2.new(1, -128, 0, 34)
hint.TextTruncate = Enum.TextTruncate.None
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
local toneColors = { success = P.Moss, error = P.Brick, warning = P.Orange, sale = P.Mustard }

local function say(message, tone)
	toastId += 1
	local id = toastId
	toastText.Text = message
	toastStripe.BackgroundColor3 = toneColors[tone] or P.Mustard
	toast.Visible = true
	hint.Visible = false
	Theme.pop(toast, 0.04)
	if tone == "success" then
		Sound.play("reward", 1.1)
	end
	task.delay(2.8, function()
		if id == toastId then
			toast.Visible = false
			hint.Visible = true
		end
	end)
end

-- Linha da ficha: sombra sólida deslocada + face grafite com o conteúdo.
local function makeCard(item)
	local isEgg = item.Kind == "Egg"
	local card = Instance.new("Frame")
	card.Name = item.Id
	card.LayoutOrder = item.Order
	card.BackgroundTransparency = 1
	card.Size = UDim2.new(1, -8, 0, isEgg and 100 or 72)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Position = UDim2.fromOffset(3, 3)
	shadow.Size = UDim2.new(1, -3, 1, -3)
	shadow.BackgroundColor3 = P.Shadow
	shadow.BorderSizePixel = 0
	Theme.round(shadow, 4)
	shadow.Parent = card
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, -3, 1, -3)
	face.BackgroundColor3 = P.Graphite
	face.BorderSizePixel = 0
	face.ZIndex = 2
	Theme.round(face, 4)
	local rowEdge = edge(face, P.Shadow, 1)
	face.Parent = card
	-- Faixa lateral: musgo quando em uso, laranja na próxima meta.
	local stripe = Instance.new("Frame")
	stripe.Name = "Stripe"
	stripe.Size = UDim2.new(0, 4, 1, 0)
	stripe.BackgroundColor3 = P.Moss
	stripe.BorderSizePixel = 0
	stripe.Visible = false
	stripe.ZIndex = 3
	stripe.Parent = face

	-- Ícone: caixote para ovos, adesivo plano para o resto.
	local icon
	if isEgg then
		icon = crate(face, item.Color, 44)
	else
		icon = Theme.badge(face, item.Icon, item.Color, 44)
	end
	icon.AnchorPoint = Vector2.new(0, 0)
	icon.Position = UDim2.fromOffset(10, isEgg and 10 or 12)
	icon.ZIndex = 3

	-- Selo do planeta de origem e cadeado dos ovos de planeta.
	if item.Planet then
		local planet = ArtStyle.planet(item.Planet)
		local seal = Theme.badge(face, ArtStyle.planetIcon(item.Planet), planet and Color3.fromHex(planet.Color) or item.Color, 20)
		seal.Name = "PlanetSeal"
		seal.AnchorPoint = Vector2.new(0.5, 0.5)
		seal.Position = UDim2.fromOffset(50, isEgg and 52 or 54)
		seal.ZIndex = 4
	end
	local zoneLock
	if item.Zone then
		zoneLock = Theme.badge(face, "lock", C.Gray, 20)
		zoneLock.AnchorPoint = Vector2.new(0.5, 0.5)
		zoneLock.Position = UDim2.fromOffset(14, isEgg and 52 or 54)
		zoneLock.ZIndex = 4
		zoneLock.Visible = false
	end

	local code = tag(face, string.format("%s-%02d", categoryCode[item.Category] or "IT", item.Order), 11)
	code.Position = UDim2.fromOffset(62, 8)
	code.Size = UDim2.fromOffset(48, 16)
	code.ZIndex = 3

	local name = text(face, item.Name, 16, P.Chalk)
	name.Position = UDim2.fromOffset(116, 5)
	name.ZIndex = 3

	-- Carimbo "Próxima" (meta atual da categoria).
	local ribbon = tag(face, "PRÓXIMA", 11, P.Orange, P.Ink, Theme.Font.Label)
	ribbon.AnchorPoint = Vector2.new(0, 0.5)
	ribbon.Rotation = -4
	ribbon.Size = UDim2.fromOffset(66, 16)
	ribbon.Visible = false
	ribbon.ZIndex = 4

	local primary = text(face, "", 13, P.Chalk, MONO)
	primary.RichText = true
	primary.Position = UDim2.fromOffset(62, 28)
	primary.ZIndex = 3
	local secondary = text(face, "", 12, P.Dust, Theme.Font.Body)
	secondary.RichText = true
	secondary.Position = UDim2.fromOffset(62, 46)
	secondary.ZIndex = 3
	if isEgg then
		-- Lista de chances (até 4 linhas) no lugar das duas linhas de atributo.
		primary.TextYAlignment = Enum.TextYAlignment.Top
		primary.TextTruncate = Enum.TextTruncate.None
		primary.TextWrapped = true
		Theme.fitText(primary, 12, 7)
		secondary.Visible = false
	end

	-- Progresso até poder comprar (só quando falta saldo) ou nível da melhoria.
	local track = Instance.new("Frame")
	track.Visible = false
	track.ZIndex = 3
	track.Parent = face
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = P.Mustard
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 4
	fill.Parent = track
	Theme.meter(track, fill)

	-- Preço em fonte de instrumento (ovos: unidade, lote e garantia).
	local price = text(face, "", 15, P.Mustard, MONO)
	price.RichText = true
	price.TextXAlignment = Enum.TextXAlignment.Right
	price.ZIndex = 3
	price.TextTruncate = Enum.TextTruncate.None
	if isEgg then
		price.TextYAlignment = Enum.TextYAlignment.Top
		Theme.fitText(price, 13, 8)
	else
		Theme.fitText(price, 15, 9)
	end

	local button = Theme.action(face, "", P.Orange, { Size = UDim2.fromOffset(120, 38), TextSize = 16, Radius = 6 })
	button.ZIndex = 3

	-- Ovos: segundo botão para abrir vários de uma vez.
	local multiButton
	if isEgg then
		multiButton = Theme.action(face, "", P.Graphite, { Size = UDim2.fromOffset(120, 36), TextSize = 15, Radius = 6 })
		multiButton.ZIndex = 3
		multiButton.Activated:Connect(function()
			if item.Zone and not zoneUnlocked(item.Zone) then return end
			if state and state.Credits >= item.Price * Config.MultiOpen then
				remote:FireServer("HatchEgg", item.Id, Config.MultiOpen)
			end
		end)
	end

	-- Largo: texto à esquerda, preço e botão à direita. Estreito: preço e botão numa faixa embaixo.
	local function apply()
		local width = face.AbsoluteSize.X
		if width <= 0 then return end
		local narrow = width < 440
		local base = isEgg and 100 or 72
		card.Size = UDim2.new(1, -8, 0, narrow and base + 46 or base)
		local right = narrow and 10 or 8 + 120 + 10 + 96
		name.Size = UDim2.new(1, -(116 + right), 0, 20)
		primary.Size = UDim2.new(1, -(62 + right), 0, isEgg and 62 or 16)
		secondary.Size = UDim2.new(1, -(62 + right), 0, 16)
		track.Position = UDim2.fromOffset(62, 64)
		track.Size = UDim2.new(1, -(62 + right + 4), 0, 5)
		if narrow then
			local y = base - 4
			price.AnchorPoint = Vector2.new(0, 0)
			price.TextXAlignment = Enum.TextXAlignment.Left
			price.Position = UDim2.fromOffset(12, y + 4)
			price.Size = UDim2.new(1, -(isEgg and 272 or 148), 0, 34)
			button.AnchorPoint = Vector2.new(1, 0)
			button.Position = UDim2.new(1, -8, 0, y + 2)
			if multiButton then
				multiButton.AnchorPoint = Vector2.new(1, 0)
				multiButton.Position = UDim2.new(1, -136, 0, y + 2)
			end
		else
			price.AnchorPoint = Vector2.new(1, 0)
			price.TextXAlignment = Enum.TextXAlignment.Right
			price.Position = UDim2.new(1, -138, 0, isEgg and 10 or 0)
			price.Size = UDim2.fromOffset(96, isEgg and 60 or 69)
			button.AnchorPoint = Vector2.new(1, isEgg and 0 or 0.5)
			button.Position = isEgg and UDim2.new(1, -8, 0, 8) or UDim2.new(1, -8, 0.5, 0)
			if multiButton then
				multiButton.AnchorPoint = Vector2.new(1, 1)
				multiButton.Position = UDim2.new(1, -8, 1, -10)
			end
		end
		ribbon.Position = UDim2.new(0, 116 + math.min(name.TextBounds.X, math.max(name.AbsoluteSize.X - 70, 0)) + 8, 0, 15)
	end
	face:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	name:GetPropertyChangedSignal("TextBounds"):Connect(apply)
	task.defer(apply)

	button.Activated:Connect(function()
		if not state then return end
		if item.Kind == "Backpack" then
			if state.BackpackId == item.Id then return end
			remote:FireServer(state.OwnedBackpacks[item.Id] and "EquipBackpack" or "BuyBackpack", item.Id)
		elseif item.Kind == "Egg" then
			if item.Zone and not zoneUnlocked(item.Zone) then
				say("Libere " .. (zoneById[item.Zone] and zoneById[item.Zone].Name or item.Zone)
					.. " no Hangar primeiro.", "warning")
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
		item = item, frame = card, button = button, edge = rowEdge, ribbon = ribbon, stripe = stripe,
		multiButton = multiButton, zoneLock = zoneLock, price = price,
		primary = primary, secondary = secondary, track = track, fill = fill,
	}
end

local MOSS_HEX = "#" .. P.Moss:ToHex()
local BRICK_HEX = "#" .. P.Brick:Lerp(P.Chalk, 0.25):ToHex()
local DUST_HEX = "#" .. P.Dust:ToHex()

-- Diferença em relação ao equipamento atual, em verde quando melhora.
local function delta(value, current, suffix)
	local difference = value - current
	if difference == 0 then return "" end
	local color = difference > 0 and MOSS_HEX or BRICK_HEX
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
		return "Terminal de " .. planet.Name .. ". Mesmo catálogo. Ovos só no OVNI de Terra Nova."
	end
	return "Balcão da Loja Orion. Criaturas no OVNI de resgate."
end

local function credits(value)
	return Theme.compact(value) .. " Cr"
end

local function refresh()
	creditsLabel.Text = Theme.compact(state and state.Credits or 0)
	hint.Text = selected == "Perks"
		and ("Saldo: " .. Theme.format(state and state.Fragments or 0) .. " fragmentos. Melhorias permanentes, ficam ao renascer.")
		or shopHint()
	local goal = nextGoal(selected)
	for _, card in ipairs(cards) do
		local item = card.item
		card.frame.Visible = item.Category == selected
		if state and card.frame.Visible then
			local label, color
			local highlight = false
			local priceText, priceColor = credits(item.Price), P.Mustard
			if item.Kind == "Backpack" then
				card.primary.Text = "Carga " .. Theme.format(item.Capacity) .. delta(item.Capacity, state.Capacity)
				card.secondary.Text = "Treino máx. +" .. item.PowerCap .. delta(item.PowerCap, state.PowerCap)
				if state.BackpackId == item.Id then
					label, color, highlight = "Equipada", P.Graphite, true
				elseif state.OwnedBackpacks[item.Id] then
					label, color = "Equipar", P.Teal
				end
				if state.OwnedBackpacks[item.Id] then priceText, priceColor = "no estoque", P.Dust end
			elseif item.Kind == "Egg" then
				-- Chances sempre visíveis, na cor da raridade; "ok" marca pets já obtidos.
				local lines = {}
				for _, entry in ipairs(item.Odds) do
					local pet = ArtStyle.pet(entry[1])
					local hex = Config.Rarities[pet.Rarity] or "#FFFFFF"
					table.insert(lines, string.format('<font color="%s">%s</font> %d%%%s', hex, pet.Name, entry[2],
						state.OwnedPets[pet.Id] and string.format(' <font color="%s">ok</font>', DUST_HEX) or ""))
				end
				card.primary.Text = table.concat(lines, "\n")
				card.secondary.Text = ""
				label = "Abrir"
				color = state.Credits >= item.Price and P.Orange or C.Gray
				local multiPrice = item.Price * Config.MultiOpen
				Theme.setText(card.multiButton, "Abrir " .. Config.MultiOpen)
				Theme.setTint(card.multiButton, state.Credits >= multiPrice and P.Graphite or C.Gray)
				-- Garantia: quantas aberturas faltam para um Raro+ garantido.
				local opened = state.Pity and state.Pity[item.Id] or 0
				local left = math.max(Config.PityOpens - opened, 1)
				local allRare = true
				for _, entry in ipairs(item.Odds) do
					if not Config.PityRarities[ArtStyle.pet(entry[1]).Rarity] then allRare = false end
				end
				local pity = allRare and "sempre raro+" or left == 1 and "raro garantido" or ("raro em " .. left)
				-- Ovo de planeta bloqueado: cadeado e motivo no lugar do preço.
				local zoneLocked = item.Zone ~= nil and not zoneUnlocked(item.Zone)
				if card.zoneLock then card.zoneLock.Visible = zoneLocked end
				if zoneLocked then
					local zone = zoneById[item.Zone]
					label, color = "Bloqueado", C.Gray
					Theme.setText(card.multiButton, "Bloqueado")
					Theme.setTint(card.multiButton, C.Gray)
					pity = "exige " .. (zone and zone.Name or item.Zone)
				end
				priceText = string.format('%s\n<font color="%s">%dx %s</font>\n<font color="%s">%s</font>',
					credits(item.Price), DUST_HEX, Config.MultiOpen, credits(multiPrice),
					(allRare or left == 1) and not zoneLocked and "#" .. P.Mustard:ToHex() or DUST_HEX, pity)
				priceColor = state.Credits >= item.Price and P.Mustard or P.Dust
			elseif item.Kind == "Tool" then
				card.primary.Text = "Poder " .. Theme.format(item.Power) .. delta(item.Power, state.ToolPower)
				card.secondary.Text = "Ferramenta"
				if state.OwnedUpgrades[item.Id] then
					local current = state.ToolPower == item.Power
					label, color, highlight = current and "Em uso" or "Comprada", P.Graphite, current
					priceText, priceColor = "no estoque", P.Dust
				elseif item.Power <= state.ToolPower then
					label, color = "Superada", C.Gray
					priceColor = P.Dust
				end
			end
			local affordable = state.Credits >= item.Price
			if item.Kind == "Perk" then
				local level = (state.Perks and state.Perks[item.Id]) or 0
				local cost = item.Costs[level + 1]
				local percent = math.round(level * item.PerLevel * 100)
				local nextPercent = math.round((level + 1) * item.PerLevel * 100)
				card.primary.Text = "Nível " .. level .. "/" .. #item.Costs
				card.secondary.Text = cost and string.format('+%d%% %s <font color="%s">(próx. +%d%%)</font>', percent,
					item.Effect, MOSS_HEX, nextPercent) or ("+" .. percent .. "% " .. item.Effect)
				if cost then
					label, color = "Melhorar", state.Fragments >= cost and P.Orange or C.Gray
					priceText = Theme.format(cost) .. " frag."
					priceColor = state.Fragments >= cost and P.Chalk or P.Dust
					affordable = true -- sem barra de Créditos; o preço é em Fragmentos
				else
					label, color, highlight = "Máximo", P.Graphite, true
					priceText, priceColor = "completo", P.Dust
				end
			end
			if not label then
				label = item.Price == 0 and "Retirar" or "Comprar"
				color = affordable and P.Orange or C.Gray
				if item.Price == 0 then priceText = "grátis" end
				if not affordable then priceColor = P.Dust end
			end
			card.price.Text = priceText
			card.price.TextColor3 = priceColor
			Theme.setText(card.button, label)
			Theme.setTint(card.button, color)
			local isGoal = card == goal
			card.ribbon.Visible = isGoal and item.Kind ~= "Egg"
			card.stripe.Visible = isGoal or highlight
			card.stripe.BackgroundColor3 = highlight and P.Moss or P.Orange
			card.edge.Color = highlight and P.Moss or isGoal and P.Orange or P.Shadow
			-- Ovos usam o espaço da barra para a lista de chances.
			local showProgress = not highlight and not affordable and item.Kind ~= "Egg" and not isOwned(item)
			card.track.Visible = showProgress
			if showProgress then
				card.fill.BackgroundColor3 = P.Mustard
				card.fill.Size = UDim2.fromScale(math.clamp(state.Credits / math.max(item.Price, 1), 0, 1), 1)
			end
			if item.Kind == "Perk" then
				-- A barra mostra o nível da melhoria.
				local level = (state.Perks and state.Perks[item.Id]) or 0
				card.track.Visible = true
				card.fill.BackgroundColor3 = P.Plum
				card.fill.Size = UDim2.fromScale(level / #item.Costs, 1)
			end
		end
	end
	for id, tab in pairs(tabs) do
		Theme.setTint(tab.button, id == selected and P.Teal or P.Graphite)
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

-- Rola a ficha até a próxima meta depois que o layout se ajusta.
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
	if iconScale then iconScale.Scale = 1.4 end
	local count = tag(button, "", 11)
	count.Name = "Count"
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, 4, 0, -4)
	count.Size = UDim2.fromOffset(44, 18)
	count.ZIndex = 10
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
