-- Brincadeiras dos mundos divertidos (só apresentação; nada aqui dá recompensa):
--  * estátuas gigantes: cada pedestal do cenário (Workspace.Planets.<Planeta>.Art.
--    Statues.<Id do pet>) recebe o modelo do próprio pet, ampliado. Elas se mexem
--    devagar e, quando alguém chega perto, dão um pulinho e contam uma piada;
--  * pula-pulas (Art.BouncePads.Pad<n>): lançam o boneco do próprio jogador.
-- As estátuas só existem enquanto o jogador está no planeta. Param com "Reduzir
-- movimento" ou "Gráficos leves". A colisão é do pedestal, no mapa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetModels = require(script.Parent:WaitForChild("PetModels"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HEAR, FORGET, TALK_EVERY = 34, 46, 7
local BOUNCE, BOUNCE_REST = 104, 0.4
local EARTH = 196.2 -- com menos gravidade o impulso cai junto: alto, mas sem sair do mapa

local LINES = {
	-- Lanchônia
	Salsichau = { "Au au! Quem pediu com mostarda?", "Eu não sou quente. Sou MORNO.", "Não me morda. Eu mordo de volta." },
	Fritourico = { "Só mais uma... mentira, acabou.", "Pequena, média ou PLANETA?", "Meu cabelo é crocante." },
	Sashimiau = { "Miau. Digo: wasabi.", "O arroz é meu travesseiro.", "Se cair no chão, vale cinco segundos." },
	Hipoburger = { "Dieta? Começa na segunda.", "Sou 100% pão, 100% hipopótamo.", "Passa o picles e ninguém se machuca." },
	ReiCoxinha = { "Ajoelhe-se perante o catupiry!", "Você começa pela ponta ou pela base? Responda com cuidado.", "Todo reino começa numa festa de aniversário." },
	-- Banhônia
	Patonildo = { "Quack. A água está ótima, entra.", "Eu boio. É o meu talento.", "Vi coisas nesta banheira..." },
	Papelucio = { "Acabou o papel? EU SOU o papel.", "Três mil anos e ainda folha dupla.", "Não me desenrole." },
	Desentupolvo = { "Oito braços e nenhum ralo entupido.", "GLUP. Desculpa, é vício.", "Relaxa, eu lavei. Acho." },
	Banhossauro = { "RAWR! (escovei os dentes)", "Braço curto: não alcanço as costas.", "O meteoro era de sabonete." },
	Chuveirante = { "Banho de cinco minutos. Já faz três horas.", "Quem deu descarga?! ESTÁ GELADO!", "Eu canto no chuveiro. Eu SOU o chuveiro." },
	-- Recreio
	Lapirafa = { "Me aponta que eu cresço.", "Daqui de cima vejo a resposta da 7.", "Já fui um lápis inteiro." },
	Mochiluga = { "Pesa? É só o dever de casa.", "Chego atrasada desde 1950.", "O recreio dura pouco. Eu também não corro." },
	Colacol = { "Não encosta que gru... tarde demais.", "Somos inseparáveis. Literalmente.", "Colei. Mas foi com cola." },
	Dicionaguia = { "Voar: verbo. Eu: substantivo próprio.", "Silêncio na biblioteca!", "Minério se escreve com CIFRÃO." },
	ProvaSurpresa = { "GUARDEM O MATERIAL!", "Vale nota. Vale TUDO.", "A resposta era C. Era sempre C." },
	-- Pixelônia
	Controlagarto = { "Meu rabo é o cabo. Não tropeça.", "Um olho no jogo, outro na mãe chegando.", "Já tentou desligar e ligar de novo?" },
	Joystinha = { "Cima, cima, baixo... esqueci o resto.", "Sete pintas, sete botões.", "Não balança a minha antena!" },
	Cartuchorro = { "Não funcionou? ASSOPRA.", "Au! Memória cheia.", "Salvei o jogo. Acho. Talvez." },
	Miaupixel = { "Tenho 7 vidas e 8 bits.", "Sou quadrado de nascença.", "Meu recorde? 99999. Confia." },
	ChefaoFinal = { "VOCÊ NÃO PASSARÁ... sem ficha.", "Tenho três formas. Esta é a fofa.", "Insira uma moeda para me irritar." },
	-- Pijâmia
	Contovelha = { "Noventa e oito, noventa e nove... EU.", "Durmo contando mineradores.", "Bééé... zzz... quê?" },
	Pantufoca = { "Só saio daqui segunda-feira.", "Pé esquerdo procura pé direito.", "Chão gelado é meu inimigo." },
	Abajuruja = { "Apaga a luz! Digo, não me apaga.", "Só mais um capítulo... há três noites.", "Uuuh, são quatro da manhã." },
	Bocejacare = { "UAAAAAH... e agora você bocejou também.", "Não é mordida. É sono.", "Cinco minutinhos. (disse às 7h, são 15h)" },
	MonstroCama = { "Eu morava debaixo dela. Aí engoli.", "Deixa o pé pra fora da coberta, deixa.", "Tenho medo é de quem dorme em cima." },
	-- Festolândia
	Bexigau = { "Sem abraço apertado. Sério.", "Isso é um CACTO ali?!", "Au! Fiiiiiu... foi só um furinho." },
	Cornetucano = { "FFFUUÉÉÉÉ! Desculpa, era espirro.", "Sou o primeiro a chegar e o último a parar.", "Silêncio? Não conheço essa música." },
	Presentatu = { "Não me chacoalha!", "É meia. Sempre é meia.", "Guarda o papel que dá pra usar de novo." },
	Pinhacornio = { "Abaixa esse taco, vamos conversar.", "Sou doce por dentro. Literalmente.", "Vendado não vale!" },
	Bolossal = { "A primeira fatia vai para... NINGUÉM.", "Quem passou o dedo na cobertura?!", "Assopra as velas. Eu te desafio." },
	-- Brainrot
	Pombolini = { "Pru pru, ragazzo!", "Esse milho é meu. Esse também.", "Eu mando nesta praça." },
	Sapoleone = { "Croac! Avante, tropas de pão!", "Minha torrada, minhas regras.", "Pulei porque quis." },
	Polvorino = { "Oito copos, zero sono.", "Um expresso por tentáculo.", "O balde é o meu escritório." },
	Vacalini = { "MUUUU-ito alto!", "Decolagem em três, dois, leite!", "O espaço cheira a pasto." },
	SixSeven = { "SEIS... SETEEEE!", "Quanto é? Mais ou menos 67.", "Seis. Sete. Não pergunte." },
}
local GREETING = { "Oi, minerador!", "Bela mochila.", "Psiu! Leva um minério pra mim?" }

local function calm()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true or playerGui:GetAttribute("GalaxyLowGraphics") == true
end

local petById = {}
for _, pet in ipairs(Config.Pets) do petById[pet.Id] = pet end

-- ---------- Estátuas ----------
local folder = Instance.new("Folder")
folder.Name = "GalaxyStatues"
folder.Parent = workspace

local statues = {} -- do planeta atual
local bubble = Instance.new("BillboardGui")
bubble.Name = "GalaxyStatueTalk"
bubble.Size = UDim2.fromOffset(250, 74)
bubble.LightInfluence = 0
bubble.MaxDistance = 90
bubble.AlwaysOnTop = true
bubble.ResetOnSpawn = false
bubble.Enabled = false
bubble.Parent = playerGui
local bubbleScale = Instance.new("UIScale")
do
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -12)
	card.Size = UDim2.new(1, -10, 1, -18)
	card.BackgroundColor3 = Color3.fromHex("#FFFDF8")
	Theme.round(card, 12)
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex("#1B1A20")
	edge.Thickness = 3
	edge.Parent = card
	bubbleScale.Parent = card
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, 1)
	tail.Size = UDim2.fromOffset(14, 14)
	tail.Rotation = 45
	tail.BorderSizePixel = 0
	tail.BackgroundColor3 = Color3.fromHex("#1B1A20")
	tail.ZIndex = 0
	tail.Parent = card
	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(10, 5)
	line.Size = UDim2.new(1, -20, 1, -10)
	line.Font = Theme.Font.Label
	line.TextColor3 = Color3.fromHex("#1B1A20")
	line.TextSize = 17
	line.TextWrapped = true
	line.ZIndex = 2
	line.Parent = card
	card.Parent = bubble
end

local function raise(pedestal, planetId)
	local pet = petById[pedestal.Name]
	if not pet or not pedestal:IsA("BasePart") then return end
	-- Sem medalha nem luz de raridade: a estátua é só o bicho.
	local plain = table.clone(pet)
	plain.Rarity = "Comum"
	local model, k = PetModels.build(plain)
	local scale = pedestal.Size.Y * (pet.Rarity == "Secreto" and 2.4 or 1.7)
	local bottom, top = math.huge, -math.huge
	for _, part in ipairs(model:GetChildren()) do
		local frame, half = part.CFrame, part.Size / 2
		local reach = math.abs(frame.RightVector.Y) * half.X + math.abs(frame.UpVector.Y) * half.Y + math.abs(frame.LookVector.Y) * half.Z
		bottom, top = math.min(bottom, frame.Position.Y - reach), math.max(top, frame.Position.Y + reach)
	end
	local ground = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2 - bottom * scale, 0)
	local statue = { id = pet.Id, position = pedestal.Position, reach = pedestal.Size.X / 2, items = {}, moving = {}, talked = 0, line = 0 }
	for _, part in ipairs(model:GetChildren()) do
		local swing = k.motion[part]
		part.Size *= scale
		part.CFrame = ground * (part.CFrame.Rotation + part.CFrame.Position * scale)
		part.CastShadow = false
		local item = { part = part, base = part.CFrame }
		if swing then
			item.swing, item.center = swing, ground * CFrame.new(swing.center * scale)
			table.insert(statue.moving, item)
		end
		table.insert(statue.items, item)
	end
	local mouth = Instance.new("Attachment")
	mouth.Name = "Talk"
	mouth.Parent = pedestal
	statue.mouth = mouth
	statue.talkHeight = math.min(pedestal.Size.Y + (top - bottom) * scale + 3.4, 11) - pedestal.Size.Y / 2
	model.Name = "Statue" .. pet.Id
	model.Parent = folder
	statue.planet = planetId
	table.insert(statues, statue)
end

local speaking
local function hush()
	speaking = nil
	bubble.Enabled = false
end
local activePlanet
local function enter(planetId)
	if planetId == activePlanet then return end
	activePlanet = planetId
	hush()
	for _, statue in ipairs(statues) do statue.mouth:Destroy() end
	table.clear(statues)
	folder:ClearAllChildren()
	local planet = workspace:FindFirstChild("Planets") and workspace.Planets:FindFirstChild(planetId or "")
	if not planet then return end
	task.spawn(function()
		local art = planet:WaitForChild("Art", 30)
		-- Só alguns planetas têm estátuas; nos demais não há o que montar.
		local pedestals = art and art:WaitForChild("Statues", 5)
		if not pedestals then return end
		for _, pet in ipairs(Config.Pets) do
			if activePlanet ~= planetId then return end
			local pedestal = pet.Planet == planetId and pedestals:WaitForChild(pet.Id, 5)
			if pedestal and activePlanet == planetId then
				raise(pedestal, planetId)
				task.wait()
			end
		end
	end)
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(function() enter(player:GetAttribute("CurrentPlanet")) end)
enter(player:GetAttribute("CurrentPlanet"))

local function talk(statue, now)
	local lines = LINES[statue.id] or GREETING
	statue.line = statue.line % #lines + 1
	statue.talked = now
	statue.hop = now
	speaking = statue
	-- Estátua gigante: o balão fica na frente dela, na altura da câmera, e não lá no alto.
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local toward = root and (root.Position - statue.position) * Vector3.new(1, 0, 1) or Vector3.zero
	if toward.Magnitude > 0.1 then toward = toward.Unit * math.min(statue.reach, toward.Magnitude) end
	statue.mouth.Position = statue.mouth.Parent.CFrame:PointToObjectSpace(statue.position + toward + Vector3.new(0, statue.talkHeight, 0))
	bubble.Adornee = statue.mouth
	bubble.Card.Line.Text = lines[statue.line]
	bubble.Enabled = true
	if playerGui:GetAttribute("GalaxyReduceMotion") then
		bubbleScale.Scale = 1
	else
		bubbleScale.Scale = 0.4
		TweenService:Create(bubbleScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- ---------- Pula-pulas ----------
local bouncedAt = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function bounce(character, root, now)
	if now - bouncedAt < BOUNCE_REST then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air then return end
	rayParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -5, 0), rayParams)
	local pad = hit and hit.Instance
	if not pad or not pad.Parent or pad.Parent.Name ~= "BouncePads" then return end
	bouncedAt = now
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	local speed = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(speed.X * 1.15, BOUNCE * math.min(1, math.sqrt(workspace.Gravity / EARTH) * 1.2), speed.Z * 1.15)
	Sound.play("open", 1.7 + math.random() * 0.4)
	if calm() then return end
	local size = pad:GetAttribute("RestSize") or pad.Size
	local frame = pad:GetAttribute("RestFrame") or pad.CFrame
	pad:SetAttribute("RestSize", size)
	pad:SetAttribute("RestFrame", frame)
	pad.Size = Vector3.new(size.X * 1.14, size.Y * 0.5, size.Z * 1.14)
	pad.CFrame = frame * CFrame.new(0, -size.Y * 0.25, 0)
	TweenService:Create(pad, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = size, CFrame = frame }):Play()
end

-- ---------- Ciclo ----------
local clock, listen = 0, 0
RunService.Heartbeat:Connect(function(dt)
	if #statues == 0 and not activePlanet then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if root and #statues > 0 then bounce(character, root, now) end

	listen += dt
	if listen >= 0.3 and root then
		listen = 0
		local near, best = nil, math.huge
		for _, statue in ipairs(statues) do
			local distance = (statue.position - root.Position).Magnitude - statue.reach
			if distance < best then near, best = statue, distance end
		end
		if speaking and ((speaking.position - root.Position).Magnitude - speaking.reach > FORGET or speaking ~= near and best < HEAR) then hush() end
		if near and best < HEAR and now - near.talked > TALK_EVERY then talk(near, now) end
	end

	clock += dt
	if clock < 1 / 30 then return end
	clock = 0
	if calm() then return end
	local parts, frames = {}, {}
	for _, statue in ipairs(statues) do
		-- Pulinho de quem começou a falar: a estátua inteira sobe e desce.
		local since = statue.hop and (now - statue.hop) / 0.6
		local lift = since and since < 1 and math.abs(math.sin(since * math.pi * 2)) * (1 - since) * 2.6 or 0
		if since and since >= 1 then statue.hop = nil end
		for _, item in ipairs(since and statue.items or statue.moving) do
			local frame, swing = item.base, item.swing
			if swing then
				local turn = CFrame.fromAxisAngle(swing.axis, math.sin(now * swing.speed * 0.5 + swing.phase) * swing.amp * 0.7)
				frame = item.center * turn * item.center:Inverse() * frame
			end
			table.insert(parts, item.part)
			table.insert(frames, frame + Vector3.new(0, lift, 0))
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end)
