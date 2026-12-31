-- Bots jogando a campanha inteira com os scripts reais do servidor.
-- Executado por tools/simular_bots.py, que define BOTS (lista de perfis) e LIMITE.
--
-- O que é real: mapa, regras, preços, sorteios, distâncias, intervalo entre golpes,
-- linha de visão, meteoros, guardiões, eventos, salvamento e ranking. O bot só faz o que um cliente faz:
-- manda golpes e ações, aciona prompts e lê o estado que o servidor devolve.
-- O que é suposição: ritmo de clique, tempo em menus, desvio ao andar e gosto de
-- cada perfil (tools/simular_bots.py). Andar = esperar distância ÷ 16 studs/s.
Sim.stores = {}
Sim.startServer()
Sim.events(6)
Sim.freezeWorld()

local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.MiningConfig)
local PetShips = require(RS.Shared.PetShips)
local PetFusion = require(RS.Shared.PetFusion)
local STATE, MINING, FIGHT, EVENT = RS.InventoryState, RS.MiningRequest, RS.GuardianEvent, RS.WorldEvent
local PIT = RS.PitRequest
local pitPowerAt = require(game:GetService("ServerScriptService"):FindFirstChild("InventoryModel", true)).PitPowerAt
local cardById = {}
for _, card in ipairs(Config.Pit.Cards) do cardById[card.Id] = card end
local guardianOf = {}
for _, guardian in ipairs(Config.Guardians) do guardianOf[guardian.Id] = guardian end
local world, planets = workspace.TerraNova, workspace.Planets
local WALK = 16

-- ---------- Conhecimento do mapa ----------
local places = { TerraNova = { arrival = Vector3.new(150, 4, 27), ship = world.Hangar.Terminal.Position, shop = Vector3.new(-140, 4, 2),
	site = world.MeteorSite, sales = {
		{ counter = world.SaleStation.Counter, rate = 1, name = "Estação" },
		{ counter = world.SalePosts.PostEast.Counter, rate = Config.SalePost.Rate, name = "posto" },
		{ counter = world.SalePosts.PostWest.Counter, rate = Config.SalePost.Rate, name = "posto" } } } }
local transmitter = world.Cave.Transmitter
local worldOf, bases, zoneOf = {}, {}, {}
places.TerraNova.pit = world.Pit
-- Os três OVNIs do mundo: [modelo] = balcão.
local function ovnis(model)
	local list = {}
	for _, ship in ipairs(Config.PetShips) do list[ship.Id] = model[ship.Id].Terminal.Position end
	return list
end
places.TerraNova.ovnis, places.TerraNova.fusion = ovnis(world), world.FusionMachine.Terminal
for index, zone in ipairs(Config.Zones) do
	for _, ore in ipairs(zone.Ores) do
		worldOf[ore] = zone.Planet or "TerraNova"
		zoneOf[ore] = index
		local folder = (zone.Planet and planets[zone.Planet] or world).OreDeposits[ore]
		bases[ore] = { folder.Base0, folder.Base1, folder.Base2 }
	end
	if zone.Planet then
		local model = planets[zone.Planet]
		places[zone.Planet] = { arrival = model.ArrivalPad.Position + Vector3.new(0, 4, 0), ship = model.ShipTerminal.Position,
			shop = model.ShopTerminal.Position, ovnis = ovnis(model), fusion = model.FusionMachine.Terminal, site = model.MeteorSite, pit = model.Pit, sales = { { counter = model.SaleStation.Counter, rate = 1, name = "venda" } } }
	end
end
local tools, packIndex, eggs, petById = {}, {}, Config.Eggs, {}
for id, tool in pairs(Config.Upgrades) do table.insert(tools, { id = id, def = tool }) end
table.sort(tools, function(a, b) return a.def.Power < b.def.Power end)
for index, pack in ipairs(Config.Backpacks) do packIndex[pack.Id] = index end
for _, pet in ipairs(Config.Pets) do petById[pet.Id] = pet end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end

-- ---------- Bot ----------
local running = 0
local function newBot(p)
	local rng = Random.new(p.seed)
	local bot = { name = p.name, kind = p.kind, clicks = 0, blocked = 0, time = { minerar = 0, andar = 0, menu = 0, parado = 0, meteoro = 0 },
		journal = {}, denied = {}, zones = {}, missions = {}, eggs = 0, dupes = 0, eggCredits = 0, trips = 0, levelWait = {}, droughts = {},
		hitsSum = 0, oresMined = 0, meteors = 0, meteorWait = 0, autoSales = 0, meteorsFailed = 0,
		fights = {}, quiet = {}, fusions = 0, fused = {}, shards = 0, crackHits = 0, struck = 0 }
	bot.time.guardiao, bot.time.evento, bot.time.buraco = 0, 0, 0
	bot.dives, bot.sky, bot.tripsPets, bot.cards = {}, 0, 0, {}
	local state, result, planet = nil, nil, "TerraNova"
	local function finished() return state.MissionIndex > #Config.Missions end
	local t0, lastBuy = nil, 0
	local player
	local function clock() return Sim.now - t0 end
	-- Trecho sem novidade: nada comprado, nenhuma missão, estrela, melhoria, relíquia, meteoro ou estrela do chão.
	local lastNews = 0
	local function news()
		local gap = clock() - lastNews
		if gap > 480 then table.insert(bot.quiet, { math.floor(lastNews), math.floor(gap), planet }) end
		lastNews = clock()
	end
	local function note(kind, text) news() table.insert(bot.journal, { math.floor(clock()), kind, text }) end

	local pitView, pitOver, shadows = nil, nil, {} -- descida: última foto, resultado e sombras no chão
	local announced = {} -- golpes do guardião ainda não respondidos
	local function hear(remote, value)
		if remote == MINING then result = value return end
		if remote == FIGHT then
			if value.Kind == "attack" then table.insert(announced, value)
			elseif value.Kind == "struck" then bot.struck += 1 end
			return
		end
		if remote == PIT then
			if value.View then pitView = value.View end
			if value.Kind == "over" then pitOver = value
			elseif value.Kind == "warn" then table.insert(shadows, value)
			elseif value.Kind == "struck" then bot.struck += 1 end
			return
		end
		local old = state
		state = value
		if not old then return end
		if value.CompletedMissions then
			for _, m in ipairs(value.CompletedMissions) do
				if not m.Contract then
					table.insert(bot.missions, { m.Title, math.floor(clock()) })
					note("missao", m.Title)
				end
			end
		end
		if value.Pot and old.Pot and value.Pot.Done > old.Pot.Done then note("panela", Config.Pot.Items[value.Pot.Done].Name) end
		if value.Message and (value.Tone == "error" or value.Tone == "warning") then
			local key = value.Message:gsub("[%d%.,]+", "#")
			bot.denied[key] = (bot.denied[key] or 0) + 1
		end
		if value.Message and value.Message:find("Venda automática", 1, true) == 1 and value.Tone == "sale" then bot.autoSales += 1 end
	end
	player = Sim.addPlayer(p.name, p.id, hear)

	local function spend(kind, seconds) bot.time[kind] += seconds task.wait(seconds) end
	local function menu(k) spend("menu", p.menu * (k or 1) * rng:NextNumber(0.7, 1.3)) end
	local function root() return player.Character.HumanoidRootPart end
	local function place(position) player.Character:PivotTo(CFrame.new(position)) end
	-- Anda até ficar a `reach` studs do alvo (linha reta × desvio do perfil).
	local function walk(target, reach)
		local from = root().Position
		local distance = math.max(0, flat(from, target) - (reach or 0))
		spend("andar", distance * p.detour / WALK + 0.2)
		local dx, dz = from.X - target.X, from.Z - target.Z
		local length = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
		local r = math.min(reach or 0, length)
		place(Vector3.new(target.X + dx / length * r, 3.9, target.Z + dz / length * r))
	end
	local function act(action, argument, extra)
		Sim.fireServer(STATE, player, action, argument, extra)
		return state.Message, state.Tone
	end
	local function travel(id)
		if planet == id then return true end
		if p.shortcut then menu(1) else walk(places[planet].ship, 8) menu(0.7) end
		spend("menu", 1.3) -- animação da viagem
		act("Travel", id)
		if player:GetAttribute("CurrentPlanet") ~= id then
			spend("parado", 3)
			act("Travel", id)
		end
		local arrived = player:GetAttribute("CurrentPlanet") == id
		if arrived then planet = id bot.trips += 1 end
		return arrived
	end

	-- ---------- Escolhas ----------
	local function unlocked(zone) return zone.Price == 0 or state.Zones[zone.Id] == true end
	local function hitsFor(ore, power) return math.max(1, math.ceil(Config.Ores[ore].Resistance / math.max(power, 0.01) - 1e-9)) end
	-- Melhor jeito de vender o minério: { taxa, ida e volta em segundos, balcão }.
	local function bestSale(ore, power, capacity)
		local spot = bases[ore][2].Position
		local def = Config.Ores[ore]
		local bag = math.max(1, capacity // def.Weight)
		local mine = bag * hitsFor(ore, power) / p.cps
		local best, bestRate
		for _, sale in ipairs(places[worldOf[ore]].sales) do
			local trip = 2 * flat(spot, sale.counter.Position) * p.detour / WALK + 2
			local rate = bag * def.Value * sale.rate / (mine + trip)
			if not best or rate > bestRate then best, bestRate = sale, rate end
		end
		if p.auto and state.AutoSellUnlocked then
			local rate = bag * def.Value * Config.AutoSell.Rate / mine
			if rate > bestRate then return "auto", rate end
		end
		return best, bestRate
	end
	local function oreRate(ore, power, capacity) local _, rate = bestSale(ore, power, capacity) return rate end
	-- Minério preferido: o melhor por segundo, com o erro de julgamento do perfil.
	local function pickOre()
		local mission = Config.Missions[state.MissionIndex]
		-- Missão de minerar: vai nela se a ferramenta der conta; senão, primeiro junta dinheiro.
		if mission and mission.Kind == "Mine" and unlocked(Config.Zones[zoneOf[mission.Target]]) then
			if hitsFor(mission.Target, state.Power) <= p.patience and state.Capacity >= Config.Ores[mission.Target].Weight then return mission.Target end
			bot.tooHard = math.max(bot.tooHard or 0, hitsFor(mission.Target, state.Power))
		end
		-- Pedido da Vó: quando a missão pede, ou de passagem, para quem gosta de recado.
		local pot = state.Pot
		local item = pot and pot.Open and pot.Wait == 0 and Config.Pot.Items[pot.Done + 1]
		if item and unlocked(Config.Zones[zoneOf[item.Ore]]) and (mission and mission.Kind == "Pot" or rng:NextNumber() < p.attention * 0.5) then return item.Ore end
		local best, bestScore
		for _, zone in ipairs(Config.Zones) do
			if unlocked(zone) then
				for _, ore in ipairs(zone.Ores) do
					local score = oreRate(ore, state.Power, state.Capacity) * rng:NextNumber(1 - p.error, 1 + p.error)
					-- Pedra que pede golpes demais cansa: só vale se não houver outra.
					if hitsFor(ore, state.Power) > p.patience then score /= 1e6 end
					if state.Capacity >= Config.Ores[ore].Weight and (not bestScore or score > bestScore) then best, bestScore = ore, score end
				end
			end
		end
		return best
	end

	-- ---------- Minerar ----------
	local function needsMeteor()
		local mission = Config.Missions[state.MissionIndex]
		return mission and mission.Kind == "Meteor"
	end
	local function meteorSoon()
		local site = places[planet].site
		local wanted = needsMeteor() or p.meteors
		if not wanted then return nil end
		local phase = site:GetAttribute("State")
		if phase == "warning" and site:GetAttribute("At") - workspace:GetServerTimeNow() < 10 or phase == "landed" and site:FindFirstChild("Meteor") then return site end
		return nil
	end
	local function joinMeteor(site)
		local started = Sim.now
		walk(site.Pad.Position, 12)
		local rested = 0
		while site:GetAttribute("State") == "warning" do task.wait(0.5) end
		local rock = site:FindFirstChild("Meteor")
		local mine = 0
		while rock and rock.Parent do
			result = nil
			Sim.fireServer(MINING, player, "Hit", rock)
			if result and result.Damage then mine += 1 bot.clicks += 1 else rested += 1 end
			if rested > 20 then break end
			task.wait(math.max(0.21, rng:NextNumber(0.75, 1.25) / p.cps))
		end
		if site:GetAttribute("State") == "broken" and mine >= Config.Meteor.MinHits then bot.meteors += 1 news() else bot.meteorsFailed += 1 end
		bot.time.meteoro += Sim.now - started
	end

	-- Chuva de Estrelas: quem gosta de evento corre atrás das estrelas por perto.
	local function catchStars()
		if EVENT:GetAttribute("Id") ~= "StarRain" or not p.meteors then return false end
		local started, caught, from = Sim.now, 0, root().Position
		for _ = 1, 12 do
			local best, bestDistance
			for _, shard in ipairs(workspace.StarShards:GetChildren()) do
				local distance = flat(shard.Position, root().Position)
				if shard:GetAttribute("Planet") == planet and distance < 70 and (not best or distance < bestDistance) then best, bestDistance = shard, distance end
			end
			if not best then break end
			local walked = bot.time.andar
			walk(best.Position, 2)
			bot.time.andar = walked
			task.wait(0.2)
			caught += 1
		end
		bot.shards += caught
		bot.time.evento += Sim.now - started
		if caught > 0 then news() end
		return caught > 0
	end

	-- ---------- Guardião ----------
	local function strongEnough(guardian)
		local blow = math.min(state.Power * (1 + (state.Lessons[guardian.Id] or 0) * Config.Guardian.LessonPower), guardian.Health / Config.Guardian.MinBlows)
		return guardian.Health / blow / (p.cps * 0.6) < Config.Guardian.Duration * p.brave
	end
	local function fightGuardian(id)
		if not travel(id) then return false end
		local site, guardian = places[id].site, guardianOf[id]
		local started = Sim.now
		walk(site.Gong.Position, 5)
		if site:GetAttribute("State") == "landed" and site:FindFirstChild("Meteor") then joinMeteor(site) walk(site.Gong.Position, 5) end
		table.clear(announced)
		for _ = 1, 8 do
			if site:FindFirstChild("Guardian") and site.Guardian:GetAttribute("Phase") ~= "won" and site.Guardian:GetAttribute("Phase") ~= "lost" then break end
			spend("menu", 0.6)
			Sim.fire(site.Gong.Challenge.Triggered, player)
			if site:FindFirstChild("Guardian") then break end
			spend("parado", 5)
		end
		local body = site:FindFirstChild("Guardian")
		if not body then return false end
		local center = body.Position
		local turn, away = rng:NextNumber(0, math.pi * 2), rng:NextNumber(11, 16)
		local function spot(a) return Vector3.new(center.X + math.cos(a) * away, 3.9, center.Z + math.sin(a) * away) end
		place(spot(turn))
		local plans, blows, landAt, before = {}, 0, nil, bot.struck
		local function threatened(attack, a)
			local at = spot(a) - center
			if attack.Attack == "Slam" then
				for _, circle in ipairs(attack.Spots) do
					if math.sqrt((at.X - circle[1]) ^ 2 + (at.Z - circle[2]) ^ 2) <= attack.Radius + 0.5 then return true end
				end
				return false
			end
			return math.abs((math.deg(math.atan2(at.Z, at.X)) - attack.Direction + 180) % 360 - 180) <= attack.Angle / 2 + 3
		end
		while body.Parent and body:GetAttribute("Phase") ~= "won" and body:GetAttribute("Phase") ~= "lost" do
			for _, attack in ipairs(announced) do
				local ready = rng:NextNumber() < p.dodge -- viu a tempo?
				if attack.Attack == "Wave" then
					local passes = attack.At - workspace:GetServerTimeNow() + Sim.now + (away - Config.Guardian.Wave.From) / Config.Guardian.Wave.Speed
					table.insert(plans, { at = passes - (ready and rng:NextNumber(0.05, 0.4) or rng:NextNumber(0.7, 1.2)), jump = true })
				elseif ready and threatened(attack, turn) then
					table.insert(plans, { at = Sim.now + rng:NextNumber(0.3, 0.8), attack = attack })
				end
			end
			table.clear(announced)
			if landAt and Sim.now >= landAt then place(spot(turn)) landAt = nil end
			for index = #plans, 1, -1 do
				local plan = plans[index]
				if Sim.now >= plan.at then
					table.remove(plans, index)
					if plan.jump then
						local at = spot(turn)
						place(Vector3.new(at.X, 9.5, at.Z))
						landAt = Sim.now + 0.5
					else
						for step = 1, 12 do
							local other = turn + math.ceil(step / 2) * math.rad(18) * (step % 2 == 0 and 1 or -1)
							if not threatened(plan.attack, other) then
								task.wait((spot(other) - spot(turn)).Magnitude / WALK)
								turn = other
								place(spot(turn))
								break
							end
						end
					end
				end
			end
			local goal = body
			for index = 1, Config.Guardian.Totems do goal = site:FindFirstChild("Totem" .. index) or goal end
			result = nil
			Sim.fireServer(MINING, player, "Hit", goal)
			if result and result.Damage then blows += 1 bot.clicks += 1 end
			task.wait(math.max(0.21, rng:NextNumber(0.8, 1.2) / p.cps))
		end
		local won = state.Relics[id] ~= nil
		table.insert(bot.fights, { id, math.floor(clock()), won, math.floor(Sim.now - started), blows, bot.struck - before, state.Relics[id] or 0 })
		if won then note("guardiao", guardian.Name) end
		bot.time.guardiao += Sim.now - started
		return won
	end

	-- ---------- Buraco Sem Fundo ----------
	local lastDive -- { power, at, gained }
	-- Andar que falta para a missão ou para a próxima licença.
	local function depthWanted()
		local mission = Config.Missions[state.MissionIndex]
		if mission and mission.Kind == "PitDepth" and state.PitBest < mission.Count then return mission.Count end
		if mission and mission.Kind == "Sky" then return state.PitBest + 5 end -- precisa de Núcleos
		for _, zone in ipairs(Config.Zones) do
			if not (zone.Price == 0 or state.Zones[zone.Id]) then
				return zone.Depth and state.PitBest < zone.Depth and state.Credits >= zone.Price * 0.35 and zone.Depth or nil
			end
		end
		return nil
	end
	local function wantsDive()
		if not state.Zones.East or not places[planet].pit then return false end
		local wanted = depthWanted()
		if not wanted and clock() - (lastDive and lastDive.at or 0) < p.pitEvery then return false end
		-- De tempos em tempos desce só pelos Núcleos e pelas cartas, mesmo sem chance de recorde.
		if clock() - (lastDive and lastDive.at or 0) > p.pitEvery then return true end
		if pitPowerAt(Config, state.PitBest + 6) > state.Power * 1.7 * p.brave then return false end
		-- Depois de uma descida ruim, volta mais forte (ou depois de um tempo).
		return not lastDive or lastDive.gained >= 4 or state.Power >= lastDive.power * 1.15 or clock() - lastDive.at > 540
	end
	-- Nota de cada carta para quem entende o jogo; o erro do perfil embaralha.
	local WORTH = { Glass = 9, Wind = 8, Friend = 8, SixSeven = 7.5, Echo = 7, Snow = 7, Arm = 6.5, Eye = 6, Dynamite = 6, Express = 5.5, Shell = 5, Spark = 4.5,
		Coffee = 4.5, Clock = 4, Pan = 3.5, Rabbit = 3 }
	local function choose()
		local best, bestScore
		for index, id in ipairs(pitView.Options) do
			local score = WORTH[id] * rng:NextNumber(1 - p.error * 2, 1 + p.error * 2)
			if id == "Clock" and pitView.Time < 20 then score *= 2 end
			if id == "Coffee" and pitView.Cleared < 8 then score *= 1.4 end
			if not best or score > bestScore then best, bestScore = index, score end
		end
		local deal = pitView.Deal
		if deal and (deal.Id == "Time" and pitView.Time < 18 or deal.Id == "Epic" and pitView.Cleared < 9 or deal.Id == "Double" and pitView.Time > 50) and rng:NextNumber() < p.attention then return "Deal", deal.Card or "Deal" end
		return best, pitView.Options[best]
	end
	-- Vale descer mais cinco? Conta de cabeça: golpes que faltam contra o tempo que sobra.
	local function goOn()
		local force = 1 + 0.3 * (pitView.Cards.Arm or 0) + (pitView.Cards.Glass or 0) + 0.25 * ((pitView.Cards.Echo or 0) + (pitView.Cards.Friend or 0) + (pitView.Cards.Eye or 0))
			+ 0.03 * (pitView.Cards.Snow or 0) * pitView.Cleared
		local time = pitView.Time
		for floor = pitView.Depth + 1, pitView.Depth + 5 do
			local boss = floor % Config.Pit.Boss == 0
			time -= pitPowerAt(Config, floor) * pitView.Pressure * (1 + Config.Pit.Pressure) ^ (floor - pitView.Depth - 1) * (boss and Config.Pit.BossBlows * 0.65 or Config.Pit.Blows) / (state.Power * force) / (p.cps * 0.8) + 0.8
			-- Na borda do recorde vale arriscar: andar novo conta mesmo se o tempo acabar.
			-- Subiu da outra vez sem recorde? Agora vai até o Rochedo: a derrota ensina.
			if time < 0 then return pitView.Depth + 5 > pitView.Best and (time > -25 * (p.brave - 0.5) or lastDive ~= nil and lastDive.gained == 0) end
			time = math.min(Config.Pit.MaxTime, time + Config.Pit.FloorTime + (boss and Config.Pit.BossTime or 0))
		end
		return true
	end
	local function dive()
		local pit = places[planet].pit
		local started, from, power = Sim.now, state.PitBest, state.Power
		walk(pit.Lever.Position, 6)
		menu(0.6)
		pitView, pitOver = nil, nil
		table.clear(shadows)
		Sim.fireServer(PIT, player, "Enter")
		if not pitView then return end
		local shaft
		for _, model in ipairs(workspace.PitShafts:GetChildren()) do if flat(model.Lift.Position, root().Position) < 20 then shaft = model end end
		local center = shaft.Lift.Position
		local aim, dodgeAt, stops = nil, nil, 0
		while not pitOver do
			if pitView.Phase == "stop" then
				stops += 1
				spend("menu", rng:NextNumber(0.8, 1.6) * p.menu)
				local first = stops == 1 and pitView.Cleared == 0
				if not first and not goOn() then
					Sim.fireServer(PIT, player, "Leave")
				else
					local choice, id = choose()
					bot.cards[id] = (bot.cards[id] or 0) + 1
					Sim.fireServer(PIT, player, "Pick", choice)
				end
				aim = nil
				task.wait(0.3)
			elseif workspace:GetServerTimeNow() < (pitView.LandsAt or 0) then
				task.wait(0.1)
			else
				if dodgeAt and Sim.now >= dodgeAt then
					dodgeAt = nil
					local at = root().Position
					local side = at.X > center.X and -1 or 1
					place(Vector3.new(center.X + side * 3.4, 604, center.Z + rng:NextNumber(-1, 4)))
				end
				for _ in ipairs(shadows) do if rng:NextNumber() < p.dodge then dodgeAt = Sim.now + rng:NextNumber(0.3, 0.8) end end
				table.clear(shadows)
				local lost = aim and not aim.Parent
				if not aim or lost or aim:GetAttribute("PitSpot") and not aim:GetAttribute("Hot") and rng:NextNumber() < p.crack * 0.45 then
					local previous = aim
					aim = nil
					for _, piece in ipairs(shaft:GetChildren()) do
						if piece:GetAttribute("PitRock") and (not aim or piece:GetAttribute("Hot")) then aim = piece end
					end
					if previous and aim then task.wait(rng:NextNumber(0.1, 0.4)) end -- vira para a próxima pedra
				end
				if aim and aim.Parent then
					result = nil
					Sim.fireServer(MINING, player, "Hit", aim)
					if result and result.Damage then bot.clicks += 1 end
				end
				task.wait(math.max(0.205, rng:NextNumber(0.7, 1.3) / p.cps))
			end
		end
		spend("menu", p.menu) -- olha o resultado
		lastDive = { power = power, at = clock(), gained = state.PitBest - from }
		-- Descidas seguidas em que o tempo acabou sem recorde: aí o bot segue o "Mais força agora".
		bot.stuck = state.PitBest > from and 0 or (bot.stuck or 0) + (pitOver.Result == "timeout" and 1 or 0)
		bot.time.buraco += Sim.now - started
		table.insert(bot.dives, { math.floor(clock()), pitView.Start, pitOver.Depth, state.PitBest - from, pitOver.Prize.Cores, pitOver.Result, math.floor(Sim.now - started), power, planet })
		if pitOver.Record then note("buraco", "andar " .. state.PitBest) else news() end
	end

	-- Estrelas: a mais barata que o bolso paga, na ordem de gosto do perfil.
	local function lightStars()
		while true do
			local best
			for _, groupId in ipairs(p.sky) do
				for _, group in ipairs(Config.Sky) do
					if group.Id == groupId then
						for _, star in ipairs(group.Stars) do
							if not state.Sky[star.Id] then
								if star.Cost <= state.Cores and (not best or star.Cost < best.Cost) then best = star end
								break
							end
						end
					end
				end
			end
			if not best then return end
			menu(0.8)
			act("LightStar", best.Id)
			if not state.Sky[best.Id] then return end
			bot.sky += 1
			note("ceu", best.Text)
		end
	end

	-- Expedições: recebe quem voltou e manda o melhor pet parado.
	local function expeditions()
		if not state.Zones[Config.Expeditions.Zone] then return end
		for _, trip in ipairs(state.Expeditions) do
			if os.time() >= trip.EndsAt then
				menu(0.6)
				act("ClaimPet", trip.Pet)
				if state.TripDone then bot.tripsPets += 1 news() end
			end
		end
		if #state.Expeditions >= state.ExpeditionSlots then return end
		local away, best = {}, nil
		for _, trip in ipairs(state.Expeditions) do away[trip.Pet] = true end
		for id in pairs(state.OwnedPets) do
			if not away[id] and not table.find(state.EquippedPets, id) and (not best or petById[id].Bonus > petById[best].Bonus) then best = id end
		end
		local mission = Config.Missions[state.MissionIndex]
		if not best and mission and mission.Kind == "Expedition" then best = state.EquippedPets[#state.EquippedPets] end
		if best then
			menu(0.8)
			act("SendPet", best, p.trip)
		end
	end

	-- Mochila grande demora a encher: volta antes se o que carrega já paga a próxima compra
	-- (vale também com a venda automática, que só dispara com a mochila cheia) ou se cansou.
	local target = { price = math.huge }
	local function bagPays()
		local carried = 0
		for ore, amount in pairs(state.Items) do carried += amount * Config.Ores[ore].Value end
		carried *= state.SaleMultiplier
		return state.Credits < target.price and state.Credits + carried >= target.price and carried > target.price * 0.2
	end
	local function worthSelling(started)
		if bagPays() then return true end
		if state.AutoSell and state.AutoSellUnlocked then return state.Credits >= target.price or Sim.now - started > p.errand end
		return Sim.now - started > p.errand * 4
	end
	local burst = 0
	local function mineUntilFull(ore)
		if not travel(worldOf[ore]) then return end
		local base = bases[ore][rng:NextInteger(1, 3)]
		local stand
		function stand()
			local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(6, 11)
			local at = base.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
			walk(at, 0)
		end
		-- Quem segue a rachadura fica no meio do trio, com os três depósitos ao alcance.
		local mission = Config.Missions[state.MissionIndex]
		local follows = rng:NextNumber() < p.crack or mission and mission.Kind == "Crack"
		if follows then
			stand = function()
				local a, b, c = bases[ore][1].Position, bases[ore][2].Position, bases[ore][3].Position
				local middle = (a + b + c) / 3
				walk(Vector3.new(middle.X + rng:NextNumber(-2, 2), 3.9, middle.Z + rng:NextNumber(-2, 2)), 0)
			end
		end
		stand()
		local crackAt -- quando percebe que a rachadura mudou de lugar
		local started, meteorBefore = Sim.now, bot.time.meteoro + bot.time.andar + bot.time.parado
		local before = state.Weight
		local refused = 0
		while true do
			result = nil
			Sim.fireServer(MINING, player, "Hit", base)
			if result and result.Damage then
				bot.clicks += 1
				refused = 0
				if result.Cracked then bot.crackHits += 1 end
				if follows and result.Crack and result.Crack ~= base then
					crackAt = crackAt or Sim.now + rng:NextNumber(0.4, 1.4)
					if Sim.now >= crackAt then
						crackAt = nil
						if (result.Crack.Position - root().Position).Magnitude <= Config.Reach then base = result.Crack
						else walk(result.Crack.Position, 9) base = result.Crack end
					end
				else crackAt = nil end
				if result.Remaining == 0 then
					bot.oresMined += 1
					if finished() then break end
				end
			elseif result and result.Message and result.Message:find("obstáculo", 1, true) then
				bot.blocked += 1
				refused += 1
				if refused >= 2 then -- alguém na frente: muda de lugar
					spend("parado", 0.8)
					base = bases[ore][rng:NextInteger(1, 3)]
					stand()
					refused = 0
				end
			elseif result and result.Message and result.Message:find("Não cabe", 1, true) then
				break
			end
			if state.Full then break end
			local pause = math.max(0.205, rng:NextNumber(0.7, 1.3) / p.cps)
			burst += pause
			task.wait(pause)
			-- Quem está na missão do meteoro reage ao aviso na tela; os outros, quando param para descansar.
			local called = needsMeteor() and meteorSoon()
			if burst > p.stamina or called then -- descansa a mão, olha em volta, conversa
				if not called then
					burst = 0
					spend("parado", rng:NextNumber(0.5, 1.5) * p.rest)
				end
				local site = meteorSoon()
				if site then
					joinMeteor(site)
					stand()
				elseif catchStars() then
					stand()
				end
				if worthSelling(started) then break end
			end
		end
		bot.time.minerar += Sim.now - started - (bot.time.meteoro + bot.time.andar + bot.time.parado - meteorBefore)
		return before
	end

	local function sell(ore)
		if state.Weight <= 0 then return end
		local sale = bestSale(ore, state.Power, state.Capacity)
		if sale == "auto" then sale = places[planet].sales[1] end
		if planet ~= worldOf[ore] then return end
		if p.kind == "Distraído" and planet == "TerraNova" then sale = places.TerraNova.sales[rng:NextInteger(1, 3)] end
		walk(sale.counter.Position, 6)
		spend("menu", 0.6)
		Sim.fire(sale.counter.SellMinerals.Triggered, player)
	end

	-- ---------- Comprar ----------
	local function bought(kind, name, price)
		local gap = clock() - lastBuy
		if gap > 300 then table.insert(bot.droughts, { math.floor(lastBuy), math.floor(gap), name, planet }) end
		lastBuy = clock()
		note(kind, name .. (price and price > 0 and " (" .. string.format("%.4g", price) .. " Cr)" or ""))
	end
	local function toolNow() return state.ToolPower * (1 + state.ToolLevel * Config.Reinforce.Bonus) end
	local function currentPack() return packIndex[state.BackpackId] end
	local function bestTool(limit)
		local best
		for _, tool in ipairs(tools) do
			if tool.def.Power > state.ToolPower and tool.def.Price <= limit and (not tool.def.Planet or state.Zones[tool.def.Planet]) then best = tool end
		end
		return best
	end
	local function nextTool()
		for _, tool in ipairs(tools) do
			if tool.def.Power > state.ToolPower and (not tool.def.Planet or state.Zones[tool.def.Planet]) then return tool end
		end
	end
	local function bestPack(limit)
		local best
		for index = currentPack() + 1, #Config.Backpacks do
			local pack = Config.Backpacks[index]
			if pack.Price <= limit and (not pack.Planet or state.Zones[pack.Planet]) then best = pack end
		end
		return best
	end
	local function nextPack()
		local pack = Config.Backpacks[currentPack() + 1]
		return pack and (not pack.Planet or state.Zones[pack.Planet]) and pack or nil
	end
	local function nextZone()
		for index, zone in ipairs(Config.Zones) do if not unlocked(zone) then return zone, index end end
	end
	-- Guardião que barra o caminho agora: o da missão ou o da próxima licença, quando o
	-- dinheiro dela já está chegando.
	local function guardianAhead()
		local mission, zone = Config.Missions[state.MissionIndex], nextZone()
		local id = mission and mission.Kind == "Guardian" and mission.Target
			or zone and zone.Guardian and not state.Relics[zone.Guardian] and state.Credits >= zone.Price * 0.5 and zone.Guardian
		return id and (id == "TerraNova" or state.Zones[id]) and not state.Relics[id] and id or nil
	end
	local function visitShop()
		local spot = places[planet].shop
		if planet ~= "TerraNova" or flat(root().Position, spot) > 30 then walk(spot, 6) end
		menu(1)
	end
	local function buyTool(tool)
		local before = state.ToolPower
		act("BuyUpgrade", tool.id)
		if state.ToolPower > before then bought("ferramenta", tool.def.Name, tool.def.Price) end
		spend("menu", 0.9)
	end
	local function buyPack(pack)
		local before = state.BackpackId
		act("BuyBackpack", pack.Id)
		if state.BackpackId ~= before then bought("mochila", pack.Name, pack.Price) end
		spend("menu", 0.9)
	end
	-- Reforço da ferramenta em uso: feito na Mochila, sem ir à loja.
	local function reinforce()
		local before = state.ToolLevel
		local price = state.ReinforceCost
		menu(0.8)
		act("Reinforce")
		if state.ToolLevel > before then
			bot.reinforced = (bot.reinforced or 0) + 1
			bought("reforco", state.ToolName .. " +" .. state.ToolLevel, price)
		end
	end
	local function buyZone(zone)
		menu(1)
		act("UnlockZone", zone.Id)
		if state.Zones[zone.Id] then
			table.insert(bot.zones, { zone.Id, math.floor(clock()), state.Level, state.Power, bot.clicks })
			bought("licenca", zone.Name, zone.Price)
		end
	end

	-- Ovos: vão ao OVNI que vende o ovo (viajando, se for em outro mundo), abrem de 3 em 3 (ou 1) e equipam os melhores.
	local eggPlan = {} -- [ovo] = aberturas
	local function petValue(id, extra) return PetFusion.bonus(Config, petById[id], (state.PetLevels[id] or 0) + (extra or 0)) end
	-- Máquina de Fusão do mundo em que está: funde tudo o que já dá.
	local function fusePets()
		local turn = state.NextFusion
		if not turn or turn.Copies < Config.PetFusion.Copies then return end
		walk(places[planet].fusion.Position, 6)
		spend("menu", 0.8)
		while state.NextFusion and state.NextFusion.Copies >= Config.PetFusion.Copies do
			local before = state.Fusions
			Sim.fire(places[planet].fusion.FusePets.Triggered, player)
			if state.Fusions == before then break end
			bot.fusions += 1
			bot.fused[state.Fusion.Level] = (bot.fused[state.Fusion.Level] or 0) + 1
			bot.firstFusion = bot.firstFusion or clock()
			news()
			spend("menu", 5.5)
		end
		act("EquipBestPets")
	end
	local function eggWorth(egg)
		if egg.Zone and not state.Zones[egg.Zone] then return false end
		local weakest = math.huge
		for _, id in ipairs(state.EquippedPets) do weakest = math.min(weakest, petValue(id)) end
		if #state.EquippedPets < state.PetSlots then weakest = 0 end
		local gain = 0
		for _, entry in ipairs(egg.Odds) do
			local id, bonus = entry[1], petById[entry[1]].Bonus
			if not state.OwnedPets[id] then gain += math.max(0, bonus - weakest) * entry[2] / 100
			elseif (state.PetLevels[id] or 0) < #Config.PetFusion.Levels then
				-- Repetido: um quinto do que o próximo nível de fusão vai dar.
				local before = table.find(state.EquippedPets, id) and petValue(id) or weakest
				gain += math.max(0, petValue(id, 1) - before) / Config.PetFusion.Copies * entry[2] / 100
			end
		end
		return gain > 0.02 and gain / (1 + state.PetBonus) > ((bot.stuck or 0) >= 3 and 0.005 or 0.04)
	end
	local function openEggs(egg, count, forced)
		local left, from = Sim.now, planet
		local where = egg.Zone or "TerraNova"
		if not travel(where) then return end
		bot.eggWorlds = (bot.eggWorlds or 0) + (from ~= where and 1 or 0)
		walk(places[where].ovnis[egg.Ship], 7)
		menu(0.8)
		for _ = 1, count do
			local credits = state.Credits
			local many = credits >= egg.Price * 3
			if credits < egg.Price then break end
			local owned = 0
			for _ in pairs(state.OwnedPets) do owned += 1 end
			-- Direto no OVNI: o prompt de abrir 1 ou o de abrir 3.
			Sim.fire(PetShips.terminal(workspace, egg)[many and "OpenPetsMany" or "OpenPets"].Triggered, player)
			for _, hatch in ipairs(state.Hatches or {}) do
				bot.eggs += 1
				bot.eggShips = bot.eggShips or { PetShopSmall = 0, PetShop = 0, PetShopBig = 0 }
				bot.eggShips[egg.Ship] += 1
				eggPlan[egg.Id] = (eggPlan[egg.Id] or 0) + 1
				if hatch.Duplicate then bot.dupes += 1 end
				if hatch.Copied then news() end
				local pet = petById[hatch.PetId]
				if not hatch.Duplicate then bought("pet", pet.Name .. " [" .. pet.Rarity .. "]", 0) end
			end
			bot.eggCredits += math.max(0, credits - state.Credits)
			spend("menu", many and 4.5 or 3)
			if not forced and not eggWorth(egg) then break end
		end
		fusePets()
		if p.tidy or rng:NextNumber() < 0.5 then spend("menu", 0.8) act("EquipBestPets") end
		if from ~= "TerraNova" then
			bot.eggTrips = (bot.eggTrips or 0) + 1
			bot.eggTripTime = (bot.eggTripTime or 0) + Sim.now - left
		end
	end
	local function wantedEgg(budget)
		for index = #eggs, 1, -1 do
			local egg = eggs[index]
			local limit = (p.kind == "Colecionador" and 30 or p.eggTries) + math.max(0, (bot.stuck or 0) - 2) * 3
			if egg.Price * 3 <= budget and (eggPlan[egg.Id] or 0) < limit and eggWorth(egg) then return egg end
		end
	end

	local function buyPerks()
		while true do
			local best
			for _, id in ipairs(p.perks) do
				for _, perk in ipairs(Config.Perks) do
					if perk.Id == id then
						local cost = perk.Costs[(state.Perks[id] or 0) + 1]
						if cost and cost <= state.Fragments and (not best or cost < best.cost) then best = { id = id, cost = cost, name = perk.Name } end
					end
				end
			end
			if not best then return end
			menu(0.6)
			local before = state.Fragments
			act("BuyPerk", best.id)
			if state.Fragments == before then return end
			note("melhoria", best.name)
		end
	end

	-- Compra o que o perfil prefere; devolve true se comprou algo.
	local function shopping()
		local credits = state.Credits
		local zone = nextZone()
		if zone and unlocked(Config.Zones[table.find(Config.Zones, zone) - 1]) and credits >= zone.Price and state.Level < zone.Level then
			bot.levelWait[zone.Id] = bot.levelWait[zone.Id] or { math.floor(clock()), 0 }
			bot.levelWait[zone.Id][2] = math.floor(clock()) - bot.levelWait[zone.Id][1]
		end
		local canZone = zone and state.Level >= zone.Level and credits >= zone.Price and (not zone.Guardian or state.Relics[zone.Guardian] ~= nil)
			and state.PitBest >= (zone.Depth or 0)
		local reserve = 0 -- quanto guardar para a licença
		if zone and state.Level >= zone.Level - 1 then reserve = zone.Price * p.saver end
		local kind = p.kind
		local tool, pack = nextTool(), nextPack()
		if canZone and (kind ~= "Colecionador" or rng:NextNumber() < 0.7) then
			buyZone(zone)
			return true
		end
		local budget = math.max(0, credits - (reserve > 0 and credits < zone.Price and math.min(reserve, credits * p.saver) or 0))
		local toolPick, packPick = bestTool(budget), nil
		if kind == "Otimizador" then
			-- Tempo de retorno de cada compra no minério atual.
			local ore = pickOre()
			local now = oreRate(ore, state.Power, state.Capacity)
			local function payback(power, capacity, price)
				local best = 0
				for _, z in ipairs(Config.Zones) do
					if unlocked(z) then for _, o in ipairs(z.Ores) do best = math.max(best, oreRate(o, power, capacity)) end end
				end
				return best > now * 1.001 and price / (best - now) or math.huge
			end
			local bestTime = 900
			toolPick = nil
			for _, t in ipairs(tools) do
				if t.def.Power > state.ToolPower and t.def.Price <= credits and (not t.def.Planet or state.Zones[t.def.Planet]) then
					local time = payback(state.Power * t.def.Power / toolNow(), state.Capacity, t.def.Price)
					if time < bestTime then bestTime, toolPick = time, t end
				end
			end
			-- Sem retorno em Créditos, mas o guardião ainda é forte demais: compra poder.
			local guard = guardianAhead()
			if not toolPick and guard and not strongEnough(guardianOf[guard]) then toolPick = bestTool(credits) end
			-- Parou de descer: poder também vence andar, mesmo sem render mais Créditos.
			if not toolPick and lastDive and lastDive.gained == 0 then toolPick = bestTool(credits * 0.5) end
			local candidate = bestPack(credits - (toolPick and toolPick.def.Price or 0))
			if candidate and payback(state.Power, state.Capacity * candidate.Capacity / Config.Backpacks[currentPack()].Capacity, candidate.Price) < 900 then packPick = candidate end
		elseif kind == "Mochileiro" then
			packPick = bestPack(budget)
			toolPick = bestTool(budget - (packPick and packPick.Price or 0))
		elseif kind == "Econômico" then
			toolPick = tool and tool.def.Price <= budget and tool or nil
			packPick = pack and pack.Price <= budget - (toolPick and toolPick.def.Price or 0) and pack or nil
		elseif kind == "Distraído" then
			if rng:NextNumber() < 0.5 then toolPick = nil end
			if rng:NextNumber() < 0.6 then packPick = bestPack(budget - (toolPick and toolPick.def.Price or 0)) end
		else
			packPick = bestPack(budget - (toolPick and toolPick.def.Price or 0))
			-- Ferramenteiro e apressado só trocam de mochila quando ela atrapalha.
			if kind == "Ferramenteiro" or kind == "Apressado" then
				local ore = Config.Ores[pickOre()]
				if state.Capacity // ore.Weight > 60 then packPick = nil end
			end
		end
		-- Ir à loja custa tempo: só vale por um ganho visível (ou no começo do jogo).
		local gain = (toolPick and toolPick.def.Power / toolNow() or 1) * (packPick and packPick.Capacity / Config.Backpacks[currentPack()].Capacity or 1)
		if (toolPick or packPick) and gain >= p.minGain then
			visitShop()
			if toolPick then buyTool(toolPick) end
			if packPick and state.Credits >= packPick.Price then buyPack(packPick) end
			return true
		end
		-- Nada maior cabe no bolso: reforça a ferramenta, se o cartão da tela mandar e a
		-- próxima ferramenta ainda estiver longe. Na missão, reforça assim que puder.
		local forge, mission = state.ReinforceCost, Config.Missions[state.MissionIndex]
		if forge and (mission and mission.Kind == "Reinforce" and forge <= credits
			or forge <= budget and (not tool or tool.def.Price - credits > forge * 1.5) and clock() - lastBuy > 60) then
			reinforce()
			return true
		end
		local egg = wantedEgg(kind == "Colecionador" and credits * 0.8 or budget * 0.45)
		if egg then
			openEggs(egg, kind == "Colecionador" and 5 or 2)
			return true
		end
		-- Renascedor: troca o equipamento por bônus permanente quando o custo é pequeno
		-- perto do que já ganhou, até o número de vezes do perfil.
		if state.Rebirths < p.rebirths and credits >= state.RebirthCost and state.Zones.West then
			menu(1.5)
			local before = state.Rebirths
			act("Rebirth")
			if state.Rebirths > before then note("renasceu", tostring(state.Rebirths)) lastBuy = clock() return true end
		end
		return false
	end

	-- Próxima compra que ainda não cabe no bolso: a meta que decide a hora de vender.
	local function nextGoal()
		local best = math.huge
		local function consider(price) if price > state.Credits and price < best then best = price end end
		for _, tool in ipairs(tools) do
			if tool.def.Power >= state.ToolPower * p.minGain and (not tool.def.Planet or state.Zones[tool.def.Planet]) then consider(tool.def.Price) end
		end
		for index = currentPack() + 1, #Config.Backpacks do
			local pack = Config.Backpacks[index]
			if (not pack.Planet or state.Zones[pack.Planet]) and p.kind ~= "Ferramenteiro" then consider(pack.Price) end
		end
		local zone = nextZone()
		if zone then consider(zone.Price) end
		return best
	end

	-- Missões que pedem ir a algum lugar.
	local guardSince = {}
	local function doMission()
		local mission = Config.Missions[state.MissionIndex]
		if not mission then return end
		local tries = 0
		while tries < 5 and wantsDive() do
			tries += 1
			dive()
			lightStars()
			if finished() then return end
		end
		mission = Config.Missions[state.MissionIndex]
		-- Guardião: enfrenta quando a missão pede ou quando a próxima licença está perto.
		-- Fraco demais, espera ficar mais forte; depois de uns doze minutos, tenta assim mesmo.
		local guard = guardianAhead()
		if guard then
			guardSince[guard] = guardSince[guard] or clock()
			if strongEnough(guardianOf[guard]) or clock() - guardSince[guard] > 720 / p.brave then
				guardSince[guard] = clock()
				fightGuardian(guard)
				return
			end
		end
		if (mission.Kind == "Hatch" or mission.Kind == "Fuse") and rng:NextNumber() < p.attention then
			for index = #eggs, 1, -1 do
				local egg = eggs[index]
				local open = not egg.Zone or state.Zones[egg.Zone]
				local wanted = mission.Kind == "Hatch" and egg.Id == mission.Target
				if mission.Kind == "Fuse" and open and egg.Ship ~= "PetShopBig" then
					for _, entry in ipairs(egg.Odds) do
						if state.OwnedPets[entry[1]] and (state.PetLevels[entry[1]] or 0) < #Config.PetFusion.Levels and entry[2] >= 15 then wanted = true end
					end
				end
				if open and wanted and state.Credits >= egg.Price * 3 then openEggs(egg, 1, true) return end
			end
			return
		end
		if mission.Kind == "Pet" and state.OwnedPets[mission.Target] then
			-- Tem o Gato guardado: precisa equipar para a missão andar.
			if rng:NextNumber() < p.attention then
				menu(1)
				if #state.EquippedPets >= state.PetSlots then
					act("UnequipPet", state.EquippedPets[#state.EquippedPets])
					spend("menu", 0.8)
				end
				act("EquipPet", mission.Target)
				spend("menu", 0.8)
				act("EquipBestPets")
			end
		elseif mission.Kind == "Pet" and state.Credits >= eggs[1].Price and rng:NextNumber() < p.attention then
			openEggs(eggs[1], 1)
		elseif mission.Kind == "Transmitter" and state.Level >= Config.Progression.CaveLevel and rng:NextNumber() < p.attention then
			if travel("TerraNova") then
				walk(transmitter.Position, 7)
				spend("menu", 1.2)
				Sim.fire(transmitter.ActivateTransmitter.Triggered, player)
			end
		end
	end

	bot.co = task.spawn(function()
		task.wait(1.5)
		t0 = Sim.now
		Sim.fireServer(STATE, player)
		while not state do task.wait(1) Sim.fireServer(STATE, player) end
		spend("parado", p.intro) -- cena de entrada e olhar o mapa
		if state.DailyAvailable then menu(1) act("ClaimDaily") end
		while not finished() do
			doMission()
			if state.AutoSellUnlocked and p.auto and not state.AutoSell then menu(0.6) act("SetAutoSell", true) end
			local tries = 0
			while tries < 6 and shopping() do tries += 1 end
			if state.Fragments >= 3 then buyPerks() end
			lightStars()
			fusePets()
			expeditions()
			target.price = nextGoal()
			local ore = pickOre()
			local hits = hitsFor(ore, state.Power)
			bot.hitsSum += hits
			bot.rounds = (bot.rounds or 0) + 1
			if hits > (bot.worstHits or 0) then bot.worstHits, bot.worstOre = hits, Config.Ores[ore].Name end
			mineUntilFull(ore)
			if finished() then break end
			if state.Full or not state.AutoSell or bagPays() then sell(ore) end
			if rng:NextNumber() < p.wander then spend("parado", rng:NextNumber(10, 45)) end
		end
		note("fim", "zerou")
		bot.finish = state.PlaySeconds
		bot.done = true
		running -= 1
		Sim.removePlayer(player)
	end)
	bot.snapshot = function() return state end
	running += 1
	return bot
end

local list = {}
for _, p in ipairs(BOTS) do table.insert(list, newBot(p)) end
Sim.events(LIMITE, function() return running == 0 end)

-- ---------- Resultado ----------
local json = game:GetService("HttpService")
for _, bot in ipairs(list) do
	local s = bot.snapshot()
	local owned, secret, equipped = 0, {}, {}
	for id in pairs(s.OwnedPets) do owned += 1 if petById[id].Rarity == "Secreto" then table.insert(secret, petById[id].Name) end end
	for _, id in ipairs(s.EquippedPets) do table.insert(equipped, petById[id].Name) end
	print("BOT\t" .. json:JSONEncode({ name = bot.name, kind = bot.kind, finish = bot.finish or 0, clicks = bot.clicks, blocked = bot.blocked,
		time = bot.time, journal = bot.journal, denied = bot.denied, zones = bot.zones, missions = bot.missions, eggs = bot.eggs, dupes = bot.dupes,
		eggCredits = bot.eggCredits, trips = bot.trips, levelWait = bot.levelWait, droughts = bot.droughts, rounds = bot.rounds, hitsSum = bot.hitsSum,
		oresMined = bot.oresMined, meteors = bot.meteors, meteorsFailed = bot.meteorsFailed, autoSales = bot.autoSales, fights = bot.fights, quiet = bot.quiet, fusions = bot.fusions, fused = bot.fused, firstFusion = bot.firstFusion or 0, reinforced = bot.reinforced or 0, shards = bot.shards, dives = bot.dives, sky = bot.sky, petTrips = bot.tripsPets, cards = bot.cards, pitBest = s.PitBest, cores = s.Cores, crackHits = bot.crackHits, struck = bot.struck, relics = s.Relics, relicBonus = s.RelicBonus, worstHits = bot.worstHits or 0, tooHard = bot.tooHard or 0, eggTrips = bot.eggTrips or 0, eggTripTime = bot.eggTripTime or 0, eggWorlds = bot.eggWorlds or 0, eggShips = bot.eggShips,
		worstOre = bot.worstOre or "", level = s.Level, lifetime = s.LifetimeCredits, rebirths = s.Rebirths, power = s.Power, petBonus = s.PetBonus,
		pets = owned, secret = secret, equipped = equipped, tool = s.ToolName, pack = s.BackpackName, mission = s.MissionIndex, fragments = s.Fragments,
		playSeconds = s.PlaySeconds or 0 }))
end
for name, store in pairs(Sim.stores) do
	if store.ordered then print("RANK\t" .. json:JSONEncode({ store = name, values = store.values })) end
end
