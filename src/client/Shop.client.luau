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
local Portrait = require(script.Parent.Portrait)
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
	{ Id = "Backpacks", Name = "Mochilas", Icon = "pack", Accent = P.Orange },
	{ Id = "Tools", Name = "Ferramentas", Icon = "drill", Accent = P.Bone },
	{ Id = "Pets", Name = "Ovos", Icon = "egg", Accent = P.Moss },
	{ Id = "Perks", Name = "Fragmentos", Icon = "star", Accent = P.Plum },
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

local EGG_HEIGHT = 114 -- altura do cartão de ovo (vitrine de pets)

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

-- ---------- Janela ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyShop"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local shop = Theme.window(gui, "Loja Orion", { MaxSize = Vector2.new(860, 520), Accent = P.Orange, Icon = "shop" })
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
local columnItem = text(columns, "ITEM", 11, P.Dust, MONO)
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
local cards, banners = {}, {}
local rail = Instance.new("Frame")
rail.Name = "Worlds"
rail.BackgroundTransparency = 1
rail.Position = UDim2.fromOffset(10, 6)
rail.Size = UDim2.new(1, -20, 0, 40)
rail.Parent = panel
local railHeight = 48 -- 88 no celular em pé, com os planetas em duas fileiras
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
	card.LayoutOrder = item.Sort or item.Order
	card.BackgroundTransparency = 1
	card.Size = UDim2.new(1, -8, 0, isEgg and EGG_HEIGHT or 72)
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
	-- Tingida de leve com a cor do próprio item.
	face.BackgroundColor3 = P.Graphite:Lerp(item.Color, 0.16)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	Theme.round(face, 6)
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

	-- Retrato 3D do próprio item; melhorias permanentes usam adesivo.
	local icon
	if item.Kind == "Perk" then
		icon = Theme.badge(face, item.Icon, item.Color, 48)
	else
		icon = Portrait.show(face, item.Kind, item.Id, { Size = 54, Color = item.Color })
	end
	icon.AnchorPoint = Vector2.new(0, 0)
	icon.Position = item.Kind == "Perk" and UDim2.fromOffset(9, 10) or UDim2.fromOffset(6, isEgg and 8 or 7)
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

	local name = text(face, item.Name, 18, P.Chalk)
	name.Position = UDim2.fromOffset(70, 4)
	Theme.fitText(name, 18, 9)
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
	primary.Position = UDim2.fromOffset(70, 28)
	primary.ZIndex = 3
	local secondary = text(face, "", 12, P.Dust, Theme.Font.Body)
	secondary.RichText = true
	secondary.Position = UDim2.fromOffset(70, 46)
	secondary.ZIndex = 3
	if isEgg then
		-- Vitrine no lugar das duas linhas de atributo: cada bicho que pode sair,
		-- com nome e chance na cor da raridade.
		primary.Visible = false
		secondary.Visible = false
	end
	local odds = {}
	local strip, stripScale, stripWidth
	if isEgg then
		strip = Instance.new("Frame")
		strip.Name = "Odds"
		strip.BackgroundTransparency = 1
		strip.ZIndex = 3
		strip.Parent = face
		stripScale = Instance.new("UIScale")
		stripScale.Parent = strip
		local step = #item.Odds > 4 and 56 or 62 -- cinco bichos cabem com passo menor
		stripWidth = #item.Odds * step
		strip.Size = UDim2.fromOffset(stripWidth, 80)
		for index, entry in ipairs(item.Odds) do
			local pet = ArtStyle.pet(entry[1])
			local rarity = Color3.fromHex(Config.Rarities[pet.Rarity] or "#FFFFFF")
			local x = 3 + (index - 1) * step
			local shot = Portrait.show(strip, "Pet", pet.Id, { Size = math.min(step - 4, 48), Color = item.Color })
			shot.Position = UDim2.fromOffset(x + (step - math.min(step - 4, 48)) / 2 - 3, 0)
			shot.ZIndex = 3
			local chance = text(strip, "", 12, rarity, MONO)
			chance.TextXAlignment = Enum.TextXAlignment.Center
			chance.Position = UDim2.fromOffset(x - 3, 50)
			chance.Size = UDim2.fromOffset(step, 14)
			chance.ZIndex = 3
			local label = text(strip, pet.Short or pet.Name:match("%S+"), 11, P.Chalk, Theme.Font.Body)
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.fromOffset(x - 3, 64)
			label.Size = UDim2.fromOffset(step, 14)
			label.ZIndex = 3
			Theme.fitText(label, 11, 7)
			table.insert(odds, { id = pet.Id, chance = entry[2], label = chance })
		end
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
		Theme.fitText(price, 16, 11)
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
		local base = isEgg and EGG_HEIGHT or 72
		card.Size = UDim2.new(1, -8, 0, narrow and base + 46 or base)
		local right = narrow and 10 or 8 + 120 + 10 + 96
		name.Size = UDim2.new(1, -(70 + right), 0, 22)
		primary.Size = UDim2.new(1, -(70 + right), 0, 16)
		secondary.Size = UDim2.new(1, -(70 + right), 0, 16)
		track.Position = UDim2.fromOffset(70, 64)
		track.Size = UDim2.new(1, -(70 + right + 4), 0, 5)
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
			price.Size = UDim2.fromOffset(96, isEgg and 84 or 69)
			button.AnchorPoint = Vector2.new(1, isEgg and 0 or 0.5)
			button.Position = isEgg and UDim2.new(1, -8, 0, 8) or UDim2.new(1, -8, 0.5, 0)
			if multiButton then
				multiButton.AnchorPoint = Vector2.new(1, 1)
				multiButton.Position = UDim2.new(1, -8, 1, -10)
			end
		end
		if isEgg then
			-- Celular em pé: bichos embaixo do ovo, depois preço e os dois botões.
			-- AbsoluteSize já vem com a escala da janela; os deslocamentos, não.
			local zoom = math.max(icon.AbsoluteSize.X, 1) / 54
			local free = width / zoom
			local tight = free < 73 + stripWidth + 8
			strip.Position = tight and UDim2.fromOffset(8, 68) or UDim2.fromOffset(73, 29)
			stripScale.Scale = tight and math.min(1, (free - 16) / stripWidth) or 1
			button.Size = UDim2.fromOffset(120, 38)
			multiButton.Size = UDim2.fromOffset(120, 36)
			if tight then
				local y = 68 + 80 * stripScale.Scale
				card.Size = UDim2.new(1, -8, 0, y + 90)
				price.Position = UDim2.fromOffset(12, y)
				price.Size = UDim2.new(1, -24, 0, 40)
				button.Size = UDim2.new(0.5, -11, 0, 38)
				button.Position = UDim2.new(1, -8, 0, y + 44)
				multiButton.Size = UDim2.new(0.5, -11, 0, 38)
				multiButton.Position = UDim2.new(0.5, -3, 0, y + 44)
			end
		end
		ribbon.Position = UDim2.new(0, 70 + math.min(name.TextBounds.X, math.max(name.AbsoluteSize.X - 70, 0)) + 8, 0, 15)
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
		multiButton = multiButton, odds = odds, zoneLock = zoneLock, price = price,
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
		Theme.compact(math.abs(difference)), suffix or "")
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

-- Dica do rodapé: diz em que balcão se está e onde ficam os ovos.
local function shopHint()
	local planet = ArtStyle.planet(player:GetAttribute("CurrentPlanet"))
	if planet and planet.Id ~= "TerraNova" then
		return "Terminal de " .. planet.Name .. ". Mesmo catálogo. Ovos no OVNI, perto do pouso."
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
				card.primary.Text = "Carga " .. Theme.compact(item.Capacity) .. delta(item.Capacity, state.Capacity)
				card.secondary.Text = "Treino máx. +" .. item.PowerCap .. delta(item.PowerCap, state.PowerCap)
				if state.BackpackId == item.Id then
					label, color, highlight = "Equipada", P.Graphite, true
				elseif state.OwnedBackpacks[item.Id] then
					label, color = "Equipar", P.Teal
				end
				if state.OwnedBackpacks[item.Id] then priceText, priceColor = "no estoque", P.Dust end
			elseif item.Kind == "Egg" then
				-- Chances sempre visíveis; "ok" marca os pets já obtidos.
				for _, entry in ipairs(card.odds) do
					entry.label.Text = entry.chance .. "%" .. (state.OwnedPets[entry.id] and " ok" or "")
				end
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
				card.primary.Text = "Poder " .. Theme.compact(item.Power) .. delta(item.Power, state.ToolPower * (1 + (state.ToolLevel or 0) * Config.Reinforce.Bonus))
				card.secondary.Text = "Ferramenta"
				if state.OwnedUpgrades[item.Id] then
					local current = state.ToolPower == item.Power
					label, color, highlight = current and "Em uso" or "Comprada", P.Graphite, current
					if current then
						card.primary.Text = "Poder " .. Theme.compact(item.Power * (1 + (state.ToolLevel or 0) * Config.Reinforce.Bonus))
						if (state.ToolLevel or 0) > 0 then card.secondary.Text = "Reforçada +" .. state.ToolLevel end
					end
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
	-- Faixas dos mundos: quantos itens de cada um já são do jogador.
	local worlds = selected ~= "Perks"
	rail.Visible = worlds
	scroller.Position = UDim2.fromOffset(0, worlds and railHeight or 0)
	scroller.Size = UDim2.new(1, 0, 1, worlds and -railHeight or 0)
	for _, banner in ipairs(banners) do
		banner.frame.Visible = banner.category == selected
		if state and banner.frame.Visible then
			local owned, total = 0, 0
			if selected == "Pets" then
				for _, pet in ipairs(Config.Pets) do
					if (pet.Planet or "TerraNova") == banner.planet.Id then
						total += 1
						if state.OwnedPets[pet.Id] then owned += 1 end
					end
				end
			else
				for _, card in ipairs(cards) do
					if card.item.Category == selected and (card.item.Planet or "TerraNova") == banner.planet.Id then
						total += 1
						if isOwned(card.item) then owned += 1 end
					end
				end
			end
			banner.note.Text = owned == total and "completo!" or owned .. "/" .. total .. (selected == "Pets" and " pets" or "")
			banner.note.TextColor3 = owned == total and P.Mustard or P.Chalk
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

-- Rola a ficha até a faixa de um mundo.
local function scrollToWorld(planet)
	for _, banner in ipairs(banners) do
		if banner.category == selected and banner.planet == planet then
			local offset = banner.frame.AbsolutePosition.Y - scroller.AbsolutePosition.Y + scroller.CanvasPosition.Y
			scroller.CanvasPosition = Vector2.new(0, math.max(0, offset - 4))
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

-- Mundos na ordem da campanha: uma faixa por planeta e, no alto da ficha, um botão
-- redondo para pular direto para ele.
do
	local worldIndex = {}
	for index, planet in ipairs(Config.Planets) do
		worldIndex[planet.Id] = index
		local color = Color3.fromHex(planet.Color)
		for _, category in ipairs({ "Backpacks", "Tools", "Pets" }) do
			local banner, note = Theme.worldBanner(scroller, planet.Name, ArtStyle.planetIcon(planet.Id), color)
			banner.LayoutOrder = index * 100
			banner.Size = UDim2.new(1, -8, 0, 40)
			table.insert(banners, { frame = banner, note = note, category = category, planet = planet })
		end
		local jump = Instance.new("TextButton")
		jump.Name = planet.Id
		jump.Text = ""
		jump.AutoButtonColor = false
		jump.BackgroundTransparency = 1
		jump.AnchorPoint = Vector2.new(0.5, 0.5)
		jump.Position = UDim2.fromScale((index - 0.5) / #Config.Planets, 0.5)
		jump.Size = UDim2.fromOffset(38, 38)
		jump.Parent = rail
		local badge = Theme.badge(jump, ArtStyle.planetIcon(planet.Id), color, 34)
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.5, 0.5)
		jump.Activated:Connect(function()
			scrollToWorld(planet)
		end)
	end
	for _, item in ipairs(items) do
		if item.Kind ~= "Perk" then item.Sort = worldIndex[item.Planet or "TerraNova"] * 100 + item.Order end
	end
end
for _, item in ipairs(items) do
	table.insert(cards, makeCard(item))
end
local function layoutRail()
	local first = rail:FindFirstChild(Config.Planets[1].Id)
	if rail.AbsoluteSize.X <= 0 or not first then return end
	local zoom = math.max(first.AbsoluteSize.X, 1) / 38
	local rows = rail.AbsoluteSize.X / zoom < #Config.Planets * 40 and 2 or 1
	local columns = math.ceil(#Config.Planets / rows)
	railHeight = 8 + rows * 40
	rail.Size = UDim2.new(1, -20, 0, rows * 40)
	for index, planet in ipairs(Config.Planets) do
		local column, row = (index - 1) % columns, math.floor((index - 1) / columns)
		rail[planet.Id].Position = UDim2.fromScale((column + 0.5) / columns, (row + 0.5) / rows)
	end
	if rail.Visible then
		scroller.Position = UDim2.fromOffset(0, railHeight)
		scroller.Size = UDim2.new(1, 0, 1, -railHeight)
	end
end
rail:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutRail)
layoutRail()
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
local function open(world)
	if shop.Overlay.Visible or playerGui:GetAttribute("GalaxyMenuOpen") then return end
	playerGui:SetAttribute("GalaxyMenuOpen", true)
	playerGui:SetAttribute("GalaxyShopOpen", true)
	toast.Visible = false
	hint.Visible = true
	refresh()
	Theme.openWindow(shop)
	if world then
		task.defer(scrollToWorld, world)
		-- A janela abre 4% maior e encolhe: acerta de novo quando ela para.
		task.delay(Theme.Motion.Enter.Time + 0.05, scrollToWorld, world)
	else
		scrollToGoal()
	end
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
playerGui:GetAttributeChangedSignal("GalaxyMenuClose"):Connect(function() if shop.Overlay.Visible then close() end end)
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
		-- No OVNI de um planeta, a lista já começa nos ovos daquele mundo.
		local planet = ArtStyle.planet(player:GetAttribute("CurrentPlanet"))
		open(planet and planet.Id ~= "TerraNova" and planet or nil)
	end
end)

ClientState.Subscribe(function(snapshot)
	state = snapshot
	-- Comprou longe do balcão: fecha a loja, e a HUD acende o caminho até lá.
	if snapshot.GoTo and shop.Overlay.Visible then
		close()
		return
	end
	if shop.Overlay.Visible then
		refresh()
		if snapshot.Message and snapshot.Tone ~= "pickup" and snapshot.Tone ~= "power" then
			-- Abertura de ovo tem animação própria (som e confete): a loja só mostra o texto.
			say(snapshot.Message, snapshot.Hatch and "info" or snapshot.Tone)
		end
	end
end)

refresh()
