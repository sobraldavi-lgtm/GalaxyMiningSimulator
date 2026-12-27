-- Entrada de um jogador novo: carregamento, cutscene completa e chegada ao jogo.
-- Falha se a cena não devolver câmera, personagem e interface.
Sim.start()
local gui = LocalPlayer.PlayerGui
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
local start = Sim.now
local function at(seconds, name)
	while Sim.now - start < seconds do Sim.step() end
	Sim.shot(name)
end
at(1.2, "c01") at(4.6, "c02") at(5.55, "c03") at(6.8, "c04") at(8.4, "c05") at(10, "c06") at(11.8, "c07") at(14.6, "c08")
at(17, "c09") at(18.6, "c10") at(20.2, "c11") at(21.6, "c12") at(23.2, "c13") at(25.4, "c14")
assert(gui:GetAttribute("GalaxyCutscene") == true, "a cena acabou cedo demais")
local player = LocalPlayer
assert(player.Character.HumanoidRootPart.Anchored, "personagem deveria estar parado na cena")
while gui:GetAttribute("GalaxyCutscene") and Sim.now - start < 40 do Sim.step() end
print(string.format("cena terminou em %.1f s", Sim.now - start))
assert(Sim.now - start < 28, "a cena passou do tempo")
assert(workspace.CurrentCamera.CameraType == Enum.CameraType.Custom, "câmera não voltou ao normal")
assert(not player.Character.HumanoidRootPart.Anchored, "personagem continuou preso")
assert(gui.GalaxyHUD.Enabled and gui:GetAttribute("GalaxyMenuOpen") == false, "interface não voltou")
assert(game:GetService("ProximityPromptService").Enabled, "prompts não voltaram")
Sim.run(1.6)
Sim.followCamera()
Sim.shot("c15")
Sim.run(8)
assert(not workspace:FindFirstChild("GalaxyCutsceneStage"), "nave da cena não foi removida")
assert(not gui:FindFirstChild("GalaxyCutscene"), "tela da cena não foi removida")
