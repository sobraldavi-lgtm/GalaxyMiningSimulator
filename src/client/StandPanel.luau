-- Painel flutuante das estruturas do mapa (OVNIs de pets e Máquina de Fusão): fica preso a uma
-- peça, ao lado dela, com teclas embaixo. Só desenho e posição; quem usa põe o conteúdo e a regra.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local C = Theme.Color
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local StandPanel = {}

function StandPanel.text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color
	label.TextSize = size
	label.Parent = parent
	Theme.fitText(label, size, 7)
	return label
end
local text = StandPanel.text

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = object
	return stroke
end

-- Quadro vazio e desligado: { gui, root, face, edge, scale, width, height, offset }. `info` é a altura da
-- placa de cima; o resto da altura é das teclas.
function StandPanel.new(name, adornee, color, width, height, info)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = adornee
	gui.Enabled = false
	gui.Parent = playerGui -- nunca numa pasta: ao renascer, o Roblox apagaria o painel
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(width, height)
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local shadow = Instance.new("Frame")
	shadow.Position = UDim2.fromOffset(3, 3)
	shadow.Size = UDim2.new(1, -3, 0, info - 3)
	shadow.BackgroundColor3 = C.Shadow
	shadow.BorderSizePixel = 0
	Theme.round(shadow, 8)
	shadow.Parent = root
	local face = Instance.new("Frame")
	face.Size = UDim2.new(1, -3, 0, info - 3)
	face.BackgroundColor3 = C.Graphite:Lerp(color, 0.16)
	face.BorderSizePixel = 0
	Theme.round(face, 8)
	local rim = edge(face, color, 2)
	face.Parent = root
	return { gui = gui, root = root, face = face, edge = rim, scale = scale, width = width, height = height, offset = Vector2.zero }
end

-- O painel fica ao lado da peça, para não cobrir a peça nem o personagem; no celular em pé não há
-- lado livre, e ele sobe. Em qualquer tela ele desvia dos cartões do alto e das bordas.
local HUD = { { "GalaxyHUD", "Currencies" }, { "GalaxyHUD", "NextGoal" }, { "GalaxyProgress", "Experience" }, { "GalaxyProgress", "MissionTracker" } }
function StandPanel.follow(panel)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local view = camera.ViewportSize
	local narrow = view.X < 700
	local zoom = math.clamp(math.min(view.Y / 620, view.X / (panel.width + 36)), 0.7, narrow and 0.85 or 1.1)
	local width, height = panel.width * zoom, panel.height * zoom
	if panel.scale.Scale ~= zoom then
		panel.scale.Scale = zoom
		panel.gui.Size = UDim2.fromOffset(width, height)
	end
	local at = camera:WorldToScreenPoint(panel.gui.Adornee.Position)
	-- reach: raio da estrutura em studs, quando ela é mais larga que a peça em que o painel se prende.
	local side = panel.reach and camera:WorldToScreenPoint(panel.gui.Adornee.Position + camera.CFrame.RightVector * panel.reach).X - at.X + 10 or 44
	local x, y = at.X + width / 2 + side, at.Y + height * 0.12
	-- low: a peça está fazendo alguma coisa e não pode ficar tapada.
	if narrow then x, y = at.X, panel.low and view.Y or at.Y - height / 2 - 40 end
	x = math.clamp(x, width / 2 + 8, math.max(view.X - width / 2 - 8, width / 2 + 8))
	local top = 8
	for _, path in ipairs(HUD) do
		local screen = playerGui:FindFirstChild(path[1])
		local card = screen and screen:FindFirstChild(path[2])
		if card and card.Visible then
			local from, size = card.AbsolutePosition, card.AbsoluteSize
			if from.X < x + width / 2 and from.X + size.X > x - width / 2 and from.Y < view.Y * 0.4 then top = math.max(top, from.Y + size.Y + 8) end
		end
	end
	y = math.max(math.min(y, view.Y - GuiService:GetGuiInset().Y - height / 2 - 8), top + height / 2)
	-- Em unidades do próprio painel; para cima é positivo.
	local offset = Vector2.new((x - at.X) / width, (at.Y - y) / height)
	if (offset - panel.offset).Magnitude > 0.004 then
		panel.offset = offset
		panel.gui.SizeOffset = offset
	end
end

-- Tecla do painel: capa de tecla, o que faz e uma linha de detalhe (note). No toque, a tecla
-- inteira é o botão: entry.prompt é o ProximityPrompt que ela aperta.
function StandPanel.key(parent, name, position, size, action)
	local key = Instance.new("TextButton")
	key.Name = name
	key.Text = ""
	key.AutoButtonColor = false
	key.BackgroundTransparency = 1
	key.Position = position
	key.Size = size
	key.Parent = parent
	local base = Instance.new("Frame")
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = C.Shadow
	base.BorderSizePixel = 0
	Theme.round(base, 7)
	base.Parent = key
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 1, -5)
	face.BorderSizePixel = 0
	Theme.round(face, 7)
	edge(face, C.Shadow, 2)
	face.Parent = key
	local cap = Instance.new("Frame")
	cap.Position = UDim2.new(0, 7, 0.5, -20)
	cap.Size = UDim2.fromOffset(40, 40)
	cap.BackgroundColor3 = C.Bone
	cap.BorderSizePixel = 0
	Theme.round(cap, 6)
	edge(cap, C.Shadow, 1.5)
	cap.Parent = face
	local letter = text(cap, "", 22, C.Ink, Theme.Font.Mono)
	letter.Size = UDim2.fromScale(1, 1)
	local title = text(face, action, 17, C.Ink)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.new(0, 55, 0.5, -20)
	title.Size = UDim2.new(1, -61, 0, 21)
	local note = text(face, "", 14, C.Ink, Theme.Font.Mono)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Position = UDim2.new(0, 55, 0.5, 1)
	note.Size = UDim2.new(1, -61, 0, 17)
	local entry = { face = face, letter = letter, note = note, action = title }
	key.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 4)
		if entry.prompt then entry.prompt:InputHoldBegin() end
	end)
	local function release()
		face.Position = UDim2.fromOffset(0, 0)
		if entry.prompt then entry.prompt:InputHoldEnd() end
	end
	key.MouseButton1Up:Connect(release)
	key.MouseLeave:Connect(release)
	return entry
end

-- O que vai escrito na capa: a tecla, o botão do controle ou `touch`.
function StandPanel.letter(prompt, inputType, touch)
	if inputType == Enum.ProximityPromptInputType.Touch then return touch end
	if inputType == Enum.ProximityPromptInputType.Gamepad then return (prompt.GamepadKeyCode.Name:gsub("^Button", "")) end
	return prompt.KeyboardKeyCode.Name
end

return StandPanel
