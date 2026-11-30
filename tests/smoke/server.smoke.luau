-- Teste de jogabilidade do servidor: executa os scripts reais do servidor sobre
-- o cenário do Rojo simulado e joga uma sessão curta — entrar, minerar, vender,
-- comprar, abrir ovo, prêmio diário, renascer, salvar, sair e voltar.
-- Falha se qualquer script, sinal ou tarefa gerar erro.
-- Gere a árvore antes: python3 tools/build_smoke_bundle.py
local Game = require("./game")
local H = Game.H
Game.quiet = true
Game.create("server")

local failures = {}
local function check(condition, message)
	if condition then
		print("ok   " .. message)
	else
		print("FALHA " .. message)
		table.insert(failures, message)
	end
end

local started = Game.runScripts("Script", { Game.game:GetService("ServerScriptService") })
print("Scripts do servidor iniciados: " .. table.concat(started, ", "))
H.advance(1)

local ReplicatedStorage = Game.game:GetService("ReplicatedStorage")
local miningRemote = ReplicatedStorage:FindFirstChild("MiningRequest")
local inventoryRemote = ReplicatedStorage:FindFirstChild("InventoryState")
check(miningRemote ~= nil, "MiningRequest criado")
check(inventoryRemote ~= nil, "InventoryState criado")
check(ReplicatedStorage:FindFirstChild("LeaderboardData") ~= nil, "LeaderboardData criado")

local world = Game.workspace.TerraNova
local Config = require("../../src/shared/MiningConfig")

local function lastSnapshot(player)
	local list = H.sent[player] or {}
	for index = #list, 1, -1 do
		local entry = list[index]
		if entry.remote == "InventoryState" then return entry.args[1] end
	end
	return nil
end
local function lastMining(player)
	local list = H.sent[player] or {}
	for index = #list, 1, -1 do
		if list[index].remote == "MiningRequest" then return list[index].args[1] end
	end
	return nil
end

-- ---------- Entrada ----------
local player, character = Game.addPlayer(1001)
H.advance(2)
local snapshot = lastSnapshot(player)
check(snapshot ~= nil, "Jogador recebeu o estado inicial")
check(snapshot and snapshot.Credits == 0, "Começa com 0 Créditos")
check(player:FindFirstChild("leaderstats") ~= nil, "leaderstats criados")
check(player:GetAttribute("EquippedBackpack") == Config.StartingBackpack, "Mochila inicial replicada")
check(H.kicked[player] == nil, "Jogador não foi expulso")

-- ---------- Mineração ----------
local function mine(oreType, hits)
	local base = world.OreDeposits[oreType].Base0
	Game.moveTo(character, base.Position + H.Vector3.new(0, 5, 0))
	for _ = 1, hits do
		miningRemote.OnServerEvent:Fire(player, "Hit", base)
		H.advance(0.25)
	end
end
mine("Iron", 30)
snapshot = lastSnapshot(player)
local mined = snapshot and snapshot.Items and (snapshot.Items.Iron or 0) or 0
check(mined > 0, "Mineração de ferro entrega minério (" .. mined .. ")")
local reply = lastMining(player)
check(reply ~= nil and reply.Message ~= nil, "Servidor respondeu aos golpes: " .. tostring(reply and reply.Message))

-- Golpe longe demais é recusado.
Game.moveTo(character, world.OreDeposits.Iron.Base0.Position + H.Vector3.new(60, 5, 0))
miningRemote.OnServerEvent:Fire(player, "Hit", world.OreDeposits.Iron.Base0)
H.advance(0.3)
reply = lastMining(player)
check(reply and reply.Message and reply.Message:find("Aproxime") ~= nil, "Golpe distante recusado")

-- Alvo inválido não quebra o servidor.
miningRemote.OnServerEvent:Fire(player, "Hit", "lixo")
miningRemote.OnServerEvent:Fire(player, "Hit", world)
miningRemote.OnServerEvent:Fire(player, "Practice")
H.advance(0.5)

-- ---------- Venda ----------
local counter = world.SaleStation.Counter
Game.moveTo(character, counter.Position + H.Vector3.new(0, 0, 4))
local sellPrompt = counter:FindFirstChild("SellMinerals")
check(sellPrompt ~= nil, "Prompt de venda criado")
if sellPrompt then
	sellPrompt.Triggered:Fire(player)
	H.advance(0.6)
end
snapshot = lastSnapshot(player)
check(snapshot and snapshot.Credits > 0, "Venda gera Créditos (" .. tostring(snapshot and snapshot.Credits) .. ")")
check(snapshot and snapshot.Weight == 0, "Venda esvazia a mochila")

-- Mais algumas rodadas para ter Créditos de compra.
for _ = 1, 3 do
	mine("Iron", 40)
	Game.moveTo(character, counter.Position + H.Vector3.new(0, 0, 4))
	if sellPrompt then sellPrompt.Triggered:Fire(player) end
	H.advance(0.6)
end
snapshot = lastSnapshot(player)
print("Créditos após rodadas: " .. tostring(snapshot and snapshot.Credits))

-- ---------- Ações do cliente (todas validadas no servidor) ----------
local function act(action, argument, extra)
	inventoryRemote.OnServerEvent:Fire(player, action, argument, extra)
	H.advance(1.3)
	return lastSnapshot(player)
end

-- Loja: compra longe é recusada; perto, processada.
snapshot = act("BuyUpgrade", "TitaniumDrill")
if (character.HumanoidRootPart.Position - world.Shop.Floor.Position).Magnitude > 45 then
	check(snapshot and snapshot.Message and snapshot.Message:find("Loja") ~= nil, "Compra longe da loja recusada")
end
Game.moveTo(character, world.Shop.Floor.Position + H.Vector3.new(0, 3, 0))
local creditsBefore = snapshot and snapshot.Credits or 0
snapshot = act("BuyUpgrade", "TitaniumDrill")
check(snapshot and snapshot.Message ~= nil, "Compra de ferramenta respondida: " .. tostring(snapshot and snapshot.Message))
if creditsBefore >= Config.Upgrades.TitaniumDrill.Price then
	-- A compra pode concluir a missão "Tecnologia aprimorada" (recompensa na mesma resposta).
	check(snapshot.Credits < creditsBefore and snapshot.Credits >= creditsBefore - Config.Upgrades.TitaniumDrill.Price,
		"Ferramenta debitada (" .. creditsBefore .. " → " .. snapshot.Credits .. ")")
end
snapshot = act("BuyBackpack", Config.Backpacks[2].Id)
check(snapshot and snapshot.Message ~= nil, "Compra de mochila respondida: " .. tostring(snapshot and snapshot.Message))
act("EquipBackpack", Config.StartingBackpack)
act("BuyUpgrade", "NaoExiste")
act("BuyBackpack", 42)

-- Ovos só no OVNI.
snapshot = act("HatchEgg", "StarEgg")
if (character.HumanoidRootPart.Position - world.PetShop.Terminal.Position).Magnitude > 40 then
	check(snapshot and snapshot.Message and snapshot.Message:find("OVNI") ~= nil, "Ovo longe do OVNI recusado")
end
Game.moveTo(character, world.PetShop.Terminal.Position + H.Vector3.new(0, 0, 5))
snapshot = act("HatchEgg", "StarEgg")
check(snapshot and snapshot.Message ~= nil, "Ovo respondido: " .. tostring(snapshot and snapshot.Message))
act("HatchEgg", "StarEgg", Config.MultiOpen)
act("HatchEgg", "OvoFalso")
snapshot = act("EquipPet", "Lumini")
check(snapshot and snapshot.Message ~= nil, "Equipar pet respondido: " .. tostring(snapshot and snapshot.Message))
act("UnequipPet")
act("EquipPet", "Lumini")

-- Prêmio diário, venda automática, ajustes, fragmentos e renascimento.
snapshot = act("ClaimDaily")
check(snapshot and snapshot.DailyClaim ~= nil, "Prêmio diário concedido")
snapshot = act("ClaimDaily")
check(snapshot and snapshot.Tone == "warning", "Prêmio diário não repete no mesmo dia")
act("SetAutoSell", true)
act("SaveSettings", { Music = false, Sfx = true })
act("SaveSettings", "texto inválido")
act("BuyPerk", "Capacity")
act("BuyPerk", "Inexistente")
snapshot = act("Rebirth")
check(snapshot and snapshot.Message ~= nil, "Renascer respondido: " .. tostring(snapshot and snapshot.Message))
act(nil)
act("AcaoDesconhecida", { 1, 2, 3 })

-- Transmissor e hangar (configurados em segundo plano).
H.advance(1)
local transmitter = world.Cave:FindFirstChild("Transmitter")
local activate = transmitter and transmitter:FindFirstChild("ActivateTransmitter")
check(activate ~= nil, "Prompt do transmissor criado")
if activate then
	Game.moveTo(character, transmitter.Position + H.Vector3.new(0, 0, 4))
	activate.Triggered:Fire(player)
	H.advance(1.2)
	snapshot = lastSnapshot(player)
	check(snapshot and snapshot.Message ~= nil, "Transmissor respondido: " .. tostring(snapshot and snapshot.Message))
end
local hangarTerminal = world:FindFirstChild("Hangar") and world.Hangar:FindFirstChild("Terminal")
check(hangarTerminal and hangarTerminal:FindFirstChild("OpenHangar") ~= nil, "Prompt do hangar criado")
check(world.Shop.PurchaseDesk:FindFirstChild("OpenShop") ~= nil, "Prompt da loja criado")
check(world.PetShop.Terminal:FindFirstChild("OpenPets") ~= nil, "Prompt dos pets criado")

-- Autosave e placares rodam sem erro.
H.advance(200)
local board = ReplicatedStorage.LeaderboardData:GetAttribute("Lifetime")
check(type(board) == "string" and board:find("Explorador") ~= nil, "Placar publicado: " .. tostring(board))

-- ---------- Salvar, sair e voltar ----------
local finalCredits = lastSnapshot(player).Credits
local finalLevel = lastSnapshot(player).Level
Game.removePlayer(player)
H.advance(2)
local returning = Game.addPlayer(1001)
H.advance(2)
local loaded = lastSnapshot(returning)
check(loaded ~= nil, "Estado recarregado ao voltar")
check(loaded and loaded.Credits == finalCredits, "Créditos salvos e carregados (" .. tostring(finalCredits) .. ")")
check(loaded and loaded.Level == finalLevel, "Nível salvo e carregado")

-- Fechamento do servidor salva todos.
for _, callback in ipairs(H.closeCallbacks) do
	H.task.spawn(callback)
end
H.advance(3)

-- ---------- Resultado ----------
check((H.infiniteYields or 0) == 0, "Nenhum WaitForChild infinito")
print(string.format("\nErros de execução: %d | Falhas de verificação: %d | Avisos: %d",
	#H.errors, #failures, #H.warnings))
for _, message in ipairs(H.errors) do print("ERRO: " .. message) end
if #H.errors > 0 or #failures > 0 then
	error("Teste de jogabilidade do servidor falhou")
end
print("Teste de jogabilidade do servidor: OK")
