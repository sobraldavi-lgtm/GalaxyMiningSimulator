-- Ferramenta de mineração visível na mão de cada jogador (só apresentação).
-- Cada cliente desenha a ferramenta de todos a partir do atributo
-- EquippedTool, publicado pelo servidor. Cinco famílias: picareta, broca,
-- martelo, lâmina e emissor.
-- O desenho de cada uma fica em GearModels; aqui, encaixe na mão, golpe e rastro.
-- Peças locais sem colisão/consulta/toque e sem massa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local GearModels = require(script.Parent:WaitForChild("GearModels"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyGear"
folder.Parent = workspace

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local BONE = Color3.fromHex("#E9E1CF")
local ORION = Color3.fromHex("#F26B1D")
local DUST = Color3.fromHex("#8C8478")
local REINFORCED = Color3.fromHex("#FFC93C")

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

local rigs = {}

local function clear(player)
	local rig = rigs[player]
	if rig then
		rig.model:Destroy()
		rigs[player] = nil
	end
end

local function emitter(parent, color, info)
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = SPARKLE
	particles.Color = color
	particles.LightEmission = 1
	particles.Rate = 10
	particles.Lifetime = NumberRange.new(0.3, 0.7)
	particles.Speed = NumberRange.new(0.5, 1.5)
	particles.Size = NumberSequence.new(0.25, 0)
	particles.SpreadAngle = Vector2.new(180, 180)
	for key, value in pairs(info or {}) do
		particles[key] = value
	end
	particles.Parent = parent
	return particles
end

local function attach(player, celebrate)
	clear(player)
	local character = player.Character
	if not character then return end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then return end
	local info = ArtStyle.tool(player:GetAttribute("EquippedTool"))
	-- Empunhadura: usa o RightGripAttachment do avatar (encaixa na palma em
	-- qualquer escala); sem ele, um ponto aproximado na base da mão.
	local gripAttachment = hand:FindFirstChild("RightGripAttachment")
	local gripOffset
	if gripAttachment and gripAttachment:IsA("Attachment") then
		gripOffset = CFrame.new(gripAttachment.Position) * CFrame.Angles(math.rad(-90), 0, 0)
	else
		gripOffset = CFrame.new(0, -hand.Size.Y / 2 + (hand.Name == "RightHand" and 0.05 or 0), 0)
			* CFrame.Angles(math.rad(-90), 0, 0)
	end
	local specs, anchors = GearModels.tool(info)
	-- Em pé, com a cara do bicho virada para a câmera do dono.
	if anchors.face then gripOffset *= CFrame.Angles(math.rad(58), 0, 0) * CFrame.Angles(0, math.pi, 0) end
	local low = lowGraphics()

	local model = Instance.new("Model")
	model.Name = player.Name .. "_" .. info.Id
	local handle
	local grip = hand.CFrame * gripOffset
	for index, spec in ipairs(specs) do
		local part = Instance.new("Part")
		part.Name = index == 1 and "Handle" or "Piece"
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Shape = spec.shape
		part.Size = spec.size
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = grip * spec.cframe
		GearModels.dress(part, spec)
		part.Parent = model
		if index == 1 then
			handle = part
			handle:SetAttribute("Local", spec.cframe)
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
	-- Reforço: um anel dourado por nível, empilhados num pino na ponta de baixo do
	-- cabo, que é a parte da ferramenta que a câmera de trás enxerga.
	local level = player:GetAttribute("ToolLevel") or 0
	for index = level > 0 and 0 or 1, level do
		local ring = Instance.new("Part")
		ring.Name = index == 0 and "Pino" or "Reforco"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = index == 0 and Vector3.new(0.3 + level * 0.17, 0.14, 0.14) or Vector3.new(0.1, 0.56 - index * 0.04, 0.56 - index * 0.04)
		ring.Color = index == 0 and DUST or REINFORCED
		ring.Material = index == 0 and Enum.Material.Metal or Enum.Material.Neon
		ring.Anchored, ring.Massless = false, true
		ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = false, false, false, false
		ring.CFrame = grip * CFrame.new(0, index == 0 and -0.75 - level * 0.085 or -0.72 - index * 0.17, 0) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = model
		local hold = Instance.new("WeldConstraint")
		hold.Part0, hold.Part1 = handle, ring
		hold.Parent = ring
	end
	-- Solda principal com C0 animável (balanço do golpe).
	local localGrip = handle:GetAttribute("Local")
	local weld = Instance.new("Weld")
	weld.Name = "GripWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = gripOffset
	weld.C1 = localGrip:Inverse()
	weld.Parent = handle

	local tipAttachment = Instance.new("Attachment")
	tipAttachment.Name = "Tip"
	tipAttachment.Position = localGrip:PointToObjectSpace(anchors.tip)
	tipAttachment.Parent = handle

	-- Sem luz nem partículas paradas na ferramenta: o brilho vem das peças de energia.
	-- Rastro do golpe (a partir do 5º nível): poeira cor de osso, discreta, ligado
	-- só durante o balanço.
	local trail
	if info.Tier >= 5 then
		local lowPoint = Instance.new("Attachment")
		lowPoint.Position = localGrip:PointToObjectSpace(anchors.trailA)
		lowPoint.Parent = handle
		local highPoint = Instance.new("Attachment")
		highPoint.Position = localGrip:PointToObjectSpace(anchors.trailB)
		highPoint.Parent = handle
		trail = Instance.new("Trail")
		trail.Attachment0 = lowPoint
		trail.Attachment1 = highPoint
		trail.Lifetime = 0.12
		trail.LightEmission = 0
		trail.Color = ColorSequence.new(BONE, DUST)
		trail.Transparency = NumberSequence.new(0.6, 1)
		trail.Enabled = false
		trail.Parent = handle
	end
	model.PrimaryPart = handle
	model.Parent = folder
	rigs[player] = { model = model, weld = weld, base = gripOffset, trail = trail }

	if celebrate and not low then
		-- Equipou: poucas faíscas de metal (laranja/osso), uma vez.
		local burst = emitter(handle, ColorSequence.new(ORION, BONE), {
			Rate = 0, LightEmission = 0.3, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(4, 8),
			Size = NumberSequence.new(0.2, 0),
		})
		burst:Emit(12)
		Debris:AddItem(burst, 1)
	end
end

local function track(player)
	local function onCharacter(character)
		-- Espera a mão existir (R15 ou R6).
		local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
		if hand then attach(player, false) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	-- Trocar de ferramenta zera o reforço: os dois atributos mudam juntos, um desenho só.
	local queued = false
	local function changed()
		if queued then return end
		queued = true
		task.defer(function()
			queued = false
			attach(player, true)
		end)
	end
	player:GetAttributeChangedSignal("EquippedTool"):Connect(changed)
	player:GetAttributeChangedSignal("ToolLevel"):Connect(changed)
	if player.Character then task.spawn(onCharacter, player.Character) end
end

for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)

-- Gráficos reduzidos liga/desliga as faíscas: redesenha todas.
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for player in pairs(rigs) do
		if player.Parent then attach(player, false) end
	end
end)

-- Balanço da ferramenta a cada golpe aceito do jogador local.
local swinging = false
playerGui:GetAttributeChangedSignal("GalaxySwing"):Connect(function()
	local rig = rigs[localPlayer]
	if not rig or swinging or playerGui:GetAttribute("GalaxyReduceMotion") then return end
	swinging = true
	if rig.trail then rig.trail.Enabled = true end
	local weld = rig.weld
	local windUp = TweenService:Create(weld, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = rig.base * CFrame.Angles(math.rad(35), 0, 0),
	})
	local strike = TweenService:Create(weld, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		C0 = rig.base * CFrame.Angles(math.rad(-40), 0, 0),
	})
	local settle = TweenService:Create(weld, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		C0 = rig.base,
	})
	windUp.Completed:Once(function() strike:Play() end)
	strike.Completed:Once(function() settle:Play() end)
	settle.Completed:Once(function()
		swinging = false
		if rig.trail then rig.trail.Enabled = false end
	end)
	windUp:Play()
	task.delay(0.6, function()
		swinging = false
		if rig.trail then rig.trail.Enabled = false end
	end)
end)
