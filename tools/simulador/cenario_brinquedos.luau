-- Brinquedos dos mundos divertidos: fliperama jogável, pista de dança, gravidade
-- de sonho, bexigas e velas. Confere que funcionam, que se desfazem na saída do
-- planeta e que nenhum deles mexe em Créditos, XP ou carga.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local UIS = game:GetService("UserInputService")
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") or gui:GetAttribute("GalaxyTutorialOpen") do Sim.step() end
Sim.run(1)
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.credits, inventory.xp = 5e15, 1e8
local Config = require(game:GetService("ReplicatedStorage").Shared.MiningConfig)
for _, guardian in ipairs(Config.Guardians) do inventory.relics[guardian.Id] = 1 end
inventory.pitBest = 300 -- as licenças também pedem o andar do Buraco
for _, zone in ipairs(Config.Zones) do
	if zone.Price > 0 then assert(inventory:UnlockZone(zone.Id)) end
end
Inventory.Publish(player, "", "info")
local before = { inventory.credits, inventory.xp, inventory.weight }
local function go(planetId, at)
	player:SetAttribute("CurrentPlanet", planetId)
	player.Character:PivotTo(CFrame.new(at or workspace.Planets[planetId].ArrivalPad.Position + Vector3.new(0, 4, 0)))
	Sim.run(1)
end
local function stand(position) player.Character:PivotTo(CFrame.new(position)) end
local V = Vector3.new
local camera = workspace.CurrentCamera
local function photo(name, from, to)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(from, to)
	Sim.shot(name)
end

-- ---------- Pixelônia ----------
go("Pixelonia")
local art = workspace.Planets.Pixelonia.Art
local screen = art.ArcadeMachine.Screen
stand(screen.Position + screen.CFrame.LookVector * 14 - V(0, 6, 0))
Sim.run(0.3)
local arcade = gui:FindFirstChild("GalaxyArcade")
assert(arcade and arcade.Adornee == screen, "a tela do fliperama não ligou")
local game_ = arcade.Game
assert(game_.Title.Text == "PULA, MIAUPIXEL!", "sem tela de abertura")
Sim.fire(UIS.JumpRequest)
Sim.run(0.1)
assert(game_.Title.Text == "", "o pulo do boneco não começou o jogo")
-- Piloto automático: pula quando o Chefinho mais próximo chega perto.
local lived, top = 0, 0
for _ = 1, 30 * 40 do
	Sim.step()
	if game_.Title.Text ~= "" then break end
	lived += 1 / 30
	top = math.max(top, tonumber(game_.Score.Text))
	local near = math.huge
	for index = 1, 3 do
		local x = game_["Foe" .. index].Position.X.Offset
		if x > 90 then near = math.min(near, x) end
	end
	if near < 235 then Sim.fire(game_.Touch.Activated) end
end
print(string.format("fliperama: piloto automático durou %.0f s e fez %d pontos", lived, top))
assert(lived > 25, "o jogo ficou impossível de sobreviver")
photo("arcade", screen.Position + screen.CFrame.LookVector * 11 + V(0, 1, 0), screen.Position)
for _ = 1, 30 * 30 do Sim.step() if game_.Title.Text ~= "" then break end end -- sem pular, perde
assert(game_.Title.Text == "NOVO RECORDE!" or game_.Title.Text == "FIM DE JOGO", "nunca acaba: " .. game_.Title.Text)
assert(game_.Best.Text:match("%d+") + 0 >= top, "recorde não guardou")
Sim.run(1)
Sim.fire(game_.Touch.Activated)
Sim.run(0.1)
assert(game_.Title.Text == "", "não dá para jogar de novo")

local lit = 0
local first = art.DanceFloor.Tile00
local color = first.Color
for row = 0, 4 do
	for step = 0, 4 do -- em ziguezague, como quem anda
		local column = row % 2 == 0 and step or 4 - step
		local tile = art.DanceFloor["Tile" .. row .. column]
		stand(tile.Position + V(0, 3, 0))
		Sim.run(0.15)
		if tile.Material == Enum.Material.Neon then lit += 1 end
		if lit == 14 then photo("pista", tile.Position + V(0, 20, 26), tile.Position) end
	end
end
assert(lit == 25, "azulejos acesos: " .. lit)
assert(gui.GalaxyToyNote.Text.Text == "PISTA PERFEITA!", gui.GalaxyToyNote.Text.Text)
stand(art.DanceFloor.Frame.Position + V(0, 4, 40))
Sim.run(6)
assert(first.Material ~= Enum.Material.Neon and first.Color == color, "a pista não apagou")
print("pista de dança: 25 azulejos acesos, festa e volta ao normal")

-- ---------- Pijâmia ----------
local gravity = workspace.Gravity
go("Pijamia")
assert(gui:FindFirstChild("GalaxyArcade") == nil, "o fliperama continuou ligado fora de Pixelônia")
assert(math.abs(workspace.Gravity - gravity / 2) < 0.01, "gravidade de Pijâmia: " .. workspace.Gravity)
go("Festolandia")
assert(workspace.Gravity == gravity, "a gravidade não voltou")
print("gravidade: metade em Pijâmia e normal na saída")

-- ---------- Festolândia ----------
art = workspace.Planets.Festolandia.Art
local bunch = art.PopBalloons
local ball = bunch.Balloon3
stand(ball.Position)
Sim.run(0.2)
assert(ball.LocalTransparencyModifier == 1, "encostar não estourou a bexiga")
photo("bexiga", ball.Position + V(-16, 5, 14), ball.Position)
-- Clique de longe, na linha do mouse.
local target = bunch.Balloon7
stand(target.Position + V(18, 0, 18))
camera.CFrame = CFrame.lookAt(target.Position + V(26, 8, 26), target.Position)
Sim.step()
local at = camera:WorldToViewportPoint(target.Position)
Sim.fire(UIS.InputBegan, { UserInputType = Enum.UserInputType.MouseButton1, Position = V(at.X, at.Y - 58, 0) }, false)
Sim.run(0.1)
assert(target.LocalTransparencyModifier == 1, "o clique não estourou a bexiga")
for index = 0, 13 do
	stand(bunch["Balloon" .. index].Position)
	Sim.run(0.1)
end
assert(gui.GalaxyToyNote.Text.Text:find("Todas"), "faltou bexiga: " .. gui.GalaxyToyNote.Text.Text)
stand(workspace.Planets.Festolandia.ArrivalPad.Position + V(0, 4, 0))
Sim.run(9)
for index = 0, 13 do assert(bunch["Balloon" .. index].LocalTransparencyModifier == 0, "bexiga " .. index .. " não voltou") end
print("bexigas: estouram com encostão e clique, e voltam")

local cake = art.BirthdayCake
local prompt = cake.Plaque.BlowCandles
stand(cake.Plaque.Position + cake.Plaque.CFrame.LookVector * Vector3.new(12, 0, 12))
Sim.fire(prompt.Triggered, player)
Sim.run(1.2)
for index = 0, 4 do assert(cake["Flame" .. index].LocalTransparencyModifier == 1, "vela " .. index .. " acesa") end
assert(not prompt.Enabled, "dá para assoprar vela apagada")
Sim.run(1)
photo("fogos", cake.Plaque.Position + cake.Plaque.CFrame.LookVector * 48 + V(0, 14, 0), cake.Tier1.Position + V(0, 16, 0))
Sim.run(20)
assert(prompt.Enabled and cake.Flame0.LocalTransparencyModifier == 0, "as velas não reacenderam")
print("velas: apagam, soltam fogos e reacendem")

go("TerraNova", V(0, 4, 20))
assert(cake.Plaque:FindFirstChild("BlowCandles") == nil, "o botão do bolo ficou para trás")
Sim.run(3)
assert(#workspace.GalaxyToys:GetChildren() == 1, "sobrou confete: " .. #workspace.GalaxyToys:GetChildren())
assert(inventory.credits == before[1] and inventory.xp == before[2] and inventory.weight == before[3], "brinquedo deu recompensa")
assert(#Sim.errors == 0, "erros de script")
print("nenhum brinquedo mexeu em Créditos, XP ou carga")
