-- Guia de objetivo: feixe do personagem até o alvo da missão atual e um
-- marcador com nome e distância. Mochila cheia tem prioridade (vá vender).
-- Funciona no planeta atual: venda/loja/mina do planeta; o que só existe em
-- outro planeta aponta para a nave ("Volte pela nave" / "Viaje até ...").
-- Só apresentação; o servidor continua validando cada ação no local certo.
-- Visual de sinalização de mina: linha pintada laranja e placa osso com tinta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetShips = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetShips"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local remote = ClientState.Remote
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local C = Theme.Color
-- Paleta "Companhia de Mineração Orion" (chaves novas do tema, com reserva).
local P = {
	Charcoal = C.Charcoal or Color3.fromHex("#1F2326"),
	Graphite = C.Graphite or Color3.fromHex("#2C3236"),
	Bone = C.Bone or Color3.fromHex("#E9E1CF"),
	Ink = C.Ink,
	Chalk = C.Chalk or Color3.fromHex("#F2EDE3"),
	Dust = C.Dust or Color3.fromHex("#A39E92"),
	Orange = C.Orange,
	Mustard = C.Gold,
	Moss = C.Moss or Color3.fromHex("#6BA34A"),
	Teal = C.Teal or Color3.fromHex("#2F7F86"),
	Brick = C.Brick or Color3.fromHex("#C2412D"),
	Plum = C.Plum,
	Shadow = C.Shadow or Color3.fromHex("#121416"),
}
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local MONO = Theme.Font.Mono or pickFont("RobotoMono", Enum.Font.Code)

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca com cantos pouco arredondados e contorno fino escuro.
local function plate(object, color, radius)
	object.BackgroundColor3 = color or P.Graphite
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, radius or 4)
	return edge(object, P.Shadow, 1)
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local ARRIVE_DISTANCE = 14

-- Onde fica o alvo de cada tipo de missão (caminhos dentro de TerraNova).
local missionTargets = {
	Buy = { "Shop", "PurchaseDesk", "Loja Orion" },
	Transmitter = { "Cave", "Transmitter", "Transmissor da caverna" },
}

-- Ovo que resolve uma missão de pet: o do bicho pedido, o próprio ovo ou, para juntar
-- repetidos, o mais barato do mundo atual.
local function missionEgg(mission, here)
	if mission.Kind == "Pet" then return (PetShips.best(Config, mission.Target)) end
	if mission.Kind == "Hatch" then return PetShips.egg(Config, mission.Target) end
	if mission.Kind == "Fuse" then return PetShips.sold(Config, here, Config.PetShips[1].Id) end
	return nil
end

local function find(group, name)
	local world = workspace:FindFirstChild("TerraNova")
	local folder = world and world:FindFirstChild(group)
	return folder and folder:FindFirstChild(name)
end

-- ---------- Planetas (Workspace.Planets.<Id>) ----------
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end

-- Planeta atual: atributo do servidor; sem ele, pela posição do personagem.
local function currentPlanet(origin)
	local attribute = player:GetAttribute("CurrentPlanet")
	if type(attribute) == "string" and planetById[attribute] then return attribute end
	for _, planet in ipairs(Config.Planets) do
		local offset = Vector2.new(origin.X - planet.Origin[1], origin.Z - planet.Origin[2])
		if planet.Id ~= "TerraNova" and offset.Magnitude <= 220 then return planet.Id end
	end
	return "TerraNova"
end

local function planetModel(planetId)
	if planetId == "TerraNova" then return workspace:FindFirstChild("TerraNova") end
	local planets = workspace:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(planetId)
end

-- Caminho dentro do planeta (ex.: "SaleStation", "Counter"); só devolve peças.
local function findIn(planetId, ...)
	local node = planetModel(planetId)
	for _, name in ipairs({ ... }) do
		node = node and node:FindFirstChild(name)
	end
	return node and node:IsA("BasePart") and node or nil
end

-- Planeta onde um minério é extraído (minérios sem Planet são de Terra Nova).
local function orePlanet(oreType)
	local ore = Config.Ores[oreType]
	return ore and ore.Planet or "TerraNova"
end

-- Depósito mais próximo de um tipo de minério (no planeta onde ele existe).
local function nearestDeposit(oreType, origin)
	local world = planetModel(orePlanet(oreType))
	local deposits = world and world:FindFirstChild("OreDeposits")
	local folder = deposits and deposits:FindFirstChild(oreType)
	if not folder then return nil end
	local best, bestDistance
	for _, part in ipairs(folder:GetChildren()) do
		if part:IsA("BasePart") and part.Name:match("^Base%d$") then
			local distance = (part.Position - origin).Magnitude
			if not bestDistance or distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end

-- Balcão de venda mais perto: a Estação (ou o terminal do planeta) e os postos das minas.
local function nearestCounter(here, origin)
	local best = findIn(here, "SaleStation", "Counter")
	local posts = planetModel(here) and planetModel(here):FindFirstChild("SalePosts")
	for _, post in ipairs(posts and posts:GetChildren() or {}) do
		local counter = post:FindFirstChild("Counter")
		if counter and (not best or (counter.Position - origin).Magnitude < (best.Position - origin).Magnitude) then
			best = counter
		end
	end
	return best
end

local zoneById = {}
for _, zone in ipairs(Config.Zones) do zoneById[zone.Id] = zone end
local function zoneOpen(zone, s)
	return (zone.Price == 0 and not zone.Requires) or (s.Zones ~= nil and s.Zones[zone.Id] == true)
end

-- Depósito mais perto entre todos os minérios liberados deste planeta.
local function nearestOpenDeposit(here, origin, s)
	local best
	for _, zone in ipairs(Config.Zones) do
		if zoneOpen(zone, s) then
			for _, oreId in ipairs(zone.Ores) do
				local base = orePlanet(oreId) == here and nearestDeposit(oreId, origin) or nil
				if base and (not best or (base.Position - origin).Magnitude < (best.Position - origin).Magnitude) then best = base end
			end
		end
	end
	return best
end

-- ---------- Feixe e marcador ----------
local beam = Instance.new("Beam")
beam.Name = "GalaxyGuide"
-- Prende uma ponta do feixe a uma peça. A ponta é sempre nova: a antiga é destruída junto com o
-- personagem (ao morrer) ou com o destino, e uma peça destruída não pode mudar de lugar.
local function hook(side, part, offset)
	local old = beam[side]
	if old and old.Parent == part then return false end
	if old then old:Destroy() end
	local point = Instance.new("Attachment")
	point.Name = "GalaxyGuide" .. side
	point.Position = offset
	point.Parent = part
	beam[side] = point
	return true
end
beam.FaceCamera = true
beam.Segments = 24
beam.Width0 = 0.35
beam.Width1 = 0.35
beam.CurveSize0 = 6
beam.CurveSize1 = -6
-- Linha de tinta, sem brilho próprio nem textura cintilante.
beam.LightEmission = 0
beam.LightInfluence = 0.3
beam.Color = ColorSequence.new(P.Orange, P.Bone)
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.9),
	NumberSequenceKeypoint.new(0.2, 0.35),
	NumberSequenceKeypoint.new(0.85, 0.35),
	NumberSequenceKeypoint.new(1, 0.9),
})
beam.Enabled = false
beam.Parent = workspace

local marker = Instance.new("BillboardGui")
marker.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
marker.Name = "GalaxyGuideMarker"
marker.AlwaysOnTop = true
marker.Size = UDim2.fromOffset(220, 74)
marker.StudsOffset = Vector3.new(0, 5, 0)
marker.LightInfluence = 0
marker.ResetOnSpawn = false
marker.Enabled = false
marker.Parent = playerGui
-- Placa de sinalização: chapa osso, faixa laranja e texto tinta.
local card = Instance.new("Frame")
card.Position = UDim2.fromOffset(30, 6)
card.Size = UDim2.new(1, -34, 0, 46)
local cardEdge = plate(card, P.Bone, 3)
cardEdge.Color = P.Ink
cardEdge.Thickness = 2
card.Parent = marker
local band = Instance.new("Frame")
band.Size = UDim2.new(0, 6, 1, 0)
band.BackgroundColor3 = P.Orange
band.BorderSizePixel = 0
band.Parent = card
local pin = Theme.badge(card, "pin", P.Orange, 44)
pin.AnchorPoint = Vector2.new(0, 0.5)
pin.Position = UDim2.new(0, -22, 0.5, 0)
pin.ZIndex = 3
local label = text(card, "", 15, P.Ink)
label.TextXAlignment = Enum.TextXAlignment.Left
label.Position = UDim2.fromOffset(28, 3)
label.Size = UDim2.new(1, -36, 0, 22)
Theme.fitText(label, 15, 9)
local distanceLabel = text(card, "", 12, P.Graphite, MONO)
distanceLabel.TextXAlignment = Enum.TextXAlignment.Left
distanceLabel.Position = UDim2.fromOffset(28, 25)
distanceLabel.Size = UDim2.new(1, -36, 0, 16)
-- Seta pintada descendo até o alvo.
local arrow = Instance.new("Frame")
arrow.AnchorPoint = Vector2.new(0.5, 0)
arrow.Position = UDim2.new(0.5, 15, 0, 52)
arrow.Size = UDim2.fromOffset(14, 14)
arrow.Rotation = 45
arrow.BackgroundColor3 = P.Orange
arrow.BorderSizePixel = 0
edge(arrow, P.Shadow, 2)
arrow.Parent = marker

-- ---------- Estado ----------
local state
ClientState.Subscribe(function(snapshot)
	state = snapshot
end)

-- Fora de Terra Nova: objetivos que só existem lá viram "volte pela nave";
-- objetivos de outro planeta, "viaje pela nave/Hangar".
local function shipTarget(planetId)
	if planetId == "TerraNova" then return find("Hangar", "LandingPad") end
	return findIn(planetId, "ShipTerminal") or findIn(planetId, "ArrivalPad")
end

-- Minério: depósito se estiver neste planeta; senão, a nave rumo ao planeta dele.
local function mineTarget(oreType, text, here, origin)
	local where = orePlanet(oreType)
	if where == here then
		return nearestDeposit(oreType, origin), text
	end
	local planet = planetById[where]
	if where == "TerraNova" then
		return shipTarget(here), "Volte pela nave: " .. text
	end
	return shipTarget(here), "Viaje até " .. (planet and planet.Name or where) .. ": " .. text
end

-- Destino pedido pelo jogador (Áreas, "Ir vender", compra longe da loja): vale
-- mais que a missão até ele chegar perto. Quem pede é a HUD (Inventory.client).
local chosen = Instance.new("ObjectValue")
chosen.Name = "GalaxyGuideTarget"
chosen.Parent = player

-- Decide o alvo a partir do estado mais recente.
local function resolve(origin)
	if not state then return nil end
	local wanted = chosen.Value
	if wanted then
		if wanted:IsDescendantOf(workspace) and (wanted.Position - origin).Magnitude > ARRIVE_DISTANCE then
			return wanted, chosen:GetAttribute("Label") or "Siga por aqui"
		end
		chosen.Value = nil
	end
	local here = currentPlanet(origin)
	local away = here ~= "TerraNova"
	if state.Full then
		return nearestCounter(here, origin), "Mochila cheia. Venda aqui."
	end
	local mission = Config.Missions[state.MissionIndex]
	-- Pedido da Vó: quando é a missão, ou quando o jogador pediu o caminho no Diário.
	if mission and mission.Kind == "Pot" or playerGui:GetAttribute("GalaxyPotGuide") then
		local item, _, wait = ArtStyle.potRequest(state)
		if item and wait == 0 then return mineTarget(item.Ore, item.Name .. " para a Vó", here, origin) end
		if mission and mission.Kind == "Pot" then return nearestOpenDeposit(here, origin, state), "Minere enquanto a Vó não liga" end
	end
	-- Missão de andar, ou licença que ainda pede um andar mais fundo: o elevador deste mundo.
	local zoneWanted = mission and mission.Kind == "Zone" and zoneById[mission.Target]
	local deep = mission and mission.Kind == "PitDepth" and mission.Goal
		or zoneWanted and ArtStyle.depthInTheWay(zoneWanted, state) and "Desça até o andar " .. zoneWanted.Depth
	if deep and state.PitLevel > state.PitBest then return findIn(here, "Pit", "Lever"), deep end
	if deep then return nearestOpenDeposit(here, origin, state), "Fique mais forte para descer mais" end
	if mission and (mission.Kind == "Sky" or mission.Kind == "Expedition") then return nil end -- resolve-se na janela Céu
	if mission and mission.Kind == "Gold" then
		local vein = player:FindFirstChild("GalaxyGoldVein")
		if vein and vein.Value and vein.Value:IsDescendantOf(workspace) then return vein.Value, "Veio dourado" end
		return nearestOpenDeposit(here, origin, state), "Quebre um depósito para achar o veio"
	end
	if mission and mission.Kind == "Crack" then
		local crack = player:FindFirstChild("GalaxyCrack")
		if crack and crack.Value and crack.Value:IsDescendantOf(workspace) then return crack.Value, "Bata na rachadura" end
		return nearestOpenDeposit(here, origin, state), "Minere para achar a rachadura"
	end
	if mission and mission.Kind == "Guardian" then
		local where = planetById[mission.Target]
		if mission.Target ~= here then
			return shipTarget(here), (mission.Target == "TerraNova" and "Volte pela nave" or "Viaje até " .. (where and where.Name or mission.Target)) .. ": " .. mission.Goal
		end
		local site = planetModel(here) and planetModel(here):FindFirstChild("MeteorSite")
		return site and (site:FindFirstChild("Guardian") or site:FindFirstChild("Gong")), mission.Goal
	end
	if mission and mission.Kind == "Meteor" then
		local site = planetModel(here) and planetModel(here):FindFirstChild("MeteorSite")
		local stage = site and site:GetAttribute("State")
		if stage == "warning" or stage == "landed" then return site:FindFirstChild("Pad"), "Meteoro na cratera" end
	end
	if mission and mission.Kind == "Zone" then
		-- Com nível e Créditos, vai até a compra; antes disso, o caminho é minerar.
		local zone = zoneById[mission.Target]
		local ready = zone and state.Level >= zone.Level and state.Credits >= zone.Price
			and (not zone.Requires or zoneOpen(zoneById[zone.Requires], state)) and not ArtStyle.guardianInTheWay(zone, state) and not ArtStyle.depthInTheWay(zone, state)
		if ready then
			if zone.Planet then return shipTarget("TerraNova") or shipTarget(here), mission.Goal end
			if away then return shipTarget(here), "Volte pela nave: " .. mission.Goal end
			return findIn("TerraNova", "ZoneBarriers", zone.Id, "AccessTerminal"), mission.Goal
		end
	end
	if not mission then
		local item, _, wait = ArtStyle.potRequest(state)
		if item and wait == 0 then return mineTarget(item.Ore, item.Name .. " para a Vó", here, origin) end
	end
	if not mission or mission.Kind == "Zone" or mission.Kind == "Meteor" then
		-- Sem destino próprio agora: guia até o minério de um contrato de
		-- mineração, preferindo um minério do planeta atual.
		local chosen
		for _, contract in ipairs(state.Contracts or {}) do
			if contract.Kind == "Mine" then
				if orePlanet(contract.Target) == here then
					chosen = contract
					break
				end
				chosen = chosen or contract
			end
		end
		if chosen then
			local ore = Config.Ores[chosen.Target]
			return mineTarget(chosen.Target, "Contrato: " .. (ore and ore.Name or "minério"), here, origin)
		end
		if mission and mission.Kind == "Zone" then
			return nearestOpenDeposit(here, origin, state), "Minere e venda para liberar a área"
		end
		return nil
	end
	if mission.Kind == "Mine" then
		return mineTarget(mission.Target, mission.Goal, here, origin)
	end
	if mission.Kind == "Sell" then return nearestCounter(here, origin), mission.Goal end
	if mission.Kind == "Fuse" and state.NextFusion and state.NextFusion.Copies >= Config.PetFusion.Copies then
		return findIn(here, "FusionMachine", "Terminal"), "Funda os 5 repetidos aqui"
	end
	local egg = missionEgg(mission, here)
	if egg then
		if PetShips.world(egg) == here then return PetShips.terminal(workspace, egg), mission.Goal end
		return shipTarget(here), "Viaje até " .. PetShips.worldName(Config, egg) .. ": " .. mission.Goal
	end
	if away then
		-- Compra também funciona no terminal do planeta.
		if mission.Kind == "Buy" then
			return findIn(here, "ShopTerminal"), mission.Goal
		end
		-- Caverna e o resto só existem em Terra Nova.
		return shipTarget(here), "Volte pela nave: " .. mission.Goal
	end
	if mission.Kind == "Transmitter" and state.Level < Config.Progression.CaveLevel then
		-- Antes do nível da caverna, o caminho é minerar para ganhar XP.
		return find("MiningAreas", "MiningPlatform"),
			"Minere para chegar ao nível " .. Config.Progression.CaveLevel
	end
	local spec = missionTargets[mission.Kind]
	if not spec then return nil end
	return find(spec[1], spec[2]), mission.Goal
end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then return end
	elapsed = 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hidden = playerGui:GetAttribute("GalaxyPit") or playerGui:GetAttribute("GalaxyHideGuide") or playerGui:GetAttribute("GalaxyMenuOpen")
	local target, goal
	if root and not hidden then
		target, goal = resolve(root.Position)
	end
	local distance = target and root and (target.Position - root.Position).Magnitude or 0
	local show = target ~= nil and distance > ARRIVE_DISTANCE
	beam.Enabled = show
	marker.Enabled = show
	if not show then return end
	hook("Attachment0", root, Vector3.new(0, -1.5, 0))
	if hook("Attachment1", target, Vector3.zero) then marker.Adornee = target end
	label.Text = goal
	distanceLabel.Text = math.floor(distance) .. " m"
end)
