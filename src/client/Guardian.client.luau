-- Luta contra o guardião, só apresentação: o bicho gigante, os avisos de cada golpe
-- no chão, o escudo, os geradores, a barra de vida e a tontura. As regras ficam em
-- GuardianService (servidor), que publica a peça MeteorSite.Guardian (atributos
-- Health, MaxHealth, Phase, StartsAt, EndsAt) e o RemoteEvent GuardianEvent.
-- "Reduzir movimento" tira tremor e confete; os avisos de golpe continuam, porque
-- fazem parte do jogo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local GuardianModels = require(script.Parent:WaitForChild("GuardianModels"))
local TalkBubble = require(script.Parent:WaitForChild("TalkBubble"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Theme.Color
local settings = Config.Guardian
local HEIGHT = 14
local DANGER, SAFE, SHIELD = Color3.fromHex("#FF3B30"), Color3.fromHex("#6BA34A"), Color3.fromHex("#5AC8FF")
local BLOCK, BALL, CYLINDER = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
local v, cf = Vector3.new, CFrame.new

local guardianById = {}
for _, guardian in ipairs(Config.Guardians) do guardianById[guardian.Id] = guardian end

local folder = Instance.new("Folder")
folder.Name = "GalaxyGuardian"
folder.Parent = workspace
-- O contorno de mira usa a arte, porque a peça do servidor é invisível (Mining.client).
local artPointer = Instance.new("ObjectValue")
artPointer.Name = "GalaxyGuardianArt"
artPointer.Parent = playerGui

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end
local function light() return playerGui:GetAttribute("GalaxyLowGraphics") == true end

local function siteOf(planetId)
	local world = planetId == "TerraNova" and workspace:FindFirstChild("TerraNova")
		or workspace:FindFirstChild("Planets") and workspace.Planets:FindFirstChild(planetId)
	return world and world:FindFirstChild("MeteorSite")
end

local function piece(parent, frame, size, color, material, shape, transparency)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Shape = shape or BLOCK
	part.Material = material or SMOOTH
	part.Color = color
	part.Transparency = transparency or 0
	part.Size = size
	part.CFrame = frame
	part.Parent = parent
	return part
end

-- ---------- Painel do chefe ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyGuardian"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "BossBar"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.BackgroundColor3 = C.Graphite
panel.BorderSizePixel = 0
panel.Visible = false
Theme.round(panel, 6)
local panelStroke = Theme.stroke(panel, DANGER, 2)
panel.Parent = gui
local badgeHolder = Instance.new("Frame")
badgeHolder.BackgroundTransparency = 1
badgeHolder.AnchorPoint = Vector2.new(0, 0.5)
badgeHolder.Position = UDim2.new(0, -8, 0.5, 0)
badgeHolder.Size = UDim2.fromOffset(54, 54)
badgeHolder.Parent = panel
local nameLabel = Theme.label(panel, "", 18, C.Chalk)
nameLabel.Font = Theme.Font.Label
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.Position = UDim2.fromOffset(54, 3)
nameLabel.Size = UDim2.new(1, -116, 0, 20)
Theme.fitText(nameLabel, 18, 9)
local clockLabel = Theme.label(panel, "", 17, C.Gold)
clockLabel.Font = Theme.Font.Mono or Enum.Font.Code
clockLabel.TextXAlignment = Enum.TextXAlignment.Right
clockLabel.AnchorPoint = Vector2.new(1, 0)
clockLabel.Position = UDim2.new(1, -10, 0, 3)
clockLabel.Size = UDim2.fromOffset(52, 20)
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(54, 25)
track.Size = UDim2.new(1, -64, 0, 16)
track.Parent = panel
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = DANGER
fill.Parent = track
Theme.meter(track, fill)
-- Marca onde o escudo sobe.
local notch = Instance.new("Frame")
notch.AnchorPoint = Vector2.new(0.5, 0)
notch.Position = UDim2.fromScale(settings.ShieldAt, 0)
notch.Size = UDim2.new(0, 3, 1, 0)
notch.BackgroundColor3 = SHIELD
notch.BorderSizePixel = 0
notch.ZIndex = 4
notch.Parent = track
local amount = Theme.label(track, "", 12, C.Chalk)
amount.Font = Theme.Font.Mono or Enum.Font.Code
amount.Size = UDim2.fromScale(1, 1)
amount.ZIndex = 5
amount.TextStrokeColor3 = C.Shadow
amount.TextStrokeTransparency = 0.2
local hint = Theme.label(panel, "", 12, C.Dust)
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.Position = UDim2.fromOffset(54, 43)
hint.Size = UDim2.new(1, -64, 0, 15)
Theme.fitText(hint, 12, 7)

-- Ordem do momento, grande e no meio: "PULE!", "SAIA DO CÍRCULO!".
local order = Instance.new("TextLabel")
order.Name = "Order"
order.AnchorPoint = Vector2.new(0.5, 0.5)
order.Position = UDim2.fromScale(0.5, 0.3)
order.Size = UDim2.new(0.8, 0, 0, 56)
order.BackgroundTransparency = 1
order.Font = Theme.Font.Label
order.TextSize = 44
order.TextColor3 = C.Chalk
order.Text = ""
order.Visible = false
Theme.fitText(order, 44, 18)
local orderEdge = Instance.new("UIStroke")
orderEdge.Color = C.Ink
orderEdge.Thickness = 4
orderEdge.Parent = order
order.Parent = gui
local orderUntil = 0
local function command(text, color, seconds)
	order.Text = text
	order.TextColor3 = color
	order.Visible = true
	orderUntil = os.clock() + seconds
	Theme.pop(order, 0.18)
end

local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	local split = not wide and size.X >= 560
	-- Na tela larga, entre os instrumentos (até 468 px) e a missão (264 px à direita).
	local room = math.clamp(size.X - 480 - 290, 380, 560)
	panel.Position = wide and UDim2.new(0, math.max(480 + room / 2, size.X / 2), 0, 8) or split and UDim2.new(0.42, 0, 0, 58) or UDim2.new(0.5, 4, 0, 162)
	panel.Size = wide and UDim2.fromOffset(room, 62) or split and UDim2.new(0.4, 0, 0, 62) or UDim2.new(1, -40, 0, 62)
	order.Position = UDim2.fromScale(0.5, wide and 0.4 or split and 0.43 or 0.42)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- ---------- Estado da luta ----------
local arena -- { World, Def, Body, Site, Center, Giant, Attacks, ... }
local bubble = TalkBubble.new("GalaxyGuardianTalk", 170)
local lessons = {}
ClientState.Subscribe(function(s) lessons = s.Lessons or {} end)

local function now() return workspace:GetServerTimeNow() end

local function rootOf(who)
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function shake(strength, seconds)
	if reduced() or not arena then return end
	local root = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or (root.Position - arena.Center).Magnitude > 80 then return end
	task.spawn(function()
		local steps = math.ceil(seconds / 0.03)
		for step = 1, steps do
			local force = (1 - step / steps) * strength
			humanoid.CameraOffset = v(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * force
			task.wait(0.03)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

local function dust(at, color, count)
	if light() then count = math.ceil(count / 3) end
	for _ = 1, count do
		local size = math.random(6, 16) / 10
		local turn = math.random() * math.pi * 2
		local chunk = piece(folder, cf(at + v(math.cos(turn), 0.4, math.sin(turn)) * 1.5), v(size, size, size), color)
		local far = at + v(math.cos(turn) * math.random(5, 10), 0.2, math.sin(turn) * math.random(5, 10))
		local tween = TweenService:Create(chunk, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = far + v(0, math.random(1, 3), 0), Transparency = 1 })
		tween.Completed:Once(function() chunk:Destroy() end)
		tween:Play()
	end
end

local function pulse(at, color, reach)
	local ring = piece(folder, cf(at) * CFrame.Angles(0, 0, math.rad(90)), v(0.4, 4, 4), color, NEON, CYLINDER, 0.35)
	local tween = TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = v(0.15, reach * 2, reach * 2), Transparency = 1 })
	tween.Completed:Once(function() ring:Destroy() end)
	tween:Play()
end

-- ---------- Avisos de golpe ----------
local function clearAttack(attack)
	for _, part in ipairs(attack.Parts) do part:Destroy() end
	table.clear(attack.Parts)
end

local ORDERS = { Slam = "SAIA DO CÍRCULO!", Sweep = "SAIA DA FAIXA!", Wave = "PULE A ONDA!" }

-- Fatia deitada no chão, da borda do bicho até o fim da arena: dois triângulos por gomo.
local function fan(attack, center)
	local slices = 5
	local step = math.rad(attack.Angle / slices)
	local reach = settings.Arena
	local half = math.sin(step / 2) * reach
	local long = math.cos(step / 2) * reach
	for index = 1, slices do
		local turn = math.rad(attack.Direction - attack.Angle / 2) + step * (index - 0.5)
		local out, side = v(math.cos(turn), 0, math.sin(turn)), v(-math.sin(turn), 0, math.cos(turn))
		for _, way in ipairs({ -1, 1 }) do
			local wedge = Instance.new("WedgePart")
			wedge.Anchored = true
			wedge.CanCollide, wedge.CanQuery, wedge.CanTouch, wedge.CastShadow = false, false, false, false
			wedge.Material, wedge.Color, wedge.Transparency = NEON, DANGER, 0.72
			wedge.Size = v(0.25, half, long)
			-- Canto reto no meio do arco: +Z aponta para fora, +Y para a beira do gomo.
			local up = side * way
			wedge.CFrame = CFrame.fromMatrix(center + out * (long / 2) + up * (half / 2) + v(0, 0.35, 0), up:Cross(out), up, out)
			wedge.Parent = folder
			table.insert(attack.Parts, wedge)
		end
	end
	for _, way in ipairs({ -1, 1 }) do -- bordas em pé: dá para ver mesmo com o chão irregular
		local turn = math.rad(attack.Direction + way * attack.Angle / 2)
		local out = v(math.cos(turn), 0, math.sin(turn))
		local middle = center + out * (reach / 2 + 3) + v(0, 0.8, 0)
		table.insert(attack.Parts, piece(folder, CFrame.lookAt(middle, middle + out), v(0.35, 1.4, reach - 6), DANGER, NEON, BLOCK, 0.25))
	end
end

local WAVE_PIECES = 40
local function begin(attack)
	local center = arena.Center
	attack.Parts = {}
	attack.Born = now()
	if attack.Attack == "Slam" then
		attack.Inner = {}
		for _, spot in ipairs(attack.Spots) do
			local at = center + v(spot[1], 0.3, spot[2])
			table.insert(attack.Parts, piece(folder, cf(at) * CFrame.Angles(0, 0, math.rad(90)), v(0.22, attack.Radius * 2, attack.Radius * 2), DANGER, NEON, CYLINDER, 0.75))
			local inner = piece(folder, cf(at + v(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), v(0.24, 0.5, 0.5), DANGER, NEON, CYLINDER, 0.45)
			table.insert(attack.Parts, inner)
			-- Cerquinha na beira: o limite se lê em qualquer cor de chão.
			local posts = light() and 8 or 14
			for index = 1, posts do
				local turn = index / posts * math.pi * 2
				local out = v(math.cos(turn), 0, math.sin(turn))
				local edge = at + out * attack.Radius + v(0, 0.4, 0)
				table.insert(attack.Parts, piece(folder, CFrame.lookAt(edge, edge + out), v(attack.Radius * 3.4 / posts, 0.8, 0.3), DANGER, NEON, BLOCK, 0.1))
			end
			-- O que cai do céu: uma bola da cor do guardião.
			local ball = piece(folder, cf(at + v(0, 60, 0)), v(1, 1, 1) * attack.Radius * 1.1, Color3.fromHex(arena.Def.Color), SMOOTH, BALL)
			table.insert(attack.Parts, ball)
			table.insert(attack.Inner, { Disc = inner, Ball = ball, At = at })
		end
	elseif attack.Attack == "Sweep" then
		fan(attack, center)
	else
		-- Aro no chão, do tamanho de onde a onda nasce, avisando que ela vem.
		attack.Ring = {}
		local count = light() and WAVE_PIECES / 2 or WAVE_PIECES
		for index = 1, count do
			local wall = piece(folder, cf(center), v(1, 1, 1), index % 2 == 0 and DANGER or C.Gold, NEON, BLOCK, 0.2)
			attack.Ring[index] = wall
			table.insert(attack.Parts, wall)
		end
	end
	-- Quem não está ao alcance não precisa correr.
	local root = rootOf(player)
	local offset = root and (root.Position - center) * v(1, 0, 1)
	if offset and offset.Magnitude <= settings.Arena then
		command(ORDERS[attack.Attack], attack.Attack == "Wave" and C.Gold or DANGER, attack.At - now())
	end
	Sound.play("open", attack.Attack == "Wave" and 0.8 or 1.1)
	table.insert(arena.Attacks, attack)
end

local function ringAt(attack, radius, height, t)
	local count = #attack.Ring
	local width = 2 * math.pi * radius / count * 1.05
	for index, wall in ipairs(attack.Ring) do
		local turn = index / count * math.pi * 2
		local at = arena.Center + v(math.cos(turn) * radius, height / 2, math.sin(turn) * radius)
		wall.Size = v(width, height, 0.9)
		wall.CFrame = CFrame.lookAt(at, at + v(math.cos(turn), 0, math.sin(turn)))
		wall.Transparency = t
	end
end

-- Desenha um golpe no instante t. Devolve true quando ele acabou.
local function drawAttack(attack, t)
	local left = attack.At - t
	local total = math.max(attack.At - attack.Born, 0.1)
	local ready = math.clamp(1 - left / total, 0, 1)
	if attack.Attack == "Slam" then
		for _, spot in ipairs(attack.Inner) do
			local size = math.max(0.5, attack.Radius * 2 * ready)
			spot.Disc.Size = v(0.24, size, size)
			local fall = math.clamp(left / 0.55, 0, 1)
			spot.Ball.CFrame = cf(spot.At + v(0, attack.Radius * 0.4 + fall * 60, 0))
			spot.Ball.Transparency = fall >= 1 and 1 or 0
		end
		if left > 0 then return false end
		for _, spot in ipairs(attack.Inner) do
			pulse(spot.At, C.Bone, attack.Radius * 1.25)
			dust(spot.At, Color3.fromHex(arena.Def.Color), 8)
		end
		Sound.play("hit", 0.4)
		shake(0.9, 0.25)
		return true
	elseif attack.Attack == "Sweep" then
		for _, part in ipairs(attack.Parts) do
			if part:IsA("WedgePart") then part.Transparency = 0.8 - ready * 0.35 end
		end
		if left > 0 then return false end
		if not attack.Fired then
			attack.Fired = t
			Sound.play("hit", 0.55)
			shake(0.8, 0.2)
			for _, part in ipairs(attack.Parts) do part.Color = C.Gold end
		end
		for _, part in ipairs(attack.Parts) do part.Transparency = math.min(1, 0.1 + (t - attack.Fired) * 3) end
		return t - attack.Fired > 0.3
	end
	if left > 0 then
		-- Antes de sair, o aro respira no lugar.
		ringAt(attack, settings.Wave.From, 0.6 + ready * 1.2, 0.7 - ready * 0.4)
		return false
	end
	if not attack.Fired then
		attack.Fired = t
		Sound.play("hit", 0.35)
		shake(1.1, 0.35)
		dust(arena.Center, C.Bone, 12)
	end
	local radius = settings.Wave.From + settings.Wave.Speed * -left
	local gone = math.clamp(radius / settings.Arena, 0, 1)
	ringAt(attack, radius, 2.1, 0.1 + gone * 0.5)
	return radius >= settings.Arena
end

-- ---------- Escudo e geradores ----------
local function raiseShield()
	if arena.Shield then return end
	arena.Shield = piece(folder, cf(arena.Center + v(0, HEIGHT * 0.48, 0)), v(1, 1, 1) * HEIGHT * 1.35, SHIELD, Enum.Material.ForceField, BALL, 0.1)
end
local function syncTotems()
	for index = 1, settings.Totems do
		local part = arena.Site:FindFirstChild("Totem" .. index)
		local art = arena.Totems[index]
		if part and not art then
			local model = Instance.new("Model")
			model.Name = "TotemArt"
			local base = part.CFrame * cf(0, -part.Size.Y / 2, 0)
			piece(model, base * cf(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), v(1, 4.4, 4.4), C.Graphite, Enum.Material.Metal, CYLINDER)
			piece(model, base * cf(0, 2.6, 0), v(1.6, 3.6, 1.6), C.Bone, Enum.Material.Metal)
			for _, y in ipairs({ 1.6, 2.6, 3.6 }) do
				piece(model, base * cf(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), v(0.35, 2.7, 2.7), C.Orange, Enum.Material.Metal, CYLINDER)
			end
			local core = piece(model, base * cf(0, 5.6, 0) * CFrame.Angles(0, math.rad(45), 0), v(1.9, 1.9, 1.9), SHIELD, NEON)
			model.PrimaryPart = core
			model.Parent = folder
			local from, to = Instance.new("Attachment"), Instance.new("Attachment")
			from.Parent, to.Parent = core, arena.Heart
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = from, to
			beam.Color = ColorSequence.new(SHIELD, C.Chalk)
			beam.Width0, beam.Width1, beam.FaceCamera, beam.LightEmission = 0.9, 1.6, true, 0.8
			beam.Transparency = NumberSequence.new(0.2)
			beam.Parent = core
			-- Vida em pinos: cada golpe apaga um, igual para novato e veterano.
			local board = Instance.new("BillboardGui")
			board.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			board.Size = UDim2.fromOffset(130, 40)
			board.StudsOffset = v(0, 2.6, 0)
			board.AlwaysOnTop = true
			board.MaxDistance = 90
			board.LightInfluence = 0
			board.Adornee = core
			board.Parent = model
			local plate = Instance.new("Frame")
			plate.Size = UDim2.fromScale(1, 1)
			plate.BackgroundColor3 = C.Graphite
			plate.BorderSizePixel = 0
			Theme.round(plate, 5)
			Theme.stroke(plate, SHIELD, 2)
			plate.Parent = board
			local label = Theme.label(plate, "GERADOR", 13, C.Chalk)
			label.Font = Theme.Font.Label
			label.Size = UDim2.new(1, 0, 0, 18)
			label.Position = UDim2.fromOffset(0, 2)
			local bar = Instance.new("Frame")
			bar.Position = UDim2.fromOffset(8, 22)
			bar.Size = UDim2.new(1, -16, 0, 11)
			bar.Parent = plate
			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.fromScale(1, 1)
			barFill.BackgroundColor3 = SHIELD
			barFill.Parent = bar
			Theme.meter(bar, barFill)
			arena.Totems[index] = { Part = part, Model = model, Core = core, Rest = core.CFrame, Fill = barFill, Beam = to }
		elseif art and not part then
			arena.Totems[index] = nil
			pulse(art.Rest.Position - v(0, 4.5, 0), SHIELD, 7)
			dust(art.Rest.Position - v(0, 2, 0), C.Bone, 10)
			Sound.play("smash")
			art.Beam:Destroy()
			art.Model:Destroy()
		elseif art then
			local remaining, maximum = part:GetAttribute("Remaining") or 1, part:GetAttribute("MaxHits") or 1
			art.Fill.Size = UDim2.fromScale(math.clamp(remaining / maximum, 0, 1), 1)
		end
	end
end

-- ---------- Entrada e saída ----------
local function stop()
	if not arena then return end
	for _, attack in ipairs(arena.Attacks) do clearAttack(attack) end
	arena = nil
	folder:ClearAllChildren()
	artPointer.Value = nil
	bubble:Hush()
	panel.Visible = false
	order.Visible = false
	playerGui:SetAttribute("GalaxyBossBar", nil)
end

local function start(world, site, body)
	stop()
	local def = guardianById[world]
	if not def then return end
	local model, k = GuardianModels.build(def)
	local bottom, top = GuardianModels.measure(model)
	local giant = GuardianModels.enlarge(model, k, HEIGHT / (top - bottom))
	model.Name = "GuardianArt"
	body.LocalTransparencyModifier = 1
	arena = { World = world, Def = def, Body = body, Site = site, Giant = giant, Attacks = {}, Totems = {},
		Center = body.Position - v(0, body.Size.Y / 2, 0), StartsAt = body:GetAttribute("StartsAt") or now(),
		EndsAt = body:GetAttribute("EndsAt") or now(), Facing = math.pi, Hop = -9, Hurt = -9, Line = -9, Health = body:GetAttribute("Health") }
	-- Quem chega no meio da luta não vê a entrada de novo.
	arena.Landed = now() > arena.StartsAt - settings.Intro + 1.4
	local heart = piece(folder, cf(arena.Center + v(0, HEIGHT * 0.5, 0)), v(1, 1, 1), SHIELD, SMOOTH, BLOCK, 1)
	heart.Name = "Heart"
	arena.Heart = heart
	local mouth = Instance.new("Attachment")
	mouth.Position = v(0, HEIGHT * 0.36, 0)
	mouth.Parent = heart
	arena.Mouth = mouth
	model.Parent = folder
	artPointer.Value = model
	badgeHolder:ClearAllChildren()
	Theme.badge(badgeHolder, "crown", Color3.fromHex(def.Color), 54)
	nameLabel.Text = def.Name
	panelStroke.Color = Color3.fromHex(def.Color):Lerp(DANGER, 0.4)
	fill.Size = UDim2.fromScale(1, 1)
	playerGui:SetAttribute("GalaxyBossBar", true)
end

local function say(index)
	if not arena then return end
	arena.Line, arena.Speech = os.clock(), arena.Def.Lines[index]
	bubble:Say(arena.Mouth, arena.Def.Lines[index])
end

local remote = ReplicatedStorage:WaitForChild("GuardianEvent")
remote.OnClientEvent:Connect(function(message)
	if message.Kind == "struck" then
		-- Tranco para longe do guardião; quem manda no corpo do jogador é o próprio cliente.
		local root = rootOf(player)
		if root and arena then
			local away = (root.Position - arena.Center) * v(1, 0, 1)
			away = away.Magnitude > 0.1 and away.Unit or v(0, 0, 1)
			root.AssemblyLinearVelocity = away * 34 + v(0, 30, 0)
		end
		command("TONTO!", C.Gold, message.Stun)
		Sound.play("hit", 0.5)
		shake(1.4, 0.3)
		return
	end
	if not arena or message.World ~= arena.World then
		-- O aviso pode chegar antes de a peça ser vista: o ciclo monta a luta em seguida.
		return
	end
	if message.Kind == "attack" then
		begin(message)
	elseif message.Kind == "shield" then
		raiseShield()
		command("QUEBRE OS GERADORES!", SHIELD, 2.4)
		say(2)
		Sound.play("alarm", 0.7)
	elseif message.Kind == "shieldDown" then
		if arena.Shield then arena.Shield:Destroy() arena.Shield = nil end
		pulse(arena.Center + v(0, 0.5, 0), SHIELD, 16)
		command("ESCUDO NO CHÃO. BATA!", SAFE, 1.8)
		Sound.play("reward", 1.2)
	elseif message.Kind == "meteor" then
		command("O METEORO ACERTOU ELE!", C.Orange, 2)
		pulse(arena.Center + v(0, 1, 0), C.Orange, 18)
		dust(arena.Center + v(0, 8, 0), C.Orange, 20)
		shake(1.6, 0.5)
		Sound.play("smash", 0.8)
	elseif message.Kind == "won" or message.Kind == "lost" then
		arena.Ending, arena.EndedAt = message.Kind, os.clock()
		for _, attack in ipairs(arena.Attacks) do clearAttack(attack) end
		table.clear(arena.Attacks)
		if arena.Shield then arena.Shield:Destroy() arena.Shield = nil end
		if message.Kind == "won" then
			say(3)
			command("GUARDIÃO VENCIDO!", C.Gold, 1.5)
			Sound.play("victory", 0.8)
			if not reduced() then Theme.confetti(gui, 60) end
		else
			bubble:Hush()
			command("ELE FUGIU!", C.Dust, 2)
		end
	end
end)

-- ---------- Estrelinhas de quem está tonto ----------
local dizzy = {} -- jogador → { peças }
local function drawDizzy(t, clock)
	for _, other in ipairs(Players:GetPlayers()) do
		local untilTime = other:GetAttribute("StunnedUntil") or 0
		local root = rootOf(other)
		local stars = dizzy[other]
		if untilTime > t and root then
			if not stars then
				stars = {}
				for index = 1, 4 do stars[index] = piece(folder, root.CFrame, v(0.55, 0.55, 0.2), C.Gold, NEON) end
				dizzy[other] = stars
			end
			for index, star in ipairs(stars) do
				local turn = clock * 5 + index * math.pi / 2
				star.CFrame = cf(root.Position + v(math.cos(turn) * 1.7, 3.1 + math.sin(clock * 7 + index) * 0.2, math.sin(turn) * 1.7)) * CFrame.Angles(0, turn, math.rad(45))
			end
		elseif stars then
			for _, star in ipairs(stars) do star:Destroy() end
			dizzy[other] = nil
		end
	end
end
Players.PlayerRemoving:Connect(function(other)
	for _, star in ipairs(dizzy[other] or {}) do star:Destroy() end
	dizzy[other] = nil
end)

-- ---------- Pose do gigante ----------
local function pose(t, clock, dt)
	local lift, lean, squash, side = 0, 0, 1, 0
	local arriving = t - (arena.StartsAt - settings.Intro)
	if arena.Ending then
		local since = clock - arena.EndedAt
		if arena.Ending == "won" then
			-- Encolhe até o tamanho de um pet, dando pulinhos.
			local shrink = math.clamp((since - 0.9) / 0.8, 0, 1)
			squash = 1 - shrink * 0.8
			lift = math.abs(math.sin(since * 6)) * (1 - shrink * 0.6)
			side = since < 0.9 and math.sin(since * 40) * 0.05 or 0
		else
			lift = since > 0.5 and (since - 0.5) ^ 2 * 90 or 0
			lean = -0.1
		end
	elseif arriving < 1.2 and not arena.Landed then
		lift = reduced() and 0 or 70 * (1 - math.clamp(arriving / 1.2, 0, 1) ^ 2)
	else
		if not arena.Landed then
			arena.Landed = true
			pulse(arena.Center + v(0, 0.5, 0), C.Bone, 20)
			dust(arena.Center, Color3.fromHex(arena.Def.Color), 18)
			shake(2, 0.6)
			Sound.play("hit", 0.3)
			say(1)
			command(Theme.upper(arena.Def.Name), C.Chalk, 1.8)
		end
		lift = math.abs(math.sin(clock * 2.2)) * 0.35
		lean = math.sin(clock * 1.3) * 0.03
		if arena.Shield then lift += 1.6 + math.sin(clock * 2) * 0.4 end
		if arena.Body:GetAttribute("Enraged") and not reduced() then side = math.sin(clock * 38) * 0.02 end
		for _, attack in ipairs(arena.Attacks) do
			local left = attack.At - t
			if attack.Attack == "Sweep" then
				lean = left > 0 and -0.22 * math.clamp(1 - left / 1.2, 0, 1) or 0.3
			elseif left > 0 and left < 0.8 then
				-- Pula e cai junto com o golpe.
				lift = math.sin((1 - left / 0.8) * math.pi) * 9
			end
		end
		local hurt = clock - arena.Hurt
		if hurt < 0.16 then squash = 1 - 0.05 * (1 - hurt / 0.16) end
	end
	-- Olha para o jogador; na rajada, para a faixa marcada.
	local root = rootOf(player)
	local wanted = arena.Facing
	if root then
		local offset = root.Position - arena.Center
		if math.abs(offset.X) + math.abs(offset.Z) > 1 then wanted = math.atan2(-offset.X, -offset.Z) end
	end
	for _, attack in ipairs(arena.Attacks) do
		if attack.Attack == "Sweep" then
			local turn = math.rad(attack.Direction)
			wanted = math.atan2(-math.cos(turn), -math.sin(turn))
		end
	end
	local difference = (wanted - arena.Facing + math.pi) % (math.pi * 2) - math.pi
	arena.Facing += difference * math.min(1, dt * 5)

	local ground = cf(arena.Center + v(0, lift, 0)) * CFrame.Angles(0, arena.Facing, 0) * CFrame.Angles(lean, 0, side)
	local parts, frames = {}, {}
	local rage = arena.Body.Parent and arena.Body:GetAttribute("Enraged") and 1.6 or 1
	local resize = squash ~= 1 or arena.Squashed
	for index, item in ipairs(arena.Giant.items) do
		local frame = GuardianModels.sway(item, clock, 0.8 * rage, 0.8)
		if resize then
			frame = frame.Rotation + frame.Position * squash
			item.part.Size = item.size * squash
		end
		parts[index], frames[index] = item.part, ground * frame
	end
	arena.Squashed = squash ~= 1
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	arena.Heart.CFrame = cf(arena.Center + v(0, lift + HEIGHT * 0.5 * squash, 0))
	if arena.Shield then
		arena.Shield.CFrame = cf(arena.Center + v(0, lift + HEIGHT * 0.48, 0))
	end
	for _, totem in pairs(arena.Totems) do
		totem.Core.CFrame = totem.Rest * cf(0, math.sin(clock * 3) * 0.25, 0) * CFrame.Angles(0, clock * 2, 0)
	end
end

local function drawPanel(t)
	local body = arena.Body
	local menu = playerGui:GetAttribute("GalaxyMenuOpen") or playerGui:GetAttribute("GalaxyCutscene") or playerGui:GetAttribute("GalaxyShopOpen")
	panel.Visible = not menu and not arena.Ending
	if os.clock() > orderUntil or menu then order.Visible = false end
	local health, maximum = body:GetAttribute("Health") or 0, body:GetAttribute("MaxHealth") or 1
	if health ~= arena.Health then
		if health < (arena.Health or health) then arena.Hurt = os.clock() end
		arena.Health = health
		Theme.tween(fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(math.clamp(health / maximum, 0, 1), 1) })
	end
	amount.Text = Theme.compact(health) .. " / " .. Theme.compact(maximum)
	local phase = body:GetAttribute("Phase")
	fill.BackgroundColor3 = phase == "shield" and SHIELD or body:GetAttribute("Enraged") and C.Orange or DANGER
	local left = math.max(0, math.ceil((phase == "intro" and arena.StartsAt or arena.EndsAt) - t))
	clockLabel.Text = string.format("%d:%02d", left // 60, left % 60)
	clockLabel.TextColor3 = left <= 15 and phase ~= "intro" and DANGER or C.Gold
	local lesson = (lessons[arena.World] or 0) * settings.LessonPower
	-- O balão pode ficar fora da tela (ele é alto): a fala também aparece aqui.
	hint.Text = arena.Line > 0 and "“" .. arena.Speech .. "”"
		or phase == "intro" and "Prepare-se: ele avisa antes de cada golpe"
		or phase == "shield" and "Escudo de pé: quebre os geradores em volta"
		or body:GetAttribute("Enraged") and "Ele se irritou! Golpes em dupla"
		or lesson > 0 and string.format("Você já conhece os golpes: +%d%% de dano nele", math.round(lesson * 100))
		or "Bata nele e desvie do que ficar vermelho"
end

-- ---------- Ciclo ----------
local wait = 0
RunService.Heartbeat:Connect(function(dt)
	wait += dt
	if wait < 1 / 40 then return end
	dt, wait = wait, 0
	local t, clock = now(), os.clock()
	local world = player:GetAttribute("CurrentPlanet") or "TerraNova"
	if arena and arena.World ~= world then stop() end
	if not arena then
		local site = siteOf(world)
		local body = site and site:FindFirstChild("Guardian")
		local phase = body and body:GetAttribute("Phase")
		if body and phase and phase ~= "won" and phase ~= "lost" then start(world, site, body) end
	end
	drawDizzy(t, clock)
	if not arena then return end
	if arena.Ending and clock - arena.EndedAt > 2.6 or not arena.Ending and not arena.Body.Parent then
		if arena.Ending == "won" then pulse(arena.Center + v(0, 0.5, 0), C.Gold, 10) end
		stop()
		return
	end
	if not arena.Ending then syncTotems() end
	-- Quem entrou no planeta com o escudo já de pé também precisa vê-lo.
	if arena.Body:GetAttribute("Phase") == "shield" and not arena.Shield and not arena.Ending then
		raiseShield()
	end
	for index = #arena.Attacks, 1, -1 do
		if drawAttack(arena.Attacks[index], t) then
			clearAttack(arena.Attacks[index])
			table.remove(arena.Attacks, index)
		end
	end
	pose(t, clock, dt)
	if arena.Line > 0 and clock - arena.Line > 3.4 then
		arena.Line = -9
		bubble:Hush()
	end
	drawPanel(t)
end)
