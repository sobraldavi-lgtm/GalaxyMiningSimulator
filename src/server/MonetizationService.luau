-- Compras com Robux: Game Passes e Developer Products.
--
-- Regras:
--  • Developer Products são concedidos SOMENTE em ProcessReceipt. O fechamento da
--    janela de compra no cliente nunca concede nada.
--  • Idempotência: o PurchaseId é gravado no mesmo perfil que a recompensa
--    (InventoryModel:GrantProduct). Só devolvemos PurchaseGranted depois que esse
--    perfil foi salvo. Se o jogador não está no servidor, o perfil não carregou ou
--    a gravação falhou, devolvemos NotProcessedYet e o Roblox repete o recibo depois.
--  • Passes: posse verificada no servidor (UserOwnsGamePassAsync) a cada entrada e
--    na confirmação de compra do próprio servidor (PromptGamePassPurchaseFinished).
--
-- As dependências são injetadas para permitir simular recibos fora do Studio
-- (tests/receipts.spec.luau). Premium.server.luau liga isto às APIs reais.
local MonetizationService = {}
MonetizationService.__index = MonetizationService

-- deps = {
--   Catalog = módulo Monetization,
--   Players = { GetPlayerByUserId = function(self, userId) },
--   Inventory = { GetInventory, Publish, SaveNow } (InventoryService),
--   OwnsPass = function(userId, passId) -> boolean (pode lançar erro),
--   Granted, NotProcessedYet = valores de Enum.ProductPurchaseDecision,
--   Now = function() -> número (os.time), Wait = function(seconds), Clock = os.clock,
--   Warn = função de aviso,
-- }
function MonetizationService.new(deps)
	local self = setmetatable({ deps = deps, processing = {}, productById = {}, passById = {} }, MonetizationService)
	for _, product in ipairs(deps.Catalog.Products) do
		if type(product.Id) == "number" and product.Id > 0 then self.productById[product.Id] = product end
	end
	for _, pass in ipairs(deps.Catalog.GamePasses) do
		if type(pass.Id) == "number" and pass.Id > 0 then self.passById[pass.Id] = pass end
	end
	return self
end

-- Espera o perfil do jogador carregar (até `timeout` segundos).
function MonetizationService:WaitForInventory(player, timeout)
	local deps = self.deps
	local deadline = deps.Clock() + timeout
	while true do
		local inventory = deps.Inventory.GetInventory(player)
		if inventory then return inventory end
		if deps.Clock() >= deadline or not player.Parent then return nil end
		deps.Wait(0.5)
	end
end

function MonetizationService:ProcessReceipt(info)
	local deps = self.deps
	local pending = deps.NotProcessedYet
	if type(info) ~= "table" then return pending end
	local product = self.productById[info.ProductId]
	if not product then
		deps.Warn("[Monetization] Produto sem configuração: " .. tostring(info.ProductId) .. ". Recibo mantido pendente.")
		return pending
	end
	local player = deps.Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return pending -- jogador ausente: o Roblox entrega o recibo quando ele voltar
	end
	local inventory = self:WaitForInventory(player, 20)
	if not inventory then
		return pending -- perfil não carregado: nunca conceder sobre dados não carregados
	end
	local purchaseId = tostring(info.PurchaseId)
	if self.processing[purchaseId] then
		return pending -- outra chamada do mesmo recibo ainda está gravando
	end
	self.processing[purchaseId] = true
	local ok, message = inventory:GrantProduct(product.Key, purchaseId, deps.Now())
	if not ok then
		self.processing[purchaseId] = nil
		deps.Warn("[Monetization] Recibo " .. purchaseId .. " não concedido: " .. tostring(message))
		return pending
	end
	if message then
		deps.Inventory.Publish(player, message, "success")
	end
	-- Confirma só depois de gravar o recibo junto com a recompensa.
	local saved = deps.Inventory.SaveNow(player)
	self.processing[purchaseId] = nil
	if saved then
		return deps.Granted
	end
	deps.Warn("[Monetization] Recibo " .. purchaseId .. " concedido mas não salvo; ficará pendente para nova tentativa.")
	return pending
end

-- Verifica todos os passes configurados. Em caso de erro da API, mantém o estado
-- atual e devolve false para nova tentativa mais tarde.
function MonetizationService:RefreshPasses(player)
	local deps = self.deps
	local inventory = deps.Inventory.GetInventory(player)
	if not inventory then return false end
	local complete, changed = true, false
	for passId, pass in pairs(self.passById) do
		local owned
		for attempt = 1, 3 do
			local ok, result = pcall(deps.OwnsPass, player.UserId, passId)
			if ok then
				owned = result == true
				break
			end
			if attempt < 3 then deps.Wait(attempt) end
		end
		if owned == nil then
			complete = false
		elseif inventory:HasPass(pass.Key) ~= owned then
			inventory:SetPass(pass.Key, owned)
			changed = true
		end
	end
	if changed then deps.Inventory.Publish(player) end
	return complete
end

-- Chamado pelo evento de servidor PromptGamePassPurchaseFinished.
function MonetizationService:OnPassPurchaseFinished(player, passId, purchased)
	local pass = self.passById[passId]
	if not purchased or not pass then return end
	local inventory = self:WaitForInventory(player, 20)
	if not inventory then return end
	if not inventory:HasPass(pass.Key) then
		inventory:SetPass(pass.Key, true)
		self.deps.Inventory.Publish(player, pass.Name .. " ativado! Obrigado pelo apoio.", "success")
	end
end

return MonetizationService
