-- Conferência no Studio: botão "TESTE" (só no Studio) com um passeio automático que visita os
-- mundos, abre os menus, minera, desce no Buraco, mede quadros por segundo e confere sons e
-- erros. O resultado sai no Output e numa caixa para copiar. Roteiro: docs/TESTE-RAPIDO-STUDIO.md.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("MiningConfig"))
local AudioConfig = require(Shared:WaitForChild("AudioConfig"))
local Build = require(Shared:WaitForChild("Build"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local MusicScore = require(script.Parent:WaitForChild("MusicScore"))
local FrameMeter = require(script.Parent:WaitForChild("FrameMeter"))
local ProductInfo = require(script.Parent:WaitForChild("ProductInfo"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local server = ReplicatedStorage:WaitForChild("StudioCheck")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Theme.Color

local errors, errorCount = {}, 0
LogService.MessageOut:Connect(function(message, kind)
	if kind ~= Enum.MessageType.MessageError then return end
	errorCount += 1
	if #errors < 5 and not table.find(errors, message) then table.insert(errors, message) end
end)

-- ---------- Medidas ----------
local lines, passed, total
local function add(ok: boolean?, text: string)
	if ok ~= nil then
		total += 1
		if ok then passed += 1 end
	end
	table.insert(lines, (ok == nil and "      " or ok and "OK    " or "FALHA ") .. text)
end

-- Sem foco o Studio segura o jogo em 15 quadros por segundo (FrameMeter).
local focused, focusLost = true, 0
UserInputService.WindowFocused:Connect(function() focused = true end)
UserInputService.WindowFocusReleased:Connect(function()
	focused = false
	focusLost += 1
end)
local function frames(seconds: number)
	local times, since, lostBefore, away = {}, os.clock(), focusLost, not focused
	while os.clock() - since < seconds do table.insert(times, (RunService.RenderStepped:Wait())) end
	return FrameMeter.read(times, away or focusLost > lostBefore)
end

local function waitFor(seconds: number, test): boolean
	local limit = os.clock() + seconds
	while os.clock() < limit do
		if test() then return true end
		task.wait(0.1)
	end
	return test() and true or false
end

local function body()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart")
end

local function worldModel(id: string)
	if id == "TerraNova" then return workspace:FindFirstChild("TerraNova") end
	local planets = workspace:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(id)
end

local function living(): boolean
	local humanoid, root = body()
	return humanoid ~= nil and root ~= nil and humanoid.Health > 0
end

local function checkWorld(id: string, name: string)
	-- Quem caiu no mundo anterior ainda está renascendo: sem personagem, o servidor recusa a visita.
	waitFor(12, living)
	local placed = server:InvokeServer("Visit", id)
	if not placed then
		add(false, name .. ": ponto de chegada não encontrado")
		return
	end
	task.wait(1.6)
	local humanoid, root = body()
	local floor = humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
	local before = root and root.Position.Y or 0
	waitFor(4, function() return focused end) -- dá tempo de voltar para a janela
	local speed = frames(2.4)
	local lost = not living()
	local sunk = not lost and root and root.Parent and before - root.Position.Y > 6
	local model = worldModel(id)
	local deposits = model and model:FindFirstChild("OreDeposits")
	local ores = 0
	for _, piece in ipairs(deposits and deposits:GetDescendants() or {}) do
		if piece:GetAttribute("OreType") then ores += 1 end
	end
	local pit = model and model:FindFirstChild("Pit")
	local lever = pit and pit:FindFirstChild("OpenPit", true) ~= nil
	local ovnis = 0
	for _, ship in ipairs(Config.PetShips) do
		local ovni = model and model:FindFirstChild(ship.Id)
		if ovni and ovni:FindFirstChild("OpenPets", true) then ovnis += 1 end
	end
	local missing = {}
	if not floor then table.insert(missing, "personagem sem piso") end
	if lost then table.insert(missing, "personagem caiu do mapa ou morreu") end
	if sunk then table.insert(missing, "personagem afundando") end
	if ores == 0 then table.insert(missing, "sem minérios") end
	if not lever then table.insert(missing, "Buraco sem alavanca") end
	local machine = model and model:FindFirstChild("FusionMachine")
	if not machine or not machine:FindFirstChild("FusePets", true) then table.insert(missing, "sem Máquina de Fusão") end
	if ovnis < #Config.PetShips then table.insert(missing, ovnis .. " de " .. #Config.PetShips .. " OVNIs de pets") end
	if speed.Slow then table.insert(missing, "lento") end
	if speed.Note then table.insert(missing, speed.Note) end
	-- A observação sobre o Studio explica a medida, mas não reprova o mundo.
	add(#missing == 0 or #missing == 1 and speed.Note ~= nil and not speed.Slow, string.format("%s: %d quadros/s, pior quadro %d ms, %d minérios%s", name, math.round(speed.Fps), math.round(speed.Worst), ores,
		#missing > 0 and " (" .. table.concat(missing, ", ") .. ")" or ""))
end

local function shown(object: Instance): boolean
	local current: Instance? = object
	while current and current ~= playerGui do
		if current:IsA("GuiObject") and not current.Visible then return false end
		if current:IsA("ScreenGui") and not current.Enabled then return false end
		current = current.Parent
	end
	return true
end

local function openHolder(): GuiObject?
	for _, holder in ipairs(playerGui:GetDescendants()) do
		if holder.Name == "Holder" and holder:IsA("GuiObject") and shown(holder) then return holder end
	end
	return nil
end

local menusRight = {}
local function checkMenu(name: string)
	if name == "Loja" then
		playerGui:SetAttribute("GalaxyShopRequest", os.clock())
	else
		playerGui:SetAttribute("GalaxyMenuRequest", name .. "#" .. os.clock())
	end
	local opened = waitFor(2, function() return playerGui:GetAttribute("GalaxyMenuOpen") == true and openHolder() ~= nil end)
	task.wait(0.6)
	local holder = opened and openHolder()
	if not holder then
		add(false, "Menu " .. name .. ": não abriu")
		return
	end
	local screen = workspace.CurrentCamera.ViewportSize
	local at, size = holder.AbsolutePosition, holder.AbsoluteSize
	local inside = at.X >= -2 and at.X + size.X <= screen.X + 2 and at.Y + size.Y <= screen.Y + 2
	local cut, small, example = 0, 0, nil
	for _, object in ipairs(holder:GetDescendants()) do
		if (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" and not object.TextFits and shown(object) then
			cut += 1
			example = example or string.sub(object.Text, 1, 24)
		end
		if UserInputService.TouchEnabled and object:IsA("GuiButton") and shown(object) and math.min(object.AbsoluteSize.X, object.AbsoluteSize.Y) < 34 then small += 1 end
	end
	if inside and cut == 0 and small == 0 then
		total += 1
		passed += 1
		table.insert(menusRight, name)
	else
		add(inside and cut == 0, "Menu " .. name .. ": " .. (inside and "dentro da tela" or "SAI DA TELA")
		.. (cut > 0 and ", " .. cut .. " textos cortados (ex.: " .. example .. ")" or "") .. (small > 0 and ", " .. small .. " botões pequenos" or ""))
	end
	playerGui:SetAttribute("GalaxyMenuClose", os.clock())
	waitFor(2, function() return not playerGui:GetAttribute("GalaxyMenuOpen") end)
end

local function checkSounds()
	local ready, broken = 0, {}
	local function try(name: string, id: string)
		local sound = Instance.new("Sound")
		sound.SoundId = id
		local good = false
		ContentProvider:PreloadAsync({ sound }, function(_, status) good = status == Enum.AssetFetchStatus.Success end)
		sound:Destroy()
		if good then ready += 1 else table.insert(broken, name) end
	end
	for name, id in pairs(Sound.Samples) do try(name, id) end
	local own = 0
	for kind, list in pairs({ Music = AudioConfig.Music, Effects = AudioConfig.Effects }) do
		for name, entry in pairs(list) do
			if entry.Id > 0 then
				own += 1
				try(kind .. "." .. name, "rbxassetid://" .. entry.Id)
			end
		end
	end
	add(#broken == 0, "Sons: " .. ready .. " carregados" .. (#broken > 0 and ", falharam: " .. table.concat(broken, ", ") or "") .. ", " .. own .. " áudios seus")
end

-- Cada ID da Loja premium, do jeito que o Roblox responde. Não compra nada.
local function checkStore()
	local results = ProductInfo.check(Monetization, function(id, kind) return ProductInfo.get(id, Enum.InfoType[kind]) end)
	local right, prices, wrong = 0, {}, {}
	for _, result in ipairs(results) do
		if result.Problem then
			table.insert(wrong, "  " .. result.Item.Name .. " (" .. result.Item.Id .. "): " .. result.Problem)
		else
			right += 1
			table.insert(prices, result.Name .. " " .. result.Price)
		end
	end
	if #results == 0 then
		add(nil, "Loja premium: nenhum ID preenchido")
		return
	end
	add(#wrong == 0, "Loja premium: " .. right .. " de " .. #results .. " IDs certos")
	if #prices > 0 then add(nil, "  Preços em Robux: " .. table.concat(prices, ", ")) end
	for _, text in ipairs(wrong) do add(nil, text) end
end

-- Um golpe de verdade no minério mais perto, com a resposta do servidor.
local function checkMining()
	server:InvokeServer("Visit", "TerraNova")
	local _, root = body()
	local target
	for _, piece in ipairs(workspace.TerraNova.OreDeposits:GetDescendants()) do
		if piece:IsA("BasePart") and piece:GetAttribute("OreType") == "Iron" and (not target or root and (piece.Position - root.Position).Magnitude < (target.Position - root.Position).Magnitude) then target = piece end
	end
	local remote = ReplicatedStorage:FindFirstChild("MiningRequest")
	if not target or not root or not remote then
		add(false, "Mineração: ferro ou personagem ausente")
		return
	end
	root.Parent:PivotTo(CFrame.new(target.Position + Vector3.new(0, 3, 6)))
	task.wait(1)
	local answer
	local link = remote.OnClientEvent:Connect(function(result) answer = result end)
	remote:FireServer("HitOnly", target)
	waitFor(3, function() return answer ~= nil end)
	link:Disconnect()
	add(answer ~= nil and answer.Damage ~= nil, "Mineração: " .. (answer and tostring(answer.Message) or "o servidor não respondeu"))
end

local function checkPit()
	server:InvokeServer("Visit", "Pit")
	task.wait(1)
	local remote = ReplicatedStorage:FindFirstChild("PitRequest")
	if not remote then
		add(false, "Buraco: serviço ausente")
		return
	end
	remote:FireServer("Enter")
	local inside = waitFor(5, function() return player:GetAttribute("PitDepth") ~= nil end)
	task.wait(1.6)
	local depth = player:GetAttribute("PitDepth")
	local humanoid = body()
	local rocks, folder = 0, workspace:FindFirstChild("GalaxyPit")
	for _, model in ipairs(folder and folder:GetChildren() or {}) do if model.Name == "Pedra" then rocks += 1 end end
	local floor = humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
	add(inside and rocks > 0 and floor == true, "Buraco: " .. (inside and "andar " .. tostring(depth) .. ", " .. rocks .. " pedras" .. (floor and "" or ", personagem sem piso") or "não desceu (a Mina do Leste precisa estar aberta)"))
	remote:FireServer("Leave")
	add(waitFor(4, function() return player:GetAttribute("PitDepth") == nil end), "Buraco: volta para a superfície")
	task.wait(1)
	playerGui:SetAttribute("GalaxyMenuClose", os.clock())
end

-- ---------- Painel ----------
local gui = Instance.new("ScreenGui")
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Name = "GalaxyStudioCheck"
gui.ResetOnSpawn = false
gui.DisplayOrder = 95
gui.IgnoreGuiInset = true
gui.Parent = playerGui
local toggle = Theme.action(gui, "TESTE", C.SteelGray, { TextSize = 13, Name = "OpenCheck", Size = UDim2.fromOffset(64, 26) })
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.Position = UDim2.new(1, -70, 0, 5)

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -10, 0, 40)
panel.Size = UDim2.new(0.94, 0, 0.8, 0)
panel.BackgroundColor3 = C.Ink
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
Theme.round(panel, 8)
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(560, 470)
limit.Parent = panel

local paper = Instance.new("ScrollingFrame")
paper.Name = "Paper"
paper.Position = UDim2.fromOffset(10, 140)
paper.Size = UDim2.new(1, -20, 1, -150)
paper.BackgroundColor3 = C.Shadow
paper.BorderSizePixel = 0
paper.ScrollBarThickness = 8
paper.CanvasSize = UDim2.new()
paper.AutomaticCanvasSize = Enum.AutomaticSize.Y
paper.Parent = panel
local box = Instance.new("TextBox")
box.Name = "Report"
box.Position = UDim2.fromOffset(6, 4)
box.Size = UDim2.new(1, -20, 0, 0)
box.AutomaticSize = Enum.AutomaticSize.Y
box.BackgroundTransparency = 1
box.TextColor3 = C.White
box.Font = Theme.Font.Mono
box.TextSize = 13
box.TextWrapped = true
box.MultiLine = true
box.ClearTextOnFocus = false
box.TextEditable = false
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.Text = "Toque em Passeio automático e solte o controle por uns 2 minutos,\nsem trocar de janela: em segundo plano o Studio fica a 15 quadros por segundo.\nNo fim, clique aqui, Ctrl+A, Ctrl+C e cole na conversa.\n\nIsto só existe no Studio. O perfil emprestado não mexe no seu progresso."
box.Parent = paper

local busy = false
local function button(index: number, label: string, color: Color3, name: string, action)
	local made = Theme.action(panel, label, color, { TextSize = 15, Name = name })
	made.Position = UDim2.new((index - 1) % 2 * 0.5, 10 - (index - 1) % 2 * 5, 0, 10 + (index - 1) // 2 * 42)
	made.Size = UDim2.new(0.5, -15, 0, 36)
	made.Activated:Connect(function()
		if busy then return end
		busy = true
		action()
		busy = false
	end)
	return made
end

local worlds = Config.Planets

local function tour()
	lines, passed, total = {}, 0, 0
	table.clear(menusRight)
	playerGui:SetAttribute("GalaxyMusicPreview", nil)
	panel.Visible = false
	local state = ClientState.Get()
	if not state or playerGui:GetAttribute("GalaxyCutscene") then
		box.Text = "Espere a abertura terminar e tente de novo."
		panel.Visible = true
		return
	end
	local screen = workspace.CurrentCamera.ViewportSize
	local status = server:InvokeServer("Status")
	add(nil, string.format("Galaxy Mining Simulator %s · tela %d×%d%s · salvamento %s%s", Build.Version, screen.X, screen.Y,
		UserInputService.TouchEnabled and " com toque" or "", status.Save and "ligado" or "só na memória", status.Borrowed and " · perfil emprestado" or ""))
	checkSounds()
	checkStore()
	checkMining()
	for _, world in ipairs(worlds) do checkWorld(world.Id, world.Name) end
	for _, name in ipairs({ "Loja", "Mochila", "Missões", "Prêmio", "Áreas", "Top 50", "Renascer", "Premium", "Configurações" }) do checkMenu(name) end
	if #menusRight > 0 then add(nil, "Menus certos: " .. table.concat(menusRight, ", ")) end
	if state.Zones and state.Zones.East or status.Borrowed then
		checkPit()
	else
		add(nil, "Buraco: não testado, a Mina do Leste ainda está fechada (use Ir para o fim do jogo)")
	end
	server:InvokeServer("Visit", "TerraNova")
	status = server:InvokeServer("Status")
	add(errorCount + status.Errors == 0, "Erros no Output: " .. errorCount .. " no cliente, " .. status.Errors .. " no servidor")
	for _, list in ipairs({ errors, status.List }) do
		for _, message in ipairs(list) do add(nil, "  " .. string.sub(string.gsub(message, "\n", " "), 1, 160)) end
	end
	table.insert(lines, 1, "[Conferência] " .. passed .. " de " .. total .. " itens certos")
	local report = table.concat(lines, "\n")
	print(report)
	box.Text = report
	panel.Visible = true
end

button(1, "Passeio automático", C.Orange, "Tour", tour)
button(2, "Ir para o fim do jogo", C.SteelGray, "Late", function() server:InvokeServer("Late") end)
local stop = 1
button(3, "Próximo mundo", C.SteelGray, "NextWorld", function()
	stop = stop % #worlds + 1
	server:InvokeServer("Visit", worlds[stop].Id)
end)
button(4, "Voltar ao meu progresso", C.SteelGray, "Back", function() server:InvokeServer("Back") end)
button(5, "Ir para o Buraco", C.SteelGray, "GoPit", function() server:InvokeServer("Visit", "Pit") end)
-- Toca as faixas uma a uma, para ouvir a trilha sem viajar.
local names = {}
for name in pairs(MusicScore.Tracks) do table.insert(names, name) end
table.sort(names)
local heard = 0
local listen
listen = button(6, "Ouvir as músicas", C.SteelGray, "Listen", function()
	heard = heard % (#names + 1) + 1
	playerGui:SetAttribute("GalaxyMusicPreview", names[heard])
	Theme.setText(listen, names[heard] and "Tocando: " .. names[heard] or "Ouvir as músicas")
end)

toggle.Activated:Connect(function() panel.Visible = not panel.Visible end)
