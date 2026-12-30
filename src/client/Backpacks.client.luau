-- Mochila de Poeira Cósmica visível nas costas de cada jogador (só apresentação).
-- Cada cliente desenha a mochila de todos a partir do atributo EquippedBackpack.
-- O desenho de cada uma fica em GearModels; aqui, encaixe nas costas, visor de
-- carga (mostra a carga real do jogador local; outros: meia carga) e animação.
-- Peças locais sem colisão/consulta/toque e sem massa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GearModels = require(script.Parent:WaitForChild("GearModels"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyBackpacks"
folder.Parent = workspace

-- LED de carga: Musgo (folga), Mostarda (quase cheia), Tijolo (cheia).
local LED_OK, LED_WARN, LED_FULL = Color3.fromHex("#7FD05A"), Color3.fromHex("#E8B42C"), Color3.fromHex("#C2412D")
local VERTICAL = CFrame.Angles(0, 0, math.rad(90)) -- eixo do cilindro na vertical

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Aplica a escala da mochila mantendo a rotação (a base continua colada nas costas).
local function scaled(cframe, scale)
	return CFrame.new(cframe.Position * scale) * cframe.Rotation
end

local rigs = {}
local localRatio = 0.5

local function clear(player)
	local rig = rigs[player]
	if rig then
		rig.model:Destroy()
		rigs[player] = nil
	end
end

-- Ajusta o indicador de carga (0–1): poeira nas cápsulas, magma na janela,
-- tamanho do núcleo prismático.
local function setFill(rig, ratio)
	ratio = math.clamp(ratio, 0, 1)
	local scale = rig.scale
	for _, entry in ipairs(rig.dust) do
		local fill = entry.fill
		local length = (fill.min + (fill.max - fill.min) * ratio) * scale
		local part = entry.part
		if fill.kind == "grow" then
			part.Size = Vector3.new(length, length, length)
		elseif fill.kind == "block" then
			part.Size = Vector3.new(part.Size.X, length, part.Size.Z)
			entry.weld.C0 = entry.base * CFrame.new(0, length / 2, 0)
		else
			-- Cilindro deitado no eixo X local; a base fica no fundo.
			part.Size = Vector3.new(length, part.Size.Y, part.Size.Z)
			entry.weld.C0 = entry.base * CFrame.new(0, length / 2, 0) * VERTICAL
		end
	end
	if rig.led then
		rig.led.Color = ratio >= 0.98 and LED_FULL or ratio >= 0.75 and LED_WARN or LED_OK
	end
end

local function attach(player)
	clear(player)
	local character = player.Character
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not torso or not torso:IsA("BasePart") then return end
	-- Id desconhecido usa a mochila inicial.
	local info = GearModels.pack(player:GetAttribute("EquippedBackpack"))
	local specs = GearModels.backpack(info)
	local scale = info.Scale
	local model = Instance.new("Model")
	model.Name = player.Name .. "_Backpack"
	local root = CFrame.new(0, 0.1, torso.Size.Z / 2)
	local back = torso.CFrame * root
	local rig = { model = model, scale = scale, dust = {}, tips = {}, floaters = {}, led = nil }
	for _, spec in ipairs(specs) do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Shape = spec.shape
		part.Size = spec.size * scale
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		GearModels.dress(part, spec)
		part.Parent = model
		-- Weld manual: permite mover poeira e prisma depois.
		local localCFrame = scaled(spec.cframe, scale)
		local weld = Instance.new("Weld")
		weld.Part0 = torso
		weld.Part1 = part
		weld.C0 = root * localCFrame
		weld.Parent = part
		part.CFrame = back * localCFrame
		if spec.fill then
			-- Base do indicador: ponto inferior (ou centro, no núcleo) sem a rotação do cilindro.
			table.insert(rig.dust, { part = part, weld = weld, fill = spec.fill,
				base = root * CFrame.new(localCFrame.Position) })
		end
		if spec.role == "blink" then
			table.insert(rig.tips, part)
		elseif spec.role == "float" then
			table.insert(rig.floaters, { weld = weld, base = weld.C0 })
		elseif spec.role == "led" then
			rig.led = part
		end
	end
	-- Sem luzes nem partículas: o tema do planeta está no material.
	model.Parent = folder
	rigs[player] = rig
	setFill(rig, player == localPlayer and localRatio or 0.5)
end

local function track(player)
	-- Espera o torso existir (R15 ou R6), inclusive para personagens já no jogo.
	local function onCharacter(character)
		local torso = character:WaitForChild("UpperTorso", 5) or character:FindFirstChild("Torso")
		if torso then attach(player) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	player:GetAttributeChangedSignal("EquippedBackpack"):Connect(function() attach(player) end)
	if player.Character then task.spawn(onCharacter, player.Character) end
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)

-- Gráficos reduzidos para a lâmpada e o prisma: redesenha todas.
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for player in pairs(rigs) do
		if player.Parent then attach(player) end
	end
end)

-- Carga do jogador local enche o indicador.
ClientState.Subscribe(function(snapshot)
	if not snapshot.Capacity or snapshot.Capacity <= 0 then return end
	localRatio = (snapshot.Weight or 0) / snapshot.Capacity
	local rig = rigs[localPlayer]
	if rig then setFill(rig, localRatio) end
end)

-- Lâmpada da antena pisca devagar e o prisma flutua (leve, 15 Hz); parados com
-- movimento reduzido ou gráficos reduzidos.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 15 then return end
	elapsed = 0
	if playerGui:GetAttribute("GalaxyReduceMotion") or lowGraphics() then return end
	local t = os.clock()
	local bob = CFrame.new(0, math.sin(t * 2) * 0.06, 0)
	for _, rig in pairs(rigs) do
		for _, tip in ipairs(rig.tips) do
			tip.Transparency = (math.floor(t) % 3 == 0) and 0 or 0.6
		end
		for _, floater in ipairs(rig.floaters) do
			floater.weld.C0 = bob * floater.base
		end
	end
end)
