-- Teste de jogabilidade do cliente: servidor e cliente reais no mesmo DataModel
-- simulado (como o "Play" do Studio). Executa todos os LocalScripts, liga os
-- RemoteEvents nos dois sentidos, minera clicando no depósito pela câmera,
-- vende, aperta todas as teclas de atalho e clica em todos os botões da
-- interface (duas passadas, para alcançar os menus que abrem outros).
-- Falha se qualquer script, sinal ou tarefa gerar erro.
local Game = require("./game")
local H = Game.H
Game.quiet = true
Game.create("client")
local state = H.state

local failures = {}
local function check(condition, message)
	if condition then
		print("ok   " .. message)
	else
		print("FALHA " .. message)
		table.insert(failures, message)
	end
end

-- Servidor primeiro, como no Studio.
Game.runScripts("Script", { Game.game:GetService("ServerScriptService") })
H.advance(1)

local player, character = Game.addPlayer(2002)
state[H.Players].props.LocalPlayer = player
H.onFireClient = function(remote, target, ...)
	if target == player then remote.OnClientEvent:Fire(...) end
end
H.onFireServer = function(remote, ...)
	remote.OnServerEvent:Fire(player, ...)
end

-- Câmera: o raio da tela aponta para H.aim (posição escolhida pelo teste).
local camera = H.Instance.new("Camera")
camera.Name = "Camera"
camera.CFrame = H.CFrame.new(0, 20, 20)
local aim = H.Vector3.zero
local cs = state[camera]
cs.extra.ViewportPointToRay = function(self)
	local origin = self.CFrame.Position
	return { Origin = origin, Direction = (aim - origin).Unit }
end
cs.extra.ScreenPointToRay = cs.extra.ViewportPointToRay
cs.extra.WorldToViewportPoint = function() return H.Vector3.new(640, 360, 10), true end
cs.extra.WorldToScreenPoint = cs.extra.WorldToViewportPoint
camera.Parent = Game.workspace
state[Game.workspace].props.CurrentCamera = camera

local playerGui = player.PlayerGui
state[playerGui].extra.GetGuiObjectsAtPosition = function() return {} end

local started = Game.runScripts("LocalScript", {
	Game.game:GetService("ReplicatedFirst"),
	Game.game:GetService("StarterPlayer"),
})
print("Scripts do cliente iniciados: " .. #started)
-- O Prêmio Diário abre 6 s depois da entrada (após a vinheta).
H.advance(9)
check(#H.errors == 0, "Cliente carregou sem erros")
local guis = 0
for _, child in ipairs(playerGui:GetChildren()) do
	if child:IsA("ScreenGui") then guis += 1 end
end
check(guis >= 3, "Interfaces criadas no PlayerGui (" .. guis .. ")")

local UserInputService = Game.game:GetService("UserInputService")
local function input(fields)
	local object = {
		UserInputType = fields.UserInputType or H.Enum.UserInputType.Keyboard,
		KeyCode = fields.KeyCode or H.Enum.KeyCode.Unknown,
		UserInputState = H.Enum.UserInputState.Begin,
		Position = H.Vector3.new(640, 360, 0),
		Delta = H.Vector3.zero,
	}
	return object
end
local function press(fields)
	UserInputService.InputBegan:Fire(input(fields), false)
	H.advance(0.05)
	UserInputService.InputEnded:Fire(input(fields), false)
end

-- O Prêmio Diário abre sozinho na primeira entrada: fechar pelo botão ✕,
-- como um jogador, e confirmar que a interface libera a mineração.
local function closeWindows()
	for _, object in ipairs(playerGui:GetDescendants()) do
		if object:IsA("GuiButton") and object.Name == "Close" then
			object.Activated:Fire(input({ UserInputType = H.Enum.UserInputType.MouseButton1 }), 1)
		end
	end
	H.advance(1)
end
closeWindows()
check(not playerGui:GetAttribute("GalaxyMenuOpen"), "Janela inicial fecha pelo botão ✕")

-- ---------- Minerar clicando ----------
local world = Game.workspace.TerraNova
local base = world.OreDeposits.Iron.Base0
Game.moveTo(character, base.Position + H.Vector3.new(0, 5, 3))
camera.CFrame = H.CFrame.new(base.Position + H.Vector3.new(0, 9, 9))
aim = base.Position
state[UserInputService].extra.GetLastInputType = function() return H.Enum.UserInputType.MouseMovement end
for _ = 1, 30 do
	press({ UserInputType = H.Enum.UserInputType.MouseButton1 })
	H.advance(0.25)
end
local function lastSnapshot()
	local list = H.sent[player] or {}
	for index = #list, 1, -1 do
		if list[index].remote == "InventoryState" then return list[index].args[1] end
	end
	return nil
end
local snapshot = lastSnapshot()
local items = 0
for _, count in pairs(snapshot and snapshot.Items or {}) do items += count end
if items == 0 then
	-- Diagnóstico: o que o raio da câmera atinge e se algum menu bloqueia a mineração.
	local params = H.RaycastParams.new()
	params.FilterType = H.Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = Game.workspace:Raycast(camera.CFrame.Position, (aim - camera.CFrame.Position).Unit * 300, params)
	print("Raio da câmera atinge: " .. (hit and H.fullName(hit.Instance) or "nada"))
	print("GalaxyMenuOpen = " .. tostring(playerGui:GetAttribute("GalaxyMenuOpen")))
	local list = H.sent[player] or {}
	for index = math.max(1, #list - 3), #list do
		print("Última mensagem: " .. tostring(list[index] and list[index].args[1].Message))
	end
end
check(items > 0, "Clique na tela minera o depósito (" .. items .. " minérios)")

-- ---------- Vender pelo prompt ----------
local counter = world.SaleStation.Counter
Game.moveTo(character, counter.Position + H.Vector3.new(0, 0, 4))
local prompt = counter:FindFirstChild("SellMinerals")
local PromptService = Game.game:GetService("ProximityPromptService")
if prompt then
	PromptService.PromptShown:Fire(prompt, H.Enum.ProximityPromptInputType.Keyboard)
	prompt.Triggered:Fire(player)
	PromptService.PromptTriggered:Fire(prompt, player)
	H.advance(1)
	PromptService.PromptHidden:Fire(prompt)
end
snapshot = lastSnapshot()
check(snapshot and snapshot.Credits > 0, "Venda pelo prompt (" .. tostring(snapshot and snapshot.Credits) .. " Créditos)")

-- Prompts de menu (loja, pets, hangar) abrem as janelas no cliente.
local function triggerPrompt(object, near)
	if not object then return end
	Game.moveTo(character, near.Position + H.Vector3.new(0, 0, 4))
	PromptService.PromptShown:Fire(object, H.Enum.ProximityPromptInputType.Keyboard)
	object.Triggered:Fire(player)
	PromptService.PromptTriggered:Fire(object, player)
	H.advance(1)
end
triggerPrompt(world.Shop.PurchaseDesk:FindFirstChild("OpenShop"), world.Shop.PurchaseDesk)
triggerPrompt(world.PetShop.Terminal:FindFirstChild("OpenPets"), world.PetShop.Terminal)
local hangar = world:FindFirstChild("Hangar") and world.Hangar:FindFirstChild("Terminal")
if hangar then triggerPrompt(hangar:FindFirstChild("OpenHangar"), hangar) end
closeWindows()

-- ---------- Atalhos de teclado ----------
for _, key in ipairs({ "L", "B", "M", "G", "R", "P", "Escape", "Tab", "H", "Q", "E", "One", "Two", "Three" }) do
	press({ KeyCode = H.Enum.KeyCode[key] })
	H.advance(0.4)
	press({ KeyCode = H.Enum.KeyCode.Escape })
	H.advance(0.3)
end
check(#H.errors == 0, "Atalhos de teclado sem erros")

-- ---------- Clicar em todos os botões ----------
local clicked = setmetatable({}, { __mode = "k" })
local total = 0
local function clickAll()
	local count = 0
	for _, object in ipairs(playerGui:GetDescendants()) do
		if object:IsA("GuiButton") and not clicked[object] and object.Parent then
			clicked[object] = true
			count += 1
			local s = state[object]
			if s.signals.MouseEnter then object.MouseEnter:Fire(0, 0) end
			if s.signals.Activated then object.Activated:Fire(input({ UserInputType = H.Enum.UserInputType.MouseButton1 }), 1) end
			if s.signals.MouseButton1Click then object.MouseButton1Click:Fire() end
			if s.signals.MouseLeave then object.MouseLeave:Fire(0, 0) end
			H.advance(0.15)
		end
	end
	return count
end
-- Perto da loja e do OVNI, para que as compras e ovos sejam aceitos pelo servidor.
Game.moveTo(character, world.Shop.Floor.Position + H.Vector3.new(0, 3, 0))
for pass = 1, 3 do
	local count = clickAll()
	total += count
	print(string.format("Passada %d: %d botões clicados", pass, count))
	closeWindows()
end
Game.moveTo(character, world.PetShop.Terminal.Position + H.Vector3.new(0, 0, 5))
triggerPrompt(world.PetShop.Terminal:FindFirstChild("OpenPets"), world.PetShop.Terminal)
total += clickAll()
check(total >= 20, "Botões da interface clicados (" .. total .. ")")

-- Configurações de desempenho e movimento reduzido, alternadas.
for _, name in ipairs({ "GalaxyLowGraphics", "GalaxyReduceMotion", "GalaxyHideDust" }) do
	playerGui:SetAttribute(name, true)
	H.advance(1)
	playerGui:SetAttribute(name, false)
	H.advance(0.5)
end

-- Renascer do personagem (morte/respawn) não quebra os visuais.
player.CharacterRemoving:Fire(character)
H.advance(0.5)
local newCharacter = H.Instance.new("Model")
newCharacter.Name = player.Name
for _, partName in ipairs({ "HumanoidRootPart", "Head", "UpperTorso" }) do
	local part = H.Instance.new("Part")
	part.Name = partName
	part.Position = H.Vector3.new(0, 5, 0)
	part.Parent = newCharacter
end
H.Instance.new("Humanoid", newCharacter)
character:Destroy()
state[player].props.Character = newCharacter
newCharacter.Parent = Game.workspace
player.CharacterAdded:Fire(newCharacter)
H.advance(8)

-- Um minuto de jogo parado: animações e laços de Heartbeat.
H.advance(60)

check((H.infiniteYields or 0) == 0, "Nenhum WaitForChild infinito")
print(string.format("\nErros de execução: %d | Falhas de verificação: %d | Avisos: %d",
	#H.errors, #failures, #H.warnings))
for index, message in ipairs(H.errors) do
	if index > 25 then
		print("... e mais " .. (#H.errors - 25) .. " erros")
		break
	end
	print("ERRO: " .. message)
end
if #H.errors > 0 or #failures > 0 then
	error("Teste de jogabilidade do cliente falhou")
end
print("Teste de jogabilidade do cliente: OK")
