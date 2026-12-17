-- Progressão na tela: barra de XP e nível, Fragmentos, rastreador de missão,
-- falas de ORBI, celebrações de nível/missão, aviso de modo de teste e a
-- janela do Hangar (Orion Scout, mapa galáctico e viagens). Só apresentação.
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
Theme.panel(xpBar, C.Violet, 15)
xpBar.Parent = gui
local xpLimit = Instance.new("UISizeConstraint")
xpLimit.MaxSize = Vector2.new(440, 30)
xpLimit.Parent = xpBar
local levelBadge = Theme.badge(xpBar, "star", C.Gold, 42)
levelBadge.AnchorPoint = Vector2.new(0, 0.5)
levelBadge.Position = UDim2.new(0, -16, 0.5, 0)
levelBadge.ZIndex = 4
local levelNumber = Theme.title(levelBadge, "1", 18, C.White)
levelNumber.Size = UDim2.fromScale(1, 1)
levelNumber.ZIndex = 5
local xpTrack = Instance.new("Frame")
xpTrack.Position = UDim2.fromOffset(32, 6)
xpTrack.Size = UDim2.new(1, -112, 1, -12)
xpTrack.Parent = xpBar
local xpFill = Instance.new("Frame")
xpFill.BackgroundColor3 = C.Violet
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.Parent = xpTrack
Theme.meter(xpTrack, xpFill)
local xpText = Theme.title(xpTrack, "", 11, C.White)
xpText.Size = UDim2.fromScale(1, 1)
xpText.ZIndex = 3
local fragments = Theme.title(xpBar, "◆ 0", 14, C.Cyan)
fragments.AnchorPoint = Vector2.new(1, 0.5)
fragments.Position = UDim2.new(1, -10, 0.5, 0)
fragments.Size = UDim2.fromOffset(70, 20)
fragments.TextXAlignment = Enum.TextXAlignment.Right
Theme.fitText(fragments, 14, 9)

-- ---------- Rastreador de missão ----------
local tracker = Instance.new("TextButton")
tracker.Name = "MissionTracker"
tracker.Text = ""
tracker.AutoButtonColor = false
Theme.panel(tracker, C.Cyan, 18)
tracker.Visible = false
tracker.Parent = gui
local trackerBadgeHolder = Instance.new("Frame")
trackerBadgeHolder.BackgroundTransparency = 1
trackerBadgeHolder.Size = UDim2.fromOffset(48, 48)
trackerBadgeHolder.Parent = tracker
local trackerHeader = Theme.title(tracker, "", 11, C.Cyan)
trackerHeader.TextXAlignment = Enum.TextXAlignment.Left
local trackerTitle = Theme.title(tracker, "", 16, C.White)
trackerTitle.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(trackerTitle, 16, 9)
local trackerGoal = Theme.label(tracker, "", 11, C.Muted)
trackerGoal.Font = Theme.Font.Body
trackerGoal.TextXAlignment = Enum.TextXAlignment.Left
Theme.fitText(trackerGoal, 11, 7)
local trackerTrack = Instance.new("Frame")
trackerTrack.Parent = tracker
local trackerFill = Instance.new("Frame")
trackerFill.BackgroundColor3 = C.Cyan
trackerFill.Size = UDim2.fromScale(0, 1)
trackerFill.Parent = trackerTrack
Theme.meter(trackerTrack, trackerFill)
local trackerCount = Theme.title(trackerTrack, "", 11, C.White)
trackerCount.Size = UDim2.fromScale(1, 1)
trackerCount.ZIndex = 3
local trackerBadgeKey
tracker.Activated:Connect(function()
	Sound.play("click")
	playerGui:SetAttribute("GalaxyMenuRequest", "Missões#" .. os.clock())
end)

-- ---------- Aviso de modo de teste (sem DataStore) ----------
local testChip = Theme.title(gui, "MODO DE TESTE · progresso não será salvo", 11, C.Ink)
testChip.TextStrokeTransparency = 1
testChip.BackgroundColor3 = C.Amber
testChip.AnchorPoint = Vector2.new(1, 1)
testChip.Position = UDim2.new(1, -10, 1, -10)
testChip.Size = UDim2.fromOffset(250, 22)
testChip.Visible = false
Theme.round(testChip, 11)
Theme.stroke(testChip, C.Ink, 2)

-- ---------- Falas de ORBI ----------
local dialog = Instance.new("TextButton")
dialog.Name = "OrbiDialog"
dialog.Text = ""
dialog.AutoButtonColor = false
dialog.AnchorPoint = Vector2.new(0, 1)
dialog.Visible = false
Theme.panel(dialog, C.Cyan, 20)
dialog.Parent = gui
local dialogScale = Instance.new("UIScale")
dialogScale.Parent = dialog
local orbiBadge = Theme.badge(dialog, "robot", C.Cyan, 64)
orbiBadge.AnchorPoint = Vector2.new(0, 0.5)
orbiBadge.Position = UDim2.new(0, -14, 0.5, 0)
orbiBadge.ZIndex = 4
local dialogName = Theme.title(dialog, "ORBI", 14, C.Cyan)
dialogName.TextXAlignment = Enum.TextXAlignment.Left
dialogName.Position = UDim2.fromOffset(60, 6)
dialogName.Size = UDim2.new(1, -70, 0, 18)
local dialogText = Theme.label(dialog, "", 14, C.Frost)
dialogText.Font = Theme.Font.Label
dialogText.TextXAlignment = Enum.TextXAlignment.Left
dialogText.TextYAlignment = Enum.TextYAlignment.Top
dialogText.Position = UDim2.fromOffset(60, 26)
dialogText.Size = UDim2.new(1, -72, 1, -32)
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

-- Texto aparece letra a letra (máquina de escrever), como uma transmissão.
local function say(text)
	dialogToken += 1
	local token = dialogToken
	dialog.Visible = true
	dialogScale.Scale = 1
	Theme.pop(dialog, 0.1)
	Sound.play("open", 1.3)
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

-- ---------- Celebrações (fila para não sobrepor) ----------
local queue = {}
local showing = false

local function showNext()
	if showing or #queue == 0 then return end
	showing = true
	local item = table.remove(queue, 1)
	Sound.play("reward", item.Pitch or 1.2)
	Theme.confetti(stage, item.Confetti or 40)
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.38)
	holder.Size = UDim2.fromOffset(440, 220)
	holder.BackgroundTransparency = 1
	holder.Parent = stage
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	Theme.rays(holder, { Color = item.Color, Alt = C.Gold, Length = 300, Width = 26, Count = 10,
		Position = UDim2.fromScale(0.5, 0.32), Transparency = 0.5 })
	local badge = Theme.badge(holder, item.Icon, item.Color, 110)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.5, 0.32)
	badge.ZIndex = 3
	if item.BadgeText then
		local number = Theme.title(badge, item.BadgeText, 44, C.White)
		number.Size = UDim2.fromScale(1, 1)
		number.ZIndex = 6
	end
	local headline = Theme.title(holder, item.Title, 40, C.Gold)
	headline.AnchorPoint = Vector2.new(0.5, 0)
	headline.Position = UDim2.new(0.5, 0, 0.32, 62)
	headline.Size = UDim2.new(1.2, 0, 0, 46)
	headline.ZIndex = 4
	local detail = Theme.title(holder, item.Detail, 19, C.White)
	detail.AnchorPoint = Vector2.new(0.5, 0)
	detail.Position = UDim2.new(0.5, 0, 0.32, 108)
	detail.Size = UDim2.new(1.2, 0, 0, 24)
	detail.ZIndex = 4
	if not Theme.reducedMotion(holder) then
		scale.Scale = 0.2
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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
	showNext()
end

-- ---------- Layout ----------
local wideLayout = true
local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	wideLayout = wide
	-- Celular deitado (estreito mas largo o bastante): XP e missão lado a lado,
	-- para a pilha do topo não invadir o painel de mineração em telas baixas.
	local split = not wide and size.X >= 560
	xpBar.Position = wide and UDim2.new(0.5, 8, 0, 72) or split and UDim2.new(0.25, 12, 0, 146)
		or UDim2.new(0.5, 8, 0, 140)
	xpBar.Size = wide and UDim2.new(0.5, 0, 0, 30) or split and UDim2.new(0.5, -36, 0, 30) or UDim2.new(1, -40, 0, 30)
	tracker.AnchorPoint = wide and Vector2.new(1, 0) or Vector2.new(0.5, 0)
	tracker.Position = wide and UDim2.new(1, -14, 0, 74) or split and UDim2.new(0.75, 0, 0, 136)
		or UDim2.new(0.5, 0, 0, 176)
	tracker.Size = wide and UDim2.fromOffset(250, 104) or split and UDim2.new(0.5, -16, 0, 50)
		or UDim2.new(1, -24, 0, 50)
	local trackerLimit = tracker:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", tracker)
	trackerLimit.MaxSize = Vector2.new(wide and 250 or 420, 104)
	trackerHeader.Visible = wide
	trackerGoal.Visible = wide
	trackerBadgeHolder.Position = wide and UDim2.fromOffset(10, 28) or UDim2.fromOffset(6, 1)
	local left = wide and 66 or 58
	trackerHeader.Position = UDim2.fromOffset(14, 8)
	trackerHeader.Size = UDim2.new(1, -28, 0, 14)
	trackerTitle.Position = UDim2.fromOffset(left, wide and 28 or 4)
	trackerTitle.Size = UDim2.new(1, -(left + 10), 0, 20)
	trackerGoal.Position = UDim2.fromOffset(left, 50)
	trackerGoal.Size = UDim2.new(1, -(left + 10), 0, 14)
	trackerTrack.Position = UDim2.fromOffset(left, wide and 72 or 28)
	trackerTrack.Size = UDim2.new(1, -(left + 12), 0, wide and 18 or 14)
	-- Acima do painel de mineração e à esquerda do selo de combo.
	dialog.Position = wide and UDim2.new(0, 206, 1, -128) or UDim2.new(0, 26, 1, -170)
	dialog.Size = wide and UDim2.fromOffset(340, 92) or UDim2.new(1, -40, 0, 84)
	local dialogLimit = dialog:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint", dialog)
	dialogLimit.MaxSize = Vector2.new(420, 92)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- ---------- Estado ----------
local lastMission
local cargoFull = false

ClientState.Subscribe(function(s)
	-- Barra de XP
	local span = math.max(s.NextLevelXp - s.LevelFloorXp, 1)
	local ratio = math.clamp((s.Xp - s.LevelFloorXp) / span, 0, 1)
	Theme.tween(xpFill, Theme.Motion.Enter, { Size = UDim2.fromScale(ratio, 1) })
	levelNumber.Text = tostring(s.Level)
	xpText.Text = string.format("NÍVEL %d  ·  %s / %s XP", s.Level, Theme.format(s.Xp - s.LevelFloorXp), Theme.format(span))
	fragments.Text = "◆ " .. Theme.format(s.Fragments)
	testChip.Visible = s.SaveMode == "memory"

	-- Rastreador de missão (some com a mochila cheia em telas estreitas)
	cargoFull = s.Weight >= s.Capacity
	local mission = Config.Missions[s.MissionIndex]
	-- Depois da campanha, o rastreador mostra o contrato mais perto de terminar.
	local contract
	if not mission and s.Contracts then
		for _, candidate in ipairs(s.Contracts) do
			if not contract or candidate.Progress / candidate.Count > contract.Progress / contract.Count then
				contract = candidate
			end
		end
	end
	tracker.Visible = (mission ~= nil or contract ~= nil) and (wideLayout or not cargoFull)
	if contract then
		local text, icon, color = ArtStyle.contract(contract)
		trackerHeader.Text = "CONTRATO · ORION"
		trackerTitle.Text = text
		trackerGoal.Text = (contract.Credits > 0 and ("+" .. Theme.compact(contract.Credits) .. " ✦  ") or "")
			.. "+" .. contract.Fragments .. " ◆"
		trackerCount.Text = Theme.compact(contract.Progress) .. " / " .. Theme.compact(contract.Count)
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
		trackerHeader.Text = string.format("MISSÃO %d/%d · ORBI", s.MissionIndex, #Config.Missions)
		trackerTitle.Text = mission.Title
		trackerGoal.Text = mission.Goal
		local current, goal = s.MissionProgress, mission.Count
		if mission.Kind == "Transmitter" and s.Level < Config.Progression.CaveLevel then
			current, goal = s.Level, Config.Progression.CaveLevel
			trackerCount.Text = "Nível " .. s.Level .. " / " .. goal
		else
			trackerCount.Text = math.min(current, goal) .. " / " .. goal
		end
		Theme.tween(trackerFill, Theme.Motion.Enter, { Size = UDim2.fromScale(math.clamp(current / goal, 0, 1), 1) })
		if trackerBadgeKey ~= mission.Id then
			trackerBadgeKey = mission.Id
			trackerBadgeHolder:ClearAllChildren()
			Theme.badge(trackerBadgeHolder, ArtStyle.missionIcon(mission.Kind), C.Cyan, 48)
			Theme.pop(tracker, 0.08)
		end
	end

	-- Celebrações vindas do servidor
	if s.CompletedMissions then
		for _, done in ipairs(s.CompletedMissions) do
			celebrate({
				Title = done.Contract and "CONTRATO CONCLUÍDO!" or "MISSÃO CONCLUÍDA!",
				Detail = (done.Contract and "Orion Mining Corporation" or done.Title) .. "  ·  +" .. Theme.compact(done.Credits)
					.. " ✦  +" .. done.Fragments .. " ◆",
				Icon = done.Contract and "coin" or "star", Color = done.Contract and C.Gold or C.Mint, Confetti = 50,
			})
		end
	end
	if s.LevelUp then
		local reward = Config.Progression.LevelRewards[s.LevelUp]
		celebrate({
			Title = "NÍVEL " .. s.LevelUp .. "!", Detail = reward or "Você está ficando mais forte!",
			Icon = "star", Color = C.Violet, BadgeText = tostring(s.LevelUp), Confetti = 70, Pitch = 1.4,
		})
		Theme.pop(xpBar, 0.15)
	end

	-- ORBI fala quando uma missão nova começa (e ao entrar no jogo).
	if s.MissionIndex ~= lastMission then
		local first = lastMission == nil
		lastMission = s.MissionIndex
		local text = mission and mission.Orbi
			or (not first and "Campanha concluída! Você é oficialmente um explorador de Terra Nova. Continue minerando!")
		if text then
			task.delay(first and 4 or 2.8, function() say(text) end)
		end
	end
end)

-- ---------- Hangar: Orion Scout, mapa galáctico e viagens ----------
-- Só apresentação: o servidor valida licença, vida, intervalo e destino da
-- viagem ("Travel") e o desbloqueio do planeta ("UnlockZone"). Os requisitos
-- mostrados aqui (✔/✖) são apenas uma prévia para o jogador.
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
		info.ready = info.previousOk and info.levelOk and info.creditsOk
	end
	return info
end

local function blockReason(info, s)
	local zone = info.zone
	if not info.previousOk and info.previous then return "LIBERE " .. string.upper(info.previous.Name) end
	if not info.levelOk then return "NÍVEL " .. zone.Level end
	if not info.creditsOk then
		return "FALTAM ✦ " .. Theme.compact(zone.Price - (s and s.Credits or 0))
	end
	return "BLOQUEADO"
end

local hangarGui = Instance.new("ScreenGui")
hangarGui.Name = "GalaxyHangar"
hangarGui.ResetOnSpawn = false
hangarGui.DisplayOrder = 20
hangarGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hangarGui.Parent = playerGui
local hangar = Theme.window(hangarGui, "HANGAR ORION", { MaxSize = Vector2.new(860, 500), Accent = C.Cyan, Icon = "rocket" })
local hangarBody = hangar.Body

-- Mapa (esquerda ou topo) e lista de destinos (direita ou embaixo).
local map = Instance.new("Frame")
map.Name = "GalaxyMap"
Theme.well(map, 18)
map.ClipsDescendants = true
map.Parent = hangarBody
Theme.nebula(map, C.Violet)
Theme.starfield(map, 50)
local mapTitle = Theme.title(map, "MAPA DA GALÁXIA DE ASTERION", 16, C.Gold)
mapTitle.Position = UDim2.fromOffset(12, 8)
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
list.ScrollBarImageColor3 = C.Frost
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
Theme.panel(shipCard, C.Cyan, 16)
shipCard.Parent = list
local shipBadge = Theme.badge(shipCard, "rocket", C.Cyan, 48)
shipBadge.AnchorPoint = Vector2.new(0, 0.5)
shipBadge.Position = UDim2.new(0, 10, 0.5, 0)
local shipName = Theme.title(shipCard, "ORION SCOUT", 18, C.White)
shipName.TextXAlignment = Enum.TextXAlignment.Left
shipName.Position = UDim2.fromOffset(68, 8)
shipName.Size = UDim2.new(1, -78, 0, 22)
Theme.fitText(shipName, 18, 10)
local shipLine = Theme.label(shipCard, "", 12, C.Muted)
shipLine.Font = Theme.Font.Body
shipLine.TextXAlignment = Enum.TextXAlignment.Left
shipLine.Position = UDim2.fromOffset(68, 32)
shipLine.Size = UDim2.new(1, -78, 0, 28)
Theme.fitText(shipLine, 12, 8)
local SHIP_HINT = "Nave da Orion Mining Corporation. Escolha um planeta liberado e toque em VIAJAR."
shipLine.Text = SHIP_HINT
local flashToken = 0
local function flash(text, color)
	flashToken += 1
	local token = flashToken
	shipLine.Text = text
	shipLine.TextColor3 = color or C.Amber
	Theme.pop(shipCard, 0.05)
	task.delay(3.5, function()
		if token == flashToken then
			shipLine.Text = SHIP_HINT
			shipLine.TextColor3 = C.Muted
		end
	end)
end

-- ----- Nós do mapa -----
local planetCount = #Config.Planets
local function nodeAnchor(index)
	local x = planetCount > 1 and 0.16 + (index - 1) * (0.68 / (planetCount - 1)) or 0.5
	local y = index % 2 == 1 and 0.64 or 0.38
	return x, y
end

local nodes = {}
local paths = {}
for index = 1, planetCount - 1 do
	local path = Instance.new("Frame")
	path.Name = "Route" .. index
	path.AnchorPoint = Vector2.new(0.5, 0.5)
	path.BackgroundColor3 = C.White
	path.BackgroundTransparency = 0.7
	path.BorderSizePixel = 0
	path.ZIndex = 2
	path.Parent = map
	paths[index] = path
end
local function placePaths()
	local sizePx = map.AbsoluteSize
	for index, path in ipairs(paths) do
		local ax, ay = nodeAnchor(index)
		local bx, by = nodeAnchor(index + 1)
		ax, ay, bx, by = ax * sizePx.X, ay * sizePx.Y, bx * sizePx.X, by * sizePx.Y
		local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		path.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
		path.Size = UDim2.fromOffset(length, 3)
		path.Rotation = math.deg(math.atan2(by - ay, bx - ax))
	end
end

local rows = {}
local selectPlanet -- definida depois das linhas

for index, planet in ipairs(Config.Planets) do
	local color = Color3.fromHex(planet.Color)
	local x, y = nodeAnchor(index)
	-- Botão transparente: tocar no planeta destaca a linha correspondente.
	local node = Instance.new("TextButton")
	node.Name = planet.Id
	node.Text = ""
	node.AutoButtonColor = false
	node.BackgroundTransparency = 1
	node.AnchorPoint = Vector2.new(0.5, 0.5)
	node.Position = UDim2.fromScale(x, y)
	node.Size = UDim2.fromOffset(76, 76)
	node.ZIndex = 3
	node.Parent = map
	local nodeScale = Instance.new("UIScale")
	nodeScale.Parent = node
	local rays = Theme.rays(node, { Color = color, Alt = C.Gold, Length = 150, Width = 12, Transparency = 0.6 })
	rays.ZIndex = 1
	rays.Visible = false
	local badge = Theme.badge(node, ArtStyle.planetIcon(planet.Id), color, 76)
	badge.ZIndex = 3
	local lock = Theme.badge(node, "lock", C.Gray, 32)
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.Position = UDim2.fromScale(0.86, 0.86)
	lock.ZIndex = 5
	local name = Theme.title(node, planet.Name, 16, C.White)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 1, 2)
	name.Size = UDim2.fromOffset(120, 20)
	name.ZIndex = 4
	local sub = Theme.title(node, "", 12, C.Muted)
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.Position = UDim2.new(0.5, 0, 1, 22)
	sub.Size = UDim2.fromOffset(120, 15)
	sub.ZIndex = 4
	Theme.fitText(sub, 12, 7)
	node.Activated:Connect(function()
		Sound.play("click", 1.1)
		if selectPlanet then selectPlanet(planet.Id) end
	end)
	nodes[planet.Id] = { node = node, scale = nodeScale, rays = rays, badge = badge, lock = lock, sub = sub, color = color }
end

local function layoutMap()
	local sizePx = map.AbsoluteSize
	if sizePx.X <= 0 then return end
	-- Nós e rótulos encolhem juntos em mapas pequenos (celular em pé).
	local scale = math.clamp(math.min(sizePx.X / (planetCount * 112), sizePx.Y / 300), 0.5, 1)
	for _, entry in pairs(nodes) do entry.scale.Scale = scale end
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
	Theme.panel(row, color, 16)
	local panelStroke = row:FindFirstChildOfClass("UIStroke")
	row.Parent = list
	local badge = Theme.badge(row, ArtStyle.planetIcon(planet.Id), color, 56)
	badge.Position = UDim2.fromOffset(10, 10)
	local name = Theme.title(row, string.upper(planet.Name), 18, color:Lerp(C.White, 0.3))
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(76, 8)
	Theme.fitText(name, 18, 10)
	local status = Theme.title(row, "", 12, C.Muted)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Position = UDim2.fromOffset(76, 30)
	Theme.fitText(status, 12, 8)
	local detail = Theme.label(row, "", 12, C.Frost)
	detail.Font = Theme.Font.Body
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.Position = UDim2.fromOffset(76, 50)
	Theme.fitText(detail, 12, 8)
	local button = Theme.action(row, "", color, { Size = UDim2.fromOffset(158, 46), TextSize = 15 })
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
			flash("Você já está em " .. planet.Name .. ".", C.Mint)
		elseif info.unlocked then
			travelTo(planet)
		elseif not info.ready then
			flash(planet.Name .. " bloqueado: " .. string.lower(blockReason(info, s)) .. ".", C.Amber)
			Theme.pop(row, 0.04)
		else
			-- Confirmação em dois toques: evita gastar Créditos sem querer.
			local now = os.clock()
			if confirmAt[planet.Id] and now - confirmAt[planet.Id] < 4 then
				confirmAt[planet.Id] = nil
				remote:FireServer("UnlockZone", info.zone.Id)
				flash("Pedido de licença enviado…", C.Cyan)
			else
				confirmAt[planet.Id] = now
				flash("Toque de novo para confirmar a licença de " .. planet.Name .. ".", C.Amber)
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
	return table.concat(names, " · ") .. ". OVNI de pets e Loja Orion."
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
		if info.current then
			node.sub.Text, node.sub.TextColor3 = "VOCÊ ESTÁ AQUI", C.Mint
		elseif info.unlocked then
			node.sub.Text, node.sub.TextColor3 = "Liberado", C.Cyan
		else
			node.sub.Text, node.sub.TextColor3 = "Bloqueado", C.Muted
		end
		-- Rota acesa até o planeta liberado.
		local path = paths[index - 1]
		if path then
			path.BackgroundColor3 = info.unlocked and node.color or C.White
			path.BackgroundTransparency = info.unlocked and 0.25 or 0.75
		end

		local text, tint
		entry.detail.TextColor3 = C.Frost
		if info.current then
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. "  ·  ✔ VOCÊ ESTÁ AQUI", C.Mint
			text, tint = "VOCÊ ESTÁ AQUI", C.Gray
		elseif info.unlocked then
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. "  ·  ✔ LIBERADO", C.Cyan
			text, tint = "VIAJAR", entry.color
		else
			entry.status.Text, entry.status.TextColor3 = planet.Subtitle .. "  ·  BLOQUEADO", C.Muted
			if info.ready and confirmAt[planet.Id] then
				text, tint = "CONFIRMAR? ✦ " .. Theme.compact(info.zone.Price), C.Amber
			elseif info.ready then
				text, tint = "LIBERAR · ✦ " .. Theme.compact(info.zone.Price), C.Mint
			else
				text, tint = blockReason(info, s), C.Gray
			end
		end
		if info.unlocked then
			entry.detail.Text = info.zone and info.zone.Description or terraNovaText()
		else
			local zone = info.zone
			local parts = {
				"Nível " .. zone.Level .. (info.levelOk and " ✔" or " ✖"),
				"✦ " .. Theme.compact(zone.Price) .. (info.creditsOk and " ✔" or " ✖"),
			}
			if info.previous then
				table.insert(parts, info.previous.Name .. (info.previousOk and " ✔" or " ✖"))
			end
			entry.detail.Text = "Requisitos: " .. table.concat(parts, "  ·  ")
			entry.detail.TextColor3 = info.ready and C.Mint or C.Muted
		end
		entry.stroke.Color = info.current and C.Mint or entry.color
		Theme.setText(entry.button, text)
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
	shipLine.Text, shipLine.TextColor3 = SHIP_HINT, C.Muted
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

-- ---------- Transição de viagem (hiperespaço, ~1 s) ----------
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
warpCover.BackgroundColor3 = C.Ink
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
	streak.BackgroundColor3 = ({ C.White, C.Cyan, C.Frost, C.Violet })[math.random(1, 4)]
	streak.BorderSizePixel = 0
	streak.Visible = false
	streak.ZIndex = 2
	Theme.round(streak, 2)
	streak.Parent = streakHolder
	table.insert(streaks, streak)
end
local warpLabel = Theme.title(warpGui, "", 22, C.Cyan)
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
		streak.BackgroundTransparency = 0.1
		streak.Visible = true
		local lag = math.random() * 0.25
		task.delay(lag, function()
			TweenService:Create(streak, TweenInfo.new(WARP_TIME - lag, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, dx * reach, 0.5, dy * reach),
				Size = UDim2.fromOffset(math.random(60, 170), 2),
				BackgroundTransparency = 0.5,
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
	warpLabel.Text = "SALTANDO PARA " .. string.upper(planet.Name) .. "…"
	warpLabel.TextColor3 = Color3.fromHex(planet.Color):Lerp(C.White, 0.35)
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
		warpLabel.Text = arrived and string.upper(planet.Name) or ""
		out.Completed:Once(finish)
		out:Play()
	end
end

-- Estado: atualiza o Hangar e mostra a resposta do servidor enquanto está aberto.
ClientState.Subscribe(function(s)
	refreshHangar()
	if hangar.Overlay.Visible and s.Message and s.Tone ~= "pickup" and s.Tone ~= "power" then
		local colors = { success = C.Mint, error = C.Red, warning = C.Amber }
		flash(s.Message, colors[s.Tone] or C.Cyan)
		if s.Tone == "success" then Sound.play("reward", 1.2) end
	end
end)
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(refreshHangar)
