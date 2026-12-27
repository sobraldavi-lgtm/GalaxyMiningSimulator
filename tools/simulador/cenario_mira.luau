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
