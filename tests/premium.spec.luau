-- Testes de regra: vários pets, áreas, boosts, passes e recibos de produtos.
-- Executar na raiz do projeto: luau tests/premium.spec.luau
local InventoryModel = require("../src/server/InventoryModel")
local Config = require("../src/shared/MiningConfig")
local Monetization = require("../src/shared/Monetization")
local function equal(actual, expected, message)
	assert(actual == expected, message .. ": esperado " .. tostring(expected) .. ", recebido " .. tostring(actual))
end

-- ---------- O que a loja promete é o que o jogo entrega ----------
local function thousands(n)
	local value, count = string.format("%.0f", n), 1
	while count > 0 do value, count = string.gsub(value, "^(%d+)(%d%d%d)", "%1.%2") end
	return value
end
local sold = {}
for _, pass in ipairs(Monetization.GamePasses) do sold[pass.Key] = pass end
for _, product in ipairs(Monetization.Products) do sold[product.Key] = product end
local function says(key, piece) assert(string.find(sold[key].Benefit or sold[key].Note, piece, 1, true), key .. ": o texto não diz " .. piece) end
says("VIP", "+" .. math.round(sold.VIP.SaleBonus * 100) .. "%")
says("PetSlots", "+" .. sold.PetSlots.ExtraSlots .. " espaços")
says("PetSlots", "+" .. thousands(Config.PetSlots.BonusCap * 100) .. "%")
says("BigBackpack", "+" .. math.round(sold.BigBackpack.CapacityBonus * 100) .. "%")
says("MiningBoost", "Buraco")
local boosted = InventoryModel.new(Config, Monetization)
local plain = boosted:GetMiningPower()
boosted:AddBoost("Mining", 60)
equal(boosted:GetMiningPower(), plain * sold.MiningBoost.Multiplier, "O boost vale na mineração comum")
equal(boosted:GetMiningPower(true), plain, "O Buraco usa o poder sem boost")

-- ---------- Espaços de pet ----------
local p = InventoryModel.new(Config, Monetization)
equal(p:GetPetSlots(), 1, "Nível 1: 1 espaço")
p.ownedPets.Lumini, p.ownedPets.Rokko, p.ownedPets.Nebbi, p.ownedPets.Solari = true, true, true, true
equal(p:EquipPet("Lumini"), true, "Equipa Lumini")
equal(select(1, p:EquipPet("Rokko")), false, "Sem espaço livre")
equal(select(1, p:EquipPet("Lumini")), false, "Não equipa o mesmo pet duas vezes")
p.xp = 450 -- nível 4
equal(p:GetPetSlots(), 2, "Nível 4: 2 espaços (GDD)")
equal(p:EquipPet("Rokko"), true, "Segundo pet")
equal(p:GetPetBonus(), 0.25, "Bônus somados: 10% + 15%")
equal(p:GetMiningPower(), 6.25, "Poder 5 × 1,25")
p:SetPass("PetSlots", true)
equal(p:GetPetSlots(), 4, "Passe soma 2 espaços")
p:EquipBest()
equal(#p.equippedPets, 4, "Equipar melhor ocupa todos os espaços")
equal(p.equippedPets[1], "Solari", "Melhor primeiro")
equal(p:GetPetBonus(), 0.85, "40 + 20 + 15 + 10")
p.ownedPets.Glacio, p.ownedPets.Zapi = true, true
p:SetPass("PetSlots", true)
p.xp = 2200 -- nível 10
p:EquipBest()
equal(#p.equippedPets, 5, "3 espaços por nível + 2 do passe")
-- 40 + 32 + 25 + 20 + 15 = +132%: abaixo do teto.
equal(p:GetPetBonus(), 1.32, "Cinco melhores pets somados abaixo do teto")
p:SetPass("PetSlots", false)
equal(#p.equippedPets, 3, "Perder o passe remove os pets excedentes")
equal(p.equippedPets[1], "Solari", "Mantém os de maior bônus")
equal(p:UnequipPet("Solari"), true, "Guarda um pet")
equal(select(1, p:UnequipPet("Solari")), false, "Não guarda pet não equipado")
-- Formato antigo (v1) com um pet só é convertido.
local legacy = InventoryModel.fromData(Config, { OwnedPets = { Nebbi = true }, EquippedPet = "Nebbi" }, Monetization)
equal(legacy.equippedPets[1], "Nebbi", "Save v1: EquippedPet vira lista")
local roundTrip = InventoryModel.fromData(Config, p:Serialize(), Monetization)
equal(#roundTrip.equippedPets, 2, "Lista de pets salva e carregada (nível 10: 3 espaços, 2 usados)")
-- Com o passe, 4 pets salvos; ao carregar o passe ainda não foi verificado.
local owner = InventoryModel.new(Config, Monetization)
for _, id in ipairs({ "Lumini", "Rokko", "Nebbi", "Zapi" }) do owner.ownedPets[id] = true end
owner.xp = 450
owner:SetPass("PetSlots", true)
owner:EquipBest()
equal(#owner.equippedPets, 4, "4 pets com o passe")
local rejoin = InventoryModel.fromData(Config, owner:Serialize(), Monetization)
equal(#rejoin.equippedPets, 2, "Antes de verificar o passe: só os espaços do nível")
equal(#rejoin:Serialize().EquippedPets, 4, "Salvar antes da verificação não perde pets")
rejoin:SetPass("PetSlots", true)
equal(#rejoin.equippedPets, 4, "Passe verificado: pets restaurados")
rejoin:UnequipPet("Lumini")
equal(#rejoin:Serialize().EquippedPets, 3, "Troca manual descarta a lista antiga")
print("PASS: espaços de pet, bônus somado e limite, passe e formato antigo.")

-- ---------- Áreas ----------
local z = InventoryModel.new(Config, Monetization)
equal(z:CanMineOre("Iron"), true, "Campo Inicial liberado")
equal(z:CanMineOre("Silver"), false, "Minas do Leste bloqueadas")
equal(select(1, z:UnlockZone("West")), false, "Abismo exige a área anterior")
z.credits = 5000
equal(select(1, z:UnlockZone("East")), false, "Leste exige nível 2")
z.xp = 100
equal(z:UnlockZone("East"), true, "Libera Leste no nível 2 com 1.000")
equal(z.credits, 4000, "Desconta o preço")
equal(select(1, z:UnlockZone("East")), false, "Não cobra duas vezes")
equal(z:CanMineOre("Gold"), true, "Ouro liberado")
z.xp = 700
equal(select(1, z:UnlockZone("West")), false, "Abismo: faltam Créditos")
equal(z.credits, 4000, "Falha não desconta")
z.credits = 60000
equal(z:UnlockZone("West"), true, "Libera Abismo")
z:Rebirth()
equal(z:CanMineOre("Diamond"), true, "Áreas mantidas ao renascer")
local zLoaded = InventoryModel.fromData(Config, z:Serialize(), Monetization)
equal(zLoaded:CanMineOre("Ruby"), true, "Áreas salvas")
local fake = InventoryModel.fromData(Config, { Zones = { East = "sim", Moon = true } }, Monetization)
equal(fake:CanMineOre("Silver"), false, "Valor inválido não libera área")
print("PASS: áreas com nível, preço, ordem, renascimento e salvamento.")

-- ---------- Passes ----------
local v = InventoryModel.new(Config, Monetization)
v:Add("Crystal")
v:SetPass("VIP", true)
equal(v:Sell(), 33, "VIP: 30 × 1,10")
equal(v.capacity, 20, "Capacidade base")
v:SetPass("BigBackpack", true)
equal(v.capacity, 30, "Mochila Dimensional: +50%")
equal(v:SetPass("Inexistente", true), false, "Passe desconhecido recusado")
equal(v:Serialize().Passes, nil, "Passes não são salvos (verificados a cada sessão)")
print("PASS: passes VIP e Mochila Dimensional.")

-- ---------- Produtos e recibos ----------
local r = InventoryModel.new(Config, Monetization)
local ok, message = r:GrantProduct("FragmentPack", "receipt-1", 100)
equal(ok, true, "Concede pacote")
equal(r.fragments, 5, "Fragmentos do pacote")
equal(r.credits, 0, "Nenhum Crédito vendido por Robux")
assert(message and message:find("5"), "Mensagem informa o valor")
ok, message = r:GrantProduct("FragmentPack", "receipt-1", 101)
equal(ok, true, "Recibo repetido é confirmado")
equal(message, nil, "…sem nova mensagem")
equal(r.fragments, 5, "…e sem recompensa duplicada")
-- Recibo salvo junto com a recompensa: após recarregar, continua sem duplicar.
local reloaded = InventoryModel.fromData(Config, r:Serialize(), Monetization)
equal(reloaded:HasReceipt("receipt-1"), true, "Recibo persistido")
reloaded:GrantProduct("FragmentPack", "receipt-1", 102)
equal(reloaded.fragments, 5, "Reprocessar após recarregar não duplica")
-- Falha de gravação: dados antigos não têm o recibo → a concessão é refeita uma vez.
local stale = InventoryModel.fromData(Config, InventoryModel.new(Config, Monetization):Serialize(), Monetization)
stale:GrantProduct("FragmentPack", "receipt-1", 103)
equal(stale.fragments, 5, "Sem gravação anterior, o recibo é concedido de novo (uma vez)")
equal(select(1, r:GrantProduct("Nada", "receipt-2", 1)), false, "Produto desconhecido")
equal(r:HasReceipt("receipt-2"), false, "Produto desconhecido não registra recibo")
equal(select(1, r:GrantProduct("FragmentPack", "", 1)), false, "Recibo vazio recusado")

-- Boosts: somam tempo, têm teto e só correm com o jogador online.
local b = InventoryModel.new(Config, Monetization)
b:GrantProduct("MiningBoost", "m1", 1)
equal(b.boosts.Mining, 900, "15 minutos")
equal(b:GetMiningPower(), 10, "Poder ×2")
b:GrantProduct("MiningBoost", "m2", 2)
equal(b.boosts.Mining, 1800, "Compra repetida soma tempo")
for index = 1, 20 do b:GrantProduct("MiningBoost", "x" .. index, 2 + index) end
equal(b.boosts.Mining, Monetization.MaxBoostSeconds, "Limite de 4 horas")
b:GrantProduct("CoinBoost", "c1", 30)
b:Add("Iron")
equal(b:Sell(), 10, "Boost de Créditos dobra a venda")
local bLoaded = InventoryModel.fromData(Config, b:Serialize(), Monetization)
equal(bLoaded.boosts.Coins, 900, "Tempo restante salvo (pausado offline)")
equal(bLoaded:TickBoosts(899), false, "Ainda ativo")
equal(bLoaded:TickBoosts(1), true, "Terminou")
equal(bLoaded.boosts.Coins, nil, "Boost removido ao terminar")
bLoaded:Add("Iron")
equal(bLoaded:Sell(), 5, "Sem boost, valor normal")
local hacked = InventoryModel.fromData(Config, { Boosts = { Mining = 1e12, God = 50 } }, Monetization)
equal(hacked.boosts.Mining, Monetization.MaxBoostSeconds, "Tempo salvo limitado ao teto")
equal(hacked.boosts.God, nil, "Tipo de boost desconhecido descartado")
-- Histórico de recibos limitado.
local many = InventoryModel.new(Config, Monetization)
for index = 1, Monetization.ReceiptHistory + 5 do many:GrantProduct("CoinBoost", "r" .. index, index) end
local total = 0
for _ in pairs(many.receipts) do total += 1 end
equal(total, Monetization.ReceiptHistory, "Histórico limitado")
equal(many:HasReceipt("r1"), false, "Mais antigo descartado")
equal(many:HasReceipt("r" .. (Monetization.ReceiptHistory + 5)), true, "Mais recente mantido")
print("PASS: produtos idempotentes, boosts com teto e tempo salvo.")

-- Nenhum produto vende Créditos (moeda dos ovos aleatórios).
for _, product in ipairs(Monetization.Products) do
	assert(product.Kind ~= "Credits", "Produto não pode vender Créditos: " .. product.Key)
end

-- IDs: números inteiros informados pelo dono, um por item (0 = fora da loja).
local seen, filled = {}, 0
for _, list in ipairs({ Monetization.GamePasses, Monetization.Products }) do
	for _, item in ipairs(list) do
		assert(type(item.Id) == "number" and item.Id >= 0 and item.Id % 1 == 0, item.Key .. ": ID precisa ser um número inteiro")
		if item.Id > 0 then
			assert(not seen[item.Id], item.Key .. " repete o ID de " .. tostring(seen[item.Id]))
			seen[item.Id], filled = item.Key, filled + 1
		end
	end
end

-- Conferência dos IDs no Studio: acha passe no lugar de produto, IDs trocados e item sem preço.
local ProductInfo = require("../src/client/ProductInfo")
local catalog = {
	GamePasses = { { Key = "A", Id = 1, Name = "Passe A" }, { Key = "B", Id = 2, Name = "Passe B" }, { Key = "Off", Id = 0, Name = "Desligado" } },
	Products = { { Key = "C", Id = 3, Name = "Produto C" }, { Key = "D", Id = 4, Name = "Produto D" }, { Key = "E", Id = 5, Name = "Produto E" } },
}
local function problems(store)
	local found = {}
	for _, result in ipairs(ProductInfo.check(catalog, function(id, kind)
		local entry = store[id]
		if not entry or entry.Kind ~= kind then error("não encontrado") end
		return entry
	end)) do found[result.Item.Key] = result.Problem or "certo" end
	return found
end
local function entry(kind, name, price) return { Kind = kind, Name = name, PriceInRobux = price } end
local good = problems({ entry("GamePass", "Passe A", 10), entry("GamePass", "Outro nome", 20), entry("Product", "Produto C", 5), entry("Product", "Produto D", 5), entry("Product", "Produto E", 5) })
equal(good.A, "certo", "Passe certo") equal(good.B, "certo", "Nome diferente não reprova") equal(good.C, "certo", "Produto certo") equal(good.Off, nil, "Sem ID fica de fora")
local bad = problems({ entry("GamePass", "Passe B", 10), entry("GamePass", "Passe B", nil), entry("GamePass", "Produto C", 5), nil, entry("Product", "Produto E", 5) })
assert(string.find(bad.A, "outro item", 1, true), "IDs trocados") assert(string.find(bad.B, "sem preço", 1, true), "Item sem preço")
assert(string.find(bad.C, "criado como passe", 1, true), "Passe no lugar de produto") assert(string.find(bad.D, "não respondeu", 1, true), "ID desconhecido")
equal(bad.E, "certo", "Os outros continuam certos")
print("PASS: " .. filled .. " IDs de monetização preenchidos, sem repetição, e a conferência acha os errados.")
