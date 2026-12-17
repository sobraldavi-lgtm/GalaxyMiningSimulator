-- Ferramenta de mineração visível na mão de cada jogador (só apresentação).
-- Cada cliente desenha a ferramenta de todos a partir do atributo
-- EquippedTool, publicado pelo servidor. Cinco famílias: picareta, broca,
-- martelo, lâmina e emissor; o brilho cresce com o nível da ferramenta.
-- Ferramentas de planeta (campo Planet) trocam o material da família:
--   Vulkar  = basalto com veios e ponta incandescentes e brasas;
--   Cryon   = gelo translúcido com geada e lascas de gelo;
--   Nebulon = cristal prismático com núcleo brilhante e anel orbital.
-- Peças locais sem colisão/consulta/toque e sem massa; no máximo 25 por ferramenta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyGear"
folder.Parent = workspace

local MAX_PARTS = 25
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local HANDLE = Color3.fromHex("#2A2140")
local WRAP = Color3.fromHex("#120A1E")
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromHex("#FFE066")
local Y = CFrame.Angles(0, 0, math.rad(90)) -- deixa o eixo do cilindro na vertical
local cylinder, ball, block = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end
local function reducedMotion()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true or lowGraphics()
end

-- Posição (1, 2, 3) da ferramenta dentro do seu planeta, para o detalhe crescer.
local function planetRank(id, planet)
	local own = Config.Upgrades[id]
	if not own or not planet then return 1 end
	local rank = 1
	for _, upgrade in pairs(Config.Upgrades) do
		if upgrade.Planet == planet and upgrade.Price < own.Price then rank += 1 end
	end
	return math.clamp(rank, 1, 3)
end

-- Paleta de materiais por tema. "main" = corpo da cabeça; "alt" = metal
-- secundário; "edge" = pontas, fios e acentos que brilham.
local function palette(info)
	local accent = info.Color
	-- Cores muito escuras (Buraco Negro, Dimensional) brilham em violeta,
	-- senão o neon fica preto e some.
	local luminance = 0.299 * accent.R + 0.587 * accent.G + 0.114 * accent.B
	local glowColor = luminance < 0.3 and accent:Lerp(Color3.fromHex("#B48CFF"), 0.65) or accent
	local glowing = info.Tier >= 10
	local planet = info.Planet
	if planet == "Vulkar" then
		return {
			handle = { Color3.fromHex("#1E1414"), Enum.Material.Basalt }, wrap = Color3.fromHex("#3A1A10"),
			ring = { accent, Enum.Material.Neon }, gem = Color3.fromHex("#FFB03A"),
			main = { Color3.fromHex("#2B1F1C"), Enum.Material.Basalt, 0 },
			alt = { Color3.fromHex("#45302A"), Enum.Material.Slate, 0 },
			edge = { accent, Enum.Material.Neon, 0 },
			light = accent, glow = accent,
		}
	elseif planet == "Cryon" then
		return {
			handle = { Color3.fromHex("#2D4A66"), Enum.Material.Metal }, wrap = Color3.fromHex("#DDEFFF"),
			ring = { accent:Lerp(WHITE, 0.3), Enum.Material.Neon }, gem = Color3.fromHex("#E8FBFF"),
			main = { Color3.fromHex("#CDEFFF"), Enum.Material.Ice, 0.15 },
			alt = { accent, Enum.Material.Glass, 0.3 },
			edge = { accent:Lerp(WHITE, 0.45), Enum.Material.Neon, 0.25 },
			light = accent:Lerp(WHITE, 0.4), glow = accent,
		}
	elseif planet == "Nebulon" then
		return {
			handle = { Color3.fromHex("#1A1030"), Enum.Material.Metal }, wrap = Color3.fromHex("#2E1A4F"),
			ring = { Color3.fromHex("#FF7BF2"), Enum.Material.Neon }, gem = Color3.fromHex("#FF9BF5"),
			main = { Color3.fromHex("#FF7BF2"), Enum.Material.Glass, 0.3 },
			alt = { Color3.fromHex("#8A5CFF"), Enum.Material.Glass, 0.3 },
			edge = { accent:Lerp(Color3.fromHex("#FF7BF2"), 0.35), Enum.Material.Neon, 0.1 },
			light = Color3.fromHex("#D08CFF"), glow = accent,
		}
	end
	-- Terra Nova: acabamento por faixa de nível: madeira (1–4), metal (5–9),
	-- sci-fi (10–14), lendária (15+). Neon só como acento nas avançadas.
	local tier = info.Tier
	return {
		handle = { tier < 5 and Color3.fromHex("#8A5A36") or HANDLE, tier < 5 and Enum.Material.Wood or Enum.Material.Metal },
		wrap = WRAP,
		ring = { glowing and glowColor or accent, glowing and Enum.Material.Neon or Enum.Material.Metal },
		gem = GOLD,
		main = { accent, Enum.Material.Metal, 0 },
		alt = { accent:Lerp(WHITE, 0.45), Enum.Material.Metal, 0 },
		edge = { glowing and glowColor or accent, glowing and Enum.Material.Neon or Enum.Material.SmoothPlastic, 0 },
		light = glowColor, glow = glowColor,
	}
end

-- Monta a lista de peças em coordenadas da empunhadura (+Y = ao longo do cabo,
-- +Z = para o braço). Devolve também os pontos do rastro e da ponta.
local function design(info)
	local parts = {}
	local style = palette(info)
	local tier = info.Tier
	local planet = info.Planet
	local rank = planetRank(info.Id, planet)
	local function add(cframe, size, color, material, shape, transparency, extra)
		local spec = { cframe = cframe, size = size, color = color, material = material or Enum.Material.SmoothPlastic,
			shape = shape or block, transparency = transparency or 0 }
		if extra then
			for key, value in pairs(extra) do spec[key] = value end
		end
		table.insert(parts, spec)
		return #parts
	end
	local function addStyled(cframe, size, look, shape, extra)
		return add(cframe, size, look[1], look[2], shape, look[3], extra)
	end
	local main, alt, edge = style.main, style.alt, style.edge

	-- Cabo (peça 1 = Handle). Vai de -0,9 a 2,1; a mão segura em 0.
	add(CFrame.new(0, 0.6, 0) * Y, Vector3.new(3, 0.3, 0.3), style.handle[1], style.handle[2], cylinder)
	add(CFrame.new(0, -0.35, 0) * Y, Vector3.new(0.25, 0.38, 0.38), style.wrap, Enum.Material.Fabric, cylinder)
	add(CFrame.new(0, 0.15, 0) * Y, Vector3.new(0.25, 0.38, 0.38), style.wrap, Enum.Material.Fabric, cylinder)
	add(CFrame.new(0, -0.95, 0), Vector3.new(0.42, 0.42, 0.42), edge[1], edge[2], ball, edge[3])
	if tier >= 5 then
		-- Anéis de cor no cabo, fora da mão.
		for _, height in ipairs({ 0.75, 1.55 }) do
			add(CFrame.new(0, height, 0) * Y, Vector3.new(0.12, 0.36, 0.36), style.ring[1], style.ring[2], cylinder)
		end
	end
	if tier >= 15 and not planet then
		-- Lendárias de Terra Nova: halo em volta da cabeça e gema na base.
		add(CFrame.new(0, 2.35, 0) * Y, Vector3.new(0.06, 2.1, 2.1), style.glow:Lerp(WHITE, 0.35), Enum.Material.Neon,
			cylinder, 0.35)
		add(CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.26, 0.26, 0.26), GOLD, Enum.Material.Neon)
	end
	-- Gemas no cabo: uma a cada 4 níveis (até 5), para ler o nível de longe.
	for index = 1, math.min(5, math.ceil(tier / 4)) do
		add(CFrame.new(0, 0.85 + index * 0.2, -0.17), Vector3.new(0.12, 0.12, 0.12), style.gem, Enum.Material.Neon, ball)
	end

	-- Cabeça por família. head = centro, size = meia-largura/profundidade da cabeça.
	local family = info.Family
	local head, headDepth, headWidth, tip, trailA, trailB
	if family == "pickaxe" then
		addStyled(CFrame.new(0, 2.15, 0), Vector3.new(0.55, 0.55, 0.6), main)
		for _, side in ipairs({ -1, 1 }) do
			addStyled(CFrame.new(side * 0.8, 2.05, 0) * CFrame.Angles(0, 0, math.rad(side * -18)),
				Vector3.new(1.3, 0.3, 0.4), alt)
			addStyled(CFrame.new(side * 1.5, 1.77, 0) * CFrame.Angles(0, 0, math.rad(side * -40)),
				Vector3.new(0.5, 0.22, 0.3), edge)
		end
		head, headDepth, headWidth = Vector3.new(0, 2.15, 0), 0.6, 1.7
		tip, trailA, trailB = Vector3.new(1.6, 1.7, 0), Vector3.new(-1.5, 1.8, 0), Vector3.new(1.5, 1.8, 0)
	elseif family == "drill" then
		addStyled(CFrame.new(0, 1.85, 0), Vector3.new(0.75, 0.55, 0.75), main)
		local radii = { 0.7, 0.56, 0.42, 0.28 }
		for index, radius in ipairs(radii) do
			addStyled(CFrame.new(0, 2.15 + index * 0.38, 0) * Y, Vector3.new(0.4, radius, radius),
				index % 2 == 0 and edge or alt, cylinder)
		end
		addStyled(CFrame.new(0, 3.82, 0), Vector3.new(0.2, 0.2, 0.2), { edge[1]:Lerp(WHITE, 0.3), Enum.Material.Neon, 0 }, ball)
		head, headDepth, headWidth = Vector3.new(0, 2.7, 0), 0.7, 0.4
		tip, trailA, trailB = Vector3.new(0, 3.85, 0), Vector3.new(0, 2.2, 0), Vector3.new(0, 3.85, 0)
	elseif family == "hammer" then
		addStyled(CFrame.new(0, 2.3, 0), Vector3.new(1.6, 0.85, 0.85), main)
		addStyled(CFrame.new(0, 2.3, 0), Vector3.new(0.4, 0.95, 0.95), alt)
		for _, side in ipairs({ -1, 1 }) do
			addStyled(CFrame.new(side * 0.84, 2.3, 0), Vector3.new(0.1, 0.6, 0.6), edge)
		end
		head, headDepth, headWidth = Vector3.new(0, 2.3, 0), 0.85, 0.8
		tip, trailA, trailB = Vector3.new(0.85, 2.3, 0), Vector3.new(-0.8, 2.3, 0), Vector3.new(0.8, 2.3, 0)
	elseif family == "blade" then
		addStyled(CFrame.new(0, 2.15, 0), Vector3.new(1.05, 0.2, 0.32), alt)
		if planet then
			addStyled(CFrame.new(0, 3.45, 0), Vector3.new(0.5, 2.4, 0.12), main)
		else
			local glowing = tier >= 10
			add(CFrame.new(0, 3.45, 0), Vector3.new(0.5, 2.4, 0.12), glowing and style.glow or info.Color,
				glowing and Enum.Material.Neon or Enum.Material.Glass, nil, glowing and 0.1 or 0.15)
		end
		addStyled(CFrame.new(0, 4.75, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.36, 0.36, 0.12), edge)
		add(CFrame.new(0, 3.45, -0.07), Vector3.new(0.08, 2.2, 0.04), planet and edge[1] or WHITE, Enum.Material.Neon)
		head, headDepth, headWidth = Vector3.new(0, 3.45, 0), 0.12, 0.25
		tip, trailA, trailB = Vector3.new(0, 4.75, 0), Vector3.new(0, 2.3, 0), Vector3.new(0, 4.7, 0)
	else -- laser / emissor
		addStyled(CFrame.new(0, 2.2, 0), Vector3.new(0.65, 1.2, 0.65), planet and main or alt)
		add(CFrame.new(0, 3.2, 0) * Y, Vector3.new(1.2, 0.36, 0.36), planet and alt[1] or HANDLE,
			planet and alt[2] or Enum.Material.Metal, cylinder, planet and alt[3] or 0)
		for _, height in ipairs({ 2.75, 3.15, 3.55 }) do
			add(CFrame.new(0, height, 0) * Y, Vector3.new(0.1, 0.52, 0.52), edge[1], Enum.Material.Neon, cylinder, edge[3])
		end
		add(CFrame.new(0, 3.95, 0), Vector3.new(0.42, 0.42, 0.42), edge[1]:Lerp(WHITE, 0.25), Enum.Material.Neon, ball)
		head, headDepth, headWidth = Vector3.new(0, 2.2, 0), 0.65, 0.35
		tip, trailA, trailB = Vector3.new(0, 3.95, 0), Vector3.new(0, 2.4, 0), Vector3.new(0, 3.95, 0)
	end

	-- Tema do planeta por cima da família.
	if planet == "Vulkar" then
		-- Veios incandescentes nas faces da cabeça (frente e verso).
		for _, side in ipairs({ -1, 1 }) do
			add(CFrame.new(head + Vector3.new(0, 0, side * (headDepth / 2 + 0.01))) * CFrame.Angles(0, 0, math.rad(side * 25)),
				Vector3.new(math.max(0.5, headWidth * 1.2), 0.06, 0.03), style.glow, Enum.Material.Neon)
		end
		-- Brasas soltas em volta da cabeça (mais nas melhores).
		local spots = { Vector3.new(0.45, 0.35, 0.3), Vector3.new(-0.4, 0.5, -0.25), Vector3.new(0.2, 0.75, -0.35),
			Vector3.new(-0.3, 0.2, 0.4) }
		for index = 1, rank + 1 do
			add(CFrame.new(head + spots[index] + Vector3.new(0, headWidth * 0.2, 0)), Vector3.new(0.13, 0.13, 0.13),
				index % 2 == 0 and Color3.fromHex("#FFD23F") or Color3.fromHex("#FF6A2A"), Enum.Material.Neon, ball, 0.1,
				{ role = "ember" })
		end
	elseif planet == "Cryon" then
		-- Colar de geada logo abaixo da cabeça e lascas de gelo saindo dela.
		add(CFrame.new(0, 1.95, 0) * Y, Vector3.new(0.16, 0.44, 0.44), Color3.fromHex("#F4FBFF"), Enum.Material.Snow, cylinder)
		local shards = { { 1, 30 }, { -1, -35 }, { 1, 60 }, { -1, -65 }, { 1, 10 } }
		for index = 1, rank + 2 do
			local side, angle = shards[index][1], shards[index][2]
			local offset = Vector3.new(side * (headWidth * 0.6 + 0.1), 0.15 + index * 0.08, (index % 2 == 0 and -1 or 1) * 0.12)
			add(CFrame.new(head + offset) * CFrame.Angles(0, math.rad(45), math.rad(-angle)),
				Vector3.new(0.12, 0.38 + 0.05 * index, 0.12), Color3.fromHex("#BFF0FF"), Enum.Material.Ice, nil, 0.2)
		end
	elseif planet == "Nebulon" then
		-- Núcleo brilhante dentro do cristal e anel orbital com luas.
		add(CFrame.new(head), Vector3.new(0.36, 0.36, 0.36), style.glow:Lerp(WHITE, 0.35), Enum.Material.Neon, ball)
		local ringSize = math.max(1.4, headWidth * 2 + 0.6)
		local ring = add(CFrame.new(head) * CFrame.Angles(math.rad(25), 0, 0) * Y,
			Vector3.new(0.05, ringSize, ringSize), Color3.fromHex("#C08CFF"), Enum.Material.Neon, cylinder, 0.6,
			{ role = "spin" })
		for index = 1, rank do
			local angle = (index - 1) * (2 * math.pi / rank)
			local local_ = CFrame.new(head) * CFrame.Angles(math.rad(25), 0, 0)
				* CFrame.new(math.cos(angle) * ringSize / 2, 0, math.sin(angle) * ringSize / 2)
			add(local_, Vector3.new(0.16, 0.16, 0.16), index % 2 == 0 and Color3.fromHex("#8A5CFF") or Color3.fromHex("#FFF4B0"),
				Enum.Material.Neon, ball, 0, { weldTo = ring })
		end
	end

	-- Segurança: nunca passa do limite de peças.
	while #parts > MAX_PARTS do table.remove(parts) end
	return parts, { tip = tip, head = head, trailA = trailA, trailB = trailB }
end

local rigs = {}

local function clear(player)
	local rig = rigs[player]
	if rig then
		rig.model:Destroy()
		rigs[player] = nil
	end
end

local function emitter(parent, color, info)
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = SPARKLE
	particles.Color = color
	particles.LightEmission = 1
	particles.Rate = 10
	particles.Lifetime = NumberRange.new(0.3, 0.7)
	particles.Speed = NumberRange.new(0.5, 1.5)
	particles.Size = NumberSequence.new(0.25, 0)
	particles.SpreadAngle = Vector2.new(180, 180)
	for key, value in pairs(info or {}) do
		particles[key] = value
	end
	particles.Parent = parent
	return particles
end

local function attach(player, celebrate)
	clear(player)
	local character = player.Character
	if not character then return end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then return end
	local info = ArtStyle.tool(player:GetAttribute("EquippedTool"))
	-- Empunhadura: usa o RightGripAttachment do avatar (encaixa na palma em
	-- qualquer escala); sem ele, um ponto aproximado na base da mão.
	local gripAttachment = hand:FindFirstChild("RightGripAttachment")
	local gripOffset
	if gripAttachment and gripAttachment:IsA("Attachment") then
		gripOffset = CFrame.new(gripAttachment.Position) * CFrame.Angles(math.rad(-90), 0, 0)
	else
		gripOffset = CFrame.new(0, -hand.Size.Y / 2 + (hand.Name == "RightHand" and 0.05 or 0), 0)
			* CFrame.Angles(math.rad(-90), 0, 0)
	end
	local ok, specs, anchors = pcall(design, info)
	if not ok then
		-- Id ou dados inesperados: cai no visual básico sem quebrar o script.
		info = ArtStyle.tool(nil)
		specs, anchors = design(info)
	end
	local low = lowGraphics()

	local model = Instance.new("Model")
	model.Name = player.Name .. "_" .. info.Id
	local handle
	local grip = hand.CFrame * gripOffset
	local built = {}
	local spinners, embers = {}, {}
	for index, spec in ipairs(specs) do
		local part = Instance.new("Part")
		part.Name = index == 1 and "Handle" or "Piece"
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Shape = spec.shape
		part.Size = spec.size
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = grip * spec.cframe
		part.Parent = model
		built[index] = part
		if index == 1 then
			handle = part
			handle:SetAttribute("Local", spec.cframe)
		elseif spec.role == "spin" then
			-- Anel orbital: Weld com C0 animável (gira em volta do próprio eixo).
			local base = specs[1].cframe:Inverse() * spec.cframe
			local weld = Instance.new("Weld")
			weld.Part0 = handle
			weld.Part1 = part
			weld.C0 = base
			weld.Parent = part
			table.insert(spinners, { weld = weld, base = base })
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = spec.weldTo and built[spec.weldTo] or handle
			weld.Part1 = part
			weld.Parent = part
			if spec.role == "ember" then table.insert(embers, part) end
		end
	end
	-- Solda principal com C0 animável (balanço do golpe).
	local localGrip = handle:GetAttribute("Local")
	local weld = Instance.new("Weld")
	weld.Name = "GripWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = gripOffset
	weld.C1 = localGrip:Inverse()
	weld.Parent = handle

	local tipAttachment = Instance.new("Attachment")
	tipAttachment.Name = "Tip"
	tipAttachment.Position = localGrip:PointToObjectSpace(anchors.tip)
	tipAttachment.Parent = handle
	local style = palette(info)

	-- Brilho cresce com o nível: luz a partir do 10º, partículas a partir do 14º.
	-- Gráficos reduzidos: sem luz nem partículas.
	if info.Tier >= 10 and not low then
		local light = Instance.new("PointLight")
		light.Color = style.light
		light.Range = info.Planet and 10 or 8
		light.Brightness = info.Planet and 1.5 or 1.2
		light.Parent = tipAttachment
	end
	if not low then
		if info.Planet == "Vulkar" then
			-- Brasas subindo da ponta incandescente.
			emitter(tipAttachment, ColorSequence.new(Color3.fromHex("#FFD23F"), Color3.fromHex("#FF3B1F")), {
				Rate = 8, Speed = NumberRange.new(0.6, 1.4), Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.4, 0.9), Size = NumberSequence.new(0.18, 0),
			})
		elseif info.Planet == "Cryon" then
			-- Flocos de geada caindo devagar.
			emitter(tipAttachment, ColorSequence.new(WHITE, Color3.fromHex("#9FE8FF")), {
				Rate = 6, LightEmission = 0.4, Speed = NumberRange.new(0.2, 0.6), Acceleration = Vector3.new(0, -1.5, 0),
				Lifetime = NumberRange.new(0.6, 1.2), Size = NumberSequence.new(0.16, 0.05),
			})
		elseif info.Planet == "Nebulon" then
			emitter(tipAttachment, ColorSequence.new(Color3.fromHex("#FF7BF2"), Color3.fromHex("#8A5CFF")), { Rate = 9 })
		elseif info.Tier >= 14 then
			emitter(tipAttachment, ColorSequence.new(style.glow:Lerp(WHITE, 0.4)))
		end
	end
	-- Rastro de luz no golpe (a partir do 5º nível), ligado só durante o balanço.
	local trail
	if info.Tier >= 5 then
		local lowPoint = Instance.new("Attachment")
		lowPoint.Position = localGrip:PointToObjectSpace(anchors.trailA)
		lowPoint.Parent = handle
		local highPoint = Instance.new("Attachment")
		highPoint.Position = localGrip:PointToObjectSpace(anchors.trailB)
		highPoint.Parent = handle
		trail = Instance.new("Trail")
		trail.Attachment0 = lowPoint
		trail.Attachment1 = highPoint
		trail.Lifetime = 0.18
		trail.LightEmission = 0.5
		trail.Color = ColorSequence.new(style.glow:Lerp(WHITE, 0.3), style.glow)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.Enabled = false
		trail.Parent = handle
	end
	model.PrimaryPart = handle
	model.Parent = folder
	rigs[player] = { model = model, weld = weld, base = gripOffset, trail = trail, spinners = spinners, embers = embers }

	if celebrate and not low then
		local burst = emitter(handle, ColorSequence.new(style.glow, WHITE), {
			Rate = 0, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(6, 12), Size = NumberSequence.new(0.5, 0),
		})
		burst:Emit(30)
		Debris:AddItem(burst, 1)
	end
end

local function track(player)
	local function onCharacter(character)
		-- Espera a mão existir (R15 ou R6).
		local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
		if hand then attach(player, false) end
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function() clear(player) end)
	player:GetAttributeChangedSignal("EquippedTool"):Connect(function() attach(player, true) end)
	if player.Character then task.spawn(onCharacter, player.Character) end
end

for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clear)

-- Gráficos reduzidos liga/desliga luzes e partículas: redesenha todas.
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for player in pairs(rigs) do
		if player.Parent then attach(player, false) end
	end
end)

-- Anel orbital gira e brasas tremulam (leve, 15 Hz); parado com movimento reduzido.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 15 then return end
	elapsed = 0
	if reducedMotion() then return end
	local t = os.clock()
	for _, rig in pairs(rigs) do
		for _, spinner in ipairs(rig.spinners) do
			spinner.weld.C0 = spinner.base * CFrame.Angles(t * 1.5 % (2 * math.pi), 0, 0)
		end
		for _, ember in ipairs(rig.embers) do
			ember.Transparency = 0.05 + math.random() * 0.45
		end
	end
end)

-- Balanço da ferramenta a cada golpe aceito do jogador local.
local swinging = false
playerGui:GetAttributeChangedSignal("GalaxySwing"):Connect(function()
	local rig = rigs[localPlayer]
	if not rig or swinging or playerGui:GetAttribute("GalaxyReduceMotion") then return end
	swinging = true
	if rig.trail then rig.trail.Enabled = true end
	local weld = rig.weld
	local windUp = TweenService:Create(weld, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = rig.base * CFrame.Angles(math.rad(35), 0, 0),
	})
	local strike = TweenService:Create(weld, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		C0 = rig.base * CFrame.Angles(math.rad(-40), 0, 0),
	})
	local settle = TweenService:Create(weld, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		C0 = rig.base,
	})
	windUp.Completed:Once(function() strike:Play() end)
	strike.Completed:Once(function() settle:Play() end)
	settle.Completed:Once(function()
		swinging = false
		if rig.trail then rig.trail.Enabled = false end
	end)
	windUp:Play()
	task.delay(0.6, function()
		swinging = false
		if rig.trail then rig.trail.Enabled = false end
	end)
end)
