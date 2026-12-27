-- Ferramenta de mineração visível na mão de cada jogador (só apresentação).
-- Cada cliente desenha a ferramenta de todos a partir do atributo
-- EquippedTool, publicado pelo servidor. Cinco famílias: picareta, broca,
-- martelo, lâmina e emissor.
-- Direção de arte 8.0: equipamento usado da Companhia Orion — cabo com fita
-- enrolada, plaqueta com número de série, tinta laranja lascada, metal gasto e
-- rebites. Neon só nos LEDs de carga (1 a 3, um a mais por faixa de nível).
-- O nível aparece em engenharia, não em brilho: cabo de madeira (1–4) → metal
-- com LED (5+) → mãos-francesas (8+) → mangueira (12+) → célula de energia (15+).
-- Ferramentas de planeta (campo Planet) trocam o material da cabeça:
--   Vulkar  = basalto com placas de lava solidificada (material, sem luz);
--   Cryon   = gelo e geleira com colar de neve e lascas de gelo;
--   Nebulon = cristal prismático com lascas de vidro.
-- Peças locais sem colisão/consulta/toque e sem massa; no máximo 25 por ferramenta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local WHITE = Color3.new(1, 1, 1)
local GRAPHITE = Color3.fromHex("#2C3236")
local CHARCOAL = Color3.fromHex("#1F2326")
local TAPE = Color3.fromHex("#5C6166")
local BONE = Color3.fromHex("#E9E1CF")
local INK = Color3.fromHex("#1A1C1E")
local ORION = Color3.fromHex("#F26B1D")
local STEEL = Color3.fromHex("#8E9296")
local BARE = Color3.fromHex("#B4B7B9") -- metal nu (gume e lascas da tinta)
local DUST = Color3.fromHex("#8C8478")
local LED = Color3.fromHex("#7FD05A")
local Y = CFrame.Angles(0, 0, math.rad(90)) -- deixa o eixo do cilindro na vertical
local cylinder, ball, block = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local METAL, SMOOTH = Enum.Material.Metal, Enum.Material.SmoothPlastic

local function resolveFont(name, fallback)
	local ok, font = pcall(function() return Enum.Font[name] end)
	return ok and font or fallback
end
local SERIAL_FONT = resolveFont("RobotoMono", Enum.Font.Code)

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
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

-- Paleta de materiais por tema: { cor, material, transparência }.
-- "main" = corpo da cabeça (metal gasto); "paint" = tinta com a cor da
-- ferramenta (identidade); "edge" = gume, pontas e lentes (metal nu).
local function palette(info)
	local paint = info.Color:Lerp(DUST, 0.3)
	local luminance = 0.299 * paint.R + 0.587 * paint.G + 0.114 * paint.B
	if luminance < 0.22 then
		-- Cores muito escuras (Buraco Negro, Dimensional) viram tinta grafite-azulada legível.
		paint = paint:Lerp(Color3.fromHex("#5A5E7A"), 0.5)
	end
	local planet = info.Planet
	if planet == "Vulkar" then
		return {
			handle = { GRAPHITE, METAL }, paint = { Color3.fromHex("#7A3416"), Enum.Material.CrackedLava, 0 },
			main = { Color3.fromHex("#2B211D"), Enum.Material.Basalt, 0 },
			edge = { Color3.fromHex("#5A463C"), METAL, 0 },
		}
	elseif planet == "Cryon" then
		return {
			handle = { GRAPHITE, METAL }, paint = { paint, Enum.Material.Glacier, 0 },
			main = { Color3.fromHex("#C9D8E0"), Enum.Material.Ice, 0.1 },
			edge = { Color3.fromHex("#DCE8EE"), Enum.Material.Ice, 0.15 },
		}
	elseif planet == "Nebulon" then
		return {
			handle = { GRAPHITE, METAL }, paint = { Color3.fromHex("#2E2838"), Enum.Material.Slate, 0 },
			main = { paint, Enum.Material.Glass, 0.2 },
			edge = { paint:Lerp(WHITE, 0.4), Enum.Material.Glass, 0.15 },
		}
	end
	-- Terra Nova: madeira (1–4), aço gasto (5–14), aço escuro reforçado (15+).
	local tier = info.Tier
	local steel = tier >= 15 and Color3.fromHex("#4A4F54") or tier >= 5 and Color3.fromHex("#6E7276") or Color3.fromHex("#5E5F5C")
	return {
		handle = { tier < 5 and Color3.fromHex("#7A5634") or GRAPHITE, tier < 5 and Enum.Material.Wood or METAL },
		paint = { paint, SMOOTH, 0 },
		main = { steel, METAL, 0 },
		edge = { BARE, METAL, 0 },
	}
end

-- Monta a lista de peças em coordenadas da empunhadura (+Y = ao longo do cabo,
-- +Z = para o braço). Ordem = prioridade: se passar de MAX_PARTS, os últimos
-- detalhes (rebites, reforços) saem primeiro.
local function design(info)
	local parts = {}
	local style = palette(info)
	local tier = info.Tier
	local planet = info.Planet
	local rank = planetRank(info.Id, planet)
	local function add(cframe, size, color, material, shape, transparency, extra)
		local spec = { cframe = cframe, size = size, color = color, material = material or SMOOTH,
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
	local main, paint, edge = style.main, style.paint, style.edge

	-- Cabo (peça 1 = Handle). Vai de -0,9 a 2,1; a mão segura em 0.
	add(CFrame.new(0, 0.6, 0) * Y, Vector3.new(3, 0.3, 0.3), style.handle[1], style.handle[2], cylinder)
	-- Fita enrolada: voltas tortas e de cores diferentes (fita velha + remendo).
	for index, spec in ipairs({ { -0.42, 4, CHARCOAL }, { -0.1, -3, CHARCOAL }, { 0.2, 6, TAPE } }) do
		add(CFrame.new(0, spec[1], 0) * CFrame.Angles(math.rad(spec[2]), 0, 0) * Y,
			Vector3.new(index == 3 and 0.14 or 0.26, 0.36, 0.36), spec[3], Enum.Material.Fabric, cylinder)
	end
	add(CFrame.new(0, -0.95, 0) * Y, Vector3.new(0.16, 0.38, 0.38), STEEL, METAL, cylinder) -- ponteira
	-- Virola laranja Orion logo abaixo da cabeça.
	add(CFrame.new(0, 1.62, 0) * Y, Vector3.new(0.22, 0.37, 0.37), ORION, SMOOTH, cylinder)
	-- Plaqueta com número de série (osso, com texto em fonte de instrumento).
	add(CFrame.new(0, 1.05, -0.17) * CFrame.Angles(0, 0, math.rad(3)), Vector3.new(0.3, 0.2, 0.04), BONE, SMOOTH, block, 0,
		{ serial = string.format("OR-%02d", tier) })

	-- Cabeça por família. head = centro; headDepth/headWidth = medidas da cabeça.
	local family = info.Family
	local head, headDepth, headWidth, tip, trailA, trailB
	if family == "pickaxe" then
		addStyled(CFrame.new(0, 2.15, 0), Vector3.new(0.55, 0.55, 0.6), main)
		for _, side in ipairs({ -1, 1 }) do
			-- Braço pintado (a tinta acaba antes da ponta) e ponta de metal nu.
			addStyled(CFrame.new(side * 0.78, 2.05, 0) * CFrame.Angles(0, 0, math.rad(side * -18)),
				Vector3.new(1.2, 0.3, 0.4), side < 0 and paint or main)
			addStyled(CFrame.new(side * 1.48, 1.78, 0) * CFrame.Angles(0, 0, math.rad(side * -40)),
				Vector3.new(0.5, 0.22, 0.3), edge)
		end
		-- Lasca: tinta arrancada no braço pintado mostra o metal por baixo.
		add(CFrame.new(-0.62, 2.13, -0.19) * CFrame.Angles(0, 0, math.rad(-12)), Vector3.new(0.22, 0.14, 0.04), BARE, METAL)
		head, headDepth, headWidth = Vector3.new(0, 2.15, 0), 0.6, 1.7
		tip, trailA, trailB = Vector3.new(1.6, 1.7, 0), Vector3.new(-1.5, 1.8, 0), Vector3.new(1.5, 1.8, 0)
	elseif family == "drill" then
		addStyled(CFrame.new(0, 1.9, 0), Vector3.new(0.75, 0.6, 0.75), paint)
		add(CFrame.new(0.2, 2.0, -0.38), Vector3.new(0.2, 0.16, 0.03), BARE, METAL) -- lasca na carcaça
		local radii = { 0.68, 0.54, 0.4, 0.26 }
		for index, radius in ipairs(radii) do
			addStyled(CFrame.new(0, 2.15 + index * 0.38, 0) * CFrame.Angles(0, math.rad(index * 23), 0) * Y,
				Vector3.new(0.4, radius, radius), index % 2 == 0 and edge or main, cylinder)
		end
		addStyled(CFrame.new(0, 3.78, 0), Vector3.new(0.18, 0.18, 0.18), edge, ball)
		head, headDepth, headWidth = Vector3.new(0, 2.7, 0), 0.7, 0.4
		tip, trailA, trailB = Vector3.new(0, 3.85, 0), Vector3.new(0, 2.2, 0), Vector3.new(0, 3.85, 0)
	elseif family == "hammer" then
		addStyled(CFrame.new(0, 2.3, 0), Vector3.new(1.6, 0.85, 0.85), main)
		addStyled(CFrame.new(0.05, 2.3, 0), Vector3.new(0.5, 0.88, 0.88), paint)
		add(CFrame.new(0.22, 2.48, -0.44), Vector3.new(0.14, 0.2, 0.03), BARE, METAL) -- lasca na faixa
		for _, side in ipairs({ -1, 1 }) do
			addStyled(CFrame.new(side * 0.84, 2.3, 0), Vector3.new(0.1, 0.7, 0.7), edge)
		end
		head, headDepth, headWidth = Vector3.new(0, 2.3, 0), 0.85, 0.8
		tip, trailA, trailB = Vector3.new(0.85, 2.3, 0), Vector3.new(-0.8, 2.3, 0), Vector3.new(0.8, 2.3, 0)
	elseif family == "blade" then
		addStyled(CFrame.new(0, 2.15, 0) * CFrame.Angles(0, 0, math.rad(2)), Vector3.new(1.05, 0.2, 0.32), paint)
		addStyled(CFrame.new(0, 3.45, 0), Vector3.new(0.5, 2.4, 0.12), planet and main or edge)
		addStyled(CFrame.new(0, 4.75, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.36, 0.36, 0.12), planet and edge or main)
		-- Lombada pintada (antes um fio de neon).
		add(CFrame.new(-0.2, 3.35, -0.065), Vector3.new(0.08, 2.0, 0.03), paint[1], SMOOTH)
		head, headDepth, headWidth = Vector3.new(0, 3.45, 0), 0.12, 0.25
		tip, trailA, trailB = Vector3.new(0, 4.75, 0), Vector3.new(0, 2.3, 0), Vector3.new(0, 4.7, 0)
	else -- laser / emissor
		addStyled(CFrame.new(0, 2.2, 0), Vector3.new(0.65, 1.2, 0.65), paint)
		add(CFrame.new(-0.18, 2.5, -0.33), Vector3.new(0.18, 0.22, 0.03), BARE, METAL) -- lasca
		addStyled(CFrame.new(0, 3.2, 0) * Y, Vector3.new(1.2, 0.36, 0.36), main, cylinder)
		for _, height in ipairs({ 2.85, 3.15, 3.45 }) do
			-- Aletas de refrigeração de metal (antes anéis de neon).
			addStyled(CFrame.new(0, height, 0) * Y, Vector3.new(0.08, 0.52, 0.52), main, cylinder)
		end
		-- Lente de vidro na cor da ferramenta (sem luz própria).
		add(CFrame.new(0, 3.83, 0) * Y, Vector3.new(0.06, 0.3, 0.3), info.Color:Lerp(WHITE, 0.2), Enum.Material.Glass, cylinder, 0.2)
		head, headDepth, headWidth = Vector3.new(0, 2.2, 0), 0.65, 0.35
		tip, trailA, trailB = Vector3.new(0, 3.85, 0), Vector3.new(0, 2.4, 0), Vector3.new(0, 3.85, 0)
	end

	-- Tema do planeta por cima da família (material, não luz).
	if planet == "Vulkar" then
		-- Placas de lava solidificada cravadas nas faces da cabeça.
		for _, side in ipairs({ -1, 1 }) do
			add(CFrame.new(head + Vector3.new(0, 0, side * (headDepth / 2 + 0.01))) * CFrame.Angles(0, 0, math.rad(side * 14)),
				Vector3.new(math.max(0.35, headWidth * 0.7), 0.16, 0.04), Color3.fromHex("#8A3A14"), Enum.Material.CrackedLava)
		end
		if rank >= 2 then
			add(CFrame.new(head + Vector3.new(headWidth * 0.3, headWidth * 0.15 + 0.3, 0.1)) * CFrame.Angles(0.4, 0.6, 0.2),
				Vector3.new(0.26, 0.2, 0.22), Color3.fromHex("#2A201C"), Enum.Material.Basalt)
		end
	elseif planet == "Cryon" then
		-- Colar de neve abaixo da cabeça e lascas de gelo saindo dela.
		add(CFrame.new(0, 1.92, 0) * Y, Vector3.new(0.14, 0.42, 0.42), Color3.fromHex("#E4ECF0"), Enum.Material.Snow, cylinder)
		local shards = { { 1, 30 }, { -1, -42 }, { 1, 62 } }
		for index = 1, rank do
			local side, angle = shards[index][1], shards[index][2]
			local offset = Vector3.new(side * (headWidth * 0.55 + 0.1), 0.15 + index * 0.09, (index % 2 == 0 and -1 or 1) * 0.12)
			add(CFrame.new(head + offset) * CFrame.Angles(0, math.rad(40), math.rad(-angle)),
				Vector3.new(0.12, 0.3 + 0.07 * index, 0.12), Color3.fromHex("#C4DCE6"), Enum.Material.Ice, nil, 0.15)
		end
	elseif planet == "Nebulon" then
		-- Lascas de cristal crescendo da cabeça, tortas e de tamanhos diferentes.
		local shards = { Vector3.new(0.3, 0.35, 0.2), Vector3.new(-0.32, 0.25, -0.18), Vector3.new(0.05, 0.5, -0.25) }
		for index = 1, rank do
			add(CFrame.new(head + shards[index]) * CFrame.Angles(0.3 * index, 0.7, -0.4 * index),
				Vector3.new(0.14, 0.24 + 0.08 * index, 0.14), Color3.fromHex("#B9A6D6"), Enum.Material.Glass, nil, 0.15)
		end
	end

	-- LEDs de carga na virola: 1 (nível 5+), 2 (10+), 3 (15+). Únicas peças em neon.
	local leds = tier >= 15 and 3 or tier >= 10 and 2 or tier >= 5 and 1 or 0
	for index = 1, leds do
		add(CFrame.new(-0.07 + (index - 1) * 0.07, 1.62, -0.185), Vector3.new(0.05, 0.08, 0.03), LED, Enum.Material.Neon)
	end
	-- Engenharia por nível (sem brilho).
	if tier >= 12 then
		-- Mangueira de força do cabo até a cabeça.
		add(CFrame.new(0.19, 1.25, 0.05) * CFrame.Angles(0, 0, math.rad(-4)) * Y, Vector3.new(0.9, 0.09, 0.09), CHARCOAL,
			Enum.Material.Fabric, cylinder)
	end
	if tier >= 15 then
		-- Célula de energia presa ao cabo, com faixa laranja.
		add(CFrame.new(0, 0.55, 0.2), Vector3.new(0.24, 0.42, 0.14), Color3.fromHex("#3A3F44"), METAL)
		add(CFrame.new(0, 0.66, 0.275), Vector3.new(0.25, 0.06, 0.02), ORION, SMOOTH)
	end
	if tier >= 8 then
		-- Mãos-francesas: chapas de reforço entre cabo e cabeça.
		for _, side in ipairs({ -1, 1 }) do
			add(CFrame.new(side * 0.17, 1.82, 0) * CFrame.Angles(0, 0, math.rad(side * -8)), Vector3.new(0.04, 0.42, 0.22), STEEL, METAL)
		end
	end
	if tier >= 3 then
		-- Rebites na virola/cabeça (mais nas melhores).
		local rivets = { Vector3.new(0.19, 1.55, 0), Vector3.new(-0.19, 1.55, 0), Vector3.new(0, 1.55, 0.19) }
		for index = 1, tier >= 10 and 3 or 2 do
			add(CFrame.new(rivets[index]), Vector3.new(0.07, 0.07, 0.07), STEEL, METAL, ball)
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
		if index == 1 then
			handle = part
			handle:SetAttribute("Local", spec.cframe)
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
		if spec.serial and not low then
			-- Número de série pintado na plaqueta (tinta sobre osso).
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 250
			gui.LightInfluence = 1
			gui.MaxDistance = 30
			gui.Parent = part
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = SERIAL_FONT
			label.TextScaled = true
			label.TextColor3 = INK
			label.Text = spec.serial
			label.Parent = gui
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

	-- Sem luz nem partículas paradas na ferramenta: o único brilho são os LEDs.
	-- Rastro do golpe (a partir do 5º nível): poeira cor de osso, discreta, ligado
	-- só durante o balanço.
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
		trail.Lifetime = 0.12
		trail.LightEmission = 0
		trail.Color = ColorSequence.new(BONE, DUST)
		trail.Transparency = NumberSequence.new(0.6, 1)
		trail.Enabled = false
		trail.Parent = handle
	end
	model.PrimaryPart = handle
	model.Parent = folder
	rigs[player] = { model = model, weld = weld, base = gripOffset, trail = trail }

	if celebrate and not low then
		-- Equipou: poucas faíscas de metal (laranja/osso), uma vez.
		local burst = emitter(handle, ColorSequence.new(ORION, BONE), {
			Rate = 0, LightEmission = 0.3, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(4, 8),
			Size = NumberSequence.new(0.2, 0),
		})
		burst:Emit(12)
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

-- Gráficos reduzidos liga/desliga número de série e faíscas: redesenha todas.
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for player in pairs(rigs) do
		if player.Parent then attach(player, false) end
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
