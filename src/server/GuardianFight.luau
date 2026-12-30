-- Regras da luta contra um guardião, sem nenhuma API do Roblox (testadas em
-- tests/guardian.spec.luau). GuardianService cuida de peças, posições e avisos.
--
-- Fases: "intro" (ele chega, ninguém bate) → "fight" → "shield" (escudo de pé até
-- quebrarem os geradores) → "fight" → "won" ou "lost" (o tempo acabou).
-- Golpes do guardião, sempre avisados antes:
--   Slam  = marreta: círculos no chão, um em cada jogador; saia de dentro;
--   Wave  = onda que cresce a partir dele; pule quando ela passar;
--   Sweep = rajada em leque; saia da fatia marcada.
-- Quem leva um golpe fica tonto (não bate) por Stun segundos. Ninguém morre.
-- Posições são relativas ao centro da arena: { X, Z, Air }.
local GuardianFight = {}
GuardianFight.__index = GuardianFight

function GuardianFight.new(settings, guardian, now, helpers, roll)
	local extra = math.min(math.max(0, helpers - 1), settings.MaxHelpers)
	local health = guardian.Health * (1 + extra * settings.HealthPerHelper)
	return setmetatable({
		settings = settings, guardian = guardian, roll = roll or math.random,
		Phase = "intro", Health = health, MaxHealth = health,
		StartsAt = now + settings.Intro, EndsAt = now + settings.Intro + settings.Duration,
		blowCap = guardian.Health / settings.MinBlows, -- ninguém derruba o guardião em meia dúzia de golpes
		totemHits = settings.TotemHits + extra * 3,
		nextAttack = now + settings.Intro + 1.5, attackCount = 0, attacks = {}, combo = false,
		fighters = {}, Totems = {},
	}, GuardianFight)
end

function GuardianFight:Fighter(player)
	local fighter = self.fighters[player]
	if not fighter then
		fighter = { Blows = 0, Struck = 0, StunUntil = 0, SafeUntil = 0 }
		self.fighters[player] = fighter
	end
	return fighter
end

function GuardianFight:Forget(player)
	self.fighters[player] = nil
	for _, attack in ipairs(self.attacks) do attack.Seen[player] = nil end
end

function GuardianFight:Over()
	return self.Phase == "won" or self.Phase == "lost"
end

function GuardianFight:Enraged()
	return self.Health <= self.MaxHealth * self.settings.RageAt
end

local function lowerHealth(self, amount, events)
	local settings = self.settings
	local floor = 0
	-- O escudo sobe exatamente na marca: dano que passaria dela é descartado.
	if not self.shieldUsed then floor = self.MaxHealth * settings.ShieldAt end
	local before = self.Health
	self.Health = math.max(floor, before - amount)
	if not self.shieldUsed and self.Health <= floor then
		self.shieldUsed = true
		self.Phase = "shield"
		for index = 1, settings.Totems do self.Totems[index] = { Remaining = self.totemHits, Maximum = self.totemHits } end
		table.insert(events, { Kind = "shield" })
	elseif self.Health <= 0 then
		self.Phase = "won"
		table.insert(events, { Kind = "won" })
	end
	return before - self.Health
end

-- Golpe de um jogador no guardião. Devolve o resultado e os acontecimentos.
function GuardianFight:Hit(player, power, now)
	local events = {}
	if self:Over() then return { Refused = "over" }, events end
	if self.Phase == "intro" then return { Refused = "intro" }, events end
	local fighter = self:Fighter(player)
	if now < fighter.StunUntil then return { Refused = "stunned" }, events end
	if self.Phase == "shield" then return { Refused = "shield" }, events end
	fighter.Blows += 1
	local damage = lowerHealth(self, math.min(power, self.blowCap), events)
	return { Damage = damage }, events
end

local function dropShield(self, events)
	table.clear(self.Totems)
	self.Phase = "fight"
	table.insert(events, { Kind = "shieldDown" })
end

-- Golpe num gerador do escudo: conta em golpes, igual para novato e veterano.
function GuardianFight:HitTotem(player, index, now)
	local events = {}
	local totem = self.Totems[index]
	if self.Phase ~= "shield" or not totem then return { Refused = "over" }, events end
	local fighter = self:Fighter(player)
	if now < fighter.StunUntil then return { Refused = "stunned" }, events end
	fighter.Blows += 1
	totem.Remaining -= 1
	if totem.Remaining <= 0 then
		self.Totems[index] = nil
		table.insert(events, { Kind = "totem", Index = index })
		if next(self.Totems) == nil then dropShield(self, events) end
	end
	return { Damage = 1, Remaining = math.max(0, totem.Remaining), Maximum = totem.Maximum }, events
end

-- Meteoro que cai no meio da luta: acerta o guardião e derruba o escudo.
function GuardianFight:MeteorStrike()
	local events = {}
	if self:Over() then return events end
	if self.Phase == "intro" then self.Phase = "fight" end
	if self.Phase == "shield" then dropShield(self, events) end
	lowerHealth(self, self.MaxHealth * self.settings.MeteorDamage, events)
	return events
end

local function launch(self, kind, now, positions)
	local settings = self.settings
	self.attackCount += 1
	local attack = { Id = self.attackCount, Kind = kind, At = now + settings[kind].Warning, Seen = {} }
	if kind == "Slam" then
		attack.Radius = settings.Slam.Radius
		attack.Spots = {}
		for _, at in pairs(positions) do
			if #attack.Spots < 8 then table.insert(attack.Spots, { at.X, at.Z }) end
			-- Com raiva, cada jogador ganha um segundo círculo perto do primeiro.
			if self:Enraged() and #attack.Spots < 8 then
				local turn = self.roll() * math.pi * 2
				table.insert(attack.Spots, { at.X + math.cos(turn) * settings.Slam.Radius * 1.5, at.Z + math.sin(turn) * settings.Slam.Radius * 1.5 })
			end
		end
	elseif kind == "Sweep" then
		local list = {}
		for _, at in pairs(positions) do table.insert(list, at) end
		local at = list[1 + math.floor(self.roll() * #list)] or list[1]
		attack.Direction = math.deg(math.atan2(at.Z, at.X))
		attack.Angle = settings.Sweep.Angle
	end
	table.insert(self.attacks, attack)
	return attack
end

local function insideSweep(attack, at)
	local difference = (math.deg(math.atan2(at.Z, at.X)) - attack.Direction + 180) % 360 - 180
	return math.abs(difference) <= attack.Angle / 2
end

local function strike(self, player, attack, now, events)
	local fighter = self:Fighter(player)
	if now < fighter.SafeUntil then return end
	fighter.Struck += 1
	fighter.StunUntil = now + self.settings.Stun
	fighter.SafeUntil = now + self.settings.Stun + 1 -- respiro depois de levantar
	table.insert(events, { Kind = "struck", Player = player, Attack = attack.Kind })
end

-- Confere um golpe em andamento. Devolve true quando ele terminou.
local function resolve(self, attack, now, positions, events)
	local settings = self.settings
	if now < attack.At - (attack.Kind == "Wave" and settings.Wave.Grace or 0) then return false end
	if attack.Kind == "Slam" then
		for player, at in pairs(positions) do
			for _, spot in ipairs(attack.Spots) do
				if math.sqrt((at.X - spot[1]) ^ 2 + (at.Z - spot[2]) ^ 2) <= attack.Radius then
					strike(self, player, attack, now, events)
					break
				end
			end
		end
		return true
	elseif attack.Kind == "Sweep" then
		for player, at in pairs(positions) do
			local distance = math.sqrt(at.X ^ 2 + at.Z ^ 2)
			if distance < settings.Wave.From or insideSweep(attack, at) then strike(self, player, attack, now, events) end
		end
		return true
	end
	-- Onda: vale o instante em que ela passa pelo jogador, com uma folga para a rede.
	local wave = settings.Wave
	local radius = wave.From + wave.Speed * (now - attack.At)
	for player, at in pairs(positions) do
		local distance = math.max(math.sqrt(at.X ^ 2 + at.Z ^ 2), wave.From)
		local late = (radius - distance) / wave.Speed -- segundos desde que passou (negativo = ainda vem)
		local seen = attack.Seen[player]
		if math.abs(late) <= wave.Grace then
			seen = seen or {}
			attack.Seen[player] = seen
			if at.Air then seen.Jumped = true end
		elseif late > wave.Grace and seen and not seen.Done then
			seen.Done = true
			if not seen.Jumped then strike(self, player, attack, now, events) end
		end
	end
	return radius > settings.Arena + wave.Speed * wave.Grace * 2
end

-- Avança a luta. positions = { [jogador] = { X, Z, Air } } de quem está na arena.
function GuardianFight:Step(now, positions)
	local events = {}
	if self:Over() then return events end
	if self.Phase == "intro" then
		if now < self.StartsAt then return events end
		self.Phase = "fight"
		table.insert(events, { Kind = "fight" })
	end
	if now >= self.EndsAt then
		self.Phase = "lost"
		table.insert(events, { Kind = "lost" })
		return events
	end
	for index = #self.attacks, 1, -1 do
		if resolve(self, self.attacks[index], now, positions, events) then table.remove(self.attacks, index) end
	end
	if now >= self.nextAttack and next(positions) ~= nil then
		local settings, kinds = self.settings, self.guardian.Attacks
		local rage = self:Enraged()
		self.cycle = (self.cycle or 0) % #kinds + 1
		table.insert(events, { Kind = "attack", Attack = launch(self, kinds[self.cycle], now, positions) })
		if rage and not self.combo then
			self.combo = true -- com raiva, vem um segundo golpe logo atrás do primeiro
			self.nextAttack = now + 1.5
		else
			self.combo = false
			self.nextAttack = now + (rage and settings.RageEvery or settings.AttackEvery)
		end
	end
	return events
end

-- Quem ganha prêmio: { Player, Blows, Perfect }.
function GuardianFight:Winners()
	local list = {}
	for player, fighter in pairs(self.fighters) do
		if fighter.Blows >= self.settings.RewardBlows then
			table.insert(list, { Player = player, Blows = fighter.Blows,
				Perfect = fighter.Struck == 0 and fighter.Blows >= self.settings.PerfectBlows })
		end
	end
	return list
end

return GuardianFight
