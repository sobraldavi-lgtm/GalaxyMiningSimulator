-- Design System 8.0 do Galaxy Mining Simulator — "Companhia de Mineração Orion".
-- Equipamento industrial retrô: painéis pintados e opacos, cantos pouco
-- arredondados (4–6 px), contorno fino escuro, sombra sólida deslocada (sem
-- desfoque), faixas de segurança e etiquetas numeradas. Nada de vidro, neon,
-- degradê decorativo ou cantoneiras de mira. Só apresentação: nenhuma regra de
-- jogo aqui. Direção completa em docs/DIRECAO-DE-ARTE.md.
--
-- QUAL COR USAR (Theme.Color). As chaves antigas continuam existindo, mas agora
-- apontam para a paleta Orion; prefira as chaves novas em código novo.
--   Superfícies : Charcoal (= Night, fundo de painel), Graphite (= Navy, painel
--                 elevado e botão secundário), Surface (grafite claro), Track
--                 (= Void/Deep, poço rebaixado), Bone (cartão/etiqueta clara).
--   Linhas      : Edge (= Deep, contorno de 1 px), Shadow (sombra sólida).
--   Texto       : Chalk (= Frost/Text, sobre escuro), Ink (sobre claro), Dust
--                 (= Muted, secundário). White é um giz mais claro, não #FFFFFF.
--   Ação        : Orange (Laranja Orion) — uma cor de ação por tela.
--   Créditos    : Gold (= Mostarda) só para moeda e recompensa; Amber é o tom escuro.
--   Estados     : Moss (= Green, positivo), Mint (musgo claro), Brick (= Red,
--                 perigo/bloqueado), Gray (= SteelGray, indisponível — setTint(C.Gray)
--                 desativa o botão).
--   Navegação   : Teal (Petróleo), Cyan (petróleo claro, legível sobre carvão),
--                 Blue (azul aço), Royal (petróleo escuro).
--   Raro/premium: Plum (= Violet, Ameixa), Pink (ameixa rosada).
--   Atenção: Plum deixou de ser um azul quase preto; para escurecer uma cor use
--   cor:Lerp(C.Charcoal, t) ou cor:Lerp(C.Ink, t).
--
-- FUNÇÕES NOVAS (8.0), além de toda a API antiga:
--   Theme.shadow(object, offset?, color?)        sombra sólida deslocada (filhos "Shadow").
--   Theme.hazardStripe(parent, options?)         faixa de segurança diagonal (Frame "Hazard").
--   Theme.tag(parent, text, color?, textColor?)  etiqueta numerada/adesivo (TextLabel "Tag").
--   Theme.readout(parent, text, size, color?)    número em fonte mono (TextLabel).
--   Theme.card(object, accent?)                  superfície clara cor de osso (texto Ink).
--   Theme.contrastText(color)                    Ink ou Chalk, o que ler melhor sobre `color`.
--   Theme.Font.Mono                              RobotoMono (reserva Code) para números.
--   Theme.meter(track, fill, options?)           options.Segments (padrão 10).
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Sound = require(script.Parent:WaitForChild("Sound"))

local Theme = {}

Theme.Color = table.freeze({
	-- Linhas e sombras
	Shadow = Color3.fromHex("#0B0C0D"),
	Edge = Color3.fromHex("#121416"),
	Deep = Color3.fromHex("#121416"),
	Ink = Color3.fromHex("#1A1C1E"),
	-- Superfícies (carvão e grafite)
	Track = Color3.fromHex("#16191B"),
	Void = Color3.fromHex("#181B1E"),
	Night = Color3.fromHex("#1F2326"),
	Charcoal = Color3.fromHex("#1F2326"),
	Navy = Color3.fromHex("#2C3236"),
	Graphite = Color3.fromHex("#2C3236"),
	Surface = Color3.fromHex("#3A4146"),
	Royal = Color3.fromHex("#24646A"),
	Gray = Color3.fromHex("#5C6166"),
	SteelGray = Color3.fromHex("#5C6166"),
	-- Claros e texto
	Bone = Color3.fromHex("#E9E1CF"),
	Frost = Color3.fromHex("#F2EDE3"),
	Text = Color3.fromHex("#F2EDE3"),
	Chalk = Color3.fromHex("#F2EDE3"),
	White = Color3.fromHex("#F7F3EA"),
	Muted = Color3.fromHex("#A39E92"),
	Dust = Color3.fromHex("#A39E92"),
	-- Sinalização
	Orange = Color3.fromHex("#F26B1D"),
	Gold = Color3.fromHex("#E8B42C"),
	Amber = Color3.fromHex("#D9962A"),
	Green = Color3.fromHex("#6BA34A"),
	Moss = Color3.fromHex("#6BA34A"),
	Mint = Color3.fromHex("#7DB35A"),
	Teal = Color3.fromHex("#2F7F86"),
	Cyan = Color3.fromHex("#3A939A"),
	Blue = Color3.fromHex("#3F6F8C"),
	Red = Color3.fromHex("#C2412D"),
	Brick = Color3.fromHex("#C2412D"),
	Violet = Color3.fromHex("#7A4E9A"),
	Plum = Color3.fromHex("#7A4E9A"),
	Pink = Color3.fromHex("#A85C8A"),
})
local C = Theme.Color

-- Fontes: Oswald (condensada, industrial) em títulos e rótulos, Nunito no texto
-- corrido e RobotoMono em números, preços e medidores. Cada uma tem reserva
-- segura caso não exista nesta versão do Roblox.
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end

Theme.Font = table.freeze({
	Hero = pickFont("Oswald", Enum.Font.GothamBold),
	Display = pickFont("Oswald", Enum.Font.GothamBold),
	Label = pickFont("Oswald", Enum.Font.GothamBold),
	Body = pickFont("Nunito", Enum.Font.GothamMedium),
	Mono = pickFont("RobotoMono", Enum.Font.Code),
})

-- Movimento seco, de máquina: sem quique elástico.
Theme.Motion = table.freeze({
	Interaction = TweenInfo.new(0.06, Enum.EasingStyle.Linear),
	Enter = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Exit = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	Pop = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Count = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Float = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
})

-- ---------- Utilidades ----------

function Theme.reducedMotion(object: Instance): boolean
	local playerGui = object:FindFirstAncestorWhichIsA("PlayerGui")
	return playerGui ~= nil and playerGui:GetAttribute("GalaxyReduceMotion") == true
end

local function lowGraphics(object: Instance): boolean
	local playerGui = object:FindFirstAncestorWhichIsA("PlayerGui")
	return playerGui ~= nil and playerGui:GetAttribute("GalaxyLowGraphics") == true
end

function Theme.tween(object: Instance, info: TweenInfo, properties)
	if Theme.reducedMotion(object) then
		for key, value in pairs(properties) do
			(object :: any)[key] = value
		end
		return nil
	end
	local tween = TweenService:Create(object, info, properties)
	tween:Play()
	return tween
end

-- Números no padrão brasileiro: 1.250 e 5,5.
function Theme.format(value): string
	local number = tonumber(value) or 0
	local negative = number < 0
	number = math.round(math.abs(number) * 10) / 10
	local whole = math.floor(number)
	local tenth = math.round((number - whole) * 10)
	local grouped = string.format("%.0f", whole)
	local count = 1
	while count > 0 do
		grouped, count = string.gsub(grouped, "^(%d+)(%d%d%d)", "%1.%2")
	end
	if tenth > 0 then
		grouped ..= "," .. tenth
	end
	return (negative and "-" or "") .. grouped
end

-- Versão curta: 1,25 mi a partir de um milhão, 1,25 bi a partir de um bilhão.
-- Maiúsculas com acento: string.upper só conhece ASCII ("Lendário" viraria "LENDáRIO").
local ACCENTS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ",
	["ú"] = "Ú", ["ç"] = "Ç" }
function Theme.upper(text: string): string
	return (string.gsub(string.upper(text), "[\xC2-\xC3][\x80-\xBF]", ACCENTS))
end

-- Quem continua depois de zerar passa dos quatrilhões; daí em diante, quintilhões e sextilhões.
local COMPACT_UNITS = { { 1e21, " sex" }, { 1e18, " qui" }, { 1e15, " qua" }, { 1e12, " tri" }, { 1e9, " bi" }, { 1e6, " mi" } }
-- Fileira de losangos: cheios (o que já tem) e vazados (o que falta). Repetidos e reforço.
function Theme.pips(parent, size, maximum)
	local row = Instance.new("Frame")
	row.Name = "Pips"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(maximum * size * 1.5, size * 1.5)
	local pips = {}
	for index = 1, maximum do
		local pip = Instance.new("Frame")
		pip.AnchorPoint = Vector2.new(0.5, 0.5)
		pip.Position = UDim2.new((index - 0.5) / maximum, 0, 0.5, 0)
		pip.Size = UDim2.fromOffset(size, size)
		pip.Rotation = 45
		pip.BorderSizePixel = 0
		pip.ZIndex = 4
		Theme.round(pip, 2)
		Theme.stroke(pip, Theme.Color.Shadow, 1)
		pip.Parent = row
		pips[index] = pip
	end
	row.Parent = parent
	return row, function(count)
		for index, pip in ipairs(pips) do
			pip.BackgroundColor3 = index <= count and Theme.Color.Gold or Theme.Color.Graphite
			pip.BackgroundTransparency = index <= count and 0 or 0.35
		end
	end
end

function Theme.compact(value): string
	local number = tonumber(value) or 0
	if math.abs(number) < 1000000 then
		return Theme.format(number)
	end
	local unit, suffix = 1e6, " mi"
	for _, step in ipairs(COMPACT_UNITS) do
		if math.abs(number) >= step[1] then
			unit, suffix = step[1], step[2]
			break
		end
	end
	local text = string.format("%.2f", number / unit)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	text = string.gsub(text, "%.", ",")
	return text .. suffix
end

-- Luminância relativa (WCAG) para escolher texto legível.
local function luminance(color: Color3): number
	local function channel(value)
		return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

-- Tinta ou giz: o que tiver mais contraste sobre `color`.
function Theme.contrastText(color: Color3): Color3
	local base = luminance(color)
	local onInk = (base + 0.05) / (luminance(C.Ink) + 0.05)
	local onChalk = (luminance(C.Chalk) + 0.05) / (base + 0.05)
	return onInk >= onChalk and C.Ink or C.Chalk
end

function Theme.round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
	return corner
end

-- Raio padrão da interface: 4–6 px, mesmo quando a tela pede um valor antigo maior.
local function plateRadius(radius: number?): number
	return math.clamp(math.floor((radius or 12) * 0.4), 4, 6)
end

function Theme.stroke(object: GuiObject, color: Color3, thickness: number, transparency: number?)
	-- O antigo contorno preto grosso de desenho vira o contorno fino e escuro
	-- das peças pintadas. Vale para todas as telas, que usam esta função.
	if color == C.Ink and thickness >= 2 then
		color = C.Edge
		thickness = math.clamp(thickness * 0.5, 1, 2)
	end
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = object
	return stroke
end

-- Compatibilidade: em vez de um degradê suave, pinta em dois tons chapados —
-- a cor de cima e uma "barra de chute" mais escura nos 20% de baixo, como
-- chapa pintada. Mantém a mesma assinatura e devolve o UIGradient.
function Theme.gradient(object: GuiObject, top: Color3, bottom: Color3, rotation: number?)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation or 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.79, top),
		ColorSequenceKeypoint.new(0.8, top:Lerp(bottom, 0.6)),
		ColorSequenceKeypoint.new(1, top:Lerp(bottom, 0.6)),
	})
	gradient.Parent = object
	return gradient
end

function Theme.padding(object: GuiObject, pixels: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, pixels)
	padding.PaddingBottom = UDim.new(0, pixels)
	padding.PaddingLeft = UDim.new(0, pixels)
	padding.PaddingRight = UDim.new(0, pixels)
	padding.Parent = object
	return padding
end

function Theme.fitText(label: TextLabel | TextButton, maxSize: number, minSize: number?)
	label.TextScaled = true
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.MinTextSize = minSize or 8
	limit.Parent = label
	return limit
end

local function scaleOf(object: GuiObject): UIScale
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
	end
	return scale
end

-- "Carimbo": um tranco curto de escala, sem quique.
function Theme.pop(object: GuiObject, strength: number?)
	if Theme.reducedMotion(object) then return end
	local scale = scaleOf(object)
	scale.Scale = 1 + (strength or 0.12) * 0.5
	TweenService:Create(scale, Theme.Motion.Pop, { Scale = 1 }):Play()
end

function Theme.label(parent, text, size, color)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Theme.Font.Label
	label.TextColor3 = color or C.Text
	label.Text = text
	label.TextSize = size
	label.TextWrapped = true
	label.TextStrokeColor3 = C.Ink
	-- Contorno de texto quase invisível: os painéis são opacos; só ajuda a ler
	-- quando o rótulo fica direto sobre o cenário.
	label.TextStrokeTransparency = (color == C.Navy or color == C.Ink) and 1 or 0.8
	label.Parent = parent
	return label
end

-- Título em Oswald (caixa normal; maiúsculas só em etiquetas curtas).
function Theme.title(parent, text, size, color)
	local label = Theme.label(parent, text, size, color)
	label.Font = Theme.Font.Display
	label.TextStrokeTransparency = (color == C.Navy or color == C.Ink) and 1 or 0.7
	return label
end

-- Número de instrumento (preço, saldo, medidor) em fonte mono.
function Theme.readout(parent, text, size, color)
	local label = Theme.label(parent, text, size, color or C.Chalk)
	label.Font = Theme.Font.Mono
	label.TextWrapped = false
	return label
end

-- Antigas cantoneiras de mira: agora são quatro parafusos nos cantos da chapa.
-- Mesma assinatura; `accent` pinta a cabeça do parafuso (padrão grafite claro).
function Theme.corners(object: GuiObject, accent: Color3?, length: number?, inset: number?)
	local size = math.clamp(math.floor((length or 12) / 2.5), 4, 7)
	local gap = math.max(inset or 3, 4)
	local holder = Instance.new("Frame")
	holder.Name = "Corners"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = object.ZIndex + 1
	holder.Parent = object
	for index, corner in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		local screw = Instance.new("Frame")
		screw.Name = "Screw"
		screw.BorderSizePixel = 0
		screw.BackgroundColor3 = accent or C.Surface
		screw.ZIndex = holder.ZIndex
		screw.AnchorPoint = Vector2.new(corner[1], corner[2])
		screw.Position = UDim2.new(corner[1], corner[1] == 0 and gap or -gap, corner[2], corner[2] == 0 and gap or -gap)
		screw.Size = UDim2.fromOffset(size, size)
		Theme.round(screw, size)
		Theme.stroke(screw, C.Edge, 1)
		screw.Parent = holder
		-- Fenda em ângulo diferente em cada parafuso (aperto feito à mão).
		local slot = Instance.new("Frame")
		slot.BorderSizePixel = 0
		slot.BackgroundColor3 = C.Edge
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.fromScale(0.5, 0.5)
		slot.Size = UDim2.new(1, -1, 0, 1)
		slot.Rotation = ({ 20, -35, 70, 5 })[index]
		slot.ZIndex = holder.ZIndex
		slot.Parent = screw
	end
	return holder
end

-- ---------- Superfícies ----------

-- Sombra sólida deslocada para baixo e para a direita (sem desfoque). Como os
-- filhos sempre ficam por cima do pai, a sombra é feita de duas tiras fora da
-- borda (embaixo e à direita), dentro de um Frame "Shadow".
function Theme.shadow(object: GuiObject, offset: number?, color: Color3?)
	local depth = offset or 3
	local holder = object:FindFirstChild("Shadow")
	if holder then holder:Destroy() end
	holder = Instance.new("Frame")
	holder.Name = "Shadow"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = object.ZIndex
	holder.Parent = object
	local bottom = Instance.new("Frame")
	bottom.Name = "Bottom"
	bottom.BorderSizePixel = 0
	bottom.BackgroundColor3 = color or C.Shadow
	bottom.Position = UDim2.new(0, depth, 1, 0)
	bottom.Size = UDim2.new(1, 0, 0, depth)
	bottom.ZIndex = holder.ZIndex
	bottom.Parent = holder
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BorderSizePixel = 0
	right.BackgroundColor3 = color or C.Shadow
	right.Position = UDim2.new(1, 0, 0, depth)
	right.Size = UDim2.new(0, depth, 1, -depth)
	right.ZIndex = holder.ZIndex
	right.Parent = holder
	return holder
end

-- Faixa de segurança diagonal (laranja/carvão). options: Size, Position,
-- Color, Back, Width (largura da listra), Spacing, Angle.
function Theme.hazardStripe(parent: Instance, options)
	options = options or {}
	local stripe = Instance.new("Frame")
	stripe.Name = "Hazard"
	stripe.BorderSizePixel = 0
	stripe.BackgroundColor3 = options.Back or C.Charcoal
	stripe.Size = options.Size or UDim2.new(1, 0, 0, 6)
	stripe.Position = options.Position or UDim2.new()
	stripe.ClipsDescendants = true
	stripe.Parent = parent
	local width = options.Width or 6
	local spacing = options.Spacing or 14
	local count = options.Count or 64
	for index = 0, count - 1 do
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = options.Color or C.Orange
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0, index * spacing - spacing, 0.5, 0)
		bar.Size = UDim2.new(0, width, 4, 0)
		bar.Rotation = options.Angle or 40
		bar.ZIndex = stripe.ZIndex
		bar.Parent = stripe
	end
	return stripe
end

-- Etiqueta (adesivo) com texto curto em mono: "VENDA", "PRÓXIMA".
function Theme.tag(parent: Instance, text: string, color: Color3?, textColor: Color3?)
	local back = color or C.Bone
	local tag = Instance.new("TextLabel")
	tag.Name = "Tag"
	tag.BackgroundColor3 = back
	tag.BorderSizePixel = 0
	tag.Font = Theme.Font.Mono
	tag.Text = text
	tag.TextColor3 = textColor or Theme.contrastText(back)
	tag.TextSize = 13
	tag.TextWrapped = false
	tag.Size = UDim2.fromOffset(#text * 8 + 14, 22)
	Theme.round(tag, 2)
	Theme.stroke(tag, C.Edge, 1)
	tag.Parent = parent
	return tag
end

-- Painel de chapa pintada: carvão opaco, cantos de 4–6 px, contorno fino
-- escuro, sombra sólida e uma faixa de cor no topo indicando a área (accent).
function Theme.panel(object: GuiObject, accent: Color3?, radius: number?)
	local corner = plateRadius(radius)
	object.BackgroundColor3 = C.Charcoal
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, corner)
	Theme.stroke(object, C.Edge, 1)
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = accent or C.Teal
	band.Position = UDim2.fromOffset(corner, 0)
	band.Size = UDim2.new(1, -corner * 2, 0, 3)
	band.ZIndex = object.ZIndex
	band.Parent = object
	Theme.shadow(object, 3)
end

-- Cartão claro cor de osso (etiqueta grande, ficha técnica). Texto em Ink.
function Theme.card(object: GuiObject, accent: Color3?)
	local corner = 4
	object.BackgroundColor3 = C.Bone
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, corner)
	Theme.stroke(object, C.Edge, 1)
	if accent then
		local band = Instance.new("Frame")
		band.Name = "Band"
		band.BorderSizePixel = 0
		band.BackgroundColor3 = accent
		band.Position = UDim2.fromOffset(0, corner)
		band.Size = UDim2.new(0, 4, 1, -corner * 2)
		band.ZIndex = object.ZIndex
		band.Parent = object
	end
	Theme.shadow(object, 3)
end

-- Poço rebaixado: mais escuro que o painel, com uma sombra interna no topo.
function Theme.well(object: GuiObject, radius: number?)
	local corner = plateRadius(radius)
	object.BackgroundColor3 = C.Track
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, corner)
	Theme.stroke(object, C.Edge, 1)
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BorderSizePixel = 0
	lip.BackgroundColor3 = C.Shadow
	lip.Position = UDim2.fromOffset(corner, 0)
	lip.Size = UDim2.new(1, -corner * 2, 0, 2)
	lip.ZIndex = object.ZIndex
	lip.Parent = object
end

-- Medidor de instrumento: trilho escuro, preenchimento chapado (a cor vem do
-- BackgroundColor3 do `fill`) e divisões que segmentam a barra. Os números
-- ficam com a tela, de preferência em Theme.readout / Theme.Font.Mono.
function Theme.meter(track: Frame, fill: Frame, options)
	options = options or {}
	local segments = options.Segments or 10
	track.BackgroundColor3 = C.Track
	track.BackgroundTransparency = 0
	track.BorderSizePixel = 0
	fill.BorderSizePixel = 0
	fill.BackgroundTransparency = 0
	track.ClipsDescendants = true
	Theme.round(track, 2)
	Theme.round(fill, 1)
	Theme.stroke(track, C.Edge, 1)
	local ticks = Instance.new("Frame")
	ticks.Name = "Ticks"
	ticks.BackgroundTransparency = 1
	ticks.Size = UDim2.fromScale(1, 1)
	ticks.ZIndex = fill.ZIndex + 1
	ticks.Parent = track
	for index = 1, segments - 1 do
		local tick = Instance.new("Frame")
		tick.BorderSizePixel = 0
		tick.BackgroundColor3 = C.Track
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.new(index / segments, 0, 0, 0)
		tick.Size = UDim2.new(0, 2, 1, 0)
		tick.ZIndex = ticks.ZIndex
		tick.Parent = ticks
		-- Marca maior no meio, como régua de instrumento.
		if index * 2 == segments then
			local mark = Instance.new("Frame")
			mark.BorderSizePixel = 0
			mark.BackgroundColor3 = C.Dust
			mark.BackgroundTransparency = 0.4
			mark.AnchorPoint = Vector2.new(0.5, 0)
			mark.Position = UDim2.fromScale(0.5, 0)
			mark.Size = UDim2.new(0, 1, 0.35, 0)
			mark.ZIndex = ticks.ZIndex
			mark.Parent = tick
		end
	end
end

-- Compatibilidade com a folha clara antiga: vira cartão cor de osso.
function Theme.sheet(object: Frame)
	Theme.card(object, C.Orange)
end

-- ---------- Efeitos compartilhados (um único loop) ----------
-- Só os raios de prêmio giram (recompensa rara pode ter destaque). Estrelas são
-- estáticas e o antigo brilho deslizante (shimmer) não existe mais.

local effects = { rays = {} }
local clock0 = os.clock()

RunService.RenderStepped:Connect(function()
	local t = os.clock() - clock0
	for index = #effects.rays, 1, -1 do
		local entry = effects.rays[index]
		if not entry.holder.Parent then
			table.remove(effects.rays, index)
		elseif not Theme.reducedMotion(entry.holder) and not lowGraphics(entry.holder) then
			local angle = t * entry.speed
			for rayIndex, ray in ipairs(entry.list) do
				ray.Rotation = entry.base[rayIndex] + angle
			end
		end
	end
end)

-- Raios atrás de prêmios: listras chapadas tipo "selo de oferta", girando devagar.
function Theme.rays(parent: GuiObject, options)
	options = options or {}
	local count = options.Count or 8
	if lowGraphics(parent) then count = math.max(4, count // 2) end
	local length = options.Length or 200
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = options.Position or UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(length, length)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local entry = { holder = holder, list = {}, base = {}, speed = (options.Speed or 25) * 0.4 }
	for index = 0, count - 1 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, options.Width or 22, 1, 0)
		ray.BackgroundColor3 = index % 2 == 0 and (options.Color or C.Gold) or (options.Alt or C.Bone)
		ray.BackgroundTransparency = math.max(options.Transparency or 0.6, 0.72)
		ray.BorderSizePixel = 0
		ray.Rotation = index * (180 / count)
		ray.Parent = holder
		table.insert(entry.list, ray)
		table.insert(entry.base, ray.Rotation)
	end
	table.insert(effects.rays, entry)
	return holder
end

-- Compatibilidade: o brilho deslizante foi aposentado. Devolve uma camada
-- vazia e invisível com o mesmo nome, para as telas continuarem funcionando.
function Theme.shimmer(target: GuiObject, radius: number?)
	local overlay = Instance.new("Frame")
	overlay.Name = "Shimmer"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 4
	Theme.round(overlay, plateRadius(radius))
	overlay.Parent = target
	return overlay
end

-- Antiga nebulosa: agora é uma grade fina de carta de navegação (mapa de campo).
function Theme.nebula(parent: GuiObject, accent: Color3?)
	local holder = Instance.new("Frame")
	holder.Name = "Nebula"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Parent = parent
	local color = accent or C.Teal
	for index = 1, 9 do
		for _, vertical in ipairs({ true, false }) do
			local line = Instance.new("Frame")
			line.BorderSizePixel = 0
			line.BackgroundColor3 = color
			line.BackgroundTransparency = index == 5 and 0.82 or 0.92
			line.Position = vertical and UDim2.fromScale(index / 10, 0) or UDim2.fromScale(0, index / 10)
			line.Size = vertical and UDim2.new(0, 1, 1, 0) or UDim2.new(1, 0, 0, 1)
			line.ZIndex = holder.ZIndex
			line.Parent = holder
		end
	end
	return holder
end

-- Céu de fundo: pontos estáticos e discretos (sem cintilar).
function Theme.starfield(parent: GuiObject, count: number?)
	local holder = Instance.new("Frame")
	holder.Name = "Stars"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Parent = parent
	local random = Random.new(7)
	for _ = 1, math.floor((count or 36) * 0.6) do
		local size = random:NextInteger(1, 2)
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(random:NextNumber(), random:NextNumber())
		dot.Size = UDim2.fromOffset(size, size)
		dot.BackgroundColor3 = random:NextNumber() < 0.15 and C.Gold or C.Chalk
		dot.BackgroundTransparency = 0.35 + random:NextNumber() * 0.45
		dot.BorderSizePixel = 0
		dot.Parent = holder
	end
	return holder
end

-- Papel picado caindo do topo da tela (celebrações).
function Theme.confetti(screen: GuiObject | ScreenGui, amount: number?)
	if Theme.reducedMotion(screen) then return end
	local palette = { C.Gold, C.Orange, C.Bone, C.Teal, C.Moss, C.Plum }
	local total = amount or 40
	if lowGraphics(screen) then total = total // 2 end
	for _ = 1, total do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random()
		piece.Position = UDim2.new(x, 0, 0, -20 - math.random(0, 120))
		piece.Size = UDim2.fromOffset(math.random(6, 12), math.random(4, 7))
		piece.BackgroundColor3 = palette[math.random(1, #palette)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 50
		piece.Parent = screen
		local duration = 1.6 + math.random() * 1.2
		TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(x + (math.random() - 0.5) * 0.25, 0, 1, 40),
			Rotation = piece.Rotation + math.random(-540, 540),
		}):Play()
		Debris:AddItem(piece, duration + 0.1)
	end
end

-- ---------- Ícones vetoriais (feitos de Frames, sem imagens externas) ----------
-- Estilo carimbo/adesivo: formas chapadas de 2–3 cores com contorno de tinta.
-- Todo ícone é desenhado numa caixa de 32×32, centrado em (16, 16) e dentro de
-- 1..31 px (contorno incluído). A rotação de um Frame gira em torno do centro.
--
-- Cada desenho usa uma "caneta" (pen) com camadas. Em cada camada, primeiro
-- saem os contornos de todas as peças `fill` (a mesma forma, 1,25 px maior, em
-- tinta), depois os preenchimentos e por fim os detalhes `mark` (sem contorno).
-- Assim peças da mesma camada formam uma silhueta única, e uma camada nova
-- (`p:layer()`) desenha por cima com o próprio contorno.

local OUTLINE = 1.25
local WOOD = Color3.fromHex("#8A5A35")

local function iconRect(parent, x, y, width, height, color, radius, angle)
	local piece = Instance.new("Frame")
	piece.Position = UDim2.fromOffset(x, y)
	piece.Size = UDim2.fromOffset(width, height)
	piece.BackgroundColor3 = color
	piece.BorderSizePixel = 0
	piece.Rotation = angle or 0
	if radius and radius > 0 then
		Theme.round(piece, radius)
	end
	piece.Parent = parent
	return piece
end

-- Anel vazado. O UIStroke cresce para fora da moldura, então ela encolhe pela
-- espessura e o anel ocupa exatamente (x, y, width, height).
local function iconRingFrame(parent, x, y, width, height, color, thickness, angle)
	local ring = iconRect(parent, x + thickness, y + thickness, width - thickness * 2, height - thickness * 2, color, 999, angle)
	ring.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = ring
	return ring
end

local Pen = {}
Pen.__index = Pen

function Pen.new(icon, ink)
	local self = setmetatable({ icon = icon, ink = ink, layers = {}, current = nil }, Pen)
	self:layer()
	return self
end

function Pen:layer()
	local layer = { fills = {}, marks = {} }
	table.insert(self.layers, layer)
	self.current = layer
	return self
end

-- Peça com contorno (entra na silhueta da camada).
function Pen:fill(x, y, width, height, color, radius, angle)
	table.insert(self.current.fills, { false, x, y, width, height, color, radius or 0, angle or 0 })
	return self
end

-- Anel com contorno dos dois lados.
function Pen:ring(x, y, width, height, color, thickness, angle)
	table.insert(self.current.fills, { true, x, y, width, height, color, thickness, angle or 0 })
	return self
end

-- Detalhe chapado, sem contorno (desenhado por cima da camada).
function Pen:mark(x, y, width, height, color, radius, angle)
	table.insert(self.current.marks, { false, x, y, width, height, color, radius or 0, angle or 0 })
	return self
end

function Pen:markRing(x, y, width, height, color, thickness, angle)
	table.insert(self.current.marks, { true, x, y, width, height, color, thickness, angle or 0 })
	return self
end

local function drawShape(icon, shape)
	if shape[1] then
		iconRingFrame(icon, shape[2], shape[3], shape[4], shape[5], shape[6], shape[7], shape[8])
	else
		iconRect(icon, shape[2], shape[3], shape[4], shape[5], shape[6], shape[7], shape[8])
	end
end

function Pen:render()
	local o = OUTLINE
	for _, layer in ipairs(self.layers) do
		for _, shape in ipairs(layer.fills) do
			local x, y, width, height = shape[2] - o, shape[3] - o, shape[4] + o * 2, shape[5] + o * 2
			if shape[1] then
				iconRingFrame(self.icon, x, y, width, height, self.ink, shape[7] + o * 2, shape[8])
			else
				iconRect(self.icon, x, y, width, height, self.ink, shape[7] > 0 and shape[7] + o or 0, shape[8])
			end
		end
		for _, shape in ipairs(layer.fills) do drawShape(self.icon, shape) end
		for _, shape in ipairs(layer.marks) do drawShape(self.icon, shape) end
	end
end

-- Rostinho dos pets: olhos simples de tinta e boca curta, levemente torta.
local function petFace(p, eyeY, spread, mouth)
	spread = spread or 4.5
	p:mark(16 - spread - 1.5, eyeY, 3, 4, C.Ink, 1.5)
	p:mark(16 + spread - 1.5, eyeY + 0.5, 3, 3.5, C.Ink, 1.5)
	if mouth ~= false then
		p:mark(14, eyeY + 7, 4.5, 1.5, C.Ink, 0.75, -6)
	end
end

-- Hexágono regular: três retângulos girados 0°, 60° e 120° (raio = distância ao vértice).
local function hexagon(p, cx, cy, radius, color, angle, asMark)
	local width, height = radius, radius * math.sqrt(3)
	for step = 0, 2 do
		if asMark then
			p:mark(cx - width / 2, cy - height / 2, width, height, color, 0, (angle or 0) + step * 60)
		else
			p:fill(cx - width / 2, cy - height / 2, width, height, color, 0, (angle or 0) + step * 60)
		end
	end
end

local function shade(color: Color3, amount: number): Color3
	return color:Lerp(C.Ink, amount)
end

local function tint(color: Color3, amount: number): Color3
	return color:Lerp(C.Bone, amount)
end

local iconDrawers = {}

-- Interface e navegação
iconDrawers.shop = function(p, accent, ink, light)
	p:fill(5, 13, 22, 15, light, 1)
	p:mark(7.5, 17, 4, 4, accent:Lerp(light, 0.4), 0)
	p:mark(13.5, 18, 6, 10, ink, 1)
	p:layer()
	p:fill(3.5, 6, 25, 8, accent, 1, -2)
	p:mark(8.5, 6.2, 5, 7.6, light, 0, -2)
	p:mark(18.5, 5.8, 5, 7.6, light, 0, -2)
end
iconDrawers.pack = function(p, accent, ink, light)
	p:ring(10.5, 2.5, 11, 10, shade(accent, 0.35), 2.5)
	p:layer()
	p:fill(6, 8, 20, 20, accent, 4)
	p:mark(8, 11, 2, 7, shade(accent, 0.3), 0)
	p:layer()
	p:fill(9.5, 17, 13, 8, shade(accent, 0.25), 2)
	p:mark(14.5, 15.5, 3, 3.5, light, 1)
end
iconDrawers.mission = function(p, accent, ink, light)
	p:fill(7, 5, 18, 24, light, 2, -4)
	p:layer()
	p:fill(11, 2.5, 10, 5, accent, 1, -4)
	p:mark(10.5, 12, 11, 2, ink, 0, -4)
	p:mark(11, 17, 11, 2, ink, 0, -4)
	p:mark(11.5, 22, 7, 2, ink, 0, -4)
end
iconDrawers.menu = function(p, accent, ink, light)
	p:fill(4, 4, 11, 11, light, 2)
	p:fill(17, 4, 11, 11, accent, 2)
	p:fill(4, 17, 11, 11, accent, 2)
	p:fill(17, 17, 11, 11, light, 2)
end
iconDrawers.settings = function(p, accent, ink, light)
	for _, y in ipairs({ 7, 15, 23 }) do
		p:fill(4, y, 24, 3, light, 1)
	end
	p:layer()
	p:fill(8, 5, 6, 7, accent, 1)
	p:fill(19, 13, 6, 7, accent, 1)
	p:fill(12, 21, 6, 7, accent, 1)
end
iconDrawers.drill = function(p, accent, ink, light)
	p:fill(7, 16, 7, 11, accent, 1, 12)
	p:fill(3, 8, 15, 11, light, 2)
	p:fill(17, 9.5, 6, 8, accent, 1)
	p:fill(22.5, 11, 5, 5, C.SteelGray, 0)
	p:fill(27, 12, 3, 3, C.SteelGray, 0)
	p:mark(5.5, 10.5, 2, 6, ink, 0)
	p:mark(9, 10.5, 2, 6, ink, 0)
	p:mark(19.5, 9.5, 1.5, 8, shade(accent, 0.35), 0)
end
iconDrawers.coin = function(p, accent, ink, light)
	p:fill(4, 4, 24, 24, accent, 12)
	p:markRing(8, 8, 16, 16, shade(accent, 0.35), 1.5)
	p:mark(14.5, 11, 3, 10, shade(accent, 0.35), 1)
end
iconDrawers.bolt = function(p, accent, ink, light)
	p:fill(14, 2, 7, 15, accent, 1, 28)
	p:fill(10, 13, 13, 5, accent, 1)
	p:fill(12, 15, 7, 15, accent, 1, 28)
	p:mark(16.5, 5, 2, 7, tint(accent, 0.55), 0, 28)
end
iconDrawers.gem = function(p, accent, ink, light)
	p:fill(8, 8, 16, 16, accent, 2, 45)
	p:mark(11, 11, 10, 10, tint(accent, 0.4), 1, 45)
	p:mark(14, 14, 4, 4, accent, 0, 45)
end
iconDrawers.star = function(p, accent, ink, light)
	p:fill(7, 7, 18, 18, accent, 1)
	p:fill(7, 7, 18, 18, accent, 1, 45)
	p:mark(11, 11, 10, 10, tint(accent, 0.45), 5)
	p:mark(14, 14, 4, 4, shade(accent, 0.3), 2)
end
iconDrawers.lock = function(p, accent, ink, light)
	p:ring(9.5, 3, 13, 17, C.SteelGray, 3)
	p:layer()
	p:fill(6, 13, 20, 15, accent, 2)
	p:mark(14, 17, 4, 4, ink, 2)
	p:mark(15, 19, 2, 5, ink, 0)
end
iconDrawers.robot = function(p, accent, ink, light)
	p:fill(15, 3, 2, 6, C.SteelGray, 0)
	p:fill(13, 2, 6, 3.5, accent, 1)
	p:fill(2, 13, 4, 7, accent, 1)
	p:fill(26, 13, 4, 7, accent, 1)
	p:fill(5, 8, 22, 19, light, 3)
	p:mark(8, 12, 16, 8, ink, 2)
	p:mark(10.5, 14, 4, 4, accent, 1)
	p:mark(18, 14.5, 3.5, 3.5, accent, 1)
	p:mark(12, 22.5, 8, 2, shade(light, 0.4), 0)
end
iconDrawers.pin = function(p, accent, ink, light)
	p:mark(11, 27.5, 10, 2.5, shade(light, 0.35), 1)
	p:fill(11.5, 15, 9, 9, accent, 1, 45)
	p:fill(8, 3, 16, 16, accent, 8)
	p:mark(13, 8, 6, 6, light, 3)
end
iconDrawers.target = function(p, accent, ink, light)
	p:fill(4, 4, 24, 24, light, 12)
	p:mark(8, 8, 16, 16, accent, 8)
	p:mark(12, 12, 8, 8, light, 4)
	p:mark(14.5, 14.5, 3, 3, ink, 1.5)
end
-- Já tenho: um V grosso.
iconDrawers.check = function(p, accent)
	p:fill(4.5, 17, 12, 6, accent, 2, 45)
	p:fill(9, 12.5, 21, 6, accent, 2, -49)
end
iconDrawers.sound = function(p, accent, ink, light)
	p:fill(4, 12, 7, 9, light, 1)
	p:fill(8, 8, 7, 17, light, 1)
	p:layer()
	p:fill(19, 10, 3, 13, accent, 1)
	p:fill(24.5, 6.5, 3, 20, accent, 1)
end
iconDrawers.motion = function(p, accent, ink, light)
	p:fill(3, 9, 13, 3, light, 1)
	p:fill(5, 15, 15, 3, accent, 1)
	p:fill(3, 21, 10, 3, light, 1)
	p:layer()
	p:fill(18, 9, 11, 11, accent, 5.5)
	p:mark(18, 13.8, 11, 1.5, shade(accent, 0.35), 0, -20)
end
iconDrawers.sparkle = function(p, accent, ink, light)
	p:fill(14, 3, 4, 26, accent, 1)
	p:fill(3, 14, 26, 4, accent, 1)
	p:fill(11.5, 11.5, 9, 9, accent, 1, 45)
	p:mark(14.5, 14.5, 3, 3, light, 0, 45)
end
iconDrawers.rebirth = function(p, accent, ink, light)
	p:ring(4, 5, 23, 23, accent, 4)
	p:fill(19, 6, 10, 4, accent, 1)
	p:fill(25, 2, 4, 10, accent, 1)
	p:mark(13, 14, 5, 5, ink, 2.5)
end
iconDrawers.gift = function(p, accent, ink, light)
	p:fill(8, 3, 8, 7, light, 3, -25)
	p:fill(16, 3, 8, 7, light, 3, 25)
	p:layer()
	p:fill(4, 13, 24, 16, accent, 1)
	p:fill(2, 9, 28, 6, tint(accent, 0.25), 1)
	p:mark(14, 9, 4, 20, light, 0)
	p:mark(2, 14.5, 28, 1, shade(accent, 0.4), 0)
end
iconDrawers.egg = function(p, accent, ink, light)
	p:fill(7.5, 3, 17, 26, accent, 8.5)
	p:mark(7.5, 15, 17, 3, light, 0)
	p:mark(11, 8, 4, 4, shade(accent, 0.3), 2)
	p:mark(18, 21, 4, 4, shade(accent, 0.3), 2)
	p:mark(12, 22, 3, 3, shade(accent, 0.3), 1.5)
end
-- Fusão: três que descem e viram um maior.
iconDrawers.fusion = function(p, accent, ink, light)
	for _, x in ipairs({ 2, 12, 22 }) do p:fill(x, 2, 8, 8, light, 4) end
	p:fill(5, 11, 3, 8, light, 1, -45)
	p:fill(24, 11, 3, 8, light, 1, 45)
	p:fill(14.5, 11, 3, 6, light, 1)
	p:layer()
	p:fill(8, 15, 16, 16, accent, 8)
	p:mark(12, 19, 4, 4, tint(accent, 0.5), 2)
end
iconDrawers.rocket = function(p, accent, ink, light)
	p:fill(13, 24, 6, 6, C.Orange, 2)
	p:fill(7, 16, 5, 9, accent, 1, -15)
	p:fill(20, 16, 5, 9, accent, 1, 15)
	p:layer()
	p:fill(12, 2, 8, 23, light, 4)
	p:mark(13.5, 8, 5, 5, accent, 2.5)
	p:mark(12, 18, 8, 2, shade(light, 0.4), 0)
end
iconDrawers.clock = function(p, accent, ink, light)
	p:fill(13, 1, 6, 4, accent, 1)
	p:fill(4, 5, 24, 24, accent, 12)
	p:mark(7, 8, 18, 18, light, 9)
	p:mark(15, 10, 2.5, 8, ink, 1)
	p:mark(15, 16, 7, 2.5, ink, 1)
end
iconDrawers.trophy = function(p, accent, ink, light)
	p:fill(4, 6, 6, 8, shade(accent, 0.2), 3)
	p:fill(22, 6, 6, 8, shade(accent, 0.2), 3)
	p:fill(8, 4, 16, 13, accent, 5)
	p:fill(14, 16, 4, 6, accent, 0)
	p:fill(9, 22, 14, 6, shade(accent, 0.25), 1)
	p:mark(8, 9.5, 16, 2, shade(accent, 0.3), 0)
	p:mark(12, 24, 8, 2, light, 0)
end

-- Ferramentas por família (cabo de madeira com fita, cabeça pintada)
iconDrawers.pickaxe = function(p, accent, ink, light)
	p:fill(14, 7, 4, 24, WOOD, 1, 35)
	p:mark(10.1, 22.4, 5, 3, C.Orange, 0, 35)
	p:layer()
	p:fill(4, 5, 24, 6, accent, 2, -12)
	p:fill(3, 7, 5, 7, tint(accent, 0.3), 1, -40)
	p:fill(24, 3, 5, 7, tint(accent, 0.3), 1, 15)
	p:mark(14, 6, 4, 4, shade(accent, 0.35), 1, -12)
end
iconDrawers.hammer = function(p, accent, ink, light)
	p:fill(15, 12, 4, 19, WOOD, 1, 30)
	p:mark(12.5, 24, 5, 3, C.Orange, 0, 30)
	p:layer()
	p:fill(7, 4, 18, 11, accent, 2, 30)
	p:mark(9, 8.5, 14, 2, shade(accent, 0.3), 0, 30)
end
iconDrawers.blade = function(p, accent, ink, light)
	p:fill(15, 2, 6, 21, accent, 2, 40)
	p:mark(17, 4, 2, 14, tint(accent, 0.55), 1, 40)
	p:layer()
	p:fill(10, 19, 4, 11, WOOD, 1, 40)
	p:fill(6, 19, 12, 4, C.SteelGray, 1, 40)
end
iconDrawers.laser = function(p, accent, ink, light)
	p:fill(6, 15, 6, 11, C.SteelGray, 1, -10)
	p:fill(3, 8, 20, 10, light, 2)
	p:fill(21, 10, 7, 6, accent, 1)
	p:mark(6, 10.5, 12, 3, accent, 0)
	p:mark(25, 11.5, 2, 3, tint(accent, 0.6), 0)
end

-- Minérios de Terra Nova: rocha com veio e cristal
iconDrawers.nugget = function(p, accent, ink, light)
	p:fill(4, 13, 15, 14, shade(accent, 0.2), 6)
	p:fill(13, 6, 15, 15, accent, 7)
	p:fill(9, 17, 10, 9, accent, 4)
	p:mark(17, 9, 5, 3, tint(accent, 0.55), 1.5, -15)
	p:mark(8, 20, 3, 2, shade(accent, 0.4), 1)
end
iconDrawers.shard = function(p, accent, ink, light)
	p:fill(7, 8, 7, 20, shade(accent, 0.3), 1, -18)
	p:fill(20, 10, 6, 17, shade(accent, 0.15), 1, 28)
	p:layer()
	p:fill(13, 3, 8, 26, accent, 1, 8)
	p:mark(15, 6, 2, 12, tint(accent, 0.6), 0, 8)
end
iconDrawers.diamond = function(p, accent, ink, light)
	p:fill(9, 10, 14, 14, accent, 1, 45)
	p:fill(5, 8, 22, 7, tint(accent, 0.35), 1)
	p:mark(7, 8, 18, 2.5, tint(accent, 0.6), 0)
	p:mark(15, 16, 2, 7, tint(accent, 0.45), 0)
	p:mark(5, 14.2, 22, 1, shade(accent, 0.3), 0)
end

-- Minérios de Vulkar: basalto escuro com veios de lava.
iconDrawers.ember = function(p, accent, ink, light)
	local basalt = C.SteelGray:Lerp(C.Ink, 0.45)
	p:fill(3, 11, 20, 17, basalt, 5, -8)
	p:fill(12, 5, 17, 18, basalt:Lerp(light, 0.1), 5, 10)
	p:mark(7, 14, 9, 2.5, C.Orange, 0, 35)
	p:mark(13, 15, 9, 2.5, C.Orange, 0, -35)
	p:mark(19, 10, 8, 2.5, C.Orange, 0, 40)
	p:mark(14, 15, 4, 4, C.Gold, 2)
	p:mark(9, 21, 4, 3, accent, 1)
end
iconDrawers.magma = function(p, accent, ink, light)
	p:fill(3, 23, 26, 7, shade(accent, 0.35), 3)
	p:layer()
	p:fill(8, 11, 16, 16, accent, 8)
	p:fill(11, 6, 10, 10, accent, 1, 45)
	p:mark(11, 15, 10, 10, C.Orange, 5)
	p:mark(14, 19, 5, 5, C.Gold, 2.5)
end
iconDrawers.flame = function(p, accent, ink, light)
	p:fill(6, 12, 20, 18, C.Orange, 9)
	p:fill(9, 5, 14, 14, C.Orange, 2, 45)
	p:fill(5, 9, 5, 9, C.Orange, 2, -25)
	p:fill(22, 11, 5, 8, C.Orange, 2, 25)
	p:mark(10, 17, 12, 12, accent, 6)
	p:mark(12, 12, 8, 8, accent, 1, 45)
	p:mark(13, 21, 6, 7, tint(accent, 0.6), 3)
end

-- Minérios de Cryon: gelo e aurora.
iconDrawers.frost = function(p, accent, ink, light)
	local edge = tint(accent, 0.35)
	for step = 0, 2 do
		p:fill(14.75, 3.5, 2.5, 25, edge, 0, step * 60)
	end
	for step = 0, 5 do
		local angle = step * 60
		local rad = math.rad(angle)
		local px, py = 16 + math.sin(rad) * 8.5, 16 - math.cos(rad) * 8.5
		p:fill(px - 1, py - 3, 2, 6, edge, 0, angle + 50)
		p:fill(px - 1, py - 3, 2, 6, edge, 0, angle - 50)
	end
	hexagon(p, 16, 16, 5, accent, 30, true)
	p:mark(14.5, 14.5, 3, 3, light, 0, 45)
end
iconDrawers.icicle = function(p, accent, ink, light)
	local deep = shade(accent, 0.25)
	p:fill(4.5, 9, 6, 10, deep, 1)
	p:fill(6, 18, 3, 6, deep, 1)
	p:layer()
	p:fill(21.5, 9, 6, 12, deep, 1)
	p:fill(23, 20, 3, 6, deep, 1)
	p:layer()
	p:fill(12, 9, 8, 12, accent, 2)
	p:fill(13.5, 20, 5, 6, accent, 1)
	p:fill(15, 25, 2, 4.5, accent, 0)
	p:mark(14, 11, 2, 9, tint(accent, 0.6), 0)
	p:layer()
	p:fill(3, 4, 26, 7, tint(accent, 0.6), 2, -2)
	p:mark(6, 5.5, 9, 2, light, 0, -2)
end
iconDrawers.aurora = function(p, accent, ink, light)
	local deep = shade(accent, 0.3)
	p:fill(4, 12, 7, 15, deep, 1, -22)
	p:fill(21, 12, 7, 15, deep, 1, 22)
	p:layer()
	p:fill(11, 8, 10, 17, accent, 1)
	p:fill(12.5, 4, 7, 7, accent, 0, 45)
	p:fill(12.5, 21.5, 7, 7, accent, 0, 45)
	p:mark(11, 11, 10, 3, C.Teal, 0)
	p:mark(11, 16, 10, 3, C.Moss, 0)
	p:mark(13, 7, 2, 4, light, 0)
end

-- Minérios de Nebulon: prismas, vazio e estrelas.
iconDrawers.prism = function(p, accent, ink, light)
	hexagon(p, 16, 16, 12, accent, 0)
	hexagon(p, 16, 16, 6.5, tint(accent, 0.45), 0, true)
	p:mark(9, 9, 6, 2, light, 0, -30)
	p:mark(21, 20, 3.5, 3.5, C.Gold, 0, 45)
end
iconDrawers.void = function(p, accent, ink, light)
	p:ring(1.5, 12, 29, 8, tint(accent, 0.25), 2, -20)
	p:layer()
	p:fill(7, 7, 18, 18, C.Charcoal:Lerp(accent, 0.3), 9)
	p:mark(11, 11, 10, 10, shade(accent, 0.5), 5)
	p:mark(14, 14, 4, 4, accent, 2)
end
iconDrawers.starOre = function(p, accent, ink, light)
	p:fill(15, 2, 2, 28, tint(accent, 0.5), 0)
	p:fill(2, 15, 28, 2, tint(accent, 0.5), 0)
	p:layer()
	p:fill(7, 7, 18, 18, accent, 1)
	p:fill(7, 7, 18, 18, accent, 1, 45)
	p:mark(10.5, 10.5, 11, 11, tint(accent, 0.5), 1, 22.5)
	p:mark(13.5, 13.5, 5, 5, light, 2.5)
end

-- Minérios e planeta de Brainrot
iconDrawers.bananaOre = function(p, accent, ink, light)
	p:fill(20, 2, 5, 7, shade(C.Gold, 0.55), 1, 20)
	p:fill(16, 6, 10, 10, accent, 3, 20)
	p:fill(12, 13, 11, 10, accent, 3, 40)
	p:fill(4, 19, 13, 9, accent, 3, 12)
	p:mark(17, 10, 4, 5, light, 2)
	p:mark(22, 11, 4, 5, light, 2)
	p:mark(18.5, 12, 2, 2.5, ink, 1)
	p:mark(23.5, 13, 2, 2.5, ink, 1)
	p:mark(7, 22, 7, 2, tint(accent, 0.5), 1, 12)
end
iconDrawers.auraOre = function(p, accent, ink, light)
	p:fill(5, 1.5, 22, 3, C.Gold, 1.5)
	p:layer()
	p:fill(8, 8, 16, 20, accent, 2)
	p:fill(10, 5, 12, 12, tint(accent, 0.35), 1, 45)
	p:mark(6, 14, 20, 3, ink, 0)
	p:mark(8, 16, 7, 4, ink, 0)
	p:mark(17, 16, 7, 4, ink, 0)
	p:mark(9, 15, 2, 2, light, 0)
	p:mark(18, 15, 2, 2, light, 0)
	p:mark(13, 23, 7, 1.5, ink, 0, -10)
end
iconDrawers.sixSevenOre = function(p, accent, ink, light)
	p:fill(3, 7, 5, 18, C.Gold, 2)
	p:fill(3, 5, 11, 5, C.Gold, 2)
	p:fill(3, 14, 12, 5, C.Gold, 2)
	p:fill(10, 14, 5, 13, C.Gold, 2)
	p:fill(3, 22, 12, 5, C.Gold, 2)
	p:fill(17, 5, 12, 5, accent, 2)
	p:fill(20.5, 7, 5, 21, accent, 2, 20)
	p:mark(5, 8, 2, 4, light, 1)
	p:mark(19, 6.5, 5, 1.5, light, 0)
end
iconDrawers.planetBrainrot = function(p, accent, ink, light)
	p:fill(4, 4, 24, 24, C.Pink, 12)
	p:mark(7, 7, 8, 5, tint(C.Pink, 0.5), 2.5, -20)
	p:mark(6, 21, 9, 4, C.Gold, 2, 10)
	p:mark(9, 12, 6, 8, light, 3)
	p:mark(17, 12, 6, 8, light, 3)
	p:mark(11, 14.5, 3, 4, ink, 1.5)
	p:mark(18, 14.5, 3, 4, ink, 1.5)
	p:mark(13, 23, 8, 2, ink, 1, -6)
end

-- Minérios e planetas de Lanchônia, Banhônia e Recreio
local function gaze(p, x, y, gap, size, ink, light)
	for side = 0, 1 do
		p:mark(x + side * gap, y, size, size * 1.15, light, size / 2)
		p:mark(x + side * gap + size * 0.3, y + size * 0.35, size * 0.5, size * 0.6, ink, size * 0.25)
	end
end
iconDrawers.cheeseOre = function(p, accent, ink, light)
	p:fill(3, 9, 26, 19, accent, 3)
	p:fill(3, 5, 26, 6, C.Orange, 2)
	p:mark(5, 22, 5, 4, shade(accent, 0.25), 2)
	p:mark(22, 20, 5, 5, shade(accent, 0.25), 2.5)
	p:mark(24, 12, 3, 3, shade(accent, 0.25), 1.5)
	gaze(p, 9, 13, 8, 6, ink, light)
	p:mark(13, 23, 7, 1.8, ink, 0.9)
end
iconDrawers.ketchupOre = function(p, accent, ink, light)
	p:fill(14, 0, 4, 6, light, 1)
	p:fill(10, 4, 12, 6, light, 1.5)
	p:layer()
	p:fill(6, 9, 20, 21, accent, 4)
	p:mark(6, 21, 20, 6, light, 0)
	p:mark(13, 22, 6, 4, accent, 2)
	gaze(p, 9.5, 12, 7, 6, ink, light)
end
iconDrawers.baconOre = function(p, accent, ink, light)
	for step = 0, 3 do
		p:fill(4 + step % 2 * 3, 2 + step * 7, 21, 8, accent, 2, step % 2 == 0 and -8 or 8)
	end
	for step = 0, 3 do
		p:mark(8 + step % 2 * 3, 3 + step * 7, 3, 7, tint(accent, 0.75), 0, step % 2 == 0 and -8 or 8)
		p:mark(19 + step % 2 * 3, 3 + step * 7, 2, 7, tint(accent, 0.75), 0, step % 2 == 0 and -8 or 8)
	end
	gaze(p, 11, 11, 7, 6, ink, light)
end
iconDrawers.soapOre = function(p, accent, ink, light)
	p:fill(2, 9, 28, 19, accent, 8, -6)
	p:mark(6, 12, 20, 12, tint(accent, 0.35), 5, -6)
	gaze(p, 9.5, 12, 8, 6, ink, light)
	p:mark(14, 21, 6, 1.8, ink, 0.9, -6)
	p:fill(21, 1, 8, 8, tint(C.Teal, 0.6), 4)
	p:fill(15, 3, 5, 5, tint(C.Teal, 0.6), 2.5)
end
iconDrawers.sudsOre = function(p, accent, ink, light)
	p:fill(2, 15, 14, 14, accent, 7)
	p:fill(16, 15, 14, 14, accent, 7)
	p:fill(7, 5, 18, 18, light, 9)
	p:mark(5, 22, 6, 4, light, 2)
	p:mark(21, 22, 6, 4, light, 2)
	gaze(p, 9.5, 10, 7.5, 6, ink, light)
	p:mark(14, 19, 4, 4, ink, 2)
end
iconDrawers.duckOre = function(p, accent, ink, light)
	p:fill(3, 15, 25, 14, accent, 7)
	p:fill(8, 3, 17, 16, accent, 8)
	p:fill(12, 13, 12, 5, C.Orange, 2)
	p:mark(5, 19, 9, 6, shade(accent, 0.18), 3)
	gaze(p, 10.5, 6, 7, 5.5, ink, light)
end
iconDrawers.eraserOre = function(p, accent, ink, light)
	p:fill(6, 2, 20, 16, accent, 5, 8)
	p:fill(4, 21, 20, 8, C.Blue or C.Teal, 2, 8)
	p:layer()
	p:fill(4, 15, 22, 9, light, 1, 8)
	p:mark(6, 18, 17, 2, C.Orange, 0, 8)
	gaze(p, 10, 5, 7.5, 6, ink, light)
end
iconDrawers.chalkOre = function(p, accent, ink, light)
	p:fill(3, 9, 7, 20, C.Pink, 2, -8)
	p:fill(22, 8, 7, 21, C.Gold, 2, 8)
	p:layer()
	p:fill(10, 2, 12, 28, light, 3)
	p:mark(10, 21, 12, 6, C.Moss, 0)
	gaze(p, 10.8, 7, 5.4, 4.8, ink, light)
	p:mark(14, 16, 4, 1.6, ink, 0.8)
end
iconDrawers.gradeOre = function(p, accent, ink, light)
	p:fill(3, 2, 26, 28, light, 1, -4)
	for line = 0, 4 do p:mark(4, 7 + line * 5, 24, 1, tint(C.Teal, 0.5), 0, -4) end
	p:mark(7, 8, 4.5, 16, accent, 1)
	p:mark(5, 10, 4, 3.5, accent, 1, -30)
	p:ring(14, 8, 12, 16, accent, 4.2, 0)
end
iconDrawers.planetLanchonia = function(p, accent, ink, light)
	p:fill(3, 3, 26, 13, C.Gold, 8)
	p:fill(2, 14, 28, 4, C.Moss, 2)
	p:fill(3, 17, 26, 5, shade(C.Orange, 0.55), 2)
	p:fill(3, 21, 26, 8, C.Gold, 4)
	p:mark(6, 17, 9, 3, C.Orange, 0)
	gaze(p, 9, 6, 8, 6, ink, light)
	p:mark(6, 6, 2, 1.5, light, 0.7, 20)
	p:mark(25, 7, 2, 1.5, light, 0.7, -20)
end
iconDrawers.planetBanhonia = function(p, accent, ink, light)
	p:fill(3, 4, 26, 26, accent, 13)
	p:mark(3, 20, 26, 7, light, 3.5)
	p:mark(5, 17, 8, 7, light, 3.5)
	p:mark(17, 17, 9, 7, light, 4)
	gaze(p, 9, 9, 8, 6, ink, light)
	p:fill(12, 0, 9, 7, C.Gold, 3.5)
	p:mark(20, 2, 4, 2, C.Orange, 1)
end
iconDrawers.planetRecreio = function(p, accent, ink, light)
	p:fill(3, 4, 26, 26, light, 13)
	for line = 0, 3 do p:mark(line == 0 and 7 or 4, 10 + line * 5, line == 0 and 18 or 24, 1.2, tint(accent, 0.3), 0) end
	p:mark(9, 6, 1.4, 21, C.Orange, 0)
	gaze(p, 10.5, 10, 8, 6, ink, light)
	p:fill(21, -1, 5, 17, C.Gold, 1, 32)
	p:mark(13, 21, 7, 2, ink, 1)
end

-- Minérios e planetas de Pixelônia, Pijâmia e Festolândia
iconDrawers.tokenOre = function(p, accent, ink, light)
	p:fill(3, 23, 13, 6, shade(accent, 0.2), 2)
	p:fill(17, 24, 12, 5, shade(accent, 0.2), 2)
	p:layer()
	p:fill(5, 2, 22, 22, accent, 11)
	p:ring(8, 5, 16, 16, shade(accent, 0.25), 2, 0)
	gaze(p, 10, 8, 7, 5.5, ink, light)
	p:mark(13, 17, 6, 1.8, ink, 0.9)
end
iconDrawers.pixelOre = function(p, accent, ink, light)
	p:fill(3, 18, 6, 11, shade(accent, 0.35), 0)
	p:fill(23, 14, 6, 15, shade(accent, 0.35), 0)
	p:fill(9, 6, 14, 23, accent, 0)
	p:fill(12, 2, 8, 5, tint(accent, 0.45), 0)
	p:mark(9, 24, 5, 5, tint(accent, 0.45), 0)
	p:mark(18, 19, 5, 5, shade(accent, 0.35), 0)
	for side = 0, 1 do
		p:mark(10.5 + side * 6.5, 10, 4.5, 5.5, light, 0)
		p:mark(12.5 + side * 6.5, 11.5, 2.5, 4, ink, 0)
	end
	p:mark(13, 18, 5, 1.8, ink, 0)
end
iconDrawers.lifeOre = function(p, accent, ink, light)
	p:fill(5, 4, 8, 6, accent, 0)
	p:fill(19, 4, 8, 6, accent, 0)
	p:fill(2, 8, 28, 9, accent, 0)
	p:fill(6, 16, 20, 5, accent, 0)
	p:fill(10, 20, 12, 4, accent, 0)
	p:fill(13.5, 23, 5, 5, accent, 0)
	p:mark(5, 9, 4, 4, tint(accent, 0.7), 0)
	gaze(p, 10, 9, 7, 5.5, ink, light)
	p:mark(13, 17.5, 6, 1.8, ink, 0)
end
iconDrawers.pillowOre = function(p, accent, ink, light)
	p:fill(3, 20, 26, 9, tint(C.Blue or C.Teal, 0.4), 4, 2)
	p:layer()
	p:fill(4, 4, 24, 18, accent, 6, -5)
	p:fill(2, 3, 5, 5, accent, 2, 20)
	p:fill(25, 17, 5, 5, accent, 2, 20)
	gaze(p, 9.5, 9, 7.5, 5.5, ink, light)
	p:mark(9, 8.5, 7, 3, shade(accent, 0.2), 1)
	p:mark(16.5, 8, 7, 3, shade(accent, 0.2), 1)
	p:mark(14, 17, 4, 3, ink, 1.5)
end
iconDrawers.blanketOre = function(p, accent, ink, light)
	for layer = 0, 2 do p:fill(3 + layer, 23 - layer * 5, 26 - layer * 2, 6, layer % 2 == 0 and accent or tint(accent, 0.35), 3) end
	p:mark(7, 13, 3, 16, light, 0)
	p:mark(22, 13, 3, 16, light, 0)
	p:layer()
	p:fill(8, 1, 16, 15, accent, 7)
	p:mark(10, 5, 12, 9, shade(accent, 0.6), 4.5)
	gaze(p, 10.8, 6.5, 5.6, 4.8, ink, light)
end
iconDrawers.dreamOre = function(p, accent, ink, light)
	p:fill(5, 3, 20, 20, accent, 10)
	p:mark(16, 3, 10, 14, shade(accent, 0.55), 6)
	gaze(p, 7, 9, 5.4, 4.8, ink, light)
	p:mark(9, 16, 5, 1.6, ink, 0.8)
	p:layer()
	p:fill(3, 20, 12, 9, light, 4.5)
	p:fill(12, 18, 12, 11, light, 5.5)
	p:fill(20, 21, 9, 8, light, 4)
	p:mark(21, 7, 4, 4, light, 0, 45)
end
iconDrawers.confettiOre = function(p, accent, ink, light)
	p:fill(12, 23, 8, 7, accent, 1)
	p:fill(9.5, 17, 13, 7, light, 1)
	p:fill(7, 11, 18, 7, accent, 1)
	p:fill(5, 9, 22, 4, C.Gold, 1)
	gaze(p, 10, 14, 7, 5, ink, light)
	for index, spec in ipairs({ { 6, 2 }, { 12, 4 }, { 17, 1 }, { 22, 4 }, { 26, 1 }, { 2, 6 } }) do
		p:mark(spec[1], spec[2], 4, 2.5, index % 3 == 0 and C.Pink or index % 3 == 1 and C.Orange or C.Moss, 0, index * 40)
	end
end
iconDrawers.balloonOre = function(p, accent, ink, light)
	p:fill(1, 8, 11, 13, C.Teal, 5.5, -10)
	p:fill(20, 8, 11, 13, C.Gold, 5.5, 10)
	p:layer()
	p:fill(7, 1, 18, 21, accent, 9)
	p:fill(14, 21, 4, 3, accent, 1)
	p:mark(15.4, 24, 1.2, 7, light, 0)
	p:mark(9.5, 4, 3, 5, tint(accent, 0.7), 1.5, 20)
	gaze(p, 10.5, 9, 6.5, 5.5, ink, light)
	p:mark(14, 17, 5, 1.7, ink, 0.8)
end
iconDrawers.brigadeiroOre = function(p, accent, ink, light)
	p:fill(4, 3, 24, 23, accent, 11)
	for index, spec in ipairs({ { 9, 5 }, { 15, 4 }, { 21, 7 }, { 6, 11 }, { 24, 13 } }) do
		p:mark(spec[1], spec[2], 4, 1.8, index % 3 == 0 and C.Gold or index % 3 == 1 and C.Orange or light, 0.9, index * 50)
	end
	gaze(p, 10, 10, 7.5, 6, ink, light)
	p:mark(13, 18, 7, 1.8, light, 0.9)
	p:layer()
	p:fill(4, 22, 24, 8, C.Gold, 2)
	for step = 0, 4 do p:mark(7 + step * 4.6, 22, 1.6, 8, tint(C.Gold, 0.5), 0) end
end
iconDrawers.planetPixelonia = function(p, accent, ink, light)
	-- Planeta em degraus: nada aqui é redondo.
	p:fill(9, 2, 14, 28, C.Moss, 0)
	p:fill(5, 5, 22, 22, C.Moss, 0)
	p:fill(2, 9, 28, 14, C.Moss, 0)
	p:mark(5, 5, 9, 5, tint(C.Moss, 0.4), 0)
	p:mark(2, 18, 10, 5, shade(C.Orange, 0.35), 0)
	p:mark(18, 22, 9, 5, shade(C.Orange, 0.35), 0)
	for side = 0, 1 do
		p:mark(9 + side * 8, 11, 6, 7, light, 0)
		p:mark(12 + side * 8, 13, 3, 4, ink, 0)
	end
	p:mark(13, 21, 7, 2, ink, 0)
end
iconDrawers.planetPijamia = function(p, accent, ink, light)
	p:fill(3, 5, 25, 25, tint(accent, 0.25), 12.5)
	p:mark(5, 21, 10, 5, light, 2.5)
	p:mark(17, 24, 7, 3, light, 1.5)
	gaze(p, 8, 14, 8.5, 6, ink, light)
	p:mark(7.5, 13.5, 7, 3.4, tint(accent, 0.25), 1)
	p:mark(16, 13.5, 7, 3.4, tint(accent, 0.25), 1)
	p:mark(13, 22, 4, 4, ink, 2)
	p:layer()
	p:fill(6, 6, 20, 5, light, 2.5, 6)
	p:fill(9, 0, 15, 8, shade(accent, 0.4), 4, 8)
	p:fill(22, 2, 7, 5, shade(accent, 0.4), 2, 40)
	p:fill(25, 6, 6, 6, light, 3)
end
iconDrawers.planetFestolandia = function(p, accent, ink, light)
	p:fill(3, 7, 26, 23, C.Pink, 11.5)
	p:mark(4, 20, 24, 3, light, 0)
	for index, spec in ipairs({ { 6, 13 }, { 24, 12 }, { 9, 25 }, { 21, 25 }, { 15, 26 } }) do
		p:mark(spec[1], spec[2], 3, 3, index % 2 == 0 and C.Gold or C.Teal, 1.5)
	end
	gaze(p, 9, 12, 8, 6, ink, light)
	p:layer()
	p:fill(10, 4, 12, 5, C.Teal, 1)
	p:fill(12, 0, 8, 5, C.Gold, 1)
	p:fill(14.5, -3, 3, 4, light, 1.5)
end

-- Pets de Terra Nova: corpo chapado, acessório e rosto simples
iconDrawers.pet = function(p, accent, ink, light)
	p:fill(8, 3, 4, 9, accent, 2, -22)
	p:fill(20, 4, 4, 8, accent, 2, 34)
	p:fill(4, 8, 24, 21, accent, 10)
	p:mark(9, 5, 2, 5, shade(accent, 0.3), 1, -22)
	p:mark(10, 22, 12, 6, tint(accent, 0.45), 3)
	petFace(p, 14, 4.5)
end
iconDrawers.petRock = function(p, accent, ink, light)
	p:fill(8, 3, 5, 8, C.Orange, 1, -15)
	p:fill(14, 2, 5, 9, C.Gold, 1)
	p:fill(20, 4, 4, 7, C.Orange, 1, 15)
	p:layer()
	p:fill(5, 9, 22, 20, accent, 4, -2)
	p:mark(8, 24, 4, 2, shade(accent, 0.3), 1)
	p:mark(21, 12, 3, 2, shade(accent, 0.3), 1)
	petFace(p, 14, 4.5)
end
iconDrawers.petCloud = function(p, accent, ink, light)
	p:fill(1.5, 11, 12, 11, tint(accent, 0.3), 5.5)
	p:fill(18.5, 12, 12, 10, tint(accent, 0.3), 5)
	p:fill(5, 6, 22, 20, accent, 10)
	petFace(p, 11, 4.5)
end
-- Meteoro caindo: pedra com cauda.
-- Coroa: guardiões e relíquias.
iconDrawers.crown = function(p, accent, ink, light)
	p:fill(3, 6, 6, 14, C.Gold, 1, -14)
	p:fill(13, 3, 6, 16, C.Gold, 1)
	p:fill(23, 6, 6, 14, C.Gold, 1, 14)
	p:layer()
	p:fill(4, 15, 24, 11, C.Gold, 2)
	p:mark(4.5, 22, 23, 3, shade(C.Gold, 0.35), 0)
	p:mark(14, 17, 4, 4, accent, 0, 45)
	p:mark(8, 17.5, 3, 3, light, 0, 45)
	p:mark(21, 17.5, 3, 3, light, 0, 45)
end
-- Rachadura acesa numa pedra.
iconDrawers.crack = function(p, accent, ink, light)
	p:fill(4, 6, 24, 21, C.SteelGray, 7)
	p:layer()
	p:mark(16, 6, 3, 8, accent, 0, 24)
	p:mark(13, 11, 3, 8, accent, 0, -38)
	p:mark(15.5, 16.5, 3, 9, accent, 0, 20)
	p:mark(18, 11, 2.4, 6, C.Gold, 0, -60)
	p:mark(9.5, 18, 2.4, 6, C.Gold, 0, 55)
end
iconDrawers.meteor = function(p, accent, ink, light)
	p:fill(17, 1, 4, 15, C.Gold, 1, 45)
	p:fill(22, 5, 4, 13, accent, 1, 45)
	p:fill(12, 0, 3, 12, accent, 1, 45)
	p:layer()
	p:fill(3, 11, 18, 17, shade(accent, 0.45), 7)
	p:mark(7, 15, 5, 4, accent, 2)
	p:mark(13, 21, 4, 3, accent, 1.5)
	p:mark(8, 23, 3, 2, light, 1)
end
iconDrawers.petBolt = function(p, accent, ink, light)
	p:fill(6, 2, 5, 10, C.Gold, 1, -25)
	p:fill(21, 3, 5, 9, C.Gold, 1, 30)
	p:layer()
	p:fill(5, 9, 22, 20, accent, 10)
	p:mark(14, 22, 4, 4, C.Gold, 0, 45)
	petFace(p, 14, 4.5)
end
iconDrawers.petIce = function(p, accent, ink, light)
	p:fill(14, 2, 4, 9, light, 1)
	p:fill(8, 4, 4, 7, light, 1, -20)
	p:fill(20, 4, 4, 7, light, 1, 20)
	p:layer()
	p:fill(5, 9, 22, 20, accent, 4)
	p:mark(5, 23, 22, 2, tint(accent, 0.5), 0)
	petFace(p, 14, 4.5)
end
iconDrawers.petSun = function(p, accent, ink, light)
	for angle = 0, 315, 45 do
		local rad = math.rad(angle)
		p:fill(14 + math.cos(rad) * 11, 14 + math.sin(rad) * 11, 4, 4, C.Gold, 0, angle)
	end
	p:layer()
	p:fill(6, 6, 20, 20, accent, 10)
	petFace(p, 12, 4)
end

-- Pets de Vulkar
iconDrawers.petSalamander = function(p, accent, ink, light)
	p:fill(21, 21, 10, 5, shade(accent, 0.2), 2, -35)
	for _, x in ipairs({ 9, 14, 19 }) do p:fill(x, 6, 5, 5, C.Gold, 0, 45) end
	p:layer()
	p:fill(3, 8, 24, 20, accent, 9)
	p:mark(6, 22, 5, 3, shade(accent, 0.3), 1)
	p:mark(20, 22, 5, 3, shade(accent, 0.3), 1)
	p:mark(7, 11, 4, 3, accent:Lerp(C.Gold, 0.5), 1.5)
	p:mark(20, 10, 3, 3, accent:Lerp(C.Gold, 0.5), 1.5)
	petFace(p, 13, 5)
end
iconDrawers.petGolem = function(p, accent, ink, light)
	local rock = shade(accent, 0.35)
	p:fill(1.5, 12, 7, 11, rock, 2, -8)
	p:fill(23.5, 12, 7, 11, rock, 2, 8)
	p:layer()
	p:fill(6, 5, 20, 24, accent, 4)
	p:mark(9, 7, 6, 2.5, C.Orange, 0, 20)
	p:mark(16, 7, 6, 2.5, C.Orange, 0, -25)
	p:mark(8, 22, 16, 4, rock, 1)
	p:mark(14, 22, 4, 4, C.Gold, 0, 45)
	petFace(p, 12, 4.5, false)
end
iconDrawers.petPhoenix = function(p, accent, ink, light)
	p:fill(1.5, 13, 10, 7, C.Orange, 3, -30)
	p:fill(20.5, 13, 10, 7, C.Orange, 3, 30)
	p:fill(3, 17, 8, 6, C.Brick, 3, -20)
	p:fill(21, 17, 8, 6, C.Brick, 3, 20)
	p:fill(11, 2, 4, 9, C.Brick, 2, -20)
	p:fill(14, 1.5, 4, 10, C.Orange, 2)
	p:fill(17, 2, 4, 9, C.Gold, 2, 20)
	p:layer()
	p:fill(7, 8, 18, 20, accent, 9)
	p:mark(11, 19, 10, 8, tint(accent, 0.4), 4)
	p:mark(14, 19, 4, 4, C.Orange, 0, 45)
	petFace(p, 12, 4, false)
end

-- Pets de Cryon
iconDrawers.petPenguin = function(p, accent, ink, light)
	local coat = shade(accent, 0.55)
	p:fill(3, 14, 6, 11, coat, 3, 20)
	p:fill(23, 14, 6, 11, coat, 3, -20)
	p:fill(9, 26.5, 6, 3, C.Orange, 1)
	p:fill(17, 26.5, 6, 3, C.Orange, 1)
	p:layer()
	p:fill(6, 3, 20, 25, coat, 10)
	p:mark(9, 9, 14, 18, light, 7)
	p:mark(11, 4, 4, 2, accent, 1)
	petFace(p, 11, 3.5, false)
	p:mark(14, 17, 4, 4, C.Orange, 0, 45)
end
iconDrawers.petYeti = function(p, accent, ink, light)
	local fur = tint(accent, 0.5)
	for _, x in ipairs({ 6, 13, 20 }) do p:fill(x, 3, 7, 7, fur, 3.5) end
	p:fill(2, 12, 7, 12, fur, 3, 15)
	p:fill(23, 12, 7, 12, fur, 3, -15)
	p:fill(5, 6, 22, 23, fur, 9)
	p:mark(9, 11, 14, 14, accent:Lerp(C.Teal, 0.35), 6)
	petFace(p, 13, 3.5, false)
	p:mark(12, 21, 8, 3, ink, 1)
	p:mark(13, 21, 2, 1.5, light, 0)
	p:mark(17, 21, 2, 1.5, light, 0)
end
iconDrawers.petFox = function(p, accent, ink, light)
	p:fill(5, 4, 9, 9, accent, 1, 45)
	p:fill(18, 4, 9, 9, accent, 1, 45)
	p:fill(2, 17, 8, 8, accent, 1, 45)
	p:fill(22, 17, 8, 8, accent, 1, 45)
	p:fill(4, 9, 24, 18, accent, 9)
	p:mark(7.5, 7, 4, 4, light, 0, 45)
	p:mark(20.5, 7, 4, 4, light, 0, 45)
	p:mark(10, 19, 12, 9, light, 4)
	petFace(p, 13, 5, false)
	p:mark(14, 20, 4, 3, ink, 1)
end

-- Pets de Nebulon
iconDrawers.petPrism = function(p, accent, ink, light)
	p:fill(2.5, 6, 5, 5, C.Teal, 0, 45)
	p:fill(24.5, 21, 5, 5, C.Gold, 0, 45)
	p:layer()
	p:fill(6, 6, 20, 20, accent, 3, 45)
	p:mark(10, 8, 6, 3, tint(accent, 0.55), 1, -45)
	petFace(p, 13, 4)
end
iconDrawers.petWisp = function(p, accent, ink, light)
	p:fill(17, 2, 7, 7, accent, 2, 30)
	p:fill(12, 4, 10, 10, accent, 2, 40)
	p:fill(8, 24, 5, 5, accent, 2.5)
	p:fill(14, 25, 5, 5, accent, 2.5)
	p:fill(20, 24, 5, 5, accent, 2.5)
	p:fill(7, 9, 18, 18, accent, 9)
	p:mark(10, 11, 4, 3, tint(accent, 0.6), 1.5, -30)
	petFace(p, 14, 4, false)
	p:mark(14, 22, 4, 2, ink, 1)
end
iconDrawers.petWhale = function(p, accent, ink, light)
	p:fill(7, 3, 3, 5, C.Teal, 1.5, -20)
	p:fill(12, 2, 3, 6, C.Teal, 1.5, 15)
	p:fill(22, 10, 9, 5, shade(accent, 0.2), 2, -35)
	p:fill(23, 15, 8, 5, shade(accent, 0.2), 2, 25)
	p:layer()
	p:fill(1.5, 9, 25.5, 18, accent, 9)
	p:mark(4, 20, 20, 6, tint(accent, 0.55), 3)
	for _, x in ipairs({ 7, 11, 15, 19 }) do p:mark(x, 21, 1.5, 4, tint(accent, 0.2), 0) end
	petFace(p, 12, 4.5, false)
	p:mark(11, 19, 6, 1.5, ink, 0)
end

-- Planetas: discos chapados com faixas e anel, sem degradê nem reflexo.
iconDrawers.planetTerra = function(p, accent, ink, light)
	p:fill(6, 6, 20, 20, C.Teal, 10)
	p:mark(9, 10, 8, 6, C.Moss, 3, -15)
	p:mark(15, 17, 7, 6, C.Moss, 3, 20)
	p:mark(18, 9, 4, 3, C.Moss, 1)
	p:layer()
	p:ring(2.5, 13, 27, 7, C.Bone, 2, -18)
end
iconDrawers.planetVulkar = function(p, accent, ink, light)
	local basalt = C.SteelGray:Lerp(C.Ink, 0.4)
	p:fill(4, 4, 24, 24, C.Brick, 12)
	p:mark(8, 15, 9, 7, basalt, 3, 15)
	p:mark(16, 7, 7, 6, basalt, 3, -10)
	p:mark(7, 12, 11, 2, C.Orange, 0, 30)
	p:mark(15, 16, 10, 2, C.Gold, 0, -40)
	p:mark(14, 22, 8, 2, C.Orange, 0, 10)
end
iconDrawers.planetCryon = function(p, accent, ink, light)
	p:fill(4, 4, 24, 24, tint(C.Cyan, 0.45), 12)
	p:mark(9, 5, 14, 5, light, 2.5)
	p:mark(6, 15, 20, 2, C.Teal, 0)
	p:mark(8, 19, 16, 2, tint(C.Teal, 0.4), 0)
	p:mark(11, 24, 10, 3, light, 1.5)
end
iconDrawers.planetNebulon = function(p, accent, ink, light)
	p:fill(25, 3, 4, 4, light, 0, 45)
	p:fill(4, 25, 3, 3, C.Gold, 0, 45)
	p:layer()
	p:fill(7, 7, 18, 18, C.Plum, 9)
	p:mark(9.5, 11, 13, 2, C.Pink, 0, -8)
	p:mark(9, 17, 14, 2, tint(C.Plum, 0.35), 0, -8)
	p:layer()
	p:ring(2.5, 12, 27, 8, C.Pink, 2, -20)
end

-- Buraco Sem Fundo, constelações e expedições.
iconDrawers.pit = function(p, accent, ink, light)
	p:fill(2, 9, 28, 17, shade(accent, 0.15), 8.5)
	p:layer()
	p:fill(6, 12, 20, 11, ink, 5.5)
	p:mark(11, 16, 3, 4, light, 1.5)
	p:mark(18, 16, 3, 4, light, 1.5)
	p:layer()
	p:fill(14.5, 1.5, 3, 11, C.Gold, 0)
end
iconDrawers.core = function(p, accent, ink, light)
	p:fill(6, 6, 20, 20, accent, 3, 45)
	p:mark(9, 9, 14, 14, tint(accent, 0.35), 7)
	p:mark(12, 12, 8, 8, light, 4)
	p:mark(14, 14, 4, 4, shade(accent, 0.3), 2)
end
iconDrawers.sky = function(p, accent, ink, light)
	p:fill(2.5, 3.5, 27, 25, Color3.fromHex("#2B2F63"), 5)
	p:mark(7, 15, 11, 1.6, tint(accent, 0.3), 0, -38)
	p:mark(15, 14, 11, 1.6, tint(accent, 0.3), 0, 42)
	p:layer()
	p:fill(4.5, 17, 6, 6, accent, 1, 45)
	p:fill(12.5, 7, 7, 7, light, 1, 45)
	p:fill(21.5, 18, 6, 6, accent, 1, 45)
end
iconDrawers.map = function(p, accent, ink, light)
	p:fill(3, 7, 9, 19, light, 0, -3)
	p:fill(20, 7, 9, 19, light, 0, 3)
	p:layer()
	p:fill(11, 6, 10, 19, tint(accent, 0.55), 0)
	p:mark(6, 18, 5, 2, C.Brick, 0, -20)
	p:mark(12, 14, 5, 2, C.Brick, 0, 20)
	p:mark(18, 12, 5, 2, C.Brick, 0, -25)
	p:mark(23, 17, 6, 2, C.Brick, 0, 45)
	p:mark(23, 17, 6, 2, C.Brick, 0, -45)
end
iconDrawers.book = function(p, accent, ink, light)
	p:fill(6, 3.5, 21, 25, accent, 2)
	p:mark(6, 3.5, 4, 25, shade(accent, 0.35), 1)
	p:mark(12.5, 8, 11, 7, light, 1)
	p:mark(14.5, 10, 7, 1.5, ink, 0)
	p:mark(14.5, 12.4, 5, 1.2, ink, 0)
	p:fill(20, 20, 4, 10, C.Brick, 0)
end
iconDrawers.coffee = function(p, accent, ink, light)
	p:mark(10, 2, 2, 6, light, 1, 15)
	p:mark(16, 1.5, 2, 6, light, 1, -15)
	p:ring(18, 13, 11, 11, light, 3)
	p:layer()
	p:fill(4, 10, 19, 18, light, 3)
	p:mark(6.5, 12, 14, 4, Color3.fromHex("#6B4226"), 1)
	p:mark(8.5, 20, 2.5, 3, ink, 1)
	p:mark(16, 20, 2.5, 3, ink, 1)
end
iconDrawers.burst = function(p, accent, ink, light)
	for index = 0, 3 do p:fill(14, 2, 4, 28, accent, 1, index * 45) end
	p:layer()
	p:fill(9, 9, 14, 14, light, 7)
	p:mark(12, 12, 8, 8, C.Brick, 4)
end
iconDrawers.helmet = function(p, accent, ink, light)
	p:fill(1.5, 14, 11, 4, WOOD, 1)
	p:layer()
	p:fill(8, 7, 20, 14, C.SteelGray, 4)
	p:mark(10.5, 9, 4, 8, light, 1)
	p:layer()
	p:fill(5.5, 19, 25, 5, tint(C.SteelGray, 0.35), 1)
	p:mark(20, 11, 5, 5, C.Gold, 2.5)
end
iconDrawers.bunny = function(p, accent, ink, light)
	p:fill(9, 1.5, 5, 14, light, 2.5, -8)
	p:fill(18, 1.5, 5, 14, light, 2.5, 8)
	p:mark(10.5, 4, 2, 9, C.Pink, 1, -8)
	p:mark(19.5, 4, 2, 9, C.Pink, 1, 8)
	p:layer()
	p:fill(6, 12, 20, 17, light, 8)
	petFace(p, 18, 4.5, true)
end
iconDrawers.dynamite = function(p, accent, ink, light)
	for index, x in ipairs({ 5, 12.5, 20 }) do p:fill(x, index == 2 and 8 or 10, 7, 20, C.Brick, 2) end
	p:layer()
	p:fill(3.5, 17, 25, 5, light, 0)
	p:mark(16, 3, 2, 7, ink, 0, 15)
	p:fill(16, 1, 6, 6, C.Gold, 3)
end
iconDrawers.echo = function(p, accent, ink, light)
	p:ring(2, 2, 28, 28, tint(accent, 0.55), 2.5)
	p:ring(7, 7, 18, 18, tint(accent, 0.2), 2.5)
	p:layer()
	p:fill(11.5, 11.5, 9, 9, accent, 4.5)
end
iconDrawers.snow = function(p, accent, ink, light)
	p:fill(5, 5, 23, 23, C.White, 11.5)
	p:mark(9, 9, 6, 4, tint(accent, 0.6), 2, -25)
	p:mark(14, 21, 9, 3, tint(accent, 0.45), 1.5)
	p:mark(2, 26, 5, 1.6, light, 0)
	p:mark(1, 21, 4, 1.6, light, 0)
end
iconDrawers.eye = function(p, accent, ink, light)
	p:fill(3, 8, 26, 16, light, 8)
	p:mark(10, 9.5, 13, 13, accent, 6.5)
	p:mark(13, 12.5, 7, 7, ink, 3.5)
	p:mark(14, 13, 3, 3, C.White, 1.5)
	p:fill(5, 3, 22, 3.5, ink, 1, -4)
end
iconDrawers.lift = function(p, accent, ink, light)
	p:fill(5, 2.5, 22, 27, C.SteelGray, 2)
	p:mark(8, 6, 7, 21, light, 0)
	p:mark(17, 6, 7, 21, light, 0)
	p:mark(10.8, 9, 1.6, 8, C.Brick, 0)
	p:mark(9.2, 14.5, 5, 5, C.Brick, 0, 45)
	p:mark(19.8, 9, 1.6, 8, C.Brick, 0)
	p:mark(18.2, 14.5, 5, 5, C.Brick, 0, 45)
end
iconDrawers.wind = function(p, accent, ink, light)
	p:fill(3, 7, 19, 4, light, 2)
	p:fill(3, 14, 25, 4, tint(accent, 0.4), 2)
	p:fill(7, 21, 16, 4, light, 2)
	p:ring(17, 2.5, 9, 9, light, 3)
	p:ring(18, 20, 9, 9, light, 3)
end
iconDrawers.ghost = function(p, accent, ink, light)
	p:fill(6, 3, 20, 18, C.White, 9)
	p:fill(6, 12, 20, 14, C.White, 0)
	for index = 0, 2 do p:fill(6 + index * 6.7, 22, 6.6, 7, C.White, 3.3) end
	petFace(p, 11, 4.5, false)
	p:mark(14, 18, 4, 4, ink, 2)
end
iconDrawers.dice = function(p, accent, ink, light)
	p:fill(5, 5, 22, 22, C.Brick, 3, 10)
	for _, spot in ipairs({ { 10, 8 }, { 19.5, 9.7 }, { 14.2, 14.2 }, { 8.4, 18 }, { 17.8, 19.8 } }) do
		p:mark(spot[1], spot[2], 4, 4, light, 2)
	end
end
iconDrawers.sixseven = function(p, accent, ink, light)
	p:fill(2, 3, 13.5, 26, C.Pink, 3, -4)
	p:fill(17, 3, 13, 26, C.Gold, 3, 4)
	p:markRing(4.5, 14, 9, 11, light, 2.6, -4)
	p:mark(4.6, 8, 2.8, 13, light, 1, 6)
	p:mark(19.5, 8, 9, 2.8, ink, 0, 4)
	p:mark(22.3, 9, 2.8, 15, ink, 0, 18)
end
iconDrawers.mole = function(p, accent, ink, light)
	local fur = Color3.fromHex("#5B4A6B")
	p:fill(5, 9, 22, 20, fur, 9)
	p:layer()
	p:fill(6, 4, 20, 8, C.Gold, 4)
	p:fill(3.5, 10, 25, 3.5, C.Gold, 1)
	p:mark(13.5, 5, 5, 5, C.White, 2.5)
	petFace(p, 15, 5, false)
	p:fill(13, 19, 6, 5, Color3.fromHex("#FF8FB0"), 2.5)
	p:mark(14, 25, 1.8, 3, light, 0)
	p:mark(16.2, 25, 1.8, 3, light, 0)
end
iconDrawers.scarf = function(p, accent, ink, light)
	p:fill(4, 7, 24, 9, C.Brick, 4)
	p:fill(18, 13, 8, 16, C.Brick, 1)
	p:mark(8, 7, 3, 9, light, 0)
	p:mark(15, 7, 3, 9, light, 0)
	p:mark(18, 17, 8, 3, light, 0)
	p:mark(18, 23, 8, 3, light, 0)
end

-- Fundo do Buraco, desafio do dia e som.
iconDrawers.daily = function(p, accent, ink, light)
	p:fill(8, 1.5, 3, 7, C.SteelGray, 1)
	p:fill(21, 1.5, 3, 7, C.SteelGray, 1)
	p:layer()
	p:fill(3.5, 5, 25, 24, light, 2)
	p:mark(3.5, 5, 25, 7, C.Brick, 2)
	p:layer()
	p:fill(11, 15.5, 10, 10, C.Gold, 1)
	p:fill(11, 15.5, 10, 10, C.Gold, 1, 45)
end
iconDrawers.pot = function(p, accent, ink, light)
	p:mark(10, 1.5, 2, 6, light, 1, 15)
	p:mark(17, 1, 2, 6, light, 1, -15)
	p:fill(1.5, 14, 29, 5, shade(C.Brick, 0.25), 2)
	p:layer()
	p:fill(5, 11, 22, 17, C.Brick, 4)
	p:mark(5, 11, 22, 4, Color3.fromHex("#5A3322"), 1.5)
	p:mark(10, 11.6, 5, 2.4, C.Gold, 1)
	p:mark(18, 11.6, 4, 2.4, C.Moss, 1)
	p:mark(8, 18, 3, 7, tint(C.Brick, 0.35), 1.5)
end
iconDrawers.stamp = function(p, accent, ink, light)
	p:fill(3, 3, 26, 26, accent, 3)
	p:mark(5.5, 5.5, 21, 21, light, 1)
	p:mark(8, 9, 16, 11, accent, 5.5)
	p:mark(12, 13, 2.4, 3.4, light, 1)
	p:mark(17.6, 13, 2.4, 3.4, light, 1)
	p:mark(8, 22, 16, 2, shade(accent, 0.3), 0)
end
iconDrawers.note = function(p, accent, ink, light)
	p:fill(5, 4, 22, 24, light, 1, -4)
	for index = 0, 3 do p:mark(8.5, 11 + index * 4, index == 3 and 8 or 15, 1.6, C.Blue, 0, -4) end
	p:layer()
	p:fill(12.5, 1, 7, 7, C.Brick, 3.5)
end
iconDrawers.music = function(p, accent, ink, light)
	p:fill(10, 5, 17, 5, accent, 0, -8)
	p:fill(9.5, 7, 3, 17, accent, 0)
	p:fill(24, 5, 3, 17, accent, 0)
	p:layer()
	p:fill(4, 20, 9, 8, accent, 4)
	p:fill(18.5, 18, 9, 8, accent, 4)
	p:mark(6, 21.5, 3, 2, light, 1)
	p:mark(20.5, 19.5, 3, 2, light, 1)
end
iconDrawers.hat = function(p, accent, ink, light)
	p:fill(12, 2, 8, 24, accent, 2)
	p:fill(8.5, 14, 15, 12, accent, 2)
	p:mark(10.5, 9, 11, 3.5, light, 0)
	p:mark(8.5, 17, 15, 3.5, light, 0)
	p:layer()
	p:fill(3, 25, 26, 4.5, shade(accent, 0.2), 1)
end

-- Desenha o ícone `kind` (32×32). Um nome desconhecido devolve a moldura vazia,
-- sem erro, para a tela continuar funcionando.
function Theme.illustration(parent, kind, accent)
	local icon = Instance.new("Frame")
	icon.Name = "Illustration"
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromOffset(32, 32)
	icon.Parent = parent
	local draw = kind and iconDrawers[kind]
	if draw then
		local pen = Pen.new(icon, C.Ink)
		draw(pen, accent or C.Cyan, C.Ink, C.Bone)
		pen:render()
	end
	return icon
end

-- Lista dos ícones disponíveis (útil para checagens e ferramentas de depuração).
function Theme.illustrationKinds()
	local kinds = {}
	for kind in pairs(iconDrawers) do table.insert(kinds, kind) end
	table.sort(kinds)
	return kinds
end

-- Inclinação de adesivo colado à mão: -2° a 2°, estável por ícone.
local function stickerTilt(kind): number
	local text = tostring(kind or "")
	local sum = 0
	for index = 1, #text do sum += string.byte(text, index) * index end
	return (sum % 5) - 2
end

-- Selo/adesivo: placa cor de osso, contorno de tinta, filete de cor (accent)
-- embaixo e o ícone por cima. Mesma assinatura e retorno (badge, icon).
function Theme.badge(parent, kind, accent, size)
	accent = accent or C.Cyan
	local corner = math.clamp(size // 10, 3, 6)
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = C.Bone
	badge.BorderSizePixel = 0
	badge.Rotation = stickerTilt(kind)
	Theme.round(badge, corner)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = C.Edge
	edge.Thickness = size >= 56 and 2 or 1.5
	edge.Parent = badge
	badge.Parent = parent
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = accent
	band.Position = UDim2.new(0, corner, 0.88, 0)
	band.Size = UDim2.new(1, -corner * 2, 0.07, 0)
	band.Parent = badge
	local icon = Theme.illustration(badge, kind, accent)
	icon.ZIndex = 2
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Ícones são 32×32 centrados: o centro do badge é o centro do desenho.
	icon.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = (size * 0.72) / 32
	scale.Parent = icon
	return badge, icon
end

function Theme.keyHint(parent, key)
	local hint = Instance.new("TextLabel")
	hint.Name = "KeyHint"
	hint.AnchorPoint = Vector2.new(1, 0)
	hint.Position = UDim2.new(1, 5, 0, -5)
	hint.Size = UDim2.fromOffset(20, 20)
	hint.BackgroundColor3 = C.Bone
	hint.TextColor3 = C.Ink
	hint.Font = Theme.Font.Mono
	hint.TextSize = 12
	hint.Text = key
	hint.ZIndex = 10
	Theme.round(hint, 2)
	Theme.stroke(hint, C.Edge, 1)
	hint.Parent = parent
	return hint
end

-- ---------- Botão de painel ----------
-- O TextButton é transparente; dentro dele há a Base (sombra sólida, deslocada
-- para baixo) e a Face (chapa na cor do botão, contorno escuro). Ao pressionar,
-- a Face afunda até cobrir a sombra.
-- Estados: normal; foco/hover (chapa um pouco mais clara; com controle, contorno
-- mostarda); pressionado (afundado, sem sombra); indisponível (Theme.setTint(C.Gray)).
-- Texto em Tinta ou Giz, o que ler melhor sobre a cor (primário laranja → Tinta).
-- Use Theme.setText/setTint para alterar.

function Theme.action(parent, text, tint, options)
	options = options or {}
	local depth = math.clamp(options.Depth or 3, 2, 3)
	local radius = plateRadius(options.Radius)
	local color = tint or C.Orange
	local button = Instance.new("TextButton")
	button.Name = options.Name or "Button"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Size = options.Size or UDim2.fromOffset(140, 46)
	button:SetAttribute("BaseColor", color)

	local base = Instance.new("Frame")
	base.Name = "Base"
	base.ZIndex = 1
	base.Position = UDim2.fromOffset(0, depth)
	base.Size = UDim2.new(1, 0, 1, -depth)
	base.BorderSizePixel = 0
	base.BackgroundColor3 = C.Shadow
	Theme.round(base, radius)
	base.Parent = button

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.ZIndex = 2
	face.Size = UDim2.new(1, 0, 1, -depth)
	face.BorderSizePixel = 0
	Theme.round(face, radius)
	local faceEdge = Instance.new("UIStroke")
	faceEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	faceEdge.Thickness = 1
	faceEdge.Color = C.Edge
	faceEdge.Parent = face
	face.Parent = button

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.ZIndex = 2
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 8, 0, 0)
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Font = Theme.Font.Display
	label.Text = text
	label.TextColor3 = Theme.contrastText(color)
	label.TextStrokeTransparency = 1
	label.TextWrapped = true
	label.Parent = face
	Theme.fitText(label, options.TextSize or 18, 8)

	if options.Icon then
		local icon = Theme.illustration(face, options.Icon, options.IconAccent or C.Frost)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 10, 0.5, 0)
		label.Position = UDim2.new(0, 46, 0, 0)
		label.Size = UDim2.new(1, -54, 1, 0)
	end

	local scale = Instance.new("UIScale")
	scale.Parent = button
	local tween: Tween? = nil
	local hovered, focused, pressed = false, false, false
	-- Cor de texto automática; se a tela trocar a cor do rótulo, ela é respeitada.
	local autoText = label.TextColor3
	local function paint()
		local current = button:GetAttribute("BaseColor") or color
		local disabled = current == C.Gray
		face.BackgroundColor3 = disabled and C.Gray
			or (hovered or focused) and not pressed and current:Lerp(C.White, 0.1)
			or current
		faceEdge.Color = focused and not disabled and C.Gold or C.Edge
		faceEdge.Thickness = focused and not disabled and 2 or 1
		if label.TextColor3 == autoText then
			autoText = disabled and C.Dust:Lerp(C.Chalk, 0.4) or Theme.contrastText(current)
			label.TextColor3 = autoText
		end
		label.TextTransparency = disabled and 0.15 or 0
		if tween then tween:Cancel() end
		local facePosition = UDim2.fromOffset(0, pressed and not disabled and depth or 0)
		scale.Scale = 1
		if Theme.reducedMotion(button) then
			face.Position = facePosition
			return
		end
		tween = TweenService:Create(face, Theme.Motion.Interaction, { Position = facePosition })
		tween:Play()
	end
	button:GetAttributeChangedSignal("BaseColor"):Connect(paint)
	button.MouseEnter:Connect(function() hovered = true; paint() end)
	button.MouseLeave:Connect(function() hovered = false; pressed = false; paint() end)
	button.SelectionGained:Connect(function() focused = true; paint() end)
	button.SelectionLost:Connect(function() focused = false; pressed = false; paint() end)
	button.MouseButton1Down:Connect(function() pressed = true; paint() end)
	button.MouseButton1Up:Connect(function() pressed = false; paint() end)
	button.Activated:Connect(function()
		if not options.Silent then Sound.play("click") end
	end)
	paint()
	button.Parent = parent
	return button
end

function Theme.setTint(button: TextButton, color: Color3)
	button:SetAttribute("BaseColor", color)
end

function Theme.setText(button: TextButton, text: string)
	local face = button:FindFirstChild("Face")
	local label = face and face:FindFirstChild("Label")
	if label then label.Text = text end
end

function Theme.getLabel(button: TextButton): TextLabel?
	local face = button:FindFirstChild("Face")
	return face and face:FindFirstChild("Label") :: TextLabel?
end

-- Botão quadrado de navegação: chapa grafite, filete com a cor da seção no
-- topo, ícone grande e legenda curta.
function Theme.navigationAction(parent, text, kind, accent, hotkey)
	local button = Theme.action(parent, "", C.Graphite, { Radius = 12, Depth = 3, Name = text })
	local face = button:FindFirstChild("Face")
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = accent
	band.Position = UDim2.fromOffset(4, 0)
	band.Size = UDim2.new(1, -8, 0, 3)
	band.ZIndex = 2
	band.Parent = face
	local icon = Theme.illustration(face, kind, accent)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0.5, 0, 0.42, 0)
	local iconScale = Instance.new("UIScale")
	iconScale.Name = "IconScale"
	iconScale.Scale = 1.25
	iconScale.Parent = icon
	local label = face:FindFirstChild("Label")
	label.Text = text
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -3)
	label.Size = UDim2.new(1, -6, 0, 16)
	Theme.fitText(label, 14, 7)
	if hotkey then
		Theme.keyHint(button, hotkey)
	end
	return button
end

-- Interruptor liga/desliga em linha inteira (bom para toque e controle):
-- chave de painel retangular, verde-musgo quando ligada.
function Theme.toggle(parent, text, detail, value, onChange, kind)
	local row = Instance.new("TextButton")
	row.Name = text
	row.Text = ""
	row.AutoButtonColor = false
	row.Size = UDim2.new(1, 0, 0, 70)
	Theme.panel(row, C.Moss)
	row.Parent = parent
	local left = 14
	if kind then
		local badge = Theme.badge(row, kind, C.Moss, 44)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 12, 0.5, 0)
		left = 66
	end
	local title = Theme.title(row, text, 18, C.Chalk)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(left, 9)
	title.Size = UDim2.new(1, -(left + 96), 0, 24)
	Theme.fitText(title, 18, 10)
	local hint = Theme.label(row, detail, 12, C.Dust)
	hint.Font = Theme.Font.Body
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Position = UDim2.fromOffset(left, 34)
	hint.Size = UDim2.new(1, -(left + 96), 0, 28)
	Theme.fitText(hint, 12, 8)
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -14, 0.5, 0)
	track.Size = UDim2.fromOffset(70, 32)
	track.BorderSizePixel = 0
	Theme.round(track, 4)
	Theme.stroke(track, C.Edge, 1)
	track.Parent = row
	local state = Theme.readout(track, "", 11, C.Ink)
	state.Size = UDim2.fromScale(1, 1)
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Size = UDim2.fromOffset(26, 26)
	knob.BackgroundColor3 = C.Bone
	knob.ZIndex = 2
	knob.BorderSizePixel = 0
	Theme.round(knob, 3)
	Theme.stroke(knob, C.Edge, 1)
	knob.Parent = track
	-- Ranhuras de pegada na alavanca.
	for index = -1, 1 do
		local grip = Instance.new("Frame")
		grip.BorderSizePixel = 0
		grip.BackgroundColor3 = C.Dust
		grip.AnchorPoint = Vector2.new(0.5, 0.5)
		grip.Position = UDim2.new(0.5, index * 5, 0.5, 0)
		grip.Size = UDim2.new(0, 2, 0.5, 0)
		grip.ZIndex = 3
		grip.Parent = knob
	end
	local function render(animate)
		local target = { Position = value and UDim2.new(1, -29, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }
		track.BackgroundColor3 = value and C.Moss or C.Gray
		state.Text = value and "LIG  " or "  DESL"
		state.TextColor3 = value and C.Ink or C.Chalk
		state.TextXAlignment = value and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		state.Position = UDim2.fromOffset(value and 8 or -6, 0)
		if animate then
			Theme.tween(knob, Theme.Motion.Interaction, target)
		else
			knob.Position = target.Position
		end
	end
	row.Activated:Connect(function()
		value = not value
		onChange(value)
		render(true)
		Sound.play("click", value and 1.15 or 0.9)
	end)
	render(false)
	return row
end

-- ---------- Janela modal padrão (loja e menus) ----------

-- Cabeçalho em faixa sólida na cor da janela: selo do ícone, título em caixa
-- normal, botão fechar e faixa de segurança embaixo.
-- options: Accent, MaxSize, ZIndex, Icon.
function Theme.window(parent: Instance, titleText: string, options)
	options = options or {}
	local accent = options.Accent or C.Orange
	local maxSize = options.MaxSize or Vector2.new(780, 480)

	local overlay = Instance.new("TextButton")
	overlay.Name = "Overlay"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.Selectable = false
	overlay.BackgroundColor3 = C.Shadow
	overlay.BackgroundTransparency = 0.35
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Visible = false
	overlay.ZIndex = options.ZIndex or 5
	overlay.Parent = parent

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Size = UDim2.fromScale(0.94, 0.84)
	holder.BackgroundTransparency = 1
	holder.Active = true
	holder.Parent = overlay
	-- Celular deitado: a janela usa quase a tela toda (cabem mais itens).
	local function fit()
		local short = overlay.AbsoluteSize.Y > 0 and overlay.AbsoluteSize.Y < 420
		holder.Position = UDim2.fromScale(0.5, short and 0.5 or 0.52)
		holder.Size = UDim2.fromScale(short and 0.98 or 0.94, short and 0.96 or 0.84)
	end
	overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	-- Sombra sólida deslocada (peça física sobre a mesa).
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Position = UDim2.fromOffset(6, 6)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.BackgroundColor3 = C.Shadow
	shadow.BackgroundTransparency = 0
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	Theme.round(shadow, 6)
	shadow.Parent = holder

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.Size = UDim2.fromScale(1, 1)
	window.BackgroundColor3 = C.Charcoal
	window.BackgroundTransparency = 0
	window.BorderSizePixel = 0
	window.Active = true
	window.ZIndex = 2
	Theme.round(window, 6)
	Theme.stroke(window, C.Edge, 1)
	window.Parent = holder
	-- Parafusos só nos cantos de baixo (os de cima ficam sob o cabeçalho).
	local screws = Theme.corners(window, C.Surface, 12, 6)
	for _, screw in ipairs(screws:GetChildren()) do
		if screw:IsA("GuiObject") and screw.AnchorPoint.Y == 0 then screw.Visible = false end
	end

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.ZIndex = 3
	header.Position = UDim2.fromOffset(0, 0)
	header.Size = UDim2.new(1, 0, 0, 56)
	-- Cada janela tem a sua cor no cabeçalho: dá para saber qual abriu de relance.
	header.BackgroundColor3 = accent
	header.BorderSizePixel = 0
	Theme.round(header, 6)
	header.Parent = window
	-- Base reta do cabeçalho (o UICorner arredonda só a parte de cima visível).
	local headerBase = Instance.new("Frame")
	headerBase.Name = "HeaderBase"
	headerBase.BorderSizePixel = 0
	headerBase.BackgroundColor3 = accent
	headerBase.Position = UDim2.new(0, 0, 1, -6)
	headerBase.Size = UDim2.new(1, 0, 0, 6)
	headerBase.Parent = header
	local hazard = Theme.hazardStripe(header, {
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 6),
		Color = accent,
	})
	hazard.ZIndex = 2

	local badge = Theme.badge(header, options.Icon or "star", accent, 40)
	badge.ZIndex = 2
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, 0)

	local titleLeft = 62
	-- Tinta escura sobre cores claras, giz sobre cores escuras.
	local bright = accent.R * 0.3 + accent.G * 0.59 + accent.B * 0.11 > 0.5
	local title = Theme.title(header, titleText, 30, bright and C.Ink or C.Chalk)
	title.Font = Theme.Font.Hero
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(titleLeft, 2)
	title.Size = UDim2.new(1, -(titleLeft + 62), 1, -4)
	Theme.fitText(title, 30, 12)

	local close = Theme.action(header, "X", C.Brick, { Size = UDim2.fromOffset(42, 42), Radius = 12, TextSize = 22, Name = "Close" })
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -8, 0.5, 0)
	local closeLabel = Theme.getLabel(close)
	if closeLabel then closeLabel.Font = Theme.Font.Mono end

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.ZIndex = 3
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(14, 74)
	body.Size = UDim2.new(1, -28, 1, -86)
	body.Parent = window

	return {
		Overlay = overlay,
		Holder = holder,
		Window = window,
		Header = header,
		Badge = badge,
		Hazard = hazard,
		Title = title,
		Close = close,
		Body = body,
		Scale = scale,
		Closing = false,
	}
end

-- Abrir: a janela "encaixa" (leve redução de escala) e o fundo escurece.
function Theme.openWindow(parts)
	parts.Closing = false
	parts.Overlay.Visible = true
	Sound.play("open")
	if Theme.reducedMotion(parts.Overlay) then
		parts.Scale.Scale = 1
		parts.Overlay.BackgroundTransparency = 0.35
		return
	end
	parts.Scale.Scale = 1.04
	parts.Overlay.BackgroundTransparency = 1
	TweenService:Create(parts.Scale, Theme.Motion.Enter, { Scale = 1 }):Play()
	TweenService:Create(parts.Overlay, Theme.Motion.Enter, { BackgroundTransparency = 0.35 }):Play()
end

function Theme.closeWindow(parts, onClosed)
	if parts.Closing or not parts.Overlay.Visible then return end
	parts.Closing = true
	local function finish()
		parts.Overlay.Visible = false
		parts.Closing = false
		if onClosed then onClosed() end
	end
	if Theme.reducedMotion(parts.Overlay) then
		finish()
		return
	end
	local tween = TweenService:Create(parts.Scale, Theme.Motion.Exit, { Scale = 0.96 })
	TweenService:Create(parts.Overlay, Theme.Motion.Exit, { BackgroundTransparency = 1 }):Play()
	tween.Completed:Once(finish)
	tween:Play()
end

-- Faixa de mundo: separa listas longas (loja, pets, minérios) por planeta. Devolve
-- a moldura e a etiqueta da direita, para "3/5" ou "você está aqui".
function Theme.worldBanner(parent, name: string, icon: string, color: Color3)
	local banner = Instance.new("Frame")
	banner.Name = "WorldBanner"
	banner.Size = UDim2.new(1, 0, 0, 40)
	banner.BackgroundColor3 = color
	banner.BorderSizePixel = 0
	Theme.round(banner, 6)
	-- Degradê da cor do planeta para o grafite, com três listras inclinadas.
	local fade = Instance.new("UIGradient")
	fade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(74, 78, 92))
	fade.Parent = banner
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color:Lerp(Color3.new(0, 0, 0), 0.55)
	stroke.Thickness = 2
	stroke.Parent = banner
	local badge = Theme.badge(banner, icon, color, 34)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 6, 0.5, 0)
	badge.ZIndex = 3
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Font = Theme.Font.Label
	title.Text = Theme.upper(name)
	title.TextSize = 19
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(50, 0)
	title.Size = UDim2.new(1, -186, 1, 0)
	title.ZIndex = 3
	local ink = Instance.new("UIStroke")
	ink.Color = Color3.fromHex("#16131C")
	ink.Thickness = 2
	ink.Parent = title
	title.Parent = banner
	local note = Instance.new("TextLabel")
	note.Name = "Note"
	note.AnchorPoint = Vector2.new(1, 0.5)
	note.Position = UDim2.new(1, -8, 0.5, 0)
	note.Size = UDim2.fromOffset(120, 24)
	note.BackgroundColor3 = Color3.fromHex("#16131C")
	note.BackgroundTransparency = 0.25
	note.BorderSizePixel = 0
	note.Font = Theme.Font.Label
	note.Text = ""
	note.TextSize = 13
	note.TextColor3 = Color3.new(1, 1, 1)
	note.ZIndex = 3
	Theme.round(note, 12)
	note.Parent = banner
	banner.Parent = parent
	-- Faixa estreita (celular em pé): nome em cima, contagem embaixo.
	local function arrange()
		if banner.AbsoluteSize.X <= 0 then return end
		local zoom = math.max(badge.AbsoluteSize.X, 1) / 34
		local narrow = banner.AbsoluteSize.X / zoom < 270
		title.TextSize = narrow and 16 or 19
		title.Position = UDim2.fromOffset(narrow and 46 or 50, narrow and 2 or 0)
		title.Size = narrow and UDim2.new(1, -50, 0, 20) or UDim2.new(1, -186, 1, 0)
		note.AnchorPoint = narrow and Vector2.zero or Vector2.new(1, 0.5)
		note.Position = narrow and UDim2.fromOffset(46, 23) or UDim2.new(1, -8, 0.5, 0)
		note.Size = narrow and UDim2.fromOffset(92, 15) or UDim2.fromOffset(120, 24)
		note.TextSize = narrow and 11 or 13
	end
	banner:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
	return banner, note
end

return Theme
