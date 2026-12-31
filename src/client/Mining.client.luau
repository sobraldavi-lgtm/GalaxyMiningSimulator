-- Mineração por cliques (ou segurando): painel do alvo, placas dos depósitos e números de dano.
-- Visual "Companhia de Mineração Orion": chapas opacas, placas osso com texto
-- tinta, dano em fonte de instrumento e nenhum brilho pulsante. As regras de
-- clique (tolerância em volta do depósito e bloqueio pela HUD) não mudam.
local Theme = require(script.Parent.VisualTheme)
local Sound = require(script.Parent.Sound)
local ArtStyle = require(script.Parent.ArtStyle)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("MiningRequest")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

local gui = Instance.new("ScreenGui")
gui.Name = "MiningHUD"
gui.ResetOnSpawn = false
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui

local C = Theme.Color
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca com cantos pouco arredondados e contorno fino escuro.
local function plate(object, color, radius)
	object.BackgroundColor3 = color or P.Graphite
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, radius or 4)
	return edge(object, P.Shadow, 1)
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local panel = Instance.new("Frame")
panel.Name = "MiningPanel"
panel.Active = true
panel.Visible = false
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -16)
panel.Size = UDim2.new(0.8, 0, 0, 96)
local panelStroke = plate(panel, P.Graphite, 4)
panelStroke.Thickness = 2
panel.Parent = gui
local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(340, 80)
constraint.Parent = panel
local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingLeft = UDim.new(0, 0)
panelPadding.Parent = panel

-- Distintivo grande com a cor do minério, saindo pela borda esquerda.
local oreBadge
local badgeColor
local badgeTop = 12
local function setBadge(color, kind)
	if badgeColor == color and oreBadge then return end
	badgeColor = color
	if oreBadge then oreBadge:Destroy() end
	oreBadge = Theme.badge(panel, kind or "gem", color, 52)
	oreBadge.AnchorPoint = Vector2.new(0, 0)
	oreBadge.Position = UDim2.fromOffset(-10, badgeTop)
	oreBadge.ZIndex = 4
end
setBadge(C.Gray)

local title = text(panel, "Nenhum alvo", 17, P.Chalk)
title.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(title, 17, 10)

local track = Instance.new("Frame")
track.Parent = panel
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = P.Teal
fill.Parent = track
Theme.meter(track, fill)
local hpText = text(track, "", 12, P.Chalk, MONO)
hpText.TextStrokeColor3 = P.Shadow
hpText.TextStrokeTransparency = 0
hpText.Size = UDim2.fromScale(1, 1)
hpText.ZIndex = 3

-- Quantos golpes faltam, na mesma linha do nome.
local hitsLeft = text(panel, "", 13, P.Dust, MONO)
hitsLeft.TextXAlignment = Enum.TextXAlignment.Right
Theme.fitText(hitsLeft, 13, 8)

-- Recado: só ocupa lugar quando diz algo que a barra não mostra (longe demais,
-- mochila cheia, veio dourado...) ou para quem ainda não deu os primeiros golpes.
local status = text(panel, "", 13, P.Chalk, Theme.Font.Body)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Size = UDim2.new(1, -72, 0, 15)
Theme.fitText(status, 13, 8)
local LEARNING = 5
local hitsGiven = 0
local layout
local function say(message)
	if status.Text == message then return end
	status.Text = message
	layout()
end

-- Contador de combo (só visual): golpes aceitos em sequência, sem bônus.
-- Só texto com contorno tinta (sem fundo): não bloqueia cliques no mundo.
local comboChip = text(panel, "", 18, P.Bone, MONO)
comboChip.Name = "Combo"
comboChip.TextStrokeColor3 = P.Shadow
comboChip.TextStrokeTransparency = 0
comboChip.AnchorPoint = Vector2.new(0.5, 1)
comboChip.Position = UDim2.new(0.5, 0, 0, -8)
comboChip.Size = UDim2.fromOffset(150, 30)
comboChip.Visible = false
comboChip.ZIndex = 6
local combo = 0
local lastComboHit = 0
local function bumpCombo()
	local now = os.clock()
	combo = now - lastComboHit <= 1.2 and combo + 1 or 1
	lastComboHit = now
	if combo < 10 then return end -- sequência curta acontece em todo minério: não vale um aviso
	comboChip.Visible = true
	comboChip.Text = "Combo " .. combo
	comboChip.TextColor3 = combo >= 25 and P.Orange or P.Mustard
	Theme.pop(comboChip, combo % 10 == 0 and 0.15 or 0.05)
	task.delay(1.25, function()
		if os.clock() - lastComboHit >= 1.2 then
			comboChip.Visible = false
			combo = 0
		end
	end)
end

-- No toque, o botão fica no polegar direito (ao lado do pulo do Roblox) e o
-- painel vira uma faixa baixa: o boneco e o minério continuam à vista.
local touchButton = Theme.action(gui, "Minerar", P.Orange,
	{ Size = UDim2.fromOffset(104, 72), TextSize = 20, Silent = true, Radius = 6 })
touchButton.Name = "MineButton"
touchButton.AnchorPoint = Vector2.new(1, 1)
function layout()
	local touch = UserInputService.TouchEnabled
	touchButton.Visible = touch and panel.Visible
	local small = gui.AbsoluteSize.Y < 520 or gui.AbsoluteSize.X < 900
	local tall = gui.AbsoluteSize.X < 560 -- celular em pé
	-- O pulo do Roblox ocupa ~95 px (telas baixas) ou ~170 px do canto.
	touchButton.Position = UDim2.new(1, small and -106 or -180, 1, tall and -108 or -18)
	local slim = touch and small
	local height = (slim and 46 or 52) + (status.Text ~= "" and 16 or 0)
	panel.Size = slim and UDim2.new(tall and 0.66 or 0.4, 0, 0, height) or UDim2.new(0.8, 0, 0, height)
	panel.Position = UDim2.new(slim and (tall and 0.38 or 0.46) or 0.5, 0, 1, slim and -10 or -16)
	badgeTop = slim and -4 or 0
	if oreBadge then oreBadge.Position = UDim2.fromOffset(-10, badgeTop) end
	title.Position = UDim2.fromOffset(56, slim and 3 or 5)
	title.Size = UDim2.new(1, -170, 0, 20)
	hitsLeft.Position = UDim2.new(1, -112, 0, slim and 5 or 7)
	hitsLeft.Size = UDim2.fromOffset(102, 16)
	track.Position = UDim2.fromOffset(56, slim and 24 or 28)
	track.Size = UDim2.new(1, -66, 0, 16)
	status.Position = UDim2.fromOffset(56, slim and 43 or 48)
end
layout()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
panel:GetPropertyChangedSignal("Visible"):Connect(layout)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(layout)

-- Golpes necessários com o poder atual (fórmula do GDD: ⌈resistência / poder⌉).
local function hitsFor(resistance)
	local power = tonumber(playerGui:GetAttribute("GalaxyPitPower")) or tonumber(playerGui:GetAttribute("GalaxyPower")) or Config.Power
	return math.max(1, math.ceil(resistance / math.max(power, 0.01)))
end

-- ---------- Placas dos minérios no mundo ----------
local plateFolder = Instance.new("Folder")
plateFolder.Name = "GalaxyOrePlates"
plateFolder.Parent = playerGui
local plates = {}

-- Etiqueta de dificuldade: cor da tinta e cor do texto sobre ela.
local function difficulty(hits)
	if hits <= 3 then return "FÁCIL", P.Moss, P.Ink end
	if hits <= 12 then return "MÉDIO", P.Mustard, P.Ink end
	if hits <= 40 then return "DIFÍCIL", P.Orange, P.Ink end
	return "EXTREMO", P.Brick, P.Chalk
end

-- Área de cada minério (Config.Zones) e áreas liberadas (atributo publicado pelo servidor).
local zoneOfOre = {}
for _, zone in ipairs(Config.Zones) do
	for _, oreId in ipairs(zone.Ores) do zoneOfOre[oreId] = zone end
end
local function oreLocked(oreType)
	local zone = zoneOfOre[oreType]
	if not zone or (zone.Price == 0 and not zone.Requires) then return false end
	local unlocked = "," .. tostring(Players.LocalPlayer:GetAttribute("UnlockedZones") or "") .. ","
	return not unlocked:find("," .. zone.Id .. ",", 1, true)
end

local guardianById = {}
for _, guardian in ipairs(Config.Guardians) do guardianById[guardian.Id] = guardian end
-- Dados do alvo: minério (Config.Ores) ou alvo de evento (Event): meteoro, guardião
-- ou gerador do escudo. Counted = a vida já é contada em golpes.
local function definitionOf(piece)
	if not piece then return nil end
	if piece:GetAttribute("Meteor") then
		return { Name = Config.Meteor.Name, Color = Config.Meteor.Color, Resistance = piece:GetAttribute("MaxHits") or 1, Event = "Meteor", Counted = true, Icon = "meteor" }
	end
	if piece:GetAttribute("GuardianTotem") then
		return { Name = "Gerador do escudo", Color = "#5AC8FF", Resistance = piece:GetAttribute("MaxHits") or 1, Event = "Totem", Counted = true, Icon = "bolt" }
	end
	local guardian = guardianById[piece:GetAttribute("Guardian")]
	if guardian then
		return { Name = guardian.Name, Color = guardian.Color, Resistance = piece:GetAttribute("MaxHealth") or 1, Event = "Guardian", Icon = "crown" }
	end
	if piece:GetAttribute("PitRock") then
		local kind = Config.Pit.Kinds[piece:GetAttribute("PitKind")]
		return { Name = kind.Name, Color = "#B58CFF", Resistance = piece:GetAttribute("MaxLife") or 1, Event = "Pit", Icon = "pit" }
	end
	return Config.Ores[piece:GetAttribute("OreType")]
end
-- Meteoro e guardião são largos: o alcance conta até a superfície (mesma regra do servidor).
local function reachOf(piece)
	return Config.Reach + (piece:GetAttribute("OreType") and 0 or piece.Size.X / 2)
end
-- Vida atual de um alvo de evento (outros jogadores também batem nele).
local function eventLife(piece)
	return piece:GetAttribute("Remaining") or piece:GetAttribute("Health") or piece:GetAttribute("Life")
end

-- Placas só de perto: de longe, a cor e o formato da pedra já dizem qual é o minério.
local PLATE_SCALE, PLATE_DISTANCE = 0.8, 48
local platedOut -- placa do minério mirado: o painel de baixo já diz o nome e os golpes
local function plateShown(entry)
	return not playerGui:GetAttribute("GalaxyHideOrePlates") and entry.anchor ~= platedOut
end

local function refreshPlate(entry)
	local hits = hitsFor(entry.ore.Resistance)
	local tag, color, ink = difficulty(hits)
	if oreLocked(entry.oreType) then
		tag, color, ink = "BLOQUEADA", C.Gray, P.Chalk
	end
	entry.hits.Text = Theme.format(hits) .. (hits == 1 and " golpe" or " golpes")
	entry.chip.BackgroundColor3 = color
	entry.chip.TextColor3 = ink
	entry.chip.Text = tag
	entry.gui.Enabled = plateShown(entry)
end

local function makePlate(anchor, oreType)
	if plates[anchor] then return end
	local ore = Config.Ores[oreType]
	if not ore then return end
	local color = Color3.fromHex(ore.Color or "#FFFFFF")
	local billboard = Instance.new("BillboardGui")
	billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	billboard.Name = oreType
	billboard.Adornee = anchor
	billboard.Size = UDim2.fromOffset(230 * PLATE_SCALE, 74 * PLATE_SCALE)
	billboard.StudsOffset = Vector3.new(0, 1.5, 0)
	billboard.MaxDistance = PLATE_DISTANCE
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	billboard.Parent = plateFolder
	-- Placa de mina: chapa osso com contorno tinta, faixa na cor do minério.
	local card = Instance.new("Frame")
	card.Position = UDim2.fromOffset(26 * PLATE_SCALE, 8 * PLATE_SCALE)
	card.Size = UDim2.fromOffset(200, 62)
	local scale = Instance.new("UIScale")
	scale.Scale = PLATE_SCALE
	scale.Parent = card
	local cardEdge = plate(card, P.Bone, 3)
	cardEdge.Color = P.Ink
	cardEdge.Thickness = 2
	card.Parent = billboard
	local band = Instance.new("Frame")
	band.Size = UDim2.new(0, 8, 1, 0)
	band.Position = UDim2.fromOffset(0, 0)
	band.BackgroundColor3 = color:Lerp(P.Graphite, 0.2)
	band.BorderSizePixel = 0
	band.Parent = card
	local badge = Theme.badge(card, ArtStyle.oreIcon(oreType), color, 52)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, -22, 0.5, 0)
	badge.ZIndex = 3
	local name = text(card, ore.Name, 18, P.Ink)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(38, 4)
	name.Size = UDim2.new(1, -46, 0, 22)
	Theme.fitText(name, 18, 10)
	local resistance = text(card, "Resist. " .. Theme.compact(ore.Resistance), 12, P.Graphite, MONO)
	resistance.TextXAlignment = Enum.TextXAlignment.Left
	resistance.Position = UDim2.fromOffset(38, 28)
	resistance.Size = UDim2.new(0.55, -26, 0, 14)
	Theme.fitText(resistance, 12, 7)
	local hits = text(card, "", 12, P.Ink, MONO)
	hits.TextXAlignment = Enum.TextXAlignment.Left
	hits.Position = UDim2.fromOffset(38, 42)
	hits.Size = UDim2.new(0.55, -26, 0, 14)
	Theme.fitText(hits, 12, 7)
	local chip = text(card, "", 12, P.Ink)
	chip.BackgroundTransparency = 0
	chip.AnchorPoint = Vector2.new(1, 1)
	chip.Position = UDim2.new(1, -8, 1, -6)
	chip.Size = UDim2.fromOffset(70, 20)
	chip.Rotation = -3
	Theme.fitText(chip, 12, 7)
	Theme.round(chip, 2)
	edge(chip, P.Ink, 1.5)
	local entry = { gui = billboard, anchor = anchor, ore = ore, oreType = oreType, hits = hits, chip = chip }
	plates[anchor] = entry
	refreshPlate(entry)
	anchor.Destroying:Connect(function()
		plates[anchor] = nil
		billboard:Destroy()
	end)
end

local function refreshPlates()
	for _, entry in pairs(plates) do refreshPlate(entry) end
end
playerGui:GetAttributeChangedSignal("GalaxyPower"):Connect(refreshPlates)
playerGui:GetAttributeChangedSignal("GalaxyHideOrePlates"):Connect(refreshPlates)
Players.LocalPlayer:GetAttributeChangedSignal("UnlockedZones"):Connect(refreshPlates)

-- As instruções de mineração ficam na HUD e nas placas novas. Oculta as placas
-- antigas neste cliente, inclusive quando entram por streaming.
local function hideMiningSign(object)
	if not object:IsA("BillboardGui") then return end
	local anchor = object.Parent
	local folder = anchor and anchor.Parent
	local parent = folder and folder.Parent
	if not parent then return end
	local zoneSign = anchor.Name == "MiningSign" and folder.Name == "MiningAreas"
		and parent.Name == "TerraNova" and parent.Parent == workspace
	-- Depósitos de Terra Nova e dos planetas (Workspace.Planets.<Id>.OreDeposits).
	local home = parent.Parent
	local depositSign = anchor.Name == "Name" and parent.Name == "OreDeposits" and home ~= nil
		and ((home.Name == "TerraNova" and home.Parent == workspace)
			or (home.Parent ~= nil and home.Parent.Name == "Planets" and home.Parent.Parent == workspace))
	if not (zoneSign or depositSign) then return end
	-- Destruir, e não só desligar: a cena de entrada religa os letreiros que
	-- encontrou ligados quando termina.
	task.defer(object.Destroy, object)
	if depositSign and anchor:IsA("BasePart") then makePlate(anchor, folder.Name) end
end
workspace.DescendantAdded:Connect(hideMiningSign)
for _, rootName in ipairs({ "TerraNova", "Planets" }) do
	local root = workspace:FindFirstChild(rootName)
	if root then
		for _, object in ipairs(root:GetDescendants()) do
			hideMiningSign(object)
		end
	end
end

local function updateMenuVisibility()
	gui.Enabled = not playerGui:GetAttribute("GalaxyMenuOpen") and not playerGui:GetAttribute("GalaxyPitStop")
end
playerGui:GetAttributeChangedSignal("GalaxyMenuOpen"):Connect(updateMenuVisibility)
playerGui:GetAttributeChangedSignal("GalaxyPitStop"):Connect(updateMenuVisibility) -- parada do Buraco: só as cartas na tela
updateMenuVisibility()

-- Retículo para seleção no centro da tela com controle.
local crosshair = Instance.new("Frame")
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(30, 30)
crosshair.BackgroundTransparency = 1
crosshair.Visible = UserInputService.GamepadEnabled
crosshair.Parent = gui
for _, spec in ipairs({ { 0.5, 0, 4, 10 }, { 0.5, 1, 4, 10 }, { 0, 0.5, 10, 4 }, { 1, 0.5, 10, 4 } }) do
	local tick = Instance.new("Frame")
	tick.AnchorPoint = Vector2.new(spec[1], spec[2])
	tick.Position = UDim2.fromScale(spec[1], spec[2])
	tick.Size = UDim2.fromOffset(spec[3], spec[4])
	tick.BackgroundColor3 = P.Chalk
	tick.BorderSizePixel = 0
	Theme.round(tick, 1)
	edge(tick, P.Shadow, 1.5)
	tick.Parent = crosshair
end
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = P.Orange
dot.BorderSizePixel = 0
Theme.round(dot, 3)
edge(dot, P.Shadow, 1.5)
dot.Parent = crosshair
UserInputService.LastInputTypeChanged:Connect(function(inputType)
	crosshair.Visible = inputType.Name:match("^Gamepad") ~= nil
end)

local outlines = {}
for index = 1, 2 do
	local outline = Instance.new("Highlight")
	outline.Name = "MiningSelection" .. index
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillTransparency = 0.92
	outline.OutlineTransparency = 0.1
	outline.Enabled = false
	outline.Parent = workspace
	outlines[index] = outline
end
local activeBase
local activePiece
local remainingByBase = {}
local messageUntil = 0
-- Sem alvo, o painel só fica na tela para dar um recado (na luta, quem dá é a barra do guardião).
local function messageShowing()
	return os.clock() < messageUntil and not playerGui:GetAttribute("GalaxyBossBar")
end
local barTween
local steady = P.Teal -- barra de resistência normal
local orange = P.Orange -- pouca resistência restante / fora de alcance

local eventTarget -- definição do alvo de evento selecionado (meteoro, guardião, gerador)
local goldBases = {} -- depósitos dourados para este jogador
-- O guia da missão "Veio dourado" aponta para o último que apareceu.
local goldPointer = Instance.new("ObjectValue")
goldPointer.Name = "GalaxyGoldVein"
goldPointer.Parent = playerGui

local function setBar(remaining, maximum)
	if barTween then
		barTween:Cancel()
	end
	local ratio = maximum > 0 and math.clamp(remaining / maximum, 0, 1) or 0
	hpText.Text = maximum > 1 and (Theme.compact(remaining) .. " / " .. Theme.compact(maximum)) or ""
	local hits = maximum > 1 and (eventTarget and eventTarget.Counted and remaining or hitsFor(remaining)) or nil
	if eventTarget and eventTarget.Event == "Guardian" then hits = nil end -- o golpe nele tem teto: a conta sairia errada
	hitsLeft.Text = hits and (hits == 1 and "falta 1 golpe" or "faltam " .. (hits < 1e4 and Theme.format or Theme.compact)(hits)) or ""
	local color = ratio <= 0.3 and orange or steady
	if playerGui:GetAttribute("GalaxyReduceMotion") then
		fill.Size = UDim2.fromScale(ratio, 1)
		fill.BackgroundColor3 = color
		return
	end
	barTween = TweenService:Create(fill, TweenInfo.new(0.12), {
		Size = UDim2.fromScale(ratio, 1),
		BackgroundColor3 = color,
	})
	barTween:Play()
end

-- Clarão rápido no contorno do depósito a cada golpe aceito.
local function flashOutline()
	if playerGui:GetAttribute("GalaxyReduceMotion") then return end
	for _, outline in ipairs(outlines) do
		if outline.Enabled then
			outline.FillTransparency = 0.45
			TweenService:Create(outline, TweenInfo.new(0.25), { FillTransparency = 0.92 }):Play()
		end
	end
end

local function setTitle(definition, piece)
	local gold = goldBases[activeBase]
	local color = Color3.fromHex(gold and Config.GoldVein.Color or definition.Color or "#FFFFFF")
	title.Text = gold and "Veio dourado: " .. definition.Name or definition.Name
	title.TextColor3 = color:Lerp(P.Chalk, 0.5)
	setBadge(color, definition.Icon or ArtStyle.oreIcon(piece:GetAttribute("OreType")))
end

local shownLife -- última vida mostrada do alvo de evento
local function selectPiece(piece)
	local definition = definitionOf(piece)
	local index = piece and piece:GetAttribute("DepositIndex")
	local base
	if definition and definition.Event then
		base = piece
	elseif definition and index ~= nil then
		base = piece.Parent:FindFirstChild("Base" .. index)
	end
	local changed = base ~= activeBase
	eventTarget = base ~= nil and definition.Event and definition or nil
	activeBase = base
	activePiece = piece
	local plated = base and not eventTarget and piece.Parent:FindFirstChild("Name") or nil
	if plated ~= platedOut then
		local before = platedOut and plates[platedOut]
		platedOut = plated
		for _, entry in ipairs({ before or false, plated and plates[plated] or false }) do
			if entry then entry.gui.Enabled = plateShown(entry) end
		end
	end
	playerGui:SetAttribute("GalaxyPitAim", piece and piece:GetAttribute("PitRock") or nil) -- Pit.client mostra qual arte contornar
	panel.Visible = base ~= nil or messageShowing()
	if not base then
		for _, outline in ipairs(outlines) do
			outline.Enabled = false
		end
		if changed then
			title.Text = "Nenhum alvo"
			title.TextColor3 = P.Chalk
			setBadge(C.Gray)
			setBar(0, 1)
		end
		if os.clock() > messageUntil then say("") end
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local inRange = root ~= nil and (root.Position - piece.Position).Magnitude <= reachOf(piece)
	-- Ao alcance, o contorno usa a cor do próprio minério; fora de alcance, âmbar.
	local color = inRange and Color3.fromHex(definition.Color or "#22E1FF"):Lerp(Color3.new(1, 1, 1), 0.2) or orange
	local sample = index ~= nil and piece.Parent:FindFirstChild("Sample" .. index) or nil
	outlines[2].Enabled = false
	for outlineIndex, part in ipairs({ base, sample }) do
		local outline = outlines[outlineIndex]
		-- Meteoro e guardião: o contorno segue a arte local (a peça do servidor fica oculta).
		local art = eventTarget and playerGui:FindFirstChild("Galaxy" .. eventTarget.Event .. "Art")
		outline.Adornee = art and art.Value or part
		outline.OutlineColor = color
		outline.FillColor = color
		outline.Enabled = true
	end
	if changed then setTitle(definition, piece) end
	if eventTarget then
		local remaining = eventLife(piece) or definition.Resistance
		if changed or remaining ~= shownLife then
			shownLife = remaining
			setBar(remaining, definition.Resistance)
		end
	elseif changed then
		setBar(remainingByBase[base] or definition.Resistance, definition.Resistance)
	end
	panelStroke.Color = inRange and P.Shadow or orange
	if os.clock() > messageUntil then
		say(not inRange and "Fora de alcance. Chegue mais perto."
			or hitsGiven < LEARNING and "Clique, toque ou R2 para minerar." or "")
	end
end

-- Bases dos depósitos (para aceitar cliques na decoração ao redor).
local depositBases = {}
local function register(object)
	if object:IsA("BasePart") and object.Name:match("^Base%d") and object:GetAttribute("OreType") then
		depositBases[object] = true
	end
end
local watchedDeposits = {}
local function watchDeposits(depositFolder)
	if not depositFolder or watchedDeposits[depositFolder] then return end
	watchedDeposits[depositFolder] = true
	local function track(object)
		register(object)
		-- O atributo OreType chega do servidor depois da peça: registra quando aparecer.
		if object:IsA("BasePart") then
			object:GetAttributeChangedSignal("OreType"):Connect(function() register(object) end)
		end
	end
	for _, object in ipairs(depositFolder:GetDescendants()) do track(object) end
	depositFolder.DescendantAdded:Connect(track)
end
watchDeposits(workspace:WaitForChild("TerraNova"):WaitForChild("OreDeposits", 30))
-- Planetas: cada Workspace.Planets.<Id>.OreDeposits (podem chegar depois, por streaming).
task.spawn(function()
	local planets = workspace:WaitForChild("Planets", 60)
	if not planets then return end
	local function watchPlanet(model)
		local folder = model:FindFirstChild("OreDeposits")
		if folder then
			watchDeposits(folder)
		else
			model.ChildAdded:Connect(function(child)
				if child.Name == "OreDeposits" then watchDeposits(child) end
			end)
		end
	end
	for _, model in ipairs(planets:GetChildren()) do watchPlanet(model) end
	planets.ChildAdded:Connect(watchPlanet)
end)

local GRACE_RADIUS = 5.5 -- studs além da borda da base (o anel de brilho tem ~4,8)
local function nearestDeposit(point)
	local best, bestDistance = nil, math.huge
	for base in pairs(depositBases) do
		if base.Parent then
			local offset = point - base.Position
			local half = base.Size / 2
			-- Distância horizontal até a borda da base e altura razoável.
			local dx = math.max(math.abs(offset.X) - half.X, 0)
			local dz = math.max(math.abs(offset.Z) - half.Z, 0)
			local flat = math.sqrt(dx * dx + dz * dz)
			if flat <= GRACE_RADIUS and offset.Y > -half.Y - 2 and offset.Y < 9 and flat < bestDistance then
				best, bestDistance = base, flat
			end
		end
	end
	return best
end

local function findTarget(screenPosition, fromTouch)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	-- GetMouseLocation e o centro da tela contam a partir do topo da tela inteira;
	-- o toque (TouchTap) já chega sem a barra superior do Roblox.
	local ray = fromTouch and camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
		or camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = player.Character and { player.Character } or {}
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	if not hit then
		return nil
	end
	if hit.Instance:GetAttribute("Mineable") then
		return hit.Instance
	end
	-- A arte em volta do depósito (cristais, pepitas, anel de brilho) não recebe
	-- cliques; um clique nela atravessa até o chão. Se o ponto atingido fica colado
	-- a um depósito, conta como clique nele (o servidor valida alcance e visão).
	return nearestDeposit(hit.Position)
end

-- O quadro nunca cai exatamente nos 0,2 s: adianta até um quadro e desconta no
-- golpe seguinte, para segurar render os 5 golpes por segundo que o servidor aceita.
local FRAME = 0.035
local nextSend = 0
local function requestAction(action, piece)
	if playerGui:GetAttribute("GalaxyMenuOpen") then return end
	local now = os.clock()
	if now >= nextSend - FRAME then
		nextSend = math.max(now, nextSend) + Config.HitInterval
		remote:FireServer(action, piece)
	end
end

local function mine(screenPosition, fromTouch)
	local piece = findTarget(screenPosition, fromTouch)
	selectPiece(piece)
	requestAction(piece and "Hit" or "Practice", piece)
end

local function inReach(piece)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and piece:IsDescendantOf(workspace) and (piece.Position - root.Position).Magnitude <= reachOf(piece)
end

-- Quem mostra a rachadura é Crack.client; aqui ela só decide o depósito preferido.
local function crackedBase()
	local pointer = playerGui:FindFirstChild("GalaxyCrack")
	return pointer and pointer.Value
end

local function nearestPiece()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local best, bestDistance = nil, Config.Reach
	if playerGui:GetAttribute("GalaxyPit") then
		-- Buraco Sem Fundo: o ponto fraco ao alcance vence; senão, a pedra mais perto.
		for _, shaft in ipairs(workspace.PitShafts:GetChildren()) do
			for _, rock in ipairs(shaft:GetChildren()) do
				if rock:GetAttribute("PitOwner") == player.UserId and inReach(rock) then
					local distance = (rock.Position - root.Position).Magnitude - (rock:GetAttribute("Hot") and 100 or 0)
					if distance <= bestDistance then best, bestDistance = rock, distance end
				end
			end
		end
		return best
	end
	local worlds = { workspace:FindFirstChild("TerraNova") }
	local planets = workspace:FindFirstChild("Planets")
	for _, planet in ipairs(planets and planets:GetChildren() or {}) do table.insert(worlds, planet) end
	for _, world in ipairs(worlds) do
		-- Geradores, guardião e meteoro ao alcance ganham dos depósitos: são lutas curtas.
		local site = world:FindFirstChild("MeteorSite")
		local boss = site and site:FindFirstChild("Guardian")
		if boss then
			local nearest, near
			for index = 1, Config.Guardian.Totems do
				local totem = site:FindFirstChild("Totem" .. index)
				local distance = totem and (totem.Position - root.Position).Magnitude
				if totem and inReach(totem) and (not near or distance < near) then nearest, near = totem, distance end
			end
			if nearest then return nearest end
			if inReach(boss) then return boss end
		end
		local rock = site and site:FindFirstChild("Meteor")
		if rock and inReach(rock) then return rock end
		local ores = world:FindFirstChild("OreDeposits")
		for _, folder in ipairs(ores and ores:GetChildren() or {}) do
			for _, piece in ipairs(folder:GetChildren()) do
				if piece:IsA("BasePart") and piece:GetAttribute("Mineable") then
					local distance = (piece.Position - root.Position).Magnitude
					if distance <= bestDistance then best, bestDistance = piece, distance end
				end
			end
		end
	end
	-- Rachadura acesa ao alcance vale mais que o depósito mais perto.
	local crack = crackedBase()
	if best and crack and inReach(crack) then return crack end
	return best
end

-- Segurar para minerar: enquanto o botão do mouse, o dedo, o R2 ou o botão
-- "Minerar" continuar apertado, o golpe se repete no ritmo do jogo. O servidor
-- valida cada golpe como um clique comum. Segurar no vazio não treina sozinho.
local held -- { Kind = "mouse" | "touch" | "gamepad" | "button", Position }
local nextHold = 0
local function hold(kind, position)
	held = { Kind = kind, Position = position }
	nextHold = os.clock() + Config.HitInterval
end
local function release(kind)
	if held and (not kind or held.Kind == kind) then held = nil end
end
local function repeatHold()
	local now = os.clock()
	if not held or now < nextHold then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() or playerGui:GetAttribute("GalaxyMenuOpen") then
		held = nil
		return
	end
	nextHold = math.max(nextHold + Config.HitInterval, now + Config.HitInterval / 2)
	if held.Kind == "button" then
		if activePiece and activePiece:IsDescendantOf(workspace) then requestAction("HitOnly", activePiece) end
		return
	end
	local position = held.Position
	if held.Kind == "mouse" then
		position = UserInputService:GetMouseLocation()
	elseif held.Kind == "gamepad" then
		position = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize / 2
	end
	local piece = position and findTarget(position, held.Kind == "touch")
	if piece then
		selectPiece(piece)
		requestAction("Hit", piece)
	end
end

local function pressButton()
	if activePiece and activePiece:IsDescendantOf(workspace) then
		requestAction("HitOnly", activePiece)
	else
		say("Toque em um depósito primeiro.")
		messageUntil = os.clock() + 1.5
	end
end
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
touchButton.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	pressButton()
	hold("button")
end)
touchButton.InputEnded:Connect(function(input)
	if isPress(input) then release("button") end
end)
touchButton.Activated:Connect(pressButton) -- controle/teclado; o toque já bateu ao encostar

-- Seleção local a 10 Hz: mirar em um depósito não envia mensagens pela rede.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	repeatHold()
	elapsed += dt
	if elapsed < 0.1 then
		return
	end
	elapsed = 0
	panel.Visible = activeBase ~= nil or messageShowing()
	local inputType = UserInputService:GetLastInputType()
	if playerGui:GetAttribute("GalaxyMenuOpen") then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
		selectPiece(nil)
		return
	end
	if crosshair.Visible then
		local camera = workspace.CurrentCamera
		if camera then
			local inset = GuiService:GetGuiInset()
			crosshair.Position = UDim2.fromOffset(camera.ViewportSize.X / 2 - inset.X, camera.ViewportSize.Y / 2 - inset.Y)
			selectPiece(findTarget(camera.ViewportSize / 2))
		end
	elseif inputType == Enum.UserInputType.MouseMovement or inputType == Enum.UserInputType.MouseButton1 then
		selectPiece(findTarget(UserInputService:GetMouseLocation()))
	elseif playerGui:GetAttribute("GalaxyShopOpen") then
		return
	elseif activePiece and inReach(activePiece) and not (eventTarget and eventTarget.Event == "Guardian" and activePiece:GetAttribute("Phase") == "shield") then
		selectPiece(activePiece)
	else
		-- No toque não há mouse para mirar: vale o depósito mais perto ao alcance.
		selectPiece(inputType == Enum.UserInputType.Touch and nearestPiece() or nil)
	end
end)

player.CharacterAdded:Connect(function()
	release()
	selectPiece(nil)
	-- Resistência e inventário do servidor são preservados após renascer.
end)

-- Camadas só visuais que nunca devem bloquear a mineração.
local passThrough = { GalaxyVignette = true, GalaxyCelebration = true, GalaxyLoading = true, GalaxyProgressStage = true, GalaxyZone = true }
local function overHud(position, fromTouch)
	local point = fromTouch and position or position - GuiService:GetGuiInset()
	for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(point.X, point.Y)) do
		local layer = object:FindFirstAncestorWhichIsA("LayerCollector")
		local decorative = layer and passThrough[layer.Name]
		-- Só botões e painéis com fundo visível bloqueiam o clique no mundo; textos e
		-- ícones soltos (números de dano, títulos de área, avisos) deixam passar.
		local blocks = (object:IsA("GuiButton") or object.BackgroundTransparency < 0.95)
			and not object:GetAttribute("ClickThrough") -- etiquetas só de leitura
		if not decorative and blocks and object ~= crosshair and not object:IsDescendantOf(crosshair) then
			return true
		end
	end
	return false
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()
		or playerGui:GetAttribute("GalaxyMenuOpen") then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local position = UserInputService:GetMouseLocation()
		if not overHud(position) then
			mine(position)
			hold("mouse")
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		local camera = workspace.CurrentCamera
		if camera and not GuiService.SelectedObject then
			mine(camera.ViewportSize / 2)
			hold("gamepad")
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		release("mouse")
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		release("gamepad")
	end
end)
UserInputService.WindowFocusReleased:Connect(function() release() end)
-- TouchTap evita minerar ao arrastar a câmera ou usar o controle de movimento.
UserInputService.TouchTap:Connect(function(positions, processed)
	if not processed and #positions == 1 and not GuiService.MenuIsOpen and not overHud(positions[1], true)
		and not playerGui:GetAttribute("GalaxyMenuOpen") then
		mine(positions[1], true)
	end
end)
-- Dedo parado sobre o minério: o Roblox avisa ao segurar e de novo ao soltar.
UserInputService.TouchLongPress:Connect(function(positions, state, processed)
	if state == Enum.UserInputState.Begin then
		if not processed and #positions == 1 and not GuiService.MenuIsOpen and not overHud(positions[1], true)
			and not playerGui:GetAttribute("GalaxyMenuOpen") and findTarget(positions[1], true) then
			mine(positions[1], true)
			hold("touch", positions[1])
		end
	elseif state == Enum.UserInputState.Change then
		if held and held.Kind == "touch" and positions[1] then held.Position = positions[1] end
	else
		release("touch")
	end
end)

local lastPickup
remote.OnClientEvent:Connect(function(result)
	if result.Name and result.Target then
		-- Uma resposta atrasada não altera a barra de outro depósito selecionado.
		remainingByBase[result.Target] = result.Remaining == 0 and result.Maximum or result.Remaining
		local turnedGold = result.Gold == true and not goldBases[result.Target]
		local goldChanged = (result.Gold == true) ~= (goldBases[result.Target] == true)
		local event = result.Meteor or result.Guardian or result.Pit
		if not event then
			goldBases[result.Target] = result.Gold == true or nil
			if result.Gold then
				goldPointer.Value = result.Target
			elseif goldPointer.Value == result.Target then
				goldPointer.Value = nil
			end
			if goldChanged and activeBase == result.Target and activePiece then setTitle(definitionOf(activePiece), activePiece) end
		end
		if turnedGold then
			result.Message = "Veio dourado! Quebre para ganhar " .. Config.GoldVein.ValueFactor .. " vezes mais."
		end
		if activeBase == result.Target then
			local ready = remainingByBase[result.Target]
			setBar(event and result.Remaining or ready, result.Maximum)
			flashOutline()
		end
		local target = result.Target
		if target and target.Parent then
			-- Fragmentos no impacto; mais intensos ao quebrar o minério.
			local burst = Instance.new("ParticleEmitter")
			burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			burst.Color = ColorSequence.new(target.Color)
			burst.LightEmission = 0.8
			burst.Lifetime = NumberRange.new(0.3, 0.6)
			burst.Speed = NumberRange.new(8, 16)
			burst.SpreadAngle = Vector2.new(180, 180)
			burst.Size = NumberSequence.new(result.Remaining == 0 and 0.9 or 0.4, 0)
			burst.Rate = 0
			burst.Parent = target
			burst:Emit(result.Remaining == 0 and 30 or 8)
			Debris:AddItem(burst, 1)
		end
		local broke = result.Remaining == 0
		-- Arte do minério treme/renasce e a ferramenta balança (só visual).
		bumpCombo()
		local oreHit = playerGui:FindFirstChild("GalaxyOreHit")
		if oreHit then oreHit:Fire(result.Target, broke, result.Gold == true) end
		playerGui:SetAttribute("GalaxySwing", os.clock())
		if broke then
			Sound.play("smash", 1.25)
		elseif result.Critical or result.SixSeven then
			Sound.play("crit", result.SixSeven and 1.2 or 1)
		else
			Sound.play("hit", 0.9 + math.random() * 0.25)
		end
		local showDamage = not playerGui:GetAttribute("GalaxyHideDamage")
		if target and target.Parent and (broke or showDamage) then
			-- Números empilhados com leve desvio lateral; a quebra ganha destaque.
			local popup = Instance.new("BillboardGui")
			popup.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			popup.Name = "MiningFeedback"
			popup.Adornee = target
			if result.Pit then
				-- A pedra do Buraco some ao quebrar: o número fica preso ao lugar dela.
				local spot = Instance.new("Part")
				spot.Name = "PitFeedback"
				spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
				spot.Transparency = 1
				spot.Size = Vector3.one
				spot.CFrame = target.CFrame
				spot.Parent = workspace
				Debris:AddItem(spot, 1.2)
				popup.Adornee = spot
			end
			popup.Size = UDim2.fromOffset(280, 52)
			if broke then
				-- Um letreiro de coleta por vez: o novo toma o lugar do anterior.
				if lastPickup and lastPickup.Parent then lastPickup:Destroy() end
				lastPickup = popup
			end
			local drift = broke and 0 or (math.random() - 0.5) * 3
			popup.StudsOffsetWorldSpace = Vector3.new(drift, broke and 3 or 4, 0)
			popup.MaxDistance = 60
			popup.AlwaysOnTop = true
			popup.Parent = gui
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			-- Dano em fonte de instrumento; a quebra em letreiro mostarda. Contorno tinta.
			text.Font = broke and Theme.Font.Label or MONO
			text.TextSize = broke and 24 or 18
			text.TextStrokeTransparency = 0
			text.TextStrokeColor3 = P.Shadow
			text.TextColor3 = broke and P.Mustard or (result.Cracked or result.Critical or result.SixSeven) and P.Orange or result.Spot and P.Mustard or P.Chalk
			text.Text = result.GoldCredits and ("+" .. Theme.compact(result.GoldCredits) .. " Cr")
				or result.Meteor and broke and "Meteoro quebrado!"
				or result.Totem and (broke and "Gerador quebrado!" or result.Remaining .. " de " .. result.Maximum)
				or result.Guardian and broke and "Derrubado!"
				or result.Pit and broke and "Quebrou!"
				or result.SixSeven and "67!"
				or broke and ("+1 " .. result.Name) or ("-" .. Theme.compact(result.Damage) .. ((result.Cracked or result.Critical or result.Spot) and "!" or ""))
			text.Parent = popup
			local pop = Instance.new("UIScale")
			pop.Parent = text
			if not playerGui:GetAttribute("GalaxyReduceMotion") then
				pop.Scale = 1.2
				TweenService:Create(pop, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(popup, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					StudsOffsetWorldSpace = Vector3.new(drift, broke and 5 or 6.5, 0),
				}):Play()
				TweenService:Create(text, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), {
					TextTransparency = 1, TextStrokeTransparency = 1,
				}):Play()
			end
			Debris:AddItem(popup, 0.9)
		end
		hitsGiven += 1
		-- Golpe comum já se vê na barra e no minério; só fala quando há novidade.
		if not event and not turnedGold then
			if os.clock() > messageUntil then say("") end
			panel.Visible = true
			return
		end
	end
	say(result.Message)
	messageUntil = os.clock() + 1.5
	panel.Visible = true
end)
