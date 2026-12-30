-- A cena de entrada quebra no meio da montagem (uma peça da nave não pode ser clonada).
-- O erro tem de aparecer no Output, e o jogador tem de entrar no jogo mesmo assim, na hora.
for _, part in ipairs(workspace.TerraNova.Hangar.OrionScout:GetDescendants()) do
	if part:IsA("BasePart") then part.Archivable = false end
end
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1.5)
assert(#Sim.errors == 1 and Sim.errors[1]:find("Cutscene"), "o erro da cena deveria aparecer uma vez no Output")
table.clear(Sim.errors) -- era o esperado; qualquer outro ainda reprova
assert(not gui:GetAttribute("GalaxyCutscene") and not gui:GetAttribute("GalaxyMenuOpen"), "o jogador ficou preso na cena")
assert(not gui:FindFirstChild("GalaxyCutscene"), "a cortina continuou fechada")
assert(not workspace:FindFirstChild("GalaxyCutsceneStage"), "restos da cena")
assert(workspace.CurrentCamera.CameraType == Enum.CameraType.Custom, "câmera não voltou ao normal")
assert(not player.Character.HumanoidRootPart.Anchored, "personagem continuou preso")
assert(gui.GalaxyHUD.Enabled, "interface não voltou")
assert(game:GetService("ProximityPromptService").Enabled, "prompts não voltaram")
Sim.run(3)
