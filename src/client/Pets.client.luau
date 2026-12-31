-- Companheiros visuais dos pets equipados — de todos os jogadores.
-- Cada cliente desenha os pets de cada jogador a partir do atributo
-- EquippedPets (publicado pelo servidor). O bônus é aplicado só no servidor.
-- Só apresentação: nenhuma peça colide, recebe toque ou intercepta cliques.
-- Os modelos ficam em PetModels; aqui, posição, passinhos, piscada e etiqueta.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetFusion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetFusion"))
local PetModels = require(script.Parent:WaitForChild("PetModels"))
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local folder = Instance.new("Folder")
folder.Name = "GalaxyPets"
folder.Parent = workspace

local INK = Color3.fromHex("#1A1C1E")
local Block, Cylinder = Enum.PartType.Block, Enum.PartType.Cylinder
local Smooth = Enum.Material.SmoothPlastic

-- Cores da etiqueta de raridade no nome (paleta Orion, legíveis sobre o mundo).
local RARITY_TONE = {
	Comum = "#A39E92", Incomum = "#8CC46A", Raro = "#5FB3BA", ["Épico"] = "#B48ACF", ["Lendário"] = "#E8B42C",
	Secreto = "#FF7EB6",
}

local function resolveFont(name, fallback)
	local ok, font = pcall(function() return Enum.Font[name] end)
	return ok and font or fallback
end
local TAG_FONT = resolveFont("Oswald", Enum.Font.GothamBold)
local TAG_SMALL = resolveFont("RobotoMono", Enum.Font.Code)

local function findPet(id)
	for _, pet in ipairs(Config.Pets) do
		if pet.Id == id then return pet end
	end
	return nil
end

local function lowGraphics()
	return playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- ---------- Montagem ----------

-- Caixa vertical das peças (para assentar no chão, sombra e etiqueta).
local function measure(model)
	local bottom, top, width = math.huge, -math.huge, 0
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "Faisca" then
			local cf, size = part.CFrame, part.Size
			local half = (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y
				+ math.abs(cf.LookVector.Y) * size.Z) / 2
			bottom = math.min(bottom, cf.Position.Y - half)
			top = math.max(top, cf.Position.Y + half)
			width = math.max(width, math.abs(cf.Position.X) + size.X / 2)
		end
	end
	return bottom, top, width * 2
end

-- Sombra no chão e etiqueta com o nome.
local function decorate(model, root, pet, level, owner, tagHeight, width)
	local shadow = Instance.new("Part")
	shadow.Name = "Sombra"
	shadow.Shape = Cylinder
	local diameter = math.clamp(width * 0.85, 1.4, 2.6)
	shadow.Size = Vector3.new(0.05, diameter, diameter)
	shadow.Color = Color3.new(0, 0, 0)
	shadow.Material = Smooth
	shadow.Transparency = 0.6
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = model
	local tag = Instance.new("BillboardGui")
	tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 40)
	tag.StudsOffset = Vector3.new(0, tagHeight, 0)
	tag.MaxDistance = 22 -- o nome é para quem chega perto, não para a praça inteira
	tag.LightInfluence = 0
	tag.Parent = root
	local color = Color3.fromHex(pet.Color)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 22)
	label.BackgroundTransparency = 1
	label.Font = TAG_FONT
	label.TextSize = 19
	local step = PetFusion.step(Config, level)
	label.Text = PetFusion.title(Config, pet, level)
	label.TextColor3 = Color3.fromHex(step and step.Color or "#F2EDE3")
	label.TextStrokeColor3 = INK
	label.TextStrokeTransparency = 0
	label.Parent = tag
	local bonus = Instance.new("TextLabel")
	bonus.Position = UDim2.fromOffset(0, 21)
	bonus.Size = UDim2.new(1, 0, 0, 16)
	bonus.BackgroundTransparency = 1
	bonus.Font = TAG_SMALL
	bonus.TextSize = 12
	bonus.RichText = true
	bonus.Text = (owner == localPlayer and "" or owner.DisplayName .. " | ")
		.. string.format('<font color="%s">%s</font> +%d%%', RARITY_TONE[pet.Rarity] or "#A39E92", pet.Rarity,
			math.round(PetFusion.bonus(Config, pet, level) * 100))
	bonus.TextColor3 = Color3.fromHex("#8CC46A")
	bonus.TextStrokeColor3 = INK
	bonus.TextStrokeTransparency = 0
	bonus.Parent = tag
	-- Os seus: apresenta e sai da frente. O nome fica na Mochila, aba Pets.
	if owner == localPlayer then
		task.delay(6, function() tag.Enabled = false end)
	end
	return shadow
end

-- ---------- Companheiros: um por espaço equipado ----------
local companions = {} -- [player] = lista de entradas (uma por pet equipado)
-- Posição de cada espaço em relação ao dono (direita, esquerda, atrás, laterais).
local SLOT_OFFSETS = {
	Vector3.new(2.8, 0, 2), Vector3.new(-2.8, 0, 2), Vector3.new(0, 0, 3.8),
	Vector3.new(4.6, 0, 0.6), Vector3.new(-4.6, 0, 0.6),
}

local function applyQuality(entry)
	local enabled = not lowGraphics()
	for _, effect in ipairs(entry.effects) do
		effect.Enabled = enabled
	end
end

local function buildOne(player, pet, slot, level)
	local model, k, root = PetModels.build(pet, level)
	model.Name = player.Name .. "_" .. pet.Name
	local rootOffset = root.CFrame
	local bottom, top, width = measure(model)
	local shadow = decorate(model, root, pet, level, player, top - rootOffset.Position.Y + 0.9, width)
	-- Guarda o desenho original de cada peça (relativo ao centro) para animar.
	local layout, parts = {}, {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= shadow then
			layout[part] = part.CFrame
			table.insert(parts, part)
		end
	end
	table.insert(parts, shadow)
	-- Contorno tinta fino, como nos ícones (ligado só nos pets mais próximos).
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = INK
	outline.OutlineTransparency = 0.35
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = model
	-- Pés: passada alternada (quatro patas: diagonais juntas).
	local feet = {}
	for part, offset in pairs(layout) do
		if part.Name == "Foot" then
			local side = offset.Position.X >= 0 and 1 or -1
			feet[part] = offset.Position.Z > 0.2 and -side or side
		end
	end
	local entry = {
		slot = SLOT_OFFSETS[slot] or SLOT_OFFSETS[1],
		outline = outline, feet = feet, floating = PetModels.Floaters[pet.Look] == true, motion = k.motion,
		rest = -bottom, pitch = PetModels.Floaters[pet.Look] and 0.06 or 0, effects = k.effects,
		model = model, layout = layout, parts = parts, cframes = table.create(#parts), shadow = shadow,
		eyes = k.eyes, root = root, phase = math.random() * 6.28, current = nil,
		nextBlink = os.clock() + math.random(2, 5),
	}
	applyQuality(entry)
	-- Pequeno "pulo" de chegada.
	entry.arrival = os.clock()
	return entry
end

local function clearPlayer(player)
	for _, entry in ipairs(companions[player] or {}) do entry.model:Destroy() end
	companions[player] = nil
end

-- Atributos EquippedPets = "Id1,Id2,…" e PetLevels = "0,2,…" (nível de fusão, na mesma ordem),
-- publicados pelo servidor; EquippedPet é o formato antigo.
local function build(player)
	clearPlayer(player)
	local text = player:GetAttribute("EquippedPets")
	if type(text) ~= "string" then text = player:GetAttribute("EquippedPet") or "" end
	local levels = string.split(player:GetAttribute("PetLevels") or "", ",")
	local list = {}
	for id in string.gmatch(text, "[^,]+") do
		local pet = findPet(id)
		if pet and #list < #SLOT_OFFSETS then
			local entry = buildOne(player, pet, #list + 1, tonumber(levels[#list + 1]) or 0)
			if entry then table.insert(list, entry) end
		end
	end
	if #list > 0 then companions[player] = list end
end

local function track(player)
	-- Os dois atributos costumam mudar juntos: monta uma vez só, no fim do quadro.
	local pending = false
	local function changed()
		if pending then return end
		pending = true
		task.delay(player == localPlayer and 0.1 or 0, function()
			-- O seu pet novo só aparece ao lado depois de sair do ovo ou da câmara de fusão.
			while player == localPlayer and playerGui:GetAttribute("GalaxyHatching") do task.wait(0.1) end
			pending = false
			if player.Parent then build(player) end
		end)
	end
	player:GetAttributeChangedSignal("EquippedPets"):Connect(changed)
	player:GetAttributeChangedSignal("PetLevels"):Connect(changed)
	build(player)
end
for _, player in ipairs(Players:GetPlayers()) do track(player) end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(clearPlayer)

playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(function()
	for _, list in pairs(companions) do
		for _, entry in ipairs(list) do applyQuality(entry) end
	end
end)

local function blink(entry)
	for _, part in ipairs(entry.eyes) do
		local size = part.Size
		part.Size = Vector3.new(size.X, size.Y * 0.15, size.Z)
		TweenService:Create(part, TweenInfo.new(0.12), { Size = size }):Play()
	end
end

-- Deslocamento animado de uma peça (balanço em torno de uma dobradiça).
local function motionFrame(motion, t, phase, moving)
	if motion.walk and not moving then return nil end
	local angle = motion.spin and t * motion.speed + motion.phase or math.sin(t * motion.speed + motion.phase + phase) * motion.amp
	return CFrame.new(motion.center) * CFrame.fromAxisAngle(motion.axis, angle) * CFrame.new(-motion.center)
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.RespectCanCollide = true -- ignora etiquetas invisíveis e peças sem colisão

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local reduced = playerGui:GetAttribute("GalaxyReduceMotion") == true
	local exclude = { folder }
	for player in pairs(companions) do
		if player.Character then table.insert(exclude, player.Character) end
	end
	ground.FilterDescendantsInstances = exclude
	for player, list in pairs(companions) do
		for _, entry in ipairs(list) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				entry.model.Parent = nil
				entry.current = nil
				continue
			end
			local planar = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			local moving = planar.Magnitude > 1
			local bounce
			if entry.floating then
				-- Flutuantes pairam acima do chão, num vaivém lento.
				bounce = reduced and 0 or math.sin(t * 1.6 + entry.phase) * 0.35
			else
				bounce = (reduced or not moving) and 0 or math.abs(math.sin(t * 8 + entry.phase)) * 0.35
			end
			local hop = 0
			if entry.arrival and not reduced then
				local age = t - entry.arrival
				if age < 0.6 then hop = math.sin(age / 0.6 * math.pi) * 1.4 else entry.arrival = nil end
			end
			-- Pulinho de comemoração a cada golpe do dono (só o pet do jogador local).
			if entry.cheer and not reduced then
				local age = t - entry.cheer
				if age < 0.3 then hop += math.sin(age / 0.3 * math.pi) * 0.6 else entry.cheer = nil end
			end
			-- Assenta no chão sob o espaço do pet (andantes pisam; flutuantes pairam).
			local slotFrame = root.CFrame * CFrame.new(entry.slot.X, 0, entry.slot.Z)
			local hit = workspace:Raycast(Vector3.new(slotFrame.X, root.Position.Y + 1, slotFrame.Z), Vector3.new(0, -14, 0), ground)
			local height
			if hit then
				height = hit.Position.Y + entry.rest + (entry.floating and 1.4 or 0) + bounce + hop
			else
				height = root.Position.Y + 0.6 + (entry.floating and 1 or 0) + bounce + hop
			end
			local goal = slotFrame.Rotation + Vector3.new(slotFrame.X, height, slotFrame.Z)
			-- Parado, o pet olha para a câmera (seu pet) ou para o dono (pets dos outros).
			if not moving then
				local camera = workspace.CurrentCamera
				local focus = (player == localPlayer and camera) and camera.CFrame.Position or root.Position
				local flatFocus = Vector3.new(focus.X, goal.Position.Y, focus.Z)
				if (flatFocus - goal.Position).Magnitude > 0.5 then
					goal = CFrame.lookAt(goal.Position, flatFocus)
				end
			end
			if not entry.current or (entry.current.Position - goal.Position).Magnitude > 24 then
				entry.current = goal
			else
				entry.current = entry.current:Lerp(goal, 1 - math.exp(-8 * dt))
			end
			-- Inclinação suave para os lados (e arfagem da baleia ao "nadar").
			local tilt = CFrame.new()
			if not reduced then
				tilt = CFrame.Angles(math.sin(t * 1.6 + entry.phase) * entry.pitch, 0, math.sin(t * 2 + entry.phase) * 0.08)
			end
			local pivot = entry.current * tilt
			local cframes = entry.cframes
			for index, part in ipairs(entry.parts) do
				local offset = entry.layout[part]
				if not offset then
					-- Sombra presa ao chão logo abaixo do pet.
					if hit then
						entry.shadow.Transparency = 0.55
							+ math.clamp((pivot.Position.Y - entry.rest - hit.Position.Y) / 8, 0, 0.4)
						cframes[index] = CFrame.new(pivot.X, hit.Position.Y + 0.05, pivot.Z) * CFrame.Angles(0, 0, math.rad(90))
					else
						entry.shadow.Transparency = 1
						cframes[index] = part.CFrame
					end
					continue
				end
				local motion = not reduced and entry.motion[part]
				local animated = motion and motionFrame(motion, t, entry.phase, moving)
				if animated then
					cframes[index] = pivot * animated * offset
				elseif entry.feet[part] and moving and not reduced then
					-- Passinhos: pés sobem e descem alternados.
					local step = math.max(0, math.sin(t * 12 + entry.feet[part] * math.pi / 2)) * 0.18
					cframes[index] = pivot * CFrame.new(0, step, 0) * offset
				else
					cframes[index] = pivot * offset
				end
			end
			workspace:BulkMoveTo(entry.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
			if not reduced and t > entry.nextBlink then
				entry.nextBlink = t + math.random(25, 55) / 10
				blink(entry)
			end
			if not entry.model.Parent then entry.model.Parent = folder end
		end
	end
end)

playerGui:GetAttributeChangedSignal("GalaxySwing"):Connect(function()
	for _, entry in ipairs(companions[localPlayer] or {}) do entry.cheer = os.clock() end
end)

-- Orçamento de contornos: só os pets mais próximos da câmera (limite de Highlights).
task.spawn(function()
	while true do
		task.wait(0.5)
		local camera = workspace.CurrentCamera
		if camera then
			local budget = lowGraphics() and 4 or 12
			local list = {}
			for _, entries in pairs(companions) do
				for _, entry in ipairs(entries) do
					if entry.model.Parent and entry.current then
						table.insert(list, { entry = entry, distance = (entry.current.Position - camera.CFrame.Position).Magnitude })
					else
						entry.outline.Enabled = false
					end
				end
			end
			table.sort(list, function(a, b) return a.distance < b.distance end)
			for index, item in ipairs(list) do
				item.entry.outline.Enabled = index <= budget and item.distance < 80
			end
		end
	end
end)
