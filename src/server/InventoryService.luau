-- Serviço de inventário, economia e progressão (autoridade do servidor).
-- Carrega/salva via DataService, publica o estado ao cliente, mantém os
-- leaderstats e o ranking, e valida toda ação pedida pelo cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Monetization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monetization"))
local PetShips = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetShips"))
local InventoryModel = require(script.Parent:WaitForChild("InventoryModel"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local RankingService = require(script.Parent:WaitForChild("RankingService"))

local Service = {}
local inventories = {} -- só jogadores com dados já carregados
-- Disparado (player, inventory) quando o perfil termina de carregar.
local loadedEvent = Instance.new("BindableEvent")
Service.PlayerLoaded = loadedEvent.Event
local lastSnapshot = {}
local lastPetChange = {}
local lastSale = {}
local lastBackpack = {}
local lastRebirth = {}
local lastTransmitter = {}
local lastSettings = {}
local lastHatch = {}
local lastDaily = {}
local lastZone = {}
local lastTravel = {} -- última viagem concluída (Config.TravelCooldown)
local lastTravelRequest = {} -- freio de pedidos repetidos (mensagens)
local hatchRandom = Random.new() -- sorteio dos ovos só no servidor
local goldRandom = Random.new() -- sorteio dos veios dourados
local initialized = false
local remote
local shopFloor
-- Terminais de loja dos planetas (Workspace.Planets.<Id>.ShopTerminal), registrados
-- quando os modelos aparecem. Compras valem perto da Loja Orion ou de um deles.
local planetShops = {}
local PLANET_SHOP_RANGE = 16
local ORION_SHOP_RANGE = 45

local AUTOSAVE_INTERVAL = 120

local function getInventory(player)
	return inventories[player]
end

function Service.IsReady(player)
	return inventories[player] ~= nil
end

-- Usado pelos serviços de áreas e monetização (sempre no servidor).
function Service.GetInventory(player)
	return inventories[player]
end

-- ---------- Leaderstats (lista de jogadores do Roblox) ----------
local function updateLeaderstats(player, inventory)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		for _, spec in ipairs({ { "Créditos", "IntValue" }, { "Nível", "IntValue" }, { "Renasc.", "IntValue" } }) do
			local value = Instance.new(spec[2])
			value.Name = spec[1]
			value.Parent = stats
		end
		stats.Parent = player
	end
	stats["Créditos"].Value = math.min(inventory.credits, 9e18) -- IntValue guarda 64 bits
	stats["Nível"].Value = (inventory:GetLevel())
	stats["Renasc."].Value = inventory.rebirths
end

-- ---------- Analytics do Roblox (painel Creator Hub) ----------
-- Funil do tutorial e fluxo de Créditos. Nunca interfere no jogo (pcall).
local function analytics(callback)
	task.spawn(pcall, callback)
end

local function logFunnel(player, step, name)
	analytics(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

local function logCredits(player, flow, amount, balance, transaction, sku)
	if amount <= 0 then return end
	analytics(function()
		AnalyticsService:LogEconomyEvent(player, flow, "Creditos", amount, balance, transaction, sku)
	end)
end

-- Missões concluídas: passo do funil e Créditos ganhos de recompensa.
local function logMissions(player, inventory, missions)
	if not missions then return end
	for _, mission in ipairs(missions) do
		if mission.Contract then
			logCredits(player, Enum.AnalyticsEconomyFlowType.Source, mission.Credits, inventory.credits,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "Contract_" .. mission.Kind)
		else
			local index = table.find(Config.Missions, mission) or 0
			if index > 0 then
				logFunnel(player, index + 1, "Missão " .. index .. ": " .. mission.Title)
			end
			logCredits(player, Enum.AnalyticsEconomyFlowType.Source, mission.Credits, inventory.credits,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "Mission_" .. mission.Id)
		end
	end
end

-- Dia UTC atual (prêmio diário). Declarado antes de publish, que o usa.
local function today()
	return os.time() // 86400
end

-- Tone é só apresentação: indica ao cliente a cor e o ícone da notificação
-- (success, error, warning, sale, power, pickup). Não carrega regras.
-- extra: { LevelUp = n, Missions = { ... } } para celebrações no cliente.
local publish
function publish(player, message, tone, extra)
	local inventory = getInventory(player)
	if not inventory then return end
	local snapshot = inventory:Snapshot()
	-- Atributos replicados só para apresentação: todos os clientes desenham ferramenta e pet.
	if player:GetAttribute("EquippedTool") ~= snapshot.ToolId then
		player:SetAttribute("EquippedTool", snapshot.ToolId)
	end
	if player:GetAttribute("ToolLevel") ~= snapshot.ToolLevel then
		player:SetAttribute("ToolLevel", snapshot.ToolLevel)
	end
	if player:GetAttribute("EquippedPet") ~= snapshot.EquippedPet then
		player:SetAttribute("EquippedPet", snapshot.EquippedPet)
	end
	local petList = table.concat(snapshot.EquippedPets, ",")
	if player:GetAttribute("EquippedPets") ~= petList then
		player:SetAttribute("EquippedPets", petList)
	end
	-- Nível de fusão de cada pet equipado, na mesma ordem: todos veem o pet de Ouro.
	local levels = {}
	for index, id in ipairs(snapshot.EquippedPets) do levels[index] = tostring(snapshot.PetLevels[id] or 0) end
	local levelList = table.concat(levels, ",")
	if player:GetAttribute("PetLevels") ~= levelList then
		player:SetAttribute("PetLevels", levelList)
	end
	-- Áreas liberadas (o cliente usa para abrir as barreiras localmente;
	-- o servidor continua validando mineração e posição).
	local zoneList = {}
	for id in pairs(snapshot.Zones) do table.insert(zoneList, id) end
	table.sort(zoneList)
	local zoneText = table.concat(zoneList, ",")
	if player:GetAttribute("UnlockedZones") ~= zoneText then
		player:SetAttribute("UnlockedZones", zoneText)
	end
	-- Recorde do Buraco (bandeiras e placas) e cachecol da Vó: todos os clientes veem.
	if player:GetAttribute("PitBest") ~= snapshot.PitBest then
		player:SetAttribute("PitBest", snapshot.PitBest)
	end
	if player:GetAttribute("Scarf") ~= snapshot.Scarf then
		player:SetAttribute("Scarf", snapshot.Scarf)
	end
	if player:GetAttribute("Hat") ~= snapshot.Hat then
		player:SetAttribute("Hat", snapshot.Hat)
	end
	player:SetAttribute("VIP", snapshot.Passes.VIP == true)
	player:SetAttribute("NebulaTrail", snapshot.Passes.NebulaTrail == true and snapshot.Settings.GalaxyHideTrail ~= true)
	if player:GetAttribute("EquippedBackpack") ~= snapshot.BackpackId then
		player:SetAttribute("EquippedBackpack", snapshot.BackpackId)
	end
	snapshot.Message = message
	snapshot.Tone = tone
	if extra then
		logMissions(player, inventory, extra.Missions)
		snapshot.LevelUp = extra.LevelUp
		snapshot.Hatches = extra.Hatches
		snapshot.Fusion = extra.Fusion -- fusão feita agora: { PetId, Level, Equipped }
		snapshot.Relic = extra.Relic -- guardião vencido agora: a HUD mostra a relíquia
		if extra.Missions and #extra.Missions > 0 then
			local list = {}
			for _, mission in ipairs(extra.Missions) do
				table.insert(list, { Title = mission.Title, Credits = mission.Credits, Fragments = mission.Fragments,
					Contract = mission.Contract == true })
			end
			snapshot.CompletedMissions = list
		end
	end
	snapshot.SaveMode = DataService.IsAvailable() and "cloud" or "memory"
	snapshot.ServerDay = today()
	snapshot.ServerTime = os.time()
	snapshot.DailyAvailable = inventory:DailyAvailable(today())
	if snapshot.Daily.Day ~= today() then snapshot.Daily = { Day = today(), Tries = 0, Best = 0, Stamps = 0 } end
	snapshot.DailyScore = snapshot.Daily.Best
	if extra then
		snapshot.DailyClaim = extra.DailyClaim
		snapshot.StarLit = extra.StarLit -- estrela acesa agora
		snapshot.PotDone = extra.PotDone -- ingrediente entregue agora: { Name, Index, Total, Credits, Hats }
		snapshot.PotCall = extra.PotCall -- a Vó acabou de ligar com um pedido
		snapshot.TripDone = extra.TripDone -- expedição recebida agora: { Pet, Credits, Cores }
		snapshot.GoTo = extra.GoTo -- compra recusada por distância: a HUD acende o caminho
	end
	updateLeaderstats(player, inventory)
	remote:FireClient(player, snapshot)
end

-- Se o minério não cabe e a venda automática está ligada (e liberada),
-- vende tudo pela taxa reduzida antes de continuar minerando.
function Service.CanFit(player, oreType)
	local inventory = getInventory(player)
	if not inventory then return false end
	if not inventory:CanFit(oreType) and inventory:CanAutoSell() then
		local earned, levelUp, missions = inventory:AutoSellAll()
		if earned > 0 then
			logCredits(player, Enum.AnalyticsEconomyFlowType.Source, earned, inventory.credits,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "AutoSale")
			publish(player, "Venda automática: +" .. earned .. " Créditos.", "sale",
				{ LevelUp = levelUp, Missions = missions })
		end
	end
	local fits = inventory:CanFit(oreType)
	-- Trocou para um minério que não cabe: a HUD precisa saber que é hora de vender.
	if not fits and inventory.lastOre ~= oreType then
		inventory.lastOre = oreType
		publish(player)
	end
	return fits
end

Service.Publish = function(player, message, tone, extra)
	publish(player, message, tone, extra)
end

-- O minério pertence a uma área liberada para este jogador?
function Service.CanMine(player, oreType)
	local inventory = getInventory(player)
	return inventory ~= nil and inventory:CanMineOre(oreType)
end

function Service.GetPower(player)
	local inventory = getInventory(player)
	return inventory and inventory:GetMiningPower() or 0
end

-- Dano na rachadura: a última estrela do Porquinho aumenta.
function Service.GetCrackFactor(player)
	local inventory = getInventory(player)
	return Config.Crack.Factor + (inventory and inventory:SkyBonus("Crack") or 0)
end

function Service.Train(player)
	local inventory = getInventory(player)
	if not inventory then return end
	local progressed, gained = inventory:TrainMining()
	if progressed then
		publish(player, gained and "Treino: +1 de poder" or nil, "power")
	end
end

function Service.Add(player, oreType)
	local inventory = getInventory(player)
	if not inventory then return false end
	local success, levelUp, missions, dish = inventory:Mine(oreType)
	if success then
		publish(player, "+1 " .. Config.Ores[oreType].Name, "pickup", { LevelUp = levelUp, Missions = missions, PotDone = dish })
		if dish then
			Telemetry.PotItem(player, dish.Name, dish.Index)
			task.spawn(Service.SaveNow, player)
		end
	end
	return success
end

-- O próximo depósito vem dourado? (sorteio só no servidor)
function Service.RollGold(player)
	local inventory = getInventory(player)
	return inventory ~= nil and inventory:RollGold(goldRandom:NextNumber())
end

local function logReward(player, inventory, credits, name)
	logCredits(player, Enum.AnalyticsEconomyFlowType.Source, credits, inventory.credits,
		Enum.AnalyticsEconomyTransactionType.Gameplay.Name, name)
end

function Service.BreakGold(player, oreType)
	local inventory = getInventory(player)
	if not inventory then return 0 end
	local credits, missions = inventory:BreakGold(oreType)
	logReward(player, inventory, credits, "GoldVein")
	publish(player, "Veio dourado! +" .. credits .. " Créditos.", "sale", { Missions = missions })
	return credits
end

function Service.RewardMeteor(player)
	local inventory = getInventory(player)
	if not inventory then return end
	local credits, fragments, levelUp, missions = inventory:RewardMeteor()
	logReward(player, inventory, credits, "Meteor")
	publish(player, "Meteoro quebrado! +" .. credits .. " Créditos e +" .. fragments .. " Fragmento.", "sale",
		{ LevelUp = levelUp, Missions = missions })
end

-- Quebrou o depósito com a rachadura acesa (só conta para missão).
function Service.BreakCrack(player)
	local inventory = getInventory(player)
	if not inventory then return end
	local missions = inventory:Progress("Crack")
	if #missions > 0 then publish(player, nil, nil, { Missions = missions }) end
end

function Service.RewardGuardian(player, id, perfect)
	local inventory = getInventory(player)
	if not inventory then return end
	local prize, levelUp, missions = inventory:DefeatGuardian(id, perfect)
	if not prize then return end
	logReward(player, inventory, prize.Credits, "Guardian")
	local guardian = InventoryModel.FindGuardian(Config, id)
	local message = guardian.Name .. " vencido! +" .. prize.Credits .. " Créditos"
		.. (prize.Fragments > 0 and " e +" .. prize.Fragments .. " Fragmentos" or "") .. "."
	publish(player, message, "sale", { LevelUp = levelUp, Missions = missions,
		Relic = { Id = id, Credits = prize.Credits, Fragments = prize.Fragments, First = prize.First, Gilded = prize.Gilded } })
	if prize.First or prize.Gilded then task.spawn(Service.SaveNow, player) end
end

-- Derrota para um guardião: o jogador aprende os golpes dele. Devolve o bônus novo.
function Service.LearnGuardian(player, id)
	local inventory = getInventory(player)
	return inventory and inventory:LearnLesson(id) or 0
end

-- Poder contra um guardião: o de mineração mais o que as derrotas ensinaram.
function Service.GetGuardianPower(player, id)
	local inventory = getInventory(player)
	return inventory and inventory:GetMiningPower() * (1 + inventory:LessonBonus(id)) or 0
end

-- ---------- Buraco Sem Fundo ----------

function Service.GetPitPower(player)
	local inventory = getInventory(player)
	return inventory and inventory:PitPower() or 0
end

-- Andar inédito vencido: o recorde vale na hora, mesmo que a descida termine mal.
function Service.ReachDepth(player, depth)
	local inventory = getInventory(player)
	if not inventory then return end
	local before = inventory.pitBest
	local record, missions = inventory:ReachDepth(depth)
	if not record then return end
	Telemetry.Record(player, before, depth)
	publish(player, nil, nil, { Missions = missions, PotCall = before < Config.Pot.From and depth >= Config.Pot.From or nil })
end

-- Desafio do dia: gasta uma tentativa (devolve o dia, ou nil se acabaram) e guarda o resultado.
function Service.StartDaily(player)
	local inventory = getInventory(player)
	local day = today()
	if not inventory or not inventory:StartDaily(day) then return nil end
	publish(player)
	task.spawn(Service.SaveNow, player) -- a tentativa conta mesmo se o jogador cair
	return day
end

function Service.FinishDaily(player, day, score)
	local inventory = getInventory(player)
	local prize = inventory and inventory:FinishDaily(day, score)
	if not prize then return nil end
	publish(player)
	if prize.Record then task.spawn(Service.SaveNow, player) end
	return prize
end

-- Fim da descida. Devolve { Cores, Credits } pagos.
-- Perdeu para um Rochedo ainda não vencido: aprende. Devolve o bônus acumulado.
function Service.LearnPit(player)
	local inventory = getInventory(player)
	return inventory and inventory:LearnPit() or nil
end

function Service.FinishPit(player, cores, ores, floors, record)
	local inventory = getInventory(player)
	if not inventory then return { Cores = 0, Credits = 0 } end
	local prize, levelUp = inventory:FinishPit(cores, ores, floors)
	if prize.Credits > 0 then logReward(player, inventory, prize.Credits, "Pit") end
	publish(player, nil, nil, { LevelUp = levelUp })
	if record then task.spawn(Service.SaveNow, player) end
	return prize
end

-- Estrela pega na Chuva de Estrelas.
function Service.RewardShard(player)
	local inventory = getInventory(player)
	if not inventory then return end
	local credits = inventory:CollectShard()
	logReward(player, inventory, credits, "StarRain")
	publish(player, "Estrela! +" .. credits .. " Créditos.", "pickup")
end

-- Evento de mundo em andamento (nil = nenhum): vale para todos, inclusive quem entrar agora.
local worldEvent
function Service.SetWorldEvent(event)
	worldEvent = event
	for player, inventory in pairs(inventories) do
		inventory.worldEvent = event
		publish(player)
	end
end

local function alive(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return nil end
	return root
end

-- Perto da Loja Orion (piso) ou de algum terminal de loja de planeta?
local function nearShop(position)
	if shopFloor and (position - shopFloor.Position).Magnitude <= ORION_SHOP_RANGE then
		return true
	end
	for terminal in pairs(planetShops) do
		if terminal.Parent and (position - terminal.Position).Magnitude <= PLANET_SHOP_RANGE then
			return true
		end
	end
	return false
end

-- Perto do OVNI que vende este ovo?
local function nearShip(position, egg)
	local terminal = PetShips.terminal(workspace, egg)
	return terminal ~= nil and (position - terminal.Position).Magnitude <= Config.PetShipRange
end

local function createPrompt(parent, name, action, object, distance, hold)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = hold or 0
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- ---------- Salvamento ----------
local saving = {}
local kept = {} -- [jogador] = progresso real guardado durante a conferência no Studio

-- Devolve true quando os dados foram gravados (ou o DataStore está em modo memória).
-- mustRun: espera uma gravação em andamento em vez de pular (saída, recibos).
local function save(player, release, mustRun)
	if saving[player] then
		-- Autosave pode pular; a gravação final (que libera a trava) espera a anterior.
		if not release and not mustRun then return false end
		local deadline = os.clock() + 30
		while saving[player] and os.clock() < deadline do task.wait(0.1) end
		if saving[player] then return false end
	end
	local inventory = getInventory(player)
	if not inventory then return false end
	saving[player] = true
	local ok, result = pcall(DataService.Save, player, kept[player] or inventory:Serialize(), release)
	saving[player] = nil
	task.spawn(function()
		if not kept[player] then RankingService.Submit(player, inventory) end
		if release then RankingService.Forget(player) end
	end)
	return ok and result == true
end

-- Gravação imediata, com resultado (usada para confirmar recibos de compra).
function Service.SaveNow(player)
	return save(player, false, true)
end

-- Ponto da campanha em que o jogador saiu (docs/MEDICAO.md).
local joinedAt = {}
local function logLeave(player)
	local inventory, since = getInventory(player), joinedAt[player]
	joinedAt[player] = nil
	if not inventory or not since then return end
	local index = math.min(inventory.missionIndex, #Config.Missions + 1)
	local mission = Config.Missions[index]
	Telemetry.Left(player, math.round((os.clock() - since) / 6) / 10, player:GetAttribute("CurrentPlanet") or "TerraNova",
		mission and string.format("%02d %s", index, mission.Title) or "Campanha completa",
		player:GetAttribute("PitDepth") and "No Buraco" or "Na superfície")
end

-- ---------- Conferência no Studio (StudioCheck.server.luau) ----------
-- Perfil emprestado: enquanto dura, o que se grava é a cópia do progresso real tirada antes.
function Service.BeginTest(player)
	assert(RunService:IsStudio(), "perfil de teste só existe no Studio")
	local inventory = getInventory(player)
	kept[player] = kept[player] or inventory:Serialize()
	return inventory
end

function Service.IsTesting(player) return kept[player] ~= nil end

function Service.EndTest(player)
	local data = kept[player]
	if not data then return false end
	if player:GetAttribute("PitDepth") then -- o prêmio da descida emprestada cairia no progresso real
		publish(player, "Suba do Buraco antes de voltar ao seu progresso.", "warning")
		return false
	end
	kept[player] = nil
	local inventory = InventoryModel.fromData(Config, data, Monetization)
	inventory.worldEvent = worldEvent
	inventories[player] = inventory
	player:SetAttribute("EquippedPet", inventory.equippedPets[1])
	publish(player, "Seu progresso está de volta.", "info")
	return true
end

local function load(player)
	local ok, data = DataService.Load(player)
	if not player.Parent then
		-- Saiu durante o carregamento: libera a trava sem tocar nos dados.
		if ok then DataService.Release(player) end
		return
	end
	if not ok then
		-- Sem dados confiáveis, não deixamos jogar: evita sobrescrever o progresso salvo.
		player:Kick("Não foi possível carregar seu progresso agora. Tente entrar novamente em instantes.")
		return
	end
	local inventory = InventoryModel.fromData(Config, data, Monetization)
	inventory.worldEvent = worldEvent
	inventories[player] = inventory
	joinedAt[player] = os.clock()
	-- Passo 1 do funil para quem ainda está no tutorial (o Roblox conta cada
	-- jogador uma vez por passo), inclusive saves anteriores à analytics.
	if inventory.missionIndex <= #Config.Missions then
		logFunnel(player, 1, "Entrada no tutorial")
	end
	player:SetAttribute("EquippedPet", inventory.equippedPets[1])
	player:SetAttribute("EquippedTool", inventory.toolId)
	player:SetAttribute("EquippedBackpack", inventory.backpackId)
	-- Missões de estado (ex.: Lumini já equipada) concluem ao entrar.
	local missions = inventory:Progress(nil)
	publish(player, data and "Progresso carregado. Bem-vindo de volta!" or nil, "info", { Missions = missions })
	loadedEvent:Fire(player, inventory)
end

-- ---------- Viagem entre planetas ----------

-- Ponto de chegada: em cima da ArrivalPad do planeta ou, em Terra Nova, na borda
-- do LandingPad do Hangar (o centro fica sob a nave Orion Scout). nil = ausente no mapa.
local function arrivalCFrame(planetId)
	if planetId == "TerraNova" then
		local hangar = workspace:FindFirstChild("TerraNova") and workspace.TerraNova:FindFirstChild("Hangar")
		local pad = hangar and hangar:FindFirstChild("LandingPad")
		if not pad or not pad:IsA("BasePart") then return nil end
		local position = pad.Position + Vector3.new(0, pad.Size.Y / 2 + 3.5, math.max(pad.Size.Z / 2 - 4, 0))
		return CFrame.lookAt(position, Vector3.new(0, position.Y, position.Z))
	end
	local planets = workspace:FindFirstChild("Planets")
	local model = planets and planets:FindFirstChild(planetId)
	local pad = model and model:FindFirstChild("ArrivalPad")
	if not pad or not pad:IsA("BasePart") then return nil end
	local position = pad.Position + Vector3.new(0, pad.Size.Y / 2 + 3.5, 0)
	-- Olha para o centro da ilha (origem do planeta em Config.Planets).
	local planet = InventoryModel.FindPlanet(Config, planetId)
	local center = Vector3.new(planet.Origin[1], position.Y, planet.Origin[2])
	if (center - position).Magnitude < 1 then return CFrame.new(position) end
	return CFrame.lookAt(position, center)
end

-- Ação "Travel": valida tipo, licença, personagem vivo e intervalo; depois teleporta.
local function travel(player, inventory, planetId, now)
	if typeof(planetId) ~= "string" or #planetId > 32 then return end
	local ok, result = inventory:CanTravel(planetId)
	if not ok then
		publish(player, result, "error")
		return
	end
	local planet = result
	if player:GetAttribute("PitDepth") then
		publish(player, "Suba do " .. Config.Pit.Name .. " antes de viajar.", "warning")
		return
	end
	local root = alive(player)
	if not root then
		publish(player, "Aguarde o personagem renascer para viajar.", "warning")
		return
	end
	local wait = Config.TravelCooldown - (now - (lastTravel[player] or -math.huge))
	if wait > 0 then
		publish(player, string.format("Motores recarregando: aguarde %d s para viajar de novo.", math.ceil(wait)), "warning")
		return
	end
	local target = arrivalCFrame(planet.Id)
	if not target then
		publish(player, "Rota para " .. planet.Name .. " indisponível no momento. Tente de novo em instantes.", "warning")
		return
	end
	lastTravel[player] = now
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid.Sit then humanoid.Sit = false end -- sair de assentos antes do teleporte
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target)
	player:SetAttribute("CurrentPlanet", planet.Id)
	publish(player, "Viagem concluída: bem-vindo a " .. planet.Name .. "!", "success")
end

-- Conferência no Studio: chega a um mundo, ou à entrada do Buraco ("Pit"), sem licença nem espera.
function Service.PlaceForTest(player, place)
	assert(RunService:IsStudio(), "atalho de teste só existe no Studio")
	local root = alive(player)
	if not root or player:GetAttribute("PitDepth") then return false end
	local target
	if place == "Pit" then
		local back = workspace.TerraNova.Pit:FindFirstChild("Return")
		target = back and CFrame.new(back.Position + Vector3.new(0, 3.2, 0))
	else
		target = arrivalCFrame(place)
	end
	if not target then return false end
	root.AssemblyLinearVelocity = Vector3.zero
	player.Character:PivotTo(target)
	player:SetAttribute("CurrentPlanet", place == "Pit" and "TerraNova" or place)
	return true
end

-- ---------- Ações do cliente ----------
local handleAction
local function trackedAction(player, action, argument, extra)
	local inventory = getInventory(player)
	if not inventory then return end
	local before = inventory.credits
	local rewardsBefore = inventory.rewardedCredits or 0
	handleAction(player, action, argument, extra)
	-- Créditos gastos (compras, ovos e renascimento) entram como "sink". Recompensas
	-- de missão concluídas na mesma ação já são registradas como "source" e não
	-- podem reduzir o gasto registrado.
	local rewards = (inventory.rewardedCredits or 0) - rewardsBefore
	local spent = before - inventory.credits + rewards
	if spent > 0 and inventories[player] == inventory then
		local transaction = action == "Rebirth" and Enum.AnalyticsEconomyTransactionType.Gameplay.Name
			or Enum.AnalyticsEconomyTransactionType.Shop.Name
		logCredits(player, Enum.AnalyticsEconomyFlowType.Sink, spent, inventory.credits, transaction,
			typeof(argument) == "string" and argument or action)
	end
end

function handleAction(player, action, argument, extra)
	local inventory = getInventory(player)
	if not inventory then return end
	local now = os.clock()
	if action == "ClaimDaily" then
		if now - (lastDaily[player] or -math.huge) < 1 then return end
		lastDaily[player] = now
		local ok, message, reward = inventory:ClaimDaily(today())
		publish(player, message, ok and "success" or "warning", { DailyClaim = reward })
		if ok then task.spawn(save, player, false) end
		return
	end
	if action == "BuyPerk" then
		if typeof(argument) ~= "string" or now - (lastBackpack[player] or -math.huge) < 0.5 then return end
		lastBackpack[player] = now
		local ok, message = inventory:BuyPerk(argument)
		publish(player, message, ok and "success" or "error")
		if ok then task.spawn(save, player, false) end
		return
	end
	if action == "Reinforce" then
		if now - (lastBackpack[player] or -math.huge) < 0.4 then return end
		lastBackpack[player] = now
		local ok, message = inventory:Reinforce()
		publish(player, message, ok and "success" or "error", { Missions = ok and inventory:Progress("Reinforce") or nil, Reinforced = ok or nil })
		return
	end
	if action == "LightStar" then
		if typeof(argument) ~= "string" or now - (lastBackpack[player] or -math.huge) < 0.4 then return end
		lastBackpack[player] = now
		local ok, message, whole = inventory:LightStar(argument)
		publish(player, message, ok and "success" or "error",
			{ Missions = ok and inventory:Progress(nil) or nil, StarLit = ok and { Id = argument, Complete = whole } or nil })
		if ok then task.spawn(save, player, false) end
		return
	end
	if action == "SendPet" or action == "ClaimPet" then
		if typeof(argument) ~= "string" or now - (lastPetChange[player] or -math.huge) < 0.4 then return end
		lastPetChange[player] = now
		if action == "SendPet" then
			if typeof(extra) ~= "string" then return end
			local ok, message = inventory:SendPet(argument, extra, os.time())
			publish(player, message, ok and "pet" or "error", { Missions = ok and inventory:Progress("Expedition") or nil })
			if ok then task.spawn(save, player, false) end
			return
		end
		local ok, message, prize = inventory:ClaimExpedition(argument, os.time())
		if ok then logReward(player, inventory, prize.Credits, "Expedition") end
		publish(player, message, ok and "success" or "warning",
			{ TripDone = ok and { Pet = argument, Credits = prize.Credits, Cores = prize.Cores } or nil })
		if ok then task.spawn(save, player, false) end
		return
	end
	if action == "SetHat" then
		if argument ~= nil and typeof(argument) ~= "string" or now - (lastPetChange[player] or -math.huge) < 0.3 then return end
		lastPetChange[player] = now
		local ok, message = inventory:SetHat(argument)
		publish(player, message, not ok and "warning" or nil)
		return
	end
	if action == "SetAutoSell" then
		if now - (lastSettings[player] or -math.huge) < 0.5 then return end
		lastSettings[player] = now
		local ok, message = inventory:SetAutoSell(argument)
		publish(player, message, ok and "success" or "warning")
		return
	end
	if action == "SaveSettings" then
		if now - (lastSettings[player] or -math.huge) < 1 then return end
		lastSettings[player] = now
		inventory:SetSettings(argument)
		publish(player) -- atualiza efeitos visíveis a todos (ex.: rastro cosmético)
		return
	end
	if action == "EquipPet" or action == "UnequipPet" or action == "EquipBestPets" then
		if (action == "EquipPet" and typeof(argument) ~= "string")
			or (action == "UnequipPet" and argument ~= nil and typeof(argument) ~= "string")
			or now - (lastPetChange[player] or -math.huge) < 0.4 then
			return
		end
		lastPetChange[player] = now
		local ok, message
		if action == "EquipPet" then
			ok, message = inventory:EquipPet(argument)
		elseif action == "UnequipPet" then
			ok, message = inventory:UnequipPet(argument)
		else
			ok, message = inventory:EquipBest()
		end
		local missions = ok and inventory:Progress(nil) or nil
		publish(player, message, ok and "pet" or "error", { Missions = missions })
		return
	end
	if action == "Travel" then
		if now - (lastTravelRequest[player] or -math.huge) < 0.3 then return end
		lastTravelRequest[player] = now
		travel(player, inventory, argument, now)
		return
	end
	if action == "UnlockZone" then
		if typeof(argument) ~= "string" or #argument > 32 or now - (lastZone[player] or -math.huge) < 0.5 then return end
		lastZone[player] = now
		local ok, message = inventory:UnlockZone(argument)
		publish(player, message, ok and "success" or "error", { Missions = ok and inventory:Progress(nil) or nil })
		if ok then task.spawn(save, player, false) end
		return
	end
	if action == "BuyBackpack" or action == "EquipBackpack" or action == "BuyUpgrade" then
		local root = alive(player)
		if typeof(argument) ~= "string" or not root or now - (lastBackpack[player] or -math.huge) < 0.5 then
			return
		end
		lastBackpack[player] = now
		if action == "EquipBackpack" then
			local ok, message = inventory:EquipBackpack(argument)
			publish(player, message, ok and "success" or "error")
			return
		end
		-- Compra presencial: exige estar perto da Loja Orion ou de um terminal de loja de planeta.
		if not nearShop(root.Position) then
			publish(player, "Você está longe da loja. Siga a linha laranja.", "warning", { GoTo = "Shop" })
			return
		end
		local ok, message
		if action == "BuyBackpack" then
			ok, message = inventory:BuyBackpack(argument)
		else
			ok, message = inventory:Purchase(argument)
		end
		local missions = ok and inventory:Progress("Buy") or nil
		publish(player, message, ok and "success" or "error", { Missions = missions })
		return
	end
	if action == "Rebirth" then
		if now - (lastRebirth[player] or -math.huge) < 2 then return end
		lastRebirth[player] = now
		local ok, message = inventory:Rebirth()
		publish(player, message, ok and "success" or "error")
		if ok then
			task.spawn(save, player, false) -- marco importante: salva logo
		end
		return
	end
	if action ~= nil then
		return
	end
	if now - (lastSnapshot[player] or -math.huge) < 1 then
		return
	end
	lastSnapshot[player] = now
	publish(player)
end

-- Prompt de venda num balcão (Estação de Venda de Terra Nova ou terminal de planeta).
-- Cada balcão valida a distância do próprio balcão; o intervalo é por jogador.
-- rate: fração do preço (postos das minas pagam menos que a Estação de Venda).
local function createSalePrompt(counter, objectText, rate)
	local sell = createPrompt(counter, "SellMinerals", "Vender minerais", objectText, 12, 0.2)
	sell.Triggered:Connect(function(player)
		local inventory = getInventory(player)
		local now = os.clock()
		if not inventory or now - (lastSale[player] or -math.huge) < 0.5 then return end
		lastSale[player] = now
		local root = alive(player)
		-- O prompt é só a entrada; validar a proximidade novamente no servidor.
		if not root or not counter.Parent
			or (root.Position - counter.Position).Magnitude > sell.MaxActivationDistance then return end
		local earned, levelUp, missions = inventory:SellAll(rate)
		logCredits(player, Enum.AnalyticsEconomyFlowType.Source, earned, inventory.credits,
			Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "Sale")
		publish(player, earned > 0 and ("Venda concluída: +" .. earned .. " Créditos.") or "Sua mochila está vazia.",
			earned > 0 and "sale" or "warning", { LevelUp = levelUp, Missions = missions })
	end)
	return sell
end

-- Terminais de um planeta (Workspace.Planets.<Id>): Hangar, venda e loja.
-- Os modelos podem chegar depois do Init (ou nem existir ainda): cada peça é
-- esperada com tempo limite e o planeta é configurado uma única vez.
local configuredPlanets = {}
local PLANET_PART_TIMEOUT = 15

-- Abre um ovo (ou Config.MultiOpen) no próprio OVNI: não há menu nem pedido do cliente que diga
-- qual ovo é; quem diz é o balcão em que o prompt está.
local function hatch(player, egg, amount)
	local root = alive(player)
	local inventory = root and getInventory(player)
	if not inventory then return end
	local now = os.clock()
	-- Intervalo cobre a animação de abertura no cliente.
	if now - (lastHatch[player] or -math.huge) < 1.2 then
		publish(player, "Aguarde o ovo terminar de abrir.", "warning")
		return
	end
	lastHatch[player] = now
	if not nearShip(root.Position, egg) then
		publish(player, "Chegue mais perto do " .. PetShips.place(Config, egg) .. ".", "warning")
		return
	end
	local ok, message, results = inventory:HatchEggs(egg.Id, amount, function()
		return hatchRandom:NextNumber()
	end)
	local missions = ok and inventory:Progress("Pet", results[1].PetId) or nil
	if ok then
		for _, mission in ipairs(inventory:Progress("Hatch", egg.Id, amount)) do table.insert(missions, mission) end
		for _, contract in ipairs(inventory:UpdateContracts("Hatch", nil, amount)) do
			table.insert(missions, contract)
		end
	end
	publish(player, message, ok and "success" or "error", { Missions = missions, Hatches = results })
end

-- OVNIs de pets do mundo: em cada balcão, um prompt para abrir 1 ovo e outro para abrir vários.
-- O painel com preço, bichos e chances é do cliente (EggStands.client.luau).
local PET_PROMPTS = {
	{ Name = "OpenPets", Amount = 1, Key = Enum.KeyCode.E, Pad = Enum.KeyCode.ButtonX },
	{ Name = "OpenPetsMany", Amount = Config.MultiOpen, Key = Enum.KeyCode.F, Pad = Enum.KeyCode.ButtonY },
}
local function setupPets(model, world)
	for _, ship in ipairs(Config.PetShips) do
		task.spawn(function()
			local egg = PetShips.sold(Config, world, ship.Id)
			local station = model:WaitForChild(ship.Id, PLANET_PART_TIMEOUT)
			local terminal = station and station:WaitForChild("Terminal", PLANET_PART_TIMEOUT)
			if egg and terminal and terminal:IsA("BasePart") then
				for _, option in ipairs(PET_PROMPTS) do
					local prompt = createPrompt(terminal, option.Name, "Abrir " .. option.Amount, egg.Name, 14)
					prompt.KeyboardKeyCode, prompt.GamepadKeyCode = option.Key, option.Pad
					prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton -- os dois ao mesmo tempo
					prompt.Triggered:Connect(function(player) hatch(player, egg, option.Amount) end)
				end
			else
				warn("[Planetas] " .. world .. ": " .. ship.Id .. ".Terminal ausente; ovo não vendido ali.")
			end
		end)
	end
end

-- Máquina de Fusão: junta 5 repetidos do pet mais forte que já dá para fundir. Como nos OVNIs,
-- o cliente não diz nada: o painel e a animação são dele (FusionStand.client.luau).
local lastFusion = setmetatable({}, { __mode = "k" })
local function setupFusion(model, world)
	task.spawn(function()
		local machine = model:WaitForChild("FusionMachine", PLANET_PART_TIMEOUT)
		local terminal = machine and machine:WaitForChild("Terminal", PLANET_PART_TIMEOUT)
		if not terminal then
			warn("[Planetas] " .. world .. ": FusionMachine.Terminal ausente; sem fusão ali.")
			return
		end
		createPrompt(terminal, "FusePets", "Fundir", "Máquina de Fusão", 14).Triggered:Connect(function(player)
			local root = alive(player)
			local inventory = root and getInventory(player)
			if not inventory or (root.Position - terminal.Position).Magnitude > Config.PetFusion.Range then return end
			-- Intervalo cobre a animação no cliente.
			local now = os.clock()
			if now - (lastFusion[player] or -math.huge) < 2 then return end
			lastFusion[player] = now
			local ok, message, result = inventory:Fuse()
			publish(player, message, ok and "success" or "warning", { Fusion = result, Missions = ok and inventory:Progress(nil) or nil })
		end)
	end)
end

-- Praça do Top 50: o terminal abre a lista completa no cliente.
local function setupRanking(model, place)
	task.spawn(function()
		local plaza = model:WaitForChild("Ranking", PLANET_PART_TIMEOUT)
		local terminal = plaza and plaza:WaitForChild("Terminal", PLANET_PART_TIMEOUT)
		if terminal then
			createPrompt(terminal, "OpenRanking", "Ver o Top 50", "Ranking global", 12)
		else
			warn("[Ranking] " .. place .. ": praça do Top 50 ausente; prompt não criado.")
		end
	end)
end

local function setupPlanet(model)
	local planet = InventoryModel.FindPlanet(Config, model.Name)
	if not planet or planet.Id == "TerraNova" or configuredPlanets[model] then return end
	configuredPlanets[model] = true
	model.Destroying:Connect(function() configuredPlanets[model] = nil end)
	setupRanking(model, planet.Id)
	task.spawn(function()
		local ship = model:WaitForChild("ShipTerminal", PLANET_PART_TIMEOUT)
		if ship and ship:IsA("BasePart") then
			createPrompt(ship, "OpenHangar", "Ver nave e destinos", "Hangar " .. planet.Name, 12)
		else
			warn("[Planetas] " .. planet.Id .. ": ShipTerminal ausente; prompt do Hangar não criado.")
		end
	end)
	task.spawn(function()
		local station = model:WaitForChild("SaleStation", PLANET_PART_TIMEOUT)
		local counter = station and station:WaitForChild("Counter", PLANET_PART_TIMEOUT)
		if counter and counter:IsA("BasePart") then
			createSalePrompt(counter, "Venda " .. planet.Name)
		else
			warn("[Planetas] " .. planet.Id .. ": SaleStation.Counter ausente; venda não criada.")
		end
	end)
	task.spawn(function()
		local terminal = model:WaitForChild("ShopTerminal", PLANET_PART_TIMEOUT)
		if terminal and terminal:IsA("BasePart") then
			planetShops[terminal] = true
			terminal.Destroying:Connect(function() planetShops[terminal] = nil end)
			createPrompt(terminal, "OpenShop", "Abrir loja", "Loja " .. planet.Name, 14)
		else
			warn("[Planetas] " .. planet.Id .. ": ShopTerminal ausente; loja não criada.")
		end
	end)
	setupPets(model, planet.Id)
	setupFusion(model, planet.Id)
end

local function watchPlanets(folder)
	folder.ChildAdded:Connect(setupPlanet)
	for _, child in ipairs(folder:GetChildren()) do setupPlanet(child) end
end

-- Planeta atual: quem entra no jogo começa em Terra Nova; quem morre volta ao mundo em que estava
-- (notado pelo usuário no teste do Studio), no ponto de chegada e só se tiver a licença.
local RESPAWN_CHECKS, RESPAWN_STEP, RESPAWN_FAR = 4, 0.1, 40
local function trackCharacter(player)
	player:SetAttribute("CurrentPlanet", "TerraNova")
	player.CharacterAdded:Connect(function(character)
		local planetId = player:GetAttribute("CurrentPlanet")
		if planetId == "TerraNova" then return end
		local inventory = getInventory(player)
		local target = inventory and inventory:CanTravel(planetId) and arrivalCFrame(planetId)
		local root = target and character:WaitForChild("HumanoidRootPart", 10)
		-- O Roblox põe o personagem no SpawnLocation de Terra Nova, às vezes depois deste evento: por
		-- isso confere algumas vezes. Para se ele morrer de novo ou viajar nesse meio tempo.
		for _ = 1, root and RESPAWN_CHECKS or 0 do
			if player.Character ~= character or player:GetAttribute("CurrentPlanet") ~= planetId then return end
			if character:IsDescendantOf(workspace) and (root.Position - target.Position).Magnitude > RESPAWN_FAR then
				root.AssemblyLinearVelocity = Vector3.zero
				character:PivotTo(target)
			end
			task.wait(RESPAWN_STEP)
		end
		if player.Character ~= character or player:GetAttribute("CurrentPlanet") ~= planetId then return end
		if not root or not root.Parent or (root.Position - target.Position).Magnitude > RESPAWN_FAR then
			player:SetAttribute("CurrentPlanet", "TerraNova") -- ficou em Terra Nova: o resto do jogo precisa saber
		end
	end)
end

function Service.Init()
	if initialized then
		return
	end
	initialized = true
	DataService.Init()

	remote = Instance.new("RemoteEvent")
	remote.Name = "InventoryState"
	remote.OnServerEvent:Connect(trackedAction)
	remote.Parent = ReplicatedStorage

	RankingService.Start(inventories)

	local world = workspace:WaitForChild("TerraNova")
	setupRanking(world, "TerraNova")
	local counter = world:WaitForChild("SaleStation"):WaitForChild("Counter")
	setupPets(world, "TerraNova")
	setupFusion(world, "TerraNova")

	createSalePrompt(counter, "Estação de Venda")

	-- Postos de venda ao lado das minas (cenário opcional: pode chegar depois).
	task.spawn(function()
		local posts = world:WaitForChild("SalePosts", 15)
		if not posts then
			warn("[Venda] TerraNova.SalePosts ausente; postos das minas não criados.")
			return
		end
		for _, post in ipairs(posts:GetChildren()) do
			local postCounter = post:WaitForChild("Counter", 15)
			if postCounter then
				createSalePrompt(postCounter, string.format("Posto da mina, paga %d%%", Config.SalePost.Rate * 100),
					Config.SalePost.Rate)
			end
		end
	end)

	-- A loja é um menu: o prompt só pede ao cliente para abrir a interface.
	local shop = world:WaitForChild("Shop")
	shopFloor = shop:WaitForChild("Floor")
	createPrompt(shop:WaitForChild("PurchaseDesk"), "OpenShop", "Abrir loja", "Loja Orion", 14)

	-- Peças opcionais do cenário (transmissor e hangar) podem chegar depois:
	-- configuradas em segundo plano para não atrasar o restante do Init.
	task.spawn(function()
		-- Missão 5: transmissor da caverna azul (exige nível de acesso à caverna).
		local transmitter = world:WaitForChild("Cave"):WaitForChild("Transmitter", 10)
		if transmitter then
			local activate = createPrompt(transmitter, "ActivateTransmitter", "Reativar transmissor", "Caverna azul", 10, 1)
			activate.Triggered:Connect(function(player)
				local inventory = getInventory(player)
				local now = os.clock()
				if not inventory or now - (lastTransmitter[player] or -math.huge) < 1 then return end
				lastTransmitter[player] = now
				local root = alive(player)
				if not root or (root.Position - transmitter.Position).Magnitude > 14 then return end
				if inventory:CanUseTransmitter() then
					local missions = inventory:Progress("Transmitter")
					publish(player, "Transmissor reativado! Um sinal ecoa pela galáxia.", "success", { Missions = missions })
				elseif inventory:CurrentMission() and inventory:CurrentMission().Kind == "Transmitter" then
					publish(player, "O transmissor exige nível " .. Config.Progression.CaveLevel .. " de explorador.", "warning")
				else
					publish(player, "O transmissor está em silêncio por enquanto.", "info")
				end
			end)
		end

		-- Hangar: só abre a apresentação da Orion Scout no cliente.
		local terminal = world:WaitForChild("Hangar"):WaitForChild("Terminal", 10)
		if terminal then
			createPrompt(terminal, "OpenHangar", "Ver nave e destinos", "Hangar Orion", 12)
		end
	end)

	-- Planetas: Workspace.Planets pode ainda não existir; não bloqueia o Init.
	local planetsFolder = workspace:FindFirstChild("Planets")
	if planetsFolder then
		watchPlanets(planetsFolder)
	else
		local connection
		connection = workspace.ChildAdded:Connect(function(child)
			if child.Name == "Planets" then
				connection:Disconnect()
				watchPlanets(child)
			end
		end)
	end

	Players.PlayerAdded:Connect(function(player)
		trackCharacter(player)
		task.spawn(load, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		trackCharacter(player)
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		logLeave(player)
		if Service.BeforeLeave then Service.BeforeLeave(player) end
		save(player, true)
		inventories[player] = nil
		kept[player] = nil
		lastSnapshot[player] = nil
		lastPetChange[player] = nil
		lastSale[player] = nil
		lastBackpack[player] = nil
		lastRebirth[player] = nil
		lastTransmitter[player] = nil
		lastSettings[player] = nil
		lastHatch[player] = nil
		lastDaily[player] = nil
		lastZone[player] = nil
		lastTravel[player] = nil
		lastTravelRequest[player] = nil
	end)

	-- Ao fechar o servidor, salva todos em paralelo e espera terminar.
	game:BindToClose(function()
		local pending = 0
		for player in pairs(inventories) do
			pending += 1
			if Service.BeforeLeave then Service.BeforeLeave(player) end
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		-- Também espera salvamentos já em andamento (ex.: disparados pela saída do jogador).
		while (pending > 0 or next(saving) ~= nil) and os.clock() < deadline do
			task.wait(0.2)
		end
	end)

	-- Tempo de jogo e boosts: só correm para quem está no jogo com o perfil carregado.
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local dt = math.min(now - last, 5)
			last = now
			for player, inventory in pairs(inventories) do
				if inventory:AddPlayTime(dt) then publish(player, nil, nil, { PotCall = true }) end
				if next(inventory.boosts) and inventory:TickBoosts(dt) then
					publish(player, "Um boost terminou.", "info")
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in pairs(inventories) do
				task.spawn(save, player, false)
			end
		end
	end)
end

return Service
