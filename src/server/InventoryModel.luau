-- Regras de inventário independentes das APIs do Studio.
local InventoryModel = {}
InventoryModel.__index = InventoryModel

local function findBackpack(config, id)
	for index, backpack in ipairs(config.Backpacks) do
		if backpack.Id == id then
			return backpack, index
		end
	end
	return nil
end

local function findPet(config, id)
	for _, pet in ipairs(config.Pets) do
		if pet.Id == id then
			return pet
		end
	end
	return nil
end

local EMPTY_MONETIZATION = table.freeze({ GamePasses = {}, Products = {}, MaxBoostSeconds = 0, ReceiptHistory = 200 })

-- monetization (opcional): módulo Monetization com os efeitos dos passes e produtos.
function InventoryModel.new(config, monetization)
	local starting = findBackpack(config, config.StartingBackpack)
	return setmetatable({
		config = config,
		monetization = monetization or EMPTY_MONETIZATION,
		items = {},
		weight = 0,
		credits = 0,
		capacity = starting.Capacity,
		backpackId = starting.Id,
		ownedBackpacks = { [starting.Id] = true },
		power = config.Power,
		trainingPower = 0,
		trainingClicks = 0,
		toolName = "Extrator Básico",
		toolId = "Basic",
		toolLevel = 0, -- reforços da ferramenta equipada (Config.Reinforce)
		backpackName = starting.Name,
		ownedUpgrades = {},
		ownedPets = {},
		equippedPets = {}, -- lista de ids, sem repetição, limitada por GetPetSlots
		zones = { Starter = true },
		boosts = {}, -- [tipo] = segundos restantes (correm só com o jogador online)
		passes = {}, -- [chave] = true; verificado no servidor a cada sessão (não salvo)
		receipts = {}, -- [PurchaseId] = os.time() da concessão (idempotência)
		-- Progressão (salva entre sessões).
		xp = 0,
		fragments = 0,
		missionIndex = 1,
		missionProgress = 0,
		rebirths = 0,
		lifetimeCredits = 0,
		purchases = 0,
		settings = {},
		pity = {},
		dailyStreak = 0,
		dailyLastDay = 0,
		autoSell = false,
		contracts = {},
		perks = {},
		playSeconds = 0, -- tempo de jogo em segundos, só online
		petCopies = {}, -- [pet] = repetidos guardados para a fusão (Config.PetFusion)
		petLevels = {}, -- [pet] = nível de fusão (1 = Ouro, 2 = Cristal, 3 = Galáxia)
		relics = {}, -- [mundo] = 1 (guardião vencido) ou 2 (vencido sem levar golpe)
		lessons = {}, -- [mundo] = derrotas seguidas contra o guardião (Config.Guardian.LessonPower)
		pitBest = 0, -- andar mais fundo do Buraco Sem Fundo
		pitLessons = 0, -- derrotas para o Rochedo que segura o recorde (Config.Pit.LessonPower)
		cores = 0, -- Núcleos: moeda que só o Buraco (e as expedições) dá
		sky = {}, -- [estrela] = true (Config.Sky)
		expeditions = {}, -- { Pet, Option, EndsAt, Credits, Cores }
		pot = { Done = 0, Progress = 0, ReadyAt = 0 }, -- pedidos da Vó (Config.Pot); ReadyAt em segundos de jogo
		daily = { Day = 0, Tries = 0, Best = 0, Stamps = 0 }, -- desafio do dia (Config.Pit.Daily)
		stamps = 0, -- Selos somados de todos os dias
		hat = nil, -- chapéu em uso (Config.Hats)
		knownHats = {}, -- chapéus já anunciados; não salvo (sai dos Selos e da panela)
		worldEvent = nil, -- evento do servidor em andamento (Config.WorldEvents); não salvo
	}, InventoryModel)
end

function InventoryModel:CanFit(oreType)
	local ore = self.config.Ores[oreType]
	return ore ~= nil and self.weight + ore.Weight <= self.capacity
end

-- Cheia de verdade: não cabe mais o minério que o jogador está quebrando (com
-- cristal, de peso 3, a mochila de 20 para em 18). Com a venda automática ligada
-- nunca conta como cheia: o próximo golpe vende e segue.
function InventoryModel:IsFull()
	if self.weight <= 0 or self:CanAutoSell() then return false end
	return self.weight >= self.capacity or (self.lastOre ~= nil and not self:CanFit(self.lastOre))
end

local function findPerk(config, id)
	for _, perk in ipairs(config.Perks) do
		if perk.Id == id then return perk end
	end
	return nil
end

-- Bônus acumulado de uma melhoria de Fragmentos (0 se não comprada).
function InventoryModel:PerkBonus(id)
	local perk = findPerk(self.config, id)
	return perk and (self.perks[id] or 0) * perk.PerLevel or 0
end

-- ---------- Passes, produtos e boosts ----------

local function findPass(monetization, key)
	for _, pass in ipairs(monetization.GamePasses) do
		if pass.Key == key then return pass end
	end
	return nil
end

-- Soma de um campo numérico de todos os passes que o jogador possui.
function InventoryModel:PassBonus(field)
	local total = 0
	for key in pairs(self.passes) do
		local pass = findPass(self.monetization, key)
		if pass and type(pass[field]) == "number" then total += pass[field] end
	end
	return total
end

function InventoryModel:HasPass(key)
	return self.passes[key] == true
end

-- Define a posse de um passe (decidida pelo servidor) e reaplica os efeitos.
function InventoryModel:SetPass(key, owned)
	if not findPass(self.monetization, key) then return false end
	self.passes[key] = owned and true or nil
	self:RefreshCapacity()
	self:TrimPets()
	self:RestorePets()
	return true
end

-- Pets salvos que não couberam ao carregar (passes ainda não verificados) voltam
-- quando há espaço. Qualquer troca manual de pets descarta essa lista.
function InventoryModel:RestorePets()
	if not self.savedPets then return end
	local slots = self:GetPetSlots()
	for _, id in ipairs(self.savedPets) do
		if #self.equippedPets >= slots then break end
		if self.ownedPets[id] and not self:IsPetEquipped(id) and not self:IsPetAway(id) then table.insert(self.equippedPets, id) end
	end
end

function InventoryModel:BoostMultiplier(kind)
	if (self.boosts[kind] or 0) <= 0 then return 1 end
	for _, product in ipairs(self.monetization.Products) do
		if product.Kind == "Boost" and product.Boost == kind then return product.Multiplier end
	end
	return 1
end

function InventoryModel:AddBoost(kind, seconds)
	local limit = self.monetization.MaxBoostSeconds or 0
	self.boosts[kind] = math.min(limit, (self.boosts[kind] or 0) + seconds)
end

-- Desconta o tempo dos boosts ativos; devolve true se algum terminou agora.
function InventoryModel:TickBoosts(dt)
	local ended = false
	for kind, remaining in pairs(self.boosts) do
		local left = remaining - dt
		if left <= 0 then
			self.boosts[kind] = nil
			ended = true
		else
			self.boosts[kind] = left
		end
	end
	return ended
end

-- ---------- Pets equipados ----------

function InventoryModel:GetPetSlots()
	local settings = self.config.PetSlots
	local slots = settings.Base
	local level = self:GetLevel()
	for _, step in ipairs(settings.ByLevel) do
		if level >= step.Level then slots = math.max(slots, step.Slots) end
	end
	return slots + self:PassBonus("ExtraSlots")
end

-- Bônus de um pet no nível de fusão em que ele está.
function InventoryModel:PetValue(id)
	local pet = findPet(self.config, id)
	local level = self.config.PetFusion.Levels[self.petLevels[id] or 0]
	return pet and pet.Bonus * (1 + (level and level.Bonus or 0)) or 0
end

-- Fusões já feitas (soma dos níveis).
function InventoryModel:FusionCount()
	local total = 0
	for _, level in pairs(self.petLevels) do total += level end
	return total
end

-- Quantos repetidos ainda servem para este pet: zero no último nível.
function InventoryModel:CopyRoom(id)
	local fusion = self.config.PetFusion
	return (#fusion.Levels - (self.petLevels[id] or 0)) * fusion.Copies - (self.petCopies[id] or 0)
end

function InventoryModel:CanFuse(id)
	local fusion = self.config.PetFusion
	return self.ownedPets[id] == true and (self.petLevels[id] or 0) < #fusion.Levels and (self.petCopies[id] or 0) >= fusion.Copies
end

-- Põe o pet em campo se houver vaga ou se ele for melhor que o equipado mais fraco.
function InventoryModel:EquipIfBetter(id)
	if self:IsPetEquipped(id) or self:IsPetAway(id) then return false end
	if #self.equippedPets < self:GetPetSlots() then
		table.insert(self.equippedPets, id)
		return true
	end
	local weakest, weakestIndex
	for index, other in ipairs(self.equippedPets) do
		local value = self:PetValue(other)
		if not weakest or value < weakest then weakest, weakestIndex = value, index end
	end
	if not weakest or self:PetValue(id) <= weakest then return false end
	self.equippedPets[weakestIndex] = id
	return true
end

-- Vez de quem na máquina: o pet mais forte que já dá para fundir ou, se nenhum dá, o que tem
-- mais repetidos (empate: o mais forte). Ready = quantos já dão. nil = nenhum repetido guardado.
function InventoryModel:NextFusion()
	local copies = self.config.PetFusion.Copies
	local best, bestCount, bestValue, ready = nil, 0, 0, 0
	for id, amount in pairs(self.petCopies) do
		local counted, value = math.min(amount, copies), self:PetValue(id)
		if counted >= copies then ready += 1 end
		if counted > bestCount or counted == bestCount and value > bestValue then best, bestCount, bestValue = id, counted, value end
	end
	return best and { PetId = best, Copies = bestCount, Ready = ready } or nil
end

-- Funde o pet da vez. Devolve { PetId, Level, Equipped }.
function InventoryModel:Fuse()
	local fusion, turn = self.config.PetFusion, self:NextFusion()
	if not turn then return false, "Você ainda não tem pets repetidos. Eles saem nos ovos dos OVNIs." end
	local chosen = findPet(self.config, turn.PetId)
	if not self:CanFuse(turn.PetId) then
		return false, "Faltam " .. fusion.Copies - turn.Copies .. " repetidos de " .. chosen.Name .. " para a fusão."
	end
	local id = chosen.Id
	local copies = self.petCopies[id] - fusion.Copies
	self.petCopies[id] = copies > 0 and copies or nil
	self.petLevels[id] = (self.petLevels[id] or 0) + 1
	local level = self.petLevels[id]
	local equipped = self:EquipIfBetter(id)
	return true, chosen.Name .. " " .. fusion.Levels[level].Name .. "! Agora dá +" .. math.round(self:PetValue(id) * 100) .. "% de poder.",
		{ PetId = id, Level = level, Equipped = equipped }
end

-- Soma dos bônus dos pets equipados, com a fusão, limitada a PetSlots.BonusCap.
function InventoryModel:GetPetBonus()
	local total = 0
	for _, id in ipairs(self.equippedPets) do total += self:PetValue(id) end
	return math.min(math.round(total * 1000) / 1000, self.config.PetSlots.BonusCap)
end

function InventoryModel:IsPetAway(id)
	for _, trip in ipairs(self.expeditions) do
		if trip.Pet == id then return true end
	end
	return false
end

function InventoryModel:IsPetEquipped(id)
	return table.find(self.equippedPets, id) ~= nil
end

-- Remove pets além do limite (ex.: passe perdido); mantém os de maior bônus.
function InventoryModel:TrimPets()
	local slots = self:GetPetSlots()
	if #self.equippedPets <= slots then return end
	table.sort(self.equippedPets, function(a, b)
		return self:PetValue(a) > self:PetValue(b)
	end)
	while #self.equippedPets > slots do table.remove(self.equippedPets) end
end

-- ---------- Relíquias e evento de mundo ----------

local function findGuardian(config, id)
	for _, guardian in ipairs(config.Guardians) do
		if guardian.Id == id then return guardian end
	end
	return nil
end

-- Poder permanente das relíquias dos guardiões vencidos.
function InventoryModel:RelicBonus()
	local settings = self.config.Guardian
	local total = 0
	for _, tier in pairs(self.relics) do
		total += tier >= 2 and settings.GoldRelicPower or settings.RelicPower
	end
	if self:HasScarf() then total += self.config.Pit.Scarf.Power end
	return math.round(total * 100) / 100
end

-- Cada derrota para um guardião ensina os golpes dele: mais dano só contra ele, até vencer.
function InventoryModel:LessonBonus(id)
	return (self.lessons[id] or 0) * self.config.Guardian.LessonPower
end

function InventoryModel:LearnLesson(id)
	if not findGuardian(self.config, id) then return 0 end
	self.lessons[id] = math.min((self.lessons[id] or 0) + 1, self.config.Guardian.LessonMax)
	return self:LessonBonus(id)
end

-- ---------- Constelações (Config.Sky) ----------

-- Soma de um campo das estrelas acesas e das constelações completas.
function InventoryModel:SkyBonus(field)
	local total = 0
	for _, group in ipairs(self.config.Sky) do
		local lit = 0
		for _, star in ipairs(group.Stars) do
			if self.sky[star.Id] then
				lit += 1
				total += star[field] or 0
			end
		end
		if lit == #group.Stars then total += group.Complete[field] or 0 end
	end
	return math.round(total * 100) / 100
end

function InventoryModel:SkyCount()
	local total = 0
	for _ in pairs(self.sky) do total += 1 end
	return total
end

-- Acende uma estrela com Núcleos: só a próxima de cada constelação.
function InventoryModel:LightStar(id)
	for _, group in ipairs(self.config.Sky) do
		for index, star in ipairs(group.Stars) do
			if star.Id == id then
				if self.sky[id] then return false, "Essa estrela já está acesa." end
				local before = group.Stars[index - 1]
				if before and not self.sky[before.Id] then return false, "Acenda antes a estrela anterior de " .. group.Name .. "." end
				if self.cores < star.Cost then return false, "Faltam " .. (star.Cost - self.cores) .. " Núcleos. Eles saem do " .. self.config.Pit.Name .. "." end
				self.cores -= star.Cost
				self.sky[id] = true
				self:RefreshCapacity()
				local whole = index == #group.Stars
				return true, whole and "Constelação " .. group.Name .. " completa! " .. star.Text .. " e " .. group.Complete.Text .. "."
					or "Estrela acesa: " .. star.Text .. ".", whole
			end
		end
	end
	return false, "Estrela desconhecida."
end

-- ---------- Buraco Sem Fundo ----------

-- A Vó dá o cachecol a quem chega ao fundo.
function InventoryModel:HasScarf()
	return self.pitBest >= self.config.Pit.Bottom
end

-- Força (poder de mineração) que um andar pede: igual por igual entre os pontos da
-- configuração e, depois do último, sempre um tanto a mais por andar.
function InventoryModel.PitPowerAt(config, depth)
	local settings = config.Pit
	local points = settings.Power
	for index = 2, #points do
		local from, to = points[index - 1], points[index]
		if depth <= to[1] then
			return from[2] * (to[2] / from[2]) ^ ((depth - from[1]) / (to[1] - from[1]))
		end
	end
	local last = points[#points]
	return last[2] * settings.PowerAfter ^ (depth - last[1])
end

-- Andar que combina com a força atual do jogador (sem contar cartas).
function InventoryModel:PitLevel()
	local power, depth = self:PitPower(), 0
	while depth < self.pitBest + 60 and InventoryModel.PitPowerAt(self.config, depth + 1) <= power do depth += 1 end
	return depth
end

-- De que andar a próxima descida começa, sempre logo depois de uma parada: um pouco
-- acima do recorde, ou mais acima ainda se a força caiu (depois de renascer).
function InventoryModel:PitStart()
	local settings = self.config.Pit
	return math.max(0, math.min(self.pitBest - settings.Checkpoint, self:PitLevel()) // settings.Stop * settings.Stop)
end

-- O que as constelações mudam dentro do Buraco.
function InventoryModel:PitPerks()
	return { Time = self:SkyBonus("PitTime"), Floor = self:SkyBonus("PitFloor"), Rerolls = self:SkyBonus("PitReroll"),
		Treasure = self:SkyBonus("PitTreasure"), Keep = self:SkyBonus("PitKeep"), Cards = self:SkyBonus("PitCard"), Choices = self:SkyBonus("PitChoices") }
end

-- Dentro do Buraco o boost pago não vale: o recorde é o mesmo jogo para todos.
function InventoryModel:PitPower()
	return self:GetMiningPower(true)
end

-- Andar vencido: guarda o recorde na hora, mesmo que a descida termine mal.
-- Devolve se é recorde e as missões concluídas.
function InventoryModel:ReachDepth(depth)
	if depth <= self.pitBest then return false, {} end
	if depth // self.config.Pit.Boss > self.pitBest // self.config.Pit.Boss then self.pitLessons = 0 end -- venceu o Rochedo
	self.pitBest = depth
	return true, self:Progress(nil)
end

-- Força extra contra o próximo Rochedo, aprendida perdendo para ele.
function InventoryModel:PitLesson()
	return self.pitLessons * self.config.Pit.LessonPower
end

function InventoryModel:LearnPit()
	self.pitLessons = math.min(self.pitLessons + 1, self.config.Pit.LessonMax)
	return self:PitLesson()
end

-- Quanto o tesouro (contado em minérios) vale em Créditos agora.
function InventoryModel:PitCredits(ores)
	return math.floor(self:BestViableOre().Value * ores * self:GetSaleMultiplier())
end

-- Fim de uma descida: Núcleos, Créditos (em minérios) e XP. Devolve o prêmio e o nível novo.
function InventoryModel:FinishPit(cores, ores, floors)
	cores = math.floor(cores)
	local paid = self:PitCredits(ores)
	self.cores += cores
	self.credits += paid
	self.lifetimeCredits += paid
	self.rewardedCredits = (self.rewardedCredits or 0) + paid
	return { Cores = cores, Credits = paid }, self:AddXp(math.floor(floors * self.config.Pit.Xp * self:EventFactor("Xp")))
end

-- ---------- Pedidos da Vó ----------

-- Pedido em aberto e segundos de jogo até ela ligar de novo (0 = já ligou). nil = nada a pedir.
function InventoryModel:PotRequest()
	local settings = self.config.Pot
	local item = self.pitBest >= settings.From and settings.Items[self.pot.Done + 1] or nil
	return item, item and math.max(0, self.pot.ReadyAt - self.playSeconds) or 0
end

-- Minério quebrado: conta para o pedido em aberto. Devolve o ingrediente quando ele se completa.
function InventoryModel:PotMine(oreType)
	local item, wait = self:PotRequest()
	if not item or wait > 0 or item.Ore ~= oreType then return nil end
	local pot, settings = self.pot, self.config.Pot
	pot.Progress += 1
	if pot.Progress < item.Count then return nil end
	pot.Done += 1
	pot.Progress = 0
	pot.ReadyAt = self.playSeconds + settings.Wait
	local paid = math.floor(self:BestViableOre().Value * settings.RewardOres * self:GetSaleMultiplier())
	self.credits += paid
	self.lifetimeCredits += paid
	self.rewardedCredits = (self.rewardedCredits or 0) + paid
	return { Name = item.Name, Index = pot.Done, Total = #settings.Items, Credits = paid, Hats = self:NewHats() }
end

-- ---------- Desafio do dia e chapéus ----------

-- Gasta uma tentativa de hoje. Devolve false quando acabaram.
function InventoryModel:StartDaily(today)
	if self.daily.Day ~= today then self.daily = { Day = today, Tries = 0, Best = 0, Stamps = 0 } end
	if self.daily.Tries >= self.config.Pit.Daily.Tries then return false end
	self.daily.Tries += 1
	return true
end

-- score = PitRun:Score(). Selos valem pelo melhor do dia: melhorar soma só a diferença.
function InventoryModel:FinishDaily(day, score)
	local daily = self.daily
	if daily.Day ~= day then return nil end
	local record = score > daily.Best
	daily.Best = math.max(daily.Best, score)
	local earned = 0
	for _, floors in ipairs(self.config.Pit.Daily.Stamps) do if daily.Best // 100 >= floors then earned += 1 end end
	local new = math.max(0, earned - daily.Stamps)
	daily.Stamps += new
	self.stamps += new
	return { Score = score, Best = daily.Best, Record = record, Stamps = new, Total = self.stamps, Tries = daily.Tries, Hats = self:NewHats() }
end

function InventoryModel:HasHat(id)
	for _, hat in ipairs(self.config.Hats) do
		if hat.Id == id then
			return hat.Pot and self.pot.Done >= #self.config.Pot.Items or hat.Stamps ~= nil and self.stamps >= hat.Stamps
		end
	end
	return false
end

-- Chapéus que o jogador ganhou desde a última conta. O primeiro já vai para a cabeça.
function InventoryModel:NewHats()
	local new = {}
	for _, hat in ipairs(self.config.Hats) do
		if self:HasHat(hat.Id) and not self.knownHats[hat.Id] then
			self.knownHats[hat.Id] = true
			table.insert(new, hat.Id)
		end
	end
	if #new > 0 and not self.hat then self.hat = new[1] end
	return new
end

-- id = nil tira o chapéu.
function InventoryModel:SetHat(id)
	if id ~= nil and not self:HasHat(id) then return false, "Esse chapéu ainda não é seu." end
	self.hat = id
	return true
end

-- ---------- Expedições de pets ----------

function InventoryModel:ExpeditionSlots()
	return self.config.Expeditions.Slots + self:SkyBonus("Trips")
end

local function findOption(config, id)
	for _, option in ipairs(config.Expeditions.Options) do
		if option.Id == id then return option end
	end
	return nil
end

-- Prêmio de mandar este pet agora: { Credits, Cores }.
function InventoryModel:ExpeditionPay(petId, optionId)
	local settings = self.config.Expeditions
	local pet, option = findPet(self.config, petId), findOption(self.config, optionId)
	if not pet or not option then return nil end
	local worth = (settings.RarityPay[pet.Rarity] or 1) + (self.petLevels[petId] or 0) * settings.LevelPay
	local ores = option.Minutes * settings.OresPerMinute * option.Rate * worth
	return { Credits = math.floor(self:BestViableOre().Value * ores * self:GetSaleMultiplier()), Cores = math.floor(option.Cores * worth) }
end

-- now = os.time() do servidor. Pet equipado sai do lado do jogador para viajar.
function InventoryModel:SendPet(petId, optionId, now)
	local settings = self.config.Expeditions
	if not self:IsZoneUnlocked(settings.Zone) then return false, "As expedições abrem junto com o Abismo do Oeste." end
	local pet, option = findPet(self.config, petId), findOption(self.config, optionId)
	if not pet or not self.ownedPets[petId] then return false, "Você não possui esse pet." end
	if not option then return false, "Expedição desconhecida." end
	if self:IsPetAway(petId) then return false, pet.Name .. " já está viajando." end
	if #self.expeditions >= self:ExpeditionSlots() then return false, "Todas as vagas de expedição estão ocupadas." end
	local pay = self:ExpeditionPay(petId, optionId)
	local index = table.find(self.equippedPets, petId)
	if index then
		table.remove(self.equippedPets, index)
		self.savedPets = nil
	end
	table.insert(self.expeditions, { Pet = petId, Option = optionId, EndsAt = now + option.Minutes * 60, Credits = pay.Credits, Cores = pay.Cores })
	return true, pet.Name .. " saiu em expedição: " .. option.Name .. "."
end

function InventoryModel:ClaimExpedition(petId, now)
	for index, trip in ipairs(self.expeditions) do
		if trip.Pet == petId then
			if now < trip.EndsAt then return false, "Essa expedição ainda não voltou." end
			table.remove(self.expeditions, index)
			self.cores += trip.Cores
			self.credits += trip.Credits
			self.lifetimeCredits += trip.Credits
			self.rewardedCredits = (self.rewardedCredits or 0) + trip.Credits
			return true, findPet(self.config, petId).Name .. " voltou com a mochila cheia!", { Credits = trip.Credits, Cores = trip.Cores }
		end
	end
	return false, "Esse pet não está viajando."
end

-- Fator do evento em andamento para um campo (Sale, Power, Xp, GoldFactor); 1 sem evento.
function InventoryModel:EventFactor(field)
	return self.worldEvent and self.worldEvent[field] or 1
end

function InventoryModel:GetMiningPower(withoutBoost)
	local multiplier = (1 + self:GetPetBonus()) * (1 + self:PerkBonus("Power")) * (1 + self:RelicBonus())
		* (1 + self:SkyBonus("Power")) * (withoutBoost and 1 or self:BoostMultiplier("Mining")) * self:EventFactor("Power")
	local tool = self.power * (1 + self.toolLevel * self.config.Reinforce.Bonus)
	return math.round(tool * multiplier * 100) / 100 + self:GetTrainingPower()
end

-- Preço do próximo reforço da ferramenta equipada; nil sem ferramenta comprada ou no máximo.
function InventoryModel:ReinforceCost()
	local tool = self.config.Upgrades[self.toolId]
	local share = self.config.Reinforce.Costs[self.toolLevel + 1]
	return tool and share and math.round(tool.Price * share) or nil
end

function InventoryModel:Reinforce()
	local settings = self.config.Reinforce
	if not self:IsZoneUnlocked(settings.Zone) then
		return false, "O reforço abre junto com o Abismo do Oeste."
	end
	if not self.config.Upgrades[self.toolId] then
		return false, "Compre uma ferramenta na loja para reforçar."
	end
	local cost = self:ReinforceCost()
	if not cost then
		return false, self.toolName .. " já está com +" .. #settings.Costs .. ", o máximo."
	end
	if self.credits < cost then
		return false, "Créditos insuficientes: faltam " .. (cost - self.credits) .. "."
	end
	self.credits -= cost
	self.toolLevel += 1
	return true, string.format("%s +%d! Poder da ferramenta: +%d%%.", self.toolName, self.toolLevel,
		math.round(self.toolLevel * settings.Bonus * 100))
end

-- Multiplicador de capacidade: Bolsos Dimensionais + passe Mochila Dimensional.
function InventoryModel:CapacityFactor()
	return 1 + self:PerkBonus("Capacity") + self:PassBonus("CapacityBonus") + self:SkyBonus("Capacity")
end

-- Capacidade = mochila equipada × bônus (arredonda para baixo).
function InventoryModel:RefreshCapacity()
	local backpack = findBackpack(self.config, self.backpackId)
	self.capacity = math.floor(backpack.Capacity * self:CapacityFactor() + 1e-6)
end

function InventoryModel:BuyPerk(id)
	local perk = findPerk(self.config, id)
	if not perk then
		return false, "Melhoria inválida."
	end
	local level = self.perks[id] or 0
	local cost = perk.Costs[level + 1]
	if not cost then
		return false, perk.Name .. " já está no nível máximo."
	end
	if self.fragments < cost then
		return false, "Faltam " .. (cost - self.fragments) .. " Fragmentos para " .. perk.Name .. "."
	end
	self.fragments -= cost
	self.perks[id] = level + 1
	self:RefreshCapacity()
	return true, string.format("%s nível %d: +%d%% %s!", perk.Name, level + 1,
		math.round((level + 1) * perk.PerLevel * 100), perk.Effect)
end

function InventoryModel:GetPowerCap()
	return (findBackpack(self.config, self.backpackId)).PowerCap
end

-- O treino acumulado nunca passa do limite da mochila equipada.
function InventoryModel:GetTrainingPower()
	return math.min(self.trainingPower, self:GetPowerCap())
end

function InventoryModel:BuyBackpack(id)
	local backpack = findBackpack(self.config, id)
	if not backpack then
		return false, "Mochila inválida."
	end
	if self.ownedBackpacks[id] then
		return false, "Você já possui " .. backpack.Name .. "."
	end
	local licensed, reason = self:HasPlanetLicense(backpack.Planet)
	if not licensed then
		return false, reason
	end
	if self.credits < backpack.Price then
		return false, "Créditos insuficientes: faltam " .. (backpack.Price - self.credits) .. "."
	end
	self.credits -= backpack.Price
	self.ownedBackpacks[id] = true
	self.purchases += 1
	self:EquipBackpack(id, true)
	return true, "Mochila de " .. backpack.Name .. " comprada e equipada!"
end

function InventoryModel:EquipBackpack(id, force)
	local backpack = findBackpack(self.config, id)
	if not backpack or not self.ownedBackpacks[id] then
		return false, "Você não possui essa mochila."
	end
	local limit = math.floor(backpack.Capacity * self:CapacityFactor() + 1e-6)
	if not force and self.weight > limit then
		return false, "Esvazie a mochila: a carga excede " .. limit .. "."
	end
	self.backpackId = id
	self:RefreshCapacity()
	self.backpackName = backpack.Name
	return true, backpack.Name .. " equipada."
end

function InventoryModel:TrainMining()
	if self.trainingPower >= self:GetPowerCap() then
		return false, false
	end
	self.trainingClicks += 1
	local gained = self.trainingClicks >= self.config.TrainingClicksPerPoint
	if gained then
		self.trainingPower += 1
		self.trainingClicks = 0
	end
	return true, gained
end

local function findEgg(config, id)
	for _, egg in ipairs(config.Eggs) do
		if egg.Id == id then
			return egg
		end
	end
	return nil
end

-- Sorteia entre as entradas de um ovo, respeitando o peso de cada uma.
local function pick(entries, value)
	local total = 0
	for _, entry in ipairs(entries) do total += entry[2] end
	local target = value * total
	local sum = 0
	for _, entry in ipairs(entries) do
		sum += entry[2]
		if target < sum then return entry[1] end
	end
	return entries[#entries][1]
end

-- Abre um ovo já pago. Regras, nesta ordem:
--  1. quem ainda não tem pets e abre um ovo com o pet inicial recebe esse pet;
--  2. garantia: após (PityOpens - 1) aberturas sem raridade alta, sai uma delas;
--  3. caso contrário, sorteio normal pelas chances do ovo.
function InventoryModel:HatchOne(egg, roll)
	local config = self.config
	local petId
	if next(self.ownedPets) == nil then
		for _, entry in ipairs(egg.Odds) do
			if entry[1] == config.FirstEggPet then petId = entry[1] end
		end
	end
	local pity = self.pity[egg.Id] or 0
	local pityTriggered = false
	if not petId and pity >= config.PityOpens - 1 then
		local rare = {}
		for _, entry in ipairs(egg.Odds) do
			local candidate = findPet(config, entry[1])
			if candidate and config.PityRarities[candidate.Rarity] then table.insert(rare, entry) end
		end
		if #rare > 0 then
			petId = pick(rare, (roll or math.random)())
			pityTriggered = true
		end
	end
	if not petId then
		petId = pick(egg.Odds, (roll or math.random)())
	end
	local pet = findPet(config, petId)
	self.pity[egg.Id] = config.PityRarities[pet.Rarity] and 0 or pity + 1
	local duplicate = self.ownedPets[petId] == true
	local refund = 0
	local equipped = false
	local copied = false
	if duplicate then
		refund = math.floor(egg.Price * config.DuplicateRefund)
		self.credits += refund
		if self:CopyRoom(petId) > 0 then
			copied = true
			self.petCopies[petId] = (self.petCopies[petId] or 0) + 1
		end
	else
		self.ownedPets[petId] = true
		equipped = self:EquipIfBetter(petId)
	end
	return { Egg = egg.Id, PetId = petId, Duplicate = duplicate, Refund = refund,
		Equipped = equipped, Pity = pityTriggered,
		Copied = copied, Copies = self.petCopies[petId] or 0, Level = self.petLevels[petId] or 0 }
end

-- Abre `count` ovos (1 ou MultiOpen). Cobra tudo antes; devolve a lista de resultados.
function InventoryModel:HatchEggs(eggId, count, roll)
	local egg = findEgg(self.config, eggId)
	if not egg then
		return false, "Ovo inválido."
	end
	if count ~= 1 and count ~= self.config.MultiOpen then
		return false, "Quantidade inválida."
	end
	-- Ovos de planeta (campo Zone) exigem a área/planeta liberado.
	if egg.Zone and not self:IsZoneUnlocked(egg.Zone) then
		local zone = InventoryModel.FindZone(self.config, egg.Zone)
		return false, egg.Name .. " exige a licença de " .. (zone and zone.Name or egg.Zone)
			.. ". Libere o planeta no Hangar."
	end
	local cost = egg.Price * count
	if self.credits < cost then
		return false, "Faltam " .. (cost - self.credits) .. " Créditos para abrir "
			.. (count > 1 and (count .. "x ") or "o ") .. egg.Name .. "."
	end
	self.credits -= cost
	local results, names = {}, {}
	for _ = 1, count do
		local result = self:HatchOne(egg, roll)
		table.insert(results, result)
		local pet = findPet(self.config, result.PetId)
		table.insert(names, pet.Name .. (result.Duplicate and " (repetido)" or " (novo)"))
	end
	local message
	if count == 1 then
		local pet = findPet(self.config, results[1].PetId)
		local need = self.config.PetFusion.Copies
		if results[1].Copied and results[1].Copies >= need then
			message = string.format("%s repetido: já dá para fundir! +%d Créditos devolvidos.", pet.Name, results[1].Refund)
		elseif results[1].Copied then
			message = string.format("%s repetido: %d de %d para a fusão. +%d Créditos devolvidos.", pet.Name, results[1].Copies, need, results[1].Refund)
		elseif results[1].Duplicate then
			message = pet.Name .. " repetido: +" .. results[1].Refund .. " Créditos devolvidos."
		else
			message = "Nasceu " .. pet.Name .. " (" .. pet.Rarity .. ")!" .. (results[1].Equipped and " Equipado." or "")
		end
	else
		message = count .. " ovos abertos: " .. table.concat(names, ", ") .. "."
	end
	return true, message, results
end

-- Atalho para um ovo (usado pelos testes): devolve o primeiro resultado.
function InventoryModel:HatchEgg(eggId, roll)
	local ok, message, results = self:HatchEggs(eggId, 1, roll)
	return ok, message, results and results[1]
end

-- Equipa um pet num espaço livre.
function InventoryModel:EquipPet(id)
	local pet = findPet(self.config, id)
	if not pet or not self.ownedPets[id] then
		return false, "Você não possui esse pet."
	end
	if self:IsPetEquipped(id) then
		return false, pet.Name .. " já está equipado."
	end
	if self:IsPetAway(id) then
		return false, pet.Name .. " está em expedição."
	end
	local slots = self:GetPetSlots()
	if #self.equippedPets >= slots then
		return false, "Todos os " .. slots .. " espaços de pet estão ocupados. Guarde um pet primeiro."
	end
	table.insert(self.equippedPets, id)
	self.savedPets = nil
	return true, pet.Name .. " equipado: +" .. math.round(self:PetValue(id) * 100) .. "% de poder."
end

-- id = nil guarda todos os pets.
function InventoryModel:UnequipPet(id)
	self.savedPets = nil
	if id == nil then
		table.clear(self.equippedPets)
		return true, "Pets guardados."
	end
	local index = table.find(self.equippedPets, id)
	if not index then
		return false, "Esse pet não está equipado."
	end
	table.remove(self.equippedPets, index)
	return true, findPet(self.config, id).Name .. " guardado."
end

-- Preenche os espaços com os pets de maior bônus.
function InventoryModel:EquipBest()
	local owned = {}
	for _, pet in ipairs(self.config.Pets) do
		if self.ownedPets[pet.Id] and not self:IsPetAway(pet.Id) then table.insert(owned, pet) end
	end
	if #owned == 0 then
		return false, "Abra um ovo no OVNI pequeno para conseguir seu primeiro pet."
	end
	table.sort(owned, function(a, b) return self:PetValue(a.Id) > self:PetValue(b.Id) end)
	self.savedPets = nil
	table.clear(self.equippedPets)
	for index = 1, math.min(#owned, self:GetPetSlots()) do
		table.insert(self.equippedPets, owned[index].Id)
	end
	return true, "Melhores pets equipados: +" .. math.round(self:GetPetBonus() * 100) .. "% de poder."
end

-- ---------- Áreas de mineração ----------

local function findZone(config, id)
	for _, zone in ipairs(config.Zones) do
		if zone.Id == id then return zone end
	end
	return nil
end
InventoryModel.FindZone = findZone

-- Área de cada minério (nil = minério sem área, sempre liberado).
function InventoryModel:ZoneOfOre(oreType)
	for _, zone in ipairs(self.config.Zones) do
		if table.find(zone.Ores, oreType) then return zone end
	end
	return nil
end

function InventoryModel:IsZoneUnlocked(id)
	local zone = findZone(self.config, id)
	return zone ~= nil and (zone.Price == 0 and zone.Requires == nil or self.zones[id] == true)
end

function InventoryModel:CanMineOre(oreType)
	local zone = self:ZoneOfOre(oreType)
	return zone == nil or self:IsZoneUnlocked(zone.Id)
end

-- ---------- Planetas (viagem) ----------

local function findPlanet(config, id)
	for _, planet in ipairs(config.Planets or {}) do
		if planet.Id == id then return planet end
	end
	return nil
end
InventoryModel.FindPlanet = findPlanet

-- Licença de viagem: planeta sem Zone (Terra Nova) é sempre liberado; os demais
-- exigem a área correspondente. Devolve ok e, se recusado, a mensagem do motivo.
function InventoryModel:CanTravel(planetId)
	local planet = type(planetId) == "string" and findPlanet(self.config, planetId)
	if not planet then
		return false, "Destino desconhecido."
	end
	if planet.Zone and not self:IsZoneUnlocked(planet.Zone) then
		return false, planet.Name .. " exige licença. Libere o planeta no Hangar."
	end
	return true, planet
end

-- Equipamento de planeta (campo Planet) só pode ser comprado com a licença daquele planeta.
function InventoryModel:HasPlanetLicense(planetId)
	if planetId == nil then
		return true
	end
	local ok, result = self:CanTravel(planetId)
	if ok then
		return true
	end
	return false, result
end

InventoryModel.FindGuardian = findGuardian

-- Desbloqueia uma área: exige a anterior, o nível, o guardião e os Créditos (nesta ordem).
function InventoryModel:UnlockZone(id)
	local zone = findZone(self.config, id)
	if not zone then
		return false, "Área inválida."
	end
	if self:IsZoneUnlocked(id) then
		return false, zone.Name .. " já está liberada."
	end
	if zone.Requires and not self:IsZoneUnlocked(zone.Requires) then
		return false, "Libere antes " .. findZone(self.config, zone.Requires).Name .. "."
	end
	if self:GetLevel() < zone.Level then
		return false, zone.Name .. " exige nível " .. zone.Level .. " de explorador."
	end
	if zone.Guardian and not self.relics[zone.Guardian] then
		return false, string.format("%s guarda a rota. Vença na cratera de %s para comprar esta licença.",
			findGuardian(self.config, zone.Guardian).Name, findPlanet(self.config, zone.Guardian).Name)
	end
	if zone.Depth and self.pitBest < zone.Depth then
		return false, string.format("O Rochedo segura a rota por baixo. Chegue ao andar %d do %s (seu recorde: %d).", zone.Depth, self.config.Pit.Name, self.pitBest)
	end
	if self.credits < zone.Price then
		return false, "Faltam " .. (zone.Price - self.credits) .. " Créditos para liberar " .. zone.Name .. "."
	end
	self.credits -= zone.Price
	self.zones[id] = true
	if zone.Planet then
		return true, "Licença de " .. zone.Name .. " liberada! Viaje pelo terminal do Hangar."
	end
	return true, zone.Name .. " liberada! Siga a placa até a nova área."
end

function InventoryModel:Add(oreType)
	self.lastOre = oreType
	if not self:CanFit(oreType) then
		return false
	end
	self.items[oreType] = (self.items[oreType] or 0) + 1
	self.weight += self.config.Ores[oreType].Weight
	return true
end

-- Bônus permanentes de venda: renascimentos, Contrato Premium e passe VIP.
function InventoryModel:GetSaleMultiplier()
	local rebirth = self.config.Rebirth
	return 1 + self.rebirths * (rebirth and rebirth.SaleBonus or 0) + self:PerkBonus("Sale") + self:PassBonus("SaleBonus")
		+ self:SkyBonus("Sale")
end

-- rate opcional (ex.: 0,8 na venda automática). O Boost de Créditos multiplica só vendas.
function InventoryModel:Sell(rate)
	local earned = 0
	for oreType, count in pairs(self.items) do
		earned += self.config.Ores[oreType].Value * count
	end
	earned = math.floor(earned * self:GetSaleMultiplier() * self:BoostMultiplier("Coins") * self:EventFactor("Sale") * (rate or 1))
	self.credits += earned
	self.lifetimeCredits += earned
	table.clear(self.items)
	self.weight = 0
	return earned
end

function InventoryModel:Purchase(upgradeId)
	local upgrade = self.config.Upgrades[upgradeId]
	if not upgrade then
		return false, "Melhoria inválida."
	end
	if self.ownedUpgrades[upgradeId] then
		return false, "Você já possui " .. upgrade.Name .. "."
	end
	if upgrade.Kind == "Tool" and upgrade.Power <= self.power then
		return false, "Você já tem uma ferramenta melhor."
	end
	local licensed, reason = self:HasPlanetLicense(upgrade.Planet)
	if not licensed then
		return false, reason
	end
	if self.credits < upgrade.Price then
		return false, "Créditos insuficientes: faltam " .. (upgrade.Price - self.credits) .. "."
	end
	if upgrade.Kind == "Tool" then
		self.power = upgrade.Power
		self.toolName = upgrade.Name
		self.toolId = upgradeId
		self.toolLevel = 0
	else
		return false, "Tipo de melhoria inválido."
	end
	self.credits -= upgrade.Price
	self.ownedUpgrades[upgradeId] = true
	self.purchases += 1
	return true, upgrade.Name .. " comprada e equipada!"
end

-- ---------- Progressão: XP, nível, missões e renascimento ----------

-- Nível atual, XP do início do nível e XP do próximo nível.
function InventoryModel:GetLevel()
	local progression = self.config.Progression
	local levels = progression.LevelXp
	local level = 1
	for index, need in ipairs(levels) do
		if self.xp >= need then level = index end
	end
	local floorXp = levels[level]
	local nextXp = levels[level + 1]
	if level == #levels then
		local step = progression.LevelStepAfter
		local extra = math.floor((self.xp - levels[#levels]) / step)
		level += extra
		floorXp = levels[#levels] + extra * step
		nextXp = floorXp + step
	end
	return level, floorXp, nextXp
end

-- Soma XP e devolve o novo nível quando sobe (ou nil).
function InventoryModel:AddXp(amount)
	if amount <= 0 then return nil end
	local before = self:GetLevel()
	self.xp += amount
	local after = self:GetLevel()
	return after > before and after or nil
end

function InventoryModel:CurrentMission()
	return self.config.Missions[self.missionIndex]
end

-- Missões que dependem do estado já alcançado (podem concluir na hora).
function InventoryModel:MissionSatisfied(mission)
	if mission.Kind == "Pet" then
		return self:IsPetEquipped(mission.Target)
	elseif mission.Kind == "Buy" then
		return self.purchases > 0
	elseif mission.Kind == "Zone" then
		return self:IsZoneUnlocked(mission.Target)
	elseif mission.Kind == "Guardian" then
		return self.relics[mission.Target] ~= nil
	elseif mission.Kind == "Fuse" then
		return self:FusionCount() >= mission.Count
	elseif mission.Kind == "Reinforce" then
		return self.toolLevel >= mission.Count
	elseif mission.Kind == "PitDepth" then
		return self.pitBest >= mission.Count
	elseif mission.Kind == "Expedition" then
		return self.missionProgress >= mission.Count or #self.expeditions > 0 -- já tinha pet viajando
	elseif mission.Kind == "Sky" then
		return self:SkyCount() >= mission.Count
	elseif mission.Kind == "Pot" then
		return self.pot.Done >= mission.Count
	end
	return self.missionProgress >= mission.Count
end

-- Registra um evento e conclui missões em sequência; devolve as concluídas.
function InventoryModel:Progress(kind, target, amount)
	local completed = {}
	while true do
		local mission = self:CurrentMission()
		if not mission then break end
		if kind and mission.Kind == kind and (mission.Target == nil or mission.Target == target) then
			self.missionProgress += amount or 1
		end
		kind = nil -- o evento conta só para a missão ativa no momento
		if not self:MissionSatisfied(mission) then break end
		self.credits += mission.Credits
		-- Contador da sessão: separa recompensas de missão dos gastos (analytics).
		self.rewardedCredits = (self.rewardedCredits or 0) + mission.Credits
		self.fragments += mission.Fragments
		self.missionIndex += 1
		self.missionProgress = 0
		table.insert(completed, mission)
	end
	-- Ao terminar a campanha, os contratos repetíveis aparecem.
	self:FillContracts()
	return completed
end

-- ---------- Tempo de jogo (ranking "Mais tempo de jogo") ----------

-- Devolve o pedido da Vó quando ele chega justamente agora.
function InventoryModel:AddPlayTime(seconds)
	if seconds <= 0 then return nil end
	local _, before = self:PotRequest()
	self.playSeconds += seconds
	local item, wait = self:PotRequest()
	return before > 0 and wait == 0 and item or nil
end

-- Coleta com progressão: XP e missão de mineração.
function InventoryModel:Mine(oreType)
	if not self:Add(oreType) then
		return false, nil, {}
	end
	local progression = self.config.Progression
	local levelUp = self:AddXp((self.config.Ores[oreType].Planet and progression.XpPerPlanetOre or progression.XpPerOre)
		* self:EventFactor("Xp"))
	local completed = self:Progress("Mine", oreType)
	local dish = self:PotMine(oreType)
	if dish then
		for _, mission in ipairs(self:Progress(nil)) do table.insert(completed, mission) end
	end
	for _, contract in ipairs(self:UpdateContracts("Mine", oreType, 1)) do
		table.insert(completed, contract)
	end
	return true, levelUp, completed, dish
end

-- ---------- Veio dourado e meteoro ----------

-- Sorteia se o próximo depósito vem dourado (chamado a cada quebra). Durante a
-- missão "Veio dourado" o próximo é sempre dourado; PityOres evita azar longo.
function InventoryModel:RollGold(value)
	local settings = self.config.GoldVein
	self.goldMisses = (self.goldMisses or 0) + 1
	local mission = self:CurrentMission()
	local guided = mission and mission.Kind == "Gold" and mission.Count == 1 -- só a primeira, que ensina
	if guided or value < settings.Chance * self:EventFactor("GoldFactor") * (1 + self:SkyBonus("Gold")) or self.goldMisses >= settings.PityOres then
		self.goldMisses = 0
		return true
	end
	return false
end

local function reward(self, paid)
	self.credits += paid
	self.lifetimeCredits += paid
	self.rewardedCredits = (self.rewardedCredits or 0) + paid
end

-- Paga o veio dourado. Devolve Créditos e missões concluídas.
function InventoryModel:BreakGold(oreType)
	local paid = math.floor(self.config.Ores[oreType].Value * self.config.GoldVein.ValueFactor * self:GetSaleMultiplier())
	reward(self, paid)
	return paid, self:Progress("Gold")
end

-- Prêmio de quem ajudou a quebrar o meteoro: Créditos, Fragmentos, nível e missões.
function InventoryModel:RewardMeteor()
	local settings = self.config.Meteor
	local paid = math.floor(self:BestViableOre().Value * settings.RewardOres * self:GetSaleMultiplier())
	reward(self, paid)
	self.fragments += settings.Fragments
	local levelUp = self:AddXp(settings.Xp)
	return paid, settings.Fragments, levelUp, self:Progress("Meteor")
end

-- Estrela pega no chão durante a Chuva de Estrelas.
function InventoryModel:CollectShard()
	local paid = math.floor(self:BestViableOre().Value * self.config.WorldEvents.ShardOres * self:GetSaleMultiplier())
	reward(self, paid)
	return paid
end

-- Guardião vencido. perfect = não levou nenhum golpe. A primeira vitória em cada
-- mundo paga mais, dá a relíquia e abre a rota; repetir ainda pode dourar a relíquia.
-- Devolve { Credits, Fragments, First, Gilded }, nível novo e missões.
function InventoryModel:DefeatGuardian(id, perfect)
	local settings = self.config.Guardian
	if not findGuardian(self.config, id) then return nil end
	local before = self.relics[id]
	local first = before == nil
	local gilded = perfect == true and before ~= 2
	self.relics[id] = (gilded or before == 2) and 2 or 1
	self.lessons[id] = nil
	local paid = math.floor(self:BestViableOre().Value * (first and settings.FirstOres or settings.RepeatOres) * self:GetSaleMultiplier())
	reward(self, paid)
	local fragments = (first and settings.FirstFragments or 0) + (gilded and settings.PerfectFragments or 0)
	self.fragments += fragments
	local levelUp = self:AddXp(first and settings.FirstXp or settings.RepeatXp)
	return { Credits = paid, Fragments = fragments, First = first, Gilded = gilded }, levelUp, self:Progress("Guardian", id)
end

-- Venda com progressão. Devolve Créditos ganhos, nível novo e missões.
-- A XP da venda é limitada à quantidade de minérios vendidos: vender um
-- minério por vez não rende mais XP do que minerar (evita farm de XP).
function InventoryModel:SellAll(rate)
	local units = 0
	for _, amount in pairs(self.items) do
		units += amount
	end
	local earned = self:Sell(rate)
	if earned <= 0 then
		return 0, nil, {}
	end
	local levelUp = self:AddXp(math.min(self.config.Progression.XpPerSale, units))
	local completed = self:Progress("Sell")
	for _, contract in ipairs(self:UpdateContracts("Earn", nil, earned)) do
		table.insert(completed, contract)
	end
	return earned, levelUp, completed
end

function InventoryModel:CanUseTransmitter()
	local mission = self:CurrentMission()
	return mission ~= nil and mission.Kind == "Transmitter" and self:GetLevel() >= self.config.Progression.CaveLevel
end

-- Cresce Growth vezes a cada renascimento, para renascer sem parar não valer a pena.
function InventoryModel:RebirthCost()
	local settings = self.config.Rebirth
	return math.floor(math.min(settings.BaseCost * settings.Growth ^ self.rebirths, 1e15))
end

-- Renascer: reinicia a economia da partida e soma bônus permanente de venda.
function InventoryModel:Rebirth()
	local cost = self:RebirthCost()
	if self.credits < cost then
		return false, "Faltam " .. (cost - self.credits) .. " Créditos para renascer."
	end
	local starting = findBackpack(self.config, self.config.StartingBackpack)
	self.items = {}
	self.weight = 0
	self.credits = 0
	self.backpackId = starting.Id
	self.backpackName = starting.Name
	self.ownedBackpacks = { [starting.Id] = true }
	self:RefreshCapacity() -- melhorias de Fragmentos continuam valendo
	self.power = self.config.Power
	self.trainingPower = 0
	self.trainingClicks = 0
	self.toolName = "Extrator Básico"
	self.toolId = "Basic"
	self.toolLevel = 0
	self.ownedUpgrades = {}
	self.rebirths += 1
	return true, string.format("Renascimento nº %d! Vendas agora rendem +%d%%.", self.rebirths,
		math.round((self:GetSaleMultiplier() - 1) * 100))
end

-- Preferências de interface: só chaves conhecidas e valores booleanos.
function InventoryModel:SetSettings(values)
	if type(values) ~= "table" then return false end
	local allowed = {}
	for _, key in ipairs(self.config.ClientSettings) do allowed[key] = true end
	local clean = {}
	for key, value in pairs(values) do
		if allowed[key] and type(value) == "boolean" then
			clean[key] = value
		end
	end
	self.settings = clean
	return true
end

-- ---------- Prêmio diário ----------
-- `today` é o número do dia UTC (os.time() // 86400), calculado no servidor.
function InventoryModel:DailyAvailable(today)
	return self.dailyLastDay < today
end

function InventoryModel:ClaimDaily(today)
	if self.dailyLastDay >= today then
		return false, "Prêmio de hoje já resgatado. Volte amanhã!"
	end
	-- Sequência continua se o último resgate foi ontem; senão recomeça.
	self.dailyStreak = (self.dailyLastDay == today - 1) and self.dailyStreak + 1 or 1
	self.dailyLastDay = today
	local rewards = self.config.DailyRewards
	local day = (self.dailyStreak - 1) % #rewards + 1
	local reward = rewards[day]
	local credits = math.floor(reward.Credits * self:GetSaleMultiplier())
	self.credits += credits
	self.rewardedCredits = (self.rewardedCredits or 0) + credits
	self.fragments += reward.Fragments
	local extra = reward.Fragments > 0 and (" e +" .. reward.Fragments .. " Fragmento" .. (reward.Fragments > 1 and "s" or "")) or ""
	return true, "Prêmio do dia " .. day .. ": +" .. credits .. " Créditos" .. extra .. "!",
		{ Day = day, Credits = credits, Fragments = reward.Fragments, Streak = self.dailyStreak }
end

-- ---------- Venda automática ----------
function InventoryModel:AutoSellUnlocked()
	return self:GetLevel() >= self.config.AutoSell.Level
end

function InventoryModel:CanAutoSell()
	return self.autoSell and self:AutoSellUnlocked()
end

function InventoryModel:SetAutoSell(on)
	if type(on) ~= "boolean" then
		return false, "Valor inválido."
	end
	if on and not self:AutoSellUnlocked() then
		return false, "A venda automática libera no nível " .. self.config.AutoSell.Level .. "."
	end
	self.autoSell = on
	return true, on and ("Venda automática ligada (" .. math.round(self.config.AutoSell.Rate * 100) .. "% do valor).")
		or "Venda automática desligada."
end

-- Vende tudo pela taxa reduzida (ao encher a mochila em qualquer lugar).
function InventoryModel:AutoSellAll()
	return self:SellAll(self.config.AutoSell.Rate)
end

-- ---------- Contratos da Orion (missões repetíveis) ----------

-- Minérios que quebram em poucos golpes com o poder atual, do mais valioso ao menos.
local function viableOres(self)
	local power = math.max(self:GetMiningPower(), 0.01)
	local list = {}
	for id, ore in pairs(self.config.Ores) do
		-- Só minérios de áreas liberadas: contratos nunca pedem minério de planeta bloqueado.
		if math.ceil(ore.Resistance / power) <= self.config.Contracts.MineMaxHits and self:CanMineOre(id) then
			table.insert(list, { id = id, ore = ore })
		end
	end
	table.sort(list, function(a, b) return a.ore.Value > b.ore.Value end)
	if #list == 0 then
		table.insert(list, { id = "Iron", ore = self.config.Ores.Iron })
	end
	return list
end

function InventoryModel:BestViableOre()
	return viableOres(self)[1].ore
end

function InventoryModel:NewContract(roll)
	local settings = self.config.Contracts
	local random = roll or math.random
	local value = random()
	local multiplier = self:GetSaleMultiplier()
	if value < 0.45 then
		-- Minerar um dos 3 melhores minérios viáveis.
		local list = viableOres(self)
		local choice = list[math.min(#list, 1 + math.floor(random() * math.min(3, #list)))]
		return { Kind = "Mine", Target = choice.id, Count = settings.MineCount, Progress = 0,
			Credits = math.floor(choice.ore.Value * settings.MineCount * settings.MineRewardFactor * multiplier),
			Fragments = 1 }
	elseif value < 0.8 then
		-- Ganhar Créditos em vendas: meta proporcional à mochila e ao melhor minério viável.
		local best = viableOres(self)[1].ore
		local perBackpack = math.floor(self.capacity / best.Weight) * best.Value * multiplier
		local target = math.max(100, math.floor(perBackpack * settings.EarnBackpacks / 50 + 0.5) * 50)
		return { Kind = "Earn", Count = target, Progress = 0,
			Credits = math.floor(target * settings.EarnRewardFactor), Fragments = 1 }
	end
	return { Kind = "Hatch", Count = settings.HatchCount, Progress = 0, Credits = 0, Fragments = settings.HatchFragments }
end

-- Gera um contrato diferente dos já ativos (mesmo tipo e alvo contam como iguais).
-- Depois de algumas tentativas aceita um repetido, para nunca travar.
function InventoryModel:DistinctContract(roll, replacing)
	local contract
	for _ = 1, 8 do
		contract = self:NewContract(roll)
		local repeated = false
		for index, other in ipairs(self.contracts) do
			if index ~= replacing and other.Kind == contract.Kind and other.Target == contract.Target then
				repeated = true
			end
		end
		if not repeated then break end
	end
	return contract
end

-- Contratos abrem depois da missão Config.ContractsAfter (primeira parte da campanha).
function InventoryModel:ContractsUnlocked()
	for index, mission in ipairs(self.config.Missions) do
		if mission.Id == self.config.ContractsAfter then return self.missionIndex > index end
	end
	return self:CurrentMission() == nil
end

function InventoryModel:FillContracts(roll)
	if not self:ContractsUnlocked() then return end
	while #self.contracts < self.config.Contracts.Slots do
		table.insert(self.contracts, self:DistinctContract(roll))
	end
end

-- Avança contratos do tipo do evento; concluídos pagam e são trocados por novos.
function InventoryModel:UpdateContracts(kind, target, amount, roll)
	local done = {}
	for index, contract in ipairs(self.contracts) do
		if contract.Kind == kind and (contract.Target == nil or contract.Target == target) then
			contract.Progress = math.min(contract.Count, contract.Progress + (amount or 1))
			if contract.Progress >= contract.Count then
				self.credits += contract.Credits
				self.rewardedCredits = (self.rewardedCredits or 0) + contract.Credits
				self.fragments += contract.Fragments
				table.insert(done, { Title = "Contrato concluído", Credits = contract.Credits,
					Fragments = contract.Fragments, Contract = true, Kind = contract.Kind })
				self.contracts[index] = self:DistinctContract(roll, index)
			end
		end
	end
	return done
end

-- ---------- Developer Products (concessão idempotente) ----------

local function findProduct(monetization, key)
	for _, product in ipairs(monetization.Products) do
		if product.Key == key then return product end
	end
	return nil
end

function InventoryModel:HasReceipt(purchaseId)
	return self.receipts[purchaseId] ~= nil
end

-- Concede um produto uma única vez por PurchaseId. Devolve (ok, mensagem).
-- O recibo fica no mesmo perfil salvo que a recompensa: ou os dois são gravados
-- juntos, ou nenhum (então o Roblox repete o recibo e a concessão é refeita).
function InventoryModel:GrantProduct(key, purchaseId, now)
	if type(purchaseId) ~= "string" or purchaseId == "" then
		return false, "Recibo inválido."
	end
	if self.receipts[purchaseId] then
		return true, nil -- já concedido: não repetir
	end
	local product = findProduct(self.monetization, key)
	if not product then
		return false, "Produto desconhecido."
	end
	local message
	if product.Kind == "Fragments" then
		self.fragments += product.Amount
		message = "Compra confirmada: +" .. product.Amount .. " Fragmentos Estelares!"
	elseif product.Kind == "Boost" then
		self:AddBoost(product.Boost, product.Duration)
		message = string.format("Compra confirmada: %s x%d por +%d min (tempo corre só com você no jogo).",
			product.Name, product.Multiplier, product.Duration // 60)
	else
		return false, "Produto sem efeito configurado."
	end
	self.receipts[purchaseId] = now or 0
	-- Mantém o histórico limitado, descartando os recibos mais antigos.
	local limit = self.monetization.ReceiptHistory or 200
	local ids = {}
	for id in pairs(self.receipts) do table.insert(ids, id) end
	if #ids > limit then
		table.sort(ids, function(a, b) return self.receipts[a] < self.receipts[b] end)
		for index = 1, #ids - limit do self.receipts[ids[index]] = nil end
	end
	return true, message
end

local function cloneContracts(list)
	local copy = {}
	for index, contract in ipairs(list) do copy[index] = table.clone(contract) end
	return copy
end

-- ---------- Salvamento ----------
-- O treino de poder é por sessão (GDD) e não é salvo.

local SAVE_VERSION = 7

-- Equipados + pets salvos ainda não restaurados (não se perdem se o passe não foi verificado).
function InventoryModel:PetsToSave()
	local list = table.clone(self.equippedPets)
	for _, id in ipairs(self.savedPets or {}) do
		if not table.find(list, id) then table.insert(list, id) end
	end
	return list
end
InventoryModel.SaveVersion = SAVE_VERSION

function InventoryModel:Serialize()
	return {
		Version = SAVE_VERSION,
		Items = table.clone(self.items),
		Credits = self.credits,
		BackpackId = self.backpackId,
		OwnedBackpacks = table.clone(self.ownedBackpacks),
		ToolId = self.toolId,
		ToolLevel = self.toolLevel,
		OwnedUpgrades = table.clone(self.ownedUpgrades),
		OwnedPets = table.clone(self.ownedPets),
		EquippedPets = self:PetsToSave(),
		Zones = table.clone(self.zones),
		Boosts = table.clone(self.boosts),
		Receipts = table.clone(self.receipts),
		Xp = self.xp,
		Fragments = self.fragments,
		MissionIndex = self.missionIndex,
		MissionProgress = self.missionProgress,
		Rebirths = self.rebirths,
		LifetimeCredits = self.lifetimeCredits,
		Purchases = self.purchases,
		Settings = table.clone(self.settings),
		Pity = table.clone(self.pity),
		DailyStreak = self.dailyStreak,
		DailyLastDay = self.dailyLastDay,
		AutoSell = self.autoSell,
		Contracts = cloneContracts(self.contracts),
		Perks = table.clone(self.perks),
		PlaySeconds = math.floor(self.playSeconds),
		PetCopies = table.clone(self.petCopies),
		PetLevels = table.clone(self.petLevels),
		Relics = table.clone(self.relics),
		Lessons = table.clone(self.lessons),
		PitBest = self.pitBest,
		PitLessons = self.pitLessons,
		Cores = self.cores,
		Sky = table.clone(self.sky),
		Expeditions = cloneContracts(self.expeditions),
		Pot = table.clone(self.pot),
		DailyPit = table.clone(self.daily),
		Stamps = self.stamps,
		Hat = self.hat,
	}
end

local function count(value)
	if type(value) ~= "number" or value ~= value or value == math.huge or value < 0 then
		return 0
	end
	return math.floor(value)
end

-- Reconstrói um inventário a partir de dados salvos, validando cada campo:
-- ids desconhecidos (itens removidos do catálogo) são descartados.
function InventoryModel.fromData(config, data, monetization)
	local inventory = InventoryModel.new(config, monetization)
	if type(data) ~= "table" then
		return inventory
	end
	if type(data.Items) == "table" then
		for oreType, amount in pairs(data.Items) do
			local ore = config.Ores[oreType]
			local units = count(amount)
			if ore and units > 0 then
				inventory.items[oreType] = units
				inventory.weight += ore.Weight * units
			end
		end
	end
	inventory.credits = count(data.Credits)
	if type(data.OwnedBackpacks) == "table" then
		for id, owned in pairs(data.OwnedBackpacks) do
			if owned == true and findBackpack(config, id) then inventory.ownedBackpacks[id] = true end
		end
	end
	if type(data.BackpackId) == "string" and inventory.ownedBackpacks[data.BackpackId] then
		inventory:EquipBackpack(data.BackpackId, true)
	end
	if type(data.OwnedUpgrades) == "table" then
		for id, owned in pairs(data.OwnedUpgrades) do
			if owned == true and config.Upgrades[id] then inventory.ownedUpgrades[id] = true end
		end
	end
	local tool = type(data.ToolId) == "string" and config.Upgrades[data.ToolId]
	if tool and inventory.ownedUpgrades[data.ToolId] then
		inventory.power = tool.Power
		inventory.toolName = tool.Name
		inventory.toolId = data.ToolId
		inventory.toolLevel = math.min(count(data.ToolLevel), #config.Reinforce.Costs)
	end
	if type(data.OwnedPets) == "table" then
		for id, owned in pairs(data.OwnedPets) do
			if owned == true and findPet(config, id) then inventory.ownedPets[id] = true end
		end
	end
	if type(data.PetLevels) == "table" then
		for id, level in pairs(data.PetLevels) do
			local value = math.min(count(level), #config.PetFusion.Levels)
			if inventory.ownedPets[id] and value > 0 then inventory.petLevels[id] = value end
		end
	end
	-- Até 31/12/2026 cada repetido era uma estrela (PetStars, até 5): vira um repetido guardado.
	local copies = data.PetCopies or data.PetStars
	if type(copies) == "table" then
		for id, amount in pairs(copies) do
			if inventory.ownedPets[id] then
				local value = math.min(count(amount), inventory:CopyRoom(id))
				if value > 0 then inventory.petCopies[id] = value end
			end
		end
	end
	if type(data.Relics) == "table" then
		for id, tier in pairs(data.Relics) do
			local value = math.min(count(tier), 2)
			if type(id) == "string" and findGuardian(config, id) and value > 0 then inventory.relics[id] = value end
		end
	end
	if type(data.Lessons) == "table" then
		for id, lost in pairs(data.Lessons) do
			local value = math.min(count(lost), config.Guardian.LessonMax)
			if type(id) == "string" and findGuardian(config, id) and value > 0 then inventory.lessons[id] = value end
		end
	end
	inventory.pitBest = count(data.PitBest)
	inventory.pitLessons = math.min(count(data.PitLessons), config.Pit.LessonMax)
	inventory.cores = count(data.Cores)
	if type(data.Sky) == "table" then
		-- Só vale a sequência: uma estrela sem a anterior acesa é descartada.
		for _, group in ipairs(config.Sky) do
			for _, star in ipairs(group.Stars) do
				if data.Sky[star.Id] ~= true then break end
				inventory.sky[star.Id] = true
			end
		end
	end
	if type(data.Expeditions) == "table" then
		for _, trip in ipairs(data.Expeditions) do
			if #inventory.expeditions >= inventory:ExpeditionSlots() then break end
			if type(trip) == "table" and type(trip.Pet) == "string" and inventory.ownedPets[trip.Pet] and not inventory:IsPetAway(trip.Pet)
				and findOption(config, trip.Option) then
				table.insert(inventory.expeditions, { Pet = trip.Pet, Option = trip.Option, EndsAt = count(trip.EndsAt),
					Credits = count(trip.Credits), Cores = count(trip.Cores) })
			end
		end
	end
	inventory.xp = count(data.Xp)
	-- Versão 1 guardava um único pet (EquippedPet); versão 2 guarda a lista.
	local equipped = type(data.EquippedPets) == "table" and data.EquippedPets or { data.EquippedPet }
	for _, id in ipairs(equipped) do
		if type(id) == "string" and inventory.ownedPets[id] and not inventory:IsPetEquipped(id) and not inventory:IsPetAway(id) then
			table.insert(inventory.equippedPets, id)
		end
	end
	inventory.savedPets = table.clone(inventory.equippedPets)
	inventory:TrimPets()
	if type(data.Zones) == "table" then
		for id, unlocked in pairs(data.Zones) do
			if unlocked == true and findZone(config, id) then inventory.zones[id] = true end
		end
	end
	if type(data.Boosts) == "table" then
		for kind, seconds in pairs(data.Boosts) do
			local left = math.min(count(seconds), inventory.monetization.MaxBoostSeconds or 0)
			if (kind == "Mining" or kind == "Coins") and left > 0 then inventory.boosts[kind] = left end
		end
	end
	if type(data.Receipts) == "table" then
		for id, time in pairs(data.Receipts) do
			if type(id) == "string" and #id <= 100 then inventory.receipts[id] = count(time) end
		end
	end
	inventory.fragments = count(data.Fragments)
	local missionIndex = count(data.MissionIndex)
	-- Até a versão 2 a campanha tinha 5 missões; quem a terminou (índice 6) já fez o
	-- transmissor e segue da missão seguinte. As duas inseridas antes não são cobradas.
	if count(data.Version) < 3 and missionIndex >= 6 then
		missionIndex = table.find(config.LegacyMissions, config.ContractsAfter) + 1
	end
	-- Até a versão 3 a licença de Brainrot vinha logo depois da de Recreio (missão 16).
	-- Quem já tinha passado dela volta à primeira das três missões inseridas ali;
	-- licenças que o jogador já tem concluem na hora.
	if count(data.Version) == 3 and missionIndex > 16 then missionIndex = 16 end
	-- Até a versão 4 eram 20 missões. Cada uma continua com o mesmo Id na campanha nova;
	-- quem já tinha terminado tudo ganha a última luta para fazer.
	-- Na versão 5 eram 42; a 6 trouxe as do Buraco Sem Fundo, do Céu e das expedições.
	-- Quem já tinha zerado segue para as duas últimas, que contam o fim da história.
	-- Na versão 6 eram 57; a 7 trouxe os bilhetes e os pedidos da Vó. Quem já tinha chegado ao fim não deve nada.
	local version = count(data.Version)
	if version < 7 then
		local legacy = version < 5 and config.LegacyMissions or version < 6 and config.LegacyMissions5 or config.LegacyMissions6
		local id = legacy[math.max(missionIndex, 1)]
		if not id and version < 5 then id = "BossBrainrot" end
		missionIndex = #config.Missions + 1
		for index, mission in ipairs(config.Missions) do
			if mission.Id == (id or version == 5 and "BossBrainrot") then missionIndex = id and index or index + 1 end
		end
	end
	inventory.missionIndex = math.clamp(missionIndex, 1, #config.Missions + 1)
	inventory.missionProgress = count(data.MissionProgress)
	inventory.rebirths = count(data.Rebirths)
	inventory.lifetimeCredits = count(data.LifetimeCredits)
	inventory.purchases = count(data.Purchases)
	inventory.playSeconds = count(data.PlaySeconds)
	inventory:SetSettings(data.Settings)
	if type(data.Perks) == "table" then
		for _, perk in ipairs(config.Perks) do
			local level = math.min(count(data.Perks[perk.Id]), #perk.Costs)
			if level > 0 then inventory.perks[perk.Id] = level end
		end
	end
	inventory:RefreshCapacity()
	inventory.dailyStreak = count(data.DailyStreak)
	inventory.dailyLastDay = count(data.DailyLastDay)
	inventory.autoSell = data.AutoSell == true
	if type(data.Contracts) == "table" then
		local kinds = { Mine = true, Earn = true, Hatch = true }
		for _, contract in ipairs(data.Contracts) do
			if #inventory.contracts >= config.Contracts.Slots then break end
			if type(contract) == "table" and kinds[contract.Kind] and count(contract.Count) > 0
				and (contract.Kind ~= "Mine" or config.Ores[contract.Target]) then
				table.insert(inventory.contracts, {
					Kind = contract.Kind,
					Target = contract.Kind == "Mine" and contract.Target or nil,
					Count = count(contract.Count),
					Progress = math.min(count(contract.Progress), count(contract.Count)),
					Credits = count(contract.Credits),
					Fragments = count(contract.Fragments),
				})
			end
		end
	end
	if type(data.Pot) == "table" then
		inventory.pot.Done = math.min(count(data.Pot.Done), #config.Pot.Items)
		inventory.pot.Progress = count(data.Pot.Progress)
		-- Nunca espera mais que um intervalo inteiro, mesmo com um valor estragado.
		inventory.pot.ReadyAt = math.min(count(data.Pot.ReadyAt), inventory.playSeconds + config.Pot.Wait)
	end
	if type(data.DailyPit) == "table" then
		for key in pairs(inventory.daily) do inventory.daily[key] = count(data.DailyPit[key]) end
	end
	inventory.stamps = count(data.Stamps)
	inventory:NewHats()
	inventory.hat = type(data.Hat) == "string" and inventory:HasHat(data.Hat) and data.Hat or nil
	inventory:FillContracts()
	if type(data.Pity) == "table" then
		for eggId, value in pairs(data.Pity) do
			if findEgg(config, eggId) then inventory.pity[eggId] = count(value) end
		end
	end
	return inventory
end

function InventoryModel:Snapshot()
	local level, floorXp, nextXp = self:GetLevel()
	return {
		Items = table.clone(self.items),
		Weight = self.weight,
		Capacity = self.capacity,
		Full = self:IsFull(),
		Credits = self.credits,
		OwnedPets = table.clone(self.ownedPets),
		EquippedPets = table.clone(self.equippedPets),
		EquippedPet = self.equippedPets[1],
		PetSlots = self:GetPetSlots(),
		PetBonus = self:GetPetBonus(),
		PetCopies = table.clone(self.petCopies),
		PetLevels = table.clone(self.petLevels),
		Fusions = self:FusionCount(),
		NextFusion = self:NextFusion(),
		Relics = table.clone(self.relics),
		RelicBonus = self:RelicBonus(),
		Lessons = table.clone(self.lessons),
		PitBest = self.pitBest,
		PitStart = self:PitStart(),
		PitLevel = self:PitLevel(),
		Cores = self.cores,
		Sky = table.clone(self.sky),
		Scarf = self:HasScarf(),
		Expeditions = cloneContracts(self.expeditions),
		ExpeditionSlots = self:ExpeditionSlots(),
		Pot = { Done = self.pot.Done, Progress = self.pot.Progress, Open = self:PotRequest() ~= nil, Wait = math.ceil((select(2, self:PotRequest()))) },
		Daily = table.clone(self.daily),
		StampTotal = self.stamps,
		Hat = self.hat,
		TripOre = self:BestViableOre().Value * self:GetSaleMultiplier(), -- para a prévia do prêmio de cada expedição
		Zones = table.clone(self.zones),
		Boosts = table.clone(self.boosts),
		Passes = table.clone(self.passes),
		ToolPower = self.power,
		Power = self:GetMiningPower(),
		TrainingPower = self:GetTrainingPower(),
		PowerCap = self:GetPowerCap(),
		BackpackId = self.backpackId,
		OwnedBackpacks = table.clone(self.ownedBackpacks),
		OwnedUpgrades = table.clone(self.ownedUpgrades),
		TrainingClicks = self.trainingClicks,
		ToolName = self.toolName,
		ToolId = self.toolId,
		ToolLevel = self.toolLevel,
		ReinforceCost = self:IsZoneUnlocked(self.config.Reinforce.Zone) and self:ReinforceCost() or nil,
		BackpackName = self.backpackName,
		Level = level,
		Xp = self.xp,
		LevelFloorXp = floorXp,
		NextLevelXp = nextXp,
		Fragments = self.fragments,
		MissionIndex = self.missionIndex,
		MissionProgress = self.missionProgress,
		Rebirths = self.rebirths,
		RebirthCost = self:RebirthCost(),
		SaleMultiplier = self:GetSaleMultiplier(),
		LifetimeCredits = self.lifetimeCredits,
		PlaySeconds = math.floor(self.playSeconds),
		Settings = table.clone(self.settings),
		Pity = table.clone(self.pity),
		DailyStreak = self.dailyStreak,
		DailyLastDay = self.dailyLastDay,
		AutoSell = self.autoSell,
		AutoSellUnlocked = self:AutoSellUnlocked(),
		Perks = table.clone(self.perks),
		Contracts = cloneContracts(self.contracts),
	}
end

return InventoryModel
