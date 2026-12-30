-- Brinquedos de Pixelônia, Pijâmia e Festolândia (só apresentação, neste cliente;
-- nada aqui dá Créditos, XP ou qualquer vantagem):
--  * Pixelônia: a tela do fliperama gigante roda um joguinho ("Pula, Miaupixel!") —
--    chegue perto e pule, ou toque na tela; e a pista de dança acende sob os pés;
--  * Pijâmia: gravidade pela metade enquanto o jogador está lá;
--  * Festolândia: bexigas estouram com um encostão ou um toque, e as velas do bolo
--    podem ser assopradas (com fogos).
-- Tudo é desfeito ao sair do planeta. "Reduzir movimento" e "Gráficos leves"
-- cortam confete, fogos e fumaça; os brinquedos continuam funcionando.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Sound = require(script.Parent:WaitForChild("Sound"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local v = Vector3.new
local INK, WHITE = Color3.fromHex("#1B1A20"), Color3.fromHex("#FFFDF8")
local PARTY = {}
for index, tone in ipairs({ "#F0443E", "#FFC93C", "#35C2B0", "#FF7BB8", "#4F86F0", "#9ADB4A" }) do PARTY[index] = Color3.fromHex(tone) end

local function calm()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true or playerGui:GetAttribute("GalaxyLowGraphics") == true
end

local folder = Instance.new("Folder")
folder.Name = "GalaxyToys"
folder.Parent = workspace

-- ---------- Confete, fumaça e foguetes: poucas peças ancoradas, animadas aqui ----------
local MAX_BITS = 90
local bits = {}
local function bit(position, size, color, velocity, life, options)
	if #bits >= MAX_BITS then return end
	options = options or {}
	local part = Instance.new("Part")
	part.Name = "Bit"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Shape = options.ball and Enum.PartType.Ball or Enum.PartType.Block
	part.Material = options.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	part.Size, part.Color, part.CFrame = size, color, CFrame.new(position)
	part.Parent = folder
	table.insert(bits, { part = part, position = position, velocity = velocity, born = os.clock(), life = life, size = size,
		gravity = options.gravity or -34, grow = options.grow, spin = options.ball and 0 or 5 + math.random() * 7, done = options.done })
end
local function burst(position, count, speed, neon)
	if calm() then return end
	for index = 1, count do
		local turn, up = index * 2.4, math.random() * 1.5 - 0.35
		local direction = v(math.cos(turn), up, math.sin(turn)).Unit
		local size = neon and v(0.7, 0.7, 0.7) or v(0.62, 0.1, 0.34)
		bit(position, size * (0.8 + math.random() * 0.6), PARTY[index % #PARTY + 1], direction * speed * (0.6 + math.random() * 0.5), 1.1 + math.random() * 0.6,
			{ neon = neon, gravity = neon and -16 or -34 })
	end
end
local function moveBits(now, dt)
	for index = #bits, 1, -1 do
		local item = bits[index]
		local age = (now - item.born) / item.life
		if age >= 1 then
			item.part:Destroy()
			table.remove(bits, index)
			if item.done then item.done(item.position) end
		else
			item.velocity += v(0, item.gravity * dt, 0)
			item.position += item.velocity * dt
			local scale = item.grow and 1 + age * item.grow or age > 0.7 and (1 - age) / 0.3 or 1
			item.part.Size = item.size * math.max(scale, 0.05)
			item.part.CFrame = CFrame.new(item.position) * CFrame.Angles(age * item.spin, age * item.spin * 1.3, 0)
			if item.grow then item.part.Transparency = 0.2 + age * 0.8 end
		end
	end
end

-- ---------- Aviso em quadrinho (um por vez) ----------
local anchor = Instance.new("Part")
anchor.Name = "NoteAnchor"
anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.Transparency = true, false, false, false, 1
anchor.Size = v(0.2, 0.2, 0.2)
anchor.Parent = folder
local note = Instance.new("BillboardGui")
note.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
note.Name = "GalaxyToyNote"
note.Size = UDim2.fromOffset(300, 54)
note.LightInfluence = 0
note.MaxDistance = 140
note.AlwaysOnTop = true
note.ResetOnSpawn = false
note.Enabled = false
note.Adornee = anchor
note.Parent = playerGui
local noteText = Instance.new("TextLabel")
noteText.Name = "Text"
noteText.BackgroundTransparency = 1
noteText.Size = UDim2.fromScale(1, 1)
noteText.Font = Theme.Font.Display
noteText.TextSize = 27
noteText.TextColor3 = WHITE
noteText.TextWrapped = true
noteText.Parent = note
local noteEdge = Instance.new("UIStroke")
noteEdge.Color = INK
noteEdge.Thickness = 3
noteEdge.Parent = noteText
local noteUntil = 0
local function say(position, text, color, seconds)
	anchor.CFrame = CFrame.new(position)
	noteText.Text = text
	noteText.TextColor3 = color or WHITE
	note.Enabled = true
	noteUntil = os.clock() + (seconds or 1.6)
end

-- ---------- Pixelônia: fliperama jogável ----------
local W, H, GROUND = 660, 500, 408 -- tela em pixels
local CELL = 7
local CAT = { ".O...O.....", ".OO.OO...o.", ".OOOOO...oo", ".OKOKO....o", ".OWPWO....O", ".OOOOOOOOOO", "..OoOoOoOO.", "..OOOOOOOO.", "..W.W..W.W." }
local FOE = { "W.......W", "WF.F.F.FW", ".PPPPPPP.", ".PKKKKKP.", ".PRKKKRP.", ".PKWKWKP.", ".PPPPPPP.", ".P.....P." }
local TINT = {
	O = Color3.fromHex("#F2A03C"), o = Color3.fromHex("#C46E1E"), K = INK, W = WHITE, P = Color3.fromHex("#F47C8E"), F = Color3.fromHex("#FF8A2B"), R = Color3.fromHex("#E23B3B"),
}
local OVER = { "O Chefinho agradece.", "Foi lag. Com certeza.", "Quase! (não foi quase)", "A ficha era de graça mesmo.", "Miaupixel tem mais 6 vidas." }

local function box(parent, x, y, w, h, color, z)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position, frame.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.ZIndex = z or 1
	frame.Parent = parent
	return frame
end
local function sprite(parent, name, rows, tint, z)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(#rows[1] * CELL, #rows * CELL)
	holder.ZIndex = z
	for line, text in ipairs(rows) do
		local start = 1
		for index = 2, #text + 1 do -- letras iguais seguidas viram um retângulo só
			if text:sub(index, index) ~= text:sub(start, start) then
				local color = tint[text:sub(start, start)]
				if color then box(holder, (start - 1) * CELL, (line - 1) * CELL, (index - start) * CELL, CELL, color, z) end
				start = index
			end
		end
	end
	holder.Parent = parent
	return holder
end

local best = 0 -- recorde desta sessão
local function arcade(screen, marquee)
	if marquee then
		local sign = Instance.new("SurfaceGui")
		sign.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		sign.Name = "GalaxyArcadeSign"
		sign.Face = Enum.NormalId.Front
		sign.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sign.CanvasSize = Vector2.new(660, 200)
		sign.LightInfluence = 0
		sign.MaxDistance = 220
		sign.ResetOnSpawn = false
		sign.Adornee = marquee
		local name = Instance.new("TextLabel")
		name.Name = "Title"
		name.BackgroundTransparency = 1
		name.Size = UDim2.fromScale(1, 1)
		name.Font = Enum.Font.Arcade
		name.TextSize = 62
		name.TextColor3 = INK
		name.Text = "MIAUPIXEL 67"
		name.Parent = sign
		sign.Parent = playerGui
		marquee = sign
	end
	local gui = Instance.new("SurfaceGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "GalaxyArcade"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(W, H)
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.MaxDistance = 160
	gui.ResetOnSpawn = false
	gui.Adornee = screen
	local sky = box(gui, 0, 0, W, H, Color3.fromHex("#1C1B3A"))
	sky.Name = "Game"
	sky.ClipsDescendants = true
	for index = 0, 13 do box(sky, index * 137 % W, 40 + index * 71 % 190, 6, 6, index % 3 == 0 and PARTY[2] or WHITE) end
	local hills = {}
	for index = 0, 5 do
		local tall = 60 + index * 53 % 80
		hills[index + 1] = box(sky, index * 140, GROUND - tall, 100, tall, Color3.fromHex("#3A2F6E"))
		box(hills[index + 1], 25, -28, 50, 28, Color3.fromHex("#3A2F6E"))
	end
	box(sky, 0, GROUND, W, H - GROUND, Color3.fromHex("#6BC24A"), 2)
	box(sky, 0, GROUND + 22, W, H - GROUND - 22, Color3.fromHex("#8A5A3A"), 2)
	local bricks = {}
	for index = 0, 7 do bricks[index + 1] = box(sky, index * 95, GROUND + 38, 44, 14, Color3.fromHex("#6B4128"), 3) end
	local cat = sprite(sky, "Cat", CAT, TINT, 5)
	local purple = table.clone(TINT)
	purple.P = Color3.fromHex("#7A4FE0")
	local foes = {}
	for index = 1, 3 do foes[index] = { frame = sprite(sky, "Foe" .. index, FOE, purple, 4), x = -200 } end
	local coin = box(sky, -60, 0, 28, 28, PARTY[2], 4)
	box(coin, 10, 6, 8, 16, Color3.fromHex("#E79A1C"), 5)
	local function text(name, position, size, height, align, color)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position, label.Size = position, size
		label.Font = Enum.Font.Arcade
		label.TextSize = height
		label.TextColor3 = color
		label.TextXAlignment = align
		label.TextWrapped = true
		label.ZIndex = 8
		label.Text = ""
		label.Parent = sky
		return label
	end
	local scoreText = text("Score", UDim2.fromOffset(20, 14), UDim2.fromOffset(300, 30), 28, Enum.TextXAlignment.Left, WHITE)
	local bestText = text("Best", UDim2.fromOffset(W - 340, 14), UDim2.fromOffset(320, 30), 28, Enum.TextXAlignment.Right, PARTY[2])
	local title = text("Title", UDim2.fromOffset(20, 104), UDim2.fromOffset(W - 40, 90), 44, Enum.TextXAlignment.Center, PARTY[4])
	local hint = text("Hint", UDim2.fromOffset(20, 200), UDim2.fromOffset(W - 40, 70), 26, Enum.TextXAlignment.Center, WHITE)
	local touch = Instance.new("TextButton")
	touch.Name = "Touch"
	touch.BackgroundTransparency = 1
	touch.Text = ""
	touch.Size = UDim2.fromScale(1, 1)
	touch.ZIndex = 10
	touch.Parent = sky

	local game_ = { mode = "wait", score = 0, height = 0, speed = 0, rest = 0, travel = 0 }
	local function show()
		scoreText.Text = string.format("%05d", game_.score)
		bestText.Text = string.format("RECORDE %05d", best)
	end
	local function start()
		game_.mode, game_.score, game_.height, game_.speed, game_.travel, game_.zeroed = "run", 0, 0, 0, 0, false
		for index, foe in ipairs(foes) do foe.x = W + 240 + (index - 1) * 420 end
		game_.coinX, game_.coinY = W + 520, GROUND - 170
		title.Text, hint.Text = "", ""
		Sound.play("reward", 1.4)
	end
	local function jump()
		local now = os.clock()
		if game_.mode ~= "run" then
			if now >= game_.rest then start() end
		elseif game_.height <= 0 then
			game_.speed = 900
			Sound.play("open", 2.4)
		end
	end
	touch.Activated:Connect(jump)
	title.Text, hint.Text = "PULA, MIAUPIXEL!", "CHEGUE PERTO E PULE\n(OU TOQUE NA TELA)"

	local function draw()
		cat.Position = UDim2.fromOffset(96, GROUND - #CAT * CELL - math.floor(game_.height / CELL) * CELL)
		for _, foe in ipairs(foes) do foe.frame.Position = UDim2.fromOffset(math.floor(foe.x / CELL) * CELL, GROUND - #FOE * CELL) end
		coin.Position = UDim2.fromOffset(math.floor((game_.coinX or -60) / CELL) * CELL, game_.coinY or 0)
		for index, hill in ipairs(hills) do hill.Position = UDim2.fromOffset(((index - 1) * 140 - game_.travel * 0.25 + 100) % 840 - 100, hill.Position.Y.Offset) end
		for index, brick in ipairs(bricks) do brick.Position = UDim2.fromOffset(((index - 1) * 95 - game_.travel + 50) % 760 - 50, GROUND + 38) end
	end
	show()
	draw()
	gui.Parent = playerGui

	local function update(dt)
		if game_.mode ~= "run" then return end
		local pace = math.min(290 + game_.travel * 0.012, 620)
		game_.travel += pace * dt
		game_.speed -= 2500 * dt
		game_.height = math.max(0, game_.height + game_.speed * dt)
		if game_.height == 0 then game_.speed = 0 end
		game_.score = math.floor(game_.travel / 40) + (game_.bonus or 0)
		local far = 0
		for _, foe in ipairs(foes) do foe.x -= pace * dt far = math.max(far, foe.x) end
		for _, foe in ipairs(foes) do
			-- O próximo vem longe o bastante para dar tempo de cair e pular de novo.
			if foe.x < -80 then foe.x = math.max(far, W) + pace * (0.95 + math.random() * 0.8) far = foe.x end
			if foe.x < 96 + 58 and foe.x + 50 > 96 + 16 and game_.height < 42 then
				game_.mode, game_.rest, game_.bonus = "over", os.clock() + 0.7, 0
				local record = game_.score > best
				best = math.max(best, game_.score)
				title.Text = record and "NOVO RECORDE!" or "FIM DE JOGO"
				hint.Text = OVER[math.random(#OVER)] .. "\nPULE PARA JOGAR DE NOVO"
				Sound.play("open", 0.6)
			end
		end
		game_.coinX -= pace * dt
		if game_.coinX < -60 then game_.coinX, game_.coinY = W + math.random(100, 700), GROUND - math.random(110, 190) end
		local catTop = GROUND - game_.height - 63
		if game_.coinX < 170 and game_.coinX > 70 and game_.coinY + 28 > catTop and game_.coinY < catTop + 63 then
			game_.coinX, game_.bonus = -100, (game_.bonus or 0) + 25
			Sound.play("reward", 1.8)
		end
		if game_.score >= 1000 and not game_.zeroed then
			game_.zeroed = true
			title.Text, hint.Text = "VOCÊ ZEROU!", "AGORA SÓ FALTA O CHEFÃO FINAL."
			burst(screen.Position - screen.CFrame.LookVector * -4, 24, 26)
			task.delay(3, function() if game_.mode == "run" then title.Text, hint.Text = "", "" end end)
		end
		show()
		draw()
	end
	return { gui = gui, sign = marquee, update = update, jump = jump, state = game_ }
end

-- ---------- Pixelônia: pista de dança ----------
local TILE_ON = 9 -- segundos que um azulejo fica aceso
local function dance(floorArt)
	local tiles = {}
	-- Aceso = a mesma cor no brilho máximo (o canal mais forte vai a 1).
	local function bright(color)
		local top = math.max(color.R, color.G, color.B)
		return Color3.new(color.R / top * 0.9, color.G / top * 0.9, color.B / top * 0.9)
	end
	for row = 0, 4 do
		for column = 0, 4 do
			local part = floorArt:WaitForChild("Tile" .. row .. column, 5)
			if part then table.insert(tiles, { part = part, color = part.Color, material = part.Material, pitch = 1 + (row * 2 + column * 3) % 8 * 0.125, off = 0 }) end
		end
	end
	local floorPart = floorArt:FindFirstChild("Frame")
	local under, party, told = nil, 0, -100
	local toy = {}
	local function dim(tile)
		tile.off, tile.lit = 0, false
		tile.part.Color, tile.part.Material = tile.color, tile.material
	end
	function toy.update(_, now, root)
		if now < party then -- todos acesos: onda de cores
			for index, tile in ipairs(tiles) do tile.part.Color = PARTY[(index + (calm() and 0 or math.floor(now * 6))) % #PARTY + 1] end
			return
		elseif party > 0 then
			party = 0
			for _, tile in ipairs(tiles) do dim(tile) end
		end
		local lit, standing = 0, nil
		for _, tile in ipairs(tiles) do
			local at = tile.part.CFrame:PointToObjectSpace(root.Position)
			-- A peça pode estar girada: usa os dois eixos maiores como chão.
			if math.abs(at.X) < tile.part.Size.X / 2 and math.abs(at.Z) < tile.part.Size.Z / 2 and at.Y > 0 and at.Y < 7 then standing = tile end
			if tile.lit and now > tile.off and standing ~= tile then dim(tile) end
			if tile.lit then lit += 1 end
		end
		if standing and standing ~= under then
			if not standing.lit then lit += 1 end
			standing.lit, standing.off = true, now + TILE_ON
			standing.part.Color, standing.part.Material = bright(standing.color), Enum.Material.Neon
			Sound.play("reward", standing.pitch)
			if lit >= #tiles then
				party = now + 5
				say(floorPart.Position + v(0, 9, 0), "PISTA PERFEITA!", PARTY[2], 4)
				for index = 0, 3 do burst(floorPart.Position + v(index % 2 * 14 - 7, 4, math.floor(index / 2) * 14 - 7), 14, 24) end
				Sound.play("open", 2)
			elseif lit >= 3 then
				say(floorPart.Position + v(0, 9, 0), string.format("%d de %d", lit, #tiles), WHITE, 1.4)
			elseif now - told > 60 then
				told = now
				say(floorPart.Position + v(0, 9, 0), "Acenda a pista inteira!", PARTY[4], 2.6)
			end
		end
		under = standing
	end
	function toy.stop() for _, tile in ipairs(tiles) do dim(tile) end end
	return toy
end

-- ---------- Festolândia: bexigas ----------
local POP_LINES = { "POC!", "PÁ!", "POW!", "PLOFT!", "BUM!" }
local function balloons(art)
	local list, popped = {}, 0
	for index = 0, 13 do
		local ball = art:WaitForChild("Balloon" .. index, 5)
		if ball then table.insert(list, { ball = ball, string = art:FindFirstChild("String" .. index), size = ball.Size, back = 0 }) end
	end
	local function pop(item, now)
		if item.gone then return end
		item.gone, item.back = true, now + 45
		popped += 1
		item.ball.LocalTransparencyModifier = 1
		if item.string then item.string.LocalTransparencyModifier = 1 end
		Sound.play("hit", 0.55 + math.random() * 0.25)
		burst(item.ball.Position, 12, 17)
		if popped >= #list then
			say(item.ball.Position + v(0, 3, 0), "Todas! O Bexigau está em choque.", PARTY[4], 4)
			for _, other in ipairs(list) do other.back = math.min(other.back, now + 8) end
		else
			say(item.ball.Position, POP_LINES[math.random(#POP_LINES)] .. "  " .. popped .. " de " .. #list, WHITE, 1.2)
		end
	end
	local toy = { list = list }
	function toy.update(_, now, root)
		for _, item in ipairs(list) do
			if item.gone then
				if now >= item.back then
					item.gone, item.grown = false, now
					popped -= 1
					item.ball.LocalTransparencyModifier = 0
					if item.string then item.string.LocalTransparencyModifier = 0 end
				end
			else
				if item.grown then -- enche de novo
					local fill = calm() and 1 or math.min((now - item.grown) / 0.5, 1)
					item.ball.Size = item.size * (0.2 + 0.8 * fill)
					if fill >= 1 then item.grown = nil end
				end
				if (item.ball.Position - root.Position).Magnitude < item.size.X / 2 + 2.4 then pop(item, now) end
			end
		end
	end
	-- Toque/clique: a bexiga mais próxima cortada pela linha do dedo, até 90 studs.
	function toy.tap(ray, root)
		local direction, chosen, nearest = ray.Direction.Unit, nil, math.huge
		for _, item in ipairs(list) do
			local along = (item.ball.Position - ray.Origin):Dot(direction)
			if not item.gone and along > 0 and along < nearest and (item.ball.Position - root.Position).Magnitude < 90
				and (ray.Origin + direction * along - item.ball.Position).Magnitude < item.size.X * 0.55 then
				chosen, nearest = item, along
			end
		end
		if chosen then pop(chosen, os.clock()) end
	end
	function toy.stop()
		for _, item in ipairs(list) do
			item.ball.Size = item.size
			item.ball.LocalTransparencyModifier = 0
			if item.string then item.string.LocalTransparencyModifier = 0 end
		end
	end
	return toy
end

-- ---------- Festolândia: velas do bolo ----------
local function candles(cake)
	local flames = {}
	for index = 0, 4 do
		local flame = cake:WaitForChild("Flame" .. index, 5)
		if flame then table.insert(flames, { part = flame, size = flame.Size, frame = flame.CFrame, light = flame:FindFirstChildOfClass("PointLight") }) end
	end
	local plaque = cake:WaitForChild("Plaque", 5)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BlowCandles"
	prompt.ActionText = "Assoprar as velas"
	prompt.ObjectText = "Bolo de aniversário"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 22
	prompt.RequiresLineOfSight = false
	prompt.Parent = plaque
	local toy, relight, rockets = { prompt = prompt }, 0, {}
	prompt.Triggered:Connect(function()
		local now = os.clock()
		if relight > 0 then return end
		relight = now + 20
		prompt.Enabled = false
		Sound.play("open", 0.5)
		for index, flame in ipairs(flames) do
			flame.out = now + (calm() and 0 or index * 0.12)
			if not calm() then table.insert(rockets, now + 0.8 + index * 0.45) end
		end
		say(plaque.Position - plaque.CFrame.LookVector * -2 + v(0, 6, 0), "Fez um pedido? Não conta pra ninguém!", PARTY[2], 4)
	end)
	function toy.update(_, now)
		for _, flame in ipairs(flames) do
			if flame.out and now >= flame.out then
				flame.out, flame.dark = nil, true
				flame.part.LocalTransparencyModifier = 1
				if flame.light then flame.light.Enabled = false end
				if not calm() then
					for puff = 1, 2 do bit(flame.frame.Position, v(1, 1, 1), Color3.fromHex("#D8D6DE"), v(puff - 1.5, 5 + puff, 0), 1.6, { ball = true, gravity = 0, grow = 1.6 }) end
				end
			elseif not flame.dark and not calm() then
				local flick = 1 + math.sin(now * 9 + flame.frame.Position.X * 3) * 0.08
				flame.part.Size = v(flame.size.X, flame.size.Y * flick, flame.size.Z)
			end
		end
		while rockets[1] and now >= rockets[1] do -- fogos saindo do topo do bolo
			table.remove(rockets, 1)
			local from = flames[math.random(#flames)].frame.Position
			bit(from, v(0.5, 1.6, 0.5), PARTY[math.random(#PARTY)], v(math.random(-12, 12), 46, math.random(-12, 12)), 0.9, { neon = true, gravity = -18, done = function(position)
				burst(position, 16, 30, true)
				Sound.play("hit", 0.4 + math.random() * 0.3)
			end })
		end
		if relight > 0 and now >= relight then
			relight = 0
			prompt.Enabled = true
			for _, flame in ipairs(flames) do
				flame.dark, flame.part.LocalTransparencyModifier = false, 0
				if flame.light then flame.light.Enabled = true end
			end
			Sound.play("reward", 0.9)
		end
	end
	function toy.stop()
		prompt:Destroy()
		for _, flame in ipairs(flames) do
			flame.part.LocalTransparencyModifier, flame.part.Size = 0, flame.size
			if flame.light then flame.light.Enabled = true end
		end
	end
	return toy
end

-- ---------- Entrar e sair dos mundos ----------
local DREAM_GRAVITY = 0.5
local normalGravity = workspace.Gravity
local toys = {}
local activePlanet
local welcomed = false

local builders = {
	Pixelonia = function(art, add)
		local machine = art:WaitForChild("ArcadeMachine", 30)
		local screen = machine and machine:WaitForChild("Screen", 10)
		if screen then
			local cabinet = arcade(screen, machine:WaitForChild("Marquee", 5))
			local pending = 0
			add({
				cabinet = cabinet,
				update = function(dt, _, root)
					-- 30 quadros por segundo bastam; longe da máquina, o jogo pausa.
					pending += dt
					if pending < 1 / 30 then return end
					if (screen.Position - root.Position).Magnitude < 60 then cabinet.update(math.min(pending, 0.1)) end
					pending = 0
				end,
				jump = function(root)
					if (screen.Position - root.Position).Magnitude < 24 then cabinet.jump() end
				end,
				stop = function()
					cabinet.gui:Destroy()
					if cabinet.sign then cabinet.sign:Destroy() end
				end,
			})
		end
		local floorArt = art:WaitForChild("DanceFloor", 10)
		if floorArt then add(dance(floorArt)) end
	end,
	Pijamia = function(_, add)
		workspace.Gravity = normalGravity * DREAM_GRAVITY
		add({ stop = function() workspace.Gravity = normalGravity end })
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and not welcomed then
			welcomed = true
			say(root.Position + v(0, 7, 0), "Gravidade de sonho: pule!", Color3.fromHex("#FFE08A"), 5)
		end
	end,
	Festolandia = function(art, add)
		local bunch = art:WaitForChild("PopBalloons", 30)
		if bunch then add(balloons(bunch)) end
		local cake = art:WaitForChild("BirthdayCake", 10)
		if cake then add(candles(cake)) end
	end,
}

local function enter(planetId)
	if planetId == activePlanet then return end
	activePlanet = planetId
	for _, toy in ipairs(toys) do if toy.stop then toy.stop() end end
	table.clear(toys)
	note.Enabled = false
	local builder = builders[planetId]
	local planet = builder and workspace:WaitForChild("Planets"):WaitForChild(planetId, 30)
	if not planet then return end
	task.spawn(function()
		local art = planet:WaitForChild("Art", 30)
		if not art or activePlanet ~= planetId then return end
		builder(art, function(toy)
			if activePlanet == planetId then
				table.insert(toys, toy)
			elseif toy.stop then
				toy.stop() -- saiu do planeta enquanto o brinquedo era montado
			end
		end)
	end)
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(function() enter(player:GetAttribute("CurrentPlanet")) end)
enter(player:GetAttribute("CurrentPlanet"))

local function rootPart()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	if #bits > 0 then moveBits(now, dt) end
	if note.Enabled and now > noteUntil then note.Enabled = false end
	if #toys == 0 then return end
	local root = rootPart()
	if not root then return end
	for _, toy in ipairs(toys) do if toy.update then toy.update(dt, now, root) end end
end)
UserInputService.JumpRequest:Connect(function()
	local root = rootPart()
	if not root then return end
	for _, toy in ipairs(toys) do if toy.jump then toy.jump(root) end end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or #toys == 0 then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local root, camera = rootPart(), workspace.CurrentCamera
	if not root or not camera then return end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	for _, toy in ipairs(toys) do if toy.tap then toy.tap(ray, root) end end
end)
