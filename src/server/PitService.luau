-- Buraco Sem Fundo no servidor: leva o jogador ao elevador só dele, cria as pedras de
-- cada andar, confere golpes e escolhas e paga o tesouro. As regras ficam em PitRun.
-- O cliente só pede ("Enter", "Daily", "Pick", "Reroll", "Leave") e desenha o que recebe.
-- "Daily" é o desafio do dia: mesma descida e mesma força para todos (shared/PitDaily),
-- sem Núcleos, Créditos nem recorde; paga em Selos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))
local InventoryModel = require(script.Parent:WaitForChild("InventoryModel"))
local PitRun = require(script.Parent:WaitForChild("PitRun"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local PitDaily = require(ReplicatedStorage.Shared:WaitForChild("PitDaily"))

local Service = {}
local settings = Config.Pit
local STEP = 0.1
local PROMPT_RANGE = 14
local ENTER_RANGE = 24 -- alcance do pedido de descida a partir da entrada
local RADIUS = 15 -- parede invisível em volta do elevador
-- Cada descida acontece num poço próprio, longe de todos os mundos.
local BASE, SPACING = Vector3.new(0, 600, 6000), 220

local remote = Instance.new("RemoteEvent")
remote.Name = "PitRequest"
remote.Parent = ReplicatedStorage
local folder = Instance.new("Folder")
folder.Name = "PitShafts"

local digs = {} -- [Player] = { Run, Rules, Slot, Center, Model, Rocks, World, Day, Try, Session }
local targets = {} -- [peça] = { Player, Rock, Spot }
local slots = {}
local lastRequest = {}
local entrances = {} -- [mundo] = Model Pit
local started = false

local function rootOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and root or nil
end

local function part(name, size, cframe, parent)
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Anchored = true
	piece.Size = size
	piece.CFrame = cframe
	piece.CanTouch = false
	piece.CastShadow = false
	piece.Transparency = 1 -- o poço, o elevador e as pedras são desenhados pelo cliente
	piece.Parent = parent
	return piece
end

local function buildShaft(slot)
	local center = BASE + Vector3.new((slot - 1) * SPACING, 0, 0)
	local model = Instance.new("Model")
	model.Name = "Shaft" .. slot
	model:SetAttribute("Slot", slot)
	part("Lift", Vector3.new(RADIUS * 2 + 4, 2, RADIUS * 2 + 4), CFrame.new(center - Vector3.new(0, 1, 0)), model)
	for index = 1, 12 do
		local turn = CFrame.new(center + Vector3.new(0, 20, 0)) * CFrame.Angles(0, index / 12 * math.pi * 2, 0) * CFrame.new(0, 0, -RADIUS - 1)
		part("Wall" .. index, Vector3.new(9, 44, 2), turn, model).CanQuery = false -- não barra o raio do mouse
	end
	model.Parent = folder
	return model, center
end

-- ---------- Pedras do andar ----------
-- Posição de cada pedra em relação ao centro do elevador; o jogador chega olhando para -Z.
local function around(degrees, distance)
	return Vector3.new(math.sin(math.rad(degrees)) * distance, 0, -math.cos(math.rad(degrees)) * distance)
end
local LAYOUT = {
	Normal = { Size = Vector3.new(5, 5, 5), Places = { around(-52, 9), around(0, 9.5), around(52, 9) } },
	Cave = { Size = Vector3.new(5, 5, 5), Places = { around(-52, 9), around(0, 9.5), around(52, 9) } },
	Swarm = { Size = Vector3.new(3.4, 3.4, 3.4), Places = { around(-80, 9), around(-48, 9), around(-16, 9.5), around(16, 9.5), around(48, 9), around(80, 9) } },
	Vault = { Size = Vector3.new(5, 4.4, 4.4), Places = { around(-28, 9), around(28, 9) } },
	Big = { Size = Vector3.new(4, 8, 6), Places = { Vector3.new(0, 0, -9) } },
	Boss = { Size = Vector3.new(5, 12, 8), Places = { Vector3.new(0, 0, -9) } },
	Queue = { Size = Vector3.new(4.4, 4.4, 4.4), Places = { around(-66, 9), around(-22, 9.5), around(22, 9.5), around(66, 9) } },
	Jelly = { Size = Vector3.new(5.4, 5, 5), Places = { around(-36, 9), around(36, 9) } },
	Nap = { Size = Vector3.new(5, 5, 5), Places = { around(-52, 9), around(0, 9.5), around(52, 9) } },
}
local JELLY_HALF, JELLY_TURN = Vector3.new(3.4, 3.2, 3.4), 21 -- metades de gelatina: tamanho e graus para cada lado

local function clearRocks(dig)
	for piece in pairs(dig.Rocks) do
		targets[piece] = nil
		piece:Destroy()
	end
	dig.Rocks = {}
end

local function addRock(player, dig, index)
	local run = dig.Run
	local layout, rock = LAYOUT[run.Kind], run.Rocks[index]
	local size, place = layout.Size, layout.Places[index]
	if rock.Small then
		-- Metade de gelatina: ao lado do lugar onde estava a pedra inteira.
		local parent = layout.Places[rock.Parent]
		size = JELLY_HALF
		place = CFrame.Angles(0, math.rad(-JELLY_TURN * rock.Side), 0) * parent
	end
	local spots = settings.Kinds[run.Kind].Spots or 1
	for spot = 1, spots do
		-- Pedra grande = vários pedaços lado a lado; um deles é o ponto fraco.
		local offset = Vector3.new((spot - (spots + 1) / 2) * size.X, size.Y / 2, 0)
		local piece = part("Rock" .. index .. "_" .. spot, size, CFrame.new(dig.Center + place + offset), nil)
		piece:SetAttribute("PitRock", index)
		piece:SetAttribute("PitSpot", rock.Spot and spot or nil)
		piece:SetAttribute("PitTurn", rock.Turn)
		piece:SetAttribute("PitKind", run.Kind)
		piece:SetAttribute("PitFloor", run.Depth)
		piece:SetAttribute("PitOwner", player.UserId)
		piece:SetAttribute("Mineable", true)
		piece:SetAttribute("Life", rock.Life)
		piece:SetAttribute("MaxLife", rock.Max)
		piece:SetAttribute("Hot", run:IsHot(index, spot) or nil)
		dig.Rocks[piece] = { Rock = index, Spot = rock.Spot and spot or nil }
		targets[piece] = { Player = player, Rock = index, Spot = rock.Spot and spot or nil }
		piece.Parent = dig.Model
	end
end

local function buildRocks(player, dig)
	clearRocks(dig)
	for index in ipairs(dig.Run.Rocks) do addRock(player, dig, index) end
end

local function refreshRocks(dig)
	for piece, info in pairs(dig.Rocks) do
		local rock = dig.Run.Rocks[info.Rock]
		if not rock or rock.Life <= 0 then
			targets[piece] = nil
			dig.Rocks[piece] = nil
			piece:Destroy()
		else
			piece:SetAttribute("Life", rock.Life)
			piece:SetAttribute("Hot", dig.Run:IsHot(info.Rock, info.Spot) or nil)
			piece:SetAttribute("Asleep", rock.Asleep)
		end
	end
end

-- ---------- Descida ----------

-- No desafio do dia a força é a mesma para todo mundo.
local function powerOf(player, dig)
	return dig.Day and settings.Daily.Power or Inventory.GetPitPower(player)
end

local function send(player, kind, extra)
	local dig = digs[player]
	local message = extra or {}
	message.Kind = kind
	if dig then
		message.View = dig.Run:View(workspace:GetServerTimeNow())
		message.View.Credits = Inventory.GetInventory(player):PitCredits(dig.Run.Ores) -- quanto o tesouro vale agora
		message.View.Power = powerOf(player, dig) * dig.Run:Force() * dig.Run:Lesson() -- só para a tela contar os golpes que faltam
		message.View.Day, message.View.Try = dig.Day, dig.Try -- só no desafio do dia
	end
	remote:FireClient(player, message)
end

local function entranceNear(player, root)
	local world = player:GetAttribute("CurrentPlanet")
	local model = entrances[world]
	local lever = model and model:FindFirstChild("Lever")
	if lever and (root.Position - lever.Position).Magnitude <= ENTER_RANGE then return world, model end
	return nil
end

local function giveBack(player, dig)
	local model = entrances[dig.World]
	local spot = model and model:FindFirstChild("Return")
	local lever = model and model:FindFirstChild("Lever")
	local root = rootOf(player)
	if not root or not spot then return end
	root.AssemblyLinearVelocity = Vector3.zero
	local at = spot.Position + Vector3.new(0, 3.2, 0)
	player.Character:PivotTo(lever and CFrame.lookAt(at, Vector3.new(lever.Position.X, at.Y, lever.Position.Z)) or CFrame.new(at))
end

-- Fecha a descida: paga, devolve à superfície e mostra o resultado.
local function close(player, stay)
	local dig = digs[player]
	if not dig then return end
	local run = dig.Run
	digs[player] = nil
	clearRocks(dig)
	dig.Model:Destroy()
	slots[dig.Slot] = nil
	player:SetAttribute("PitDepth", nil)
	player:SetAttribute("StunnedUntil", nil)
	if dig.Day then
		local score = run:Score()
		Telemetry.Daily(player, score, PitDaily.twist(Config, dig.Day).Name, dig.Try)
		local daily = Inventory.FinishDaily(player, dig.Day, score)
		if stay then return end
		giveBack(player, dig)
		remote:FireClient(player, { Kind = "over", Result = run.Result, Daily = daily, Day = dig.Day, Cleared = run.Cleared, Cards = run.Cards })
		return
	end
	Telemetry.DiveOver(player, run.Result, run.Cleared, run.Depth, stay)
	local lost = run.Result == "timeout" and run:Unbeaten()
	if lost then Telemetry.Boss(player, run.Depth, false) end
	local lesson = lost and Inventory.LearnPit(player) or nil
	local cores, ores = run:Haul()
	local prize = Inventory.FinishPit(player, cores, ores, run.Cleared, run.Record)
	if stay then return end
	giveBack(player, dig)
	remote:FireClient(player, { Kind = "over", Result = run.Result, Prize = prize, Cleared = run.Cleared, Record = run.Record,
		Depth = run.Start + run.Cleared, Best = run.Best, Kept = run.Kept, Cards = run.Cards, Lesson = lesson })
end

local function apply(player, events)
	local dig = digs[player]
	if not dig then return end
	local run = dig.Run
	for _, event in ipairs(events) do
		if event.Kind == "cleared" then
			if event.New and not dig.Day then
				if event.Boss then Telemetry.Boss(player, event.Depth, true) end
				Inventory.ReachDepth(player, run.Best)
			end
			send(player, "cleared", { Depth = event.Depth, Cores = event.Cores, New = event.New, Boss = event.Boss, Floor = event.Floor })
		elseif event.Kind == "floor" then
			buildRocks(player, dig)
			player:SetAttribute("PitDepth", run.Depth)
			send(player, "floor")
		elseif event.Kind == "split" then
			for _, index in ipairs(event.Into) do addRock(player, dig, index) end
			send(player, "split", { Rock = event.Rock, Depth = event.Depth })
		elseif event.Kind == "stop" then
			clearRocks(dig)
			if dig.Session then Telemetry.DiveStop(player, dig.Session, run.Cleared, dig.Rules.Stop) end
			send(player, "stop")
		elseif event.Kind == "struck" then
			player:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + settings.Cave.Stun)
			send(player, "struck", { Stun = settings.Cave.Stun })
		elseif event.Kind == "over" then
			close(player)
			return
		else
			-- land, warn, broken, splash, friend, wind, snore
			local extra = table.clone(event)
			extra.Kind = nil
			send(player, event.Kind, extra)
		end
	end
	refreshRocks(dig)
end

-- daily = true: desafio do dia.
function Service.Enter(player, daily)
	if digs[player] then return end
	local inventory = Inventory.GetInventory(player)
	local root = rootOf(player)
	if not inventory or not root then return end
	local world = entranceNear(player, root)
	if not world then
		Inventory.Publish(player, "Chegue perto do elevador do " .. settings.Name .. ".", "warning")
		return
	end
	if not inventory:IsZoneUnlocked(settings.Zone) then
		Inventory.Publish(player, "O elevador só liga depois que você liberar as Minas do Leste.", "warning")
		return
	end
	local rules, options = settings, nil
	local day = daily and Inventory.StartDaily(player)
	if day then
		rules = PitDaily.rules(Config, day)
		options = { Start = 0, Best = inventory.daily.Best // 100, Cards = PitDaily.twist(Config, day).Cards,
			PowerAt = function(depth) return PitDaily.powerAt(Config, depth) end, Dice = function(what, depth) return PitDaily.dice(day, what, depth) end }
	elseif daily then
		Inventory.Publish(player, "Suas tentativas de hoje acabaram. Amanhã tem desafio novo!", "warning")
		return
	else
		options = { Start = inventory:PitStart(), Best = inventory.pitBest, Perks = inventory:PitPerks(), Lesson = inventory:PitLesson(),
			PowerAt = function(depth) return InventoryModel.PitPowerAt(Config, depth) end }
	end
	local slot = 1
	while slots[slot] do slot += 1 end
	slots[slot] = player
	local model, center = buildShaft(slot)
	local run = PitRun.new(rules, options, workspace:GetServerTimeNow())
	local dig = { Run = run, Rules = rules, Slot = slot, Center = center, Model = model, Rocks = {}, World = world, Day = day or nil, Try = day and inventory.daily.Tries or nil }
	if not day then dig.Session = Telemetry.DiveStarted(player, run.Start, run.Best, world) end
	digs[player] = dig
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid.Sit then humanoid.Sit = false end
	root.AssemblyLinearVelocity = Vector3.zero
	player.Character:PivotTo(CFrame.new(center + Vector3.new(0, 3.2, 2)))
	player:SetAttribute("PitDepth", run.Depth)
	if run.Phase == "fall" then buildRocks(player, dig) end
	send(player, "enter", { Center = center, World = world })
	if run.Phase == "stop" then send(player, "stop") end
end

function Service.IsDigging(player)
	return digs[player] ~= nil
end

function Service.IsTarget(target)
	return targets[target] ~= nil
end

local REFUSED = {
	fall = "Segure firme: o elevador está descendo.",
	stop = "Escolha uma carta ou suba com o tesouro.",
	stunned = "Você está tonto. Fuja da próxima sombra!",
	broken = "Essa pedra já era.",
	turn = "Ainda não é a vez dela! Siga os números.",
	over = "Esta descida já acabou.",
}

-- Golpe já com ritmo e personagem validados por Mining.server. Aqui: dono, alcance e regras.
function Service.Hit(player, target, root)
	local entry = targets[target]
	local dig = digs[player]
	if not entry or entry.Player ~= player or not dig then return { Message = REFUSED.over } end
	if (root.Position - target.Position).Magnitude > Config.Reach + target.Size.X / 2 then
		return { Message = "Chegue mais perto da pedra." }
	end
	local kind = settings.Kinds[dig.Run.Kind] -- antes do golpe: ele pode vencer o andar e trocar o tipo
	local result, events = dig.Run:Hit(entry.Rock, entry.Spot, powerOf(player, dig), workspace:GetServerTimeNow())
	if result.Refused then return { Message = REFUSED[result.Refused] } end
	local reply = { Target = target, Pit = true, Name = kind.Name, Rock = entry.Rock, Spot = result.Spot, Critical = result.Critical or result.Echo, SixSeven = result.SixSeven,
		Damage = math.round(result.Damage * 100) / 100, Remaining = result.Remaining, Maximum = result.Maximum,
		Message = result.SixSeven and "GOLPE 67!" or result.Echo and "Eco! Golpe triplo." or result.Critical and "Na mosca! Golpe triplo."
			or result.Spot and "Ponto fraco: dano em dobro!" or kind.Hint }
	apply(player, events)
	return reply
end

-- Tira o jogador do buraco sem devolvê-lo à superfície (saiu do jogo).
function Service.Forget(player)
	local dig = digs[player]
	if dig then
		dig.Run:Leave()
		close(player, true)
	end
	lastRequest[player] = nil
end

local function request(player, action, argument)
	if typeof(action) ~= "string" or not Inventory.IsReady(player) then return end
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < 0.25 then return end
	lastRequest[player] = now
	if action == "Enter" or action == "Daily" then
		Service.Enter(player, action == "Daily")
		return
	end
	local dig = digs[player]
	if not dig then return end
	if action == "Pick" then
		if argument ~= "Deal" and typeof(argument) ~= "number" then return end
		local picked = dig.Run:Pick(argument, workspace:GetServerTimeNow())
		if not picked then return end
		buildRocks(player, dig)
		player:SetAttribute("PitDepth", dig.Run.Depth)
		if not dig.Day and dig.Run.Best > Inventory.GetInventory(player).pitBest then Inventory.ReachDepth(player, dig.Run.Best) end -- Elevador Expresso
		send(player, "floor", { Picked = picked })
	elseif action == "Reroll" then
		if dig.Run:Reroll() then send(player, "stop") end
	elseif action == "Leave" then
		apply(player, dig.Run:Leave())
	end
end

local function setupEntrance(world, model)
	local pit = model:WaitForChild("Pit", 30)
	local lever = pit and pit:WaitForChild("Lever", 30)
	if not lever then
		warn("[Buraco] " .. world .. ": entrada ausente no mapa; não dá para descer por aqui.")
		return
	end
	entrances[world] = pit
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenPit"
	prompt.ActionText = "Olhar lá embaixo"
	prompt.ObjectText = settings.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = PROMPT_RANGE
	prompt.RequiresLineOfSight = false
	prompt.Parent = lever
end

local function tick(player, dig)
	local root = rootOf(player)
	local offset = root and root.Position - dig.Center
	if not offset or math.abs(offset.X) > SPACING / 2 or math.abs(offset.Z) > SPACING / 2 or offset.Y < -20 then
		-- Renasceu ou saiu do poço de algum jeito: a descida acaba aqui.
		apply(player, dig.Run:Leave())
	else
		apply(player, dig.Run:Step(workspace:GetServerTimeNow(), powerOf(player, dig), { X = offset.X, Z = offset.Z }))
	end
end

function Service.Start()
	if started then return end
	started = true
	folder.Parent = workspace
	remote.OnServerEvent:Connect(request)
	Inventory.BeforeLeave = Service.Forget -- o tesouro entra no salvamento de quem sai no meio
	task.spawn(function() setupEntrance("TerraNova", workspace:WaitForChild("TerraNova")) end)
	task.spawn(function()
		local planets = workspace:WaitForChild("Planets")
		for _, planet in ipairs(Config.Planets) do
			if planet.Id ~= "TerraNova" then
				task.spawn(function()
					local model = planets:WaitForChild(planet.Id, 60)
					if model then setupEntrance(planet.Id, model) end
				end)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(STEP)
			-- Cada descida na sua thread: um erro em uma aparece no Output e não para o relógio das outras.
			for player, dig in pairs(table.clone(digs)) do task.spawn(tick, player, dig) end
		end
	end)
end

return Service
