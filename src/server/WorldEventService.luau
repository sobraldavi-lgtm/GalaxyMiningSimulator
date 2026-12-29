-- Eventos de mundo: de tempos em tempos, uma vantagem curta para o servidor inteiro
-- (Config.WorldEvents). O efeito é aplicado no inventário de cada jogador; o cliente
-- lê a pasta ReplicatedStorage.WorldEvent (atributos Id, EndsAt e NextAt) e desenha.
--
-- Chuva de Estrelas: o servidor escolhe pontos livres no chão perto de quem está
-- jogando e paga quem chega primeiro. As peças são só pontos; o desenho é do cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))

local Service = {}
local settings = Config.WorldEvents
local BATCHES = 3
local started = false

local board = Instance.new("Folder")
board.Name = "WorldEvent"
board.Parent = ReplicatedStorage
local shardFolder = Instance.new("Folder")
shardFolder.Name = "StarShards"
shardFolder.Parent = workspace

local function rootOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return Inventory.IsReady(player) and root and humanoid and humanoid.Health > 0 and root or nil
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
-- Ponto de chão plano perto de alguém; nil se não achar em poucas tentativas.
local function groundNear(origin, random)
	for _ = 1, 10 do
		local turn, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(12, settings.ShardRadius)
		local from = Vector3.new(origin.X + math.cos(turn) * distance, origin.Y + 45, origin.Z + math.sin(turn) * distance)
		local hit = workspace:Raycast(from, Vector3.new(0, -70, 0), params)
		-- Só vale um lugar que se alcança andando: perto da altura do jogador e sem rampa forte.
		if hit and hit.Normal.Y > 0.85 and math.abs(hit.Position.Y - origin.Y) < 6 then return hit.Position end
	end
	return nil
end

local function dropShards(random, share)
	local exclude, byPlanet = { shardFolder }, {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(exclude, player.Character) end
		local root = rootOf(player)
		if root then
			local planet = player:GetAttribute("CurrentPlanet") or "TerraNova"
			byPlanet[planet] = byPlanet[planet] or {}
			table.insert(byPlanet[planet], root.Position)
		end
	end
	params.FilterDescendantsInstances = exclude
	for planet, origins in pairs(byPlanet) do
		local amount = math.ceil((share + (#origins - 1) * 5) / BATCHES)
		for _ = 1, amount do
			local at = groundNear(origins[random:NextInteger(1, #origins)], random)
			if at then
				local shard = Instance.new("Part")
				shard.Name = "Shard"
				shard.Size = Vector3.one
				shard.Transparency = 1
				shard.Anchored = true
				shard.CanCollide, shard.CanTouch, shard.CanQuery = false, false, false
				shard.Position = at + Vector3.new(0, 2.5, 0)
				shard:SetAttribute("Planet", planet)
				shard.Parent = shardFolder
			end
		end
	end
end

local function collect()
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if root then
			for _, shard in ipairs(shardFolder:GetChildren()) do
				if (shard.Position - root.Position).Magnitude <= settings.ShardReach then
					shard:Destroy()
					Inventory.RewardShard(player)
				end
			end
		end
	end
end

local function sleepUntil(moment)
	while workspace:GetServerTimeNow() < moment do
		task.wait(math.clamp(moment - workspace:GetServerTimeNow(), 0.05, 1))
	end
end

local function play(event, random)
	local endsAt = workspace:GetServerTimeNow() + settings.Duration
	board:SetAttribute("EndsAt", endsAt)
	board:SetAttribute("Id", event.Id)
	Inventory.SetWorldEvent(event)
	if event.Shards then
		for batch = 1, BATCHES do
			dropShards(random, event.Shards)
			local untilNext = batch < BATCHES and workspace:GetServerTimeNow() + settings.Duration / (BATCHES + 1) or endsAt
			while workspace:GetServerTimeNow() < untilNext do
				task.wait(0.15)
				collect()
			end
		end
		shardFolder:ClearAllChildren()
	else
		sleepUntil(endsAt)
	end
	board:SetAttribute("Id", nil)
	Inventory.SetWorldEvent(nil)
end

-- Toca um evento já, sem esperar a vez (cenário do simulador e console do Studio).
function Service.Play(id, seed)
	for _, event in ipairs(settings.List) do
		if event.Id == id and not board:GetAttribute("Id") then
			play(event, seed and Random.new(seed) or Random.new())
			return true
		end
	end
	return false
end

function Service.Start(seed)
	if started then return end
	started = true
	task.spawn(function()
		local random = seed and Random.new(seed) or Random.new()
		local start = workspace:GetServerTimeNow() + settings.FirstDelay
		local bag = {} -- sorteio sem repetir até todos terem acontecido
		while true do
			board:SetAttribute("NextAt", start)
			sleepUntil(start)
			if #bag == 0 then bag = table.clone(settings.List) end
			play(table.remove(bag, random:NextInteger(1, #bag)), random)
			start += settings.Interval
		end
	end)
end

return Service
