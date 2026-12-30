-- Meteoro cooperativo, só apresentação: placar da cratera, faixa de aviso na HUD,
-- queda, arte da pedra e barra de vida. As regras estão em MeteorService (servidor),
-- que publica nos atributos de MeteorSite a etapa (State) e a hora dela (At).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Theme.Color
local settings = Config.Meteor
local HOT = Color3.fromHex(settings.Color)
local ROCK = Color3.fromHex("#4A3530")
local FALL_TIME = 1.8
local BLOCK, BALL = Enum.PartType.Block, Enum.PartType.Ball

local folder = Instance.new("Folder")
folder.Name = "GalaxyMeteorFx"
folder.Parent = workspace

-- Contorno de mira usa a arte local, porque a peça do servidor fica invisível.
local artPointer = Instance.new("ObjectValue")
artPointer.Name = "GalaxyMeteorArt"
artPointer.Parent = playerGui

local function reduced()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true
end

local function siteOf(planetId)
	local world
	if planetId == "TerraNova" then
		world = workspace:FindFirstChild("TerraNova")
	else
		local planets = workspace:FindFirstChild("Planets")
		world = planets and planets:FindFirstChild(planetId)
	end
	return world and world:FindFirstChild("MeteorSite")
end

local function clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- ---------- Pedra ----------
local function piece(parent, cframe, size, color, material, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Shape = shape or BLOCK
	part.Material = material
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- Pedra irregular: blocos girados em volta de um miolo, com rachaduras acesas.
local function buildRock(center)
	local model = Instance.new("Model")
	model.Name = "MeteorArt"
	local rng = Random.new(77)
	local core = piece(model, center, Vector3.new(8.6, 7.4, 8.6), ROCK, Enum.Material.Basalt)
	model.PrimaryPart = core
	for index = 1, 9 do
		local turn = index / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local size = rng:NextNumber(3.4, 5.4)
		local at = center * CFrame.new(math.cos(turn) * 3.4, rng:NextNumber(-1.8, 2.4), math.sin(turn) * 3.4)
			* CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 3), rng:NextNumber(-0.7, 0.7))
		piece(model, at, Vector3.new(size, size * 0.8, size * 0.9), ROCK:Lerp(C.Bone, rng:NextNumber(0, 0.12)), Enum.Material.Basalt)
		-- Rachaduras acesas em cima e em duas faces, para aparecerem de qualquer lado.
		piece(model, at * CFrame.new(0, size * 0.4, 0), Vector3.new(0.3, 0.12, size * 0.8), HOT, Enum.Material.Neon)
		piece(model, at * CFrame.new(size * 0.5, 0, 0) * CFrame.Angles(0.5, 0, 0), Vector3.new(0.12, size * 0.7, 0.25), HOT, Enum.Material.Neon)
		piece(model, at * CFrame.new(0, 0, size * 0.45) * CFrame.Angles(0, 0, 0.6), Vector3.new(0.25, size * 0.65, 0.12), HOT, Enum.Material.Neon)
	end
	piece(model, center * CFrame.new(0.4, 3.4, -0.3) * CFrame.Angles(0.3, 0.8, 0.2), Vector3.new(5, 2.4, 4.4), ROCK, Enum.Material.Basalt)
	for index = 1, 5 do
		local turn = index * 1.3
		piece(model, center * CFrame.new(math.cos(turn) * 2, 4.2 + (index % 2) * 0.5, math.sin(turn) * 2)
			* CFrame.Angles(index, index * 0.7, 0), Vector3.new(0.9, 1.6, 0.9), HOT:Lerp(C.Gold, index % 2 * 0.5), Enum.Material.Glass)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = HOT, 1.5, 26, false
	light.Parent = core
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(HOT:Lerp(C.Shadow, 0.5), C.Graphite)
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new(2.5, 7)
	smoke.Lifetime = NumberRange.new(1.4, 2.4)
	smoke.Speed = NumberRange.new(3, 6)
	smoke.SpreadAngle = Vector2.new(25, 25)
	smoke.Rate = reduced() and 3 or 10
	smoke.Parent = core
	return model
end

local function shatter(center, amount)
	for _ = 1, amount do
		local size = math.random(6, 18) / 10
		local chunk = piece(folder, center * CFrame.new(math.random(-30, 30) / 10, math.random(-10, 30) / 10, math.random(-30, 30) / 10),
			Vector3.new(size, size * 0.8, size), math.random() < 0.35 and HOT or ROCK, Enum.Material.Basalt)
		local turn = math.random() * math.pi * 2
		local apex = chunk.Position + Vector3.new(math.cos(turn) * 7, math.random(4, 9), math.sin(turn) * 7)
		local up = TweenService:Create(chunk, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = apex })
		local down = TweenService:Create(chunk, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = Vector3.new(apex.X + math.cos(turn) * 4, 0.6, apex.Z + math.sin(turn) * 4), Transparency = 1,
		})
		up.Completed:Once(function() down:Play() end)
		down.Completed:Once(function() chunk:Destroy() end)
		up:Play()
	end
end

-- Onda de poeira no chão.
local function shockwave(position, color)
	local ring = piece(folder, CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.5, 8, 8), color,
		Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	ring.Transparency = 0.35
	local tween = TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.2, 46, 46), Transparency = 1,
	})
	tween.Completed:Once(function() ring:Destroy() end)
	tween:Play()
end

-- ---------- Vida do meteoro ----------
local health = Instance.new("BillboardGui")
health.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
health.Name = "GalaxyMeteorHealth"
health.Size = UDim2.fromOffset(240, 62)
health.StudsOffset = Vector3.new(0, 9, 0)
health.AlwaysOnTop = true
health.MaxDistance = 160
health.LightInfluence = 0
health.ResetOnSpawn = false
health.Enabled = false
health.Parent = playerGui
local plate = Instance.new("Frame")
plate.Size = UDim2.fromScale(1, 1)
plate.BackgroundColor3 = C.Graphite
plate.BorderSizePixel = 0
Theme.round(plate, 4)
Theme.stroke(plate, C.Shadow, 2)
plate.Parent = health
local healthBadge = Theme.badge(plate, "meteor", HOT, 46)
healthBadge.AnchorPoint = Vector2.new(0, 0.5)
healthBadge.Position = UDim2.new(0, 8, 0.5, -1)
local healthTitle = Theme.label(plate, "Meteoro: todos batem juntos", 15, C.Chalk)
healthTitle.Font = Theme.Font.Label
healthTitle.TextXAlignment = Enum.TextXAlignment.Left
healthTitle.Position = UDim2.fromOffset(62, 6)
healthTitle.Size = UDim2.new(1, -70, 0, 20)
Theme.fitText(healthTitle, 15, 9)
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(62, 32)
track.Size = UDim2.new(1, -74, 0, 20)
track.Parent = plate
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = HOT
fill.Parent = track
Theme.meter(track, fill)
local count = Theme.label(track, "", 12, C.Chalk)
count.Font = Theme.Font.Mono or Enum.Font.Code
count.Size = UDim2.fromScale(1, 1)
count.ZIndex = 3
count.TextStrokeColor3 = C.Shadow
count.TextStrokeTransparency = 0.3

-- ---------- Faixa de aviso na HUD ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyMeteor"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local strip = Instance.new("TextButton")
strip.Name = "MeteorStrip"
strip.Text = ""
strip.AutoButtonColor = false
strip.BackgroundColor3 = C.Graphite
strip.BorderSizePixel = 0
strip.Visible = false
Theme.round(strip, 4)
Theme.stroke(strip, HOT, 2)
strip.Parent = gui
local stripBadge = Theme.badge(strip, "meteor", HOT, 38)
stripBadge.AnchorPoint = Vector2.new(0, 0.5)
stripBadge.Position = UDim2.new(0, 6, 0.5, 0)
local stripTitle = Theme.label(strip, "", 15, C.Chalk)
stripTitle.Font = Theme.Font.Label
stripTitle.TextXAlignment = Enum.TextXAlignment.Left
stripTitle.Position = UDim2.fromOffset(52, 4)
stripTitle.Size = UDim2.new(1, -108, 0, 20)
Theme.fitText(stripTitle, 15, 9)
local stripHint = Theme.label(strip, "", 12, C.Dust)
stripHint.TextXAlignment = Enum.TextXAlignment.Left
stripHint.Position = UDim2.fromOffset(52, 24)
stripHint.Size = UDim2.new(1, -108, 0, 16)
Theme.fitText(stripHint, 12, 8)
local stripClock = Theme.label(strip, "", 17, C.Gold)
stripClock.Font = Theme.Font.Mono or Enum.Font.Code
stripClock.AnchorPoint = Vector2.new(1, 0.5)
stripClock.Position = UDim2.new(1, -8, 0.5, 0)
stripClock.Size = UDim2.fromOffset(46, 22)
local stripLimit = Instance.new("UISizeConstraint")
stripLimit.MaxSize = Vector2.new(420, 46)
stripLimit.Parent = strip

-- Logo abaixo do rastreador de missão (mesmos pontos de quebra de Progression.client).
local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	local split = not wide and size.X >= 560
	strip.AnchorPoint = (wide or split) and Vector2.new(1, 0) or Vector2.new(0.5, 0)
	strip.Position = wide and UDim2.new(1, -14, 0, 186) or split and UDim2.new(1, -10, 0, 96)
		or UDim2.new(0.5, 34, 0, playerGui:GetAttribute("GalaxyBossBar") and 232 or 162)
	strip.Size = wide and UDim2.fromOffset(250, 46) or split and UDim2.new(0.36, 0, 0, 46) or UDim2.new(1, -92, 0, 46)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
playerGui:GetAttributeChangedSignal("GalaxyBossBar"):Connect(layout)

strip.Activated:Connect(function()
	local site = siteOf(player:GetAttribute("CurrentPlanet") or "TerraNova")
	local pad = site and site:FindFirstChild("Pad")
	local guide = playerGui:FindFirstChild("GalaxyGuideTarget")
	if not pad or not guide then return end
	Sound.play("click")
	guide:SetAttribute("Label", "Cratera do meteoro")
	guide.Value = pad
end)

-- ---------- Etapas ----------
local shown = {} -- planeta → etapa já apresentada
local falling
local art, artRock

local function clearArt()
	if art then art:Destroy() end
	art, artRock = nil, nil
	artPointer.Value = nil
	health.Enabled = false
end

local function showRock(rock)
	if artRock == rock then return end
	clearArt()
	rock.LocalTransparencyModifier = 1
	artRock = rock
	art = buildRock(rock.CFrame)
	art.Parent = folder
	artPointer.Value = art
	health.Adornee = art.PrimaryPart
	health.Enabled = true
end

-- Risco no céu até a cratera. Com movimento reduzido a pedra só aparece.
local function fall(pad)
	if falling or reduced() then return end
	falling = true
	local finish = CFrame.new(pad.Position + Vector3.new(0, 3.5, 0))
	local start = finish.Position + Vector3.new(110, 120, -90)
	local ball = piece(folder, CFrame.new(start), Vector3.new(9, 9, 9), HOT, Enum.Material.Neon, BALL)
	local head, tail = Instance.new("Attachment"), Instance.new("Attachment")
	head.Position, tail.Position = Vector3.new(0, 3.5, 0), Vector3.new(0, -3.5, 0)
	head.Parent, tail.Parent = ball, ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = head, tail
	trail.Color = ColorSequence.new(C.Gold, HOT)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Lifetime = 0.7
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Parent = ball
	local tween = TweenService:Create(ball, TweenInfo.new(FALL_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = finish })
	tween.Completed:Once(function()
		ball:Destroy()
		falling = nil
	end)
	tween:Play()
end

local function impact(pad)
	Sound.play("smash", 0.75)
	Sound.play("land")
	if reduced() then return end
	shockwave(pad.Position + Vector3.new(0, 0.6, 0), C.Bone:Lerp(HOT, 0.3))
	shatter(CFrame.new(pad.Position + Vector3.new(0, 2, 0)), 14)
	-- Tremor curto da câmera, só para quem está perto.
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or (root.Position - pad.Position).Magnitude > 90 then return end
	task.spawn(function()
		for step = 1, 10 do
			local force = (1 - step / 10) * 0.5
			humanoid.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * force
			task.wait(0.03)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

local BOARD = {
	idle = { "PRÓXIMO METEORO", C.Bone }, warning = { "AFASTE-SE", C.Gold }, landed = { "BATAM JUNTOS", HOT },
	broken = { "QUEBRADO", C.Moss }, gone = { "ESFRIOU", C.Dust },
}
local function writeBoard(site, stage, left)
	local board = site:FindFirstChild("Board")
	if not board or not BOARD[stage] then return end
	for _, side in ipairs({ "ScreenFront", "ScreenBack" }) do
		local screen = board:FindFirstChild(side)
		local title, digits = screen and screen:FindFirstChild("Title"), screen and screen:FindFirstChild("Clock")
		if title and digits then
			title.Text = BOARD[stage][1]
			digits.Text = (stage == "broken" or stage == "gone") and "--:--" or clock(left)
			digits.TextColor3 = BOARD[stage][2]
		end
	end
end

local lastRemaining
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.2 then return end
	elapsed = 0
	local here = player:GetAttribute("CurrentPlanet") or "TerraNova"
	local site = siteOf(here)
	local stage = site and site:GetAttribute("State")
	local pad = site and site:FindFirstChild("Pad")
	if not stage or not pad then
		strip.Visible = false
		clearArt()
		return
	end
	local left = (site:GetAttribute("At") or 0) - workspace:GetServerTimeNow()
	writeBoard(site, stage, left)

	-- A queda começa pouco antes da hora marcada para tocar o chão junto com ela.
	if stage == "warning" and left <= FALL_TIME and shown[here] ~= "falling" then
		shown[here] = "falling"
		fall(pad)
	end
	local rock = site:FindFirstChild("Meteor")
	if stage == "landed" and rock then
		if artRock ~= rock then
			-- Quem chega com a pedra já no chão não vê o impacto de novo.
			if shown[here] == "falling" then impact(pad) end
			showRock(rock)
			lastRemaining = nil
		end
		local remaining, maximum = rock:GetAttribute("Remaining") or 0, rock:GetAttribute("MaxHits") or 1
		if remaining ~= lastRemaining then
			lastRemaining = remaining
			count.Text = remaining .. "/" .. maximum .. " golpes"
			Theme.tween(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.clamp(remaining / maximum, 0, 1), 1) })
		end
	elseif art and not rock then
		if stage == "broken" then
			Sound.play("reward", 0.8)
			if not reduced() then
				shockwave(pad.Position + Vector3.new(0, 0.6, 0), C.Gold)
				shatter(artRock.CFrame, 22)
			end
		end
		clearArt()
	end
	if stage ~= "warning" then shown[here] = stage end

	local active = stage == "warning" or stage == "landed"
	strip.Visible = active and not playerGui:GetAttribute("GalaxyMenuOpen") and not playerGui:GetAttribute("GalaxyCutscene")
		and not playerGui:GetAttribute("GalaxyDrawerOpen") and playerGui:GetAttribute("GalaxyLoaded") == true
	if active then
		stripTitle.Text = stage == "warning" and "Meteoro a caminho" or "Meteoro na cratera"
		stripHint.Text = stage == "warning" and "Toque para ver a cratera"
			or "Dê " .. settings.MinHits .. " golpes e ganhe o prêmio"
		stripClock.Text = clock(left)
	end
end)
