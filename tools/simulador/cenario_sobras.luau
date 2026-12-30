-- Lugar salvo no Studio e sincronizado por versões antigas: a nave velha (Folder, sem casco)
-- vem antes da nova no Hangar, e o modelo "Baseplate" deixou céu e atmosfera no Lighting.
-- Foi assim que a cena de entrada travou no Studio em 30/12/2026.
local Lighting = game:GetService("Lighting")
local hangar = workspace.TerraNova.Hangar
local current = hangar.OrionScout
local old = Instance.new("Folder")
old.Name = "OrionScout"
local wing = Instance.new("Part")
wing.Name = "Asa"
wing.Parent = old
current.Parent = nil
old.Parent = hangar
current.Parent = hangar
assert(hangar:FindFirstChild("OrionScout") == old, "a sobra tem de vir primeiro")
for _, class in ipairs({ "Sky", "Atmosphere", "BloomEffect", "SunRaysEffect" }) do
	Instance.new(class).Parent = Lighting
end

Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(4)
local stage = workspace:FindFirstChild("GalaxyCutsceneStage")
local hull = false
for _, part in ipairs(stage and stage:GetChildren() or {}) do hull = hull or part.Name:match("^Casco") ~= nil end
assert(hull, "a cena deveria voar com a nave nova")
for _, class in ipairs({ "Sky", "Atmosphere", "BloomEffect", "SunRaysEffect" }) do
	local count = 0
	for _, object in ipairs(Lighting:GetChildren()) do
		if object.ClassName == class then
			count += 1
			assert(object.Name:match("^TerraNova"), class .. " do modelo Baseplate continuou valendo")
		end
	end
	assert(count == 1, class .. " deveria ser um só")
end
local start = Sim.now
while gui:GetAttribute("GalaxyCutscene") and Sim.now - start < 40 do Sim.step() end
assert(Sim.now - start < 28, "a cena passou do tempo")
assert(workspace.CurrentCamera.CameraType == Enum.CameraType.Custom, "câmera não voltou ao normal")
assert(not player.Character.HumanoidRootPart.Anchored, "personagem continuou preso")
assert(gui.GalaxyHUD.Enabled, "interface não voltou")
