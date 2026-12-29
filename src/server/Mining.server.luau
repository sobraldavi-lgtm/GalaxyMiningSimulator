local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))
local Meteors = require(script.Parent:WaitForChild("MeteorService"))
local Guardians = require(script.Parent:WaitForChild("GuardianService"))
local WorldEvents = require(script.Parent:WaitForChild("WorldEventService"))
local Pit = require(script.Parent:WaitForChild("PitService"))

-- O cliente envia a ação e, para golpes, o alvo. O servidor controla o progresso.
-- O canal é criado antes de Inventory.Init (que pode esperar o DataStore),
-- para o cliente não ficar bloqueado; ações só valem após o carregamento.
local remote = Instance.new("RemoteEvent")
remote.Name = "MiningRequest"
-- Replicar somente o canal de comunicação; nenhum estado de jogador fica no cliente.
remote.Parent = ReplicatedStorage
Inventory.Init()
Meteors.Start()
Guardians.Start()
WorldEvents.Start()
Pit.Start()

-- Depósitos registrados (peça → depósito). Minérios de Terra Nova ficam em
-- TerraNova.OreDeposits; minérios de uma área com Planet = P ficam em
-- Workspace.Planets[P].OreDeposits. O registro acontece quando as peças aparecem
-- (sem travar o script): o handler de golpes já funciona para os já registrados.
local byPart = {}
local depositFolders = {} -- pastas OreDeposits aceitas (Terra Nova e planetas)
local DEPOSIT_TIMEOUT = 30

-- Planeta de cada minério (nil = Terra Nova), a partir de Config.Zones.
local planetOfOre = {}
for _, zone in ipairs(Config.Zones) do
	if zone.Planet then
		for _, oreType in ipairs(zone.Ores) do planetOfOre[oreType] = zone.Planet end
	end
end

-- Linha de visão: outros depósitos não contam como obstáculo (eles ficam lado a lado
-- e a amostra de cristal fica em cima da base). Cada depósito exclui as peças dos
-- OUTROS depósitos; a lista é refeita quando um depósito novo é registrado.
local function rebuildExclusions()
	local deposits = {}
	for part, deposit in pairs(byPart) do
		deposits[deposit] = deposits[deposit] or {}
		table.insert(deposits[deposit], part)
	end
	for deposit in pairs(deposits) do
		local exclude = {}
		for other, parts in pairs(deposits) do
			if other ~= deposit then
				for _, part in ipairs(parts) do table.insert(exclude, part) end
			end
		end
		deposit.Exclude = exclude
	end
end

local function registerGroup(group, oreType, definition)
	for index = 0, 2 do
		local base = group:WaitForChild("Base" .. index, DEPOSIT_TIMEOUT)
		local sample = group:WaitForChild("Sample" .. index, DEPOSIT_TIMEOUT)
		if not base or not sample then
			warn("[Mineração] " .. oreType .. ": Base/Sample " .. index .. " ausente; depósito não registrado.")
			continue
		end
		local deposit = { Base = base, Definition = definition, OreType = oreType, Exclude = {} }
		byPart[base] = deposit
		byPart[sample] = deposit
		for _, piece in ipairs({ base, sample }) do
			piece:SetAttribute("Mineable", true)
			piece:SetAttribute("OreType", oreType)
			piece:SetAttribute("DepositIndex", index)
		end
	end
	rebuildExclusions()
end

-- Espera a pasta OreDeposits de um mundo (Terra Nova ou planeta) e registra os minérios dela.
local function registerWorld(world, oreTypes)
	local folder = world:WaitForChild("OreDeposits", DEPOSIT_TIMEOUT)
	if not folder then
		warn("[Mineração] " .. world:GetFullName() .. ": pasta OreDeposits ausente.")
		return
	end
	depositFolders[folder] = true
	for _, oreType in ipairs(oreTypes) do
		task.spawn(function()
			local group = folder:WaitForChild(oreType, DEPOSIT_TIMEOUT)
			if group then
				registerGroup(group, oreType, Config.Ores[oreType])
			else
				warn("[Mineração] " .. oreType .. ": depósitos ausentes em " .. folder:GetFullName() .. ".")
			end
		end)
	end
end

-- Agrupa os minérios por mundo.
local oresByWorld = { TerraNova = {} }
for oreType in pairs(Config.Ores) do
	local planet = planetOfOre[oreType] or "TerraNova"
	oresByWorld[planet] = oresByWorld[planet] or {}
	table.insert(oresByWorld[planet], oreType)
end

task.spawn(registerWorld, workspace:WaitForChild("TerraNova"), oresByWorld.TerraNova)

-- Planetas: Workspace.Planets.<Id> pode chegar depois (ou ainda não existir).
local registeredPlanets = {}
local function onPlanet(model)
	local ores = oresByWorld[model.Name]
	if model.Name == "TerraNova" or not ores or registeredPlanets[model] then return end
	registeredPlanets[model] = true
	task.spawn(registerWorld, model, ores)
end
local function watchPlanets(folder)
	folder.ChildAdded:Connect(onPlanet)
	for _, child in ipairs(folder:GetChildren()) do onPlanet(child) end
end
if workspace:FindFirstChild("Planets") then
	watchPlanets(workspace.Planets)
else
	local connection
	connection = workspace.ChildAdded:Connect(function(child)
		if child.Name == "Planets" then
			connection:Disconnect()
			watchPlanets(child)
		end
	end)
end

-- O alvo está dentro de alguma pasta de depósitos aceita?
local function insideDeposits(target)
	for folder in pairs(depositFolders) do
		if target:IsDescendantOf(folder) then return true end
	end
	return false
end

-- Mira em três pontos (centro da base, topo da base e amostra): basta um estar
-- visível. Antes só o centro contava e ~1/4 das posições válidas era recusada.
local function hasLineOfSight(character, origin, deposit)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Nenhum personagem tampa o depósito: nem o seu, nem o de quem minera ao lado.
	local exclude = table.clone(deposit.Exclude)
	table.insert(exclude, character)
	for _, other in ipairs(Players:GetPlayers()) do
		if other.Character then table.insert(exclude, other.Character) end
	end
	params.FilterDescendantsInstances = exclude
	local base = deposit.Base
	local sample = base.Parent:FindFirstChild("Sample" .. base:GetAttribute("DepositIndex"))
	local points = { base.Position, base.Position + Vector3.new(0, base.Size.Y / 2 - 0.2, 0) }
	if sample then table.insert(points, sample.Position) end
	for _, point in ipairs(points) do
		local hit = workspace:Raycast(origin, point - origin, params)
		-- Sem acerto = nada entre a cabeça e o ponto (o raio termina no ponto).
		if not hit or byPart[hit.Instance] == deposit then
			return true
		end
	end
	return false
end

-- Rachadura: para cada jogador, um depósito do trio que ele está minerando recebe
-- mais dano. Depois de algumas quebras ela pula para outro do mesmo trio.
local cracks = {} -- jogador → { Ore, Deposit, Left }
local crackRandom = Random.new()
local function crackOf(player, deposit)
	local crack = cracks[player]
	if crack and crack.Ore == deposit.OreType and crack.Left > 0 then return crack, false end
	-- Trio na ordem Base0..Base2; a nova rachadura nunca repete o depósito anterior.
	local previous = crack and crack.Ore == deposit.OreType and crack.Deposit
	local options = {}
	for part, other in pairs(byPart) do
		if part == other.Base and other.OreType == deposit.OreType and other ~= previous then table.insert(options, other) end
	end
	table.sort(options, function(a, b) return a.Base.Name < b.Base.Name end)
	if #options == 0 then return nil, false end
	crack = { Ore = deposit.OreType, Deposit = options[crackRandom:NextInteger(1, #options)], Left = Config.Crack.Breaks }
	cracks[player] = crack
	return crack, true
end

local states = {}
-- Segurar o clique manda um golpe a cada 0,2 s, mas a rede não entrega no compasso.
-- Um golpe adiantado em até JITTER passa e empurra o próximo: a média continua no
-- máximo de um golpe por HitInterval, por mais rápido que o cliente mande.
local JITTER = 0.08
local nextHitAt = {}

remote.OnServerEvent:Connect(function(player, action, target)
	local now = os.clock()
	local due = nextHitAt[player] or 0
	if now < due - JITTER then
		return
	end
	nextHitAt[player] = math.max(now, due) + Config.HitInterval
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	-- Nada é aceito antes de os dados do jogador terminarem de carregar.
	if not Inventory.IsReady(player) then
		return
	end
	if action == "Practice" and target == nil then
		Inventory.Train(player)
		return
	end
	if (action ~= "Hit" and action ~= "HitOnly") or typeof(target) ~= "Instance" then
		return
	end
	-- Meteoro da cratera: vida em golpes, dividida entre todos os jogadores.
	if Meteors.IsMeteor(target) then
		local result = Meteors.Hit(player, target, root)
		if result.Damage and action == "Hit" then Inventory.Train(player) end
		remote:FireClient(player, result)
		return
	end
	-- Guardião e geradores do escudo dele.
	if Guardians.IsTarget(target) then
		local result = Guardians.Hit(player, target, root)
		if result.Damage and action == "Hit" then Inventory.Train(player) end
		remote:FireClient(player, result)
		return
	end
	-- Pedras do Buraco Sem Fundo.
	if Pit.IsTarget(target) then
		local result = Pit.Hit(player, target, root)
		if result.Damage and action == "Hit" then Inventory.Train(player) end
		remote:FireClient(player, result)
		return
	end
	local deposit = byPart[target]
	if not deposit or not insideDeposits(target) then
		return
	end
	-- Barreira de progressão validada no servidor: minério de área bloqueada não conta.
	if not Inventory.CanMine(player, deposit.OreType) then
		remote:FireClient(player, { Message = "Área bloqueada. Abra o menu Áreas para ver os requisitos." })
		return
	end
	if (root.Position - target.Position).Magnitude > Config.Reach then
		remote:FireClient(player, { Message = "Aproxime-se do depósito (até 18 studs)." })
		return
	end
	local origin = character:FindFirstChild("Head") or root
	if not hasLineOfSight(character, origin.Position, deposit) then
		remote:FireClient(player, { Message = "O depósito está bloqueado por um obstáculo." })
		return
	end

	if not Inventory.CanFit(player, deposit.OreType) then
		remote:FireClient(player, { Message = "Não cabe mais este minério. Siga a linha laranja até a venda." })
		return
	end
	local playerStates = states[player]
	if not playerStates then
		playerStates = {}
		states[player] = playerStates
	end
	local state = playerStates[deposit.Base]
	if not state then
		state = { Remaining = deposit.Definition.Resistance }
		playerStates[deposit.Base] = state
	end
	local crack = crackOf(player, deposit)
	local cracked = crack ~= nil and crack.Deposit == deposit
	local factor = cracked and Inventory.GetCrackFactor(player) or 1
	local power = Inventory.GetPower(player) * factor
	local nextRemaining = math.max(0, math.round((state.Remaining - power) * 100) / 100)
	local damage = math.round((state.Remaining - nextRemaining) * 100) / 100
	if nextRemaining == 0 and not Inventory.Add(player, deposit.OreType) then
		return
	end
	state.Remaining = nextRemaining
	local wasGold, gold = state.Gold == true, state.Gold == true
	local goldCredits
	if state.Remaining == 0 then
		if wasGold then goldCredits = Inventory.BreakGold(player, deposit.OreType) end
		-- O próximo golpe já começa uma nova extração, sem espera após quebrar.
		-- De vez em quando o depósito volta dourado, só para este jogador.
		gold = Inventory.RollGold(player)
		playerStates[deposit.Base] = gold and { Remaining = deposit.Definition.Resistance, Gold = true } or nil
		if cracked then
			crack.Left -= 1
			Inventory.BreakCrack(player)
			crack = crackOf(player, deposit) -- acabou aqui: já sorteia o próximo, para o cliente mostrar
		end
	end
	if action == "Hit" then
		Inventory.Train(player)
	end
	remote:FireClient(player, {
		Target = deposit.Base,
		Damage = damage,
		Name = deposit.Definition.Name,
		Remaining = state.Remaining,
		Maximum = deposit.Definition.Resistance,
		Gold = gold, -- o depósito está dourado agora (só apresentação)
		GoldCredits = goldCredits,
		Cracked = cracked, -- este golpe acertou a rachadura
		Crack = crack and crack.Deposit.Base, -- onde ela está agora
		Message = state.Remaining == 0
			and "Extração concluída! +1 minério. Pode continuar minerando."
			or cracked and "Na rachadura: dano " .. string.format("%.1f", factor):gsub("%.", ",") .. " vezes maior!"
			or "Golpe aceito: poder " .. power,
	})
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	nextHitAt[player] = nil
	cracks[player] = nil
	Meteors.Forget(player)
	Guardians.Forget(player)
end)
