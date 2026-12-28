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
local BrainrotModels = require(script.Parent:WaitForChild("BrainrotModels"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local hitSignal = Instance.new("BindableEvent")
hitSignal.Name = "GalaxyOreHit"
hitSignal.Parent = playerGui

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
	-- Brainrot: bolo de chocolate com cobertura.
	Brainrot = { Color = Color3.fromHex("#6B4334"), Material = Enum.Material.Sandstone, Pebble = Enum.Material.Sandstone,
		PebbleColor = Color3.fromHex("#F6DCE6") },
}
-- Kit de reserva quando o estilo do minério não existe ou o kit é desconhecido.
local FALLBACK_STYLE = { Kit = "crystal", Material = GLASS }

-- Os mais valiosos de cada planeta: os únicos com emissor (fraco) e luz (fraca).
local SHOWPIECE = { Diamond = true, Pyronium = true, Aurorium = true, Asterite = true, SixSevenium = true }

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

-- Pincel de BrainrotModels sobre um depósito (y = 0 no topo da rocha, frente +Z).
local function cartoon(ctx, frame, scale)
	return BrainrotModels.brush(function(_, size, at, color, material, shape, extra)
		local part = ctx.add(at, size, color, material, shape, extra and extra.transparency)
		if extra and extra.oval then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		return part
	end, ctx.top * frame, scale)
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
		BrainrotModels.digit(b, index == 1 and 6 or 7, 0, 0.26, index == 1 and gold or ctx.color, ink)
		b.look({ 0, index == 1 and 0.36 or 0.88, 0.16 }, 0.11, 0.21, -side)
	end
	for index = 1, 4 do -- moedas de cristal em volta
		local at = spot(ctx.top, ctx.rng, 2.3, 2.6, index, 4)
		local size = ctx.rng:NextNumber(0.5, 0.8)
		local gem = ctx.add(at * ON_VERTEX, Vector3.new(size, size, size), index % 2 == 0 and gold or ctx.color, GLASS)
		if index == 1 then ctx.focus = gem end
	end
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
		if not item.rock then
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
