-- Regras de uma descida no Buraco Sem Fundo, sem nenhuma API do Roblox (testadas em
-- tests/pit.spec.luau). PitService cuida de peças, viagem, posições e prêmios.
--
-- Fases: "fall" (caindo; o relógio espera) → "dig" (quebrar as pedras do andar) →
-- a cada settings.Stop andares "stop" (relógio parado: escolher uma carta, aceitar a
-- troca da toupeira ou subir) → "fall" … → "over" (Result = "left", "timeout" ou "gone").
-- Depth é o andar em que o jogador está. Um andar só conta depois de vencido.
-- Quem sobe em uma parada leva tudo; se o tempo acaba ou ele desiste, fica Keep.
local PitRun = {}
PitRun.__index = PitRun

-- options: Start (andar já vencido de onde parte), Best (recorde), Perks (constelações),
-- PowerAt (função: andar → força esperada), Dice (função: assunto, andar → sorteio próprio;
-- no desafio do dia, andares e cartas saem iguais para todos).
function PitRun.new(settings, options, now, roll)
	local perks = options.Perks or {}
	local self = setmetatable({
		settings = settings, perks = perks, powerAt = options.PowerAt, lesson = options.Lesson or 0, roll = roll or math.random, dice = options.Dice,
		Start = options.Start, Depth = options.Start, Best = options.Best,
		Time = settings.StartTime + (perks.Time or 0), -- segundos no relógio quando ele está parado
		Phase = "fall", Cleared = 0, Cores = 0, Ores = 0, Blows = 0, Rocks = {}, Falls = {},
		Cards = table.clone(options.Cards or {}), Rerolls = perks.Rerolls or 0, Record = false,
	}, PitRun)
	if (perks.Cards or 0) > 0 then self:Offer(1, false) else self:NextFloor(now, 1) end
	return self
end

function PitRun:Count(card)
	return self.Cards[card] or 0
end

function PitRun:Over()
	return self.Phase == "over"
end

function PitRun:TimeLeft(now)
	return self.Phase == "dig" and math.max(0, self.EndsAt - now) or self.Time
end

local function weighted(list, roll, weightOf)
	local total = 0
	for _, entry in ipairs(list) do total += weightOf(entry) end
	local value = roll() * total
	for _, entry in ipairs(list) do
		value -= weightOf(entry)
		if value < 0 then return entry end
	end
	return list[#list]
end

-- ---------- Andares ----------

-- Quanto a pedra já endureceu nesta descida.
function PitRun:Pressure()
	return (1 + self.settings.Pressure) ^ self.Cleared
end

local KINDS = { "Normal", "Swarm", "Big", "Vault", "Cave", "Queue", "Jelly", "Nap" }

-- Andar em que um tipo de andar começa a aparecer.
local function firstFloor(settings, kind)
	return settings.From and settings.From[kind] or settings.Kinds[kind].From or 0
end

function PitRun:Dice(what)
	return self.dice and self.dice(what, self.Depth) or self.roll
end

local function pickKind(self, roll)
	local settings, depth = self.settings, self.Depth
	-- Os primeiros andares de quem nunca desceu ensinam o básico.
	if depth <= 2 then return "Normal" end
	local open = {}
	for _, kind in ipairs(KINDS) do
		local from = firstFloor(settings, kind)
		-- Novidade do fundo: a primeira visita ao andar de estreia é sempre dela.
		if from == depth and (self.dice or depth > self.Best) then return kind end
		if from <= depth then table.insert(open, kind) end
	end
	return weighted(open, roll, function(kind)
		local extra = kind == "Vault" and 1 + self:Count("Rabbit") or 1
		return settings.Kinds[kind].Weight * extra * (settings.Weights and settings.Weights[kind] or 1)
	end)
end

function PitRun:NextFloor(now, amount)
	local settings = self.settings
	-- Elevador Expresso: os andares pulados contam e pagam, mas nunca passa de uma parada.
	for _ = 2, amount do
		self.Depth += 1
		self:Pay(1)
		self.Cleared += 1
	end
	self.Depth += 1
	local roll = self:Dice(1)
	local boss = self.Depth % settings.Boss == 0
	self.Kind = boss and "Boss" or pickKind(self, roll)
	local kind = settings.Kinds[self.Kind]
	local effects = settings.Effects
	local life = self.powerAt(self.Depth) * (boss and settings.BossBlows or settings.Blows) * kind.Life / kind.Rocks
		* (1 - effects.Shell) ^ self:Count("Shell") * self:Pressure()
	self.Rocks = {}
	for index = 1, kind.Rocks do
		self.Rocks[index] = { Life = life * (1 - effects.Dynamite) ^ self:Count("Dynamite"), Max = life,
			Spot = kind.Spots and math.min(kind.Spots, 1 + math.floor(roll() * kind.Spots)) or nil, SpotHits = 0 }
	end
	if kind.Turns then
		-- Senha de cada pedra da fila, embaralhada.
		local order = {}
		for index = 1, kind.Rocks do table.insert(order, math.min(#order + 1, 1 + math.floor(roll() * (#order + 1))), index) end
		for turn, index in ipairs(order) do self.Rocks[index].Turn = turn end
	end
	self.Falls = {}
	self.Phase = "fall"
	self.LandsAt = now + settings.Fall
	self.Options, self.Deal = nil, nil
end

-- Tesouro de um andar vencido. Andar inédito paga mais.
function PitRun:Pay(factor)
	local settings = self.settings
	local pay = settings.Cores
	local depth = self.Depth
	local new = depth > self.Best
	if new then
		self.Best = depth
		self.Record = true
	end
	local treasure = (1 + self:Count("Rabbit") * settings.Effects.Rabbit + (self.perks.Treasure or 0)) * factor
	local cores = pay.PerFloor + depth // pay.PerDepth
	if depth % settings.Boss == 0 then cores *= 1 + pay.Boss end
	cores *= treasure * (new and pay.New or 1)
	self.Cores += cores
	self.Ores += settings.Ores * treasure
	return cores, new
end

function PitRun:AddTime(seconds, cap)
	self.Time = cap and math.max(self.Time, math.min(cap, self.Time + seconds)) or self.Time + seconds
end

local function finishFloor(self, now, events)
	local settings = self.settings
	self.Time = math.max(0, self.EndsAt - now)
	local boss = self.Kind == "Boss"
	local cores, new = self:Pay(self.Kind == "Vault" and settings.Cores.Vault or 1)
	self.Cleared += 1
	local bonus = settings.FloorTime + (boss and settings.BossTime or 0) + (self.perks.Floor or 0)
		+ self:Count("Coffee") * settings.Effects.Coffee - self:Count("Glass") * settings.Effects.GlassTime
	self:AddTime(math.max(1, bonus), settings.MaxTime)
	self.Falls = {}
	table.insert(events, { Kind = "cleared", Depth = self.Depth, Cores = cores, New = new, Boss = boss, Floor = self.Kind })
	if self.Depth % settings.Stop == 0 then
		self:Offer(boss and 2 or 1, true)
		table.insert(events, { Kind = "stop" })
	else
		self:NextFloor(now, 1)
		table.insert(events, { Kind = "floor" })
	end
end

-- ---------- Paradas, cartas e trocas ----------

function PitRun:Offer(minimum, deals)
	local settings = self.settings
	local options, taken = {}, {}
	local roll = self:Dice(2)
	local excluded = settings.Exclude or {}
	for _ = 1, settings.Choices + (self.perks.Choices or 0) do
		local pool = {}
		for _, card in ipairs(settings.Cards) do
			if card.Rarity >= minimum and not taken[card.Id] and not excluded[card.Id] and self:Count(card.Id) < (card.Max or math.huge) then table.insert(pool, card) end
		end
		if #pool == 0 then break end
		-- Sorteia a raridade entre as que têm carta sobrando, depois a carta.
		local rarities, seen = {}, {}
		for _, card in ipairs(pool) do
			if not seen[card.Rarity] then
				seen[card.Rarity] = true
				table.insert(rarities, card.Rarity)
			end
		end
		table.sort(rarities)
		local rarity = weighted(rarities, roll, function(level) return settings.Rarities[level].Weight end)
		local same = {}
		for _, card in ipairs(pool) do
			if card.Rarity == rarity then table.insert(same, card) end
		end
		local card = same[math.min(#same, 1 + math.floor(roll() * #same))]
		taken[card.Id] = true
		table.insert(options, card.Id)
	end
	self.Options, self.Minimum = options, minimum
	if deals ~= nil then
		self.Deal = nil
		if deals and self.roll() < settings.DealChance then
			local deal = settings.Deals[math.min(#settings.Deals, 1 + math.floor(self.roll() * #settings.Deals))]
			local offer = { Id = deal.Id }
			if deal.Card then
				local pool = {}
				for _, card in ipairs(settings.Cards) do
					if card.Rarity == deal.Card and not taken[card.Id] and self:Count(card.Id) < (card.Max or math.huge) then table.insert(pool, card.Id) end
				end
				offer.Card = #pool > 0 and pool[math.min(#pool, 1 + math.floor(self.roll() * #pool))] or nil
			end
			-- Sem carta para dar, ou sem segundos para cobrar, a toupeira nem aparece.
			if not (deal.Card and not offer.Card) and not (deal.Cost and self.Time < deal.Cost + 10) then self.Deal = offer end
		end
	end
	self.Phase = "stop"
	self.Rocks = {}
end

function PitRun:Reroll()
	if self.Phase ~= "stop" or self.Rerolls <= 0 then return false end
	self.Rerolls -= 1
	self:Offer(self.Minimum, nil)
	return true
end

local function gain(self, id)
	self.Cards[id] = self:Count(id) + 1
	if id == "Clock" then self:AddTime(self.settings.Effects.Clock) end
end

-- Regra do dia "Carta Dobrada": vale por duas, até o limite de cada carta.
local function gainAgain(self, id)
	if not self.settings.Double then return end
	for _, card in ipairs(self.settings.Cards) do
		if card.Id == id and self:Count(id) < (card.Max or math.huge) then gain(self, id) end
	end
end

-- choice: número da carta oferecida ou "Deal". Devolve o que foi pego, ou nil.
function PitRun:Pick(choice, now)
	if self.Phase ~= "stop" then return nil end
	local settings = self.settings
	local id
	if choice == "Deal" then
		if not self.Deal then return nil end
		local offer, deal = self.Deal, nil
		for _, entry in ipairs(settings.Deals) do if entry.Id == offer.Id then deal = entry end end
		if deal.Treasure then
			self.Cores *= 1 - deal.Treasure
			self.Ores *= 1 - deal.Treasure
		end
		if deal.Cost then self.Time -= deal.Cost end
		if deal.Gain then
			self.Cores *= 1 + deal.Gain
			self.Ores *= 1 + deal.Gain
		end
		if deal.Seconds then self:AddTime(deal.Seconds) end
		if offer.Card then
			id = offer.Card
			gain(self, id)
		else
			id = "Deal"
		end
	else
		id = type(choice) == "number" and self.Options[choice] or nil
		if not id then return nil end
		gain(self, id)
		gainAgain(self, id)
	end
	self:NextFloor(now, id == "Express" and settings.Effects.Express + 1 or 1)
	return id
end

-- ---------- Golpes ----------

-- Força das cartas (multiplica o poder do jogador). O tempo parado não conta.
function PitRun:Force()
	local effects = self.settings.Effects
	return (1 + self:Count("Arm") * effects.Arm + self:Count("Pan") * effects.Pan + self:Count("Glass") * effects.Glass)
		* (1 + self:Count("Snow") * effects.Snow * self.Cleared)
end

-- Derrotas anteriores contra este Rochedo viram força, até vencê-lo pela primeira vez.
function PitRun:Lesson()
	return self:Unbeaten() and 1 + self.lesson or 1
end

function PitRun:Unbeaten()
	return self.Kind == "Boss" and self.Depth > self.Best
end

-- Fila do Pão: senha da pedra que pode apanhar agora (nil nos outros andares).
function PitRun:Turn()
	local turn
	for _, rock in ipairs(self.Rocks) do
		if rock.Turn and rock.Life > 0 and (not turn or rock.Turn < turn) then turn = rock.Turn end
	end
	return turn
end

-- Pedaço para acertar agora: ponto fraco das pedras grandes ou a pedra da vez na fila.
function PitRun:IsHot(index, spot)
	local rock = self.Rocks[index]
	return rock.Spot ~= nil and rock.Spot == spot or rock.Turn ~= nil and rock.Turn == self:Turn()
end

local function wound(self, index, damage, events, now)
	local rock = self.Rocks[index]
	local dealt = math.min(rock.Life, damage)
	rock.Life -= dealt
	rock.TouchedAt, rock.Asleep = now, nil
	if rock.Life <= rock.Max * 1e-9 then
		rock.Life = 0
		table.insert(events, { Kind = "broken", Rock = index, Depth = self.Depth })
		local splash = self:Count("Spark") * self.settings.Effects.Spark
		if splash > 0 then
			for other, target in ipairs(self.Rocks) do
				-- O estilhaço nunca dá o último golpe: não vira reação em cadeia.
				if other ~= index and target.Life > 0 then target.Life = math.max(target.Max * 0.01, target.Life - rock.Max * splash) end
			end
			table.insert(events, { Kind = "splash", Rock = index })
		end
		local split = self.settings.Kinds[self.Kind].Split
		if split and not rock.Small then
			-- Gelatina: no lugar de uma nascem duas menores, uma de cada lado.
			local into = {}
			for side = 1, 2 do
				local life = rock.Max * split
				table.insert(self.Rocks, { Life = life * (1 - self.settings.Effects.Dynamite) ^ self:Count("Dynamite"), Max = life, SpotHits = 0,
					Small = true, Parent = index, Side = side * 2 - 3, TouchedAt = now })
				table.insert(into, #self.Rocks)
			end
			table.insert(events, { Kind = "split", Rock = index, Into = into, Depth = self.Depth })
		end
	end
	return dealt
end

local function floorDone(self)
	for _, rock in ipairs(self.Rocks) do
		if rock.Life > 0 then return false end
	end
	return true
end

-- Golpe do jogador. spot = pedaço acertado de uma pedra grande (nil nas outras).
function PitRun:Hit(index, spot, power, now)
	local events = {}
	if self.Phase ~= "dig" then return { Refused = self.Phase }, events end
	if now < (self.StunUntil or 0) then return { Refused = "stunned" }, events end
	local rock = self.Rocks[index]
	if not rock or rock.Life <= 0 then return { Refused = "broken" }, events end
	if rock.Turn and rock.Turn ~= self:Turn() then return { Refused = "turn" }, events end
	local settings, effects = self.settings, self.settings.Effects
	self.Blows += 1
	local damage = power * self:Force() * self:Lesson()
	local result = {}
	if self:Count("Echo") > 0 and self.Blows % effects.EchoEvery == 0 then
		damage *= 1 + effects.Echo * self:Count("Echo")
		result.Echo = true
	end
	if self:Count("Eye") > 0 and self.roll() < effects.EyeChance * self:Count("Eye") then
		damage *= effects.EyeFactor
		result.Critical = true
	end
	if rock.Spot and spot == rock.Spot then
		damage *= settings.SpotFactor + effects.EyeSpot * self:Count("Eye")
		result.Spot = true
		rock.SpotHits += 1
		if rock.SpotHits >= settings.SpotHits then
			rock.SpotHits = 0
			local spots = settings.Kinds[self.Kind].Spots
			rock.Spot = (rock.Spot - 1 + 1 + math.floor(self.roll() * (spots - 1))) % spots + 1
		end
	end
	if self:Count("SixSeven") > 0 and self.Blows % effects.SixSeven == 0 then
		damage = self.Kind == "Boss" and damage * effects.SixSevenBoss or rock.Life
		result.SixSeven = true
	end
	result.Damage = wound(self, index, damage, events, now)
	result.Remaining, result.Maximum = rock.Life, rock.Max
	if floorDone(self) then finishFloor(self, now, events) end
	return result, events
end

-- ---------- Tempo ----------

local function finish(self, result, events)
	self.Phase = "over"
	self.Result = result
	self.Kept = result == "left" and 1 or math.min(1, self.settings.Keep + (self.perks.Keep or 0))
	table.insert(events, { Kind = "over", Result = result })
end

-- power = poder do jogador; position = { X, Z } em relação ao centro do elevador, ou nil.
function PitRun:Step(now, power, position)
	local events = {}
	local settings = self.settings
	if self.Phase == "fall" and now >= self.LandsAt then
		self.Phase = "dig"
		self.EndsAt = now + self.Time
		self.nextFriend = now + settings.FriendEvery
		self.nextFall = now + 1
		self.nextHeal = now
		for _, rock in ipairs(self.Rocks) do rock.TouchedAt = now end
		table.insert(events, { Kind = "land" })
	end
	if self.Phase ~= "dig" then return events end
	-- Pedras que caem do teto (Desabamento e Rochedo): sombra no chão, depois a queda.
	if (settings.Kinds[self.Kind].Falls or settings.FallsAll) and now >= self.nextFall and position then
		self.nextFall = now + settings.Cave.Every
		local fall = { At = now + settings.Cave.Warning, X = position.X, Z = position.Z }
		table.insert(self.Falls, fall)
		table.insert(events, { Kind = "warn", X = fall.X, Z = fall.Z, At = fall.At })
	end
	for index = #self.Falls, 1, -1 do
		local fall = self.Falls[index]
		if now >= fall.At then
			table.remove(self.Falls, index)
			if position and self:Count("Pan") == 0 and (position.X - fall.X) ^ 2 + (position.Z - fall.Z) ^ 2 <= settings.Cave.Radius ^ 2 then
				self.StunUntil = now + settings.Cave.Stun
				table.insert(events, { Kind = "struck" })
			end
		end
	end
	-- Soneca: a pedra ferida que fica sem apanhar dorme e recupera um pouco de cada vez.
	local heal = settings.Kinds[self.Kind].Heal
	if heal and now >= self.nextHeal then
		self.nextHeal = now + heal.Every
		for index, rock in ipairs(self.Rocks) do
			if rock.Life > 0 and rock.Life < rock.Max and now - rock.TouchedAt >= heal.After then
				rock.Life = math.min(rock.Max, rock.Life + rock.Max * heal.Part)
				if not rock.Asleep then table.insert(events, { Kind = "snore", Rock = index, Depth = self.Depth }) end
				rock.Asleep = true
			end
		end
	end
	if self:Count("Friend") > 0 and now >= self.nextFriend then
		self.nextFriend = now + settings.FriendEvery
		local turn = self:Turn()
		for index, rock in ipairs(self.Rocks) do
			if rock.Life > 0 and rock.Turn == turn then
				local dealt = wound(self, index, power * self:Force() * self:Lesson() * settings.Effects.Friend * self:Count("Friend"), events, now)
				table.insert(events, { Kind = "friend", Rock = index, Depth = self.Depth, Damage = dealt })
				break
			end
		end
		if floorDone(self) then
			finishFloor(self, now, events)
			return events
		end
	end
	if now >= self.EndsAt then
		if self:Count("Wind") > 0 and not self.windUsed then
			self.windUsed = true
			self.EndsAt = now + settings.Effects.Wind
			table.insert(events, { Kind = "wind" })
		else
			self.Time = 0
			finish(self, "timeout", events)
		end
	end
	return events
end

-- Subir: na parada leva tudo; no meio de um andar é desistir (fica só Keep).
function PitRun:Leave()
	local events = {}
	if not self:Over() then finish(self, self.Phase == "stop" and "left" or "gone", events) end
	return events
end

-- Tesouro que sai do buraco: Núcleos e Créditos (em minérios).
function PitRun:Haul()
	return math.floor(self.Cores * self.Kept + 1e-6), self.Ores * self.Kept
end

-- Pontuação do desafio do dia: andares vencidos × 100 + quanto do andar seguinte já caiu (0 a 99).
function PitRun:Score()
	local life, total = 0, 0
	local extra = 2 * (self.settings.Kinds[self.Kind or "Normal"].Split or 0) -- gelatina: as duas metades também contam
	for _, rock in ipairs(self.Rocks) do
		life += rock.Life
		if not rock.Small then
			total += rock.Max * (1 + extra)
			if rock.Life > 0 then life += rock.Max * extra end
		end
	end
	return self.Cleared * 100 + (total > 0 and math.clamp(math.floor((1 - life / total) * 100), 0, 99) or 0)
end

-- O que o cliente precisa para desenhar a descida.
function PitRun:View(now)
	local rocks = {}
	for index, rock in ipairs(self.Rocks) do rocks[index] = { Life = rock.Life, Max = rock.Max, Spot = rock.Spot, Turn = rock.Turn, Small = rock.Small } end
	return { Phase = self.Phase, Depth = self.Depth, Start = self.Start, Best = self.Best, Floor = self.Kind, Time = self:TimeLeft(now),
		EndsAt = self.Phase == "dig" and self.EndsAt or nil, LandsAt = self.Phase == "fall" and self.LandsAt or nil,
		Cores = math.floor(self.Cores + 1e-6), Ores = self.Ores, Rocks = rocks, Cards = table.clone(self.Cards),
		Options = self.Phase == "stop" and table.clone(self.Options) or nil, Deal = self.Phase == "stop" and self.Deal or nil,
		Rerolls = self.Rerolls, Record = self.Record, Cleared = self.Cleared, Pressure = self:Pressure(), Lesson = self:Lesson() - 1 }
end

return PitRun
