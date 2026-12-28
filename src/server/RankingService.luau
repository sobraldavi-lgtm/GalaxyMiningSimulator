-- Top 50 global: três categorias (Config.Ranking) em OrderedDataStores.
--  • Submit: envia os valores de um jogador (ao salvar), só quando mudaram.
--  • A cada INTERVAL segundos lê o Top 50, junta quem está neste servidor com o
--    valor ao vivo e publica em ReplicatedStorage.LeaderboardData, um atributo
--    JSON por categoria: { { U = UserId, N = nome, V = valor }, ... }.
--  • Sem DataStore (teste no Studio): ranking só com quem está neste servidor.
-- O cliente apenas desenha; nenhum valor vem dele.
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local Service = {}
local ranking = Config.Ranking

local INTERVAL = 90
local MEMORY_INTERVAL = 15 -- sem DataStore não há limite de requisições a respeitar
local MAX_VALUE = 9e18 -- o OrderedDataStore guarda inteiros de 64 bits
local NAME_BATCH = 100

-- Valor de um jogador na categoria, lido do inventário (autoridade do servidor).
local FIELDS = { Lifetime = "lifetimeCredits", Rebirths = "rebirths", Finish = "finishSeconds" }
local function valueOf(category, inventory): number
	return math.clamp(math.floor(inventory[FIELDS[category.Id]] or 0), 0, MAX_VALUE)
end

-- ---------- Envio ----------
local submitted = {} -- [UserId] = { [categoria] = último valor gravado }

function Service.Submit(player: Player, inventory)
	local sent = submitted[player.UserId] or {}
	submitted[player.UserId] = sent
	for _, category in ipairs(ranking.Categories) do
		local value = valueOf(category, inventory)
		if value > 0 and sent[category.Id] ~= value and DataService.SubmitScore(category.Store, player.UserId, value) then
			sent[category.Id] = value
		end
	end
end

function Service.Forget(player: Player)
	submitted[player.UserId] = nil
end

-- ---------- Nomes ----------
local names = {}

-- Busca em lote os nomes que faltam. Uma falha deixa o apelido provisório só nesta
-- rodada: o nome é pedido de novo na próxima.
local function loadNames(ids)
	local missing = {}
	for _, id in ipairs(ids) do
		local online = Players:GetPlayerByUserId(id)
		if online then
			names[id] = online.DisplayName
		elseif not names[id] and id > 0 then
			table.insert(missing, id)
		end
	end
	for first = 1, #missing, NAME_BATCH do
		local batch = table.move(missing, first, math.min(first + NAME_BATCH - 1, #missing), 1, {})
		local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(batch) end)
		if ok then
			for _, profile in ipairs(infos) do names[profile.Id] = profile.DisplayName end
		else
			warn("[Ranking] Nomes não carregados agora: " .. tostring(infos))
		end
	end
end

-- ---------- Ranking ----------

-- Junta as entradas gravadas com os jogadores deste servidor (valor ao vivo) e
-- ordena. Empate: menor UserId primeiro, para a ordem não ficar trocando.
function Service.Merge(category, stored, live, size: number)
	local values = {}
	for _, entry in ipairs(stored) do
		if entry.UserId and entry.Value > 0 then values[entry.UserId] = entry.Value end
	end
	for id, value in pairs(live) do
		if value > 0 then values[id] = value end
	end
	local list = {}
	for id, value in pairs(values) do table.insert(list, { U = id, V = value }) end
	table.sort(list, function(a, b)
		if a.V ~= b.V then
			if category.Lowest then return a.V < b.V end
			return a.V > b.V
		end
		return a.U < b.U
	end)
	while #list > size do table.remove(list) end
	return list
end

local folder
local function refresh(inventories)
	local lists, ids, seen = {}, {}, {}
	for _, category in ipairs(ranking.Categories) do
		local stored = DataService.TopScores(category.Store, ranking.Size, category.Lowest == true)
		if stored == false then continue end -- falha momentânea: mantém o último publicado
		local live = {}
		for player, inventory in pairs(inventories) do live[player.UserId] = valueOf(category, inventory) end
		local list = Service.Merge(category, stored or {}, live, ranking.Size)
		lists[category.Id] = list
		for _, entry in ipairs(list) do
			if not seen[entry.U] then
				seen[entry.U] = true
				table.insert(ids, entry.U)
			end
		end
	end
	loadNames(ids)
	for id, list in pairs(lists) do
		for _, entry in ipairs(list) do entry.N = names[entry.U] or ("Explorador " .. entry.U) end
		folder:SetAttribute(id, HttpService:JSONEncode(list))
	end
	folder:SetAttribute("Global", DataService.IsAvailable())
	folder:SetAttribute("UpdatedAt", os.time())
end

-- inventories: tabela viva { [Player] = InventoryModel } do InventoryService.
function Service.Start(inventories)
	folder = Instance.new("Folder")
	folder.Name = "LeaderboardData"
	folder.Parent = ReplicatedStorage
	task.spawn(function()
		while true do
			local ok, err = pcall(refresh, inventories)
			if not ok then warn("[Ranking] Atualização falhou: " .. tostring(err)) end
			task.wait(DataService.IsAvailable() and INTERVAL or MEMORY_INTERVAL)
		end
	end)
end

return Service
