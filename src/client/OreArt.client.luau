-- Arte dos depósitos de minério (só neste cliente).
-- Direção de arte 8.0: cada depósito é um bloco de rocha do planeta com o minério
-- crescendo dele (veios, pepitas, cristais). O brilho (Neon) fica só em pequenos
-- pontos do cristal/veio — nunca na rocha inteira — e só os minérios mais valiosos
-- de cada planeta ganham um emissor fraco e uma luz fraca. Formas irregulares e
-- determinísticas (semente = caminho do depósito): rotações, escalas e alturas
-- variadas, nada perfeitamente alinhado.
-- Terra Nova: nugget (pepitas), shard (lâminas), crystal (cristais), spike
-- (espinhos de obsidiana) e diamond (gema cravada). Planetas: ember, magma,
-- flame (Vulkar), frost, icicle, aurora (Cryon), prism, void, star (Nebulon).
-- As peças decorativas não colidem e não recebem cliques (CanQuery = false):
-- o alvo da mineração continua sendo a Base/Sample validada pelo servidor.
-- Orçamento: até ~40 peças por depósito (11 de rocha, até 16 do coração, até 13 do kit).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local Characters = require(script.Parent:WaitForChild("CharacterModels"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local hitSignal = Instance.new("BindableEvent")
hitSignal.Name = "GalaxyOreHit"
hitSignal.Parent = Players.LocalPlayer -- na PlayerGui sumiria ao renascer

local folder = Instance.new("Folder")
folder.Name = "GalaxyOreArt"
folder.Parent = workspace

local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local METAL = Enum.Material.Metal
local SMOOTH = Enum.Material.SmoothPlastic
local BALL = Enum.PartType.Ball
local CYLINDER = Enum.PartType.Cylinder

-- Rocha da base, pedregulhos e veios por planeta. Terra Nova = rocha poeirenta
-- cinza-parda (antes violeta). Só Vulkar tem veios acesos (lava).
local DEFAULT_ROCK = { Color = Color3.fromHex("#6A5040"), Material = Enum.Material.Rock, Pebble = Enum.Material.Rock }
local PLANET_ROCK = {
	-- Vulkar: basalto quase preto; dois veios de lava acesos por depósito.
	Vulkar = { Color = Color3.fromHex("#231A16"), Material = Enum.Material.Basalt, Pebble = Enum.Material.Basalt,
		LavaVeins = true, Lava = Color3.fromHex("#E8742A") },
	-- Cryon: gelo acinzentado com neve no chão.
	Cryon = { Color = Color3.fromHex("#8EA3B4"), Material = Enum.Material.Glacier, Pebble = Enum.Material.Snow,
		PebbleColor = Color3.fromHex("#E4ECF0") },
	-- Nebulon: ardósia escura levemente arroxeada.
	Nebulon = { Color = Color3.fromHex("#2E2838"), Material = Enum.Material.Slate, Pebble = Enum.Material.Slate },
	-- Lanchônia: casca de pão com alface; Banhônia: azulejo com espuma;
	-- Recreio: tampo de carteira com bolinhas de papel; Pixelônia: plástico de
	-- console com botões; Pijâmia: colchão com almofadinhas; Festolândia: caixa
	-- de papelão com confete; Brainrot: bolo de chocolate com cobertura.
	Lanchonia = { Color = Color3.fromHex("#C98A45"), Material = Enum.Material.Sandstone, Pebble = SMOOTH,
		PebbleColor = Color3.fromHex("#7CC247") },
	Banhonia = { Color = Color3.fromHex("#8FD6E0"), Material = SMOOTH, Pebble = SMOOTH, PebbleColor = Color3.fromHex("#F4FCFF") },
	Recreio = { Color = Color3.fromHex("#B9804A"), Material = Enum.Material.Wood, Pebble = SMOOTH, PebbleColor = Color3.fromHex("#FBF7EA") },
	Pixelonia = { Color = Color3.fromHex("#3B3F55"), Material = SMOOTH, Pebble = SMOOTH, PebbleColor = Color3.fromHex("#8CE03A") },
	Pijamia = { Color = Color3.fromHex("#8E82C9"), Material = Enum.Material.Fabric, Pebble = Enum.Material.Fabric, PebbleColor = Color3.fromHex("#F4F1FF") },
	Festolandia = { Color = Color3.fromHex("#C99763"), Material = Enum.Material.Cardboard, Pebble = SMOOTH, PebbleColor = Color3.fromHex("#FF7BB8") },
	Brainrot = { Color = Color3.fromHex("#6B4334"), Material = Enum.Material.Sandstone, Pebble = Enum.Material.Sandstone,
		PebbleColor = Color3.fromHex("#F6DCE6") },
}
-- Kit de reserva quando o estilo do minério não existe ou o kit é desconhecido.
local FALLBACK_STYLE = { Kit = "crystal", Material = GLASS }

-- Os mais valiosos de cada planeta: os únicos com emissor (fraco) e luz (fraca).
local SHOWPIECE = { Diamond = true, Pyronium = true, Aurorium = true, Asterite = true, Baconio = true, Patolita = true, Notadez = true,
	Vidaextrita = true, Sonhonita = true, Brigadeirita = true, SixSevenium = true }

-- Ajustes por minério de Terra Nova para que kits iguais não fiquem idênticos:
-- Ferro = blocos foscos cinza-aço com ferrugem; Cobre = pepitas com pátina;
-- Ouro = pepitas polidas cravadas e um único ponto de brilho; Cristal = colunas
-- de alturas bem diferentes; Esmeralda = corte de topo chato e um veio aceso;
-- Rubi = leque alto e fino com duas pontas acesas.
local DETAIL = {
	Iron = { Blocky = true, Count = 6, Tint = Color3.fromHex("#6E7276"), TintAmount = 0.6, Reflect = 0.05,
		Rust = Color3.fromHex("#8A4B2A") },
	Copper = { Count = 6, Reflect = 0.2, Tint = Color3.fromHex("#8A4F2C"), TintAmount = 0.25 },
	Gold = { Count = 7, Reflect = 0.35, Glint = 1, Small = true },
	Crystal = { Count = 6, Height = { 1.2, 3.4 }, Width = { 0.45, 0.95 }, Glow = 1 },
	Emerald = { Count = 5, Height = { 1.0, 2.4 }, Width = { 0.7, 1.2 }, Cut = true, Seam = true },
	Ruby = { Count = 6, Height = { 1.4, 3.9 }, Width = { 0.4, 0.75 }, Glow = 2 },
}
local NO_DETAIL = {}

local decor = {}
local pulsers = {}

local function reduced()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true or playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Modo de desempenho: a decoração dos depósitos sai da cena (a base continua mineral).
local function applyQuality()
	-- (não usar "cond and nil or x": nil faz a expressão cair sempre em x)
	local low = playerGui:GetAttribute("GalaxyLowGraphics") == true
	if low then
		folder.Parent = nil
	else
		folder.Parent = workspace
	end
	-- Sem a decoração, a amostra original volta a aparecer.
	for _, entry in pairs(decor) do
		if entry.sample then entry.sample.LocalTransparencyModifier = low and 0 or 1 end
	end
end
playerGui:GetAttributeChangedSignal("GalaxyLowGraphics"):Connect(applyQuality)

local function piece(cframe, size, color, material, shape, transparency)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or SMOOTH
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function seedOf(text)
	local seed = 0
	for index = 1, #text do
		seed = (seed * 31 + string.byte(text, index)) % 2147483647
	end
	return seed
end

-- Ponto na superfície de cima da base, em volta da amostra central (que ocupa
-- ~1,3 stud de raio). Com index/count os ângulos ficam espalhados (com bastante
-- variação), para as peças não se amontoarem nem formarem um círculo perfeito.
-- O raio em Z é achatado porque a base é 7 × 6 (mais estreita em Z).
local function spot(top, rng, minRadius, maxRadius, index, count)
	local angle
	if index and count then
		angle = (index - 1) / count * math.pi * 2 + rng:NextNumber(-0.45, 0.45)
	else
		angle = rng:NextNumber(0, math.pi * 2)
	end
	local radius = rng:NextNumber(minRadius, maxRadius)
	local radiusZ = math.max(minRadius, radius * 0.82)
	return top * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radiusZ), angle
end

-- Inclina uma peça para fora a partir do centro (cristais "abrindo").
local function tiltOut(base, angle, degrees)
	return base * CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, -math.rad(degrees))
end

-- Pequena inclinação irregular (graus) em X e Z: nada fica a 0°/90° exatos.
local function wobble(rng, degrees)
	return CFrame.Angles(math.rad(rng:NextNumber(-degrees, degrees)), 0, math.rad(rng:NextNumber(-degrees, degrees)))
end

-- Orientação de um cubo apoiado num vértice (diagonal principal na vertical).
local ON_VERTEX = CFrame.Angles(math.rad(-35.26), 0, math.rad(45))

-- Cada kit recebe ctx: top (CFrame do topo da base), half (metade do tamanho da
-- base), rng, color, style, detail, add(cframe, size, color, material, shape,
-- transparency) e pulse(part, base, amount, speed, phase). O kit pode marcar
-- ctx.focus (peça que recebe o emissor/luz dos minérios mais valiosos).
-- Regras: nada flutua (toda peça encosta/afunda um pouco na base) e nada fica no
-- miolo r < ~1,6, onde está a amostra do servidor.
local kits = {}

-- Ferro, Cobre, Ouro: pepitas ou blocos brutos meio enterrados na rocha.
function kits.nugget(ctx)
	local detail, rng, add, style = ctx.detail, ctx.rng, ctx.add, ctx.style
	local count = detail.Count or 6
	local tone = detail.Tint and ctx.color:Lerp(detail.Tint, detail.TintAmount or 0.4) or ctx.color
	for index = 1, count do
		local at = spot(ctx.top, rng, 1.7, 2.5, index, count)
		local size = rng:NextNumber(0.6, 1.4) * (detail.Small and 0.75 or 1)
		local shade = tone:Lerp(WHITE, rng:NextNumber(0, 0.12)):Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.15))
		local part
		if detail.Blocky or index % 3 == 0 then
			-- Blocos angulosos, cada um com proporção e giro próprios.
			local box = Vector3.new(size * rng:NextNumber(0.9, 1.35), size * rng:NextNumber(0.45, 0.8),
				size * rng:NextNumber(0.65, 1.0))
			part = add(at * CFrame.new(0, box.Y * 0.3, 0) * CFrame.Angles(0, rng:NextNumber(0, 3.1), 0) * wobble(rng, 18),
				box, shade, style.Material)
		else
			-- Bola (Ball força dimensões iguais) bem afundada: só a calota aparece.
			part = add(at * CFrame.new(0, size * rng:NextNumber(0.05, 0.25), 0), Vector3.new(size, size, size), shade,
				style.Material, BALL)
		end
		part.Reflectance = detail.Reflect or 0.2
	end
	if detail.Rust then
		-- Manchas de ferrugem achatadas sobre dois blocos.
		for index = 1, 2 do
			local at = spot(ctx.top, rng, 1.8, 2.3, index * 2, 4)
			add(at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
				Vector3.new(rng:NextNumber(0.5, 0.8), 0.12, rng:NextNumber(0.35, 0.55)), detail.Rust, Enum.Material.CorrodedMetal)
		end
	end
	if style.Patina then
		for index = 1, 2 do
			local at = spot(ctx.top, rng, 1.7, 2.4, index, 2)
			local size = rng:NextNumber(0.4, 0.65)
			add(at * CFrame.new(0, 0.06, 0), Vector3.new(size, size, size), style.Patina, Enum.Material.Slate, BALL)
		end
	end
	for index = 1, detail.Glint or 0 do
		-- Um único ponto de brilho dourado cravado entre as pepitas.
		local at = spot(ctx.top, rng, 1.8, 2.3, index, 1)
		ctx.focus = add(at * CFrame.new(0, 0.08, 0) * ON_VERTEX, Vector3.new(0.3, 0.3, 0.3), ctx.color:Lerp(WHITE, 0.35), NEON)
	end
end

-- Cristal azul, Esmeralda, Rubi: um cristal dominante e outros menores, tortos.
-- Só "Glow" pontas são acesas (as do cristal mais alto primeiro).
function kits.crystal(ctx)
	local detail, rng, add, color = ctx.detail, ctx.rng, ctx.add, ctx.color
	local count = detail.Count or 6
	local heights = detail.Height or { 1.2, 3.2 }
	local widths = detail.Width or { 0.5, 0.95 }
	local glow = detail.Glow or 0
	for index = 1, count do
		local at, angle = spot(ctx.top, rng, 1.9, 2.45, index, count)
		-- O primeiro é o maior; os demais variam bastante (cristais de tamanhos diferentes).
		local share = index == 1 and 1 or rng:NextNumber(0.1, 0.75)
		local height = heights[1] + (heights[2] - heights[1]) * share
		local width = rng:NextNumber(widths[1], widths[2]) * (index == 1 and 1.15 or 1)
		local depth = width * (detail.Cut and 0.7 or rng:NextNumber(0.8, 1))
		local frame = tiltOut(at, angle, rng:NextNumber(8, 34)) * CFrame.new(0, height / 2 - 0.2, 0)
			* CFrame.Angles(0, math.rad(detail.Cut and rng:NextNumber(-12, 12) or rng:NextNumber(30, 60)), 0)
		local glass = index % 2 == 1
		local body = add(frame, Vector3.new(width, height, depth), glass and color or color:Lerp(Color3.new(0, 0, 0), 0.2),
			glass and GLASS or SMOOTH, nil, glass and 0.2 or 0)
		body.Reflectance = glass and 0.25 or 0.1
		if detail.Cut then
			-- Esmeralda: mesa chata e clara no topo (corte retangular), sem brilho.
			add(frame * CFrame.new(0, height / 2, 0), Vector3.new(width * 0.8, 0.12, depth * 0.8),
				color:Lerp(WHITE, 0.35), GLASS, nil, 0.15)
		else
			-- Ponta (cubo em pé num vértice); só as "glow" primeiras são acesas.
			local lit = index <= glow
			local tip = add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width, width, width) * 0.68,
				color:Lerp(WHITE, lit and 0.25 or 0.4), lit and NEON or GLASS, nil, lit and 0 or 0.15)
			if lit and not ctx.focus then ctx.focus = tip end
		end
	end
	if detail.Seam then
		-- Esmeralda: um veio verde aceso rasgando a rocha, fino e torto.
		local at, angle = spot(ctx.top, rng, 2.6, 2.8)
		ctx.focus = add(at * CFrame.Angles(0, -angle + rng:NextNumber(-0.4, 0.4), 0) * CFrame.new(0, 0.01, 0),
			Vector3.new(0.1, 0.05, rng:NextNumber(1.2, 1.8)), color:Lerp(WHITE, 0.2), NEON)
	end
end

-- Prata: lâminas finas e claras, uma delas manchada (contraste com o Ferro fosco).
function kits.shard(ctx)
	local rng, add = ctx.rng, ctx.add
	for index = 1, 7 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.5, index, 7)
		local height = rng:NextNumber(0.9, 3.1)
		local tarnished = index == 4
		local part = add(tiltOut(at, angle, rng:NextNumber(6, 30)) * CFrame.new(0, height / 2 - 0.2, 0)
			* CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0),
			Vector3.new(rng:NextNumber(0.22, 0.4), height, rng:NextNumber(0.55, 0.9)),
			tarnished and ctx.color:Lerp(Color3.fromHex("#4C4A44"), 0.55) or ctx.color:Lerp(WHITE, rng:NextNumber(0.1, 0.3)),
			ctx.style.Material)
		part.Reflectance = tarnished and 0.1 or 0.45
	end
end

-- Obsidiana: espinhos negros vítreos; só dois têm um veio violeta aceso.
function kits.spike(ctx)
	local rng, add = ctx.rng, ctx.add
	for index = 1, 6 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.5, index, 6)
		local height = rng:NextNumber(1.2, 4)
		local width = rng:NextNumber(0.55, 0.85)
		local frame = tiltOut(at, angle, rng:NextNumber(8, 34)) * CFrame.new(0, height / 2 - 0.2, 0)
			* CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
		local body = add(frame, Vector3.new(width, height, width * rng:NextNumber(0.7, 1)), Color3.fromHex("#16121B"),
			index % 2 == 0 and GLASS or ctx.style.Material)
		body.Reflectance = 0.2
		if index <= 2 then
			-- Veio fino subindo por parte do espinho (meio embutido na face).
			local vein = add(frame * CFrame.new(width / 2 - 0.02, rng:NextNumber(-0.3, 0.2), 0),
				Vector3.new(0.06, height * rng:NextNumber(0.4, 0.7), 0.14), ctx.color:Lerp(WHITE, 0.15), NEON)
			if index == 1 then ctx.focus = vein end
		end
	end
end

-- Diamante: gema grande cravada e torta na rocha (sem girar), núcleo aceso
-- pequeno visto através do vidro e cristais menores irregulares em volta.
function kits.diamond(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	local pivot = ctx.top * CFrame.new(2.35, 0.95, rng:NextNumber(-0.3, 0.3)) * wobble(rng, 14)
	local gem = add(pivot * ON_VERTEX, Vector3.new(1.45, 1.45, 1.45), color:Lerp(WHITE, 0.25), GLASS, nil, 0.2)
	gem.Reflectance = 0.5
	ctx.focus = add(pivot * ON_VERTEX, Vector3.new(0.55, 0.55, 0.55), color:Lerp(WHITE, 0.2), NEON, nil, 0.15)
	for index = 1, 5 do
		-- Do lado oposto ao da gema (ângulos de ~72° a ~288°), com folga irregular.
		local angle = math.rad(72 + (index - 1) * 54) + rng:NextNumber(-0.2, 0.2)
		local at = ctx.top * CFrame.new(math.cos(angle) * rng:NextNumber(2.0, 2.4), 0, math.sin(angle) * 1.9)
		local height = rng:NextNumber(0.5, 1.8)
		local width = rng:NextNumber(0.35, 0.65)
		local frame = tiltOut(at, angle, rng:NextNumber(10, 32)) * CFrame.new(0, height / 2 - 0.15, 0)
			* CFrame.Angles(0, rng:NextNumber(0.3, 1.2), 0)
		add(frame, Vector3.new(width, height, width), color:Lerp(WHITE, 0.45), GLASS, nil, 0.2)
		if index % 2 == 1 then
			add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width, width, width) * 0.7,
				color:Lerp(WHITE, 0.55), GLASS, nil, 0.1)
		end
	end
end

-- Vulkar 1 — Brasa vulcânica: blocos de basalto, três com uma fenda acesa.
function kits.ember(ctx)
	local rng, add = ctx.rng, ctx.add
	local rock = Color3.fromHex("#2A201C")
	local glow = ctx.color:Lerp(Color3.fromHex("#E8742A"), 0.4)
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 2.0, 2.45, index, 4)
		local height = rng:NextNumber(0.9, 2.2)
		local width = rng:NextNumber(0.9, 1.5)
		local depth = width * rng:NextNumber(0.65, 0.95)
		local frame = tiltOut(at, angle, rng:NextNumber(4, 20)) * CFrame.new(0, height / 2 - 0.2, 0)
			* CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		add(frame, Vector3.new(width, height, depth), rock:Lerp(WHITE, rng:NextNumber(0, 0.06)), Enum.Material.Basalt)
		if index <= 3 then
			-- Fenda torta numa face (meio embutida no bloco).
			local crack = add(frame * CFrame.new(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.2, 0.1), -depth / 2)
				* CFrame.Angles(0, 0, rng:NextNumber(-0.35, 0.35)), Vector3.new(0.1, height * rng:NextNumber(0.4, 0.75), 0.08),
				glow, NEON)
			if index == 1 then ctx.focus = crack end
		end
	end
end

-- Vulkar 2 — Magmita: poça de lava parcialmente coberta por crosta, uma bolha e um escorrido.
function kits.magma(ctx)
	local rng, add, color, top, half = ctx.rng, ctx.add, ctx.color, ctx.top, ctx.half
	local lava = color:Lerp(Color3.fromHex("#E8742A"), 0.3)
	-- A amostra do servidor "emerge" do meio da poça (menor que antes).
	local pool = add(top * CFrame.new(rng:NextNumber(-0.2, 0.2), 0.03, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(0.08, 4.2, 4.2), lava, NEON, CYLINDER)
	ctx.pulse(pool, 0, 0.12, 1.1, 0)
	ctx.focus = pool
	local crust = Color3.fromHex("#3A1E14"):Lerp(color, 0.12)
	for index = 1, 7 do
		local at, angle = spot(top, rng, 1.9, 2.5, index, 7)
		add(at * CFrame.Angles(0, -angle + rng:NextNumber(-0.3, 0.3), 0) * CFrame.new(0, 0.12, 0) * wobble(rng, 8),
			Vector3.new(rng:NextNumber(0.7, 1.1), rng:NextNumber(0.3, 0.55), rng:NextNumber(0.9, 1.7)), crust,
			Enum.Material.CrackedLava)
	end
	local at = spot(top, rng, 1.6, 1.8)
	local size = rng:NextNumber(0.4, 0.6)
	add(at * CFrame.new(0, 0.02, 0), Vector3.new(size, size, size), lava:Lerp(WHITE, 0.15), NEON, BALL)
	-- Lava escorrendo por uma lateral (rente à face da base).
	add(top * CFrame.new(half.X + 0.03, -0.7, rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, 0),
		Vector3.new(0.1, 1.4, 0.4), lava, NEON)
end

-- Vulkar 3 — Pirônio: cristais âmbar em forma de chama (3 gomos afinando, tortos);
-- só as pontas dos dois maiores acendem.
function kits.flame(ctx)
	local rng, add = ctx.rng, ctx.add
	local tones = { Color3.fromHex("#8A3A14"), ctx.color:Lerp(Color3.fromHex("#C8741E"), 0.4), ctx.color:Lerp(WHITE, 0.3) }
	local widths = { 1.0, 0.7, 0.38 }
	local heights = { 1.3, 1.1, 0.9 }
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 1.9, 2.35, index, 4)
		local scale = index <= 2 and rng:NextNumber(1.0, 1.25) or rng:NextNumber(0.55, 0.85)
		local frame = tiltOut(at, angle, rng:NextNumber(6, 22))
		local y = -0.15
		for segment = 1, 3 do
			local height = heights[segment] * scale
			local width = widths[segment] * scale
			local segmentFrame = frame * CFrame.new(0, y + height / 2, 0)
				* CFrame.Angles(0, math.rad(30 + segment * rng:NextNumber(8, 20)), math.rad((segment - 1) * rng:NextNumber(3, 10)))
			local lit = segment == 3 and index <= 2
			local part = add(segmentFrame, Vector3.new(width, height, width * 0.85), tones[segment],
				lit and NEON or GLASS, nil, lit and 0 or (segment == 1 and 0.05 or 0.2))
			if lit then
				if index == 1 then ctx.focus = part end
			else
				part.Reflectance = 0.25
			end
			y += height * 0.78
		end
	end
end

-- Cryon 1 — Gelita: blocos de gelo translúcidos com capa de neve irregular.
function kits.frost(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	local snow = Color3.fromHex("#EEF3F5")
	for index = 1, 5 do
		local at, angle = spot(ctx.top, rng, 2.0, 2.45, index, 5)
		local width = rng:NextNumber(0.7, 1.4)
		local height = rng:NextNumber(0.6, 1.6)
		local depth = rng:NextNumber(0.7, 1.2)
		local frame = tiltOut(at, angle, rng:NextNumber(0, 14)) * CFrame.new(0, height / 2 - 0.15, 0)
			* CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		local ice = add(frame, Vector3.new(width, height, depth), color:Lerp(WHITE, 0.15), Enum.Material.Ice, nil, 0.25)
		ice.Reflectance = 0.15
		if index ~= 3 then
			add(frame * CFrame.new(rng:NextNumber(-0.1, 0.1), height / 2 + 0.04, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.1, 0.1)),
				Vector3.new(width * rng:NextNumber(0.6, 0.95), 0.1, depth * rng:NextNumber(0.6, 0.95)), snow, Enum.Material.Snow)
		end
	end
	-- Placas de geada finas entre os blocos.
	for index = 1, 2 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.1, index * 2, 4)
		add(tiltOut(at, angle, rng:NextNumber(20, 45)) * CFrame.new(0, 0.3, 0), Vector3.new(0.08, rng:NextNumber(0.6, 1), 0.6),
			color:Lerp(WHITE, 0.55), GLASS, nil, 0.3)
	end
end

-- Cryon 2 — Criolita: estalagmites de gelo azul de alturas variadas e pingentes nas laterais.
function kits.icicle(ctx)
	local rng, add, color, top, half = ctx.rng, ctx.add, ctx.color, ctx.top, ctx.half
	for index = 1, 5 do
		local at, angle = spot(top, rng, 1.9, 2.45, index, 5)
		local height = rng:NextNumber(0.9, 2.7)
		local width = rng:NextNumber(0.5, 0.85)
		local frame = tiltOut(at, angle, rng:NextNumber(3, 18)) * CFrame.Angles(0, rng:NextNumber(0.4, 1.2), 0)
		local body = add(frame * CFrame.new(0, height / 2 - 0.2, 0), Vector3.new(width, height, width), color,
			Enum.Material.Glacier)
		body.Reflectance = 0.1
		-- Ponta afilada e translúcida continuando a estalagmite.
		add(frame * CFrame.new(0, height - 0.2 + 0.35, 0), Vector3.new(width * 0.45, 1.0, width * 0.45), color:Lerp(WHITE, 0.45),
			GLASS, nil, 0.2)
	end
	-- Pingentes pendurados na borda de cima, encostados nas faces da base.
	local hangs = {
		CFrame.new(half.X + 0.12, -0.55, -1.2), CFrame.new(half.X + 0.12, -0.45, 1.3), CFrame.new(-1, -0.5, half.Z + 0.12),
	}
	for _, offset in ipairs(hangs) do
		add(top * offset * CFrame.Angles(0, math.rad(rng:NextNumber(30, 60)), rng:NextNumber(-0.1, 0.1)),
			Vector3.new(0.2, rng:NextNumber(0.6, 1.3), 0.2), color:Lerp(WHITE, 0.5), GLASS, nil, 0.2)
	end
end

-- Cryon 3 — Aurório: cristais claros de alturas diferentes; cada um (menos o menor)
-- com uma faixa de aurora fina acesa, sem piscar.
function kits.aurora(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	local bands = { color, Color3.fromHex("#5FB8C8"), Color3.fromHex("#9A86C8") }
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 1.9, 2.35, index, 4)
		local height = index == 1 and rng:NextNumber(3.2, 3.8) or rng:NextNumber(1.3, 2.7)
		local width = rng:NextNumber(0.6, 1.0)
		local frame = tiltOut(at, angle, rng:NextNumber(6, 24)) * CFrame.new(0, height / 2 - 0.2, 0)
			* CFrame.Angles(0, rng:NextNumber(0.3, 1.2), 0)
		local body = add(frame, Vector3.new(width, height, width), color:Lerp(WHITE, 0.4), GLASS, nil, 0.25)
		body.Reflectance = 0.25
		if index < 4 then
			local band = add(frame * CFrame.new(0, height * rng:NextNumber(-0.1, 0.25), 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.2, 0.2)),
				Vector3.new(width * 1.04, 0.1, width * 1.04), bands[index], NEON, nil, 0.3)
			if index == 1 then ctx.focus = band end
		end
		add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width, width, width) * 0.62,
			color:Lerp(WHITE, 0.55), GLASS, nil, 0.15)
	end
end

-- Nebulon 1 — Prismita: prismas de vidro com reflexo de outra cor; um caído e
-- só uma ponta acesa.
function kits.prism(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local shifts = { Color3.fromHex("#9A86C8"), Color3.fromHex("#7FB8C4"), Color3.fromHex("#D9A6CF") }
	for index = 1, 5 do
		local width = rng:NextNumber(0.55, 1.0)
		local height = rng:NextNumber(1.0, 3.0)
		local frame
		if index == 1 then
			-- Prisma caído, deitado e meio torto perto da borda +X da base.
			frame = top * CFrame.new(2.55, width / 2 - 0.12, rng:NextNumber(-0.3, 0.3))
				* CFrame.Angles(math.rad(90), rng:NextNumber(-0.3, 0.3), 0)
			height = math.min(height, 2.2)
		else
			local at, angle = spot(top, rng, 1.9, 2.35, index - 1, 4)
			frame = tiltOut(at, angle + math.pi * 0.5, rng:NextNumber(10, 40)) * CFrame.new(0, height / 2 - 0.2, 0)
		end
		local body = add(frame, Vector3.new(width, height, width), color, GLASS, nil, 0.15)
		body.Reflectance = 0.35
		-- Segunda caixa girada: corte octogonal com outra cor (reflexo).
		add(frame * CFrame.Angles(0, math.rad(rng:NextNumber(35, 55)), 0), Vector3.new(width * 0.96, height * 0.94, width * 0.96),
			color:Lerp(shifts[index % 3 + 1], 0.5), GLASS, nil, 0.4)
		if index == 3 then
			ctx.focus = add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width, width, width) * 0.5,
				color:Lerp(WHITE, 0.4), NEON)
		end
	end
end

-- Nebulon 2 — Pedra do vazio: geodo escuro rachado, com cristais violeta dentro
-- (um núcleo pequeno aceso), e montes de ardósia sem brilho.
function kits.void(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local shell = Color3.fromHex("#17131F")
	local pivot = top * CFrame.new(2.4, 0.55, rng:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0)
	-- Casca em três chapas abertas para fora (geodo partido).
	for index = 1, 3 do
		local angle = (index - 1) * 2.1 + rng:NextNumber(-0.2, 0.2)
		add(pivot * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, 0.62) * CFrame.Angles(math.rad(rng:NextNumber(15, 30)), 0, 0),
			Vector3.new(rng:NextNumber(1.0, 1.3), rng:NextNumber(1.0, 1.3), 0.3), shell, Enum.Material.Slate)
	end
	for index = 1, 3 do
		local height = rng:NextNumber(0.5, 0.9)
		add(pivot * CFrame.Angles(0, index * 2.1, 0) * CFrame.new(0, height / 2 - 0.2, 0.25) * wobble(rng, 20),
			Vector3.new(0.3, height, 0.3), color:Lerp(Color3.new(0, 0, 0), 0.15), GLASS, nil, 0.15)
	end
	ctx.focus = add(pivot * CFrame.new(0, 0.05, 0) * ON_VERTEX, Vector3.new(0.4, 0.4, 0.4), color:Lerp(WHITE, 0.15), NEON)
	local slate = Color3.fromHex("#25202D")
	for index = 1, 4 do
		local angle = math.rad(95 + (index - 1) * 58) + rng:NextNumber(-0.25, 0.25)
		local size = rng:NextNumber(0.8, 1.5)
		local at = top * CFrame.new(math.cos(angle) * 2.3, size * 0.15, math.sin(angle) * 1.9)
		add(at * CFrame.Angles(0, rng:NextNumber(0, 3), 0) * wobble(rng, 20),
			Vector3.new(size, size * rng:NextNumber(0.5, 0.8), size * rng:NextNumber(0.7, 1)), slate:Lerp(WHITE, rng:NextNumber(0, 0.06)),
			Enum.Material.Slate)
	end
end

-- Nebulon 3 — Asterita: aglomerado estrelado de cristais dourado-claros, parado,
-- com pontas de comprimentos diferentes e um núcleo pequeno aceso no meio.
function kits.star(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local pivot = top * CFrame.new(2.35, 0.42, rng:NextNumber(-0.25, 0.25)) * wobble(rng, 12)
	local gold = Color3.fromHex("#D8B65A"):Lerp(color, 0.35)
	add(pivot, Vector3.new(1.1, 1.1, 1.1), Color3.fromHex("#3A3328"), Enum.Material.Slate, BALL)
	ctx.focus = add(pivot * CFrame.new(0, 0.25, -0.25), Vector3.new(0.5, 0.5, 0.5), color:Lerp(WHITE, 0.3), NEON, BALL)
	-- Pontas irradiando em direções irregulares (nenhuma igual à outra).
	local directions = {
		{ 0, 0 }, { 35, 60 }, { 70, 150 }, { 55, 230 }, { 80, 310 }, { 20, 190 },
	}
	for _, dir in ipairs(directions) do
		local length = rng:NextNumber(0.6, 1.6)
		local width = rng:NextNumber(0.22, 0.36)
		local frame = pivot * CFrame.Angles(0, math.rad(dir[2] + rng:NextNumber(-15, 15)), 0)
			* CFrame.Angles(math.rad(dir[1] + rng:NextNumber(-10, 10)), 0, 0) * CFrame.new(0, 0.4 + length / 2, 0)
			* CFrame.Angles(0, math.rad(45), 0)
		local spike = add(frame, Vector3.new(width, length, width), gold:Lerp(WHITE, rng:NextNumber(0, 0.25)), GLASS, nil, 0.1)
		spike.Reflectance = 0.35
	end
	-- Lascas estreladas pequenas (vidro, sem brilho) do lado oposto.
	for index = 1, 3 do
		local angle = math.rad(120 + (index - 1) * 60) + rng:NextNumber(-0.2, 0.2)
		local at = top * CFrame.new(math.cos(angle) * 2.2, 0.08, math.sin(angle) * 1.9)
		local size = rng:NextNumber(0.3, 0.5)
		add(at * ON_VERTEX * wobble(rng, 15), Vector3.new(size, size, size), gold:Lerp(WHITE, 0.2), GLASS, nil, 0.15)
	end
end

-- Pincel dos personagens sobre um depósito (y = 0 no topo da rocha, frente +Z).
-- As peças do rosto não viram ouro no veio dourado, e cada par de olhos ganha um
-- "> <" escondido, que aparece por um instante quando o depósito leva um golpe.
local FACE = { Branco = "open", Olho = "open", Brilho = "open", Aperto = "shut", Boca = "face", Sobrancelha = "face", Bochecha = "face" }
local function cartoon(ctx, frame, scale)
	local b = Characters.brush(function(name, size, at, color, material, shape, extra)
		local part = ctx.add(at, size, color, material, shape, extra and extra.transparency)
		if FACE[name] then ctx.mark(part, FACE[name]) end
		if extra and extra.oval then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		return part
	end, ctx.top * frame, scale)
	local look = b.look
	function b.look(p, spread, size, aim)
		look(p, spread, size, aim)
		for _, side in ipairs({ -1, 1 }) do
			for _, half in ipairs({ -1, 1 }) do
				b.box("Aperto", { p[1] + side * spread, p[2] + half * size * 0.16, p[3] + size * 0.14 }, { size * 0.72, size * 0.17, size * 0.12 },
					Color3.fromHex("#1B1A20"), CFrame.Angles(0, 0, math.rad(side * half * 28)), SMOOTH, { transparency = 1 })
			end
		end
	end
	return b
end
local function smile(b, y, z, width, mood)
	local ink = Color3.fromHex("#1B1A20")
	if mood == "oh" then
		b.oval("Boca", { 0, y, z }, { width * 0.55, width * 0.7, 0.14 }, ink)
	else
		b.box("Boca", { 0, y, z }, { width, 0.13, 0.12 }, ink)
		for _, side in ipairs({ -1, 1 }) do
			b.box("Boca", { side * width * 0.58, y + (mood == "sad" and -0.07 or 0.07), z }, { width * 0.36, 0.13, 0.12 }, ink,
				CFrame.Angles(0, 0, math.rad(side * (mood == "sad" and -40 or 40))))
		end
	end
end

-- Rosto dos minérios de Terra Nova, Vulkar, Cryon e Nebulon: altura, distância,
-- escala e humor. Quanto mais valioso, mais convencido.
local ORE_FACE = {
	Iron = { 1.55, 1.75, 1, "sad" }, Copper = { 1.55, 1.75, 1 }, Crystal = { 2.3, 1.15, 0.86, "oh" }, Silver = { 1.6, 1.75, 1 }, Gold = { 1.6, 1.75, 1.05 },
	Emerald = { 2.3, 1.15, 0.86 }, Ruby = { 2.3, 1.15, 0.86, "sad" }, Obsidian = { 1.7, 1.75, 1, "brava" }, Diamond = { 2.4, 1.2, 0.95, "brava" },
	Emberite = { 1.95, 2.0, 1, "brava" }, Magmite = { 1.7, 1.8, 1.05, "oh" }, Pyronium = { 2.4, 1.25, 0.95, "brava" },
	Frostite = { 2.3, 1.15, 0.9, "oh" }, Cryolite = { 2.3, 1.15, 0.9, "sad" }, Aurorium = { 2.4, 1.2, 0.95 },
	Prismite = { 2.3, 1.15, 0.9 }, Voidstone = { 1.95, 2.0, 1.05, "oh" }, Asterite = { 2.4, 1.2, 0.95, "brava" },
}
local function oreFace(ctx, spec)
	local b = cartoon(ctx, CFrame.new(0, 0, 0), 1)
	local s, y, z = spec[3], spec[1], spec[2]
	b.look({ 0, y, z }, 0.46 * s, 0.82 * s, 0)
	smile(b, y - 0.72 * s, z + 0.04, 0.44 * s, spec[4])
	if spec[4] == "brava" then
		for _, side in ipairs({ -1, 1 }) do
			b.box("Sobrancelha", { side * 0.46 * s, y + 0.52 * s, z + 0.12 }, { 0.72 * s, 0.17, 0.2 }, Color3.fromHex("#1B1A20"), CFrame.Angles(0, 0, math.rad(side * 18)))
		end
	end
end

-- Brainrot 1 — Bananita: um cacho de bananas em pé, todas olhando para você.
function kits.banana(ctx)
	local peel, tip = ctx.color, Color3.fromHex("#5B3A22")
	for index, spec in ipairs({ { 0, 0.55, 0, 1.25 }, { -1.15, 0.2, 62, 0.95 }, { 1.15, 0.2, -62, 1 }, { 0.25, -1.1, 175, 1.05 } }) do
		local b = cartoon(ctx, CFrame.new(spec[1], -0.25, spec[2]) * CFrame.Angles(0, math.rad(-spec[3] + ctx.rng:NextNumber(-8, 8)), 0), spec[4])
		-- Quatro gomos em arco, curvados para trás.
		for step, gomo in ipairs({ { 0.55, 0.1, 1.2, 1.0, 14 }, { 1.55, 0.2, 1.15, 1.1, 0 }, { 2.5, 0.08, 1.05, 0.96, -16 }, { 3.25, -0.24, 0.75, 0.66, -32 } }) do
			b.soft("Banana", { 0, gomo[1], gomo[2] }, { gomo[4], gomo[3], gomo[4] }, step % 2 == 0 and peel or peel:Lerp(WHITE, 0.1), CFrame.Angles(math.rad(gomo[5]), 0, 0), 0.2)
		end
		b.box("Cabo", { 0, 3.74, -0.56 }, { 0.3, 0.6, 0.3 }, tip, CFrame.Angles(math.rad(-40), 0, 0))
		if index <= 3 then
			b.look({ 0, 1.95, 0.74 }, 0.25, 0.46, index - 1 == 1 and 1 or index == 3 and -1 or 0)
			b.box("Boca", { 0, 1.42, 0.76 }, { 0.36, 0.09, 0.05 }, tip)
		end
	end
end

-- Brainrot 2 — Auralita: cristal de óculos escuros, com a aura girando em volta.
function kits.auraglow(ctx)
	local color, dark = ctx.color, Color3.fromHex("#17141F")
	for index, spec in ipairs({ { 0, 0, 4.2, 1.5, 0 }, { 1.25, 0.1, 2.6, 0.9, -16 }, { -1.25, 0.2, 2.9, 0.95, 15 }, { 0.2, -1.2, 3.1, 1, 0 } }) do
		local b = cartoon(ctx, CFrame.new(spec[1], -0.3, spec[2]) * CFrame.Angles(0, 0, math.rad(spec[5])))
		local tall, wide = spec[3], spec[4]
		for turn = 0, 1 do
			b.box("Cristal", { 0, tall / 2, 0 }, { wide, tall - turn * 0.1, wide }, turn == 0 and color or color:Lerp(WHITE, 0.25), CFrame.Angles(0, math.rad(45 * turn), 0), GLASS, { transparency = 0.08 }).Reflectance = 0.2
		end
		b.box("Ponta", { 0, tall, 0 }, { wide * 0.72, wide * 0.72, wide * 0.72 }, color:Lerp(WHITE, 0.4), ON_VERTEX, GLASS)
		if index == 1 then
			-- Óculos escuros em degraus de pixel e um meio sorriso.
			b.box("Oculos", { 0, 2.95, 1.1 }, { 2.3, 0.2, 0.12 }, dark)
			for _, side in ipairs({ -1, 1 }) do
				b.box("Oculos", { side * 0.52, 2.66, 1.1 }, { 0.86, 0.42, 0.12 }, dark)
				b.box("Oculos", { side * 0.52, 2.4, 1.1 }, { 0.56, 0.2, 0.12 }, dark)
				b.box("Reflexo", { side * 0.52 - 0.2, 2.76, 1.17 }, { 0.2, 0.16, 0.04 }, WHITE)
			end
			b.box("Boca", { 0.1, 1.86, 1.1 }, { 0.62, 0.12, 0.08 }, dark, CFrame.Angles(0, 0, math.rad(10)))
		end
	end
	for index = 0, 9 do -- aura: anel de placas acesas em volta da ponta
		local frame = ctx.top * CFrame.new(0, 4.7, 0) * CFrame.Angles(math.rad(10), math.rad(index * 36), 0) * CFrame.new(0, 0, 1.35)
		local plate = ctx.add(frame, Vector3.new(0.62, 0.16, 0.16), Color3.fromHex("#FFF0A8"), NEON)
		if index % 2 == 0 then ctx.pulse(plate, 0, 0.5, 2.4, index) end
	end
end

-- Brainrot 3 — Sessentassetita: o próprio 67 brotando da pedra.
function kits.sixseven(ctx)
	local gold, ink = Color3.fromHex("#FFC93C"), Color3.fromHex("#1B1A20")
	for index, side in ipairs({ -1, 1 }) do
		local b = cartoon(ctx, CFrame.new(side * 1.5, -0.5, 0.2) * CFrame.Angles(0, 0, math.rad(side * -7)), 4.6)
		Characters.digit(b, index == 1 and 6 or 7, 0, 0.26, index == 1 and gold or ctx.color, ink)
		b.look({ 0, index == 1 and 0.36 or 0.88, 0.16 }, 0.11, 0.21, -side)
	end
	for index = 1, 4 do -- moedas de cristal em volta
		local at = spot(ctx.top, ctx.rng, 2.3, 2.6, index, 4)
		local size = ctx.rng:NextNumber(0.5, 0.8)
		local gem = ctx.add(at * ON_VERTEX, Vector3.new(size, size, size), index % 2 == 0 and gold or ctx.color, GLASS)
		if index == 1 then ctx.focus = gem end
	end
end

-- Lanchônia 1 — Queijita: fatia de queijo suíço suando.
function kits.cheese(ctx)
	local cheese, rind, hole = ctx.color, Color3.fromHex("#F08A1E"), Color3.fromHex("#D98A12")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(-4)))
	b.soft("Queijo", { 0, 1.5, 0 }, { 3.4, 2.7, 2.0 }, cheese, nil, 0.26)
	b.soft("Casca", { 0, 2.9, -0.04 }, { 3.5, 0.34, 2.1 }, rind, nil, 0.1)
	for _, spec in ipairs({ { -1.2, 2.3, 0.5 }, { 1.24, 0.7, 0.66 }, { 1.3, 2.2, 0.36 }, { -1.1, 0.6, 0.42 }, { 0.5, 0.42, 0.32 } }) do
		b.oval("Furo", { spec[1], spec[2], 0.98 }, { spec[3], spec[3], 0.16 }, hole)
	end
	for _, spec in ipairs({ { -1.74, 1.9, 0.2, 0.6 }, { 1.74, 1.4, -0.3, 0.7 } }) do b.oval("Furo", { spec[1], spec[2], spec[3] }, { 0.14, spec[4], spec[4] }, hole) end
	b.look({ 0, 1.86, 1.02 }, 0.46, 0.86, 0)
	smile(b, 1.06, 1.06, 0.6)
	-- Queijo derretido escorrendo e uma lasca ao lado.
	for index, spec in ipairs({ { -1.3, 0.6 }, { -0.7, 0.36 }, { 0.8, 0.5 }, { 1.4, 0.3 } }) do b.soft("Fio", { spec[1], 2.7 - spec[2] / 2, 1.02 }, { 0.34, spec[2], 0.2 }, index % 2 == 0 and cheese or cheese:Lerp(WHITE, 0.3), nil, 0.05) end
	local chunk = cartoon(ctx, CFrame.new(2.1, -0.1, 1.2) * CFrame.Angles(0, math.rad(34), math.rad(12)))
	chunk.soft("Lasca", { 0, 0.5, 0 }, { 1.1, 0.9, 0.9 }, cheese:Lerp(WHITE, 0.15), nil, 0.12)
	chunk.oval("Furo", { 0.1, 0.5, 0.45 }, { 0.36, 0.36, 0.1 }, hole)
end

-- Lanchônia 2 — Ketchupita: frasco espremido, poça e batatinhas.
function kits.ketchup(ctx)
	local red, dark, white = ctx.color, Color3.fromHex("#A81F1A"), Color3.fromHex("#FFF6E6")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(5)))
	b.rod("Frasco", { 0, 1.2, 0 }, 2.5, 2.1, red)
	b.rod("Frasco", { 0, 2.62, 0 }, 0.36, 1.76, red)
	b.rod("Frasco", { 0, 2.9, 0 }, 0.26, 1.26, dark)
	b.rod("Tampa", { 0, 3.3, 0 }, 0.6, 1.0, white)
	b.rod("Tampa", { 0, 3.76, 0 }, 0.4, 0.62, white)
	b.rod("Bico", { 0, 4.2, 0 }, 0.6, 0.32, white)
	b.oval("Gota", { 0.06, 4.6, 0 }, { 0.36, 0.5, 0.36 }, red:Lerp(WHITE, 0.15))
	b.rod("Rotulo", { 0, 0.62, 0 }, 0.86, 2.16, white)
	b.oval("Tomate", { 0, 0.62, 1.06 }, { 0.6, 0.54, 0.16 }, red)
	b.box("Tomate", { 0, 0.92, 1.1 }, { 0.36, 0.12, 0.1 }, Color3.fromHex("#5BA83A"))
	b.look({ 0, 1.98, 0.98 }, 0.42, 0.76, 0)
	smile(b, 1.3, 1.06, 0.42, "oh")
	for index, spec in ipairs({ { -1.6, 0.9, 1.7 }, { 1.5, 1.3, 1.3 }, { 0.2, 1.9, 1.2 } }) do
		local pool = cartoon(ctx, CFrame.new(spec[1], 0, spec[2]))
		pool.rod("Poca", { 0, 0.06, 0 }, 0.16 + index * 0.02, spec[3], red)
		pool.box("Batata", { 0.1, 0.5, 0 }, { 0.3, 1.2, 0.3 }, Color3.fromHex("#FFD25A"), CFrame.Angles(math.rad(20 * index), 0, math.rad(30 - index * 26)))
	end
end

-- Lanchônia 3 — Bacônio: tiras onduladas em pé, crocantes nas pontas.
function kits.bacon(ctx)
	local meat, fat = ctx.color, Color3.fromHex("#FFE3C4")
	for strip, spec in ipairs({ { 0, 0.35, 1, 0 }, { -1.35, -0.2, 0.84, 14 }, { 1.35, -0.25, 0.9, -13 } }) do
		local b = cartoon(ctx, CFrame.new(spec[1], -0.3, spec[2]) * CFrame.Angles(0, 0, math.rad(spec[4])), spec[3])
		for step = 0, 6 do
			local lean, y = step % 2 == 0 and 15 or -15, 0.4 + step * 0.72
			local turn = CFrame.Angles(math.rad(lean), 0, 0)
			b.box("Bacon", { 0, y, 0 }, { 1.7, 0.84, 0.36 }, step == 6 and meat:Lerp(Color3.new(), 0.3) or meat, turn)
			b.box("Gordura", { -0.42, y, 0.03 }, { 0.26, 0.82, 0.38 }, fat, turn)
			b.box("Gordura", { 0.5, y, 0.03 }, { 0.16, 0.82, 0.38 }, fat, turn)
			b.box("Borda", { 0.9, y, 0 }, { 0.16, 0.84, 0.4 }, meat:Lerp(Color3.new(), 0.35), turn)
			b.box("Borda", { -0.9, y, 0 }, { 0.16, 0.84, 0.4 }, meat:Lerp(Color3.new(), 0.35), turn)
		end
		if strip == 1 then
			b.look({ 0, 3.0, 0.4 }, 0.44, 0.8, 0)
			smile(b, 2.26, 0.44, 0.5)
		end
	end
end

-- Banhônia 1 — Sabonita: sabonete escorregadio cercado de bolhas.
local function bubbles(ctx, list)
	for _, spec in ipairs(list) do
		local ball = ctx.add(ctx.top * CFrame.new(spec[1], spec[2], spec[3]), Vector3.new(spec[4], spec[4], spec[4]), Color3.fromHex("#BFF1FB"), GLASS, BALL, 0.5)
		ball.Reflectance = 0.2
	end
end
local function suds(ctx, list)
	local b = cartoon(ctx, CFrame.new())
	for index, spec in ipairs(list) do b.oval("Espuma", { spec[1], spec[2], spec[3] }, { spec[4], spec[4] * 0.8, spec[4] }, index % 3 == 0 and Color3.fromHex("#DDF4FB") or Color3.fromHex("#F8FDFF")) end
end
function kits.soap(ctx)
	local tone = ctx.color
	local b = cartoon(ctx, CFrame.new(0, 0.1, 0) * CFrame.Angles(math.rad(-8), 0, math.rad(-7)))
	b.soft("Sabonete", { 0, 1.5, 0 }, { 3.6, 2.4, 1.5 }, tone, nil, 0.42)
	b.soft("Sabonete", { 0, 1.5, 0 }, { 3.0, 1.9, 1.62 }, tone:Lerp(WHITE, 0.25), nil, 0.34)
	b.look({ 0, 1.78, 0.84 }, 0.46, 0.84, 0)
	smile(b, 1.02, 0.88, 0.5)
	for _, side in ipairs({ -1, 1 }) do b.oval("Bochecha", { side * 1.0, 1.24, 0.84 }, { 0.42, 0.26, 0.1 }, Color3.fromHex("#E56A9E")) end
	suds(ctx, { { -1.5, 0.3, 0.9, 1.3 }, { -0.6, 0.2, 1.3, 1.0 }, { 0.5, 0.25, 1.2, 1.2 }, { 1.5, 0.35, 0.8, 1.4 }, { 1.2, 2.9, 0.1, 0.9 }, { 0.6, 3.1, 0.2, 0.7 } })
	bubbles(ctx, { { -1.7, 3.3, 0.3, 0.8 }, { -1.1, 4.1, 0, 0.5 }, { 2.0, 3.7, 0.3, 0.6 } })
end

-- Banhônia 2 — Espumita: monte de espuma com cara de quem não quer sair do banho.
function kits.suds(ctx)
	local b = cartoon(ctx, CFrame.new())
	for index, spec in ipairs({ { 0, 1.3, 0, 3.3 }, { 0, 2.7, -0.1, 2.3 }, { 0.2, 3.8, -0.1, 1.4 }, { 0.42, 4.5, -0.1, 0.8 }, { -1.5, 0.7, 0.4, 1.9 }, { 1.5, 0.7, 0.4, 2 }, { -0.7, 0.5, 1.4, 1.5 }, { 0.8, 0.5, 1.4, 1.6 }, { -1.1, 2.2, 0.4, 1.2 }, { 1.2, 2.3, 0.3, 1.2 } }) do
		b.oval("Espuma", { spec[1], spec[2], spec[3] }, { spec[4], spec[4] * 0.88, spec[4] * 0.92 }, index % 3 == 0 and ctx.color or ctx.color:Lerp(WHITE, 0.7))
	end
	b.look({ 0, 2.3, 1.2 }, 0.46, 0.86, 0)
	smile(b, 1.5, 1.56, 0.44, "oh")
	-- Patinho náufrago no alto.
	b.oval("Pato", { 0.5, 5.05, -0.1 }, { 0.8, 0.56, 1.0 }, Color3.fromHex("#FFD028"))
	b.oval("Pato", { 0.5, 5.46, 0.2 }, { 0.54, 0.52, 0.52 }, Color3.fromHex("#FFD028"))
	b.box("Pato", { 0.5, 5.4, 0.52 }, { 0.28, 0.12, 0.24 }, Color3.fromHex("#FF8A2B"))
	bubbles(ctx, { { -1.8, 3.2, 0.5, 0.7 }, { 1.9, 3.5, 0.4, 0.9 }, { -1.3, 4.2, 0, 0.4 } })
end

-- Banhônia 3 — Patolita: pato de borracha maciço, tão pesado que afundou a pedra.
function kits.ducky(ctx)
	local tone, deep = ctx.color, Color3.fromHex("#F2A90F")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0))
	b.oval("Pato", { 0, 1.1, -0.2 }, { 3.7, 2.4, 3.3 }, tone).Reflectance = 0.12
	for _, side in ipairs({ -1, 1 }) do b.oval("Asa", { side * 1.6, 1.3, -0.4 }, { 0.8, 1.2, 2.0 }, deep, CFrame.Angles(math.rad(-16), 0, math.rad(side * -14))) end
	b.oval("Pato", { 0, 3.2, 0.36 }, { 2.4, 2.3, 2.2 }, tone).Reflectance = 0.12
	b.soft("Bico", { 0, 2.86, 1.62 }, { 1.2, 0.26, 0.8 }, Color3.fromHex("#FF8A2B"), CFrame.Angles(math.rad(-10), 0, 0), 0.08)
	b.soft("Bico", { 0, 2.6, 1.5 }, { 0.92, 0.2, 0.6 }, Color3.fromHex("#E06A1C"), CFrame.Angles(math.rad(8), 0, 0), 0.06)
	b.look({ 0, 3.5, 1.3 }, 0.5, 0.8, 0)
	-- Coroa: é o minério mais caro do banheiro.
	b.rod("Coroa", { 0, 4.34, 0.2 }, 0.26, 1.0, Color3.fromHex("#FFF0A8"), nil, METAL)
	for index = 0, 4 do
		local at = CFrame.Angles(0, math.rad(index * 72), 0) * Vector3.new(0, 0, 0.44)
		b.box("Coroa", { at.X, 4.6, at.Z + 0.2 }, { 0.3, 0.3, 0.1 }, Color3.fromHex("#FFF0A8"), CFrame.Angles(0, math.rad(index * 72), 0) * CFrame.Angles(0, 0, math.rad(45)), METAL)
	end
	suds(ctx, { { -1.9, 0.3, 1.0, 1.1 }, { 1.9, 0.3, 1.0, 1.2 }, { -0.9, 0.2, 1.7, 0.9 }, { 0.9, 0.2, 1.7, 1.0 } })
	ctx.focus = ctx.add(ctx.top * CFrame.new(0, 4.5, 0.2), Vector3.new(0.3, 0.3, 0.3), Color3.fromHex("#E2352E"), GLASS)
end

-- Recreio 1 — Borrachita: borracha de duas cores com capa de papel e farelos.
function kits.eraser(ctx)
	local pink, blue, paper = ctx.color, Color3.fromHex("#4F8FE8"), Color3.fromHex("#FBF7EA")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(9)))
	b.soft("Borracha", { 0, 2.9, 0 }, { 2.4, 1.9, 1.5 }, pink, nil, 0.3)
	b.soft("Borracha", { 0, 0.5, 0 }, { 2.4, 1.0, 1.5 }, blue, nil, 0.16)
	b.box("Capa", { 0, 1.36, 0 }, { 2.5, 1.3, 1.6 }, paper)
	b.box("Capa", { 0, 1.8, 0 }, { 2.52, 0.18, 1.62 }, blue)
	b.box("Capa", { 0, 0.92, 0 }, { 2.52, 0.18, 1.62 }, Color3.fromHex("#E2352E"))
	b.stroke("Letra", { { -0.7, 1.2 }, { -0.4, 1.52 }, { -0.1, 1.2 }, { 0.2, 1.52 }, { 0.5, 1.2 }, { 0.74, 1.46 } }, 0.82, 0.12, 0.06, blue)
	b.look({ 0, 3.0, 0.78 }, 0.46, 0.82, 0)
	smile(b, 2.3, 0.82, 0.44, "sad")
	for index = 1, 7 do -- farelo de borracha
		local at = spot(ctx.top, ctx.rng, 1.9, 2.7, index, 7)
		ctx.add(at * CFrame.new(0, 0.12, 0) * wobble(ctx.rng, 40), Vector3.new(0.7, 0.2, 0.22), index % 2 == 0 and pink or pink:Lerp(blue, 0.5), SMOOTH)
	end
end

-- Recreio 2 — Gizita: caixa de giz colorido; o branco é o líder.
function kits.chalk(ctx)
	for index, spec in ipairs({ { 0, 0.3, 4.3, 1.5, 0, "#FAFAF4" }, { -1.3, -0.2, 3.2, 1.0, 13, "#FF9FB6" }, { 1.3, -0.1, 3.5, 1.05, -12, "#FFE27A" }, { 0.75, -1.2, 3.0, 0.95, -4, "#8FD3F5" }, { -0.8, -1.2, 2.6, 0.95, 5, "#A6E08C" } }) do
		local b = cartoon(ctx, CFrame.new(spec[1], -0.3, spec[2]) * CFrame.Angles(0, 0, math.rad(spec[5])))
		local tone = Color3.fromHex(spec[6])
		b.rod("Giz", { 0, spec[3] / 2, 0 }, spec[3], spec[4], tone, nil, Enum.Material.Plaster)
		b.rod("Giz", { 0, spec[3] + 0.1, 0 }, 0.24, spec[4] * 0.8, tone:Lerp(WHITE, 0.4), nil, Enum.Material.Plaster)
		b.rod("Papel", { 0, 0.7, 0 }, 1.0, spec[4] + 0.1, index == 1 and Color3.fromHex("#2F6B4F") or tone:Lerp(Color3.new(), 0.3))
		if index == 1 then
			b.look({ 0, 3.0, 0.66 }, 0.38, 0.72, 0)
			smile(b, 2.34, 0.74, 0.4)
			b.box("Rabisco", { 0, 0.72, 0.8 }, { 0.7, 0.1, 0.06 }, WHITE, CFrame.Angles(0, 0, math.rad(12)))
		end
	end
	for index = 1, 4 do
		local at = spot(ctx.top, ctx.rng, 2.1, 2.6, index, 4)
		ctx.add(at * CFrame.new(0, 0.14, 0) * CFrame.Angles(0, ctx.rng:NextNumber(0, 3), 0), Vector3.new(0.9, 0.34, 0.34), Color3.fromHex(({ "#FF9FB6", "#FAFAF4", "#8FD3F5", "#FFE27A" })[index]), Enum.Material.Plaster, CYLINDER)
	end
end

-- Recreio 3 — Notadezita: um 10 vermelho brotando da prova, com estrelinhas.
function kits.grade(ctx)
	local red, ink, gold = ctx.color, Color3.fromHex("#6E1414"), Color3.fromHex("#FFC93C")
	local sheet = cartoon(ctx, CFrame.new(0, -0.3, -0.8) * CFrame.Angles(math.rad(-10), 0, math.rad(-4)))
	sheet.box("Folha", { 0, 2.3, 0 }, { 4.2, 4.8, 0.16 }, Color3.fromHex("#FDFBF2"))
	for index = 0, 6 do sheet.box("Pauta", { 0, 0.7 + index * 0.6, 0.09 }, { 4.1, 0.07, 0.04 }, Color3.fromHex("#9CC3EA")) end
	sheet.box("Margem", { -1.6, 2.3, 0.1 }, { 0.08, 4.7, 0.05 }, Color3.fromHex("#F08A8A"))
	local one = cartoon(ctx, CFrame.new(-1.15, -0.3, 0.3) * CFrame.Angles(0, 0, math.rad(6)), 4.4)
	local zero = cartoon(ctx, CFrame.new(0.95, -0.3, 0.3) * CFrame.Angles(0, 0, math.rad(-6)), 4.4)
	local ONE = { { -0.16, 0.7 }, { 0.02, 0.88 }, { 0.02, 0.5 }, { 0.02, 0.08 } }
	local ZERO = {}
	for step = 0, 10 do local a = math.rad(step * 36) table.insert(ZERO, { math.cos(a) * 0.23, 0.48 + math.sin(a) * 0.38 }) end
	for _, layer in ipairs({ { 0.29, 0.16, ink }, { 0.2, 0.25, red } }) do
		one.stroke("Numero", ONE, 0, layer[1], layer[2], layer[3])
		zero.stroke("Numero", ZERO, 0, layer[1], layer[2], layer[3])
	end
	one.look({ 0.02, 0.62, 0.15 }, 0.095, 0.18, 1)
	zero.look({ 0, 0.78, 0.15 }, 0.12, 0.2, -1)
	zero.box("Boca", { 0, 0.16, 0.15 }, { 0.17, 0.04, 0.03 }, ink)
	for index, spec in ipairs({ { -2.0, 3.9, 0.4 }, { 2.1, 3.6, 0.3 }, { 0.1, 4.5, 0 } }) do
		for turn = 0, 1 do
			local star = ctx.add(ctx.top * CFrame.new(spec[1], spec[2], spec[3]) * CFrame.Angles(0, 0, math.rad(45 * turn + 12 * index)), Vector3.new(0.62, 0.62, 0.16 + turn * 0.03), gold, SMOOTH)
			ctx.focus = star
		end
	end
end

-- Pixelônia 1 — Moedita: pilha de fichas de fliperama com uma em pé, de cara séria.
local function token(b, name, p, width, thick, color, turn)
	b.rod(name, p, thick, width, color, turn, METAL)
	b.rod(name, p, thick * 1.12, width * 0.78, color:Lerp(Color3.fromHex("#C96F12"), 0.45), turn, METAL)
end
function kits.token(ctx)
	local gold = ctx.color
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0))
	for index, spec in ipairs({ { -1.2, 0.2, -0.7 }, { -1.1, 0.62, -0.62 }, { -1.26, 1.04, -0.74 }, { 1.3, 0.2, -0.6 }, { 1.2, 0.62, -0.7 }, { 0.2, 0.22, 1.3 } }) do
		token(b, "Ficha", { spec[1], spec[2], spec[3] }, 2.1, 0.4, index % 2 == 0 and gold:Lerp(WHITE, 0.25) or gold, CFrame.Angles(math.rad(index * 3 - 9), 0, math.rad(6 - index * 3)))
	end
	local big = cartoon(ctx, CFrame.new(0, -0.1, 0.2) * CFrame.Angles(math.rad(-6), 0, math.rad(-7)))
	token(big, "Fichona", { 0, 2.3, 0 }, 4.1, 0.7, gold, CFrame.Angles(math.rad(90), 0, 0))
	big.look({ 0, 2.66, 0.42 }, 0.52, 0.9, 0)
	smile(big, 1.72, 0.44, 0.6)
	for index = 0, 7 do -- serrilhado da borda
		local turn = math.rad(index * 45 + 22)
		big.box("Friso", { math.cos(turn) * 1.92, 2.3 + math.sin(turn) * 1.92, 0 }, { 0.26, 0.5, 0.78 }, gold:Lerp(WHITE, 0.4), CFrame.Angles(0, 0, turn), METAL)
	end
end

-- Pixelônia 2 — Pixelita: o cristal que nunca carregou em alta resolução.
function kits.pixels(ctx)
	local tones = { ctx.color, ctx.color:Lerp(WHITE, 0.45), ctx.color:Lerp(Color3.fromHex("#4B2FB8"), 0.5) }
	local b = cartoon(ctx, CFrame.new(0, -0.3, 0))
	local cube = 0.92
	for column, spec in ipairs({ { 0, 0, 5 }, { -1, 0, 3 }, { 1, 0, 4 }, { 0, -1, 4 }, { -1, -1, 2 }, { 1, -1, 3 }, { -2, 0, 1 }, { 2, 0, 2 }, { -1, 1, 1 }, { 1, 1, 1 } }) do
		local tall = spec[3] * cube
		b.box("Pixel", { spec[1] * cube, tall / 2, spec[2] * cube }, { cube * 0.99, tall, cube * 0.99 }, tones[column % 3 + 1])
		b.box("Pixel", { spec[1] * cube, tall - cube * 0.5, spec[2] * cube + 0.02 }, { cube, cube, cube }, tones[(column + 1) % 3 + 1])
	end
	-- Rosto quadrado, como tudo aqui.
	local ink = Color3.fromHex("#1B1A20")
	for _, side in ipairs({ -1, 1 }) do
		b.box("Branco", { side * 0.44, 3.1, 0.5 }, { 0.62, 0.76, 0.12 }, WHITE)
		b.box("Olho", { side * 0.44 + 0.08, 3.0, 0.56 }, { 0.34, 0.5, 0.1 }, ink)
		b.box("Brilho", { side * 0.44 - 0.02, 3.18, 0.61 }, { 0.16, 0.16, 0.06 }, WHITE)
	end
	b.box("Boca", { 0, 2.36, 0.5 }, { 0.52, 0.16, 0.08 }, ink)
	b.box("Boca", { 0.32, 2.52, 0.5 }, { 0.16, 0.16, 0.08 }, ink)
	-- Pixels que escaparam da imagem.
	for _, spec in ipairs({ { 1.7, 3.6, 0.2, 0.42 }, { 2.2, 4.3, 0, 0.3 }, { -1.6, 4.0, 0.1, 0.36 }, { -2.1, 3.0, 0.3, 0.26 } }) do
		ctx.add(ctx.top * CFrame.new(spec[1], spec[2], spec[3]), Vector3.new(spec[4], spec[4], spec[4]), tones[2], SMOOTH)
	end
end

-- Pixelônia 3 — Vidaextrita: coração de pixels; vale uma vida (de aluguel).
function kits.extralife(ctx)
	local red, deep, shine = ctx.color, ctx.color:Lerp(Color3.new(), 0.35), Color3.fromHex("#FFD3DB")
	local b = cartoon(ctx, CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(-4)))
	local cell = 0.66
	for row, spec in ipairs({ { { -2, 3 }, { 2, 3 } }, { { 0, 9 } }, { { 0, 9 } }, { { 0, 7 } }, { { 0, 5 } }, { { 0, 3 } }, { { 0, 1 } } }) do
		local y = 4.5 - row * cell + 0.3
		for _, run in ipairs(spec) do
			b.box("Coracao", { run[1] * cell, y, 0 }, { run[2] * cell * 0.92, cell, 1.5 }, red)
			b.box("Borda", { run[1] * cell, y, -0.1 }, { run[2] * cell * 0.92 + 0.34, cell + 0.02, 1.2 }, deep)
		end
	end
	b.box("Brilho", { -1.6, 3.8, 0.76 }, { 0.6, 0.6, 0.08 }, shine)
	b.box("Brilho", { -2.0, 3.2, 0.76 }, { 0.6, 0.6, 0.08 }, shine)
	b.look({ 0, 2.8, 0.8 }, 0.5, 0.9, 0)
	smile(b, 2.0, 0.8, 0.56)
	-- "+1" ao lado, em blocos.
	for index, spec in ipairs({ { 2.6, 4.3, 0.8, 0.24 }, { 2.6, 4.3, 0.24, 0.8 }, { 3.3, 4.3, 0.24, 0.9 } }) do
		local plus = ctx.add(ctx.top * CFrame.new(spec[1] - 0.3, spec[2] + 0.2, 0.1 + index * 0.01), Vector3.new(spec[3], spec[4], 0.24), Color3.fromHex("#8CE03A"), SMOOTH)
		if index == 1 then ctx.focus = plus end
	end
end

-- Pijâmia 1 — Travesseirita: pilha de travesseiros; o de cima já dormiu.
local FABRIC = Enum.Material.Fabric
function kits.pillows(ctx)
	local tones = { ctx.color, Color3.fromHex("#F29CB8"), Color3.fromHex("#B8C6FF"), Color3.fromHex("#FFE9A8") }
	for index, spec in ipairs({ { 0, 0.55, 0, 4.2, 1.2, 2.6, 4 }, { 0.1, 1.6, -0.1, 3.8, 1.1, 2.4, -9 }, { -0.1, 2.55, 0, 3.4, 1.0, 2.2, 8 } }) do
		local b = cartoon(ctx, CFrame.new(spec[1], spec[2] - 0.2, spec[3]) * CFrame.Angles(0, math.rad(spec[7]), math.rad(spec[7] * 0.3)))
		local tone = tones[index + 1]
		b.soft("Travesseiro", { 0, 0, 0 }, { spec[4], spec[5], spec[6] }, tone, nil, 0.36, FABRIC)
		b.box("Costura", { 0, 0, 0 }, { spec[4] + 0.12, 0.14, spec[6] + 0.12 }, tone:Lerp(Color3.new(), 0.18), nil, FABRIC)
	end
	local b = cartoon(ctx, CFrame.new(0, 2.6, 0.1) * CFrame.Angles(math.rad(-14), 0, math.rad(-5)))
	b.soft("Travesseiro", { 0, 1.25, 0 }, { 3.4, 2.4, 0.9 }, ctx.color, nil, 0.4, FABRIC)
	b.box("Costura", { 0, 1.25, 0 }, { 3.54, 2.54, 0.14 }, ctx.color:Lerp(Color3.fromHex("#6A56C8"), 0.3), nil, FABRIC)
	b.look({ 0, 1.5, 0.52 }, 0.48, 0.84, 0)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Palpebra", { side * 0.48, 1.8, 0.6 }, { 0.98, 0.6, 0.42 }, ctx.color:Lerp(Color3.fromHex("#6A56C8"), 0.25))
		b.oval("Bochecha", { side * 0.98, 1.0, 0.5 }, { 0.42, 0.26, 0.1 }, Color3.fromHex("#F47C8E"))
	end
	smile(b, 0.84, 0.54, 0.4, "oh")
	for index = 1, 4 do -- penas soltas
		local at = spot(ctx.top, ctx.rng, 2.1, 2.7, index, 4)
		ctx.add(at * CFrame.new(0, 0.1, 0) * wobble(ctx.rng, 30), Vector3.new(0.8, 0.1, 0.3), WHITE, FABRIC)
	end
end

-- Pijâmia 2 — Cobertita: cobertor dobrado que ninguém consegue dobrar de novo.
function kits.blanket(ctx)
	local blue, cream, pink = ctx.color, Color3.fromHex("#FBF6E6"), Color3.fromHex("#F29CB8")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0) * CFrame.Angles(0, math.rad(6), 0))
	for layer = 0, 3 do
		local y, tone = 0.45 + layer * 0.78, layer % 2 == 0 and blue or blue:Lerp(WHITE, 0.3)
		b.soft("Dobra", { layer % 2 == 0 and 0.06 or -0.06, y, 0 }, { 3.9 - layer * 0.1, 0.74, 2.5 }, tone, nil, 0.26, FABRIC)
		b.rod("Dobra", { 0, y, 1.2 }, 3.8 - layer * 0.1, 0.72, tone, CFrame.Angles(0, 0, math.rad(90)), FABRIC)
		for _, x in ipairs({ -1.2, 1.2 }) do b.box("Listra", { x, y, 0.2 }, { 0.3, 0.78, 2.72 }, layer % 2 == 0 and cream or pink, nil, FABRIC) end
	end
	-- Ponta do cobertor em pé, com a cara embrulhada.
	b.soft("Capuz", { 0, 4.1, -0.1 }, { 2.7, 2.3, 1.7 }, blue, nil, 0.5, FABRIC)
	b.soft("Capuz", { 0, 5.1, -0.24 }, { 1.3, 0.9, 1.0 }, blue:Lerp(WHITE, 0.3), CFrame.Angles(math.rad(-10), 0, math.rad(8)), 0.26, FABRIC)
	b.oval("Rosto", { 0, 4.0, 0.62 }, { 2.0, 1.7, 0.6 }, Color3.fromHex("#2E2A55"))
	b.look({ 0, 4.12, 0.86 }, 0.4, 0.74, 0)
	for step = 0, 6 do -- franja
		b.box("Franja", { -1.65 + step * 0.55, 0.06, 1.5 }, { 0.2, 0.56, 0.12 }, cream, CFrame.Angles(math.rad(-16), 0, 0), FABRIC)
	end
end

-- Pijâmia 3 — Sonhonita: um sonho sólido: lua de touca em cima de uma nuvem.
function kits.dream(ctx)
	local moon, cloud = ctx.color, Color3.fromHex("#F4F1FF")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0))
	for index, spec in ipairs({ { 0, 0.7, 0, 2.7 }, { -1.5, 0.55, 0.2, 2.0 }, { 1.5, 0.6, 0.2, 2.1 }, { -0.7, 0.5, 1.2, 1.6 }, { 0.8, 0.5, 1.2, 1.7 } }) do
		b.oval("Nuvem", { spec[1], spec[2], spec[3] }, { spec[4], spec[4] * 0.74, spec[4] * 0.9 }, index % 2 == 0 and cloud:Lerp(Color3.fromHex("#B8A8F0"), 0.4) or cloud)
	end
	-- Lua crescente: gomos em arco, com o rosto no meio.
	for step = 0, 8 do
		local turn = math.rad(-108 + step * 27)
		local size = 1.65 - math.abs(step - 4) ^ 1.5 * 0.155
		b.oval("Lua", { -0.6 + math.cos(turn) * 1.5 * -1 + 0.9, 3.4 + math.sin(turn) * 1.55, 0 }, { size, size, size * 0.86 }, step % 2 == 0 and moon or moon:Lerp(WHITE, 0.12))
	end
	b.look({ -1.0, 3.72, 0.7 }, 0.34, 0.68, 0)
	b.box("Boca", { -0.95, 3.0, 0.72 }, { 0.42, 0.12, 0.1 }, Color3.fromHex("#1B1A20"), CFrame.Angles(0, 0, math.rad(-8)))
	-- Touca de dormir e estrelas penduradas.
	b.rod("Touca", { 0.1, 5.0, 0 }, 0.3, 1.3, WHITE, CFrame.Angles(0, 0, math.rad(-24)), FABRIC)
	b.rod("Touca", { 0.26, 5.34, 0 }, 0.5, 1.0, Color3.fromHex("#6A56C8"), CFrame.Angles(0, 0, math.rad(-34)), FABRIC)
	b.rod("Touca", { 0.62, 5.64, 0 }, 0.5, 0.62, Color3.fromHex("#8A78E0"), CFrame.Angles(0, 0, math.rad(-60)), FABRIC)
	b.oval("Pompom", { 1.02, 5.62, 0 }, { 0.5, 0.5, 0.5 }, WHITE, nil, FABRIC)
	for index, spec in ipairs({ { 1.2, 3.6, 0.3, 0.8 }, { 2.0, 4.6, 0, 0.56 }, { -2.3, 5.0, 0, 0.6 } }) do
		for turn = 0, 1 do
			local star = ctx.add(ctx.top * CFrame.new(spec[1], spec[2], spec[3]) * CFrame.Angles(0, 0, math.rad(45 * turn + 14 * index)), Vector3.new(spec[4], spec[4], 0.2 + turn * 0.03), Color3.fromHex("#FFF3C4"), SMOOTH)
			if index == 1 then ctx.focus = star end
		end
	end
end

-- Festolândia 1 — Confetita: canhão de confete que disparou sozinho.
local PARTY = { "#F0443E", "#FFC93C", "#35C2B0", "#FF7BB8", "#4F86F0" }
function kits.confetti(ctx)
	local b = cartoon(ctx, CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0, math.rad(-8)))
	for step = 0, 5 do
		b.rod("Canhao", { 0, 0.35 + step * 0.62, 0 }, 0.64, 1.3 + step * 0.36, step % 2 == 0 and ctx.color or Color3.fromHex("#FFF6E6"))
	end
	b.rod("Boca", { 0, 3.86, 0 }, 0.26, 3.3, Color3.fromHex("#FFC93C"), nil, METAL)
	b.rod("Boca", { 0, 3.98, 0 }, 0.08, 2.7, Color3.fromHex("#2B2F36"))
	b.look({ 0, 2.6, 1.32 }, 0.46, 0.84, 0)
	smile(b, 1.86, 1.2, 0.5, "oh")
	for index = 1, 14 do
		local turn, reach = index * 2.4, 0.4 + index % 5 * 0.42
		ctx.add(ctx.top * CFrame.new(0.5 + math.cos(turn) * reach, 4.0 + index % 6 * 0.36, math.sin(turn) * reach * 0.8) * wobble(ctx.rng, 80),
			Vector3.new(0.5, 0.08, 0.26), Color3.fromHex(PARTY[index % 5 + 1]), SMOOTH)
	end
	for index, spec in ipairs({ { 1.3, 4.4, 30 }, { -0.7, 4.6, -24 } }) do -- serpentinas
		local curl = cartoon(ctx, CFrame.new(spec[1], spec[2], 0.2) * CFrame.Angles(0, 0, math.rad(spec[3])))
		curl.stroke("Serpentina", { { 0, 0 }, { 0.4, 0.4 }, { 0, 0.8 }, { 0.4, 1.2 }, { 0, 1.6 } }, 0, 0.16, 0.2, Color3.fromHex(PARTY[index * 2]))
	end
end

-- Festolândia 2 — Balonita: três bexigas maciças presas na pedra (não estouram).
function kits.balloons(ctx)
	for index, spec in ipairs({ { 0, 0.5, 3.0, 1.12, 0, ctx.color }, { -1.55, -0.3, 2.2, 0.82, 14, Color3.fromHex("#4F86F0") }, { 1.55, -0.3, 2.5, 0.86, -14, Color3.fromHex("#FFC93C") } }) do
		local b = cartoon(ctx, CFrame.new(spec[1] * 0.7, -0.2, spec[2]) * CFrame.Angles(0, 0, math.rad(spec[5])))
		local s, y, tone = spec[4], spec[3], spec[6]
		b.rod("Barbante", { 0, (y - 1.2 * s) / 2, 0 }, y - 1.2 * s, 0.1, WHITE)
		b.oval("Bexiga", { 0, y + 0.3 * s, 0 }, { 2.4 * s, 2.7 * s, 2.3 * s }, tone).Reflectance = 0.14
		b.oval("Bexiga", { 0, y - 0.6 * s, 0 }, { 1.5 * s, 1.5 * s, 1.5 * s }, tone)
		b.box("No", { 0, y - 1.36 * s, 0 }, { 0.36 * s, 0.36 * s, 0.3 * s }, tone:Lerp(Color3.new(), 0.25), CFrame.Angles(0, 0, math.rad(45)))
		b.oval("Reflexo", { -0.62 * s, y + 1.0 * s, 0.76 * s }, { 0.4 * s, 0.6 * s, 0.2 * s }, WHITE, CFrame.Angles(0, 0, math.rad(-24)))
		if index == 1 then
			b.look({ 0, y + 0.5, 1.22 }, 0.46, 0.86, 0)
			smile(b, y - 0.24, 1.16, 0.56)
		end
	end
	local weight = cartoon(ctx, CFrame.new(0, -0.1, 0.6)) -- peso de festa que segura tudo
	weight.soft("Peso", { 0, 0.4, 0 }, { 1.5, 0.9, 1.2 }, Color3.fromHex("#FF7BB8"), nil, 0.14)
	weight.box("Fita", { 0, 0.4, 0 }, { 0.3, 0.94, 1.24 }, WHITE)
end

-- Festolândia 3 — Brigadeirita: brigadeiro de três toneladas; o granulado é minério puro.
function kits.brigadeiro(ctx)
	local choco, paper = ctx.color, Color3.fromHex("#FFC93C")
	local b = cartoon(ctx, CFrame.new(0, -0.2, 0))
	for index = 0, 9 do -- forminha de papel plissada
		local turn = CFrame.Angles(0, math.rad(index * 36), 0)
		local at = turn * Vector3.new(0, 0, 1.62)
		b.box("Forminha", { at.X, 0.72, at.Z }, { 1.12, 1.5, 0.16 }, index % 2 == 0 and paper or paper:Lerp(WHITE, 0.4), turn * CFrame.Angles(math.rad(14), 0, 0))
	end
	b.oval("Brigadeiro", { 0, 2.3, 0 }, { 3.7, 3.5, 3.6 }, choco)
	b.oval("Brigadeiro", { 0, 3.3, 0 }, { 2.4, 1.9, 2.4 }, choco:Lerp(WHITE, 0.06))
	b.look({ 0, 2.75, 1.66 }, 0.5, 0.94, 0)
	smile(b, 1.9, 1.76, 0.6)
	for index = 1, 15 do -- granulado
		local turn, up = index * 2.399, 1 - index / 15 * 1.15
		local flat = math.sqrt(math.max(0, 1 - up * up))
		local x, z = math.cos(turn) * flat, math.sin(turn) * flat
		if not (z > 0.6 and up < 0.62) then
			local tone = Color3.fromHex(({ "#4A2412", "#F0443E", "#FFC93C", "#FFF6E6", "#35C2B0" })[index % 5 + 1])
			b.box("Granulado", { x * 1.86, 2.34 + up * 1.86, z * 1.8 }, { 0.6, 0.18, 0.18 }, tone, CFrame.Angles(index, index * 1.7, 0))
		end
	end
	-- Coroa: o último da mesa.
	b.rod("Coroa", { 0, 4.3, 0 }, 0.3, 1.2, paper, nil, METAL)
	for index = 0, 4 do
		local turn = CFrame.Angles(0, math.rad(index * 72), 0)
		local at = turn * Vector3.new(0, 0, 0.52)
		b.box("Coroa", { at.X, 4.6, at.Z }, { 0.36, 0.36, 0.12 }, paper, turn * CFrame.Angles(0, 0, math.rad(45)), METAL)
	end
	ctx.focus = ctx.add(ctx.top * CFrame.new(0, 4.5, 0), Vector3.new(0.4, 0.4, 0.4), Color3.fromHex("#E2352E"), GLASS)
end

-- Coração do depósito: ocupa o lugar da amostra do servidor (uma caixa simples),
-- que fica invisível só neste cliente e continua recebendo o clique. Minério de
-- vidro/gelo vira um feixe de cristais facetados; os outros, um bloco bruto rachado.
local FACETED = { [GLASS] = true, [Enum.Material.Ice] = true, [Enum.Material.Glacier] = true }
local function heart(top, rng, add, look)
	local tone, material = look.Color, look.Material
	if FACETED[material] then
		local tall = rng:NextNumber(4.4, 5.2)
		for index, spec in ipairs({ { 0, 0, 1, 1.35 }, { 0.75, 0.35, 0.68, 1.05 }, { -0.7, 0.45, 0.78, 1.1 }, { 0.05, -0.85, 0.52, 0.95 } }) do
			local height, width = tall * spec[3], spec[4]
			local lean = CFrame.Angles(math.rad(spec[2] * 16 + rng:NextNumber(-3, 3)), 0, math.rad(-spec[1] * 17 + rng:NextNumber(-3, 3)))
			local frame = top * CFrame.new(spec[1], -0.3, spec[2]) * lean * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
			local shade = tone:Lerp(WHITE, index == 1 and 0.12 or rng:NextNumber(0, 0.2))
			-- Duas caixas a 45° = prisma de oito faces; a ponta afina em dois degraus.
			for turn = 0, 1 do
				local prism = add(frame * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.rad(45 * turn), 0),
					Vector3.new(width, height - turn * 0.12, width), turn == 0 and shade or shade:Lerp(Color3.new(0, 0, 0), 0.12),
					material, nil, turn == 0 and look.Transparency or 0)
				prism.Reflectance = 0.15
			end
			add(frame * CFrame.new(0, height + width * 0.12, 0) * CFrame.Angles(0, math.rad(22), 0),
				Vector3.new(width * 0.8, width * 0.5, width * 0.8), shade:Lerp(WHITE, 0.15), material)
			add(frame * CFrame.new(0, height + width * 0.36, 0) * ON_VERTEX, Vector3.new(width, width, width) * 0.5,
				shade:Lerp(WHITE, 0.3), material)
		end
		return
	end
	-- Bloco bruto: um matacão alto e lascas encostadas, cada uma com seu giro.
	for index, spec in ipairs({ { 0, 1.2, 0, 2.3, 3.2, 2 }, { 0.95, 0.7, 0.5, 1.7, 2.1, 1.6 }, { -1, 0.75, 0.3, 1.6, 2.3, 1.7 },
		{ 0.1, 0.5, -1.05, 1.9, 1.5, 1.3 }, { 0.25, 2.7, 0.1, 1.4, 1.5, 1.3 }, { -0.75, 2, -0.35, 1.1, 1.4, 1.1 } }) do
		local frame = top * CFrame.new(spec[1], spec[2], spec[3]) * CFrame.Angles(0, rng:NextNumber(0, 3.1), 0) * wobble(rng, 26)
		local shade = tone:Lerp(index % 2 == 0 and Color3.new(0, 0, 0) or WHITE, rng:NextNumber(0.03, 0.2))
		local block = add(frame, Vector3.new(spec[4], spec[5], spec[6]), shade, material)
		block.Reflectance = look.Reflectance
	end
end

local function build(base, oreType)
	if decor[base] then return end
	local ore = Config.Ores[oreType]
	if not ore then return end
	local style = ArtStyle.Ore[oreType] or FALLBACK_STYLE
	local kit = kits[style.Kit] or kits.crystal
	local planetRock = (ore.Planet and PLANET_ROCK[ore.Planet]) or DEFAULT_ROCK
	local color = Color3.fromHex(ore.Color or "#FFFFFF")
	local rng = Random.new(seedOf(base:GetFullName()))
	local entry = { parts = {} }
	-- Peças de rocha (pedregulhos, veios e cascalho) só tremem; o minério renasce.
	local addingRock = false
	local function add(cframe, size, partColor, material, shape, transparency)
		local part = piece(cframe, size, partColor, material, shape, transparency)
		table.insert(entry.parts, { part = part, cframe = cframe, size = size, color = partColor, rock = addingRock })
		return part
	end

	-- A base vira rocha do planeta com um leve reflexo da cor do minério (só local).
	base.Material = planetRock.Material
	base.Color = planetRock.Color:Lerp(color, 0.06)

	local half = base.Size / 2
	local top = base.CFrame * CFrame.new(0, half.Y, 0)
	local floor = base.CFrame * CFrame.new(0, -half.Y + 0.08, 0)
	entry.floor = floor
	entry.color = color
	entry.top = top
	entry.rockColor = planetRock.Color

	-- Pedregulhos facetados nos cantos quebram a silhueta de caixa da base; três
	-- deles com um veio do minério. Só em Vulkar dois veios são lava acesa.
	addingRock = true
	local rockColor = planetRock.Color
	local veinMaterial = style.Material
	if veinMaterial == NEON then veinMaterial = GLASS end
	local skipVein = rng:NextInteger(1, 4)
	local lit = 0
	for index, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local size = rng:NextNumber(2.0, 3.1)
		local box = Vector3.new(size * rng:NextNumber(0.9, 1.15), size * rng:NextNumber(0.55, 0.85), size * rng:NextNumber(0.75, 1))
		local at = base.CFrame * CFrame.new(corner[1] * (half.X - rng:NextNumber(0.4, 0.8)), -half.Y + box.Y * 0.32,
			corner[2] * (half.Z - rng:NextNumber(0.3, 0.7)))
			* CFrame.Angles(0, rng:NextNumber(0, 3.1), 0) * wobble(rng, 22)
		add(at, box, rockColor:Lerp(WHITE, rng:NextNumber(0, 0.07)):Lerp(color, rng:NextNumber(0.02, 0.06)),
			planetRock.Material)
		if index ~= skipVein then
			local lava = planetRock.LavaVeins and lit < 2
			if lava then lit += 1 end
			local vein = add(at * CFrame.new(rng:NextNumber(-0.3, 0.3), box.Y / 2 - 0.02, rng:NextNumber(-0.3, 0.3))
				* CFrame.Angles(0, rng:NextNumber(0, 3.1), 0),
				Vector3.new(rng:NextNumber(0.1, 0.22), 0.08, box.Z * rng:NextNumber(0.35, 0.65)),
				lava and planetRock.Lava or color:Lerp(rockColor, 0.2), lava and NEON or veinMaterial)
			if not lava then vein.Reflectance = 0.15 end
		end
	end

	-- Pedregulhos/neve ao redor (meio afundados no chão, cada um de um jeito).
	for index = 1, 3 do
		local angle = (index - 1) / 3 * math.pi * 2 + rng:NextNumber(0, 1.5)
		local size = rng:NextNumber(0.6, 1.4)
		local distance = rng:NextNumber(3.9, 4.5)
		add(floor * CFrame.new(math.cos(angle) * distance, size * 0.15, math.sin(angle) * distance * 0.88)
			* CFrame.Angles(0, rng:NextNumber(0, 3), 0) * wobble(rng, 25),
			Vector3.new(size, size * rng:NextNumber(0.45, 0.8), size * rng:NextNumber(0.7, 1)),
			planetRock.PebbleColor or rockColor:Lerp(WHITE, rng:NextNumber(0, 0.06)), planetRock.Pebble)
	end

	addingRock = false
	local ctx = {
		top = top,
		half = half,
		rng = rng,
		color = color,
		style = style,
		detail = DETAIL[oreType] or NO_DETAIL,
		add = add,
		focus = nil,
		-- Peças do rosto: ficam fora do dourado e trocam de olhar com os golpes.
		mark = function(part, kind)
			local item = entry.parts[#entry.parts]
			item.face = true
			entry[kind] = entry[kind] or {}
			table.insert(entry[kind], part)
		end,
		-- Brilho pulsante lento: transparência entre base e base + amount (só lava).
		pulse = function(part, baseTransparency, amount, speed, phase)
			table.insert(pulsers, { part = part, base = baseTransparency, amount = amount, speed = speed, phase = phase or 0 })
		end,
	}
	local sample = base.Parent and base.Parent:FindFirstChild("Sample" .. base.Name:match("%d+$"))
	if sample and sample:IsA("BasePart") then
		if not style.Center then heart(top, rng, add, { Color = sample.Color, Material = sample.Material, Transparency = sample.Transparency,
			Reflectance = sample.Reflectance }) end
		entry.sample = sample
		sample.LocalTransparencyModifier = playerGui:GetAttribute("GalaxyLowGraphics") and 0 or 1
	end
	kit(ctx)
	if ORE_FACE[oreType] then oreFace(ctx, ORE_FACE[oreType]) end

	-- Só os mais valiosos de cada planeta: um emissor fraco e uma luz fraca e curta.
	local focus = ctx.focus or (entry.parts[#entry.parts] and entry.parts[#entry.parts].part)
	if SHOWPIECE[oreType] and focus then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "OreGlint"
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(color:Lerp(WHITE, 0.4))
		sparkle.LightEmission = 0.4
		sparkle.Rate = 1.2
		sparkle.Lifetime = NumberRange.new(0.8, 1.4)
		sparkle.Speed = NumberRange.new(0.2, 0.5)
		sparkle.SpreadAngle = Vector2.new(60, 60)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.18),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = focus
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = 0.6
		light.Range = 7
		light.Shadows = false
		light.Parent = focus
	end

	decor[base] = entry
	local cleaned = false
	local function cleanup()
		if cleaned then return end
		cleaned = true
		for _, item in ipairs(entry.parts) do item.part:Destroy() end
		if entry.gold then entry.gold.fx:Destroy() end
		if decor[base] == entry then decor[base] = nil end
	end
	base.Destroying:Connect(cleanup)
	-- Com streaming a base pode sair do Workspace sem ser destruída.
	base.AncestryChanged:Connect(function()
		if not base:IsDescendantOf(workspace) then cleanup() end
	end)
end

-- Lascas do minério (e um pouco de rocha) voando a partir do topo do depósito.
local function chips(entry, amount)
	for index = 1, amount do
		local size = math.random(20, 45) / 100
		local stone = index % 3 == 0
		local chip = piece(entry.top * CFrame.new(math.random(-10, 10) / 10, 0.6, math.random(-10, 10) / 10)
			* CFrame.Angles(math.random() * 3, math.random() * 3, 0), Vector3.new(size, size * 0.7, size),
			stone and entry.rockColor or entry.color:Lerp(WHITE, math.random() * 0.2), SMOOTH)
		local angle = math.random() * math.pi * 2
		local push = math.random(25, 45) / 10
		local apex = chip.Position + Vector3.new(math.cos(angle) * push, math.random(20, 35) / 10, math.sin(angle) * push)
		local landing = apex + Vector3.new(math.cos(angle) * push * 0.6, -math.random(30, 45) / 10, math.sin(angle) * push * 0.6)
		local up = TweenService:Create(chip, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = apex,
		})
		local down = TweenService:Create(chip, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = landing,
			Transparency = 1,
			Size = Vector3.new(0.05, 0.05, 0.05),
		})
		up.Completed:Once(function() down:Play() end)
		down.Completed:Once(function() chip:Destroy() end)
		up:Play()
	end
end

-- Na quebra, pedaços do minério voam em arco até o jogador (coleta visível).
local function collect(entry)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	for index = 1, 4 do
		local chunk = piece(entry.top * CFrame.new(math.random(-10, 10) / 10, 1, math.random(-10, 10) / 10),
			Vector3.new(0.55, 0.55, 0.55), entry.color:Lerp(WHITE, 0.15), GLASS)
		chunk.Reflectance = 0.3
		local start = chunk.Position
		local peak = start + Vector3.new(math.random(-20, 20) / 10, 4, math.random(-20, 20) / 10)
		task.spawn(function()
			task.wait(index * 0.05)
			local began = os.clock()
			while root.Parent do
				local alpha = (os.clock() - began) / 0.45
				if alpha >= 1 then break end
				-- Curva de Bézier: sobe até o pico e mergulha no jogador (mesmo em movimento).
				local target = root.Position
				local position = start:Lerp(peak, alpha):Lerp(peak:Lerp(target, alpha), alpha)
				chunk.CFrame = CFrame.new(position) * CFrame.Angles(alpha * 8, alpha * 6, 0)
				chunk.Size = Vector3.new(0.55, 0.55, 0.55) * (1 - alpha * 0.5)
				RunService.Heartbeat:Wait()
			end
			chunk:Destroy()
		end)
	end
end

-- Veio dourado (sorteado pelo servidor só para este jogador): o minério, e não a
-- rocha, vira ouro polido, com faíscas, luz e uma etiqueta até ser quebrado.
local GOLD = Color3.fromHex(Config.GoldVein.Color)
local function setGold(entry, on)
	if (entry.gold ~= nil) == on then return end
	if not on then
		entry.gold.fx:Destroy()
		entry.color = entry.gold.color
		for item, old in pairs(entry.gold.items) do
			item.color = old.color
			item.part.Color, item.part.Material, item.part.Reflectance = old.color, old.material, old.reflectance
		end
		entry.gold = nil
		return
	end
	local saved = { color = entry.color, items = {} }
	for index, item in ipairs(entry.parts) do
		if not item.rock and not item.face then
			saved.items[item] = { color = item.color, material = item.part.Material, reflectance = item.part.Reflectance }
			item.color = index % 3 == 0 and GOLD:Lerp(WHITE, 0.35) or index % 3 == 1 and GOLD or GOLD:Lerp(Color3.fromHex("#B8740F"), 0.35)
			item.part.Color, item.part.Material, item.part.Reflectance = item.color, SMOOTH, 0.25
		end
	end
	entry.color = GOLD
	local fx = piece(entry.top * CFrame.new(0, 1.5, 0), Vector3.new(4, 3, 4), GOLD, SMOOTH, nil, 1)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(GOLD:Lerp(WHITE, 0.4))
	sparkle.LightEmission = 0.7
	sparkle.Rate = reduced() and 3 or 9
	sparkle.Lifetime = NumberRange.new(0.7, 1.3)
	sparkle.Speed = NumberRange.new(0.6, 1.6)
	sparkle.SpreadAngle = Vector2.new(70, 70)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.45),
		NumberSequenceKeypoint.new(1, 0) })
	sparkle.Parent = fx
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = GOLD, 1.6, 14, false
	light.Parent = fx
	saved.fx = fx
	entry.gold = saved
end

-- Olhos apertados (> <) por um instante depois de cada golpe.
local function wince(entry)
	if not entry.shut then return end
	local token = {}
	entry.wince = token
	for _, part in ipairs(entry.open) do part.Transparency = 1 end
	for _, part in ipairs(entry.shut) do part.Transparency = 0 end
	task.delay(0.28, function()
		if entry.wince ~= token then return end
		for _, part in ipairs(entry.open) do part.Transparency = 0 end
		for _, part in ipairs(entry.shut) do part.Transparency = 1 end
	end)
end

-- Reação aos golpes: tremor e lascas; na quebra, o minério "renasce" (renovação
-- imediata) e sobe um anel de poeira da cor da rocha (sem neon).
hitSignal.Event:Connect(function(base, broke, gold)
	local entry = decor[base]
	if not entry then return end
	if reduced() then
		setGold(entry, gold == true)
		return
	end
	-- Lascas e coleta usam a cor do minério que acabou de quebrar.
	chips(entry, broke and (entry.gold and 16 or 8) or 3)
	if broke then collect(entry) end
	setGold(entry, gold == true)
	wince(entry)
	if not broke then
		for _, item in ipairs(entry.parts) do
			local jolt = Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 0.3
			item.part.CFrame = item.cframe + jolt
			TweenService:Create(item.part, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = item.cframe,
			}):Play()
		end
		return
	end
	for _, item in ipairs(entry.parts) do
		if item.rock then continue end
		item.part.Size = item.size * 0.3
		item.part.Color = item.color:Lerp(WHITE, 0.5)
		TweenService:Create(item.part, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = item.size,
			Color = item.color,
		}):Play()
	end
	local dust = piece(entry.floor * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.3, 3, 3),
		entry.rockColor:Lerp(WHITE, 0.35), SMOOTH, CYLINDER, 0.35)
	local tween = TweenService:Create(dust, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, 11, 11),
		Transparency = 1,
	})
	tween.Completed:Once(function() dust:Destroy() end)
	tween:Play()
end)

-- Pulso lento da lava (Magmita), a 20 quadros/s; parado com movimento reduzido.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 20 or reduced() then return end
	elapsed = 0
	local t = os.clock()
	for index = #pulsers, 1, -1 do
		local pulse = pulsers[index]
		if pulse.part.Parent then
			pulse.part.Transparency = pulse.base + (math.sin(t * pulse.speed + pulse.phase) * 0.5 + 0.5) * pulse.amount
		else
			table.remove(pulsers, index)
		end
	end
end)

-- Descoberta dos depósitos: qualquer Base<n> dentro de <raiz>.OreDeposits.<OreId>
-- (Workspace.TerraNova e Workspace.Planets.<Id>), também com streaming e com
-- planetas montados depois. O tipo vem do atributo OreType (servidor) ou da pasta.
applyQuality()
local function oreTypeOf(object)
	if not object:IsA("BasePart") or not object.Name:match("^Base%d+$") then return nil end
	local group = object.Parent
	local container = group and group.Parent
	if not container or container.Name ~= "OreDeposits" then return nil end
	local oreType = object:GetAttribute("OreType") or group.Name
	if Config.Ores[oreType] then return oreType end
	return nil
end

local function consider(object)
	local oreType = oreTypeOf(object)
	if oreType then build(object, oreType) end
end

local ROOTS = { TerraNova = true, Planets = true }
local watched = {}
local function watch(root)
	if watched[root] or not ROOTS[root.Name] then return end
	watched[root] = true
	root.DescendantAdded:Connect(consider)
	for _, object in ipairs(root:GetDescendants()) do consider(object) end
end
-- Sem WaitForChild: as raízes (inclusive Planets, que pode nem existir) são pegas
-- quando aparecerem, sem travar o script.
workspace.ChildAdded:Connect(watch)
for _, child in ipairs(workspace:GetChildren()) do watch(child) end
