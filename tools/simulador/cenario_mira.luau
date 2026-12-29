-- O clique minera o depósito que está sob o mouse (coordenadas reais do Roblox:
-- GetMouseLocation conta a tela inteira, o toque desconta a barra superior).
Sim.start()
local gui = LocalPlayer.PlayerGui
local UIS = game:GetService("UserInputService")
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
Sim.run(1)
local got
game:GetService("ReplicatedStorage").MiningRequest.OnServerEvent:Connect(function(_, action, piece) got = { action, piece } end)
local root = LocalPlayer.Character.HumanoidRootPart
local tried, right = 0, 0
for _, kind in ipairs({ "Iron", "Copper", "Crystal" }) do
	for index = 0, 2 do
		local folder = workspace.TerraNova.OreDeposits[kind]
		local base = folder:FindFirstChild("Base" .. index)
		if base then
			for _, view in ipairs({ { 13, 7 }, { 13, 3 }, { 22, 12 } }) do
				-- Fica do lado da praça, de frente para o depósito.
				local spot = Vector3.new(base.Position.X, 3.5, base.Position.Z + 10)
				root.CFrame = CFrame.lookAt(spot, Vector3.new(base.Position.X, 3.5, base.Position.Z))
				Sim.followCamera(view[1], view[2])
				Sim.run(0.3)
				Sim.followCamera(view[1], view[2])
				-- Outro depósito na frente do alvo: acertar o da frente é o certo.
				local eye, aim = workspace.CurrentCamera.CFrame.Position, folder["Sample" .. index].Position
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { LocalPlayer.Character }
				local first = workspace:Raycast(eye, (aim - eye) * 1.2, params)
				local clear = first and first.Instance:GetAttribute("Mineable") and first.Instance.Name:match("%d") == tostring(index)
				local screen = workspace.CurrentCamera:WorldToViewportPoint(aim)
				for _, touch in ipairs(clear and { false, true } or {}) do
					got = nil
					if touch then
						Sim.fire(UIS.TouchTap, { Vector2.new(screen.X, screen.Y - 58) }, false)
					else
						Sim.mouse = Vector2.new(screen.X, screen.Y)
						Sim.fire(UIS.InputBegan, { UserInputType = Enum.UserInputType.MouseButton1 }, false)
					end
					Sim.fire(UIS.InputEnded, { UserInputType = Enum.UserInputType.MouseButton1 }, false)
					Sim.run(0.3)
					tried += 1
					if got and got[1] == "Hit" and got[2]:IsDescendantOf(folder) and got[2].Name:match("%d") == tostring(index) then right += 1 end
				end
			end
		end
	end
end
print(string.format("mira: %d de %d cliques e toques no depósito certo", right, tried))
assert(tried >= 18 and right == tried, "clique fora do alvo")

-- Segurar: o golpe se repete sem novos cliques, no máximo de um a cada 0,2 s.
local requests, accepted = 0, 0
local MINING = game:GetService("ReplicatedStorage").MiningRequest
MINING.OnServerEvent:Connect(function() requests += 1 end)
MINING.OnClientEvent:Connect(function(result) if result.Damage then accepted += 1 end end)
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
Inventory.GetInventory(LocalPlayer).capacity = 1e6 -- a mochila cheia não atrapalha a conta
local function count(seconds)
	requests, accepted = 0, 0
	Sim.run(seconds)
	return requests, accepted
end
local function stopped()
	Sim.run(0.1) -- o último pedido ainda pode estar a caminho
	return count(1) == 0
end
local CLICK = { UserInputType = Enum.UserInputType.MouseButton1 }
local base, sample = workspace.TerraNova.OreDeposits.Iron.Base0, workspace.TerraNova.OreDeposits.Iron.Sample0
local spot = Vector3.new(base.Position.X, 3.5, base.Position.Z + 10)
root.CFrame = CFrame.lookAt(spot, Vector3.new(base.Position.X, 3.5, base.Position.Z))
Sim.followCamera(13, 7)
Sim.run(0.5)
local screen = workspace.CurrentCamera:WorldToViewportPoint(sample.Position)
Sim.mouse = Vector2.new(screen.X, screen.Y)
Sim.fire(UIS.InputBegan, CLICK, false)
local sent, hits = count(4)
print(string.format("segurar o mouse 4 s: %d pedidos, %d golpes aceitos", sent, hits))
assert(hits >= 19 and hits <= 21, "segurar deveria render cerca de 5 golpes por segundo: " .. sent .. "/" .. hits)
Sim.fire(UIS.InputEnded, CLICK, false)
assert(stopped(), "soltar deveria parar")
-- Abrir um menu também para, mesmo sem soltar.
Sim.fire(UIS.InputBegan, CLICK, false)
Sim.run(0.5)
gui:SetAttribute("GalaxyMenuOpen", true)
Sim.run(0.1)
gui:SetAttribute("GalaxyMenuOpen", false)
assert(stopped(), "abrir o menu deveria parar")
-- No vazio só o clique conta: segurar não vira treino automático.
Sim.mouse = Vector2.new(screen.X, 40)
Sim.fire(UIS.InputBegan, CLICK, false)
assert(count(2) <= 1, "segurar no vazio não deveria treinar sozinho")
Sim.fire(UIS.InputEnded, CLICK, false)
-- Dedo parado no minério e botão "Minerar".
Sim.inputType = Enum.UserInputType.Touch
Sim.run(0.3)
Sim.fire(UIS.TouchLongPress, { Vector2.new(screen.X, screen.Y - 58) }, Enum.UserInputState.Begin, false)
local _, touchHits = count(2)
Sim.fire(UIS.TouchLongPress, { Vector2.new(screen.X, screen.Y - 58) }, Enum.UserInputState.End, false)
assert(touchHits >= 9 and stopped(), "segurar o dedo: " .. touchHits)
local TOUCH = { UserInputType = Enum.UserInputType.Touch }
Sim.fire(gui.MiningHUD.MineButton.InputBegan, TOUCH)
local _, buttonHits = count(2)
Sim.fire(gui.MiningHUD.MineButton.InputEnded, TOUCH)
assert(buttonHits >= 9 and stopped(), "segurar o botão Minerar: " .. buttonHits)
-- Um cliente que manda pedidos sem parar continua preso ao ritmo do jogo.
requests, accepted = 0, 0
for _ = 1, 60 do
	Sim.fireServer(MINING, LocalPlayer, "Hit", base)
	Sim.step()
end
print(string.format("cliente apressado: %d pedidos, %d aceitos", requests, accepted))
assert(accepted <= requests * 0.6 or requests < 10, "o servidor aceitou golpes rápidos demais")
print("segurar: mouse, dedo e botão no ritmo; soltar e menu param")
