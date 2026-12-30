-- Cena de entrada: toca uma vez para cada jogador que entra no servidor.
-- A Orion Scout chega de Asterion, sobrevoa Terra Nova, mostra a mina e pousa
-- atrás do personagem; a câmera termina onde a câmera normal do jogo começa.
--
-- Só apresentação, só neste cliente: a nave é um clone local do modelo do Hangar,
-- nenhuma regra, posição ou recompensa muda, e o servidor não participa.
--  • "Pular" (botão, Espaço, Enter ou B no controle) termina na hora.
--  • Movimento reduzido: planos parados, sem voo de câmera nem tremor.
--  • Cada parte da cena registra em onFinish como desfazer o que mexeu. Se algo falhar no
--    meio, o erro aparece no Output e a vigia encerra: a cena nunca prende o jogador.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local C = Theme.Color

local STEP_NAME = "GalaxyCutscene"
local reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true
local random = Random.new()

-- Avisa os outros scripts (tutorial, prêmio diário, cliques) que a cena está no ar.
playerGui:SetAttribute("GalaxyCutscene", true)
playerGui:SetAttribute("GalaxyMenuOpen", true)

-- ---------- Encerramento (antes de montar qualquer coisa) ----------
local finished = false
local undo = {}
local function onFinish(restore)
	if finished then task.spawn(restore) else table.insert(undo, restore) end
end
-- Do último registrado para o primeiro, cada um na sua linha: um erro não impede os outros.
local function finish()
	if finished then return end
	finished = true
	for index = #undo, 1, -1 do task.spawn(undo[index]) end
end
local scene, sceneBegan = coroutine.running(), os.clock()
task.spawn(function()
	-- Morta sem ter chamado finish = parou num erro. O limite cobre uma espera que não acaba.
	while not finished do
		task.wait(0.25)
		if coroutine.status(scene) == "dead" or os.clock() - sceneBegan > 75 then finish() end
	end
end)

local world = workspace:WaitForChild("TerraNova", 10)
local camera = workspace.CurrentCamera

-- ---------- Interface da cena ----------
local gui = Instance.new("ScreenGui")
gui.Name = "GalaxyCutscene"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 90 -- abaixo da tela de carregamento (100), acima do resto
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- Duas chapas (em cima e embaixo): faixas de cinema durante o plano e, no corte,
-- uma comporta que fecha e abre. A borda tem a faixa de segurança da Companhia.
local BAR = 0.105
local shutters = {}
for index = 1, 2 do
	local top = index == 1
	local bar = Instance.new("Frame")
	bar.Name = top and "ShutterTop" or "ShutterBottom"
	bar.AnchorPoint = Vector2.new(0, top and 0 or 1)
	bar.Position = UDim2.fromScale(0, top and 0 or 1)
	bar.Size = UDim2.fromScale(1, 0.5)
	bar.BackgroundColor3 = C.Charcoal
	bar.BorderSizePixel = 0
	bar.ZIndex = 5
	bar.Parent = gui
	local stripe = Theme.hazardStripe(bar, { Size = UDim2.new(1, 0, 0, 6), Count = 220,
		Position = top and UDim2.new(0, 0, 1, -6) or UDim2.new() })
	stripe.ZIndex = 6
	shutters[index] = bar
end
local function shutter(height, seconds)
	for _, bar in ipairs(shutters) do
		if seconds <= 0 then
			bar.Size = UDim2.fromScale(1, height)
		else
			TweenService:Create(bar, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
				{ Size = UDim2.fromScale(1, height) }):Play()
		end
	end
end

local function label(parent, text, size, color, font)
	local object = Theme.label(parent, text, size, color)
	object.Font = font
	object.BackgroundTransparency = 1
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.TextWrapped = false
	return object
end

-- Letreiro de lugar (canto superior esquerdo): etiqueta, nome e uma linha de contexto.
local place = Instance.new("CanvasGroup")
place.Name = "Place"
place.AnchorPoint = Vector2.new(0, 0)
place.Position = UDim2.new(0.05, 0, BAR + 0.05, 0)
place.Size = UDim2.new(0.8, 0, 0, 104)
place.BackgroundTransparency = 1
place.GroupTransparency = 1
place.ZIndex = 4
place.Parent = gui
local placeLimit = Instance.new("UISizeConstraint")
placeLimit.MaxSize = Vector2.new(520, 104)
placeLimit.Parent = place
local placeRule = Instance.new("Frame")
placeRule.Size = UDim2.new(0, 6, 1, 0)
placeRule.BackgroundColor3 = C.Orange
placeRule.BorderSizePixel = 0
placeRule.Parent = place
local placeCode = label(place, "", 15, C.Gold, Theme.Font.Mono)
placeCode.Position = UDim2.fromOffset(20, 0)
placeCode.Size = UDim2.new(1, -20, 0, 20)
local placeName = label(place, "", 46, C.Chalk, Theme.Font.Display)
placeName.Position = UDim2.fromOffset(20, 20)
placeName.Size = UDim2.new(1, -20, 0, 54)
Theme.fitText(placeName, 46, 18)
local placeNote = label(place, "", 17, C.Bone, Theme.Font.Body)
placeNote.Position = UDim2.fromOffset(20, 76)
placeNote.Size = UDim2.new(1, -20, 0, 24)
Theme.fitText(placeNote, 17, 10)
local function showPlace(code, name, note)
	placeCode.Text, placeName.Text, placeNote.Text = code, name, note
	place.GroupTransparency = 1
	TweenService:Create(place, TweenInfo.new(reduced and 0.01 or 0.45), { GroupTransparency = 0 }):Play()
end
local function hidePlace()
	TweenService:Create(place, TweenInfo.new(reduced and 0.01 or 0.3), { GroupTransparency = 1 }):Play()
end

-- Rádio (embaixo, centralizado): placa cor de osso com quem fala e a fala digitada.
local radio = Instance.new("Frame")
radio.Name = "Radio"
radio.AnchorPoint = Vector2.new(0.5, 1)
radio.Position = UDim2.new(0.5, 0, 1 - BAR, -20)
radio.Size = UDim2.new(0.84, 0, 0, 84)
radio.BackgroundTransparency = 1
radio.Visible = false
radio.ZIndex = 4
radio.Parent = gui
local radioLimit = Instance.new("UISizeConstraint")
radioLimit.MaxSize = Vector2.new(600, 84)
radioLimit.Parent = radio
local radioShadow = Instance.new("Frame")
radioShadow.Position = UDim2.fromOffset(4, 4)
radioShadow.Size = UDim2.fromScale(1, 1)
radioShadow.BackgroundColor3 = C.Shadow
radioShadow.BorderSizePixel = 0
Theme.round(radioShadow, 5)
radioShadow.Parent = radio
local radioPlate = Instance.new("Frame")
radioPlate.Size = UDim2.fromScale(1, 1)
radioPlate.BackgroundColor3 = C.Bone
radioPlate.BorderSizePixel = 0
radioPlate.ZIndex = 2
Theme.round(radioPlate, 5)
Theme.stroke(radioPlate, C.Edge, 1)
radioPlate.Parent = radio
local portrait = Theme.badge(radioPlate, "robot", C.Teal, 60)
portrait.AnchorPoint = Vector2.new(0, 0.5)
portrait.Position = UDim2.new(0, 12, 0.5, 0)
local speaker = label(radioPlate, "", 13, C.Brick, Theme.Font.Mono)
speaker.Position = UDim2.fromOffset(88, 10)
speaker.Size = UDim2.new(1, -100, 0, 16)
local speech = label(radioPlate, "", 19, C.Ink, Theme.Font.Body)
speech.Position = UDim2.fromOffset(88, 28)
speech.Size = UDim2.new(1, -100, 1, -36)
speech.TextWrapped = true
speech.TextYAlignment = Enum.TextYAlignment.Center
Theme.fitText(speech, 19, 11)
local speechToken = 0
local function say(who, text)
	speechToken += 1
	local token = speechToken
	speaker.Text = who
	speech.Text = text
	radio.Visible = true
	Sound.play("open", 1.6)
	local total = utf8.len(text) or #text
	if reduced then
		speech.MaxVisibleGraphemes = -1
		return
	end
	speech.MaxVisibleGraphemes = 0
	task.spawn(function()
		local began = os.clock()
		while token == speechToken and gui.Parent do
			local shown = math.floor((os.clock() - began) * 42)
			if shown >= total then break end
			speech.MaxVisibleGraphemes = shown
			task.wait()
		end
		if token == speechToken then speech.MaxVisibleGraphemes = -1 end
	end)
end
local function hush()
	speechToken += 1
	radio.Visible = false
end

-- Título do jogo, no último plano.
local title = Instance.new("CanvasGroup")
title.Name = "Title"
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.36)
title.Size = UDim2.new(0.88, 0, 0, 150)
title.BackgroundTransparency = 1
title.GroupTransparency = 1
title.ZIndex = 4
title.Parent = gui
local titleLimit = Instance.new("UISizeConstraint")
titleLimit.MaxSize = Vector2.new(760, 150)
titleLimit.Parent = title
local titleTag = Theme.tag(title, "COMPANHIA DE MINERAÇÃO ORION", C.Orange, C.Ink)
titleTag.AnchorPoint = Vector2.new(0.5, 0)
titleTag.Position = UDim2.fromScale(0.5, 0.02)
titleTag.Size = UDim2.fromOffset(268, 24)
for offset = 1, 0, -1 do -- sombra sólida deslocada, depois o letreiro
	local name = Theme.label(title, "Galaxy Mining Simulator", 78, offset == 1 and C.Shadow or C.Bone)
	name.Font = Theme.Font.Hero
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, offset * 4, 0, 30 + offset * 4)
	name.Size = UDim2.new(1, -12, 0, 90)
	name.ZIndex = 2 - offset
	Theme.fitText(name, 78, 24)
end
local titleRule = Theme.hazardStripe(title, { Size = UDim2.new(0.5, 0, 0, 8), Position = UDim2.new(0.25, 0, 0, 130), Count = 40 })
titleRule.ZIndex = 2

-- Botão de pular, dentro da chapa de baixo.
local skip = Theme.action(gui, "Pular", C.Graphite, { Size = UDim2.fromOffset(112, 40), TextSize = 17, Name = "Skip" })
skip.AnchorPoint = Vector2.new(1, 1)
skip.Position = UDim2.new(1, -20, 1, -14)
skip.ZIndex = 8
skip.Activated:Connect(finish)
local inputConnection = UserInputService.InputBegan:Connect(function(input)
	local key = input.KeyCode
	if key == Enum.KeyCode.Space or key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonB then finish() end
end)
onFinish(function()
	inputConnection:Disconnect()
	playerGui:SetAttribute("GalaxyMenuOpen", false)
	playerGui:SetAttribute("GalaxyCutscene", false)
	hush()
	skip:Destroy()
	place.Visible = false
	shutter(0, reduced and 0 or 0.45)
	TweenService:Create(title, TweenInfo.new(reduced and 0.01 or 0.6), { GroupTransparency = 1 }):Play()
	task.wait(0.8)
	gui:Destroy()
end)

-- ---------- Esconder o resto da interface ----------
-- Guarda o que cada tela queria mostrar e devolve no fim, inclusive as que os
-- outros scripts criarem ou ligarem durante a cena.
local hiddenGuis = {} -- [LayerCollector] = { wanted, connection }
local restoring = false
local function hide(object)
	if object == gui or object.Name == "GalaxyLoading" or hiddenGuis[object] or not object:IsA("LayerCollector") then return end
	local entry = { wanted = object.Enabled }
	hiddenGuis[object] = entry
	object.Enabled = false
	entry.connection = object:GetPropertyChangedSignal("Enabled"):Connect(function()
		if restoring or not object.Enabled then return end
		entry.wanted = true
		object.Enabled = false
	end)
end
for _, child in ipairs(playerGui:GetDescendants()) do hide(child) end
local guiAdded = playerGui.DescendantAdded:Connect(hide)
-- Letreiros flutuantes do mundo também saem de cena (as placas pintadas ficam).
local function hideFloating(object)
	if object:IsA("BillboardGui") then hide(object) end
end
for _, object in ipairs(workspace:GetDescendants()) do hideFloating(object) end
local floatingAdded = workspace.DescendantAdded:Connect(hideFloating)
onFinish(function()
	guiAdded:Disconnect()
	floatingAdded:Disconnect()
	-- Cada tela volta ao que queria mostrar.
	playerGui:SetAttribute("GalaxyMenuOpen", false)
	restoring = true
	for object, entry in pairs(hiddenGuis) do
		entry.connection:Disconnect()
		if object.Parent and entry.wanted then object.Enabled = true end
	end
end)

local coreTypes = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Chat, Enum.CoreGuiType.EmotesMenu }
local coreWanted = {}
for _, kind in ipairs(coreTypes) do
	coreWanted[kind] = StarterGui:GetCoreGuiEnabled(kind)
	StarterGui:SetCoreGuiEnabled(kind, false)
end
local promptsWanted = ProximityPromptService.Enabled
ProximityPromptService.Enabled = false
onFinish(function()
	ProximityPromptService.Enabled = promptsWanted
	for _, kind in ipairs(coreTypes) do StarterGui:SetCoreGuiEnabled(kind, coreWanted[kind]) end
end)

-- ---------- Personagem parado ----------
local anchoredRoot = nil
local function holdCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and not finished then
		root.Anchored = true
		anchoredRoot = root
	end
end
local characterAdded = player.CharacterAdded:Connect(holdCharacter)
onFinish(function()
	characterAdded:Disconnect()
	if anchoredRoot and anchoredRoot.Parent then anchoredRoot.Anchored = false end
end)
if player.Character then task.spawn(holdCharacter, player.Character) end

-- ---------- Nave (clone local da Orion Scout do Hangar) ----------
local stage = Instance.new("Folder")
stage.Name = "GalaxyCutsceneStage"
stage.Parent = workspace
local leaveStage = function() stage:Destroy() end -- vira a decolagem quando a cena estiver pronta
onFinish(function() leaveStage() end)

local hangar = world and world:WaitForChild("Hangar", 10)
if hangar then hangar:WaitForChild("OrionScout", 10) end
local shipParts, shipOffsets, exhausts = {}, {}, {}
local shipFrame = CFrame.new(0, 400, 0)
-- A nave é a que tem casco (a frente dela é o -Z dele). Só o nome não basta: um lugar
-- sincronizado por várias versões pode guardar uma "OrionScout" antiga ao lado da nova.
local hull, hullParts = nil, {}
for _, model in ipairs(hangar and hangar:GetChildren() or {}) do
	if model.Name ~= "OrionScout" then continue end
	local parts, found = {}, nil
	for _, part in ipairs(model:GetDescendants()) do
		if not part:IsA("BasePart") then continue end
		table.insert(parts, part)
		if part.Name:match("^Casco") then found = part end
	end
	if found then hull, hullParts = found, parts end
end
if hull then
	local origin = hull.CFrame
	for _, part in ipairs(hullParts) do
		local copy = part:Clone()
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.Parent = stage
		table.insert(shipParts, copy)
		table.insert(shipOffsets, origin:ToObjectSpace(part.CFrame))
		if part.Name:match("^Exaustor") then
			copy.Material = Enum.Material.Neon
			copy.Color = Color3.fromHex("#FFB36B")
			local light = Instance.new("PointLight")
			light.Color = copy.Color
			light.Range = 22
			light.Brightness = 2
			light.Parent = copy
			local plume = Instance.new("ParticleEmitter")
			plume.Texture = "rbxasset://textures/particles/fire_main.dds"
			plume.Color = ColorSequence.new(Color3.fromHex("#FFE2B8"), Color3.fromHex("#E8641A"))
			plume.LightEmission = 0.8
			plume.Size = NumberSequence.new(1.8, 0.2)
			plume.Transparency = NumberSequence.new(0.35, 1)
			plume.Lifetime = NumberRange.new(0.18, 0.3)
			plume.Speed = NumberRange.new(16, 22)
			plume.Rate = 45
			plume.EmissionDirection = Enum.NormalId.Right -- eixo do cilindro = traseira
			plume.LockedToPart = true
			plume.Parent = copy
			table.insert(exhausts, { part = copy, plume = plume, light = light })
		end
	end
end
local function placeShip(frame)
	shipFrame = frame
	if #shipParts == 0 then return end
	local frames = table.create(#shipParts)
	for index, offset in ipairs(shipOffsets) do frames[index] = frame * offset end
	workspace:BulkMoveTo(shipParts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Poeira do pouso: um anel baixo que se abre sob a nave.
local LANDING = Vector3.new(0, 6.15, 38) -- altura do casco com o trem no chão
local dustPad = Instance.new("Part")
dustPad.Anchored = true
dustPad.CanCollide = false
dustPad.CanQuery = false
dustPad.CanTouch = false
dustPad.Transparency = 1
dustPad.Size = Vector3.new(16, 1, 16)
dustPad.Position = Vector3.new(LANDING.X, 1.2, LANDING.Z)
dustPad.Parent = stage
local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromHex("#C9A98C"), Color3.fromHex("#8E6F57"))
dust.LightInfluence = 1
dust.Size = NumberSequence.new(2, 7)
dust.Transparency = NumberSequence.new(0.7, 1)
dust.Lifetime = NumberRange.new(1.4, 2.4)
dust.Speed = NumberRange.new(8, 16)
dust.SpreadAngle = Vector2.new(88, 88)
dust.Acceleration = Vector3.new(0, -4, 0)
dust.Drag = 3
dust.Rate = 46
dust.Rotation = NumberRange.new(0, 360)
dust.Enabled = false
dust.Parent = dustPad

local depth = Instance.new("DepthOfFieldEffect")
depth.Name = "GalaxyCutsceneDepth"
depth.FarIntensity = 0
depth.NearIntensity = 0
depth.Parent = Lighting

-- Em órbita não há poeira no ar: o primeiro plano usa a atmosfera mais rala.
local atmosphere = Lighting:FindFirstChild("TerraNovaAtmosphere") or Lighting:FindFirstChildOfClass("Atmosphere")
local groundDensity = atmosphere and atmosphere.Density or 0
onFinish(function()
	depth:Destroy()
	if atmosphere then atmosphere.Density = groundDensity end
end)

-- ---------- Planos ----------
local function smooth(t) return t * t * (3 - 2 * t) end
local function easeOut(t) return 1 - (1 - t) ^ 3 end
-- Curva suave que passa por todos os pontos (Catmull-Rom).
local function along(points, t)
	local spans = #points - 1
	local at = math.clamp(t, 0, 1) * spans
	local index = math.min(math.floor(at), spans - 1)
	local k = at - index
	local b, c = points[index + 1], points[index + 2]
	local a, d = points[index] or b, points[index + 3] or c
	return (b * 2 + (c - a) * k + (a * 2 - b * 5 + c * 4 - d) * k ^ 2 + (b * 3 - a - c * 3 + d) * k ^ 3) * 0.5
end
-- Nave seguindo a curva, com o bico para a frente e inclinada nas curvas.
local function fly(points, t, bank)
	local here, ahead = along(points, t), along(points, math.min(t + 0.02, 1))
	if (ahead - here).Magnitude < 0.05 then here, ahead = along(points, 0.97), along(points, 1) end
	return CFrame.lookAt(along(points, t), along(points, t) + (ahead - here).Unit) * CFrame.Angles(0, 0, bank or 0)
end

local function v(x, y, z) return Vector3.new(x, y, z) end
local ORBIT = { v(210, 330, 470), v(120, 292, 340), v(20, 246, 200), v(-60, 205, 70) }
local APPROACH = { v(236, 74, 150), v(168, 58, 60), v(96, 46, -28), v(20, 42, -96), v(-66, 38, -84) }
local DESCENT = { v(-46, 60, 96), v(-22, 40, 66), v(-3, 24, 41), LANDING + v(0, 7, 0), LANDING }

-- Pose final da câmera: atrás do personagem, como a câmera normal do jogo.
local function gameCamera()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local base = root and root.CFrame or CFrame.new(0, 5, 0)
	local focus = base.Position + v(0, 1.5, 0)
	return base, focus
end

local LANDED = CFrame.lookAt(LANDING, LANDING + v(0.35, 0, -1))
local name = player.DisplayName

-- Cada plano: duração, começo (textos) e desenho (t de 0 a 1 → câmera, campo de visão).
local shots = {
	{ -- 1. Asterion e, lá embaixo, o platô de Terra Nova.
		Length = 5.6,
		Air = 0.35,
		Start = function()
			showPlace("SISTEMA ASTERION", "Terra Nova", "Colônia de mineração 07 da Companhia Orion")
		end,
		Frame = function(t)
			placeShip(fly(ORBIT, 0.08 + t * 0.84, math.rad(-10 + t * 14)))
			local at = v(150, 318, 452):Lerp(v(96, 286, 392), smooth(t))
			return CFrame.lookAt(at, v(-150, 190, -260):Lerp(v(-130, 130, -160), smooth(t))), 58 - 6 * t
		end,
	},
	{ -- 2. A nave sobrevoa o hangar e o poço; a câmera passa de trás para o lado.
		Length = 5.2,
		Start = function()
			hidePlace()
			say("ORBI, torre de controle", "Orion Sete, aqui é a torre. Pista livre, podem descer.")
		end,
		Frame = function(t)
			local ship = fly(APPROACH, 0.05 + t * 0.85, math.rad(12 * math.sin(t * math.pi)))
			placeShip(ship)
			-- Arco em volta da nave, sempre à mesma distância: de trás para a frente.
			local turn = math.rad(28 + 112 * smooth(t))
			local offset = v(math.sin(turn) * 31, 7 - 3 * t, math.cos(turn) * 31)
			return CFrame.lookAt(ship.Position + CFrame.lookAt(Vector3.zero, ship.LookVector * v(1, 0, 1)):VectorToWorldSpace(offset),
				ship.Position + v(0, -2, 0)), 62
		end,
	},
	{ -- 3. A mina: travelling baixo rente aos minérios.
		Length = 4.6,
		Focus = 17,
		Start = function()
			say("ORBI, torre de controle", "Ferro, cobre e cristal. Quebrou, nasce outro na hora.")
			local hit = playerGui:FindFirstChild("GalaxyOreHit")
			local deposits = world:FindFirstChild("OreDeposits")
			if not hit or not deposits then return end
			-- Lascas voando dos depósitos, como numa mina em serviço (efeito local).
			for beat, ore in ipairs({ "Copper", "Crystal", "Iron", "Copper", "Crystal" }) do
				task.delay(0.35 + beat * 0.7, function()
					local group = deposits:FindFirstChild(ore)
					local base = group and group:FindFirstChildWhichIsA("BasePart")
					if base and gui.Parent then hit:Fire(base, false) end
				end)
			end
		end,
		Frame = function(t)
			placeShip(CFrame.new(0, 500, 0))
			local at = v(-27, 5.2, -110):Lerp(v(21, 7.4, -113), smooth(t))
			return CFrame.lookAt(at, v(-8, 6.4, -138):Lerp(v(6, 7.4, -138), smooth(t))), 56
		end,
	},
	{ -- 4. Pouso, visto do chão.
		Length = 5,
		Start = function()
			hush()
			showPlace("PRAÇA ORION", "Pouso autorizado", "Nave Orion Scout, matrícula OS-07")
		end,
		Frame = function(t)
			local down = easeOut(math.min(t / 0.82, 1))
			local path = fly(DESCENT, down)
			-- Endireita a nave para o rumo do pouso.
			local level = path.Rotation:Lerp(LANDED.Rotation, smooth(math.clamp(down * 1.25, 0, 1)))
			placeShip(CFrame.new(path.Position) * level)
			dust.Enabled = down > 0.55 and t < 0.86
			local at = v(23, 3.4, 13):Lerp(v(19, 4.2, 15), smooth(t))
			local shake = Vector3.zero
			if not reduced and t > 0.7 and t < 0.92 then
				local force = 0.16 * (1 - math.abs(t - 0.8) / 0.12)
				if force > 0 then
					shake = v(random:NextNumber(-force, force), random:NextNumber(-force, force), 0)
				end
			end
			return CFrame.lookAt(at + shake, shipFrame.Position:Lerp(LANDING + v(0, 1, 0), smooth(t)) + shake), 64
		end,
	},
	{ -- 5. O novo minerador, o título e a volta à câmera do jogo.
		Length = 5.8,
		Start = function()
			hidePlace()
			say("ORBI, torre de controle", "Contrato assinado, " .. name .. ". Bom turno.")
			task.delay(1.9, function()
				if not gui.Parent then return end
				hush()
				Sound.play("reward", 0.8)
				TweenService:Create(title, TweenInfo.new(reduced and 0.01 or 0.5), { GroupTransparency = 0 }):Play()
			end)
		end,
		Frame = function(t)
			placeShip(LANDED)
			local base, focus = gameCamera()
			-- Meia-volta em torno do personagem: começa de frente, acaba atrás dele.
			local k = smooth(math.clamp((t - 0.08) / 0.86, 0, 1))
			local angle = math.rad(-152 * (1 - k))
			local radius = 8.5 + (13 - 8.5) * k
			local orbit = CFrame.new(focus) * base.Rotation * CFrame.Angles(0, angle, 0)
			local at = (orbit * CFrame.new(0, 0.4 + 4.6 * k, radius)).Position
			return CFrame.lookAt(at, focus + v(0, 0.6 * (1 - k), 0)), 60 + 10 * k
		end,
	},
}

-- A nave decola e vai embora atrás do jogador.
local function takeOff()
	dust.Enabled = false
	if reduced or #shipParts == 0 or (shipFrame.Position - LANDING).Magnitude > 1 then
		stage:Destroy()
		return
	end
	local began = os.clock()
	dust.Enabled = true
	while true do
		local t = (os.clock() - began) / 6
		if t >= 1 then break end
		if t > 0.25 then dust.Enabled = false end
		local rise = LANDING + v(120 * t ^ 3, 24 * smooth(math.min(t * 2, 1)) + 150 * t ^ 3, 190 * t ^ 3)
		local heading = LANDED.Rotation:Lerp(CFrame.lookAt(Vector3.zero, v(0.55, 0.3, 1)).Rotation, smooth(math.min(t * 1.6, 1)))
		placeShip(CFrame.new(rise) * heading)
		RunService.Heartbeat:Wait()
	end
	stage:Destroy()
end

-- ---------- Execução ----------
local current, startedAt = nil, 0
local function drawShot()
	if finished or not current then return end
	local t = math.clamp((os.clock() - startedAt) / current.Length, 0, 1)
	if reduced then t = 0.55 end -- um quadro parado por plano
	if current == shots[5] and reduced then t = 1 end
	camera.CameraType = Enum.CameraType.Scriptable -- o Roblox pode devolver a câmera ao nascer
	local frame, view = current.Frame(t)
	camera.CFrame = frame
	camera.FieldOfView = view
	depth.FarIntensity = current.Focus and 0.35 or 0
	depth.FocusDistance = current.Focus or 60
	depth.InFocusRadius = 14
	if atmosphere then atmosphere.Density = groundDensity * (current.Air or 1) end
end
if finished then return end -- pulada durante a montagem
leaveStage = takeOff
local previousSubject = camera.CameraSubject
onFinish(function()
	RunService:UnbindFromRenderStep(STEP_NAME)
	-- Câmera: volta ao normal já olhando para onde o personagem olha.
	local base, focus = gameCamera()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	camera.CFrame = CFrame.lookAt((CFrame.new(focus) * base.Rotation * CFrame.new(0, 5, 13)).Position, focus)
	camera.FieldOfView = 70
	camera.CameraSubject = humanoid or previousSubject
	camera.CameraType = Enum.CameraType.Custom
end)
RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, drawShot)

-- O primeiro plano já fica pronto (com a comporta fechada) atrás do carregamento.
current, startedAt = shots[1], os.clock()
drawShot()

-- Espera a tela de carregamento terminar (com limite, caso ela não exista).
local waited = os.clock()
while not playerGui:GetAttribute("GalaxyLoaded") and os.clock() - waited < 30 and not finished do
	startedAt = os.clock() -- a cena só começa a contar depois
	task.wait()
end

-- As preferências salvas chegam durante o carregamento: vale a mais recente.
reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true

local total = 0
for _, shot in ipairs(shots) do total += shot.Length end
task.delay(total + 6, finish)

local CUT = reduced and 0 or 0.2
for index, shot in ipairs(shots) do
	if finished then break end
	current, startedAt = shot, os.clock()
	shutter(BAR, index == 1 and not reduced and 0.7 or CUT)
	shot.Start()
	while not finished and os.clock() - startedAt < shot.Length - (index < #shots and CUT or 0) do task.wait() end
	if finished then break end
	if index < #shots then
		shutter(0.5, CUT)
		if CUT > 0 then task.wait(CUT) end
	end
end
finish()
