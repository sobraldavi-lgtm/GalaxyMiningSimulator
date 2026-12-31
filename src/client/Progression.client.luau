-- Progressão na tela: barra de XP e nível, Fragmentos, rastreador de missão,
-- falas de ORBI, celebrações de nível/missão, aviso de modo de teste e a
-- janela do Hangar (Orion Scout, carta de rotas e viagens). Só apresentação.
-- Identidade "Companhia de Mineração Orion": chapas opacas, etiquetas,
-- números em fonte de instrumento e nada de brilho permanente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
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

-- Etiqueta curta ou carimbo: fundo chapado (ou vazado) e contorno.
local function tag(parent, value, size, background, color, font)
	local label = text(parent, value, size, color or P.Ink, font or MONO)
	label.TextWrapped = false
	if background then
		label.BackgroundTransparency = 0
		label.BackgroundColor3 = background
	end
	label.BorderSizePixel = 0
	Theme.round(label, 2)
	edge(label, background and P.Shadow or (color or P.Ink), background and 1 or 2)
	return label
end

local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyProgress"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local stage = Instance.new("ScreenGui")
stage.Name = "GalaxyProgressStage"
stage.ResetOnSpawn = false
stage.DisplayOrder = 31
stage.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
stage.Parent = playerGui

-- Esconde a camada de HUD quando um menu está aberto (como a mineração).
local function syncVisibility()
	gui.Enabled = not playerGui:GetAttribute("GalaxyMenuOpen")
end
playerGui:GetAttributeChangedSignal("GalaxyMenuOpen"):Connect(syncVisibility)
syncVisibility()

-- ---------- Barra de XP ----------
local xpBar = Instance.new("Frame")
xpBar.Name = "Experience"
xpBar.AnchorPoint = Vector2.new(0.5, 0)
local xpEdge = plate(xpBar, P.Graphite, 4)
xpBar.Parent = gui
local xpLimit = Instance.new("UISizeConstraint")
xpLimit.MaxSize = Vector2.new(440, 30)
xpLimit.Parent = xpBar
-- Plaqueta de nível: chapa laranja com número de instrumento.
local levelBadge = Instance.new("Frame")
levelBadge.Name = "LevelPlate"
levelBadge.AnchorPoint = Vector2.new(0, 0.5)
levelBadge.Position = UDim2.new(0, -12, 0.5, 0)
levelBadge.Size = UDim2.fromOffset(40, 30)
levelBadge.Rotation = -2
levelBadge.ZIndex = 4
plate(levelBadge, P.Orange, 3)
levelBadge.Parent = xpBar
local levelNumber = text(levelBadge, "1", 18, P.Ink, MONO)
levelNumber.Size = UDim2.fromScale(1, 1)
levelNumber.ZIndex = 5
Theme.fitText(levelNumber, 18, 9)
local xpTrack = Instance.new("Frame")
xpTrack.Position = UDim2.fromOffset(32, 6)
xpTrack.Size = UDim2.new(1, -112, 1, -12)
xpTrack.Parent = xpBar
local xpFill = Instance.new("Frame")
xpFill.BackgroundColor3 = P.Teal
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.Parent = xpTrack
Theme.meter(xpTrack, xpFill)
local xpText = text(xpTrack, "", 11, P.Chalk, MONO)
xpText.Size = UDim2.fromScale(1, 1)
xpText.ZIndex = 3
xpText.TextStrokeColor3 = P.Shadow
xpText.TextStrokeTransparency = 0.4
local fragments = text(xpBar, "0 frag.", 13, P.Chalk, MONO)
fragments.AnchorPoint = Vector2.new(1, 0.5)
fragments.Position = UDim2.new(1, -10, 0.5, 0)
fragments.Size = UDim2.fromOffset(70, 20)
fragments.TextXAlignment = Enum.TextXAlignment.Right
Theme.fitText(fragments, 14, 9)
-- Tela larga: só a plaqueta e uma linha fina; os números aparecem com o mouse em cima.
local xpHover = false
local function xpDetails()
	xpText.Visible = xpHover or xpBar.BackgroundTransparency == 0
end
xpBar.MouseEnter:Connect(function() xpHover = true xpDetails() end)
xpBar.MouseLeave:Connect(function() xpHover = false xpDetails() end)

-- ---------- Rastreador de missão ----------
local tracker = Instance.new("TextButton")
tracker.Name = "MissionTracker"
tracker.Text = ""
tracker.AutoButtonColor = false
plate(tracker, P.Graphite, 4)
tracker.Visible = false
tracker.Parent = gui
local trackerBadgeHolder = Instance.new("Frame")
trackerBadgeHolder.BackgroundTransparency = 1
trackerBadgeHolder.Size = UDim2.fromOffset(48, 48)
trackerBadgeHolder.Parent = tracker
-- Uma linha só: o que fazer agora. Nome e número da missão ficam na janela Missões.
local trackerGoal = text(tracker, "", 15, P.Chalk)
trackerGoal.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(trackerGoal, 15, 9)
local trackerTrack = Instance.new("Frame")
trackerTrack.Parent = tracker
local trackerFill = Instance.new("Frame")
trackerFill.BackgroundColor3 = P.Teal
trackerFill.Size = UDim2.fromScale(0, 1)
trackerFill.Parent = trackerTrack
Theme.meter(trackerTrack, trackerFill)
local trackerCount = text(trackerTrack, "", 11, P.Chalk, MONO)
trackerCount.TextStrokeColor3 = P.Shadow
trackerCount.TextStrokeTransparency = 0.4
trackerCount.Size = UDim2.fromScale(1, 1)
trackerCount.ZIndex = 3
local trackerBadgeKey
-- Tocar no rastreador abre a lista de missões, ou a aba do Céu em que esta se resolve.
local SKY_TABS = { Sky = "Constelações", Expedition = "Expedições", Pot = "Diário" }
local trackerTab
tracker.Activated:Connect(function()
	Sound.play("click")
	if trackerTab then
		playerGui:SetAttribute("GalaxySkyRequest", trackerTab .. "#" .. os.clock())
	else
		playerGui:SetAttribute("GalaxyMenuRequest", "Missões#" .. os.clock())
	end
end)

-- ---------- Aviso de modo de teste (sem DataStore) ----------
local testChip = tag(gui, "Teste: não salva", 11, P.Mustard, P.Ink, Theme.Font.Label)
testChip.AnchorPoint = Vector2.new(1, 1)
testChip.Position = UDim2.new(1, -10, 1, -10)
testChip.Size = UDim2.fromOffset(118, 20)
testChip.Visible = false
testChip:SetAttribute("ClickThrough", true) -- não bloqueia o golpe no mundo

-- ---------- Falas de ORBI ----------
local dialog = Instance.new("TextButton")
dialog.Name = "OrbiDialog"
dialog.Text = ""
dialog.AutoButtonColor = false
dialog.AnchorPoint = Vector2.new(0, 1)
dialog.Visible = false
-- Rádio/caderneta: folha osso com faixa de rádio grafite e texto tinta.
plate(dialog, P.Bone, 4)
dialog.Parent = gui
local dialogScale = Instance.new("UIScale")
dialogScale.Parent = dialog
local dialogBand = Instance.new("Frame")
dialogBand.Name = "RadioBand"
dialogBand.Size = UDim2.new(1, 0, 0, 20)
dialogBand.BackgroundColor3 = P.Graphite
dialogBand.BorderSizePixel = 0
dialogBand.ZIndex = 2
Theme.round(dialogBand, 4)
dialogBand.Parent = dialog
local orbiBadge
local function setSpeaker(icon, color)
	if orbiBadge then orbiBadge:Destroy() end
	orbiBadge = Theme.badge(dialog, icon, color, 52)
	orbiBadge.AnchorPoint = Vector2.new(0, 0.5)
	orbiBadge.Position = UDim2.new(0, -10, 0.5, 4)
	orbiBadge.ZIndex = 4
end
setSpeaker("robot", P.Teal)
local dialogName = text(dialog, "ORBI  rádio 3", 12, P.Chalk, MONO)
dialogName.TextXAlignment = Enum.TextXAlignment.Left
dialogName.Position = UDim2.fromOffset(52, 1)
dialogName.Size = UDim2.new(1, -62, 0, 18)
dialogName.ZIndex = 3
local dialogText = text(dialog, "", 14, P.Ink, Theme.Font.Body)
dialogText.TextXAlignment = Enum.TextXAlignment.Left
dialogText.TextYAlignment = Enum.TextYAlignment.Top
dialogText.Position = UDim2.fromOffset(52, 26)
dialogText.Size = UDim2.new(1, -62, 1, -32)
Theme.fitText(dialogText, 14, 9)
local dialogToken = 0

local function hideDialog()
	if not dialog.Visible then return end
	if Theme.reducedMotion(dialog) then
		dialog.Visible = false
		return
	end
	local tween = TweenService:Create(dialogScale, Theme.Motion.Exit, { Scale = 0 })
	tween.Completed:Once(function() dialog.Visible = false end)
	tween:Play()
end
dialog.Activated:Connect(hideDialog)
-- No celular o rádio sai da frente da gaveta de menus e dos botões do mundo.
playerGui:GetAttributeChangedSignal("GalaxyDrawerOpen"):Connect(function()
	if playerGui:GetAttribute("GalaxyDrawerOpen") then hideDialog() end
end)
game:GetService("ProximityPromptService").PromptShown:Connect(function()
	if gui.AbsoluteSize.X < 900 or gui.AbsoluteSize.Y < 520 then hideDialog() end
end)

-- Texto aparece letra a letra (máquina de escrever), como uma transmissão.
local heldLine -- fala que chegou no meio de uma luta: espera a barra do guardião sair
-- grandma = quem fala é a Vó, pelo telefone.
local function say(text, grandma)
	if playerGui:GetAttribute("GalaxyBossBar") then
		heldLine = { text, grandma }
		return
	end
	dialogToken += 1
	if dialog:GetAttribute("Grandma") ~= (grandma or nil) then
		dialog:SetAttribute("Grandma", grandma or nil)
		dialogName.Text = grandma and "VÓ ÓRBITA  telefone" or "ORBI  rádio 3"
		setSpeaker(grandma and "scarf" or "robot", grandma and P.Brick or P.Teal)
	end
	local token = dialogToken
	dialog.Visible = true
	dialogScale.Scale = 1
	Theme.pop(dialog, 0.1)
	Sound.play(grandma and "phone" or "open", grandma and 1 or 1.3)
	if Theme.reducedMotion(dialog) then
		dialogText.Text = text
	else
		dialogText.Text = ""
		task.spawn(function()
			-- Avança por caractere UTF-8 completo (acentos não quebram).
			local shown = {}
			for _, code in utf8.codes(text) do
				if token ~= dialogToken then return end
				table.insert(shown, utf8.char(code))
				dialogText.Text = table.concat(shown)
				task.wait(0.018)
			end
		end)
	end
	task.delay(8, function()
		if token == dialogToken then hideDialog() end
	end)
end

playerGui:GetAttributeChangedSignal("GalaxyBossBar"):Connect(function()
	if playerGui:GetAttribute("GalaxyBossBar") then
		hideDialog()
		return
	end
	local line, token = heldLine, dialogToken
	heldLine = nil
	-- Só se nada mais novo tiver sido dito nesse meio-tempo.
	if line then task.delay(2.5, function() if token == dialogToken then say(line[1], line[2]) end end) end
end)

-- ---------- Celebrações (fila para não sobrepor) ----------
local queue = {}
local showing = false

local BUSY = { "GalaxyHatching", "GalaxyMenuOpen", "GalaxyShopOpen", "GalaxyHangarOpen" }
local function showNext()
	-- Um cartão por vez, e nunca por cima da revelação de um pet ou de uma janela.
	if showing or #queue == 0 then return end
	for _, name in ipairs(BUSY) do
		if playerGui:GetAttribute(name) then return end
	end
	showing = true
	local item = table.remove(queue, 1)
	Sound.play("reward", item.Pitch or 1.2)
	if item.Confetti then Theme.confetti(stage, item.Confetti) end
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.46)
	holder.Size = UDim2.fromOffset(440, 220)
	holder.BackgroundTransparency = 1
	holder.Parent = stage
	-- Em telas pequenas o cartão encolhe: não pode esconder o jogo.
	local full = (stage.AbsoluteSize.Y < 520 or stage.AbsoluteSize.X < 480) and 0.7 or 1
	local scale = Instance.new("UIScale")
	scale.Scale = full
	scale.Parent = holder
	-- Ficha carimbada: ícone/plaqueta em cima e folha osso com o registro.
	if item.BadgeText then
		local levelPlate = Instance.new("Frame")
		levelPlate.AnchorPoint = Vector2.new(0.5, 0.5)
		levelPlate.Position = UDim2.fromScale(0.5, 0.3)
		levelPlate.Size = UDim2.fromOffset(96, 72)
		levelPlate.Rotation = -3
		levelPlate.ZIndex = 3
		plate(levelPlate, item.Color, 4)
		levelPlate.Parent = holder
		local number = text(levelPlate, item.BadgeText, 44, P.Ink, MONO)
		number.Size = UDim2.fromScale(1, 1)
		number.ZIndex = 4
		Theme.fitText(number, 44, 16)
	else
		local badge = Theme.badge(holder, item.Icon, item.Color, 84)
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.5, 0.3)
		badge.ZIndex = 3
	end
	local sheet = Instance.new("Frame")
	sheet.AnchorPoint = Vector2.new(0.5, 0)
	sheet.Position = UDim2.new(0.5, 0, 0.3, 46)
	sheet.Size = UDim2.fromOffset(380, 84)
	sheet.Rotation = 1.5
	sheet.ZIndex = 4
	plate(sheet, P.Bone, 4)
	sheet.Parent = holder
	local headline = text(sheet, item.Title, 32, P.Ink)
	headline.Position = UDim2.fromOffset(12, 6)
	headline.Size = UDim2.new(1, -24, 0, 40)
	headline.ZIndex = 5
	Theme.fitText(headline, 32, 14)
	local detail = text(sheet, item.Detail, 16, P.Graphite, MONO)
	detail.Position = UDim2.fromOffset(12, 48)
	detail.Size = UDim2.new(1, -24, 0, 26)
	detail.ZIndex = 5
	Theme.fitText(detail, 16, 9)
	if not Theme.reducedMotion(holder) then
		scale.Scale = full * 0.7
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = full }):Play()
	end
	task.delay(2.6, function()
		local function finish()
			holder:Destroy()
			showing = false
			showNext()
		end
		if Theme.reducedMotion(holder) then
			finish()
			return
		end
		local out = TweenService:Create(scale, Theme.Motion.Exit, { Scale = 0 })
		out.Completed:Once(finish)
		out:Play()
	end)
end

local function celebrate(item)
	table.insert(queue, item)
	-- Espera um passo: a revelação do mesmo pacote do servidor marca a tela antes.
	task.delay(0.1, showNext)
end
for _, name in ipairs(BUSY) do
	playerGui:GetAttributeChangedSignal(name):Connect(function() task.delay(0.1, showNext) end)
end

-- ---------- Layout ----------
local wideLayout = true
local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	wideLayout = wide
	-- Celular deitado (estreito mas largo o bastante): nível e missão no canto
	-- direito, instrumentos no esquerdo; o meio da tela fica para o jogo.
	local split = not wide and size.X >= 560
	-- Tela larga: uma linha logo abaixo dos instrumentos, sem chapa atrás.
	xpBar.Position = wide and UDim2.fromOffset(210, 64) or split and UDim2.new(0.75, 4, 0, 6)
		or UDim2.new(0.5, 40, 0, 72)
	xpBar.Size = wide and UDim2.fromOffset(396, 20) or split and UDim2.new(0.5, -40, 0, 28) or UDim2.new(1, -116, 0, 28)
	xpBar.BackgroundTransparency = wide and 1 or 0
	xpEdge.Enabled = not wide
	fragments.Visible = not wide -- na larga, o saldo fica na aba Fragmentos da loja
	levelBadge.Position = UDim2.new(0, wide and 0 or -12, 0.5, 0)
	levelBadge.Size = wide and UDim2.fromOffset(34, 20) or UDim2.fromOffset(40, 30)
	xpTrack.AnchorPoint = Vector2.new(0, 0.5)
	xpTrack.Position = UDim2.new(0, wide and 40 or 32, 0.5, 0)
	xpTrack.Size = wide and UDim2.new(1, -40, 0, 12) or UDim2.new(1, -112, 1, -12)
	xpDetails()
	tracker.AnchorPoint = (wide or split) and Vector2.new(1, 0) or Vector2.new(0.5, 0)
	tracker.Position = wide and UDim2.new(1, -14, 0, 8) or split and UDim2.new(1, -10, 0, 40)
		or UDim2.new(0.5, 34, 0, 106)
	tracker.Size = wide and UDim2.fromOffset(250, 58) or split and UDim2.new(0.36, 0, 0, 50)
		or UDim2.new(1, -92, 0, 50)
	local trackerLimit = tracker:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", tracker)
	trackerLimit.MaxSize = Vector2.new(wide and 250 or 420, 58)
	-- Canto inferior livre para o botão Minerar no celular.
	testChip.AnchorPoint = wide and Vector2.zero or split and Vector2.zero or Vector2.new(0, 1)
	testChip.Position = wide and UDim2.fromOffset(418, 10) or split and UDim2.fromOffset(8, 124) or UDim2.new(0, 12, 1, -92)
	trackerBadgeHolder.Position = wide and UDim2.fromOffset(5, 5) or UDim2.fromOffset(6, 1)
	local left = wide and 60 or 58
	trackerGoal.Position = UDim2.fromOffset(left, 3)
	trackerGoal.Size = UDim2.new(1, -(left + 10), 0, wide and 30 or 23)
	trackerTrack.Position = UDim2.fromOffset(left, wide and 36 or 28)
	trackerTrack.Size = UDim2.new(1, -(left + 12), 0, 14)
	-- Canto inferior esquerdo, abaixo das teclas: longe do minério e do personagem.
	dialog.Position = wide and UDim2.new(0, 24, 1, -14) or split and UDim2.new(0.2, 0, 1, -92) or UDim2.new(0, 26, 1, -170)
	dialog.Size = wide and UDim2.fromOffset(340, 92) or split and UDim2.new(0.5, 0, 0, 72) or UDim2.new(1, -40, 0, 84)
	local dialogLimit = dialog:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", dialog)
	dialogLimit.MaxSize = Vector2.new(420, 92)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- ---------- Estado ----------
local lastMission
local cargoFull = false

local testMode = false
local function updateChip()
	testChip.Visible = testMode and not playerGui:GetAttribute("GalaxyDrawerOpen") and not playerGui:GetAttribute("GalaxyBossBar")
end
playerGui:GetAttributeChangedSignal("GalaxyDrawerOpen"):Connect(updateChip)
playerGui:GetAttributeChangedSignal("GalaxyBossBar"):Connect(updateChip)

-- Celular em pé: o menu aberto passa por baixo do rastreador, então ele sai da frente.
local trackerWanted = false
local function updateTracker()
	tracker.Visible = trackerWanted and not (gui.AbsoluteSize.X < 500 and playerGui:GetAttribute("GalaxyDrawerOpen"))
end
playerGui:GetAttributeChangedSignal("GalaxyDrawerOpen"):Connect(updateTracker)

-- Com um pedido da Vó aberto, o rastreador reveza entre ele e a missão.
local potTurn, lastState = false, nil
local function drawTracker(s)
	lastState = s
	-- Rastreador de missão (some com a mochila cheia em telas estreitas)
	cargoFull = s.Full == true
	local mission = Config.Missions[s.MissionIndex]
	-- Depois da campanha, o rastreador mostra o contrato mais perto de terminar.
	local item, have, wait = ArtStyle.potRequest(s)
	local request = item and wait == 0 and (potTurn or not mission or mission.Kind == "Pot")
	if request then mission = nil end
	local contract
	if not mission and not request and s.Contracts then
		for _, candidate in ipairs(s.Contracts) do
			if not contract or candidate.Progress / candidate.Count > contract.Progress / contract.Count then
				contract = candidate
			end
		end
	end
	trackerWanted = (mission ~= nil or contract ~= nil or request) and (wideLayout or not cargoFull)
	updateTracker()
	trackerTab = request and "Diário" or mission and SKY_TABS[mission.Kind]
	if request then
		local ore = Config.Ores[item.Ore]
		trackerGoal.Text = "Vó: minere " .. ore.Name .. " em " .. ArtStyle.oreWorld(item.Ore)
		trackerCount.Text = have .. "/" .. item.Count
		Theme.tween(trackerFill, Theme.Motion.Enter, { Size = UDim2.fromScale(math.clamp(have / item.Count, 0, 1), 1) })
		local key = "pot" .. item.Ore
		if trackerBadgeKey ~= key then
			trackerBadgeKey = key
			trackerBadgeHolder:ClearAllChildren()
			Theme.badge(trackerBadgeHolder, "pot", P.Brick, 48)
			Theme.pop(tracker, 0.08)
		end
	end
	if contract then
		local label, icon, color = ArtStyle.contract(contract)
		trackerGoal.Text = label
		trackerCount.Text = Theme.compact(contract.Progress) .. "/" .. Theme.compact(contract.Count)
		Theme.tween(trackerFill, Theme.Motion.Enter, { Size = UDim2.fromScale(math.clamp(contract.Progress / contract.Count, 0, 1), 1) })
		local key = "contract" .. contract.Kind .. tostring(contract.Target) .. contract.Count
		if trackerBadgeKey ~= key then
			trackerBadgeKey = key
			trackerBadgeHolder:ClearAllChildren()
			Theme.badge(trackerBadgeHolder, icon, color, 48)
			Theme.pop(tracker, 0.08)
		end
	end
	if mission then
		trackerGoal.Text = mission.Kind == "Pot" and wait and wait > 0 and "A Vó liga de novo daqui a pouco" or mission.Goal
		local current, goal, progressText = ArtStyle.missionProgress(mission, s)
		trackerCount.Text = progressText
		Theme.tween(trackerFill, Theme.Motion.Enter, { Size = UDim2.fromScale(math.clamp(current / goal, 0, 1), 1) })
		if trackerBadgeKey ~= mission.Id then
			trackerBadgeKey = mission.Id
			trackerBadgeHolder:ClearAllChildren()
			Theme.badge(trackerBadgeHolder, ArtStyle.missionIcon(mission.Kind), P.Teal, 48)
			Theme.pop(tracker, 0.08)
		end
	end
end
task.spawn(function()
	while true do
		task.wait(potTurn and 6 or 9)
		local item, _, wait = ArtStyle.potRequest(lastState)
		local mission = lastState and Config.Missions[lastState.MissionIndex]
		local both = item ~= nil and wait == 0 and mission ~= nil and mission.Kind ~= "Pot"
		if both or potTurn then
			potTurn = both and not potTurn
			drawTracker(lastState)
		end
	end
end)

ClientState.Subscribe(function(s)
	-- Barra de XP
	local span = math.max(s.NextLevelXp - s.LevelFloorXp, 1)
	local ratio = math.clamp((s.Xp - s.LevelFloorXp) / span, 0, 1)
	Theme.tween(xpFill, Theme.Motion.Enter, { Size = UDim2.fromScale(ratio, 1) })
	levelNumber.Text = tostring(s.Level)
	xpText.Text = string.format("Nível %d   %s/%s XP", s.Level, Theme.format(s.Xp - s.LevelFloorXp), Theme.format(span))
	fragments.Text = Theme.format(s.Fragments) .. " frag."
	testMode = s.SaveMode == "memory"
	updateChip()

	drawTracker(s)

	-- Celebrações vindas do servidor
	if s.CompletedMissions then
		for _, done in ipairs(s.CompletedMissions) do
			celebrate({
				Title = done.Contract and "Contrato cumprido" or "Missão cumprida",
				Detail = (done.Contract and "Companhia Orion" or done.Title) .. "   +" .. Theme.compact(done.Credits)
					.. " Cr   +" .. done.Fragments .. " frag.",
				Icon = done.Contract and "coin" or "star", Color = done.Contract and P.Mustard or P.Moss,
			})
		end
	end
	if s.PotDone then
		local dish = s.PotDone
		celebrate({
			Title = dish.Index == dish.Total and "Panela completa!" or "Ingrediente entregue",
			Detail = dish.Name .. "   +" .. Theme.compact(dish.Credits) .. " Cr   " .. dish.Index .. "/" .. dish.Total,
			Icon = "pot", Color = P.Brick, Confetti = dish.Index == dish.Total and 60 or nil, Pitch = 1.1,
		})
		for _, id in ipairs(dish.Hats) do
			for _, hat in ipairs(Config.Hats) do
				if hat.Id == id then celebrate({ Title = "Chapéu novo", Detail = hat.Name .. ". Troque na janela do desafio do dia.", Icon = "hat", Color = Color3.fromHex(hat.Color) }) end
			end
		end
		playerGui:SetAttribute("GalaxyPotGuide", nil)
	end
	if s.PotCall then
		-- Ligação nova: nunca no meio da descida, da abertura ou de outra fala.
		local item = ArtStyle.potRequest(s)
		if item then
			task.delay(1.2, function()
				while playerGui:GetAttribute("GalaxyCutscene") or playerGui:GetAttribute("GalaxyPit") or dialog.Visible do task.wait(0.5) end
				say(item.Say, true)
			end)
		end
	end
	if s.Relic then
		-- Relíquia nova, relíquia que virou dourada ou só mais uma vitória.
		local guardian = ArtStyle.guardian(s.Relic.Id)
		local power = s.Relic.Gilded and Config.Guardian.GoldRelicPower or Config.Guardian.RelicPower
		task.delay(1.6, celebrate, { -- depois do "GUARDIÃO VENCIDO!"
			Title = (s.Relic.First or s.Relic.Gilded) and guardian.Relic or "Guardião vencido",
			Detail = (s.Relic.First or s.Relic.Gilded)
				and string.format("%s: +%d%% de poder para sempre", s.Relic.Gilded and "Relíquia dourada" or "Relíquia", math.round(power * 100))
				or "+" .. Theme.compact(s.Relic.Credits) .. " Cr   +" .. s.Relic.Fragments .. " frag.",
			Icon = "crown", Color = Color3.fromHex(guardian.Color), Confetti = 36, Pitch = 0.9,
		})
	end
	if s.LevelUp then
		local reward = Config.Progression.LevelRewards[s.LevelUp]
		celebrate({
			Title = "Nível " .. s.LevelUp, Detail = reward or "Promoção registrada na ficha.",
			Icon = "star", Color = P.Orange, BadgeText = tostring(s.LevelUp), Confetti = 24, Pitch = 1.4,
		})
		Theme.pop(xpBar, 0.15)
	end

	-- ORBI fala quando uma missão nova começa (e ao entrar no jogo).
	if s.MissionIndex ~= lastMission then
		local first = lastMission == nil
		lastMission = s.MissionIndex
		local mission = Config.Missions[s.MissionIndex]
		local text = mission and mission.Orbi
			or (not first and "Campanha encerrada. Bom trabalho, minerador. Os contratos seguem abertos.")
		if text then
			task.delay(first and 4 or 2.8, function()
				while playerGui:GetAttribute("GalaxyCutscene") or playerGui:GetAttribute("GalaxyTutorialOpen") do
					task.wait(0.25)
				end
				say(text)
			end)
		end
	end
end)

-- ---------- Hangar: Orion Scout, mapa galáctico e viagens ----------
-- Só apresentação: o servidor valida licença, vida, intervalo e destino da
-- viagem ("Travel") e o desbloqueio do planeta ("UnlockZone"). Os requisitos
-- mostrados aqui ("ok"/"falta") são apenas uma prévia para o jogador.
local zoneById = {}
for _, zone in ipairs(Config.Zones) do zoneById[zone.Id] = zone end

local function currentPlanetId()
	local id = player:GetAttribute("CurrentPlanet")
	if type(id) == "string" and ArtStyle.planet(id) then return id end
	return "TerraNova"
end

local function zoneIsFree(zone)
	return zone.Price == 0 and not zone.Requires
end

-- Estado de apresentação de um planeta a partir do último snapshot.
local function planetStatus(planet, s)
	local zone = planet.Zone and zoneById[planet.Zone]
	local zones = s and s.Zones or {}
	local info = {
		zone = zone,
		unlocked = zone == nil or zoneIsFree(zone) or zones[zone.Id] == true,
		current = planet.Id == currentPlanetId(),
	}
	if zone and not info.unlocked then
		local previous = zone.Requires and zoneById[zone.Requires]
		info.previous = previous
		info.previousOk = previous == nil or zoneIsFree(previous) or zones[previous.Id] == true
		info.levelOk = (s and s.Level or 1) >= zone.Level
		info.creditsOk = (s and s.Credits or 0) >= zone.Price
		info.guardian = ArtStyle.guardianInTheWay(zone, s)
		info.depth = ArtStyle.depthInTheWay(zone, s)
		info.ready = info.previousOk and info.levelOk and info.creditsOk and not info.guardian and not info.depth
	end
	return info
end

local function blockReason(info, s)
	local zone = info.zone
	if not info.previousOk and info.previous then return "Libere " .. info.previous.Name end
	if not info.levelOk then return "Nível " .. zone.Level end
	if info.guardian then return "Vença " .. info.guardian.Name end
	if info.depth then return "Desça ao andar " .. info.depth end
	if not info.creditsOk then
		return "Faltam " .. Theme.compact(zone.Price - (s and s.Credits or 0)) .. " Cr"
	end
	return "Bloqueado"
end

local hangarGui = Instance.new("ScreenGui")
hangarGui.Name = "GalaxyHangar"
hangarGui.ResetOnSpawn = false
hangarGui.DisplayOrder = 20
hangarGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hangarGui.Parent = playerGui
local hangar = Theme.window(hangarGui, "Hangar Orion", { MaxSize = Vector2.new(860, 500), Accent = P.Teal, Icon = "rocket" })
local hangarBody = hangar.Body

-- Mapa (esquerda ou topo) e lista de destinos (direita ou embaixo).
-- Carta de rotas: folha osso quadriculada, rotas pontilhadas e carimbos.
local map = Instance.new("Frame")
map.Name = "GalaxyMap"
plate(map, P.Bone, 4)
map.ClipsDescendants = true
map.Parent = hangarBody
for step = 1, 9 do
	for _, vertical in ipairs({ true, false }) do
		local line = Instance.new("Frame")
		line.BorderSizePixel = 0
		line.BackgroundColor3 = P.Dust
		line.BackgroundTransparency = step == 5 and 0.35 or 0.7
		line.Position = vertical and UDim2.fromScale(step / 10, 0) or UDim2.fromScale(0, step / 10)
		line.Size = vertical and UDim2.new(0, 1, 1, 0) or UDim2.new(1, 0, 0, 1)
		line.ZIndex = 1
		line.Parent = map
	end
end
local mapTitle = text(map, "Carta de rotas, setor Asterion", 16, P.Ink)
mapTitle.TextXAlignment = Enum.TextXAlignment.Left
mapTitle.Position = UDim2.fromOffset(12, 6)
mapTitle.Size = UDim2.new(1, -24, 0, 22)
mapTitle.ZIndex = 5
Theme.fitText(mapTitle, 16, 9)

local list = Instance.new("ScrollingFrame")
list.Name = "Destinations"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = P.Dust
list.Parent = hangarBody
local listPadding = Instance.new("UIPadding")
listPadding.PaddingTop = UDim.new(0, 4)
listPadding.PaddingBottom = UDim.new(0, 8)
listPadding.PaddingLeft = UDim.new(0, 2)
listPadding.PaddingRight = UDim.new(0, 10)
listPadding.Parent = list
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 10)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

-- Cabeçalho da lista: a nave e uma linha de status (avisos e respostas do servidor).
local shipCard = Instance.new("Frame")
shipCard.Name = "Ship"
shipCard.LayoutOrder = 0
shipCard.Size = UDim2.new(1, 0, 0, 66)
plate(shipCard, P.Charcoal, 4)
shipCard.Parent = list
local shipBadge = Theme.badge(shipCard, "rocket", P.Orange, 48)
shipBadge.AnchorPoint = Vector2.new(0, 0.5)
shipBadge.Position = UDim2.new(0, 10, 0.5, 0)
local shipName = text(shipCard, "Orion Scout", 18, P.Chalk)
shipName.TextXAlignment = Enum.TextXAlignment.Left
shipName.Position = UDim2.fromOffset(68, 8)
shipName.Size = UDim2.new(1, -78, 0, 22)
Theme.fitText(shipName, 18, 10)
local shipLine = text(shipCard, "", 12, P.Dust, Theme.Font.Body)
shipLine.TextXAlignment = Enum.TextXAlignment.Left
shipLine.Position = UDim2.fromOffset(68, 32)
shipLine.Size = UDim2.new(1, -78, 0, 28)
Theme.fitText(shipLine, 12, 8)
local SHIP_HINT = "Nave da Companhia Orion. Escolha um destino liberado e toque em Viajar."
shipLine.Text = SHIP_HINT
local flashToken = 0
local function flash(text, color)
	flashToken += 1
	local token = flashToken
	shipLine.Text = text
	shipLine.TextColor3 = color or P.Orange
	Theme.pop(shipCard, 0.05)
	task.delay(3.5, function()
		if token == flashToken then
			shipLine.Text = SHIP_HINT
			shipLine.TextColor3 = P.Dust
		end
	end)
end

-- ----- Nós do mapa -----
local planetCount = #Config.Planets
local function nodeAnchor(index)
	-- Rota em zigue-zague de baixo para cima: o último planeta fica no alto da carta.
	-- O número de colunas é o que deixa os planetas maiores nesse formato de mapa.
	-- Devolve pixels e escala.
	local sizePx = map.AbsoluteSize
	local columns, best = 2, 0
	for try = 2, math.ceil(planetCount / 2) do
		local fit = math.min(sizePx.X / (try * 96), math.max(sizePx.Y - 34, 60) / math.ceil(planetCount / try) / 122)
		if fit > best + 0.02 then columns, best = try, fit end
	end
	local rowCount = math.ceil(planetCount / columns)
	local step, column = math.floor((index - 1) / columns), (index - 1) % columns
	if step % 2 == 1 then column = columns - 1 - column end
	local pitch = math.max(sizePx.Y - 34, 60) / rowCount
	local scale = math.clamp(math.min(sizePx.X / (columns * 96), pitch / 122), 0.4, 1)
	return (column + 0.5) * sizePx.X / columns, 32 + (rowCount - 1 - step) * pitch + 38 * scale, scale
end

local nodes = {}
local paths = {}
for index = 1, planetCount - 1 do
	local path = Instance.new("Frame")
	path.Name = "Route" .. index
	path.AnchorPoint = Vector2.new(0.5, 0.5)
	path.BackgroundTransparency = 1
	path.BorderSizePixel = 0
	path.ZIndex = 2
	path:SetAttribute("RouteColor", P.Dust)
	path:SetAttribute("RouteTransparency", 0.2)
	path.Parent = map
	paths[index] = path
end
-- Rota pontilhada: traços de 6 px a cada 11 px, na cor guardada no atributo.
local function paintRoute(path)
	local color = path:GetAttribute("RouteColor") or P.Dust
	local transparency = path:GetAttribute("RouteTransparency") or 0
	for _, dash in ipairs(path:GetChildren()) do
		if dash:IsA("Frame") then
			dash.BackgroundColor3 = color
			dash.BackgroundTransparency = transparency
		end
	end
end
local function drawRoute(path, length)
	local count = math.max(1, math.floor(length / 11))
	local dashes = {}
	for _, child in ipairs(path:GetChildren()) do
		if child:IsA("Frame") then table.insert(dashes, child) end
	end
	for index = #dashes + 1, count do
		local dash = Instance.new("Frame")
		dash.BorderSizePixel = 0
		dash.ZIndex = 2
		dash.Parent = path
		dashes[index] = dash
	end
	for index, dash in ipairs(dashes) do
		dash.Visible = index <= count
		dash.Position = UDim2.fromOffset((index - 1) * 11, 0)
		dash.Size = UDim2.new(0, 6, 1, 0)
	end
	paintRoute(path)
end
local function placePaths()
	for index, path in ipairs(paths) do
		local ax, ay, scale = nodeAnchor(index)
		local bx, by = nodeAnchor(index + 1)
		-- Subida entre fileiras: a linha para antes do nome e do carimbo do planeta de cima.
		if ax == bx then by += 72 * scale end
		local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		path.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
		path.Size = UDim2.fromOffset(length, 2)
		path.Rotation = math.deg(math.atan2(by - ay, bx - ax))
		drawRoute(path, length)
	end
end

local rows = {}
local selectPlanet -- definida depois das linhas

for index, planet in ipairs(Config.Planets) do
	local color = Color3.fromHex(planet.Color)
	-- Botão transparente: tocar no planeta destaca a linha correspondente.
	local node = Instance.new("TextButton")
	node.Name = planet.Id
	node.Text = ""
	node.AutoButtonColor = false
	node.BackgroundTransparency = 1
	node.AnchorPoint = Vector2.new(0.5, 0.5)
	node.Size = UDim2.fromOffset(76, 76)
	node.ZIndex = 3
	node.Parent = map
	local nodeScale = Instance.new("UIScale")
	nodeScale.Parent = node
	-- Anel de lápis laranja marca o planeta atual (no lugar do brilho).
	local rays = Instance.new("Frame")
	rays.Name = "HereRing"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.new(1, 14, 1, 14)
	rays.BackgroundTransparency = 1
	rays.ZIndex = 2
	rays.Visible = false
	Theme.round(rays, 999)
	edge(rays, P.Orange, 3)
	rays.Parent = node
	local badge = Theme.badge(node, ArtStyle.planetIcon(planet.Id), color, 76)
	badge.ZIndex = 3
	local lock = Theme.badge(node, "lock", C.Gray, 32)
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.Position = UDim2.fromScale(0.86, 0.86)
	lock.ZIndex = 5
	local name = text(node, planet.Name, 16, P.Ink)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 1, 2)
	name.Size = UDim2.fromOffset(120, 20)
	name.ZIndex = 4
	-- Carimbo de situação (vazado, levemente torto).
	local sub = tag(node, "", 11, nil, P.Dust, Theme.Font.Label)
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.Position = UDim2.new(0.5, 0, 1, 24)
	sub.Size = UDim2.fromOffset(84, 17)
	sub.Rotation = -4
	sub.ZIndex = 4
	Theme.fitText(sub, 11, 7)
	local subStroke = sub:FindFirstChildOfClass("UIStroke")
	node.Activated:Connect(function()
		Sound.play("click", 1.1)
		if selectPlanet then selectPlanet(planet.Id) end
	end)
	nodes[planet.Id] = { node = node, scale = nodeScale, rays = rays, badge = badge, lock = lock, sub = sub,
		subStroke = subStroke, color = color }
end

local function layoutMap()
	if map.AbsoluteSize.X <= 0 then return end
	-- Nós e rótulos encolhem juntos em mapas pequenos (celular em pé).
	for index, planet in ipairs(Config.Planets) do
		local x, y, scale = nodeAnchor(index)
		nodes[planet.Id].node.Position = UDim2.fromOffset(x, y)
		nodes[planet.Id].scale.Scale = scale
	end
	placePaths()
end
map:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutMap)

-- ----- Linhas de destino -----
local confirmAt = {} -- [planetId] = os.clock() do primeiro toque (confirmação em dois toques)
local refreshHangar -- definida abaixo
local travelTo -- definida abaixo

for index, planet in ipairs(Config.Planets) do
	local color = Color3.fromHex(planet.Color)
	local row = Instance.new("Frame")
	row.Name = planet.Id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, 0, 0, 104)
	local panelStroke = plate(row, P.Graphite, 4)
	row.Parent = list
	-- Faixa lateral na cor do planeta (tinta, não luz).
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 5, 1, 0)
	stripe.BackgroundColor3 = color:Lerp(P.Graphite, 0.25)
	stripe.BorderSizePixel = 0
	stripe.Parent = row
	local badge = Theme.badge(row, ArtStyle.planetIcon(planet.Id), color, 52)
	badge.Position = UDim2.fromOffset(14, 12)
	local name = text(row, planet.Name, 18, P.Chalk)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(76, 8)
	Theme.fitText(name, 18, 10)
	local status = text(row, "", 12, P.Dust)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Position = UDim2.fromOffset(76, 30)
	Theme.fitText(status, 12, 8)
	local detail = text(row, "", 12, P.Chalk, Theme.Font.Body)
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.Position = UDim2.fromOffset(76, 50)
	Theme.fitText(detail, 12, 8)
	local button = Theme.action(row, "", P.Orange, { Size = UDim2.fromOffset(158, 46), TextSize = 15, Radius = 6 })
	button.Name = "Action"

	-- Largo: texto à esquerda e botão à direita. Estreito: botão embaixo, largura toda.
	local function apply()
		local width = row.AbsoluteSize.X
		if width <= 0 then return end
		local narrow = width < 430
		row.Size = UDim2.new(1, 0, 0, narrow and 158 or 104)
		local textWidth = narrow and -86 or -(76 + 176)
		name.Size = UDim2.new(1, textWidth, 0, 22)
		status.Size = UDim2.new(1, textWidth, 0, 16)
		detail.Size = UDim2.new(1, textWidth, 0, 44)
		if narrow then
			button.AnchorPoint = Vector2.new(0.5, 1)
			button.Position = UDim2.new(0.5, 0, 1, -8)
			button.Size = UDim2.new(1, -20, 0, 44)
		else
			button.AnchorPoint = Vector2.new(1, 0.5)
			button.Position = UDim2.new(1, -10, 0.5, 0)
			button.Size = UDim2.fromOffset(158, 46)
		end
	end
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	task.defer(apply)

	button.Activated:Connect(function()
		local s = ClientState.Get()
		if not s then return end
		local info = planetStatus(planet, s)
		if info.current then
			flash("Você já está em " .. planet.Name .. ".", P.Moss)
		elseif info.unlocked then
			travelTo(planet)
		elseif not info.ready then
			flash(planet.Name .. " bloqueado. " .. blockReason(info, s) .. ".", P.Orange)
			Theme.pop(row, 0.04)
		else
			-- Confirmação em dois toques: evita gastar Créditos sem querer.
			local now = os.clock()
			if confirmAt[planet.Id] and now - confirmAt[planet.Id] < 4 then
				confirmAt[planet.Id] = nil
				remote:FireServer("UnlockZone", info.zone.Id)
				flash("Licença solicitada.", P.Chalk)
			else
				confirmAt[planet.Id] = now
				flash("Toque de novo para pagar a licença de " .. planet.Name .. ".", P.Orange)
				task.delay(4, function()
					if confirmAt[planet.Id] == now then
						confirmAt[planet.Id] = nil
						refreshHangar()
					end
				end)
			end
			refreshHangar()
		end
	end)
	rows[planet.Id] = { planet = planet, row = row, stroke = panelStroke, status = status, detail = detail,
		button = button, color = color }
end

selectPlanet = function(id)
	local entry = rows[id]
	if not entry then return end
	local offset = entry.row.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
	list.CanvasPosition = Vector2.new(0, math.max(0, offset - 6))
	Theme.pop(entry.row, 0.05)
end

local function terraNovaText()
	local names = {}
	for _, zone in ipairs(Config.Zones) do
		if not zone.Planet then table.insert(names, zone.Name) end
	end
	return table.concat(names, ", ") .. ". Três OVNIs de pets e a Loja Orion."
end

refreshHangar = function()
	local s = ClientState.Get()
	for index, planet in ipairs(Config.Planets) do
		local entry = rows[planet.Id]
		local node = nodes[planet.Id]
		local info = planetStatus(planet, s)
		node.rays.Visible = info.current
		node.lock.Visible = not info.unlocked
		node.badge.BackgroundTransparency = info.unlocked and 0 or 0.4
		-- Carimbos da carta: AQUI (laranja), LIBERADO (musgo), BLOQUEADO (tijolo).
		local stamp, stampColor
		if info.current then
			stamp, stampColor = "AQUI", P.Orange
		elseif info.unlocked then
			stamp, stampColor = "LIBERADO", P.Moss
		else
			stamp, stampColor = "BLOQUEADO", P.Brick
		end
		node.sub.Text, node.sub.TextColor3 = stamp, stampColor
		if node.subStroke then node.subStroke.Color = stampColor end
		-- Rota em tinta cheia até o planeta liberado; a lápis até os bloqueados.
		local path = paths[index - 1]
		if path then
			path:SetAttribute("RouteColor", info.unlocked and P.Ink or P.Dust)
			path:SetAttribute("RouteTransparency", info.unlocked and 0 or 0.2)
			paintRoute(path)
		end

		local label, tint
		entry.detail.TextColor3 = P.Chalk
		if info.current then
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. ". Você está aqui.", P.Moss
			label, tint = "Você está aqui", C.Gray
		elseif info.unlocked then
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. ". Rota liberada.", P.Dust
			label, tint = "Viajar", P.Orange
		else
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. ". Rota bloqueada.", P.Dust
			if info.ready and confirmAt[planet.Id] then
				label, tint = "Confirmar " .. Theme.compact(info.zone.Price) .. " Cr", P.Mustard
			elseif info.ready then
				label, tint = "Liberar " .. Theme.compact(info.zone.Price) .. " Cr", P.Orange
			else
				label, tint = blockReason(info, s), C.Gray
			end
		end
		if info.unlocked then
			entry.detail.Text = info.zone and info.zone.Description or terraNovaText()
		else
			local zone = info.zone
			local parts = {
				"nível " .. zone.Level .. (info.levelOk and " (ok)" or " (falta)"),
				Theme.compact(zone.Price) .. " Cr" .. (info.creditsOk and " (ok)" or " (falta)"),
			}
			if info.previous then
				table.insert(parts, info.previous.Name .. (info.previousOk and " (ok)" or " (falta)"))
			end
			if zone.Guardian then
				table.insert(parts, ArtStyle.guardian(zone.Guardian).Name .. (info.guardian and " (falta vencer)" or " (vencido)"))
			end
			if zone.Depth then
				table.insert(parts, "andar " .. zone.Depth .. " do Buraco" .. (info.depth and " (falta)" or " (ok)"))
			end
			entry.detail.Text = "Exige " .. table.concat(parts, ", ") .. "."
			entry.detail.TextColor3 = info.ready and P.Moss or P.Dust
		end
		entry.stroke.Color = info.current and P.Moss or P.Shadow
		entry.stroke.Thickness = info.current and 2 or 1
		Theme.setText(entry.button, label)
		Theme.setTint(entry.button, tint)
	end
end

local function layoutHangar()
	local size = hangarBody.AbsoluteSize
	if size.X <= 0 then return end
	if size.X < 620 then
		-- Celular em pé: mapa compacto em cima, destinos embaixo.
		local mapHeight = math.clamp(math.floor(size.Y * 0.36), 130, 200)
		map.Position = UDim2.fromOffset(0, 0)
		map.Size = UDim2.new(1, 0, 0, mapHeight)
		list.Position = UDim2.fromOffset(0, mapHeight + 8)
		list.Size = UDim2.new(1, 0, 1, -(mapHeight + 8))
	else
		map.Position = UDim2.fromOffset(0, 0)
		map.Size = UDim2.new(0.44, -6, 1, 0)
		list.Position = UDim2.new(0.44, 6, 0, 0)
		list.Size = UDim2.new(0.56, -6, 1, 0)
	end
end
hangarBody:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutHangar)
layoutHangar()
layoutMap()
refreshHangar()

local function openHangar()
	if hangar.Overlay.Visible or playerGui:GetAttribute("GalaxyMenuOpen") then return end
	playerGui:SetAttribute("GalaxyMenuOpen", true)
	playerGui:SetAttribute("GalaxyHangarOpen", true) -- bloqueia atalhos da HUD enquanto aberto
	shipLine.Text, shipLine.TextColor3 = SHIP_HINT, P.Dust
	refreshHangar()
	Theme.openWindow(hangar)
	task.defer(function()
		layoutHangar()
		layoutMap()
		selectPlanet(currentPlanetId())
		if UserInputService:GetLastInputType().Name:match("^Gamepad") then
			local entry = rows[currentPlanetId()]
			GuiService.SelectedObject = entry and entry.button or nil
		end
	end)
end
local function closeHangar()
	Theme.closeWindow(hangar, function()
		playerGui:SetAttribute("GalaxyHangarOpen", false)
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(hangarGui) then
			GuiService.SelectedObject = nil
		end
	end)
end
hangar.Close.Activated:Connect(closeHangar)
hangar.Overlay.Activated:Connect(closeHangar)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and hangar.Overlay.Visible then closeHangar() end
end)
-- O prompt OpenHangar existe no hangar de Terra Nova e no ShipTerminal de cada planeta.
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == player and prompt.Name == "OpenHangar" then openHangar() end
end)
-- Outros scripts (ex.: janela Áreas) pedem o Hangar com GalaxyHangarRequest = marca.
-- Espera o menu atual terminar de fechar antes de abrir.
playerGui:GetAttributeChangedSignal("GalaxyHangarRequest"):Connect(function()
	task.spawn(function()
		local deadline = os.clock() + 1
		while playerGui:GetAttribute("GalaxyMenuOpen") and os.clock() < deadline do task.wait(0.05) end
		openHangar()
	end)
end)

-- ---------- Transição de viagem (salto, ~1 s) ----------
-- Tela escura com riscos claros e sóbrios (sem neon) e o destino em letreiro.
local warpGui = Instance.new("ScreenGui")
warpGui.Name = "GalaxyWarp"
warpGui.ResetOnSpawn = false
warpGui.IgnoreGuiInset = true
warpGui.DisplayOrder = 60
warpGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
warpGui.Enabled = false
warpGui.Parent = playerGui
local warpCover = Instance.new("Frame")
warpCover.Size = UDim2.fromScale(1, 1)
warpCover.BackgroundColor3 = P.Charcoal
warpCover.BackgroundTransparency = 1
warpCover.BorderSizePixel = 0
warpCover.Active = true -- bloqueia cliques durante o salto
warpCover.Parent = warpGui
local streakHolder = Instance.new("Frame")
streakHolder.Size = UDim2.fromScale(1, 1)
streakHolder.BackgroundTransparency = 1
streakHolder.ClipsDescendants = true
streakHolder.ZIndex = 2
streakHolder.Parent = warpGui
local streaks = {}
for _ = 1, 42 do
	local streak = Instance.new("Frame")
	streak.AnchorPoint = Vector2.new(0.5, 0.5)
	streak.BackgroundColor3 = ({ P.Chalk, P.Dust, P.Bone })[math.random(1, 3)]
	streak.BorderSizePixel = 0
	streak.Visible = false
	streak.ZIndex = 2
	Theme.round(streak, 2)
	streak.Parent = streakHolder
	table.insert(streaks, streak)
end
local warpLabel = text(warpGui, "", 22, P.Chalk)
warpLabel.AnchorPoint = Vector2.new(0.5, 0.5)
warpLabel.Position = UDim2.fromScale(0.5, 0.5)
warpLabel.Size = UDim2.new(0.9, 0, 0, 30)
warpLabel.ZIndex = 3
Theme.fitText(warpLabel, 22, 12)

local WARP_TIME = 1
local function launchStreaks()
	local size = warpGui.AbsoluteSize
	local reach = math.max(size.X, size.Y) * 0.75
	for _, streak in ipairs(streaks) do
		local angle = math.random() * math.pi * 2
		local dx, dy = math.cos(angle), math.sin(angle)
		local start = math.random(10, 90)
		streak.Rotation = math.deg(angle)
		streak.Position = UDim2.new(0.5, dx * start, 0.5, dy * start)
		streak.Size = UDim2.fromOffset(4, 2)
		streak.BackgroundTransparency = 0.35
		streak.Visible = true
		local lag = math.random() * 0.25
		task.delay(lag, function()
			TweenService:Create(streak, TweenInfo.new(WARP_TIME - lag, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, dx * reach, 0.5, dy * reach),
				Size = UDim2.fromOffset(math.random(60, 170), 2),
				BackgroundTransparency = 0.6,
			}):Play()
		end)
	end
end

local traveling = false
travelTo = function(planet)
	if traveling then return end
	traveling = true
	local reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true
	local started = os.clock()
	closeHangar()
	warpLabel.Text = "Rumo a " .. planet.Name
	warpLabel.TextColor3 = Color3.fromHex(planet.Color):Lerp(P.Chalk, 0.6)
	warpGui.Enabled = true
	for _, streak in ipairs(streaks) do streak.Visible = false end
	if reduced then
		-- Sem movimento: só cobre a tela enquanto o teletransporte acontece.
		warpCover.BackgroundTransparency = 0.05
	else
		warpCover.BackgroundTransparency = 1
		TweenService:Create(warpCover, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 0.05 }):Play()
		launchStreaks()
		Sound.play("open", 0.6)
		task.wait(0.25)
	end
	remote:FireServer("Travel", planet.Id)
	-- Espera a confirmação do servidor (atributo CurrentPlanet) ou desiste.
	local deadline = os.clock() + 2
	while currentPlanetId() ~= planet.Id and os.clock() < deadline do task.wait(0.05) end
	local arrived = currentPlanetId() == planet.Id
	if not reduced then
		task.wait(math.max(0, WARP_TIME - (os.clock() - started)))
	end
	if arrived then Sound.play("reward", 1.1) end
	local function finish()
		warpGui.Enabled = false
		for _, streak in ipairs(streaks) do streak.Visible = false end
		traveling = false
	end
	if reduced then
		finish()
	else
		local out = TweenService:Create(warpCover, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ BackgroundTransparency = 1 })
		for _, streak in ipairs(streaks) do streak.Visible = false end
		warpLabel.Text = arrived and planet.Name or ""
		out.Completed:Once(finish)
		out:Play()
	end
end

-- Estado: atualiza o Hangar e mostra a resposta do servidor enquanto está aberto.
ClientState.Subscribe(function(s)
	refreshHangar()
	if hangar.Overlay.Visible and s.Message and s.Tone ~= "pickup" and s.Tone ~= "power" then
		local colors = { success = P.Moss, error = P.Brick:Lerp(P.Chalk, 0.25), warning = P.Orange }
		flash(s.Message, colors[s.Tone] or P.Chalk)
		if s.Tone == "success" then Sound.play("reward", 1.2) end
	end
end)
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(refreshHangar)
