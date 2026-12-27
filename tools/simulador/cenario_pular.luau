-- "Pular" no meio da cena, com movimento reduzido ligado: tudo volta na hora e a
-- mineração, os menus e o personagem ficam livres.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
while not gui:GetAttribute("GalaxyLoaded") do
	gui:SetAttribute("GalaxyReduceMotion", true) -- como a preferência salva, que chega durante o carregamento
	Sim.step()
end
Sim.run(7)
local before = workspace.CurrentCamera.CFrame
Sim.run(1)
assert((workspace.CurrentCamera.CFrame.Position - before.Position).Magnitude < 0.01, "movimento reduzido: a câmera deveria ficar parada")
Sim.shot("r1")
-- Abrir menu durante a cena não pode funcionar.
gui:SetAttribute("GalaxyMenuRequest", "Mochila")
Sim.run(0.5)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
Sim.run(0.2)
assert(not gui:GetAttribute("GalaxyCutscene") and not gui:GetAttribute("GalaxyMenuOpen"), "a cena não encerrou")
assert(workspace.CurrentCamera.CameraType == Enum.CameraType.Custom, "câmera não voltou ao normal")
assert(not player.Character.HumanoidRootPart.Anchored, "personagem continuou preso")
assert(gui.GalaxyHUD.Enabled, "interface não voltou")
Sim.run(2)
assert(not workspace:FindFirstChild("GalaxyCutsceneStage") and not gui:FindFirstChild("GalaxyCutscene"), "restos da cena")
