-- Tela de carregamento do Galaxy Mining Simulator (ReplicatedFirst).
-- Roda antes dos outros scripts; por isso é autocontida (não usa VisualTheme),
-- mas segue a mesma direção "Companhia de Mineração Orion": chapa opaca,
-- contorno escuro, sombra sólida, faixa de segurança e barra segmentada.
-- Só apresentação: some sozinha quando o jogo terminar de carregar.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
-- A cena de entrada (Cutscene.client) vem logo depois desta tela: tutorial e avisos
-- esperam este atributo voltar a false. O limite evita espera eterna se ela falhar.
playerGui:SetAttribute("GalaxyCutscene", true)

local SHADOW = Color3.fromHex("#0B0C0D")
local EDGE = Color3.fromHex("#121416")
local INK = Color3.fromHex("#1A1C1E")
local TRACK = Color3.fromHex("#16191B")
local CHARCOAL = Color3.fromHex("#1F2326")
local GRAPHITE = Color3.fromHex("#2C3236")
local BONE = Color3.fromHex("#E9E1CF")
local CHALK = Color3.fromHex("#F2EDE3")
local DUST = Color3.fromHex("#A39E92")
local ORANGE = Color3.fromHex("#F26B1D")
local MUSTARD = Color3.fromHex("#E8B42C")

local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local DISPLAY = pickFont("Oswald", Enum.Font.GothamBold)
local BODY = pickFont("Nunito", Enum.Font.GothamMedium)
local MONO = pickFont("RobotoMono", Enum.Font.Code)

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyLoading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function corner(object, radius)
	local value = Instance.new("UICorner")
	value.CornerRadius = UDim.new(0, radius)
	value.Parent = object
end

local function stroke(object, thickness)
	local value = Instance.new("UIStroke")
	value.Color = EDGE
	value.Thickness = thickness or 1
	value.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	value.Parent = object
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.Text = value
	label.TextColor3 = color
	label.TextScaled = true
	label.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = math.min(10, size)
	limit.Parent = label
	label.Parent = parent
	return label
end

-- Faixa de segurança diagonal (laranja/carvão).
local function hazard(parent, position, height)
	local stripe = Instance.new("Frame")
	stripe.BackgroundColor3 = CHARCOAL
	stripe.BorderSizePixel = 0
	stripe.ClipsDescendants = true
	stripe.Position = position
	stripe.Size = UDim2.new(1, 0, 0, height)
	stripe.Parent = parent
	for index = 0, 160 do
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = ORANGE
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0, index * 22 - 22, 0.5, 0)
		bar.Size = UDim2.new(0, 10, 4, 0)
		bar.Rotation = 40
		bar.Parent = stripe
	end
	return stripe
end

-- CanvasGroup permite esmaecer tudo de uma vez no final.
local root = Instance.new("CanvasGroup")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = CHARCOAL
root.BorderSizePixel = 0
root.Parent = gui

-- Céu: poucos pontos estáticos e discretos.
local random = Random.new(11)
for _ = 1, 40 do
	local dot = Instance.new("Frame")
	local size = random:NextInteger(1, 2)
	dot.Position = UDim2.fromScale(random:NextNumber(), random:NextNumber() * 0.6)
	dot.Size = UDim2.fromOffset(size, size)
	dot.BackgroundColor3 = CHALK
	dot.BackgroundTransparency = 0.4 + random:NextNumber() * 0.45
	dot.BorderSizePixel = 0
	dot.Parent = root
end

-- Horizonte de Terra Nova: um arco grande de planeta, chapado.
local horizon = Instance.new("Frame")
horizon.AnchorPoint = Vector2.new(0.5, 0)
horizon.Position = UDim2.new(0.5, 0, 0.74, 0)
horizon.Size = UDim2.new(2.2, 0, 2.2, 0)
horizon.BackgroundColor3 = GRAPHITE
horizon.BorderSizePixel = 0
corner(horizon, 4000)
stroke(horizon, 2)
horizon.Parent = root

hazard(root, UDim2.new(0, 0, 0, 0), 10)
hazard(root, UDim2.new(0, 0, 1, -10), 10)

-- Placa central cor de osso, com sombra sólida.
local plateHolder = Instance.new("Frame")
plateHolder.AnchorPoint = Vector2.new(0.5, 0.5)
plateHolder.Position = UDim2.fromScale(0.5, 0.42)
plateHolder.Size = UDim2.new(0.86, 0, 0, 190)
plateHolder.BackgroundTransparency = 1
plateHolder.Parent = root
local plateLimit = Instance.new("UISizeConstraint")
plateLimit.MaxSize = Vector2.new(560, 190)
plateLimit.Parent = plateHolder

local plateShadow = Instance.new("Frame")
plateShadow.Position = UDim2.fromOffset(6, 6)
plateShadow.Size = UDim2.fromScale(1, 1)
plateShadow.BackgroundColor3 = SHADOW
plateShadow.BorderSizePixel = 0
corner(plateShadow, 6)
plateShadow.Parent = plateHolder

local plate = Instance.new("Frame")
plate.Size = UDim2.fromScale(1, 1)
plate.BackgroundColor3 = BONE
plate.BorderSizePixel = 0
corner(plate, 6)
stroke(plate, 2)
plate.Parent = plateHolder

-- Emblema da Orion: quadrado laranja com um "O" de órbita e um planeta.
local emblem = Instance.new("Frame")
emblem.Position = UDim2.fromOffset(18, 18)
emblem.Size = UDim2.fromOffset(56, 56)
emblem.BackgroundColor3 = ORANGE
emblem.BorderSizePixel = 0
emblem.Rotation = -3
corner(emblem, 4)
stroke(emblem, 2)
emblem.Parent = plate
local orbit = Instance.new("Frame")
orbit.AnchorPoint = Vector2.new(0.5, 0.5)
orbit.Position = UDim2.fromScale(0.5, 0.5)
orbit.Size = UDim2.fromOffset(30, 30)
orbit.BackgroundTransparency = 1
corner(orbit, 99)
local orbitLine = Instance.new("UIStroke")
orbitLine.Color = INK
orbitLine.Thickness = 5
orbitLine.Parent = orbit
orbit.Parent = emblem
local moon = Instance.new("Frame")
moon.AnchorPoint = Vector2.new(0.5, 0.5)
moon.Position = UDim2.new(0.5, 13, 0.5, -13)
moon.Size = UDim2.fromOffset(10, 10)
moon.BackgroundColor3 = BONE
moon.BorderSizePixel = 0
corner(moon, 5)
stroke(moon, 1.5)
moon.Parent = emblem

local company = text(plate, "COMPANHIA DE MINERAÇÃO ORION", 15, INK, MONO)
company.TextXAlignment = Enum.TextXAlignment.Left
company.Position = UDim2.fromOffset(88, 18)
company.Size = UDim2.new(1, -170, 0, 18)

local code = Instance.new("TextLabel")
code.AnchorPoint = Vector2.new(1, 0)
code.Position = UDim2.new(1, -16, 0, 16)
code.Size = UDim2.fromOffset(62, 22)
code.BackgroundColor3 = INK
code.BorderSizePixel = 0
code.Font = MONO
code.Text = "TN-01"
code.TextColor3 = BONE
code.TextSize = 13
corner(code, 2)
code.Parent = plate

local name = text(plate, "Galaxy Mining Simulator", 46, INK, DISPLAY)
name.TextXAlignment = Enum.TextXAlignment.Left
name.Position = UDim2.fromOffset(88, 36)
name.Size = UDim2.new(1, -104, 0, 50)

local rule = Instance.new("Frame")
rule.Position = UDim2.fromOffset(18, 96)
rule.Size = UDim2.new(1, -36, 0, 4)
rule.BackgroundColor3 = ORANGE
rule.BorderSizePixel = 0
rule.Parent = plate

-- Barra segmentada de instrumento, com o número em mono ao lado.
local SEGMENTS = 20
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(18, 114)
track.Size = UDim2.new(1, -110, 0, 24)
track.BackgroundColor3 = TRACK
track.BorderSizePixel = 0
corner(track, 2)
stroke(track, 1)
track.Parent = plate
local segmentLayout = Instance.new("UIListLayout")
segmentLayout.FillDirection = Enum.FillDirection.Horizontal
segmentLayout.Padding = UDim.new(0, 2)
segmentLayout.VerticalAlignment = Enum.VerticalAlignment.Center
segmentLayout.Parent = track
local segmentPadding = Instance.new("UIPadding")
segmentPadding.PaddingLeft = UDim.new(0, 3)
segmentPadding.PaddingRight = UDim.new(0, 3)
segmentPadding.Parent = track
local segments = {}
for index = 1, SEGMENTS do
	local segment = Instance.new("Frame")
	segment.LayoutOrder = index
	segment.Size = UDim2.new(1 / SEGMENTS, -2, 1, -6)
	segment.BackgroundColor3 = GRAPHITE
	segment.BorderSizePixel = 0
	segment.Parent = track
	segments[index] = segment
end

local percent = text(plate, "000%", 22, INK, MONO)
percent.TextXAlignment = Enum.TextXAlignment.Right
percent.AnchorPoint = Vector2.new(1, 0)
percent.Position = UDim2.new(1, -18, 0, 112)
percent.Size = UDim2.fromOffset(80, 28)

local status = text(plate, "Carregando Terra Nova", 14, INK:Lerp(DUST, 0.5), BODY)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Position = UDim2.fromOffset(18, 150)
status.Size = UDim2.new(1, -36, 0, 22)

-- Dica curta, com voz de mineiro da Orion, numa etiqueta abaixo da placa.
local tips = {
	"Mochila cheia? Venda na Estação.",
	"Cada golpe também treina sua força.",
	"Pet bom quebra rocha mais rápido.",
	"B abre a mochila. L abre a loja.",
	"A Loja Orion marca sua próxima meta.",
	"Rocha dura, picareta melhor.",
}
local tipRow = Instance.new("Frame")
tipRow.AnchorPoint = Vector2.new(0.5, 0)
tipRow.Position = UDim2.new(0.5, 0, 0.42, 120)
tipRow.Size = UDim2.new(0.86, 0, 0, 30)
tipRow.BackgroundTransparency = 1
tipRow.Parent = root
local tipLimit = Instance.new("UISizeConstraint")
tipLimit.MaxSize = Vector2.new(560, 30)
tipLimit.Parent = tipRow
local tipTag = Instance.new("TextLabel")
tipTag.Size = UDim2.fromOffset(54, 24)
tipTag.Position = UDim2.fromOffset(0, 3)
tipTag.BackgroundColor3 = MUSTARD
tipTag.BorderSizePixel = 0
tipTag.Font = MONO
tipTag.Text = "DICA"
tipTag.TextColor3 = INK
tipTag.TextSize = 13
corner(tipTag, 2)
stroke(tipTag, 1)
tipTag.Parent = tipRow
local tip = text(tipRow, tips[math.random(1, #tips)], 17, CHALK, BODY)
tip.TextXAlignment = Enum.TextXAlignment.Left
tip.Position = UDim2.fromOffset(66, 0)
tip.Size = UDim2.new(1, -66, 1, 0)

local function paintProgress(value: number)
	local lit = math.floor(math.clamp(value, 0, 1) * SEGMENTS + 0.0001)
	for index, segment in ipairs(segments) do
		segment.BackgroundColor3 = index <= lit and ORANGE or GRAPHITE
	end
	percent.Text = string.format("%03d%%", math.floor(math.clamp(value, 0, 1) * 100))
end

-- Progresso: avança até 90% enquanto carrega e completa no fim. Sem brilho
-- pulsante: só os segmentos acendem, como num painel de máquina.
local started = os.clock()
local progress = 0
local tipClock = os.clock()
while not game:IsLoaded() or os.clock() - started < 2.5 do
	local target = game:IsLoaded() and 1 or 0.9 - 0.5 / (1 + (os.clock() - started))
	progress += (target - progress) * 0.08
	paintProgress(progress)
	local queue = ContentProvider.RequestQueueSize
	status.Text = queue > 0 and string.format("Carregando Terra Nova. %d recursos na fila", queue)
		or "Carregando Terra Nova"
	if os.clock() - tipClock > 3.5 then
		tipClock = os.clock()
		tip.Text = tips[math.random(1, #tips)]
	end
	task.wait()
end
paintProgress(1)
status.Text = "Pronto. Preparando a descida."
task.wait(0.4)
playerGui:SetAttribute("GalaxyLoaded", true) -- a cena de entrada começa a contar
task.delay(45, function() playerGui:SetAttribute("GalaxyCutscene", false) end)

local reduceMotion = playerGui:GetAttribute("GalaxyReduceMotion") == true
local fade = TweenService:Create(root, TweenInfo.new(reduceMotion and 0.15 or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
	GroupTransparency = 1,
})
fade.Completed:Once(function()
	gui:Destroy()
end)
fade:Play()
