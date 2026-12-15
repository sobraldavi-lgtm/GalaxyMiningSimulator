-- Simulação do fluxo de compras (ProcessReceipt e passes) com APIs falsas.
-- Não substitui o teste no Studio/servidor publicado; verifica as decisões.
-- Executar na raiz do projeto: luau tests/receipts.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local Base = require("../src/shared/Monetization")
local MonetizationService = require("../src/server/MonetizationService")
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end

-- Catálogo de teste com IDs fictícios (o real fica com Id = 0 até o dono configurar).
local function withIds(list, start)
	local copy = {}
	for index, item in ipairs(list) do
		local clone = table.clone(item)
		clone.Id = start + index
		copy[index] = clone
	end
	return copy
end
local Catalog = table.clone(Base)
Catalog.Products = withIds(Base.Products, 1000)
Catalog.GamePasses = withIds(Base.GamePasses, 2000)
local FRAGMENTS, MINING = 1001, 1002
local VIP_PASS = 2001

-- Mundo falso
local player = { UserId = 7, Parent = true }
local present = true
local inventory = InventoryModel.new(Config, Catalog)
local loaded = true
local stored = nil -- o "DataStore"
local saveWorks = true
local published = {}
local warnings = 0
local owns = {}
local ownsFails = false

local service = MonetizationService.new({
	Catalog = Catalog,
	Players = { GetPlayerByUserId = function(_, id) return present and id == player.UserId and player or nil end },
	Inventory = {
		GetInventory = function() return loaded and inventory or nil end,
		Publish = function(_, message) table.insert(published, message or "") end,
		SaveNow = function()
			if not saveWorks then return false end
			stored = inventory:Serialize()
			return true
		end,
	},
	OwnsPass = function(_, passId)
		if ownsFails then error("HTTP 500") end
		return owns[passId] == true
	end,
	Granted = "Granted", NotProcessedYet = "NotProcessedYet",
	Now = function() return 100 end,
	Wait = function() end,
	Clock = (function() local t = 0 return function() t += 1 return t end end)(),
	Warn = function() warnings += 1 end,
})

local function receipt(id, product)
	return { PurchaseId = id, ProductId = product or FRAGMENTS, PlayerId = player.UserId, CurrencySpent = 0 }
end

-- 1. Concessão normal
equal(service:ProcessReceipt(receipt("A")), "Granted", "Recibo concedido e salvo")
equal(inventory.fragments, 5, "Fragmentos concedidos")
equal(stored.Receipts.A, 100, "Recibo gravado junto com a recompensa")

-- 2. Reprocessar o mesmo recibo não duplica
equal(service:ProcessReceipt(receipt("A")), "Granted", "Repetição confirmada")
equal(inventory.fragments, 5, "Sem recompensa duplicada")

-- 3. Jogador ausente: pendente, nada concedido
present = false
equal(service:ProcessReceipt(receipt("B")), "NotProcessedYet", "Jogador ausente")
present = true

-- 4. Perfil não carregado (falha de carregamento): pendente
loaded = false
equal(service:ProcessReceipt(receipt("B")), "NotProcessedYet", "Perfil não carregado")
loaded = true
equal(inventory:HasReceipt("B"), false, "Nada concedido sem perfil")

-- 5. Falha ao salvar: pendente; a nova tentativa confirma sem duplicar
saveWorks = false
equal(service:ProcessReceipt(receipt("B")), "NotProcessedYet", "Gravação falhou")
equal(inventory.fragments, 10, "Concedido em memória (vai junto no próximo salvamento)")
saveWorks = true
equal(service:ProcessReceipt(receipt("B")), "Granted", "Nova tentativa confirma")
equal(inventory.fragments, 10, "Sem duplicar na nova tentativa")

-- 6. Servidor caiu antes de salvar: o perfil volta sem o recibo e ele é concedido uma vez
local snapshotBefore = stored
saveWorks = false
service:ProcessReceipt(receipt("C"))
inventory = InventoryModel.fromData(Config, snapshotBefore, Catalog) -- "reentrou" com os dados salvos
saveWorks = true
local before = inventory.fragments
equal(service:ProcessReceipt(receipt("C")), "Granted", "Recibo C reprocessado após reentrar")
equal(inventory.fragments, before + 5, "Concedido exatamente uma vez")
equal(service:ProcessReceipt(receipt("C")), "Granted", "Repetição")
equal(inventory.fragments, before + 5, "Sem duplicar")

-- 7. Produto desconhecido fica pendente
equal(service:ProcessReceipt(receipt("D", 9999)), "NotProcessedYet", "Produto não configurado")
assert(warnings > 0, "Aviso registrado no Output")

-- 8. Boost por recibo
equal(service:ProcessReceipt(receipt("E", MINING)), "Granted", "Boost concedido")
equal(inventory.boosts.Mining, 900, "15 min de boost")

-- 9. Passes: verificação no servidor, falha da API mantém o estado
owns[VIP_PASS] = true
equal(service:RefreshPasses(player), true, "Verificação completa")
equal(inventory:HasPass("VIP"), true, "VIP ativo")
ownsFails = true
equal(service:RefreshPasses(player), false, "API falhou: tentar depois")
equal(inventory:HasPass("VIP"), true, "Falha da API não remove o passe")
ownsFails = false
service:OnPassPurchaseFinished(player, 2002, true)
equal(inventory:HasPass("PetSlots"), true, "Compra de passe confirmada no servidor ativa o benefício")
service:OnPassPurchaseFinished(player, 2003, false)
equal(inventory:HasPass("BigBackpack"), false, "Compra cancelada não concede")
print("PASS: simulação de ProcessReceipt (idempotência, ausência, falhas) e passes.")
