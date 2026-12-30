-- Guardiões: a luta contra o chefão de cada mundo, na mesma cratera do meteoro.
-- Um jogador toca o gongo (MeteorSite.Gong) e a luta vale para todos os que
-- estiverem por perto. As regras ficam em GuardianFight; aqui ficam as peças que
-- recebem golpes, as posições conferidas no servidor e o prêmio.
--
-- O cliente só desenha. Ele recebe:
--   * a peça "Guardian" em MeteorSite, com Guardian (mundo), Health, MaxHealth,
--     Phase, StartsAt, EndsAt e, durante o escudo, as peças "Totem1..3";
--   * o RemoteEvent GuardianEvent com cada golpe anunciado (hora do servidor);
--   * o atributo StunnedUntil do próprio jogador.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local GuardianFight = require(script.Parent:WaitForChild("GuardianFight"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))

local Service = {}
local settings = Config.Guardian
local BODY = Vector3.new(10, 14, 10)
local TOTEM = Vector3.new(3.4, 7, 3.4)
local TOTEM_DISTANCE = 11
local STEP = 0.1
local PROMPT_RANGE = 12

local fights = {} -- mundo → { Fight, Part, Site, Center, TotemParts }
local targets = {} -- peça → { World, Totem }
local restUntil = {} -- mundo → hora em que o gongo volta a funcionar
local lastRing = {}
local started = false

local remote = Instance.new("RemoteEvent")
remote.Name = "GuardianEvent"
remote.Parent = ReplicatedStorage

local function siteOf(planetId)
	local world
	if planetId == "TerraNova" then
		world = workspace:FindFirstChild("TerraNova")
	else
		local planets = workspace:FindFirstChild("Planets")
		world = planets and planets:FindFirstChild(planetId)
	end
	return world and world:FindFirstChild("MeteorSite")
end

local function here(player, planetId)
	return Inventory.IsReady(player) and (player:GetAttribute("CurrentPlanet") or "TerraNova") == planetId
end

local function rootOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health > 0 and root or nil
end

local function broadcast(planetId, message)
	for _, player in ipairs(Players:GetPlayers()) do
		if here(player, planetId) then remote:FireClient(player, message) end
	end
end

-- No ar = pés a mais de Wave.Clear do chão. O raio parte da raiz do personagem, que
-- de pé fica a uns 3 studs do chão.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function airborne(root, exclude)
	groundParams.FilterDescendantsInstances = exclude
	return workspace:Raycast(root.Position, Vector3.new(0, -(3 + settings.Wave.Clear), 0), groundParams) == nil
end

local function positionsIn(arena)
	local list, exclude = {}, {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(exclude, player.Character) end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local root = here(player, arena.World) and rootOf(player)
		if root then
			local offset = root.Position - arena.Center
			if math.sqrt(offset.X ^ 2 + offset.Z ^ 2) <= settings.Arena and math.abs(offset.Y) < 40 then
				list[player] = { X = offset.X, Z = offset.Z, Air = airborne(root, exclude) }
			end
		end
	end
	return list
end

local function block(name, size, position)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Transparency = 1 -- quem desenha o guardião é o cliente
	part.CanTouch = false
	part:SetAttribute("Mineable", true)
	return part
end

local function clearTotems(arena)
	for index, part in pairs(arena.TotemParts) do
		targets[part] = nil
		part:Destroy()
		arena.TotemParts[index] = nil
	end
end

local function finish(arena, won)
	local world, fight = arena.World, arena.Fight
	fights[world] = nil
	restUntil[world] = workspace:GetServerTimeNow() + settings.Cooldown
	clearTotems(arena)
	targets[arena.Part] = nil
	if won then
		local rewarded = {}
		for _, winner in ipairs(fight:Winners()) do
			if winner.Player.Parent then
				rewarded[winner.Player] = true
				Inventory.RewardGuardian(winner.Player, world, winner.Perfect)
			end
		end
		for player, fighter in pairs(fight.fighters) do
			if player.Parent and not rewarded[player] and fighter.Blows > 0 then
				Inventory.Publish(player, string.format("Guardião vencido! O prêmio pede %d golpes; você deu %d.",
					settings.RewardBlows, fighter.Blows), "info")
			end
		end
	else
		for player, fighter in pairs(fight.fighters) do
			if player.Parent then
				-- Quem lutou de verdade aprende: ninguém fica preso no mesmo guardião.
				local bonus = fighter.Blows >= settings.RewardBlows and Inventory.LearnGuardian(player, world) or 0
				Inventory.Publish(player, bonus > 0
					and string.format("%s escapou por pouco! Você aprendeu os golpes: +%d%% de dano contra ele. Toque o gongo de novo.", fight.guardian.Name, math.round(bonus * 100))
					or string.format("%s cansou de esperar. Melhore a ferramenta ou chame amigos e toque o gongo de novo.", fight.guardian.Name), "warning")
			end
		end
	end
	arena.Part:SetAttribute("Phase", fight.Phase)
	task.delay(1, function() arena.Part:Destroy() end) -- dá tempo de o cliente ver o fim
end

-- Transforma os acontecimentos da luta em peças, atributos e avisos.
local function apply(arena, events)
	local fight = arena.Fight
	for _, event in ipairs(events) do
		if event.Kind == "attack" then
			local attack = event.Attack
			broadcast(arena.World, { Kind = "attack", World = arena.World, Attack = attack.Kind, At = attack.At,
				Spots = attack.Spots, Radius = attack.Radius, Direction = attack.Direction, Angle = attack.Angle })
		elseif event.Kind == "struck" then
			event.Player:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + settings.Stun)
			remote:FireClient(event.Player, { Kind = "struck", World = arena.World, Attack = event.Attack, Stun = settings.Stun })
		elseif event.Kind == "shield" then
			for index, totem in pairs(fight.Totems) do
				local turn = index / settings.Totems * math.pi * 2 + 0.5
				local part = block("Totem" .. index, TOTEM,
					arena.Center + Vector3.new(math.cos(turn) * TOTEM_DISTANCE, TOTEM.Y / 2, math.sin(turn) * TOTEM_DISTANCE))
				part:SetAttribute("GuardianTotem", index)
				part:SetAttribute("MaxHits", totem.Maximum)
				part:SetAttribute("Remaining", totem.Remaining)
				arena.TotemParts[index] = part
				targets[part] = { World = arena.World, Totem = index }
				part.Parent = arena.Site
			end
		elseif event.Kind == "totem" then
			local part = arena.TotemParts[event.Index]
			arena.TotemParts[event.Index] = nil
			if part then
				targets[part] = nil
				part:Destroy()
			end
		elseif event.Kind == "shieldDown" then
			clearTotems(arena)
		end
		if event.Kind ~= "struck" and event.Kind ~= "attack" then broadcast(arena.World, { Kind = event.Kind, World = arena.World }) end
	end
	if not arena.Part.Parent then return end
	arena.Part:SetAttribute("Health", fight.Health)
	arena.Part:SetAttribute("Phase", fight.Phase)
	arena.Part:SetAttribute("Enraged", fight:Enraged())
	if fight:Over() and fights[arena.World] == arena then finish(arena, fight.Phase == "won") end
end

function Service.IsActive(planetId)
	return fights[planetId] ~= nil
end

function Service.IsTarget(target)
	return targets[target] ~= nil
end

-- Meteoro que ia cair na cratera ocupada: acerta o guardião. Devolve quem lutava
-- (e merece o prêmio do meteoro) ou nil se não havia luta.
function Service.MeteorStrike(planetId, minimum)
	local arena = fights[planetId]
	if not arena then return nil end
	local helpers = {}
	for player, fighter in pairs(arena.Fight.fighters) do
		if player.Parent and fighter.Blows >= minimum then table.insert(helpers, player) end
	end
	broadcast(planetId, { Kind = "meteor", World = planetId })
	apply(arena, arena.Fight:MeteorStrike())
	return helpers
end

local REFUSED = {
	intro = "Espere: ele ainda está chegando.",
	stunned = "Você está tonto. Fuja do próximo golpe!",
	shield = "Escudo de pé! Quebre os geradores em volta dele.",
	over = "Esta luta já acabou.",
}

-- Golpe já com ritmo e personagem validados por Mining.server. Aqui: alcance e regras.
function Service.Hit(player, target, root)
	local entry = targets[target]
	local arena = entry and fights[entry.World]
	if not arena or not here(player, entry.World) then return { Message = REFUSED.over } end
	if (root.Position - target.Position).Magnitude > Config.Reach + target.Size.X / 2 then
		return { Message = "Chegue mais perto do guardião." }
	end
	local now = workspace:GetServerTimeNow()
	local fight = arena.Fight
	local result, events
	if entry.Totem then
		result, events = fight:HitTotem(player, entry.Totem, now)
	else
		result, events = fight:Hit(player, Inventory.GetGuardianPower(player, entry.World), now)
	end
	if result.Refused then return { Message = REFUSED[result.Refused] } end
	local reply = { Target = target, Guardian = true, Damage = math.round(result.Damage * 100) / 100 }
	if entry.Totem then
		if target.Parent then target:SetAttribute("Remaining", result.Remaining) end
		reply.Name, reply.Remaining, reply.Maximum, reply.Totem = "Gerador", result.Remaining, result.Maximum, true
		reply.Message = "Quebre os geradores para derrubar o escudo!"
	else
		local blows = fight:Fighter(player).Blows
		reply.Name, reply.Remaining, reply.Maximum = fight.guardian.Name, fight.Health, fight.MaxHealth
		reply.Message = blows < settings.RewardBlows
			and string.format("Mais %d golpes para garantir o prêmio.", settings.RewardBlows - blows) or "Prêmio garantido. Derrube!"
	end
	apply(arena, events)
	return reply
end

function Service.Forget(player)
	for _, arena in pairs(fights) do arena.Fight:Forget(player) end
	lastRing[player] = nil
end

-- Começa a luta de um mundo. Devolve true ou o motivo da recusa.
function Service.Challenge(player, planetId)
	local guardian
	for _, entry in ipairs(Config.Guardians) do if entry.Id == planetId then guardian = entry end end
	local site = siteOf(planetId)
	local pad = site and site:FindFirstChild("Pad")
	if not guardian or not pad then return false, "Não há guardião por aqui." end
	if fights[planetId] then return false, guardian.Name .. " já está na cratera. Entre na luta!" end
	if site:GetAttribute("State") == "landed" then return false, "Quebrem o meteoro primeiro: a cratera está ocupada." end
	local now = workspace:GetServerTimeNow()
	if now < (restUntil[planetId] or 0) then
		return false, string.format("%s está recuperando o fôlego: %d s.", guardian.Name, math.ceil(restUntil[planetId] - now))
	end
	-- Pad é um disco deitado: a espessura está em Size.X.
	local arena = { World = planetId, Site = site, TotemParts = {}, Center = pad.Position + Vector3.new(0, pad.Size.X / 2, 0) }
	local around = 0
	for _ in pairs(positionsIn(arena)) do around += 1 end
	arena.Fight = GuardianFight.new(settings, guardian, now, math.max(1, around))
	local part = block("Guardian", BODY, arena.Center + Vector3.new(0, BODY.Y / 2, 0))
	part:SetAttribute("Guardian", planetId)
	part:SetAttribute("MaxHealth", arena.Fight.MaxHealth)
	part:SetAttribute("Health", arena.Fight.Health)
	part:SetAttribute("StartsAt", arena.Fight.StartsAt)
	part:SetAttribute("EndsAt", arena.Fight.EndsAt)
	part:SetAttribute("Phase", arena.Fight.Phase)
	arena.Part = part
	targets[part] = { World = planetId }
	fights[planetId] = arena
	-- Ninguém fica preso dentro dele: quem estava no meio da cratera vai para a borda.
	for _, other in ipairs(Players:GetPlayers()) do
		local root = here(other, planetId) and rootOf(other)
		local offset = root and root.Position - arena.Center
		if offset and math.sqrt(offset.X ^ 2 + offset.Z ^ 2) < BODY.X * 0.75 then
			local away = Vector3.new(offset.X, 0, offset.Z)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
			local at = arena.Center + away * 15
			other.Character:PivotTo(CFrame.lookAt(Vector3.new(at.X, root.Position.Y + 1, at.Z), Vector3.new(arena.Center.X, root.Position.Y + 1, arena.Center.Z)))
		end
	end
	part.Parent = site
	broadcast(planetId, { Kind = "arrive", World = planetId, Caller = player.DisplayName })
	return true
end

local function setupGong(planet)
	local site = siteOf(planet.Id)
	local gong = site and site:WaitForChild("Gong", 15)
	if not gong then
		warn("[Guardiões] " .. planet.Id .. ": gongo ausente na cratera; o guardião não pode ser chamado.")
		return
	end
	local guardian
	for _, entry in ipairs(Config.Guardians) do if entry.Id == planet.Id then guardian = entry end end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Challenge"
	prompt.ActionText = "Tocar o gongo"
	prompt.ObjectText = "Desafiar " .. (guardian.Short or guardian.Name)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = PROMPT_RANGE
	prompt.RequiresLineOfSight = false
	prompt.Parent = gong
	prompt.Triggered:Connect(function(player)
		local now = os.clock()
		if now - (lastRing[player] or -math.huge) < 1 then return end
		lastRing[player] = now
		local root = rootOf(player)
		if not root or not here(player, planet.Id) or (root.Position - gong.Position).Magnitude > PROMPT_RANGE + 4 then return end
		local ok, reason = Service.Challenge(player, planet.Id)
		if not ok then Inventory.Publish(player, reason, "warning") end
	end)
end

function Service.Start()
	if started then return end
	started = true
	for _, planet in ipairs(Config.Planets) do
		task.spawn(function()
			-- Os planetas podem chegar depois do início do servidor.
			local deadline = os.clock() + 30
			while not siteOf(planet.Id) and os.clock() < deadline do task.wait(0.5) end
			setupGong(planet)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(STEP)
			for _, arena in pairs(table.clone(fights)) do
				apply(arena, arena.Fight:Step(workspace:GetServerTimeNow(), positionsIn(arena)))
			end
		end
	end)
end

return Service
