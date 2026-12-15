local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local deposits = workspace:WaitForChild("TerraNova"):WaitForChild("OreDeposits")
local Inventory = require(script.Parent:WaitForChild("InventoryService"))

-- O cliente envia a ação e, para golpes, o alvo. O servidor controla o progresso.
-- O canal é criado antes de Inventory.Init (que pode esperar o DataStore),
-- para o cliente não ficar bloqueado; ações só valem após o carregamento.
local remote = Instance.new("RemoteEvent")
remote.Name = "MiningRequest"
-- Replicar somente o canal de comunicação; nenhum estado de jogador fica no cliente.
remote.Parent = ReplicatedStorage
Inventory.Init()

local byPart = {}
for oreType, definition in pairs(Config.Ores) do
	local group = deposits:WaitForChild(oreType)
	for index = 0, 2 do
		local base = group:WaitForChild("Base" .. index)
		local sample = group:WaitForChild("Sample" .. index)
		local deposit = { Base = base, Definition = definition, OreType = oreType }
		byPart[base] = deposit
		byPart[sample] = deposit
		base:SetAttribute("Mineable", true)
		sample:SetAttribute("Mineable", true)
		for _, piece in ipairs({ base, sample }) do
			piece:SetAttribute("OreType", oreType)
			piece:SetAttribute("DepositIndex", index)
		end
	end
end

-- Linha de visão: outros depósitos não contam como obstáculo (eles ficam lado a lado
-- e a amostra de cristal fica em cima da base). Cada depósito guarda a lista das
-- peças dos OUTROS depósitos, para o raio ignorá-las.
local allParts = {}
for part in pairs(byPart) do table.insert(allParts, part) end
for part, deposit in pairs(byPart) do
	if not deposit.Exclude then
		local exclude = {}
		for _, other in ipairs(allParts) do
			if byPart[other] ~= deposit then table.insert(exclude, other) end
		end
		deposit.Exclude = exclude
	end
end

-- Mira em três pontos (centro da base, topo da base e amostra): basta um estar
-- visível. Antes só o centro contava e ~1/4 das posições válidas era recusada.
local function hasLineOfSight(character, origin, deposit)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = table.clone(deposit.Exclude)
	table.insert(exclude, character)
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

local states = {}
local lastRequests = {}

remote.OnServerEvent:Connect(function(player, action, target)
	local now = os.clock()
	if now - (lastRequests[player] or -math.huge) < Config.HitInterval then
		return
	end
	lastRequests[player] = now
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
	local deposit = byPart[target]
	if not deposit or not target:IsDescendantOf(deposits) then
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
		remote:FireClient(player, { Message = "Mochila cheia para este minério. Siga a rota verde até a Estação de Venda." })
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
	local power = Inventory.GetPower(player)
	local nextRemaining = math.max(0, math.round((state.Remaining - power) * 100) / 100)
	local damage = math.round((state.Remaining - nextRemaining) * 100) / 100
	if nextRemaining == 0 and not Inventory.Add(player, deposit.OreType) then
		return
	end
	state.Remaining = nextRemaining
	if state.Remaining == 0 then
		-- O próximo golpe já começa uma nova extração, sem espera após quebrar.
		playerStates[deposit.Base] = nil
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
		Message = state.Remaining == 0
			and "Extração concluída! +1 minério. Pode continuar minerando."
			or "Golpe aceito • poder " .. power,
	})
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	lastRequests[player] = nil
end)
