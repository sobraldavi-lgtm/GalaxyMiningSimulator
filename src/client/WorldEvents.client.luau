-- Eventos do servidor, só apresentação: faixa com nome e tempo do evento em
-- andamento e as estrelas da Chuva de Estrelas. As regras estão em
-- WorldEventService, que publica ReplicatedStorage.WorldEvent e workspace.StarShards.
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
local settings = Config.WorldEvents
local board = ReplicatedStorage:WaitForChild("WorldEvent")
local shards = workspace:WaitForChild("StarShards")
local eventById = {}
for _, event in ipairs(settings.List) do eventById[event.Id] = event end

local function reduced() return playerGui:GetAttribute("GalaxyReduceMotion") == true end

-- ---------- Faixa ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyWorldEvent"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
local strip = Instance.new("Frame")
strip.Name = "EventStrip"
strip.BackgroundColor3 = C.Graphite
strip.BorderSizePixel = 0
strip.Visible = false
Theme.round(strip, 4)
local stroke = Theme.stroke(strip, C.Gold, 2)
strip.Parent = gui
local holder = Instance.new("Frame")
holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(0, 0.5)
holder.Position = UDim2.new(0, 6, 0.5, 0)
holder.Size = UDim2.fromOffset(38, 38)
holder.Parent = strip
local title = Theme.label(strip, "", 15, C.Chalk)
title.Font = Theme.Font.Label
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.fromOffset(52, 4)
title.Size = UDim2.new(1, -108, 0, 20)
Theme.fitText(title, 15, 9)
local detail = Theme.label(strip, "", 12, C.Dust)
detail.TextXAlignment = Enum.TextXAlignment.Left
detail.Position = UDim2.fromOffset(52, 24)
detail.Size = UDim2.new(1, -108, 0, 16)
Theme.fitText(detail, 12, 7)
local digits = Theme.label(strip, "", 17, C.Gold)
digits.Font = Theme.Font.Mono or Enum.Font.Code
digits.AnchorPoint = Vector2.new(1, 0.5)
digits.Position = UDim2.new(1, -8, 0.5, 0)
digits.Size = UDim2.fromOffset(46, 22)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, 46)
limit.Parent = strip

-- Mesma coluna da faixa do meteoro; desce um degrau quando ela está à mostra.
local function layout()
	local size = gui.AbsoluteSize
	local wide = size.X >= 900 and size.Y >= 520
	local split = not wide and size.X >= 560
	local meteor = playerGui:FindFirstChild("GalaxyMeteor")
	local step = meteor and meteor.MeteorStrip.Visible and 48 or 0
	local boss = playerGui:GetAttribute("GalaxyBossBar") and 70 or 0
	strip.AnchorPoint = (wide or split) and Vector2.new(1, 0) or Vector2.new(0.5, 0)
	strip.Position = wide and UDim2.new(1, -14, 0, 186 + step) or split and UDim2.new(1, -10, 0, 96 + step)
		or UDim2.new(0.5, 34, 0, 162 + step + boss)
	-- Empilhada, fica mais baixa: em 720p não encosta na "Próxima compra".
	strip.Size = wide and UDim2.fromOffset(250, step > 0 and 40 or 46) or split and UDim2.new(0.36, 0, 0, 46) or UDim2.new(1, -92, 0, 46)
end

local shown
local function show(event)
	shown = event
	if not event then return end
	local color = Color3.fromHex(event.Color)
	holder:ClearAllChildren()
	Theme.badge(holder, event.Icon, color, 38)
	stroke.Color = color
	title.Text = event.Name
	detail.Text = event.Detail
	Sound.play("reward", 1.1)
	Theme.pop(strip, 0.25)
end

-- ---------- Estrelas do chão ----------
local art = {} -- peça do servidor → { peças, posição, nascimento }
local folder = Instance.new("Folder")
folder.Name = "GalaxyStarShards"
folder.Parent = workspace
local GOLD, WHITE = Color3.fromHex("#FFD84A"), Color3.fromHex("#FFF7D6")

local function piece(size, color, transparency, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.Neon
	part.Color, part.Transparency, part.Size = color, transparency or 0, size
	return part
end

local function addShard(shard)
	if art[shard] or not shard:IsA("BasePart") then return end
	-- Estrela de cinco pontas: cinco losangos em leque e um miolo claro.
	local parts, rest = {}, {}
	for index = 1, 5 do
		parts[index] = piece(Vector3.new(0.95, 1.7, 0.5), GOLD)
		rest[index] = CFrame.Angles(0, 0, math.rad(index * 72)) * CFrame.new(0, 0.85, 0)
	end
	parts[6], rest[6] = piece(Vector3.new(1.3, 1.3, 0.7), WHITE), CFrame.Angles(0, 0, math.rad(45))
	parts[7], rest[7] = piece(Vector3.new(26, 0.7, 0.7), GOLD, 0.7, Enum.PartType.Cylinder), nil -- facho que se vê de longe
	for _, part in ipairs(parts) do part.Parent = folder end
	parts[7].CFrame = CFrame.new(shard.Position + Vector3.new(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	art[shard] = { parts = parts, rest = rest, at = shard.Position, planet = shard:GetAttribute("Planet"), born = os.clock() }
end

local function removeShard(shard)
	local entry = art[shard]
	art[shard] = nil
	if not entry then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local mine = root and board:GetAttribute("Id") and (root.Position - entry.at).Magnitude < settings.ShardReach + 4
	if mine then Sound.play("reward", 1.5 + math.random() * 0.3) end
	for index, part in ipairs(entry.parts) do
		if mine and index < 7 and not reduced() then
			-- Voa para o jogador e some.
			local tween = TweenService:Create(part, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = root.Position, Size = part.Size * 0.2 })
			tween.Completed:Once(function() part:Destroy() end)
			tween:Play()
		else
			part:Destroy()
		end
	end
end
shards.ChildAdded:Connect(addShard)
shards.ChildRemoved:Connect(removeShard)
for _, shard in ipairs(shards:GetChildren()) do addShard(shard) end

-- ---------- Ciclo ----------
local slow, fast = 1, 0
RunService.Heartbeat:Connect(function(dt)
	slow += dt
	fast += dt
	if slow >= 0.2 then
		slow = 0
		local event = eventById[board:GetAttribute("Id")]
		if event ~= shown then show(event) end
		strip.Visible = event ~= nil and playerGui:GetAttribute("GalaxyLoaded") == true and not playerGui:GetAttribute("GalaxyMenuOpen")
			and not playerGui:GetAttribute("GalaxyCutscene") and not playerGui:GetAttribute("GalaxyDrawerOpen")
			and not playerGui:GetAttribute("GalaxyShopOpen")
		if event then
			layout()
			local left = math.max(0, math.ceil((board:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()))
			digits.Text = string.format("%d:%02d", left // 60, left % 60)
		end
	end
	if fast < 1 / 30 or next(art) == nil then return end
	fast = 0
	local clock = os.clock()
	local parts, frames = {}, {}
	for _, entry in pairs(art) do
		-- Cai do céu ao nascer; depois gira devagar.
		local fall = reduced() and 0 or 1 - math.clamp((clock - entry.born) / 0.7, 0, 1)
		local body = CFrame.new(entry.at + Vector3.new(0, fall * fall * 60 + math.sin(clock * 2 + entry.at.X) * 0.3, 0))
			* CFrame.Angles(0, reduced() and 0 or clock * 2 + entry.at.Z, 0)
		for index = 1, 6 do
			table.insert(parts, entry.parts[index])
			table.insert(frames, body * entry.rest[index])
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
