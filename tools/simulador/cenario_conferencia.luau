-- Painel "TESTE" do Studio com os scripts reais: perfil emprestado, passeio automático pelos
-- mundos, menus, mineração e Buraco, relatório, e a volta ao progresso de antes.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local SSS = game:GetService("ServerScriptService")
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(SSS:FindFirstChild("InventoryService", true))
Inventory.GetInventory(player).dailyLastDay = 1e6
Inventory.GetInventory(player).credits = 1234
Inventory.Publish(player)
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
local check = gui.GalaxyStudioCheck
Sim.fire(check.OpenCheck.Activated)
Sim.run(0.5)
Sim.shot("painel")
Sim.fire(check.Panel.Late.Activated)
Sim.run(1)
local late = Inventory.GetInventory(player)
assert(late.pitBest == 250 and late:PitLevel() >= 260 and Inventory.IsTesting(player), "perfil de fim de jogo: força até o andar " .. late:PitLevel())
print("força até", late:PitLevel(), "renascimentos", late.rebirths)
Sim.fire(check.Panel.Listen.Activated)
Sim.run(1)
assert(gui:GetAttribute("GalaxyMusicPreview"), "toca uma faixa a pedido")
gui:SetAttribute("GalaxyMusicPreview", nil)
Sim.fire(check.Panel.Tour.Activated)
-- No meio do passeio a janela perde o foco: o Studio cai para 15 quadros por segundo.
local limit, leave = Sim.now + 300, Sim.now + 32
while not check.Panel.Visible or not string.find(check.Panel.Paper.Report.Text, "Conferência]", 1, true) do
	Sim.run(1)
	assert(Sim.now < limit, "o passeio não termina")
	if Sim.now > leave and Sim.dt < 1 / 20 then
		Sim.dt = 1 / 15
		Sim.fire(game:GetService("UserInputService").WindowFocusReleased)
	end
end
Sim.dt = 1 / 30
Sim.fire(game:GetService("UserInputService").WindowFocused)
local report = check.Panel.Paper.Report.Text
print(report)
Sim.shot("relatorio")
assert(string.find(report, "30 quadros/s", 1, true) and string.find(report, "segundo plano", 1, true), "o relatório separa o jogo do Studio em segundo plano")
assert(string.find(report, "Loja premium: 7 de 7 IDs certos", 1, true), "os IDs da loja não foram conferidos")
assert(string.find(report, "Buraco: volta", 1, true) and not string.find(report, "FALHA", 1, true), "algum item falhou")
Sim.fire(check.Panel.Back.Activated)
Sim.run(1)
local mine = Inventory.GetInventory(player)
assert(mine.credits == 1234 and mine.pitBest == 0 and mine.rebirths == 0 and not Inventory.IsTesting(player), "o progresso de antes voltou")
print("Conferência do Studio: OK")
