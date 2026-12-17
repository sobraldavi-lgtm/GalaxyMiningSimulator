-- Design System 7.0 do Galaxy Mining Simulator — "Holograma Orbital".
-- Interface de nave: vidro escuro translúcido, bordas finas em neon, cantoneiras
-- de mira, tipografia futurista e brilho só onde há ação, progresso ou recompensa.
-- Paleta: azul profundo e roxo no fundo; ciano para interface; ouro, rosa e
-- verde para recompensas e estados. Só apresentação: nenhuma regra de jogo aqui.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Sound = require(script.Parent:WaitForChild("Sound"))

local Theme = {}

Theme.Color = table.freeze({
	-- Base escura (espaço profundo)
	Ink = Color3.fromHex("#03050F"),
	Deep = Color3.fromHex("#03050F"),
	Void = Color3.fromHex("#060A1C"),
	Night = Color3.fromHex("#0A1030"),
	Navy = Color3.fromHex("#0F1842"),
	Plum = Color3.fromHex("#18205A"),
	Surface = Color3.fromHex("#1E2C78"),
	Royal = Color3.fromHex("#2A3DA6"),
	Track = Color3.fromHex("#070C24"),
	-- Bordas de holograma
	Edge = Color3.fromHex("#5B7CFF"),
	-- Acentos
	Blue = Color3.fromHex("#3D8BFF"),
	Cyan = Color3.fromHex("#38E6FF"),
	Violet = Color3.fromHex("#9D6BFF"),
	Pink = Color3.fromHex("#FF5FC8"),
	Mint = Color3.fromHex("#3CF0B0"),
	Green = Color3.fromHex("#3EDC8C"),
	Gold = Color3.fromHex("#FFC94A"),
	Amber = Color3.fromHex("#FFB547"),
	Orange = Color3.fromHex("#FF8A2A"),
	Red = Color3.fromHex("#FF4766"),
	Gray = Color3.fromHex("#4E5882"),
	-- Texto
	Frost = Color3.fromHex("#EAF4FF"),
	Text = Color3.fromHex("#EAF4FF"),
	Muted = Color3.fromHex("#A3B2E6"),
	White = Color3.new(1, 1, 1),
})
local C = Theme.Color

-- Fontes: Michroma (futurista, larga) só em títulos grandes (Hero); textos de
-- destaque em GothamBlack, que continua legível pequeno no celular. Se a Michroma
-- não existir nesta versão do Roblox, cai para GothamBlack sem quebrar nada.
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end

Theme.Font = table.freeze({
	Hero = pickFont("Michroma", Enum.Font.GothamBlack),
	Display = Enum.Font.GothamBlack,
	Label = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
})

Theme.Motion = table.freeze({
	Interaction = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Enter = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	Exit = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	Pop = TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Count = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Float = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
})

-- ---------- Utilidades ----------

function Theme.reducedMotion(object: Instance): boolean
	local playerGui = object:FindFirstAncestorWhichIsA("PlayerGui")
	return playerGui ~= nil and playerGui:GetAttribute("GalaxyReduceMotion") == true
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
	local grouped = string.format("%d", whole)
	local count = 1
	while count > 0 do
		grouped, count = string.gsub(grouped, "^(%d+)(%d%d%d)", "%1.%2")
	end
	if tenth > 0 then
		grouped ..= "," .. tenth
	end
	return (negative and "-" or "") .. grouped
end

-- Versão curta: 1,25 mi a partir de um milhão.
function Theme.compact(value): string
	local number = tonumber(value) or 0
	if math.abs(number) < 1000000 then
		return Theme.format(number)
	end
	local text = string.format("%.2f", number / 1000000)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	text = string.gsub(text, "%.", ",")
	return text .. " mi"
end

function Theme.round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
	return corner
end

function Theme.stroke(object: GuiObject, color: Color3, thickness: number, transparency: number?)
	-- Estilo holograma: o antigo contorno preto grosso de desenho vira uma borda
	-- fina e luminosa. Vale para todas as telas, que usam esta função.
	if color == C.Ink and thickness >= 2 then
		color = C.Edge
		transparency = math.max(transparency or 0, 0.55)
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

function Theme.gradient(object: GuiObject, top: Color3, bottom: Color3, rotation: number?)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation or 90
	gradient.Color = ColorSequence.new(top, bottom)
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

function Theme.pop(object: GuiObject, strength: number?)
	if Theme.reducedMotion(object) then return end
	local scale = scaleOf(object)
	scale.Scale = 1 + (strength or 0.12)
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
	label.TextStrokeTransparency = (color == C.Navy or color == C.Ink) and 1 or 0.55
	label.Parent = parent
	return label
end

-- Título em fonte futurista, com contorno escuro leve para ler sobre o cenário.
function Theme.title(parent, text, size, color)
	local label = Theme.label(parent, text, size, color)
	label.Font = Theme.Font.Display
	label.TextStrokeTransparency = 0.35
	return label
end

-- Cantoneiras de mira nos cantos (marca visual do HUD de nave).
function Theme.corners(object: GuiObject, accent: Color3?, length: number?, inset: number?)
	local color = accent or C.Cyan
	local size = length or 12
	local gap = inset or 3
	local holder = Instance.new("Frame")
	holder.Name = "Corners"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = object.ZIndex + 1
	holder.Parent = object
	for _, corner in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		for _, horizontal in ipairs({ true, false }) do
			local line = Instance.new("Frame")
			line.BorderSizePixel = 0
			line.BackgroundColor3 = color
			line.BackgroundTransparency = 0.15
			line.ZIndex = holder.ZIndex
			line.AnchorPoint = Vector2.new(corner[1], corner[2])
			line.Position = UDim2.new(corner[1], corner[1] == 0 and gap or -gap, corner[2], corner[2] == 0 and gap or -gap)
			line.Size = horizontal and UDim2.fromOffset(size, 2) or UDim2.fromOffset(2, size)
			line.Parent = holder
		end
	end
	return holder
end

-- ---------- Superfícies ----------

-- Vidro escuro translúcido, borda neon fina na cor da área, linha de luz no
-- topo e cantoneiras de mira.
function Theme.panel(object: GuiObject, accent: Color3?, radius: number?)
	local tint = accent or C.Cyan
	local corner = math.clamp(math.floor((radius or 14) * 0.55), 4, 12)
	object.BackgroundColor3 = Color3.new(1, 1, 1)
	object.BackgroundTransparency = 0.08
	object.BorderSizePixel = 0
	Theme.round(object, corner)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = tint
	edge.Thickness = 1.5
	edge.Transparency = 0.35
	edge.Parent = object
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.Navy:Lerp(tint, 0.14)),
		ColorSequenceKeypoint.new(0.55, C.Night),
		ColorSequenceKeypoint.new(1, C.Void),
	})
	gradient.Parent = object
	-- Linha de luz no topo, mais forte no centro.
	local glow = Instance.new("Frame")
	glow.Name = "NeonEdge"
	glow.AnchorPoint = Vector2.new(0.5, 0)
	glow.Position = UDim2.new(0.5, 0, 0, 1)
	glow.Size = UDim2.new(1, -corner * 2, 0, 2)
	glow.BackgroundColor3 = tint:Lerp(C.White, 0.3)
	glow.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = glow
	glow.Parent = object
	Theme.corners(object, tint, 10, 3)
end

-- Cartão rebaixado (fundo mais escuro e translúcido).
function Theme.well(object: GuiObject, radius: number?)
	object.BackgroundColor3 = C.Track
	object.BackgroundTransparency = 0.3
	object.BorderSizePixel = 0
	Theme.round(object, math.clamp(math.floor((radius or 14) * 0.55), 4, 12))
	Theme.stroke(object, C.Edge, 1, 0.7)
end

function Theme.meter(track: Frame, fill: Frame)
	track.BackgroundColor3 = C.Track
	track.BackgroundTransparency = 0.1
	track.BorderSizePixel = 0
	fill.BorderSizePixel = 0
	track.ClipsDescendants = true
	Theme.round(track, 4)
	Theme.round(fill, 4)
	Theme.stroke(track, C.Edge, 1, 0.5)
	-- Preenchimento neon: claro no topo, cor cheia embaixo.
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex("#E4ECFF")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#8C9BD8")),
	})
	gradient.Rotation = 90
	gradient.Parent = fill
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.Position = UDim2.new(0, 2, 0, 2)
	shine.Size = UDim2.new(1, -4, 0, 2)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.45
	shine.BorderSizePixel = 0
	shine.Parent = fill
	-- Divisões finas a cada 10%: leitura de "barra de energia".
	local ticks = Instance.new("Frame")
	ticks.Name = "Ticks"
	ticks.BackgroundTransparency = 1
	ticks.Size = UDim2.fromScale(1, 1)
	ticks.ZIndex = fill.ZIndex + 1
	ticks.Parent = track
	for index = 1, 9 do
		local tick = Instance.new("Frame")
		tick.BorderSizePixel = 0
		tick.BackgroundColor3 = C.Ink
		tick.BackgroundTransparency = 0.6
		tick.Position = UDim2.new(index / 10, 0, 0, 0)
		tick.Size = UDim2.new(0, 1, 1, 0)
		tick.ZIndex = ticks.ZIndex
		tick.Parent = ticks
	end
end

-- Compatibilidade com a folha clara antiga.
function Theme.sheet(object: Frame)
	Theme.panel(object, C.Violet, 18)
end

-- ---------- Efeitos animados compartilhados (um único loop) ----------

local effects = { rays = {}, shimmers = {}, stars = {} }
local clock0 = os.clock()
local frame = 0

RunService.RenderStepped:Connect(function()
	local t = os.clock() - clock0
	frame += 1
	for index = #effects.rays, 1, -1 do
		local entry = effects.rays[index]
		if not entry.holder.Parent then
			table.remove(effects.rays, index)
		elseif not Theme.reducedMotion(entry.holder) then
			local angle = t * entry.speed
			for rayIndex, ray in ipairs(entry.list) do
				ray.Rotation = entry.base[rayIndex] + angle
			end
		end
	end
	for index = #effects.shimmers, 1, -1 do
		local entry = effects.shimmers[index]
		if not entry.gradient.Parent or not entry.gradient.Parent.Parent then
			table.remove(effects.shimmers, index)
		elseif Theme.reducedMotion(entry.gradient.Parent) then
			entry.gradient.Offset = Vector2.new(-2, 0)
		else
			entry.gradient.Offset = Vector2.new(((t * 0.6 + entry.phase) % 2.8) - 1.4, 0)
		end
	end
	if frame % 3 == 0 then
		for index = #effects.stars, 1, -1 do
			local entry = effects.stars[index]
			if not entry.holder.Parent then
				table.remove(effects.stars, index)
			elseif not Theme.reducedMotion(entry.holder) then
				for _, dot in ipairs(entry.dots) do
					local wave = 0.5 + 0.5 * math.sin(t * dot.speed + dot.phase)
					dot.frame.BackgroundTransparency = 0.15 + 0.75 * wave
				end
			end
		end
	end
end)

-- Raios giratórios atrás de prêmios e destaques.
function Theme.rays(parent: GuiObject, options)
	options = options or {}
	local count = options.Count or 8
	local length = options.Length or 200
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = options.Position or UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(length, length)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local entry = { holder = holder, list = {}, base = {}, speed = options.Speed or 25 }
	for index = 0, count - 1 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, options.Width or 22, 1, 0)
		ray.BackgroundColor3 = index % 2 == 0 and (options.Color or C.Gold) or (options.Alt or C.White)
		ray.BackgroundTransparency = options.Transparency or 0.6
		ray.BorderSizePixel = 0
		ray.Rotation = index * (180 / count)
		Theme.round(ray, 99)
		ray.Parent = holder
		table.insert(entry.list, ray)
		table.insert(entry.base, ray.Rotation)
	end
	table.insert(effects.rays, entry)
	return holder
end

-- Faixa de brilho que atravessa o elemento continuamente.
function Theme.shimmer(target: GuiObject, radius: number?)
	local overlay = Instance.new("Frame")
	overlay.Name = "Shimmer"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(1, 1, 1)
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 4
	Theme.round(overlay, radius or 12)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 20
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Offset = Vector2.new(-2, 0)
	gradient.Parent = overlay
	overlay.Parent = target
	table.insert(effects.shimmers, { gradient = gradient, phase = math.random() * 2.8 })
	return overlay
end

-- Nuvens de nebulosa: elipses translúcidas sobrepostas formam um brilho suave.
function Theme.nebula(parent: GuiObject, accent: Color3?)
	local holder = Instance.new("Frame")
	holder.Name = "Nebula"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Parent = parent
	local colors = { accent or C.Violet, C.Pink, C.Cyan }
	for index, spot in ipairs({ { 0.18, 0.25, 0.75 }, { 0.82, 0.7, 0.85 }, { 0.55, 0.05, 0.55 } }) do
		for layer = 1, 3 do
			local blob = Instance.new("Frame")
			blob.AnchorPoint = Vector2.new(0.5, 0.5)
			blob.Position = UDim2.fromScale(spot[1], spot[2])
			local size = spot[3] * (1 - (layer - 1) * 0.28)
			blob.Size = UDim2.fromScale(size, size * 0.8)
			blob.BackgroundColor3 = colors[index]
			blob.BackgroundTransparency = 0.965
			blob.BorderSizePixel = 0
			Theme.round(blob, 999)
			blob.Parent = holder
		end
	end
	return holder
end

-- Céu estrelado cintilante ao fundo de janelas.
function Theme.starfield(parent: GuiObject, count: number?)
	local holder = Instance.new("Frame")
	holder.Name = "Stars"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Parent = parent
	local entry = { holder = holder, dots = {} }
	for _ = 1, count or 36 do
		local size = math.random(2, 4)
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(math.random(), math.random())
		dot.Size = UDim2.fromOffset(size, size)
		dot.BackgroundColor3 = ({ C.White, C.Cyan, C.Pink, C.Gold })[math.random(1, 4)]
		dot.BackgroundTransparency = 0.4
		dot.BorderSizePixel = 0
		Theme.round(dot, 99)
		dot.Parent = holder
		table.insert(entry.dots, { frame = dot, speed = 1 + math.random() * 2.5, phase = math.random() * 6.28 })
	end
	table.insert(effects.stars, entry)
	return holder
end

-- Confete caindo do topo da tela (celebrações).
function Theme.confetti(screen: GuiObject | ScreenGui, amount: number?)
	if Theme.reducedMotion(screen) then return end
	local palette = { C.Gold, C.Pink, C.Cyan, C.Mint, C.Violet, C.Orange }
	for _ = 1, amount or 40 do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random()
		piece.Position = UDim2.new(x, 0, 0, -20 - math.random(0, 120))
		piece.Size = UDim2.fromOffset(math.random(8, 14), math.random(5, 9))
		piece.BackgroundColor3 = palette[math.random(1, #palette)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 50
		Theme.round(piece, 2)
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
-- Todo ícone é desenhado numa caixa de 32×32, com o desenho centrado em (16, 16)
-- e dentro de 1..31 px, para ficar alinhado em qualquer tamanho (24 a 110 px).
-- A rotação de um Frame gira em torno do próprio centro.

local function iconPart(parent, x, y, width, height, color, radius, angle)
	local piece = Instance.new("Frame")
	piece.Position = UDim2.fromOffset(x, y)
	piece.Size = UDim2.fromOffset(width, height)
	piece.BackgroundColor3 = color
	piece.BorderSizePixel = 0
	piece.Rotation = angle or 0
	Theme.round(piece, radius)
	piece.Parent = parent
	return piece
end

-- Volume com degradê: a cor de fundo fica branca e o UIGradient pinta por cima.
local function iconShade(piece, top, bottom, rotation)
	piece.BackgroundColor3 = Color3.new(1, 1, 1)
	Theme.gradient(piece, top, bottom, rotation)
	return piece
end

-- Anel vazado. O UIStroke cresce para fora da moldura, então ela encolhe pela
-- espessura e o anel ocupa exatamente (x, y, width, height).
local function iconRing(parent, x, y, width, height, color, thickness, angle)
	local ring = iconPart(parent, x + thickness, y + thickness, width - thickness * 2, height - thickness * 2, color, 999, angle)
	ring.BackgroundTransparency = 1
	Theme.stroke(ring, color, thickness)
	return ring
end

-- Rostinho padrão dos pets: dois olhos com brilho e boca; simétrico em x = 16.
local function iconFace(icon, eyeY, ink, light, spread, mouth)
	spread = spread or 4.5
	for side = -1, 1, 2 do
		local x = 16 + side * spread - 2.5
		iconPart(icon, x, eyeY, 5, 7, ink, 3)
		iconPart(icon, x + 1, eyeY + 1, 2, 2, light, 1)
	end
	if mouth ~= false then
		iconPart(icon, 13, eyeY + 9, 6, 2, ink, 1)
	end
end

-- Hexágono regular: três retângulos girados 0°, 60° e 120° (raio = distância ao vértice).
local function iconHexagon(icon, cx, cy, radius, color, angle)
	local width, height = radius, radius * math.sqrt(3)
	for step = 0, 2 do
		iconPart(icon, cx - width / 2, cy - height / 2, width, height, color, 1, (angle or 0) + step * 60)
	end
end

-- Corpo-base dos pets antigos (acessório desenhado antes, rosto por cima).
local function iconPetBody(icon, accent, ink, light, radius, top)
	top = top or 9
	iconPart(icon, 5, top, 22, 20, accent, radius)
	iconFace(icon, top + 5, ink, light)
end

local iconDrawers = {}

-- Interface e navegação
iconDrawers.shop = function(icon, accent, ink, light)
	iconPart(icon, 6, 12, 20, 14, light, 4)
	iconPart(icon, 3, 6, 26, 9, accent, 3)
	for x = 7, 23, 8 do iconPart(icon, x - 1, 6, 4, 9, light, 2) end
	iconPart(icon, 13, 17, 6, 9, ink, 2)
end
iconDrawers.pack = function(icon, accent, ink, light)
	iconPart(icon, 11, 3, 10, 9, accent, 4)
	iconPart(icon, 5, 8, 22, 19, light, 6)
	iconPart(icon, 8, 16, 16, 7, accent, 3)
	iconPart(icon, 14, 14, 4, 4, ink, 1)
end
iconDrawers.mission = function(icon, accent, ink, light)
	iconPart(icon, 7, 4, 18, 24, light, 4, 8)
	iconPart(icon, 11, 3, 10, 5, accent, 2, 8)
	for y = 11, 21, 5 do iconPart(icon, 11, y, 10, 2, ink, 1, 8) end
end
iconDrawers.settings = function(icon, accent, ink, light)
	for y = 7, 23, 8 do
		iconPart(icon, 4, y, 24, 3, light, 2)
		iconPart(icon, y == 15 and 19 or 9, y - 2, 6, 7, accent, 3)
	end
end
iconDrawers.drill = function(icon, accent, ink, light)
	iconPart(icon, 7, 16, 7, 10, accent, 2, 12)
	iconPart(icon, 2, 7, 16, 12, light, 4)
	iconPart(icon, 4, 9, 3, 8, accent, 1)
	iconPart(icon, 17, 8, 6, 10, accent, 2)
	iconPart(icon, 22, 10, 5, 6, accent, 2)
	iconPart(icon, 26, 11.5, 4, 3, light, 1)
	iconPart(icon, 19, 8, 2, 10, ink, 1)
end
iconDrawers.coin = function(icon, accent, ink, light)
	iconPart(icon, 4, 4, 24, 24, accent:Lerp(ink, 0.3), 12)
	iconPart(icon, 6, 5, 20, 20, accent, 10)
	iconPart(icon, 10, 9, 12, 12, accent:Lerp(light, 0.45), 6)
	iconPart(icon, 14, 11, 4, 8, accent:Lerp(ink, 0.3), 2)
end
iconDrawers.bolt = function(icon, accent, ink, light)
	-- Raio em zigue-zague: segmento alto à direita, degrau, segmento baixo à esquerda.
	iconPart(icon, 13, 0.5, 8, 17, accent, 2, 35)
	iconPart(icon, 10, 13, 13, 5, accent, 2)
	iconPart(icon, 13, 14.5, 6, 16, accent, 2, 35)
	iconPart(icon, 17, 3, 2, 8, light, 1, 35)
end
iconDrawers.gem = function(icon, accent, ink, light)
	iconPart(icon, 7, 7, 18, 18, accent:Lerp(ink, 0.25), 3, 45)
	iconPart(icon, 9, 8, 14, 14, accent, 3, 45)
	iconPart(icon, 12, 10, 5, 5, light, 2, 45)
end
iconDrawers.star = function(icon, accent, ink, light)
	iconPart(icon, 7, 7, 18, 18, accent, 2)
	iconPart(icon, 7, 7, 18, 18, accent, 2, 45)
	iconPart(icon, 11, 11, 10, 10, accent:Lerp(light, 0.45), 5)
	iconPart(icon, 13, 13, 4, 4, light, 2)
end
iconDrawers.lock = function(icon, accent, ink, light)
	iconRing(icon, 9, 3, 14, 18, light, 3)
	iconPart(icon, 7, 13, 18, 15, light, 4)
	iconPart(icon, 14, 17, 4, 7, ink, 2)
end
iconDrawers.robot = function(icon, accent, ink, light)
	iconPart(icon, 15, 3, 2, 6, light, 1)
	iconPart(icon, 13, 2, 6, 4, accent, 2)
	iconPart(icon, 5, 8, 22, 18, light, 7)
	iconPart(icon, 8, 12, 16, 8, ink, 4)
	iconPart(icon, 11, 14, 3, 4, accent, 2)
	iconPart(icon, 18, 14, 3, 4, accent, 2)
	iconPart(icon, 2, 14, 3, 6, accent, 1)
	iconPart(icon, 27, 14, 3, 6, accent, 1)
end
iconDrawers.pin = function(icon, accent, ink, light)
	iconPart(icon, 11.5, 16, 9, 9, accent, 1, 45)
	iconPart(icon, 8, 4, 16, 16, accent, 8)
	iconPart(icon, 13, 9, 6, 6, ink, 3)
	iconPart(icon, 11, 27, 10, 2, accent:Lerp(ink, 0.4), 1)
end
iconDrawers.target = function(icon, accent, ink, light)
	iconPart(icon, 4, 4, 24, 24, accent, 12)
	iconPart(icon, 8, 8, 16, 16, light, 8)
	iconPart(icon, 12, 12, 8, 8, accent, 4)
end
iconDrawers.sound = function(icon, accent, ink, light)
	iconPart(icon, 4, 12, 8, 9, light, 2)
	iconPart(icon, 8, 8, 8, 17, light, 3)
	iconPart(icon, 19, 10, 3, 13, accent, 2)
	iconPart(icon, 24, 7, 3, 19, accent, 2)
end
iconDrawers.motion = function(icon, accent, ink, light)
	iconPart(icon, 3, 10, 14, 3, light, 2)
	iconPart(icon, 6, 16, 18, 3, accent, 2)
	iconPart(icon, 3, 22, 11, 3, light, 2)
	iconPart(icon, 19, 7, 10, 10, accent, 5)
end
iconDrawers.sparkle = function(icon, accent, ink, light)
	iconPart(icon, 14, 3, 4, 26, accent, 2)
	iconPart(icon, 3, 14, 26, 4, accent, 2)
	iconPart(icon, 12, 12, 8, 8, light, 2, 45)
end
iconDrawers.rebirth = function(icon, accent, ink, light)
	-- Seta circular: anel com ponta de seta no alto, à direita.
	iconRing(icon, 4, 4, 24, 24, light, 3.5)
	iconPart(icon, 19, 9, 10, 4, light, 2)
	iconPart(icon, 25, 3, 4, 10, light, 2)
	iconPart(icon, 12, 12, 8, 8, accent, 4)
end
iconDrawers.gift = function(icon, accent, ink, light)
	iconPart(icon, 4, 13, 24, 16, accent, 3)
	iconPart(icon, 2, 9, 28, 6, accent:Lerp(light, 0.25), 2)
	iconPart(icon, 14, 9, 4, 20, light, 1)
	iconPart(icon, 8, 3, 8, 7, light, 4, -25)
	iconPart(icon, 16, 3, 8, 7, light, 4, 25)
end
iconDrawers.egg = function(icon, accent, ink, light)
	iconPart(icon, 8, 3, 16, 26, accent, 9)
	iconPart(icon, 10, 5, 6, 8, accent:Lerp(light, 0.5), 4)
	iconPart(icon, 15, 16, 5, 5, accent:Lerp(ink, 0.3), 3)
	iconPart(icon, 11, 21, 4, 4, accent:Lerp(ink, 0.3), 2)
	iconPart(icon, 19, 10, 3, 3, light, 2)
end
iconDrawers.rocket = function(icon, accent, ink, light)
	iconPart(icon, 12, 2, 8, 22, light, 4)
	iconPart(icon, 13, 8, 6, 6, accent, 3)
	iconPart(icon, 7, 16, 5, 9, accent, 2, -15)
	iconPart(icon, 20, 16, 5, 9, accent, 2, 15)
	iconPart(icon, 13, 23, 6, 7, C.Orange, 3)
	iconPart(icon, 14.5, 24, 3, 4, C.Gold, 1)
end
iconDrawers.trophy = function(icon, accent, ink, light)
	iconPart(icon, 4, 6, 6, 8, accent:Lerp(ink, 0.2), 3)
	iconPart(icon, 22, 6, 6, 8, accent:Lerp(ink, 0.2), 3)
	iconPart(icon, 8, 4, 16, 13, accent, 6)
	iconPart(icon, 14, 16, 4, 7, accent, 1)
	iconPart(icon, 9, 22, 14, 6, accent:Lerp(ink, 0.25), 2)
	iconPart(icon, 12, 7, 3, 6, light, 1)
end

-- Ferramentas por família
iconDrawers.pickaxe = function(icon, accent, ink, light)
	iconPart(icon, 14, 7, 4, 24, C.Gray:Lerp(light, 0.4), 2, 35)
	iconPart(icon, 4, 5, 24, 6, accent, 3, -12)
	iconPart(icon, 3, 7, 5, 7, accent:Lerp(light, 0.4), 2, -40)
	iconPart(icon, 24, 3, 5, 7, accent:Lerp(light, 0.4), 2, 15)
end
iconDrawers.hammer = function(icon, accent, ink, light)
	iconPart(icon, 15, 12, 4, 19, C.Gray:Lerp(light, 0.4), 2, 30)
	iconPart(icon, 7, 4, 18, 11, accent, 3, 30)
	iconPart(icon, 10, 6, 12, 3, accent:Lerp(light, 0.5), 1, 30)
end
iconDrawers.blade = function(icon, accent, ink, light)
	iconPart(icon, 10, 19, 4, 11, C.Gray:Lerp(light, 0.4), 2, 40)
	iconPart(icon, 6, 19, 12, 4, accent:Lerp(ink, 0.2), 2, 40)
	iconPart(icon, 15, 2, 6, 21, accent, 3, 40)
	iconPart(icon, 17, 4, 2, 14, light, 1, 40)
end
iconDrawers.laser = function(icon, accent, ink, light)
	iconPart(icon, 3, 8, 20, 10, light, 4)
	iconPart(icon, 6, 15, 6, 11, light, 2, -10)
	iconPart(icon, 21, 10, 7, 6, accent, 3)
	iconPart(icon, 7, 10, 12, 3, accent, 1)
	iconPart(icon, 26, 11, 4, 4, accent:Lerp(light, 0.6), 2)
end

-- Minérios de Terra Nova
iconDrawers.nugget = function(icon, accent, ink, light)
	iconPart(icon, 4, 13, 15, 14, accent:Lerp(ink, 0.2), 6)
	iconPart(icon, 13, 6, 15, 15, accent, 7)
	iconPart(icon, 9, 17, 10, 9, accent, 4)
	iconPart(icon, 17, 9, 5, 4, light, 2)
end
iconDrawers.shard = function(icon, accent, ink, light)
	iconPart(icon, 7, 8, 7, 20, accent:Lerp(ink, 0.3), 2, -18)
	iconPart(icon, 13, 3, 8, 26, accent, 2, 8)
	iconPart(icon, 20, 10, 6, 17, accent:Lerp(ink, 0.15), 2, 28)
	iconPart(icon, 15, 6, 2, 12, accent:Lerp(light, 0.6), 1, 8)
end
iconDrawers.diamond = function(icon, accent, ink, light)
	iconPart(icon, 9, 10, 14, 14, accent, 2, 45)
	iconPart(icon, 5, 8, 22, 7, accent:Lerp(light, 0.35), 2)
	iconPart(icon, 7, 8, 18, 5, accent:Lerp(light, 0.55), 2)
	iconPart(icon, 12, 9, 4, 3, light, 1)
	iconPart(icon, 15, 16, 2, 7, accent:Lerp(light, 0.5), 1)
end

-- Minérios de Vulkar: basalto escuro com veios de lava.
iconDrawers.ember = function(icon, accent, ink, light)
	local basalt = C.Gray:Lerp(C.Void, 0.45)
	iconPart(icon, 3, 11, 20, 17, basalt, 6, -8)
	iconPart(icon, 12, 5, 17, 18, basalt:Lerp(light, 0.12), 6, 10)
	iconPart(icon, 7, 14, 9, 3, C.Orange, 1, 35)
	iconPart(icon, 13, 15, 9, 3, C.Orange, 1, -35)
	iconPart(icon, 19, 10, 8, 3, C.Orange, 1, 40)
	iconPart(icon, 14, 15, 4, 4, C.Gold, 2)
	iconPart(icon, 9, 21, 4, 3, accent, 1)
	iconPart(icon, 16, 8, 5, 2, light, 1, 10)
end
iconDrawers.magma = function(icon, accent, ink, light)
	iconPart(icon, 3, 23, 26, 7, accent:Lerp(ink, 0.35), 3)
	iconPart(icon, 6, 24, 20, 4, accent, 2)
	iconPart(icon, 8, 11, 16, 16, accent, 8)
	iconPart(icon, 11, 6, 10, 10, accent, 2, 45)
	iconPart(icon, 11, 15, 10, 10, C.Orange, 5)
	iconPart(icon, 14, 19, 5, 5, C.Gold, 3)
	iconPart(icon, 11, 13, 3, 5, light, 2, 20)
end
iconDrawers.flame = function(icon, accent, ink, light)
	iconPart(icon, 6, 12, 20, 18, C.Orange, 9)
	iconPart(icon, 9, 5, 14, 14, C.Orange, 2, 45)
	iconPart(icon, 5, 9, 5, 9, C.Orange, 2, -25)
	iconPart(icon, 22, 11, 5, 8, C.Orange, 2, 25)
	iconPart(icon, 10, 17, 12, 12, accent, 6)
	iconPart(icon, 12, 12, 8, 8, accent, 2, 45)
	iconPart(icon, 13, 21, 6, 7, light, 3)
end

-- Minérios de Cryon: gelo e aurora.
iconDrawers.frost = function(icon, accent, ink, light)
	local edge = accent:Lerp(light, 0.35)
	for step = 0, 2 do
		iconPart(icon, 14.5, 3, 3, 26, edge, 1, step * 60)
	end
	for step = 0, 5 do
		local angle = step * 60
		local rad = math.rad(angle)
		local px, py = 16 + math.sin(rad) * 9, 16 - math.cos(rad) * 9
		iconPart(icon, px - 1, py - 3.5, 2, 7, accent, 1, angle + 50)
		iconPart(icon, px - 1, py - 3.5, 2, 7, accent, 1, angle - 50)
	end
	iconHexagon(icon, 16, 16, 5, accent, 30)
	iconPart(icon, 14, 14, 4, 4, light, 2)
end
iconDrawers.icicle = function(icon, accent, ink, light)
	local deep = accent:Lerp(ink, 0.25)
	iconPart(icon, 5, 9, 6, 10, deep, 2)
	iconPart(icon, 6.5, 18, 3, 6, deep, 1)
	iconPart(icon, 21, 9, 6, 12, deep, 2)
	iconPart(icon, 22.5, 20, 3, 6, deep, 1)
	iconPart(icon, 12, 9, 8, 12, accent, 3)
	iconPart(icon, 13.5, 20, 5, 6, accent, 2)
	iconPart(icon, 15, 25, 2, 5, accent, 1)
	iconPart(icon, 14, 11, 2, 9, light, 1)
	iconPart(icon, 3, 4, 26, 7, accent:Lerp(light, 0.65), 3)
	iconPart(icon, 6, 5, 9, 2, light, 1)
end
iconDrawers.aurora = function(icon, accent, ink, light)
	local deep = accent:Lerp(ink, 0.3)
	iconPart(icon, 4, 12, 7, 15, deep, 2, -22)
	iconPart(icon, 21, 12, 7, 15, deep, 2, 22)
	iconPart(icon, 11, 8, 10, 18, accent, 2)
	iconPart(icon, 12.5, 3.5, 7, 7, accent, 1, 45)
	iconPart(icon, 12.5, 22.5, 7, 7, accent, 1, 45)
	iconPart(icon, 11, 11, 10, 3, C.Cyan, 1)
	iconPart(icon, 11, 16, 10, 3, C.Green, 1)
	iconPart(icon, 11, 21, 10, 2, C.Cyan:Lerp(light, 0.4), 1)
	iconPart(icon, 13, 7, 2, 4, light, 1)
end

-- Minérios de Nebulon: prismas, vazio e estrelas.
iconDrawers.prism = function(icon, accent, ink, light)
	iconHexagon(icon, 16, 16, 13, accent:Lerp(ink, 0.35), 0)
	iconHexagon(icon, 16, 16, 10.5, accent, 0)
	iconHexagon(icon, 16, 16, 5.5, accent:Lerp(light, 0.45), 0)
	iconPart(icon, 9, 9, 6, 2, light, 1, -30)
	iconPart(icon, 22, 20, 4, 4, C.Cyan, 2)
	iconPart(icon, 7, 20, 3, 3, C.Gold, 2)
end
iconDrawers.void = function(icon, accent, ink, light)
	local orb = iconPart(icon, 7, 7, 18, 18, Color3.new(1, 1, 1), 9)
	iconShade(orb, C.Night:Lerp(accent, 0.25), C.Ink, 60)
	Theme.stroke(orb, accent, 1.5, 0.15)
	iconPart(icon, 12, 12, 8, 8, accent:Lerp(ink, 0.5), 4)
	iconPart(icon, 14, 14, 4, 4, accent, 2)
	iconRing(icon, 1, 12, 30, 8, accent:Lerp(light, 0.25), 2, -20)
	iconPart(icon, 10, 9, 4, 2, accent:Lerp(light, 0.5), 1, -35)
end
iconDrawers.starOre = function(icon, accent, ink, light)
	iconPart(icon, 15, 1, 2, 30, accent:Lerp(light, 0.5), 1)
	iconPart(icon, 1, 15, 30, 2, accent:Lerp(light, 0.5), 1)
	iconPart(icon, 7, 7, 18, 18, accent, 1)
	iconPart(icon, 7, 7, 18, 18, accent, 1, 45)
	iconPart(icon, 10.5, 10.5, 11, 11, accent:Lerp(light, 0.5), 1, 22.5)
	iconPart(icon, 13.5, 13.5, 5, 5, light, 2)
	iconPart(icon, 24, 4, 3, 3, light, 1, 45)
end

-- Variações de pet (rosto + acessório) de Terra Nova
iconDrawers.pet = function(icon, accent, ink, light)
	iconPart(icon, 8, 3, 4, 9, accent, 2, -22)
	iconPart(icon, 20, 3, 4, 9, accent, 2, 22)
	iconPart(icon, 4, 8, 24, 21, accent, 11)
	iconFace(icon, 14, ink, light)
end
iconDrawers.petRock = function(icon, accent, ink, light)
	iconPart(icon, 8, 3, 5, 8, C.Orange, 1, -15)
	iconPart(icon, 14, 2, 5, 9, C.Gold, 1, 0)
	iconPart(icon, 20, 4, 4, 7, C.Orange, 1, 15)
	iconPetBody(icon, accent, ink, light, 5)
end
iconDrawers.petCloud = function(icon, accent, ink, light)
	iconPart(icon, 1, 11, 12, 11, accent:Lerp(light, 0.3), 6)
	iconPart(icon, 19, 11, 12, 11, accent:Lerp(light, 0.3), 6)
	iconPetBody(icon, accent, ink, light, 10, 6)
end
iconDrawers.petBolt = function(icon, accent, ink, light)
	iconPart(icon, 6, 2, 5, 10, C.Gold, 1, -25)
	iconPart(icon, 21, 2, 5, 10, C.Gold, 1, 25)
	iconPetBody(icon, accent, ink, light, 10)
end
iconDrawers.petIce = function(icon, accent, ink, light)
	iconPart(icon, 14, 2, 4, 9, light, 1)
	iconPart(icon, 8, 4, 4, 7, light, 1, -20)
	iconPart(icon, 20, 4, 4, 7, light, 1, 20)
	iconPetBody(icon, accent, ink, light, 5)
end
iconDrawers.petSun = function(icon, accent, ink, light)
	for angle = 0, 315, 45 do
		local rad = math.rad(angle)
		iconPart(icon, 13.5 + math.cos(rad) * 12, 13.5 + math.sin(rad) * 12, 5, 5, C.Gold, 2, angle)
	end
	iconPetBody(icon, accent, ink, light, 10, 6)
end

-- Pets de Vulkar
iconDrawers.petSalamander = function(icon, accent, ink, light)
	iconPart(icon, 21, 21, 10, 5, accent:Lerp(ink, 0.2), 2, -35)
	for x = 9, 19, 5 do iconPart(icon, x, 6, 5, 5, C.Gold, 1, 45) end
	iconPart(icon, 3, 8, 24, 20, accent, 9)
	iconPart(icon, 6, 22, 5, 3, accent:Lerp(ink, 0.3), 1)
	iconPart(icon, 20, 22, 5, 3, accent:Lerp(ink, 0.3), 1)
	iconPart(icon, 7, 11, 4, 3, accent:Lerp(C.Gold, 0.5), 2)
	iconPart(icon, 20, 10, 3, 3, accent:Lerp(C.Gold, 0.5), 2)
	iconFace(icon, 13, ink, light, 5)
end
iconDrawers.petGolem = function(icon, accent, ink, light)
	local rock = accent:Lerp(ink, 0.35)
	iconPart(icon, 1, 12, 8, 11, rock, 3, -8)
	iconPart(icon, 23, 12, 8, 11, rock, 3, 8)
	iconPart(icon, 6, 5, 20, 24, accent, 5)
	iconPart(icon, 9, 7, 6, 3, C.Orange, 1, 20)
	iconPart(icon, 16, 7, 6, 3, C.Orange, 1, -25)
	iconPart(icon, 8, 22, 16, 4, rock, 2)
	iconPart(icon, 14, 22, 4, 4, C.Gold, 1)
	iconFace(icon, 11, ink, light, 4.5, false)
end
iconDrawers.petPhoenix = function(icon, accent, ink, light)
	iconPart(icon, 1, 13, 10, 7, C.Orange, 3, -30)
	iconPart(icon, 21, 13, 10, 7, C.Orange, 3, 30)
	iconPart(icon, 3, 17, 8, 6, C.Red, 3, -20)
	iconPart(icon, 21, 17, 8, 6, C.Red, 3, 20)
	iconPart(icon, 11, 2, 4, 9, C.Red, 2, -20)
	iconPart(icon, 14, 1, 4, 10, C.Orange, 2)
	iconPart(icon, 17, 2, 4, 9, C.Gold, 2, 20)
	iconPart(icon, 7, 8, 18, 20, accent, 9)
	iconPart(icon, 11, 19, 10, 8, accent:Lerp(light, 0.4), 4)
	iconPart(icon, 14, 19, 4, 4, C.Orange, 1, 45)
	iconFace(icon, 12, ink, light, 4, false)
end

-- Pets de Cryon
iconDrawers.petPenguin = function(icon, accent, ink, light)
	local coat = accent:Lerp(ink, 0.55)
	iconPart(icon, 3, 14, 6, 11, coat, 3, 20)
	iconPart(icon, 23, 14, 6, 11, coat, 3, -20)
	iconPart(icon, 6, 3, 20, 25, coat, 10)
	iconPart(icon, 9, 9, 14, 18, light, 7)
	iconPart(icon, 9, 27, 6, 3, C.Orange, 1)
	iconPart(icon, 17, 27, 6, 3, C.Orange, 1)
	iconFace(icon, 11, ink, light, 3.5, false)
	iconPart(icon, 14, 18, 4, 4, C.Orange, 1, 45)
	iconPart(icon, 11, 4, 4, 2, accent, 1)
end
iconDrawers.petYeti = function(icon, accent, ink, light)
	local fur = accent:Lerp(light, 0.5)
	for x = 6, 22, 8 do iconPart(icon, x, 3, 8, 8, fur, 4) end
	iconPart(icon, 2, 12, 7, 12, fur, 3, 15)
	iconPart(icon, 23, 12, 7, 12, fur, 3, -15)
	iconPart(icon, 5, 6, 22, 23, fur, 9)
	iconPart(icon, 9, 11, 14, 14, accent:Lerp(C.Blue, 0.35), 6)
	iconFace(icon, 13, ink, light, 3.5, false)
	iconPart(icon, 12, 21, 8, 3, ink, 1)
	iconPart(icon, 13, 21, 2, 2, light, 1)
	iconPart(icon, 17, 21, 2, 2, light, 1)
end
iconDrawers.petFox = function(icon, accent, ink, light)
	iconPart(icon, 5, 4, 9, 9, accent, 2, 45)
	iconPart(icon, 18, 4, 9, 9, accent, 2, 45)
	iconPart(icon, 7.5, 7, 4, 4, light, 1, 45)
	iconPart(icon, 20.5, 7, 4, 4, light, 1, 45)
	iconPart(icon, 2, 17, 8, 8, accent, 2, 45)
	iconPart(icon, 22, 17, 8, 8, accent, 2, 45)
	iconPart(icon, 4, 9, 24, 18, accent, 9)
	iconPart(icon, 10, 19, 12, 9, light, 4)
	iconFace(icon, 13, ink, light, 5, false)
	iconPart(icon, 14, 20, 4, 3, ink, 1)
end

-- Pets de Nebulon
iconDrawers.petPrism = function(icon, accent, ink, light)
	iconPart(icon, 2, 6, 5, 5, C.Cyan, 1, 45)
	iconPart(icon, 25, 21, 5, 5, C.Gold, 1, 45)
	iconPart(icon, 6, 6, 20, 20, accent:Lerp(ink, 0.25), 4, 45)
	iconPart(icon, 8, 8, 16, 16, accent, 3, 45)
	iconPart(icon, 10, 8, 6, 3, accent:Lerp(light, 0.55), 1, -45)
	iconFace(icon, 13, ink, light, 4)
end
iconDrawers.petWisp = function(icon, accent, ink, light)
	local glow = iconPart(icon, 4, 6, 24, 24, accent, 12)
	glow.BackgroundTransparency = 0.6
	iconPart(icon, 17, 1, 7, 7, accent, 2, 30)
	iconPart(icon, 12, 4, 10, 10, accent, 2, 40)
	iconPart(icon, 7, 9, 18, 18, accent, 9)
	iconPart(icon, 8, 24, 5, 5, accent, 3)
	iconPart(icon, 14, 25, 5, 5, accent, 3)
	iconPart(icon, 20, 24, 5, 5, accent, 3)
	iconPart(icon, 10, 11, 4, 3, accent:Lerp(light, 0.6), 2, -30)
	iconFace(icon, 14, ink, light, 4, false)
	iconPart(icon, 14, 22, 4, 2, ink, 1)
end
iconDrawers.petWhale = function(icon, accent, ink, light)
	iconPart(icon, 22, 10, 9, 5, accent:Lerp(ink, 0.2), 2, -35)
	iconPart(icon, 23, 15, 8, 5, accent:Lerp(ink, 0.2), 2, 25)
	iconPart(icon, 1, 9, 26, 18, accent, 9)
	iconPart(icon, 4, 20, 20, 6, accent:Lerp(light, 0.55), 3)
	for x = 7, 19, 4 do iconPart(icon, x, 21, 2, 4, accent:Lerp(light, 0.2), 1) end
	iconPart(icon, 7, 3, 3, 5, C.Cyan, 2, -20)
	iconPart(icon, 12, 2, 3, 6, C.Cyan, 2, 15)
	iconFace(icon, 12, ink, light, 4.5, false)
	iconPart(icon, 17, 6, 2, 2, light, 1)
	local cx = 14
	iconPart(icon, cx - 3, 20, 6, 2, ink, 1)
end

-- Planetas: esfera com degradê + detalhe próprio.
iconDrawers.planetTerra = function(icon, accent, ink, light)
	local globe = iconPart(icon, 6, 6, 20, 20, Color3.new(1, 1, 1), 10)
	iconShade(globe, C.Cyan:Lerp(light, 0.2), C.Blue:Lerp(ink, 0.3), 45)
	iconPart(icon, 9, 10, 8, 6, C.Green, 3, -15)
	iconPart(icon, 15, 17, 7, 6, C.Mint, 3, 20)
	iconPart(icon, 18, 9, 4, 3, C.Green, 1)
	iconRing(icon, 1, 13, 30, 7, C.Mint:Lerp(light, 0.35), 2, -18)
	iconPart(icon, 10, 8, 4, 2, light, 1, -30)
end
iconDrawers.planetVulkar = function(icon, accent, ink, light)
	local globe = iconPart(icon, 4, 4, 24, 24, Color3.new(1, 1, 1), 12)
	iconShade(globe, C.Red:Lerp(C.Orange, 0.25), C.Red:Lerp(ink, 0.55), 45)
	local basalt = C.Gray:Lerp(C.Void, 0.4)
	iconPart(icon, 8, 15, 9, 7, basalt, 3, 15)
	iconPart(icon, 16, 7, 7, 6, basalt, 3, -10)
	iconPart(icon, 7, 12, 11, 2, C.Orange, 1, 30)
	iconPart(icon, 15, 16, 10, 2, C.Gold, 1, -40)
	iconPart(icon, 14, 22, 8, 2, C.Orange, 1, 10)
	iconPart(icon, 18, 15, 3, 3, C.Gold, 2)
	iconPart(icon, 9, 7, 4, 2, light, 1, -30)
end
iconDrawers.planetCryon = function(icon, accent, ink, light)
	local globe = iconPart(icon, 4, 4, 24, 24, Color3.new(1, 1, 1), 12)
	iconShade(globe, C.Cyan:Lerp(light, 0.45), C.Blue:Lerp(ink, 0.25), 45)
	iconPart(icon, 9, 5, 14, 6, light, 3)
	iconPart(icon, 7, 7, 18, 4, light, 2)
	iconPart(icon, 11, 24, 10, 3, light:Lerp(C.Cyan, 0.3), 1)
	iconPart(icon, 6, 15, 20, 2, C.Mint:Lerp(light, 0.3), 1)
	iconPart(icon, 8, 19, 16, 2, C.Cyan:Lerp(light, 0.5), 1)
end
iconDrawers.planetNebulon = function(icon, accent, ink, light)
	iconRing(icon, 2, 12, 28, 8, C.Cyan, 1.5, 22)
	local globe = iconPart(icon, 7, 7, 18, 18, Color3.new(1, 1, 1), 9)
	iconShade(globe, C.Pink:Lerp(light, 0.15), C.Violet:Lerp(ink, 0.35), 45)
	iconPart(icon, 10, 11, 12, 2, C.Pink:Lerp(light, 0.4), 1, -8)
	iconPart(icon, 9, 17, 14, 2, C.Violet:Lerp(light, 0.3), 1, -8)
	iconRing(icon, 1, 12, 30, 8, C.Pink, 2, -20)
	iconPart(icon, 25, 3, 4, 4, light, 1, 45)
	iconPart(icon, 4, 25, 3, 3, C.Gold, 1, 45)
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
		draw(icon, accent or C.Cyan, C.Navy, C.Frost)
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

-- Ícone dentro de um orbe de vidro com anel neon.
function Theme.badge(parent, kind, accent, size)
	accent = accent or C.Cyan
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(size, size)
	badge.BackgroundColor3 = Color3.new(1, 1, 1)
	badge.BorderSizePixel = 0
	Theme.round(badge, size // 2)
	Theme.stroke(badge, C.Ink, size >= 56 and 4 or 3)
	Theme.gradient(badge, accent:Lerp(C.Navy, 0.55), accent:Lerp(C.Ink, 0.85))
	badge.Parent = parent
	local ring = Instance.new("Frame")
	ring.Name = "NeonEdge"
	ring.Position = UDim2.fromOffset(2, 2)
	ring.Size = UDim2.new(1, -4, 1, -4)
	ring.BackgroundTransparency = 1
	Theme.round(ring, 999)
	Theme.stroke(ring, accent, 1.5, 0.25)
	ring.Parent = badge
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.AnchorPoint = Vector2.new(0.5, 0)
	gloss.Position = UDim2.new(0.5, 0, 0.08, 0)
	gloss.Size = UDim2.fromScale(0.62, 0.3)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.9
	gloss.BorderSizePixel = 0
	Theme.round(gloss, 99)
	gloss.Parent = badge
	local icon = Theme.illustration(badge, kind, accent)
	icon.ZIndex = 2
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Ícones agora são 32×32 centrados: o centro do badge é o centro do desenho.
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
	hint.BackgroundColor3 = C.Void
	hint.TextColor3 = C.Cyan
	hint.Font = Enum.Font.GothamBlack
	hint.TextSize = 12
	hint.Text = key
	hint.ZIndex = 10
	Theme.round(hint, 4)
	Theme.stroke(hint, C.Cyan, 1, 0.3)
	hint.Parent = parent
	return hint
end

-- ---------- Botão holográfico ----------
-- O TextButton é transparente; dentro dele há a Base (halo de brilho atrás) e a
-- Face (vidro tingido com borda neon), que afunda 2 px ao pressionar.
-- Estados: normal, foco/hover (borda e halo mais fortes), pressionado (mais
-- claro e afundado) e indisponível (cinza, definido com Theme.setTint(C.Gray)).
-- Use Theme.setText/setTint para alterar.

function Theme.action(parent, text, tint, options)
	options = options or {}
	local depth = math.min(options.Depth or 3, 3)
	local radius = math.clamp(math.floor((options.Radius or 12) * 0.6), 4, 10)
	local color = tint or C.Blue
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
	base.Size = UDim2.fromScale(1, 1)
	base.BorderSizePixel = 0
	base.BackgroundTransparency = 0.55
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
	faceEdge.Thickness = 1.5
	faceEdge.Parent = face
	-- Vidro: mais claro em cima, a cor cheia embaixo.
	Theme.gradient(face, Color3.fromHex("#F2F6FF"), Color3.fromHex("#7F8CC4"))
	face.Parent = button

	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Position = UDim2.new(0, 6, 0, 2)
	gloss.Size = UDim2.new(1, -12, 0, 2)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.55
	gloss.BorderSizePixel = 0
	Theme.round(gloss, math.max(radius - 4, 3))
	gloss.Parent = face

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.ZIndex = 2
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 8, 0, 0)
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Font = Theme.Font.Display
	label.Text = text
	label.TextColor3 = C.White
	label.TextStrokeColor3 = C.Ink
	label.TextStrokeTransparency = 0.45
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
	local tweens = {}
	local hovered, focused, pressed = false, false, false
	local function paint()
		local current = button:GetAttribute("BaseColor") or color
		local active = hovered or focused
		local disabled = current == C.Gray
		-- Vidro escuro tingido; a borda e o halo carregam a cor do botão.
		base.BackgroundColor3 = current
		base.BackgroundTransparency = disabled and 1 or (pressed or active) and 0.45 or 0.7
		face.BackgroundColor3 = pressed and current:Lerp(C.White, 0.05)
			or active and current:Lerp(C.Navy, 0.25) or current:Lerp(C.Navy, 0.42)
		faceEdge.Color = disabled and C.Gray or current:Lerp(C.White, active and 0.45 or 0.2)
		faceEdge.Transparency = disabled and 0.4 or active and 0 or 0.15
		label.TextTransparency = disabled and 0.25 or 0
		for _, tween in ipairs(tweens) do tween:Cancel() end
		table.clear(tweens)
		local facePosition = UDim2.fromOffset(0, pressed and depth - 1 or 0)
		local size = pressed and 0.97 or active and 1.04 or 1
		if Theme.reducedMotion(button) then
			face.Position = facePosition
			scale.Scale = 1
			return
		end
		table.insert(tweens, TweenService:Create(face, Theme.Motion.Interaction, { Position = facePosition }))
		table.insert(tweens, TweenService:Create(scale, Theme.Motion.Interaction, { Scale = size }))
		for _, tween in ipairs(tweens) do tween:Play() end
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

-- Botão quadrado de navegação: ícone grande e legenda.
function Theme.navigationAction(parent, text, kind, accent, hotkey)
	local button = Theme.action(parent, "", accent:Lerp(C.Plum, 0.35), { Radius = 16, Depth = 6, Name = text })
	local face = button:FindFirstChild("Face")
	local icon = Theme.illustration(face, kind, accent:Lerp(C.White, 0.2))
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

-- Interruptor liga/desliga em linha inteira (bom para toque e controle).
function Theme.toggle(parent, text, detail, value, onChange, kind)
	local row = Instance.new("TextButton")
	row.Name = text
	row.Text = ""
	row.AutoButtonColor = false
	row.Size = UDim2.new(1, 0, 0, 70)
	Theme.panel(row, C.Mint)
	row.Parent = parent
	local left = 14
	if kind then
		local badge = Theme.badge(row, kind, C.Mint, 44)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 12, 0.5, 0)
		left = 66
	end
	local title = Theme.title(row, text, 18, C.White)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(left, 9)
	title.Size = UDim2.new(1, -(left + 96), 0, 24)
	Theme.fitText(title, 18, 10)
	local hint = Theme.label(row, detail, 12, C.Muted)
	hint.Font = Theme.Font.Body
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Position = UDim2.fromOffset(left, 34)
	hint.Size = UDim2.new(1, -(left + 96), 0, 28)
	Theme.fitText(hint, 12, 8)
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -14, 0.5, 0)
	track.Size = UDim2.fromOffset(70, 34)
	track.BorderSizePixel = 0
	Theme.round(track, 17)
	Theme.stroke(track, C.Ink, 3)
	track.Parent = row
	local state = Theme.title(track, "", 11, C.White)
	state.Size = UDim2.fromScale(1, 1)
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Size = UDim2.fromOffset(26, 26)
	knob.BackgroundColor3 = C.White
	knob.ZIndex = 2
	knob.BorderSizePixel = 0
	Theme.round(knob, 13)
	Theme.stroke(knob, C.Ink, 3)
	knob.Parent = track
	local function render(animate)
		local target = { Position = value and UDim2.new(1, -30, 0.5, 0) or UDim2.new(0, 4, 0.5, 0) }
		track.BackgroundColor3 = value and C.Mint or C.Gray
		state.Text = value and "ON  " or "  OFF"
		state.TextXAlignment = value and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		state.Position = UDim2.fromOffset(value and 10 or -10, 0)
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
function Theme.window(parent: Instance, titleText: string, options)
	options = options or {}
	local accent = options.Accent or C.Gold
	local maxSize = options.MaxSize or Vector2.new(780, 480)

	local overlay = Instance.new("TextButton")
	overlay.Name = "Overlay"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.Selectable = false
	overlay.BackgroundColor3 = C.Ink
	overlay.BackgroundTransparency = 0.3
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
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Position = UDim2.fromOffset(0, 10)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.BackgroundColor3 = C.Ink
	shadow.BackgroundTransparency = 0.5
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	Theme.round(shadow, 12)
	shadow.Parent = holder

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.Size = UDim2.fromScale(1, 1)
	window.BackgroundColor3 = Color3.new(1, 1, 1)
	window.BorderSizePixel = 0
	window.Active = true
	window.ZIndex = 2
	window.BackgroundTransparency = 0.04
	Theme.round(window, 12)
	local frameEdge = Instance.new("UIStroke")
	frameEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	frameEdge.Color = accent
	frameEdge.Thickness = 2
	frameEdge.Transparency = 0.25
	frameEdge.Parent = window
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.Navy:Lerp(accent, 0.12)),
		ColorSequenceKeypoint.new(0.35, C.Night),
		ColorSequenceKeypoint.new(1, C.Void),
	})
	fill.Parent = window
	window.Parent = holder
	Theme.nebula(window, accent)
	Theme.starfield(window, 45)
	Theme.corners(window, accent, 18, 6)

	-- Borda interna fina: moldura dupla de painel de nave.
	local inset = Instance.new("Frame")
	inset.Name = "Inset"
	inset.Position = UDim2.fromOffset(5, 5)
	inset.Size = UDim2.new(1, -10, 1, -10)
	inset.BackgroundTransparency = 1
	Theme.round(inset, 9)
	Theme.stroke(inset, C.White, 1, 0.92)
	inset.Parent = window

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.ZIndex = 3
	header.Position = UDim2.fromOffset(10, 10)
	header.Size = UDim2.new(1, -20, 0, 54)
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.BackgroundTransparency = 0.2
	header.BorderSizePixel = 0
	Theme.round(header, 8)
	-- Faixa de título: cor da área à esquerda, sumindo para a direita.
	local headerFill = Instance.new("UIGradient")
	headerFill.Color = ColorSequence.new(accent:Lerp(C.Ink, 0.55), C.Void)
	headerFill.Transparency = NumberSequence.new(0, 0.6)
	headerFill.Parent = header
	local headerEdge = Instance.new("Frame")
	headerEdge.Name = "NeonEdge"
	headerEdge.AnchorPoint = Vector2.new(0, 1)
	headerEdge.Position = UDim2.new(0, 0, 1, 0)
	headerEdge.Size = UDim2.new(1, 0, 0, 2)
	headerEdge.BackgroundColor3 = accent
	headerEdge.BorderSizePixel = 0
	local underline = Instance.new("UIGradient")
	underline.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	underline.Parent = headerEdge
	headerEdge.Parent = header
	header.Parent = window

	local badge = Theme.badge(header, options.Icon or "star", accent, 62)
	badge.ZIndex = 2
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, -14, 0.5, 0)
	local title = Theme.title(header, string.upper(titleText), 26, C.White)
	title.Font = Theme.Font.Hero
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(58, 2)
	title.Size = UDim2.new(1, -120, 1, -4)
	Theme.fitText(title, 26, 12)

	local close = Theme.action(header, "X", C.Red, { Size = UDim2.fromOffset(46, 46), Radius = 14, TextSize = 26, Name = "Close" })
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -4, 0.5, 0)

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
		Title = title,
		Close = close,
		Body = body,
		Scale = scale,
		Closing = false,
	}
end

function Theme.openWindow(parts)
	parts.Closing = false
	parts.Overlay.Visible = true
	Sound.play("open")
	if Theme.reducedMotion(parts.Overlay) then
		parts.Scale.Scale = 1
		parts.Overlay.BackgroundTransparency = 0.22
		return
	end
	parts.Scale.Scale = 0.8
	parts.Overlay.BackgroundTransparency = 1
	TweenService:Create(parts.Scale, Theme.Motion.Pop, { Scale = 1 }):Play()
	TweenService:Create(parts.Overlay, Theme.Motion.Enter, { BackgroundTransparency = 0.22 }):Play()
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
	local tween = TweenService:Create(parts.Scale, Theme.Motion.Exit, { Scale = 0.88 })
	TweenService:Create(parts.Overlay, Theme.Motion.Exit, { BackgroundTransparency = 1 }):Play()
	tween.Completed:Once(finish)
	tween:Play()
end

return Theme
