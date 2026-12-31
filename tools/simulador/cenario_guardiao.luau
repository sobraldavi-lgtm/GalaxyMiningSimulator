-- Rachadura e luta contra o guardião de Terra Nova, com os scripts reais de servidor
-- e cliente: gongo, entrada, golpe levado, tontura, desvio, escudo, geradores,
-- vitória, relíquia, licença do mundo seguinte, derrota que ensina e meteoro no meio.
Sim.start()
local gui, player = LocalPlayer.PlayerGui, LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
local settings = Config.Guardian
while not gui:GetAttribute("GalaxyLoaded") do Sim.step() end
Sim.run(1)
Sim.fire(gui.GalaxyCutscene.Skip.Activated)
while gui:GetAttribute("GalaxyCutscene") do Sim.step() end
local Inventory = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryService", true))
local inventory = Inventory.GetInventory(player)
inventory.dailyLastDay = 1e6 -- prêmio do dia já pego: a janela não abre sozinha
while not gui:FindFirstChild("Tutorial", true) do Sim.run(0.5) end
gui:FindFirstChild("Tutorial", true):Destroy()
Sim.run(1)
local world = workspace.TerraNova
local site = world.MeteorSite
local root = player.Character.HumanoidRootPart
local guardian = Config.Guardians[1]
local state, last
require(player.PlayerScripts:FindFirstChild("ClientState", true)).Subscribe(function(s) state = s end)
RS.MiningRequest.OnClientEvent:Connect(function(result) last = result end)
local attacks, kinds = {}, {}
RS.GuardianEvent.OnClientEvent:Connect(function(message)
	kinds[message.Kind] = (kinds[message.Kind] or 0) + 1
	if message.Kind == "attack" then table.insert(attacks, message) end
end)
local function place(at, look)
	player.Character:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
end
local function hit(piece)
	last = nil
	RS.MiningRequest:FireServer("Hit", piece)
	Sim.run(0.21)
	return last
end

-- ---------- Rachadura ----------
local iron = world.OreDeposits.Iron
local center = (iron.Base0.Position + iron.Base1.Position + iron.Base2.Position) / 3
place(Vector3.new(center.X, 3.9, center.Z), iron.Base1.Position)
Sim.followCamera(20, 12)
Sim.run(0.3)
local first = hit(iron.Base1)
local cracked = player.GalaxyCrack.Value
assert(first and first.Damage and cracked and cracked.Parent == iron, "a rachadura não apareceu em um dos três depósitos")
local plain
for _, name in ipairs({ "Base0", "Base1", "Base2" }) do if iron[name] ~= cracked then plain = iron[name] end end
assert((cracked.Position - root.Position).Magnitude <= Config.Reach, "do meio do trio a rachadura precisa estar ao alcance")
local weak, strong = hit(plain), hit(cracked)
assert(strong.Cracked and not weak.Cracked, "só o depósito rachado conta como rachadura")
assert(math.abs(strong.Damage - weak.Damage * Config.Crack.Factor) < 0.02, "dano na rachadura: " .. strong.Damage .. " contra " .. weak.Damage)
Sim.run(0.2)
Sim.shot("r1")
local before, moves = cracked, 0
for _ = 1, 60 do
	local result = hit(player.GalaxyCrack.Value)
	if player.GalaxyCrack.Value ~= before then before = player.GalaxyCrack.Value moves += 1 end
	if moves >= 2 or not result then break end
end
print("a rachadura mudou de depósito", moves, "vezes")
assert(moves >= 1, "a rachadura não muda de lugar")

-- ---------- Gongo ----------
local pad = site.Pad
local middle = Vector3.new(pad.Position.X, 3.9, pad.Position.Z)
local function at(turn, distance) return middle + Vector3.new(math.cos(turn) * distance, 0, math.sin(turn) * distance) end
place(middle + Vector3.new(80, 0, 0), middle)
Sim.run(1.1)
Sim.fire(site.Gong.Challenge.Triggered, player)
Sim.run(0.2)
assert(not site:FindFirstChild("Guardian"), "o gongo tocou de longe")
inventory.xp, inventory.credits = 1e6, 1e9
inventory.zones.East, inventory.zones.West = true, true
local ok, message = inventory:UnlockZone("Vulkar")
assert(not ok and message:find(guardian.Name, 1, true), "Vulkar abriu sem vencer o guardião")
inventory.credits = 0
local outward = (site.Gong.Position - pad.Position) * Vector3.new(1, 0, 1)
local angle = math.atan2(outward.Z, outward.X)
inventory.power = guardian.Health / 100
place(at(angle, 15), middle)
Sim.followCamera(17, 9)
Sim.run(1.1)
Sim.shot("g0")
Sim.fire(site.Gong.Challenge.Triggered, player)
Sim.run(0.25)
local body = site:FindFirstChild("Guardian")
assert(body and body:GetAttribute("Phase") == "intro", "o guardião não chegou")
assert(hit(body).Message:find("chegando", 1, true), "não se bate durante a entrada")
Sim.run(0.35)
Sim.shot("g1")
while body:GetAttribute("Phase") == "intro" do Sim.step() end
assert(gui.GalaxyGuardian.BossBar.Visible, "barra do chefe não apareceu")
assert(player.GalaxyGuardianArt.Value, "a arte do guardião não existe")
local blow = hit(body)
assert(blow.Guardian and blow.Damage > 0 and blow.Maximum == guardian.Health, "o golpe não entrou")
Sim.shot("g2")

-- ---------- Leva o primeiro golpe de propósito ----------
while #attacks == 0 do Sim.step() end
local slam = attacks[1]
assert(slam.Attack == "Slam", "o primeiro golpe é a marreta")
while workspace:GetServerTimeNow() < slam.At - 0.35 do Sim.step() end
Sim.shot("g3")
while workspace:GetServerTimeNow() < slam.At + 0.2 do Sim.step() end
assert(kinds.struck == 1, "parado no círculo e não levou")
assert((player:GetAttribute("StunnedUntil") or 0) > workspace:GetServerTimeNow(), "não ficou tonto")
assert(hit(body).Message:find("tonto", 1, true), "tonto não bate")
Sim.shot("g4")
place(at(angle, 15), middle)

-- ---------- Luta desviando ----------
local function dodge(spot, done)
	-- Pulo: 0,5 s no ar, na hora em que a onda passa.
	local attack = attacks[#attacks]
	if not attack or attack == done.Attack then return spot end
	local t = workspace:GetServerTimeNow()
	if attack.Attack == "Wave" then
		local passes = attack.At + (15 - settings.Wave.From) / settings.Wave.Speed
		if t > passes - 0.2 then
			done.Attack = attack
			place(at(spot, 15) + Vector3.new(0, 5, 0), middle)
			if not done.Photo then done.Photo = true Sim.shot("g5") end
			Sim.run(0.45)
			place(at(spot, 15), middle)
		end
	else
		done.Attack = attack
		spot += attack.Attack == "Slam" and 0.75 or math.pi * 0.8
		place(at(spot, 15), middle)
	end
	return spot
end
local spot, done, shield = angle, { Attack = slam }, false
local started = Sim.now
while body.Parent and body:GetAttribute("Phase") ~= "won" and body:GetAttribute("Phase") ~= "lost" do
	spot = dodge(spot, done)
	if body:GetAttribute("Phase") == "shield" then
		if not shield then
			shield = true
			assert(hit(body).Message:find("Escudo", 1, true), "o escudo não segurou o golpe")
			Sim.run(0.3)
			Sim.shot("g6")
		end
		for index = 1, settings.Totems do
			local totem = site:FindFirstChild("Totem" .. index)
			if totem then hit(totem) break end
		end
	else
		hit(body)
	end
end
print(string.format("luta: %.0f s, golpes do guardião %d, levados %d", Sim.now - started, kinds.attack, kinds.struck))
assert(shield and kinds.shieldDown == 1, "a luta não teve escudo")
assert(body:GetAttribute("Phase") == "won", "não venceu: " .. tostring(body:GetAttribute("Phase")))
assert(kinds.struck <= 2, "desviou de tudo e ainda levou " .. kinds.struck)
Sim.run(0.6)
Sim.shot("g7")
assert(inventory.relics.TerraNova == 1 and state.Relics.TerraNova == 1, "relíquia não foi entregue")
assert(state.RelicBonus == settings.RelicPower, "a relíquia não dá poder")
Sim.run(3)
Sim.shot("g8")
assert(not site:FindFirstChild("Guardian") and not player.GalaxyGuardianArt.Value, "o guardião não foi embora")
assert(inventory.credits > 0, "o prêmio não foi pago")
inventory.credits = 1e9
local early, why = inventory:UnlockZone("Vulkar")
assert(not early and why:find("andar 25", 1, true), "Vulkar abriu sem o andar 25 do Buraco")
inventory.pitBest = 25
assert(inventory:UnlockZone("Vulkar"), "a licença de Vulkar não abriu depois da vitória")

-- ---------- Derrota que ensina e meteoro no meio da luta ----------
inventory.power = 1
Sim.run(settings.Cooldown)
while site:GetAttribute("State") == "landed" or site:GetAttribute("State") == "warning" do Sim.run(0.5) end
while not (site:GetAttribute("At") - workspace:GetServerTimeNow() < 40) do Sim.run(0.5) end
place(at(angle, 15), middle)
Sim.run(1.1)
Sim.fire(site.Gong.Challenge.Triggered, player)
Sim.run(settings.Intro + 0.3)
body = site.Guardian
while not kinds.meteor do
	hit(body)
	assert(body.Parent, "o meteoro não caiu durante a luta")
end
Sim.shot("g9")
local health, maximum = body:GetAttribute("Health"), body:GetAttribute("MaxHealth")
print(string.format("meteoro no guardião: vida em %.0f%%", health / maximum * 100))
assert(health < maximum * 0.86 and not site:FindFirstChild("Meteor"), "o meteoro não acertou o guardião")
place(middle + Vector3.new(60, 0, 0), middle) -- longe: ele não ataca ninguém
while body.Parent do Sim.run(0.25) end
assert(inventory.lessons.TerraNova == 1, "a derrota não ensinou nada")
assert(state.Lessons.TerraNova == 1, "o cliente não soube da lição")
print("guardião: cenário concluído")
