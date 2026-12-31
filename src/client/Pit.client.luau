-- Buraco Sem Fundo, só apresentação: a janela da entrada, o elevador e as paredes que
-- correm, as pedras com cara, os avisos de desabamento, as cartas de cada parada e o
-- resultado. As regras ficam no servidor (PitRun/PitService): aqui se pede "Enter",
-- "Daily", "Pick", "Reroll" ou "Leave" pelo RemoteEvent PitRequest e se desenha a resposta.
-- "Reduzir movimento" tira a rolagem das paredes, os tremores e o confete; as sombras
-- no chão continuam, porque fazem parte do jogo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local PitModels = require(script.Parent:WaitForChild("PitModels"))
local TalkBubble = require(script.Parent:WaitForChild("TalkBubble"))
local RankingView = require(script.Parent:WaitForChild("RankingView"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local DailyView = require(script.Parent:WaitForChild("DailyView"))
local StrengthTip = require(script.Parent:WaitForChild("StrengthTip"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PitDaily = require(ReplicatedStorage.Shared:WaitForChild("PitDaily"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("PitRequest")
local settings = Config.Pit
local C = Theme.Color
local ACCENT, DANGER = Color3.fromHex(settings.Color), Color3.fromHex("#FF3B30")
local CORE = Color3.fromHex("#B58CFF")
local v, cf = Vector3.new, CFrame.new

local cardById, rarity = {}, settings.Rarities
for _, card in ipairs(settings.Cards) do cardById[card.Id] = card end
local dealById = {}
for _, deal in ipairs(settings.Deals) do dealById[deal.Id] = deal end
local depthCategory
for _, category in ipairs(RankingView.Categories) do if category.Id == "Depth" then depthCategory = category end end

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end
local function light() return playerGui:GetAttribute("GalaxyLowGraphics") == true end
local function serverNow() return workspace:GetServerTimeNow() end
local function plural(n, one, many) return Theme.format(n) .. " " .. (n == 1 and one or many) end

local view -- última visão da descida mandada pelo servidor (nil = na superfície)
local center, digWorld
-- Regras da descida atual: no desafio do dia o Rochedo vem a cada 10 andares, por exemplo.
local function rules() return view and view.Day and PitDaily.rules(Config, view.Day) or settings end
-- Andar e recorde que valem agora: no desafio o recorde é o de hoje.
local noteAt = {}
for _, note in ipairs(settings.Notes) do noteAt[note.Depth] = note end

-- ---------- Esconder o resto da HUD durante a descida ----------
local HIDE = { GalaxyRadar = true, GalaxyHUD = true, GalaxyProgress = true, GalaxyMeteor = true, GalaxyWorldEvent = true, GalaxyZone = true }
local hidden = {}
local function setDigging(on)
	playerGui:SetAttribute("GalaxyPit", on or nil)
	playerGui:SetAttribute("GalaxyHangarOpen", on) -- bloqueia os atalhos da HUD e o rádio
	if on then
		for _, object in ipairs(playerGui:GetChildren()) do
			if object:IsA("ScreenGui") and HIDE[object.Name] and not hidden[object] then
				local entry = { wanted = object.Enabled }
				hidden[object] = entry
				object.Enabled = false
				entry.connection = object:GetPropertyChangedSignal("Enabled"):Connect(function()
					if not object.Enabled then return end
					entry.wanted = true
					object.Enabled = false
				end)
			end
		end
	else
		for object, entry in pairs(hidden) do
			entry.connection:Disconnect()
			if object.Parent then object.Enabled = entry.wanted end
		end
		table.clear(hidden)
	end
end

-- ---------- Telas ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyPit"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local windowGui = Instance.new("ScreenGui")
windowGui.Name = "GalaxyPitWindow"
windowGui.ResetOnSpawn = false
windowGui.DisplayOrder = 21
windowGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
windowGui.Parent = playerGui

local function frame(parent, color, radius)
	local object = Instance.new("Frame")
	object.BorderSizePixel = 0
	object.BackgroundColor3 = color or C.Graphite
	object.BackgroundTransparency = color and 0 or 1
	if radius then Theme.round(object, radius) end
	object.Parent = parent
	return object
end
local function words(parent, text, size, color, font, align)
	local label = Theme.label(parent, text, size, color)
	label.Font = font or Theme.Font.Label
	label.TextXAlignment = align or Enum.TextXAlignment.Left
	return label
end
local LEFT, RIGHT, MIDDLE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

-- Barra do topo: andar, tempo e tesouro.
local hud = frame(gui, C.Graphite, 8)
hud.Name = "PitBar"
hud.AnchorPoint = Vector2.new(0.5, 0)
hud.Position = UDim2.new(0.5, 0, 0, 8)
hud.Size = UDim2.fromOffset(540, 78)
hud.Visible = false
local hudStroke = Theme.stroke(hud, ACCENT, 2)
local hudScale = Instance.new("UIScale")
hudScale.Parent = hud
local floorBox = frame(hud, ACCENT, 6)
floorBox.Position = UDim2.fromOffset(6, 6)
floorBox.Size = UDim2.fromOffset(92, 66)
local floorCaption = words(floorBox, "ANDAR", 13, C.Chalk, Theme.Font.Label, MIDDLE)
floorCaption.Position = UDim2.fromOffset(0, 4)
floorCaption.Size = UDim2.new(1, 0, 0, 14)
local floorNumber = words(floorBox, "0", 40, C.White, Theme.Font.Hero, MIDDLE)
floorNumber.Position = UDim2.fromOffset(4, 17)
floorNumber.Size = UDim2.new(1, -8, 0, 46)
Theme.fitText(floorNumber, 40, 16)
local kindLabel = words(hud, "", 17, C.Chalk)
kindLabel.Position = UDim2.fromOffset(108, 5)
kindLabel.Size = UDim2.new(1, -222, 0, 20)
Theme.fitText(kindLabel, 17, 9)
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(108, 27)
track.Size = UDim2.new(1, -222, 0, 24)
track.Parent = hud
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = C.Teal
fill.Parent = track
Theme.meter(track, fill)
local timeLabel = words(track, "", 17, C.White, Theme.Font.Mono, MIDDLE)
timeLabel.Size = UDim2.fromScale(1, 1)
timeLabel.ZIndex = 5
timeLabel.TextStrokeColor3 = C.Shadow
timeLabel.TextStrokeTransparency = 0.1
local recordLabel = words(hud, "", 13, C.Dust, Theme.Font.Body)
recordLabel.Position = UDim2.fromOffset(108, 54)
recordLabel.Size = UDim2.new(1, -222, 0, 17)
Theme.fitText(recordLabel, 13, 8)
local lootBox = frame(hud, C.Charcoal, 6)
lootBox.AnchorPoint = Vector2.new(1, 0)
lootBox.Position = UDim2.new(1, -6, 0, 6)
lootBox.Size = UDim2.fromOffset(100, 66)
local coreBadge = Theme.badge(lootBox, "core", CORE, 34)
coreBadge.Position = UDim2.fromOffset(6, 6)
local coreLabel = words(lootBox, "0", 24, C.White, Theme.Font.Mono)
coreLabel.Position = UDim2.fromOffset(44, 7)
coreLabel.Size = UDim2.new(1, -48, 0, 30)
Theme.fitText(coreLabel, 24, 11)
local creditLabel = words(lootBox, "", 13, C.Gold, Theme.Font.Mono, MIDDLE)
creditLabel.Position = UDim2.fromOffset(4, 44)
creditLabel.Size = UDim2.new(1, -8, 0, 17)
Theme.fitText(creditLabel, 13, 7)

-- Cartas da descida, do lado esquerdo.
local hand = frame(gui)
hand.Name = "Hand"
hand.AnchorPoint = Vector2.new(0, 0.5)
hand.Position = UDim2.new(0, 10, 0.5, 0)
hand.Size = UDim2.fromOffset(104, 330)
local handGrid = Instance.new("UIGridLayout")
handGrid.CellSize = UDim2.fromOffset(46, 46)
handGrid.CellPadding = UDim2.fromOffset(8, 8)
handGrid.SortOrder = Enum.SortOrder.LayoutOrder
handGrid.VerticalAlignment = Enum.VerticalAlignment.Center
handGrid.Parent = hand
local handScale = Instance.new("UIScale")
handScale.Parent = hand

local quit = Theme.action(gui, "Desistir", C.SteelGray, { Size = UDim2.fromOffset(112, 38), TextSize = 15, Name = "Quit" })
quit.AnchorPoint = Vector2.new(1, 0)
quit.Position = UDim2.new(1, -12, 0, 10)
quit.Visible = false

-- Aviso grande no meio: tipo do andar, recorde, "GOLPE 67".
local shout = words(gui, "", 40, C.White, Theme.Font.Hero, MIDDLE)
shout.Name = "Shout"
shout.AnchorPoint = Vector2.new(0.5, 0.5)
shout.Position = UDim2.fromScale(0.5, 0.29)
shout.Size = UDim2.new(1, -40, 0, 50)
shout.Visible = false
Theme.fitText(shout, 40, 16)
local shoutInk = Instance.new("UIStroke")
shoutInk.Thickness = 3
shoutInk.Color = C.Shadow
shoutInk.Parent = shout
local shoutDetail = words(shout, "", 20, C.White, Theme.Font.Label, MIDDLE)
shoutDetail.Position = UDim2.new(0, 0, 1, -2)
shoutDetail.Size = UDim2.new(1, 0, 0, 26)
Theme.fitText(shoutDetail, 20, 10)
local detailInk = shoutInk:Clone()
detailInk.Thickness = 2
detailInk.Parent = shoutDetail
local shoutToken = 0
local function announce(text, detail, color, seconds)
	shoutToken += 1
	local token = shoutToken
	shout.Text, shoutDetail.Text = text, detail or ""
	shout.TextColor3 = color or C.White
	shout.Visible = true
	Theme.pop(shout, 0.25)
	task.delay(seconds or 1.5, function()
		if shoutToken == token then shout.Visible = false end
	end)
end

local function compactLayout()
	local size = gui.AbsoluteSize
	local narrow = size.X < 700
	hudScale.Scale = math.min(1, (size.X - (narrow and 16 or 330)) / 540, size.Y < 500 and 0.82 or 1)
	if narrow then hudScale.Scale = math.min(1, (size.X - 16) / 540) end
	quit.Position = narrow and UDim2.new(1, -8, 0, 14 + 78 * hudScale.Scale) or UDim2.new(1, -12, 0, 10)
	handScale.Scale = size.Y < 500 and 0.76 or narrow and 0.84 or 1
	hand.Position = UDim2.new(0, narrow and 6 or 10, narrow and 0.42 or 0.5, 0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(compactLayout)
compactLayout()
-- Barra e cartas são só leitura: o clique passa para o mundo.
local function clickThrough(root)
	root:SetAttribute("ClickThrough", true)
	for _, object in ipairs(root:GetDescendants()) do
		if object:IsA("GuiObject") then object:SetAttribute("ClickThrough", true) end
	end
end
clickThrough(hud)

local handKey
local function drawHand()
	local parts = {}
	for index, card in ipairs(settings.Cards) do
		local count = view and view.Cards[card.Id]
		if count then table.insert(parts, index .. "x" .. count) end
	end
	local key = table.concat(parts, ",")
	if key == handKey then return end
	handKey = key
	for _, child in ipairs(hand:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
	for index, card in ipairs(settings.Cards) do
		local count = view and view.Cards[card.Id]
		if count then
			local badge = Theme.badge(hand, card.Icon, Color3.fromHex(rarity[card.Rarity].Color), 46)
			badge.LayoutOrder = card.Rarity * 100 + index
			if count > 1 then
				local tag = words(badge, "×" .. count, 14, C.White, Theme.Font.Mono, MIDDLE)
				tag.BackgroundTransparency = 0
				tag.BackgroundColor3 = C.Ink
				tag.AnchorPoint = Vector2.new(1, 1)
				tag.Position = UDim2.new(1, 5, 1, 5)
				tag.Size = UDim2.fromOffset(26, 18)
				tag.ZIndex = 5
				Theme.round(tag, 6)
			end
		end
	end
	clickThrough(hand)
end

-- Caixa da direita: tesouro da descida ou, no desafio, o próximo Selo.
local lootIcon
local function drawLoot()
	local icon = view.Day and "stamp" or "core"
	if lootIcon ~= icon then
		lootIcon = icon
		coreBadge:Destroy()
		coreBadge = Theme.badge(lootBox, icon, view.Day and C.Brick or CORE, 34)
		coreBadge.Position = UDim2.fromOffset(6, 6)
		clickThrough(coreBadge)
	end
	if view.Day then
		local earned, goal = 0, nil
		for _, need in ipairs(settings.Daily.Stamps) do if view.Cleared >= need then earned += 1 else goal = goal or need end end
		coreLabel.Text = earned .. "/" .. #settings.Daily.Stamps
		creditLabel.Text = goal and "Selo: andar " .. goal or "Todos os Selos!"
		return
	end
	coreLabel.Text = Theme.compact(view.Cores)
	creditLabel.Text = "+" .. Theme.compact(view.Credits or 0) .. " Cr"
end

local function drawHud()
	hud.Visible = view ~= nil
	playerGui:SetAttribute("GalaxyPitPower", view and view.Power or nil) -- painel de mineração: golpes que faltam
	quit.Visible = view ~= nil and view.Phase ~= "stop"
	if not view then return end
	floorNumber.Text = Theme.format(view.Depth)
	local boss = rules().Boss
	floorBox.BackgroundColor3 = view.Depth % boss == 0 and C.Brick or view.Day and Color3.fromHex("#2F7FC2") or ACCENT
	local kind = settings.Kinds[view.Floor]
	kindLabel.Text = view.Phase == "stop" and "Parada: o relógio espera" or kind and (kind.Name .. ": " .. kind.Hint) or ""
	drawLoot()
	local pressure = math.round((view.Pressure - 1) * 100)
	local toBoss = boss - (view.Depth - 1) % boss - 1
	recordLabel.Text = (view.Record and "Recorde novo!" or (view.Day and "Seu melhor hoje: " or "Recorde: andar ") .. view.Best)
		.. (toBoss == 0 and " · é o Rochedo!" or " · Rochedo em " .. toBoss) .. (pressure > 0 and " · pedra +" .. pressure .. "%" or "")
	recordLabel.TextColor3 = view.Record and C.Gold or C.Dust
	drawHand()
end

-- ---------- O poço ----------
local folder = Instance.new("Folder")
folder.Name = "GalaxyPit"
folder.Parent = workspace
local SIDES, ROWS, PANEL, RADIUS = 12, 6, 14, 17
local DROP = PANEL * 2 -- quanto a parede corre a cada andar
local shaft -- { panels, liftParts, signs, streaks, scroll, from, to, startsAt, endsAt }
local rocks = {} -- [índice] = arte
local rubble = {} -- sombras e pedras caindo do teto
local friend, mole

local function fadeOut(part, seconds)
	TweenService:Create(part, TweenInfo.new(seconds), { Transparency = 1 }):Play()
	Debris:AddItem(part, seconds + 0.1)
end

local function buildShaft()
	local model = Instance.new("Model")
	model.Name = "Poco"
	shaft = { model = model, rows = {}, scroll = 0, from = 0, to = 0, startsAt = 0, endsAt = 0, signs = {}, streaks = {} }
	local width = 2 * RADIUS * math.tan(math.pi / SIDES) + 0.3
	for row = 0, ROWS - 1 do
		local ring = { sides = {}, base = row * PANEL }
		for side = 1, SIDES do
			local panel = PitModels.plain(model, "Parede", v(width, PANEL, 1), C.Graphite)
			local deco = (side + row) % (light() and 6 or 2) == 0 and PitModels.plain(model, "Enfeite", v(1, 1, 1), C.Bone) or nil
			ring.sides[side] = { panel = panel, deco = deco, turn = CFrame.Angles(0, side / SIDES * math.pi * 2, 0) * cf(0, 0, -RADIUS - 0.5) * CFrame.Angles(0, math.pi, 0) }
		end
		shaft.rows[row + 1] = ring
	end
	for _, y in ipairs({ -30, 58 }) do
		PitModels.plain(model, "Escuro", v(1, 44, 44), C.Shadow, nil, Enum.PartType.Cylinder).CFrame = cf(center) * cf(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local _, lift = PitModels.lift(model, 15.4, 58)
	for _, entry in ipairs(lift) do entry.part.CFrame = cf(center) * entry.rest end
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2 + 0.3
		local streak = PitModels.plain(model, "Vento", v(0.12, 8, 0.12), C.White, Enum.Material.Neon)
		streak.Transparency = 1
		table.insert(shaft.streaks, { part = streak, at = v(math.cos(angle) * 15.9, (index * 23) % 40 - 8, math.sin(angle) * 15.9) })
	end
	-- Placa do andar: duas, para uma subir enquanto a outra chega.
	for index = 1, 2 do
		local board = PitModels.plain(model, "Placa", v(12, 4.6, 0.5), Color3.fromHex("#74492A"), Enum.Material.WoodPlanks)
		local surface = Instance.new("SurfaceGui")
		surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		surface.Name = "PitSign" .. index
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 40
		surface.LightInfluence = 0.2
		surface.ResetOnSpawn = false
		surface.Adornee = board
		surface.Parent = playerGui
		local title = words(surface, "", 88, C.Bone, Theme.Font.Hero, MIDDLE)
		title.Position = UDim2.fromOffset(12, 6)
		title.Size = UDim2.new(1, -24, 0.62, 0)
		Theme.fitText(title, 88, 20)
		local detail = words(surface, "", 38, C.Gold, Theme.Font.Label, MIDDLE)
		detail.Position = UDim2.new(0, 12, 0.62, 0)
		detail.Size = UDim2.new(1, -24, 0.32, 0)
		Theme.fitText(detail, 38, 14)
		shaft.signs[index] = { board = board, surface = surface, title = title, detail = detail, y = 200 }
	end
	model.Parent = folder
end

local function moveShaft()
	local parts, frames = {}, {}
	local span = ROWS * PANEL
	for _, ring in ipairs(shaft.rows) do
		local offset = ring.base + shaft.scroll
		local cycle = offset // span
		local y = offset - cycle * span - DROP
		if ring.cycle ~= cycle then
			ring.cycle = cycle
			local depth = (view and view.Depth or 1) + (shaft.moving and y < 0 and 0 or y < 0 and 1 or 0)
			for side, entry in ipairs(ring.sides) do
				entry.rest = PitModels.paintPanel(entry.panel, entry.deco, depth, side, ring.base // PANEL + cycle, math.random)
			end
		end
		for _, entry in ipairs(ring.sides) do
			local at = cf(center) * cf(0, y + PANEL / 2, 0) * entry.turn
			table.insert(parts, entry.panel)
			table.insert(frames, at)
			if entry.deco then
				table.insert(parts, entry.deco)
				table.insert(frames, at * entry.rest)
			end
		end
	end
	for _, sign in ipairs(shaft.signs) do
		local at = center + v(0, sign.y, -RADIUS + 0.7)
		table.insert(parts, sign.board)
		table.insert(frames, CFrame.lookAt(at, at + Vector3.zAxis))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Quem já parou neste andar: recordes do servidor e do Top 50.
local function deepNames(depth)
	local names, seen = {}, {}
	if view.Day then return names end
	if view.Best == depth and not view.Record then
		table.insert(names, "seu recorde")
		seen[player.UserId] = true
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other:GetAttribute("PitBest") == depth then
			table.insert(names, other.DisplayName)
			seen[other.UserId] = true
		end
	end
	for rank, entry in ipairs(RankingView.list(depthCategory)) do
		if entry.V == depth and not seen[entry.U] and entry.U ~= player.UserId then table.insert(names, entry.N .. " (" .. rank .. "º)") end
	end
	return names
end

local function nextSign()
	local signs = shaft.signs
	signs[1], signs[2] = signs[2], signs[1]
	local sign = signs[1]
	sign.title.Text = "ANDAR " .. view.Depth
	local kind = settings.Kinds[view.Floor]
	local names = deepNames(view.Depth)
	sign.detail.Text = #names > 0 and "até aqui: " .. table.concat(names, ", ", 1, math.min(2, #names)) or kind and kind.Name or ""
	sign.detail.TextColor3 = #names > 0 and C.Gold or C.Bone
	sign.board.Color = view.Floor == "Boss" and C.Brick or Color3.fromHex("#74492A")
end

local function fallTo(landsAt)
	shaft.from, shaft.to = shaft.to, shaft.to + DROP
	shaft.startsAt, shaft.endsAt = serverNow(), landsAt
	shaft.moving = true
	nextSign()
	if reduced() then shaft.startsAt = shaft.endsAt - 0.01 end
end

local function clearScene()
	folder:ClearAllChildren()
	if shaft then for _, sign in ipairs(shaft.signs) do sign.surface:Destroy() end end
	shaft, friend, mole = nil, nil, nil
	table.clear(rocks)
	table.clear(rubble)
end

-- ---------- Pedras ----------
local porter -- legenda de fala do Rochedo do último andar
local function removeRock(index)
	local art = rocks[index]
	if not art then return end
	rocks[index] = nil
	if art.speak and porter then porter.Visible = false end
	art.model:Destroy()
	if art.target then art.target:Destroy() end
	if art.tag then art.tag:Destroy() end
end

local function rootPart()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- Pedra quebrada: pedaços para todo lado e brilhos que voam até o jogador.
local function shatter(index)
	local art = rocks[index]
	if not art then return end
	local at, size = art.at.Position, art.size
	local band = PitModels.band(art.depth)
	removeRock(index)
	local amount = (light() or reduced()) and 5 or art.kind == "Boss" and 26 or 11
	for _ = 1, amount do
		local s = 0.5 + math.random() * size.Y * 0.16
		local chunk = PitModels.plain(folder, "Caco", v(s, s, s), math.random() < 0.3 and band.Gem or band.Rock)
		local from = at + v((math.random() - 0.5) * size.X, (math.random() - 0.3) * size.Y, (math.random() - 0.5) * size.Z)
		chunk.CFrame = cf(from) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local out = (from - center) * v(1, 0, 1)
		local to = from + v(math.random() * 8 - 4, 0, math.random() * 8 - 4) - out.Unit * 2
		TweenService:Create(chunk, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = cf(v(to.X, center.Y + s / 2, to.Z)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }):Play()
		TweenService:Create(chunk, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), { Size = Vector3.zero }):Play()
		Debris:AddItem(chunk, 0.85)
	end
	local root = rootPart()
	if root and not reduced() then
		for _ = 1, art.kind == "Vault" and 9 or 4 do
			local gem = PitModels.plain(folder, "Nucleo", v(0.7, 0.7, 0.7), art.kind == "Vault" and C.Gold or CORE, Enum.Material.Neon)
			gem.CFrame = cf(at + v(math.random() * 4 - 2, math.random() * 3, math.random() * 4 - 2)) * CFrame.Angles(0.7, 0.7, 0)
			TweenService:Create(gem, TweenInfo.new(0.42 + math.random() * 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = root.Position, Size = v(0.25, 0.25, 0.25) }):Play()
			Debris:AddItem(gem, 0.66)
		end
	end
	Sound.play("smash", art.kind == "Boss" and 0.7 or 0.95 + math.random() * 0.2)
end

local function markSpot(art)
	-- Alvo no pedaço que está fraco agora.
	local hot
	for piece in pairs(art.pieces) do if piece:GetAttribute("Hot") then hot = piece end end
	if art.kind == "Queue" then
		art.call(hot ~= nil)
		return
	end
	if not hot then return end
	if not art.target then
		art.target = Instance.new("Model")
		art.target.Name = "Alvo"
		for ring, color in ipairs({ DANGER, C.White, DANGER }) do
			local size = art.unit * ({ 0.62, 0.42, 0.22 })[ring]
			PitModels.plain(art.target, "Aro", v(0.2 + ring * 0.08, size, size), color, Enum.Material.Neon, Enum.PartType.Cylinder)
		end
		art.target.Parent = folder
	end
	art.hot = hot
	local at = cf(hot.Position + v(0, -hot.Size.Y * 0.2, hot.Size.Z * 0.56)) * CFrame.Angles(0, math.pi / 2, 0)
	for _, part in ipairs(art.target:GetChildren()) do part.CFrame = at end
end

-- O Rochedo do último andar fala enquanto apanha.
-- Legenda fixa acima do painel de mineração: balão no mundo sairia da tela do celular.
local function porterTalk(art)
	if not porter then
		porter = frame(gui, Color3.fromHex("#FFFDF8"), 10)
		porter.Name = "PorterTalk"
		porter.AnchorPoint = Vector2.new(0.5, 1)
		porter.Position = UDim2.new(0.5, 0, 1, -126)
		porter.Size = UDim2.new(1, -40, 0, 58)
		porter.ZIndex = 3
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(330, 58)
		limit.Parent = porter
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness = C.Shadow, 3
		edge.Parent = porter
		local who = words(porter, "Rochedo, porteiro", 12, Color3.fromHex("#B03A2E"), Theme.Font.Label, MIDDLE)
		who.Position, who.Size, who.ZIndex = UDim2.fromOffset(8, 5), UDim2.new(1, -16, 0, 14), 4
		local line = words(porter, "", 18, Color3.fromHex("#1B1A20"), Theme.Font.Label, MIDDLE)
		line.Name = "Line"
		line.Position, line.Size, line.ZIndex = UDim2.fromOffset(8, 20), UDim2.new(1, -16, 1, -24), 4
	end
	porter.Visible = false
	local said, turn = 0, 0
	return function(ratio)
		local line = 0
		for index, entry in ipairs(settings.LastWords) do if ratio <= entry.Life then line = index end end
		if line <= said then return end
		said = line
		if not art.model.Parent then return end
		porter.Line.Text = settings.LastWords[line].Text
		Theme.fitText(porter.Line, 18, 10)
		porter.Visible = true
		Theme.pop(porter, 0.06)
		turn += 1
		local mine = turn
		task.delay(4, function() if mine == turn then porter.Visible = false end end)
	end
end

-- "Z z z" subindo da pedra que cochilou.
local function snooze(art)
	local letter = Instance.new("BillboardGui")
	letter.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	letter.Name = "PitSnooze"
	letter.Size = UDim2.fromOffset(110, 50)
	letter.LightInfluence = 0
	letter.AlwaysOnTop = true
	letter.StudsOffset = v(1.6, 3, 0)
	letter.Adornee = art.parts[1].part
	letter.ResetOnSpawn = false
	local text = words(letter, "Z z z", 34, Color3.fromHex("#C9C2FF"), Theme.Font.Hero, MIDDLE)
	text.Size = UDim2.fromScale(1, 1)
	text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = C.Shadow
	letter.Parent = playerGui
	if not reduced() then TweenService:Create(letter, TweenInfo.new(1.3), { StudsOffset = v(2.6, 5, 0) }):Play() end
	Debris:AddItem(letter, 1.4)
end

-- Junta as peças do servidor (uma pedra grande são três) numa pedra desenhada só.
local function adopt(piece)
	local index, kind, depth = piece:GetAttribute("PitRock"), piece:GetAttribute("PitKind"), piece:GetAttribute("PitFloor")
	if not index or piece:GetAttribute("PitOwner") ~= player.UserId or not shaft then return end
	local art = rocks[index]
	if art and art.depth ~= depth then
		removeRock(index)
		art = nil
	end
	if not art then
		local spots = settings.Kinds[kind].Spots or 1
		local spot = piece:GetAttribute("PitSpot") or 1
		local middle = piece.Position - v((spot - (spots + 1) / 2) * piece.Size.X, 0, 0)
		local size = v(piece.Size.X * spots, piece.Size.Y, piece.Size.Z)
		art = PitModels.rock(kind, depth, size, math.random, { Turn = piece:GetAttribute("PitTurn"), Porter = kind == "Boss" and depth == settings.Bottom and not view.Day })
		art.kind, art.depth, art.pieces, art.unit = kind, depth, {}, piece.Size.X
		art.at = CFrame.lookAt(middle, v(center.X, middle.Y, center.Z))
		art.parts = PitModels.rest(art.model)
		art.phase = index * 1.7
		art.bump = 0
		art.model.Parent = folder
		rocks[index] = art
		if kind == "Boss" and depth == settings.Bottom and not view.Day then art.speak = porterTalk(art) end
		local turn = piece:GetAttribute("PitTurn")
		if turn then
			-- Número da senha, legível de qualquer lugar do elevador.
			local tag = Instance.new("SurfaceGui")
			tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			tag.Name = "PitTurn"
			tag.Face = Enum.NormalId.Front
			tag.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			tag.PixelsPerStud = 40
			tag.LightInfluence = 0
			tag.ResetOnSpawn = false
			tag.Adornee = art.ticket
			local number = words(tag, tostring(turn), 70, C.Ink, Theme.Font.Hero, MIDDLE)
			number.Size = UDim2.fromScale(1, 1)
			tag.Parent = playerGui
			art.tag = tag
		end
	end
	art.pieces[piece] = true
	local function life()
		if rocks[index] ~= art then return end
		local ratio = piece:GetAttribute("Life") / piece:GetAttribute("MaxLife")
		art.show(ratio)
		if ratio < (art.ratio or 1) then art.bump = 1 end -- só treme quando apanha, não quando cresce
		art.ratio = ratio
		if art.speak then art.speak(ratio) end
	end
	piece:GetAttributeChangedSignal("Life"):Connect(life)
	piece:GetAttributeChangedSignal("Asleep"):Connect(function()
		if rocks[index] == art and art.sleep then art.sleep(piece:GetAttribute("Asleep") == true) end
	end)
	piece:GetAttributeChangedSignal("Hot"):Connect(function() if rocks[index] == art then markSpot(art) end end)
	art.show(piece:GetAttribute("Life") / piece:GetAttribute("MaxLife"))
	markSpot(art)
	piece.Destroying:Connect(function()
		art.pieces[piece] = nil
		if not next(art.pieces) and rocks[index] == art then removeRock(index) end
	end)
end
local shafts = workspace:WaitForChild("PitShafts")
shafts.DescendantAdded:Connect(function(object) if object:IsA("BasePart") then task.defer(adopt, object) end end)

-- Mira do painel de mineração: aponta para a arte, porque a peça do servidor é invisível.
local artPointer = Instance.new("ObjectValue")
artPointer.Name = "GalaxyPitArt"
artPointer.Parent = player
playerGui:GetAttributeChangedSignal("GalaxyPitAim"):Connect(function()
	local art = rocks[playerGui:GetAttribute("GalaxyPitAim")]
	artPointer.Value = art and art.model or nil
end)

-- ---------- Desabamento ----------
local function warnFall(x, z, at)
	local spot = center + v(x, 0.08, z)
	local radius = settings.Cave.Radius
	local turn = CFrame.Angles(0, 0, math.pi / 2)
	local shade = PitModels.plain(folder, "Sombra", v(0.1, radius * 2, radius * 2), DANGER, Enum.Material.Neon, Enum.PartType.Cylinder)
	shade.CFrame = cf(spot) * turn
	shade.Transparency = 0.55
	local core = PitModels.plain(folder, "Sombra", v(0.14, 1, 1), C.Shadow, nil, Enum.PartType.Cylinder)
	core.CFrame = cf(spot) * turn
	core.Transparency = 0.25
	local time = math.max(0.05, at - serverNow())
	TweenService:Create(core, TweenInfo.new(time, Enum.EasingStyle.Linear), { Size = v(0.14, radius * 2, radius * 2) }):Play()
	local band = PitModels.band(view and view.Depth or 1)
	local boulder = PitModels.plain(folder, "Bloco", v(5, 5, 5), band.Rock:Lerp(C.Shadow, 0.2))
	boulder.CFrame = cf(spot + v(0, 46, 0)) * CFrame.Angles(0.6, 0.4, 0.2)
	table.insert(rubble, { part = boulder, spot = spot, at = at, time = time })
	task.delay(time, function()
		shade:Destroy()
		core:Destroy()
		if not boulder.Parent then return end
		Sound.play("smash", 0.7)
		for _ = 1, light() and 3 or 8 do
			local angle = math.random() * math.pi * 2
			local chunk = PitModels.plain(folder, "Caco", v(1, 1, 1) * (0.6 + math.random()), boulder.Color)
			chunk.CFrame = cf(spot + v(0, 1, 0))
			TweenService:Create(chunk, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = spot + v(math.cos(angle) * 5, 0.4, math.sin(angle) * 5), Size = Vector3.zero }):Play()
			Debris:AddItem(chunk, 0.4)
		end
		boulder:Destroy()
	end)
end

-- ---------- Personagens da descida ----------
local function placeModel(entry, frameAt)
	local parts, frames = {}, {}
	for _, item in ipairs(entry.parts) do
		table.insert(parts, item.part)
		table.insert(frames, frameAt * item.rest)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function updateFriend()
	if not (view and shaft and view.Cards.Friend) then return end
	if not friend then
		local model = PitModels.ghost()
		friend = { model = model, parts = PitModels.rest(model, 1.15), at = nil, dash = 0 }
		model.Parent = folder
	end
end

local moleBubble
local function setMole(on)
	if on and not mole and shaft then
		local model = PitModels.mole()
		mole = { model = model, parts = PitModels.rest(model, 1.7), bornAt = os.clock() }
		model.Parent = folder
		moleBubble = moleBubble or TalkBubble.new("GalaxyMoleTalk", 60)
	elseif not on and mole then
		mole.model:Destroy()
		mole = nil
		if moleBubble then moleBubble.gui.Enabled = false end
	end
end

-- ---------- Quadro a quadro ----------
local lastTick
local hiddenSides = {}
RunService.RenderStepped:Connect(function(dt)
	if not (view and shaft) then return end
	local now, clock = serverNow(), os.clock()
	-- Relógio.
	local left = view.Phase == "dig" and math.max(0, view.EndsAt - now) or view.Time
	local ratio = math.clamp(left / settings.MaxTime, 0, 1)
	fill.Size = UDim2.fromScale(ratio, 1)
	local urgent = left <= 10 and view.Phase == "dig"
	fill.BackgroundColor3 = view.Phase ~= "dig" and C.Gray or urgent and DANGER or left <= 20 and C.Orange or C.Teal
	timeLabel.Text = string.format("%.1f s", left)
	hudStroke.Color = urgent and DANGER or ACCENT
	if urgent and math.ceil(left) ~= lastTick then
		lastTick = math.ceil(left)
		Sound.play("alarm", 0.8 + (10 - lastTick) * 0.05)
		Theme.pop(track, 0.05)
	end
	-- Paredes, placa e vento.
	local camera = workspace.CurrentCamera
	if shaft.moving then
		local t = math.clamp((now - shaft.startsAt) / math.max(shaft.endsAt - shaft.startsAt, 0.01), 0, 1)
		local eased = t < 1 and t * t * (3 - 2 * t) or 1
		shaft.scroll = shaft.from + DROP * eased
		shaft.signs[1].y = 9.8 - (1 - eased) * DROP
		shaft.signs[2].y = 9.8 + eased * DROP
		if t >= 1 then shaft.moving = false end
		moveShaft()
		local speed = math.sin(t * math.pi)
		for _, streak in ipairs(shaft.streaks) do
			streak.part.Transparency = reduced() and 1 or 1 - speed * 0.6
			streak.part.CFrame = cf(center + v(streak.at.X, (streak.at.Y + clock * 90) % 44 - 4, streak.at.Z))
		end
		if camera and not reduced() then camera.FieldOfView = 70 + speed * 9 end
	end
	-- A parede entre a câmera e o elevador some.
	if camera then
		local offset = (camera.CFrame.Position - center) * v(1, 0, 1)
		for side = 1, SIDES do
			local out = offset.Magnitude > RADIUS - 2 and (CFrame.Angles(0, side / SIDES * math.pi * 2, 0) * v(0, 0, -1)):Dot(offset.Unit) > 0.35 or false
			if hiddenSides[side] ~= out then
				hiddenSides[side] = out
				for _, ring in ipairs(shaft.rows) do
					local entry = ring.sides[side]
					entry.panel.LocalTransparencyModifier = out and 1 or 0
					if entry.deco then entry.deco.LocalTransparencyModifier = out and 1 or 0 end
				end
			end
		end
	end
	-- Pedras: saem da parede quando o elevador chega e estremecem a cada golpe.
	local parts, frames = {}, {}
	for _, art in pairs(rocks) do
		local enter = view.LandsAt and view.Phase == "fall" and math.clamp((view.LandsAt - now) / 0.4, 0, 1) or 0
		if enter > 0 and reduced() then enter = 0 end
		art.bump = math.max(0, art.bump - dt * 7)
		local wobble = reduced() and 0 or art.bump
		local still = enter == 0 and wobble == 0
		if not (still and art.still) then
			art.still = still
			local at = art.at * cf(0, 0, enter * 13) * CFrame.Angles(wobble * 0.09, 0, math.sin(clock * 60) * wobble * 0.05)
			for _, item in ipairs(art.parts) do
				table.insert(parts, item.part)
				table.insert(frames, at * item.rest)
			end
		end
		if art.target then
			local size = 1 + (reduced() and 0 or math.sin(clock * 8) * 0.1)
			for ring, part in ipairs(art.target:GetChildren()) do
				local base = art.unit * ({ 0.62, 0.42, 0.22 })[ring] * size
				part.Size = v(part.Size.X, base, base)
			end
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	-- Blocos caindo do teto: aceleram até a sombra.
	for index = #rubble, 1, -1 do
		local fall = rubble[index]
		if not fall.part.Parent or now >= fall.at then
			table.remove(rubble, index)
		else
			local t = 1 - math.clamp((fall.at - now) / fall.time, 0, 1)
			fall.part.CFrame = cf(fall.spot + v(0, 46 * (1 - t * t) + 2, 0)) * CFrame.Angles(t * 4, t * 3, 0)
		end
	end
	-- Amigo imaginário e toupeira.
	local root = rootPart()
	if friend and root then
		local goal = root.Position + root.CFrame.RightVector * 3.4 + v(0, 1.6 + math.sin(clock * 2.4) * 0.35, 0)
		friend.at = friend.at and friend.at:Lerp(goal, math.min(1, dt * 7)) or goal
		friend.dash = math.max(0, friend.dash - dt * 4)
		local position = friend.goal and friend.at:Lerp(friend.goal, math.sin(friend.dash * math.pi) * 0.7) or friend.at
		local target = friend.goal or root.Position + root.CFrame.LookVector * 10
		placeModel(friend, CFrame.lookAt(position, v(target.X, position.Y, target.Z)))
	end
	if mole then
		local rise = reduced() and 1 or math.clamp((clock - mole.bornAt) / 0.3, 0, 1)
		local at = center + v(8.5, -3 + rise * 5.6 + math.sin(clock * 3) * 0.08, -7)
		placeModel(mole, CFrame.lookAt(at, v(center.X, at.Y, center.Z + 6)))
	end
end)

-- ---------- Parada: cartas ----------
local stopScreen = frame(gui, C.Shadow)
stopScreen.Name = "Stop"
stopScreen.BackgroundTransparency = 0.22
stopScreen.Active = true
stopScreen.Size = UDim2.new(1, 0, 1, 120)
stopScreen.Position = UDim2.fromOffset(0, -60)
stopScreen.ZIndex = 6
stopScreen.Visible = false
local stopBody
local picks = {} -- ações das teclas 1 a 4
local lastPick = 0
local function pick(choice)
	if not view or view.Phase ~= "stop" or os.clock() - lastPick < 0.35 then return end
	lastPick = os.clock()
	remote:FireServer("Pick", choice)
end

local function cardButton(parent, id, row, index)
	local card = cardById[id]
	local tone = Color3.fromHex(rarity[card.Rarity].Color)
	local button = Theme.action(parent, "", C.Bone, { Radius = 8, Name = "Card" .. index })
	local face = button:FindFirstChild("Face")
	Theme.getLabel(button).Visible = false
	Theme.stroke(face, tone, card.Rarity == 3 and 4 or 3)
	local band = frame(face, tone, 6)
	band.ZIndex = 2
	local tag = words(band, Theme.upper(rarity[card.Rarity].Name), 14, C.Ink, Theme.Font.Label, MIDDLE)
	tag.Size = UDim2.fromScale(1, 1)
	local badge = Theme.badge(face, card.Icon, tone, row and 58 or 78)
	badge.ZIndex = 3
	local name = words(face, card.Name, 22, C.Ink, Theme.Font.Hero, row and LEFT or MIDDLE)
	name.ZIndex = 3
	Theme.fitText(name, 22, 11)
	local text = words(face, card.Text, 16, C.Graphite, Theme.Font.Body, row and LEFT or MIDDLE)
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.ZIndex = 3
	Theme.fitText(text, 16, 9)
	local owned = view.Cards[id]
	local have = words(face, owned and "Você tem " .. owned or "", 13, C.Teal, Theme.Font.Label, row and RIGHT or MIDDLE)
	have.ZIndex = 3
	if row then
		band.Position = UDim2.new(1, -92, 0, 6)
		band.Size = UDim2.fromOffset(86, 20)
		badge.Position = UDim2.new(0, 10, 0.5, -29)
		name.Position = UDim2.fromOffset(80, 6)
		name.Size = UDim2.new(1, -178, 0, 26)
		text.Position = UDim2.fromOffset(80, 33)
		text.Size = UDim2.new(1, -92, 1, -40)
		have.AnchorPoint = Vector2.new(1, 1)
		have.Position = UDim2.new(1, -8, 1, -4)
		have.Size = UDim2.fromOffset(86, 16)
	else
		band.Position = UDim2.fromOffset(8, 8)
		band.Size = UDim2.new(1, -16, 0, 22)
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = UDim2.new(0.5, 0, 0, 38)
		name.Position = UDim2.fromOffset(8, 120)
		name.Size = UDim2.new(1, -16, 0, 26)
		text.Position = UDim2.fromOffset(10, 148)
		text.Size = UDim2.new(1, -20, 0, 56)
		have.Position = UDim2.new(0, 8, 1, -20)
		have.Size = UDim2.new(1, -16, 0, 16)
		if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then Theme.keyHint(button, tostring(index)) end
	end
	return button
end

local stopNote -- bilhete da Vó achado agora: aparece no alto da parada
-- Papel dobrado com o bilhete, no lugar do título.
local function drawNote(parent, note, height)
	local paper = frame(parent, Color3.fromHex("#FFF6DC"), 4)
	paper.Name = "Note"
	paper.Position = UDim2.fromOffset(0, 0)
	paper.Size = UDim2.new(1, 0, 0, height)
	paper.Rotation = -0.6
	Theme.stroke(paper, C.Ink, 2)
	local tape = frame(paper, C.Brick, 2)
	tape.AnchorPoint = Vector2.new(0.5, 0.5)
	tape.Position = UDim2.fromScale(0.5, 0)
	tape.Size = UDim2.fromOffset(74, 16)
	tape.Rotation = -3
	local icon = Theme.badge(paper, "scarf", C.Brick, 54)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 12, 0.5, 2)
	local head = words(paper, "Bilhete na parede · andar " .. note.Depth, 15, C.Brick)
	head.Position = UDim2.fromOffset(78, 8)
	head.Size = UDim2.new(1, -90, 0, 18)
	Theme.fitText(head, 15, 8)
	local text = words(paper, note.Text, 19, C.Ink, Theme.Font.Body)
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Position = UDim2.fromOffset(78, 27)
	text.Size = UDim2.new(1, -90, 1, -32)
	Theme.fitText(text, 19, 9)
end

local stopNews -- { Depth, Text }: recorde ou Rochedo vencido na chegada a esta parada, vira o título dela
local function drawStop()
	if stopBody then stopBody:Destroy() end
	table.clear(picks)
	stopScreen.Visible = view ~= nil and view.Phase == "stop"
	setMole(stopScreen.Visible and view.Deal ~= nil)
	playerGui:SetAttribute("GalaxyPitStop", stopScreen.Visible or nil)
	if not stopScreen.Visible then return end
	shout.Visible = false -- o letreiro ficaria embolado atrás das cartas
	local size = gui.AbsoluteSize
	local row = size.X < 640 -- celular em pé: cartas deitadas, uma embaixo da outra
	local options = view.Options or {}
	local deal = view.Deal and dealById[view.Deal.Id]
	local width = row and 372 or math.max(640, #options * 184 - 12)
	local cards = row and #options * 100 or 236
	local note = stopNote and stopNote.Depth == view.Depth and stopNote or nil
	local top = note and (row and 116 or 104) or 64 -- o bilhete ocupa o lugar do título
	local height = top + cards + (deal and 82 or 0) + 66
	stopBody = frame(stopScreen)
	stopBody.Name = "Body"
	stopBody.AnchorPoint = Vector2.new(0.5, 0.5)
	stopBody.Position = UDim2.new(0.5, 0, 0.5, row and 34 or size.Y < 500 and 24 or 30)
	stopBody.Size = UDim2.fromOffset(width, height)
	local scale = Instance.new("UIScale")
	scale.Scale = math.min(1.08, (size.X - 16) / width, (size.Y - (row and 96 or size.Y < 500 and 70 or 110)) / height)
	scale.Parent = stopBody
	local first = view.Cleared == 0
	local news = stopNews and stopNews.Depth == view.Depth and stopNews.Text
	if note then drawNote(stopBody, note, top - 12) end
	local title = words(stopBody, note and "" or first and "Escolha a primeira carta" or news or "Parada no andar " .. view.Depth, 32, news and C.Gold or C.White, Theme.Font.Hero, MIDDLE)
	title.Size = UDim2.new(1, 0, 0, 36)
	Theme.fitText(title, 32, 14)
	local detail = words(stopBody, note and "" or first and "Presente da Toupeira do Norte" or (news and "Parada no andar " .. view.Depth .. ". " or "") .. (view.Day and "Escolha uma carta e continue descendo" or "Escolha uma carta e continue, ou suba com tudo"), 17, C.Bone, Theme.Font.Body, MIDDLE)
	detail.Position = UDim2.fromOffset(0, 36)
	detail.Size = UDim2.new(1, 0, 0, 22)
	Theme.fitText(detail, 17, 10)
	local cardWidth = (width + 12) / math.max(#options, 1) - 12
	for index, id in ipairs(options) do
		local button = cardButton(stopBody, id, row, index)
		button.Position = row and UDim2.fromOffset(0, top + (index - 1) * 100) or UDim2.fromOffset((index - 1) * (cardWidth + 12), top)
		button.Size = row and UDim2.new(1, 0, 0, 92) or UDim2.fromOffset(cardWidth, 228)
		button.Activated:Connect(function() pick(index) end)
		picks[index] = index
		if not reduced() then
			-- Entram uma depois da outra.
			local rest = button.Position
			button.Position = rest + UDim2.fromOffset(0, 40)
			TweenService:Create(button, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (index - 1) * 0.05), { Position = rest }):Play()
		end
		if index == 1 and UserInputService:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = button end
	end
	local y = top + cards
	if deal then
		local offer = Theme.action(stopBody, "", Color3.fromHex("#5B4A6B"), { Radius = 8, Name = "Deal" })
		offer.Position = UDim2.fromOffset(0, y)
		offer.Size = UDim2.new(1, 0, 0, 74)
		Theme.getLabel(offer).Visible = false
		local face = offer:FindFirstChild("Face")
		Theme.stroke(face, C.Gold, 2)
		local badge = Theme.badge(face, "mole", C.Gold, 52)
		badge.Position = UDim2.fromOffset(10, 9)
		badge.ZIndex = 3
		local card = view.Deal.Card and cardById[view.Deal.Card]
		local who = words(face, settings.Mole .. " propõe:", 14, C.Gold)
		who.Position = UDim2.fromOffset(74, 6)
		who.Size = UDim2.new(1, -90, 0, 18)
		who.ZIndex = 3
		local text = words(face, card and deal.Text:gsub("esta carta", card.Name) .. " (" .. card.Text .. ")" or deal.Text, 18, C.White, Theme.Font.Body)
		text.TextWrapped = true
		text.Position = UDim2.fromOffset(74, 24)
		text.Size = UDim2.new(1, (card and -140 or -84), 0, 42)
		text.ZIndex = 3
		Theme.fitText(text, 18, 9)
		if card then
			local prize = Theme.badge(face, card.Icon, Color3.fromHex(rarity[card.Rarity].Color), 50)
			prize.AnchorPoint = Vector2.new(1, 0)
			prize.Position = UDim2.new(1, -10, 0, 10)
			prize.ZIndex = 3
		end
		offer.Activated:Connect(function() pick("Deal") end)
		if moleBubble and mole then
			moleBubble.gui.StudsOffset = v(0, 4, 0)
			moleBubble:Say(mole.parts[1].part, "Psiu! Quer trocar?")
		end
		y += 82
	end
	local canReroll = view.Rerolls > 0
	if not first then
		local up = Theme.action(stopBody, view.Day and "Parar no andar " .. view.Cleared or "Subir com " .. plural(view.Cores, "Núcleo", "Núcleos") .. " e " .. Theme.compact(view.Credits or 0) .. " Cr",
			view.Day and C.SteelGray or C.Moss, { TextSize = 19, Name = "GoUp" })
		up.Position = UDim2.fromOffset(0, y + 6)
		up.Size = UDim2.new(canReroll and 0.68 or 1, canReroll and -8 or 0, 0, 52)
		up.Activated:Connect(function()
			if os.clock() - lastPick < 0.35 then return end
			lastPick = os.clock()
			remote:FireServer("Leave")
		end)
	end
	if canReroll then
		local swap = Theme.action(stopBody, "Trocar cartas (" .. view.Rerolls .. ")", CORE, { TextSize = 17, Name = "Reroll" })
		swap.Position = UDim2.new(first and 0 or 0.68, 0, 0, y + 6)
		swap.Size = UDim2.new(first and 1 or 0.32, 0, 0, 52)
		swap.Activated:Connect(function() remote:FireServer("Reroll") end)
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not view or view.Phase ~= "stop" or UserInputService:GetFocusedTextBox() then return end
	local number = ({ One = 1, Two = 2, Three = 3, Four = 4 })[input.KeyCode.Name]
	if number and picks[number] then pick(number) end
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if stopScreen.Visible then drawStop() end end)

-- Desistir pede confirmação: no meio de um andar só parte do tesouro sobe.
local confirmUntil = 0
quit.Activated:Connect(function()
	if os.clock() < confirmUntil then
		confirmUntil = 0
		remote:FireServer("Leave")
		return
	end
	confirmUntil = os.clock() + 3
	local keep = math.min(1, settings.Keep + ((ClientState.Get() or {}).Sky and ClientState.Get().Sky.Mole5 and 0.25 or 0))
	Theme.setText(quit, view and view.Day and "Parar aqui?" or "Perder " .. math.round((1 - keep) * 100) .. "%?")
	Theme.setTint(quit, C.Brick)
	task.delay(3, function()
		if os.clock() < confirmUntil then return end
		Theme.setText(quit, "Desistir")
		Theme.setTint(quit, C.SteelGray)
	end)
end)

-- ---------- Janelas: entrada e resultado ----------
local lobby = Theme.window(windowGui, settings.Name, { Accent = ACCENT, MaxSize = Vector2.new(700, 470), Icon = "pit" })
local result = Theme.window(windowGui, "De volta à superfície", { Accent = ACCENT, MaxSize = Vector2.new(620, 470), Icon = "pit" })
local function openWindow(parts)
	playerGui:SetAttribute("GalaxyMenuOpen", true)
	playerGui:SetAttribute("GalaxyHangarOpen", true)
	Theme.openWindow(parts)
end
local function closeWindow(parts, after)
	Theme.closeWindow(parts, function()
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		playerGui:SetAttribute("GalaxyHangarOpen", false)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(windowGui) then GuiService.SelectedObject = nil end
		if after then after() end
	end)
end
for _, parts in ipairs({ lobby, result }) do
	parts.Close.Activated:Connect(function() closeWindow(parts) end)
	parts.Overlay.Activated:Connect(function() closeWindow(parts) end)
end
local dailyView -- telas do desafio do dia (DailyView)
local function closeAll()
	for _, parts in ipairs({ lobby, result, dailyView.window, dailyView.result }) do if parts.Overlay.Visible then closeWindow(parts) end end
end
UserInputService.InputBegan:Connect(function(input) if input.KeyCode == Enum.KeyCode.ButtonB then closeAll() end end)
playerGui:GetAttributeChangedSignal("GalaxyMenuClose"):Connect(closeAll)
local function goDown(parts) closeWindow(parts, function() remote:FireServer("Enter") end) end
local function clearBody(parts)
	for _, child in ipairs(parts.Body:GetChildren()) do child:Destroy() end
end
-- Conteúdo que rola por cima dos botões, que ficam sempre no rodapé (celular deitado).
local function scrollArea(parts, footer)
	local area = Instance.new("ScrollingFrame")
	area.BackgroundTransparency = 1
	area.BorderSizePixel = 0
	area.ScrollBarThickness = 6
	area.ScrollBarImageColor3 = C.Dust
	area.Size = UDim2.new(1, 0, 1, -footer)
	area.Parent = parts.Body
	return area
end

-- Porta seguinte: a primeira licença que ainda pede um andar mais fundo.
local function nextDoor(s)
	for _, zone in ipairs(Config.Zones) do
		if zone.Depth and s.PitBest < zone.Depth then return zone.Depth, zone.Name, ArtStyle.planetIcon(zone.Planet), Color3.fromHex(zone.Color) end
	end
	if s.PitBest < settings.Bottom then return settings.Bottom, "o fundo de verdade", "pit", ACCENT end
	return nil
end
-- Estrela mais barata que já pode ser comprada na ordem de cada constelação.
local function nextStar(s)
	local best
	for _, group in ipairs(Config.Sky) do
		for _, star in ipairs(group.Stars) do
			if not s.Sky[star.Id] then
				if not best or star.Cost < best.Cost then best = star end
				break
			end
		end
	end
	return best
end

local function goalLine(parent, y, icon, color, text, ratio, note)
	local line = frame(parent, C.Graphite, 6)
	line.Position = UDim2.fromOffset(0, y)
	line.Size = UDim2.new(1, 0, 0, 52)
	local badge = Theme.badge(line, icon, color, 38)
	badge.Position = UDim2.fromOffset(8, 7)
	local label = words(line, text, 17, C.Chalk)
	label.Position = UDim2.fromOffset(56, 5)
	label.Size = UDim2.new(1, -66, 0, 21)
	Theme.fitText(label, 17, 9)
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(56, 29)
	bar.Size = UDim2.new(1, -66, 0, 16)
	bar.Parent = line
	local inside = Instance.new("Frame")
	inside.BackgroundColor3 = ratio >= 1 and C.Moss or color
	inside.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
	inside.Parent = bar
	Theme.meter(bar, inside)
	local count = words(bar, note, 12, C.White, Theme.Font.Mono, MIDDLE)
	count.Size = UDim2.fromScale(1, 1)
	count.ZIndex = 5
	count.TextStrokeTransparency = 0.2
	count.TextStrokeColor3 = C.Shadow
	return line
end

-- Corte do buraco: doze faixas, com o mundo que passa por cima de cada uma.
local function depthMap(parent, y, s)
	local map = frame(parent)
	map.Position = UDim2.fromOffset(0, y)
	map.Size = UDim2.new(1, 0, 0, 86)
	local count = #settings.Rooms
	for index, room in ipairs(settings.Rooms) do
		local from = (index - 1) * settings.Boss
		local band = PitModels.band(from + 1)
		local done = s.PitBest >= index * settings.Boss
		local block = frame(map, band.A:Lerp(C.Ink, done and 0.05 or 0.62))
		block.Position = UDim2.new((index - 1) / count, 1, 0, 38)
		block.Size = UDim2.new(1 / count, -2, 0, 30)
		local number = words(block, tostring(index * settings.Boss), 13, done and Theme.contrastText(band.A) or C.Dust, Theme.Font.Mono, MIDDLE)
		number.Size = UDim2.fromScale(1, 1)
		Theme.fitText(number, 13, 6)
		if index < count then
			local icon = Theme.illustration(map, ArtStyle.planetIcon(room.World), C.Bone)
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new((index - 0.5) / count, 0, 0, 4)
			local scale = Instance.new("UIScale")
			scale.Scale = 0.8
			scale.Parent = icon
		end
	end
	local function pin(depth, text, color, top)
		local marker = frame(map, color)
		marker.AnchorPoint = Vector2.new(0.5, 0)
		marker.Position = UDim2.new(math.clamp(depth / (count * settings.Boss), 0.004, 0.996), 0, 0, 34)
		marker.Size = UDim2.fromOffset(4, 38)
		marker.ZIndex = 4
		local label = words(map, text, 13, color, Theme.Font.Label, MIDDLE)
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(math.clamp(depth / (count * settings.Boss), 0.09, 0.91), 0, 0, top)
		label.Size = UDim2.fromOffset(120, 15)
	end
	pin(s.PitBest, "Você: " .. s.PitBest, C.Gold, 72)
end

dailyView = DailyView.new({ gui = windowGui, frame = frame, words = words, scrollArea = scrollArea, clearBody = clearBody,
	openWindow = openWindow, closeWindow = closeWindow, goalLine = goalLine,
	start = function(parts) closeWindow(parts, function() remote:FireServer("Daily") end) end })
for _, parts in ipairs({ dailyView.window, dailyView.result }) do
	parts.Close.Activated:Connect(function() closeWindow(parts) end)
	parts.Overlay.Activated:Connect(function() closeWindow(parts) end)
end

local function drawLobby()
	clearBody(lobby)
	local s = ClientState.Get()
	if not s then return end
	local short = lobby.Body.AbsoluteSize.Y < 300
	local body = scrollArea(lobby, short and 50 or 64)
	local zone
	for _, entry in ipairs(Config.Zones) do if entry.Id == settings.Zone then zone = entry end end
	local open = s.Zones and s.Zones[settings.Zone]
	local intro = words(body, s.PitBest == 0 and "Quebre as pedras antes do tempo acabar. A cada 5 andares, escolha uma carta ou suba com o tesouro."
		or "Cada descida é diferente. Quanto mais fundo, mais Núcleos.", 16, C.Chalk, Theme.Font.Body, MIDDLE)
	intro.Size = UDim2.new(1, 0, 0, 36)
	intro.TextWrapped = true
	Theme.fitText(intro, 16, 9)
	depthMap(body, 38, s)
	local tiles = {
		{ "Começa no andar", tostring(s.PitStart + 1), C.Teal },
		{ "Sua força rende até", "andar " .. s.PitLevel, C.Orange },
		{ "Seus Núcleos", Theme.compact(s.Cores), CORE },
	}
	for index, tile in ipairs(tiles) do
		local box = frame(body, C.Graphite, 6)
		box.Position = UDim2.new((index - 1) / 3, index == 1 and 0 or 4, 0, 132)
		box.Size = UDim2.new(1 / 3, index == 2 and -8 or -4, 0, 58)
		local strip = frame(box, tile[3], 2)
		strip.Size = UDim2.new(1, 0, 0, 4)
		local caption = words(box, tile[1], 13, C.Dust, Theme.Font.Body, MIDDLE)
		caption.Position = UDim2.fromOffset(4, 7)
		caption.Size = UDim2.new(1, -8, 0, 17)
		Theme.fitText(caption, 13, 7)
		local value = words(box, tile[2], 24, C.White, Theme.Font.Hero, MIDDLE)
		value.Position = UDim2.fromOffset(4, 24)
		value.Size = UDim2.new(1, -8, 0, 30)
		Theme.fitText(value, 24, 10)
	end
	local y = 198
	local door, name, icon, color = nextDoor(s)
	if door then
		goalLine(body, y, icon, color, "Andar " .. door .. " abre " .. (door == settings.Bottom and name or "a rota de " .. name), s.PitBest / door, s.PitBest .. "/" .. door)
		y += 58
	end
	local names = {}
	for _, other in ipairs(Players:GetPlayers()) do
		local best = other:GetAttribute("PitBest") or 0
		if other ~= player and best > 0 then table.insert(names, { other.DisplayName, best }) end
	end
	table.sort(names, function(a, b) return a[2] > b[2] end)
	if #names > 0 then
		local text = {}
		for index = 1, math.min(3, #names) do table.insert(text, names[index][1] .. " no " .. names[index][2]) end
		local others = words(body, "Neste servidor: " .. table.concat(text, " · "), 14, C.Dust, Theme.Font.Body, MIDDLE)
		others.Position = UDim2.fromOffset(0, y)
		others.Size = UDim2.new(1, 0, 0, 20)
		Theme.fitText(others, 14, 8)
		y += 24
	end
	body.CanvasSize = UDim2.fromOffset(0, y)
	local down = Theme.action(lobby.Body, open and "Descer" or "Abre com " .. zone.Name, open and C.Orange or C.Gray, { TextSize = 26, Name = "Descend" })
	down.AnchorPoint = Vector2.new(0, 1)
	down.Position = UDim2.fromScale(0, 1)
	down.Size = UDim2.new(open and 0.6 or 1, open and -6 or 0, 0, short and 42 or 56)
	down.Activated:Connect(function() if open then goDown(lobby) end end)
	if open then
		local left = DailyView.triesLeft(s)
		local challenge = Theme.action(lobby.Body, "Desafio do dia" .. (left > 0 and " (" .. left .. ")" or ""), Color3.fromHex("#2F7FC2"), { TextSize = 20, Name = "OpenDaily" })
		challenge.AnchorPoint = Vector2.new(1, 1)
		challenge.Position = UDim2.fromScale(1, 1)
		challenge.Size = UDim2.new(0.4, -2, 0, short and 42 or 56)
		challenge.Activated:Connect(function() closeWindow(lobby, dailyView.open) end)
	end
	if UserInputService:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = down end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if prompt.Name ~= "OpenPit" or (who and who ~= player) or view then return end
	if playerGui:GetAttribute("GalaxyMenuOpen") or playerGui:GetAttribute("GalaxyCutscene") then return end
	drawLobby()
	openWindow(lobby)
end)

local pageFound -- andar do Rochedo cuja página do diário apareceu nesta descida
local function drawResult(over)
	clearBody(result)
	local s = ClientState.Get()
	local short = result.Body.AbsoluteSize.Y < 300
	local body = scrollArea(result, short and 50 or 62)
	local safe = over.Result == "left"
	local title = words(body, safe and "Subiu com tudo!" or over.Result == "timeout" and "O tempo acabou no andar " .. over.Depth or "Você desistiu", 30, safe and C.Mint or C.Orange, Theme.Font.Hero, MIDDLE)
	title.Size = UDim2.new(1, 0, 0, 36)
	Theme.fitText(title, 30, 14)
	local kept = over.Lesson and " Você aprendeu: +" .. math.round(over.Lesson * 100) .. "% de força contra este Rochedo."
		or safe and "" or " Guardou " .. math.round(over.Kept * 100) .. "% do tesouro."
	local detail = words(body, (over.Record and "Recorde novo: andar " .. over.Best .. "!" or "Venceu " .. plural(over.Cleared, "andar", "andares") .. ". Recorde: " .. over.Best .. ".") .. kept, 17, over.Record and C.Gold or C.Chalk, Theme.Font.Body, MIDDLE)
	detail.Position = UDim2.fromOffset(0, 36)
	detail.Size = UDim2.new(1, 0, 0, 24)
	Theme.fitText(detail, 17, 9)
	for index, tile in ipairs({ { "core", CORE, over.Prize.Cores, "Núcleos" }, { "coin", C.Gold, over.Prize.Credits, "Créditos" } }) do
		local box = frame(body, C.Graphite, 6)
		box.Position = UDim2.new((index - 1) / 2, index == 2 and 4 or 0, 0, 66)
		box.Size = UDim2.new(0.5, -4, 0, 66)
		local badge = Theme.badge(box, tile[1], tile[2], 48)
		badge.Position = UDim2.fromOffset(9, 9)
		local value = words(box, "+0", 28, C.White, Theme.Font.Hero)
		value.Position = UDim2.fromOffset(68, 6)
		value.Size = UDim2.new(1, -76, 0, 34)
		Theme.fitText(value, 28, 12)
		local caption = words(box, tile[4], 14, C.Dust, Theme.Font.Body)
		caption.Position = UDim2.fromOffset(68, 40)
		caption.Size = UDim2.new(1, -76, 0, 18)
		if reduced() then
			value.Text = "+" .. Theme.compact(tile[3])
		else
			local count = Instance.new("NumberValue")
			count.Changed:Connect(function(n) value.Text = "+" .. Theme.compact(math.floor(n)) end)
			local tween = TweenService:Create(count, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.15), { Value = tile[3] })
			tween.Completed:Once(function() value.Text = "+" .. Theme.compact(tile[3]) count:Destroy() end)
			tween:Play()
		end
	end
	local y = 140
	local ready = false
	if s then
		local tip = over.Result == "timeout" and StrengthTip.of(Config, s)
		if tip then
			goalLine(body, y, tip.Icon, C.Orange, "Mais força agora: " .. tip.Text, tip.Cost > 0 and s.Credits / tip.Cost or 1,
				tip.Cost == 0 and "já dá, sem custo" or tip.Paid and "já dá para pagar" or Theme.compact(s.Credits) .. "/" .. Theme.compact(tip.Cost) .. " Cr").Name = "StrengthTip"
			y += 58
		end
		local star = nextStar(s)
		if star then
			ready = s.Cores >= star.Cost
			goalLine(body, y, "sky", CORE, ready and "Dá para acender: " .. star.Text or "Próxima estrela: " .. star.Text, s.Cores / star.Cost, Theme.compact(s.Cores) .. "/" .. Theme.compact(star.Cost))
			y += 58
		end
		local door, name, icon, color = nextDoor(s)
		if door then
			goalLine(body, y, icon, color, door - s.PitBest <= 5 and "Falta pouco para " .. name .. "!" or "Rumo a " .. name, s.PitBest / door, "andar " .. s.PitBest .. "/" .. door)
			y += 58
		end
	end
	local page = pageFound and settings.Rooms[pageFound // settings.Boss]
	if page then
		local paper = frame(body, C.Bone, 4)
		paper.Position = UDim2.fromOffset(0, y)
		paper.Size = UDim2.new(1, 0, 0, 66)
		local head = words(paper, "Página do diário · " .. page.Title, 14, C.Brick)
		head.Position = UDim2.fromOffset(12, 4)
		head.Size = UDim2.new(1, -24, 0, 18)
		local text = words(paper, page.Text, 15, C.Ink, Theme.Font.Body)
		text.TextWrapped = true
		text.Position = UDim2.fromOffset(12, 22)
		text.Size = UDim2.new(1, -24, 0, 40)
		Theme.fitText(text, 15, 8)
		y += 72
	end
	pageFound = nil
	body.CanvasSize = UDim2.fromOffset(0, y)
	local again = Theme.action(result.Body, "Descer de novo", C.Orange, { TextSize = 22, Name = "Again" })
	again.AnchorPoint = Vector2.new(0, 1)
	again.Position = UDim2.fromScale(0, 1)
	again.Size = UDim2.new(0.6, -6, 0, short and 42 or 54)
	again.Activated:Connect(function() goDown(result) end)
	local sky = Theme.action(result.Body, ready and "Acender estrela" or "Ver o Céu", ready and CORE or C.Teal, { TextSize = 19, Name = "OpenSky" })
	sky.AnchorPoint = Vector2.new(1, 1)
	sky.Position = UDim2.fromScale(1, 1)
	sky.Size = UDim2.new(0.4, -2, 0, short and 42 or 54)
	sky.Activated:Connect(function()
		closeWindow(result, function() playerGui:SetAttribute("GalaxySkyRequest", "Constelações#" .. os.clock()) end)
	end)
	if UserInputService:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = again end
	openWindow(result)
	if over.Record then Theme.confetti(windowGui, 40) end
	Sound.play(over.Record and "victory" or safe and "reward" or "over")
end

-- ---------- Mensagens do servidor ----------
local handlers = {}
local function arrive()
	fallTo(view.LandsAt)
	updateFriend()
	local kind = settings.Kinds[view.Floor]
	if view.Floor == "Boss" then
		announce("ROCHEDO DO ANDAR " .. view.Depth, view.Lesson > 0 and "Você já conhece ele: +" .. math.round(view.Lesson * 100) .. "% de força" or kind.Hint, DANGER, 2.4)
	elseif kind.From == view.Depth and view.Depth > view.Best and not view.Day then
		-- Estreia: a primeira vez que este tipo de andar aparece na campanha.
		announce("NOVIDADE: " .. Theme.upper(kind.Name), kind.Hint, C.Gold, 2.8)
		Sound.play("page")
	elseif view.Floor ~= "Normal" then
		announce(Theme.upper(kind.Name), kind.Hint, view.Floor == "Vault" and C.Gold or view.Floor == "Cave" and C.Orange or C.White, 1.5)
	end
end
function handlers.enter(message)
	clearScene()
	center, digWorld = message.Center, message.World
	table.clear(hiddenSides)
	setDigging(true)
	lastTick = nil
	buildShaft()
	moveShaft()
	for _, object in ipairs(shafts:GetDescendants()) do if object:IsA("BasePart") then adopt(object) end end
	if view.Phase == "fall" then
		arrive()
		local twist = view.Day and PitDaily.twist(Config, view.Day)
		if twist then announce(Theme.upper(twist.Name), twist.Text, Color3.fromHex("#8FD0FF"), 2.4)
		elseif view.Floor == "Normal" then announce("SEGURA!", "Quebre tudo antes do tempo acabar", C.White, 1.4) end
	end
	Sound.play("open", 0.7)
end
function handlers.floor(message)
	arrive()
	if message.Picked and message.Picked ~= "Deal" then
		local card = cardById[message.Picked]
		if view.Floor == "Normal" then announce(card.Name, card.Text, Color3.fromHex(rarity[card.Rarity].Color), 1.4) end
		Sound.play("reward", 1.3)
	end
end
function handlers.cleared(message)
	if view.Day then
		-- No desafio não há Núcleos: o que se comemora é o Selo.
		stopNews = message.Boss and { Depth = message.Depth, Text = "ROCHEDO VENCIDO!" } or nil
		if table.find(settings.Daily.Stamps, view.Cleared) then
			announce("SELO DO DIA!", "Andar " .. view.Cleared .. " vencido", C.Gold, 1.8)
			Theme.pop(lootBox, 0.25)
			Theme.confetti(gui, 30)
			Sound.play("victory", 1.2)
		elseif message.Boss then
			announce("ROCHEDO VENCIDO!", nil, C.Gold, 1.6)
			Sound.play("victory")
		end
		return
	end
	if message.Boss and message.New then pageFound = message.Depth end
	stopNote = message.New and noteAt[message.Depth] or nil
	if stopNote then Sound.play("page") end
	local cores = math.max(1, math.floor(message.Cores + 0.5))
	Theme.pop(lootBox, 0.15)
	local pop = words(gui, "+" .. plural(cores, "Núcleo", "Núcleos"), 24, message.New and C.Gold or CORE, Theme.Font.Hero, MIDDLE)
	pop.AnchorPoint = Vector2.new(0.5, 0)
	pop.Position = UDim2.new(0.5, 0, 0, 100)
	pop.Size = UDim2.fromOffset(280, 30)
	pop.TextStrokeTransparency = 0.1
	pop.TextStrokeColor3 = C.Shadow
	TweenService:Create(pop, TweenInfo.new(reduced() and 0.01 or 0.7), { Position = UDim2.new(0.5, 0, 0, 80) }):Play()
	Debris:AddItem(pop, 0.9)
	stopNews = message.Boss and { Depth = message.Depth, Text = "ROCHEDO VENCIDO!" } or message.New and not handlers.told and { Depth = message.Depth, Text = "RECORDE NOVO!" } or nil
	if message.New and not handlers.told then
		handlers.told = true
		announce("RECORDE NOVO!", "Andar inédito paga em dobro", C.Gold, 1.6)
		Sound.play("reward", 1.4)
		Theme.confetti(gui, 30)
	elseif message.Boss then
		Sound.play("victory")
		announce("ROCHEDO VENCIDO!", message.New and "Tinha uma página de diário embaixo dele" or nil, C.Gold, 2)
		Theme.confetti(gui, 40)
	end
end
function handlers.stop()
	Sound.play("open", 1.2)
end
function handlers.land()
	Sound.play("land")
	for _, art in pairs(rocks) do if art.speak then task.delay(1.4, art.speak, 1) end end -- depois do letreiro
	local camera = workspace.CurrentCamera
	if camera then camera.FieldOfView = 70 end
end
function handlers.warn(message) warnFall(message.X, message.Z, message.At) end
-- O aviso pode chegar depois das pedras do andar seguinte, que usam os mesmos números:
-- sem conferir o andar, ele apagaria da tela uma pedra que ainda está lá.
function handlers.broken(message)
	local art = rocks[message.Rock]
	if art and art.depth == message.Depth then shatter(message.Rock) end
end
function handlers.split() Sound.play("split", 0.9 + math.random() * 0.2) end
function handlers.snore(message)
	local art = rocks[message.Rock]
	if not art or art.depth ~= message.Depth then return end
	Sound.play("snore")
	snooze(art)
end
function handlers.splash() Sound.play("hit", 1.5) end
function handlers.friend(message)
	local art = rocks[message.Rock]
	if friend and art and art.depth == message.Depth then friend.goal, friend.dash = art.at.Position, 1 end
end
function handlers.struck() announce("AI!", "Você ficou tonto", DANGER, 1) end
function handlers.wind()
	announce("SEGUNDO FÔLEGO!", "+" .. settings.Effects.Wind .. " segundos", Color3.fromHex("#7CE7FF"), 1.6)
	Sound.play("reward", 1.5)
end

remote.OnClientEvent:Connect(function(message)
	if message.Kind == "over" then
		view = nil
		handlers.told = nil
		confirmUntil = 0
		Theme.setText(quit, "Desistir")
		Theme.setTint(quit, C.SteelGray)
		drawStop()
		drawHud()
		drawHand()
		clearScene()
		shout.Visible = false
		setDigging(false)
		local camera = workspace.CurrentCamera
		if camera then camera.FieldOfView = 70 end
		playerGui:SetAttribute("GalaxyMenuOpen", false)
		if message.Day then dailyView.finish(message) else drawResult(message) end
		return
	end
	view = message.View or view
	local handler = handlers[message.Kind]
	if handler then handler(message) end
	drawHud()
	if message.Kind == "stop" or message.Kind == "enter" or stopScreen.Visible then drawStop() end
end)

-- ---------- Placa de recordes na entrada de cada mundo ----------
local board = Instance.new("SurfaceGui")
board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
board.Name = "PitRecords"
board.Face = Enum.NormalId.Front
board.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
board.PixelsPerStud = 40
board.LightInfluence = 0.3
board.MaxDistance = 140
board.ResetOnSpawn = false
board.Parent = playerGui
local boardRoot = frame(board, C.Ink)
boardRoot.Size = UDim2.fromScale(1, 1)
local boardTitle = words(boardRoot, "MAIS FUNDO", 34, Color3.fromHex(depthCategory.Color), Theme.Font.Hero, MIDDLE)
boardTitle.Position = UDim2.fromOffset(6, 6)
boardTitle.Size = UDim2.new(1, -12, 0, 40)
local boardRows = {}
for index = 1, 5 do
	local line = frame(boardRoot, index % 2 == 1 and C.Charcoal or C.Graphite)
	line.Position = UDim2.fromOffset(8, 48 + (index - 1) * 34)
	line.Size = UDim2.new(1, -16, 0, 31)
	local name = words(line, "", 19, C.Bone)
	name.Position = UDim2.fromOffset(8, 0)
	name.Size = UDim2.new(1, -72, 1, 0)
	Theme.fitText(name, 19, 9)
	local value = words(line, "", 19, C.Gold, Theme.Font.Mono, RIGHT)
	value.Position = UDim2.new(1, -64, 0, 0)
	value.Size = UDim2.new(0, 58, 1, 0)
	boardRows[index] = { name = name, value = value }
end
local mine = words(boardRoot, "", 21, C.Ink, Theme.Font.Hero, MIDDLE)
mine.BackgroundTransparency = 0
mine.BackgroundColor3 = Color3.fromHex(depthCategory.Color)
mine.AnchorPoint = Vector2.new(0, 1)
mine.Position = UDim2.fromScale(0, 1)
mine.Size = UDim2.new(1, 0, 0, 38)
Theme.fitText(mine, 21, 10)
local function drawBoard()
	local list = RankingView.list(depthCategory)
	for index, row in ipairs(boardRows) do
		local entry = list[index]
		row.name.Text = index .. "º " .. (entry and entry.N or "vago")
		row.name.TextColor3 = entry and C.Bone or C.Gray
		row.value.Text = entry and tostring(entry.V) or ""
	end
	local s = ClientState.Get()
	mine.Text = s and s.PitBest > 0 and "Você: andar " .. s.PitBest or "Quem se arrisca?"
end
ReplicatedStorage:WaitForChild("LeaderboardData"):GetAttributeChangedSignal("Depth"):Connect(drawBoard)
ClientState.Subscribe(function()
	drawBoard()
	if lobby.Overlay.Visible and not lobby.Closing then drawLobby() end
	if dailyView.window.Overlay.Visible and not dailyView.window.Closing then dailyView.draw() end
end)
drawBoard()
local function attachBoard()
	local id = player:GetAttribute("CurrentPlanet") or "TerraNova"
	local world = id == "TerraNova" and workspace:WaitForChild("TerraNova") or workspace:WaitForChild("Planets"):WaitForChild(id)
	local pit = world:WaitForChild("Pit")
	if (player:GetAttribute("CurrentPlanet") or "TerraNova") == id then board.Adornee = pit:WaitForChild("RecordBoard") end
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(attachBoard)
attachBoard()
