-- Arte dos depósitos de minério (só neste cliente).
-- Cada tipo ganha um conjunto próprio ("kit") com silhueta distinta, sobre uma base
-- de rocha com a tonalidade do planeta, anel de brilho no chão e pedregulhos.
-- Terra Nova: nugget (pepitas), shard (lâminas), crystal (cristais), spike
-- (espinhos de obsidiana) e diamond (diamante girando). Planetas: ember, magma,
-- flame (Vulkar), frost, icicle, aurora (Cryon), prism, void, star (Nebulon).
-- Quanto mais valioso o minério, mais brilho (Neon), animação e complexidade.
-- As peças decorativas não colidem e não recebem cliques (CanQuery = false):
-- o alvo da mineração continua sendo a Base/Sample validada pelo servidor.
-- Orçamento: até ~25 peças por depósito (11 de rocha + anel + até 13 do kit).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local hitSignal = Instance.new("BindableEvent")
hitSignal.Name = "GalaxyOreHit"
hitSignal.Parent = playerGui

local folder = Instance.new("Folder")
folder.Name = "GalaxyOreArt"
folder.Parent = workspace

local ROCK = Color3.fromHex("#241B3A")
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local BALL = Enum.PartType.Ball
local CYLINDER = Enum.PartType.Cylinder

-- Rocha da base, pedregulhos e veios por planeta (Terra Nova = rocha violeta escura).
local DEFAULT_ROCK = { Color = ROCK, Material = Enum.Material.Rock, Pebble = Enum.Material.Rock }
local PLANET_ROCK = {
	-- Vulkar: basalto quase preto, veios de lava acesos.
	Vulkar = { Color = Color3.fromHex("#1E1613"), Material = Enum.Material.Basalt, Pebble = Enum.Material.Basalt,
		NeonVeins = true },
	-- Cryon: gelo azulado com neve no chão.
	Cryon = { Color = Color3.fromHex("#7FA3C4"), Material = Enum.Material.Glacier, Pebble = Enum.Material.Snow,
		PebbleColor = Color3.fromHex("#E6F3FF") },
	-- Nebulon: ardósia violeta escura.
	Nebulon = { Color = Color3.fromHex("#231A3B"), Material = Enum.Material.Slate, Pebble = Enum.Material.Slate },
}
-- Kit de reserva quando o estilo do minério não existe ou o kit é desconhecido.
local FALLBACK_STYLE = { Kit = "crystal", Material = GLASS }

-- Ajustes por minério de Terra Nova para que kits iguais não fiquem idênticos:
-- Ferro = blocos foscos cinza-aço; Cobre = pepitas redondas com pátina;
-- Ouro = mais pepitas, bem polidas e com pontos de brilho; Cristal = colunas
-- médias; Esmeralda = corte retangular de topo chato; Rubi = leque alto e fino.
local DETAIL = {
	Iron = { Blocky = true, Count = 6, Tint = Color3.fromHex("#5C6878"), TintAmount = 0.45, Reflect = 0.08 },
	Copper = { Count = 6, Reflect = 0.3 },
	Gold = { Count = 8, Reflect = 0.5, Glint = true },
	Crystal = { Count = 6, Height = { 1.8, 3.2 }, Width = { 0.65, 0.9 } },
	Emerald = { Count = 5, Height = { 1.2, 2.2 }, Width = { 0.9, 1.2 }, Cut = true },
	Ruby = { Count = 6, Height = { 2.4, 3.8 }, Width = { 0.5, 0.75 }, NeonTip = true },
}
local NO_DETAIL = {}

local decor = {}
local rings = {}
local spinners = {}
local pulsers = {}

local function reduced()
	return playerGui:GetAttribute("GalaxyReduceMotion") == true or playerGui:GetAttribute("GalaxyLowGraphics") == true
end

-- Modo de desempenho: a decoração dos depósitos sai da cena (a base continua mineral).
local function applyQuality()
	-- (não usar "cond and nil or x": nil faz a expressão cair sempre em x)
	if playerGui:GetAttribute("GalaxyLowGraphics") then
		folder.Parent = nil
	else
		folder.Parent = workspace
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
	part.Material = material or Enum.Material.SmoothPlastic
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
-- ~1,3 stud de raio). Com index/count os ângulos ficam espalhados por igual
-- (com variação), para as peças não se amontoarem nem se atravessarem.
-- O raio em Z é achatado porque a base é 7 × 6 (mais estreita em Z).
local function spot(top, rng, minRadius, maxRadius, index, count)
	local angle
	if index and count then
		angle = (index - 1) / count * math.pi * 2 + rng:NextNumber(-0.35, 0.35)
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

-- Orientação de um cubo apoiado num vértice (diagonal principal na vertical).
local ON_VERTEX = CFrame.Angles(math.rad(-35.26), 0, math.rad(45))

-- Cada kit recebe ctx: top (CFrame do topo da base), half (metade do tamanho da
-- base), rng, color, style, detail, add(cframe, size, color, material, shape,
-- transparency), spin(part, pivot, speed) e pulse(part, base, amount, speed, phase).
-- Regras: nada flutua (toda peça encosta/afunda um pouco na base) e nada fica no
-- miolo r < ~1,6, onde está a amostra do servidor.
local kits = {}

-- Ferro, Cobre, Ouro: pepitas (bolas) ou blocos brutos.
function kits.nugget(ctx)
	local detail, rng, add, style = ctx.detail, ctx.rng, ctx.add, ctx.style
	local count = detail.Count or 7
	local tone = detail.Tint and ctx.color:Lerp(detail.Tint, detail.TintAmount or 0.4) or ctx.color
	for index = 1, count do
		local at = spot(ctx.top, rng, 1.7, 2.5, index, count)
		local size = rng:NextNumber(0.8, 1.4)
		local shade = tone:Lerp(WHITE, rng:NextNumber(0, 0.2))
		local part
		if detail.Blocky then
			-- Blocos angulosos e foscos, apoiados pela face de baixo.
			part = add(at * CFrame.new(0, size * 0.28, 0) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3),
				rng:NextNumber(-0.3, 0.3)), Vector3.new(size * 1.1, size * 0.6, size * 0.8), shade, style.Material)
		else
			-- Bola de diâmetro único (Ball força dimensões iguais), meio afundada.
			part = add(at * CFrame.new(0, size * 0.3, 0), Vector3.new(size, size, size), shade, style.Material, BALL)
		end
		part.Reflectance = detail.Reflect or 0.25
	end
	if style.Patina then
		for index = 1, 3 do
			local at = spot(ctx.top, rng, 1.7, 2.4, index, 3)
			add(at * CFrame.new(0, 0.12, 0), Vector3.new(0.6, 0.6, 0.6), style.Patina, Enum.Material.SmoothPlastic, BALL)
		end
	end
	if detail.Glint then
		-- Pontos de brilho dourado cravados entre as pepitas.
		for index = 1, 2 do
			local at = spot(ctx.top, rng, 1.8, 2.3, index, 2)
			add(at * CFrame.new(0, 0.1, 0) * ON_VERTEX, Vector3.new(0.4, 0.4, 0.4), ctx.color:Lerp(WHITE, 0.5), NEON)
		end
	end
end

-- Cristal azul, Esmeralda, Rubi: cristais abrindo para fora com ponta.
function kits.crystal(ctx)
	local detail, rng, add, color = ctx.detail, ctx.rng, ctx.add, ctx.color
	local count = detail.Count or 6
	local heights = detail.Height or { 1.6, 3.2 }
	local widths = detail.Width or { 0.6, 0.95 }
	for index = 1, count do
		local at, angle = spot(ctx.top, rng, 1.9, 2.4, index, count)
		local height = rng:NextNumber(heights[1], heights[2])
		local width = rng:NextNumber(widths[1], widths[2])
		local depth = detail.Cut and width * 0.75 or width
		local frame = tiltOut(at, angle, rng:NextNumber(12, 28)) * CFrame.new(0, height / 2 - 0.15, 0)
			* CFrame.Angles(0, math.rad(detail.Cut and 0 or 45), 0)
		local glass = index % 2 == 0
		local part = add(frame, Vector3.new(width, height, depth), glass and color or color:Lerp(WHITE, 0.05),
			glass and GLASS or Enum.Material.SmoothPlastic, nil, glass and 0.2 or 0)
		part.Reflectance = glass and 0.3 or 0.15
		if detail.Cut then
			-- Esmeralda: mesa chata e clara no topo (corte retangular).
			add(frame * CFrame.new(0, height / 2, 0), Vector3.new(width * 0.8, 0.14, depth * 0.8),
				color:Lerp(WHITE, 0.4), GLASS, nil, 0.1)
		else
			-- Ponta (cubo em pé num vértice) cravada no topo do cristal.
			add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width * 0.7, width * 0.7, width * 0.7),
				color:Lerp(WHITE, detail.NeonTip and 0.3 or 0.45), NEON)
		end
	end
end

-- Prata: lâminas finas e muito claras (contraste com os blocos foscos do Ferro).
function kits.shard(ctx)
	local rng, add = ctx.rng, ctx.add
	for index = 1, 7 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.5, index, 7)
		local height = rng:NextNumber(1.4, 3.0)
		local part = add(tiltOut(at, angle, rng:NextNumber(8, 26)) * CFrame.new(0, height / 2 - 0.15, 0),
			Vector3.new(0.35, height, 0.75), ctx.color:Lerp(WHITE, rng:NextNumber(0.2, 0.45)), ctx.style.Material)
		part.Reflectance = 0.55
	end
end

-- Obsidiana: espinhos negros com veios violeta.
function kits.spike(ctx)
	local rng, add = ctx.rng, ctx.add
	for index = 1, 6 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.5, index, 6)
		local height = rng:NextNumber(2, 4)
		local frame = tiltOut(at, angle, rng:NextNumber(10, 30)) * CFrame.new(0, height / 2 - 0.15, 0)
		add(frame, Vector3.new(0.75, height, 0.75), Color3.fromHex("#120A1E"), ctx.style.Material)
		-- Veio de energia violeta subindo pelo espinho (meio embutido na face).
		add(frame * CFrame.new(0.36, 0, 0), Vector3.new(0.08, height * 0.85, 0.2), ctx.color:Lerp(WHITE, 0.25), NEON)
	end
end

-- Diamante: gema grande apoiada num vértice, girando, com cristais pequenos.
function kits.diamond(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	-- Gema 1,5: meia diagonal ≈ 1,3, então o vértice de baixo afunda 0,08 na base.
	local pivot = ctx.top * CFrame.new(2.4, 1.22, 0)
	local gem = add(pivot * ON_VERTEX, Vector3.new(1.5, 1.5, 1.5), color:Lerp(WHITE, 0.3), GLASS, nil, 0.1)
	gem.Reflectance = 0.6
	local core = add(pivot * ON_VERTEX, Vector3.new(0.8, 0.8, 0.8), color, NEON, nil, 0.05)
	ctx.spin(gem, pivot, 0.8)
	ctx.spin(core, pivot, 0.8)
	for index = 1, 5 do
		-- Do lado oposto ao da gema (ângulos de 72° a 288°).
		local angle = math.rad(72 + (index - 1) * 54)
		local at = ctx.top * CFrame.new(math.cos(angle) * 2.2, 0, math.sin(angle) * 1.9)
		local height = rng:NextNumber(1, 2)
		local frame = tiltOut(at, angle, 20) * CFrame.new(0, height / 2 - 0.1, 0) * CFrame.Angles(0, math.rad(45), 0)
		add(frame, Vector3.new(0.6, height, 0.6), color:Lerp(WHITE, 0.5), GLASS, nil, 0.15)
		add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(0.4, 0.4, 0.4), color:Lerp(WHITE, 0.6), NEON)
	end
end

-- Vulkar 1 — Brasa vulcânica: blocos de basalto com fendas laranja incandescentes.
function kits.ember(ctx)
	local rng, add = ctx.rng, ctx.add
	local rock = Color3.fromHex("#2A1F1B")
	local glow = ctx.color:Lerp(Color3.fromHex("#FFB347"), 0.25)
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 2.0, 2.4, index, 4)
		local height = rng:NextNumber(1.3, 2.1)
		local width = rng:NextNumber(1.1, 1.4)
		local depth = width * 0.85
		local frame = tiltOut(at, angle, rng:NextNumber(6, 16)) * CFrame.new(0, height / 2 - 0.15, 0)
			* CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		add(frame, Vector3.new(width, height, depth), rock, Enum.Material.Basalt)
		-- Fenda vertical numa face e fenda no topo (meio embutidas no bloco).
		add(frame * CFrame.new(rng:NextNumber(-0.2, 0.2), 0, -depth / 2), Vector3.new(0.14, height * 0.8, 0.1), glow, NEON)
		add(frame * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
			Vector3.new(width * 0.8, 0.08, 0.16), glow, NEON)
	end
end

-- Vulkar 2 — Magmita: poça de lava pulsante com crosta CrackedLava, bolhas e escorridos.
function kits.magma(ctx)
	local rng, add, color, top, half = ctx.rng, ctx.add, ctx.color, ctx.top, ctx.half
	local lava = color:Lerp(Color3.fromHex("#FFB347"), 0.2)
	-- A amostra do servidor "emerge" do meio da poça.
	local pool = add(top * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.1, 5.2, 5.2),
		lava, NEON, CYLINDER)
	ctx.pulse(pool, 0, 0.25, 2.2, 0)
	local crust = Color3.fromHex("#3A1A10"):Lerp(color, 0.25)
	for index = 1, 6 do
		local at, angle = spot(top, rng, 2.4, 2.5, index, 6)
		add(at * CFrame.Angles(0, -angle, 0) * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.15, 0.15)),
			Vector3.new(0.9, 0.5, rng:NextNumber(1.2, 1.6)), crust, Enum.Material.CrackedLava)
	end
	for index = 1, 3 do
		local at = spot(top, rng, 1.6, 1.9, index, 3)
		local size = rng:NextNumber(0.5, 0.8)
		local bubble = add(at * CFrame.new(0, 0.05, 0), Vector3.new(size, size, size), lava:Lerp(WHITE, 0.25), NEON, BALL)
		ctx.pulse(bubble, 0, 0.5, 3.5, index * 2)
	end
	-- Lava escorrendo pelas laterais (rente à face da base).
	add(top * CFrame.new(half.X + 0.03, -0.8, rng:NextNumber(-1, 1)), Vector3.new(0.12, 1.6, 0.5), lava, NEON)
	add(top * CFrame.new(rng:NextNumber(-1.5, 1.5), -0.6, -half.Z - 0.03), Vector3.new(0.5, 1.2, 0.12), lava, NEON)
end

-- Vulkar 3 — Pirônio: cristais dourados em forma de chama (3 gomos afinando), neon tremulando.
function kits.flame(ctx)
	local rng, add = ctx.rng, ctx.add
	local tones = { Color3.fromHex("#FF8A1F"), ctx.color, Color3.fromHex("#FFF3B0") }
	local widths = { 1.0, 0.7, 0.38 }
	local heights = { 1.3, 1.1, 0.9 }
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 1.9, 2.3, index, 4)
		local scale = rng:NextNumber(0.85, 1.2)
		local frame = tiltOut(at, angle, rng:NextNumber(8, 18))
		local y = -0.1
		for segment = 1, 3 do
			local height = heights[segment] * scale
			local width = widths[segment] * scale
			-- Cada gomo gira e entorta um pouco, como uma labareda.
			local segmentFrame = frame * CFrame.new(0, y + height / 2, 0)
				* CFrame.Angles(0, math.rad(45 + segment * 12), math.rad((segment - 1) * 6))
			local part = add(segmentFrame, Vector3.new(width, height, width), tones[segment],
				segment == 1 and GLASS or NEON, nil, segment == 1 and 0.15 or 0)
			if segment == 1 then
				part.Reflectance = 0.3
			else
				ctx.pulse(part, 0, segment == 3 and 0.35 or 0.15, 6 + index, index * 1.7 + segment)
			end
			y += height * 0.78
		end
	end
end

-- Cryon 1 — Gelita: blocos de gelo translúcidos com capa de geada.
function kits.frost(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	local snow = Color3.fromHex("#F4FBFF")
	for index = 1, 5 do
		local at, angle = spot(ctx.top, rng, 2.0, 2.4, index, 5)
		local width = rng:NextNumber(1.0, 1.4)
		local height = rng:NextNumber(0.9, 1.5)
		local depth = rng:NextNumber(0.9, 1.2)
		local frame = tiltOut(at, angle, rng:NextNumber(0, 10)) * CFrame.new(0, height / 2 - 0.12, 0)
			* CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		local ice = add(frame, Vector3.new(width, height, depth), color:Lerp(WHITE, 0.2), Enum.Material.Ice, nil, 0.25)
		ice.Reflectance = 0.2
		add(frame * CFrame.new(0, height / 2 + 0.05, 0), Vector3.new(width * 0.92, 0.12, depth * 0.92), snow,
			Enum.Material.Snow)
	end
	-- Placas de geada finas entre os blocos.
	for index = 1, 2 do
		local at, angle = spot(ctx.top, rng, 1.8, 2.1, index * 2, 4)
		add(tiltOut(at, angle, 35) * CFrame.new(0, 0.35, 0), Vector3.new(0.08, 0.9, 0.6), color:Lerp(WHITE, 0.6), GLASS,
			nil, 0.3)
	end
end

-- Cryon 2 — Criolita: estalagmites de gelo azul (pontas) e pingentes nas laterais.
function kits.icicle(ctx)
	local rng, add, color, top, half = ctx.rng, ctx.add, ctx.color, ctx.top, ctx.half
	for index = 1, 5 do
		local at, angle = spot(top, rng, 1.9, 2.4, index, 5)
		local height = rng:NextNumber(1.6, 2.6)
		local frame = tiltOut(at, angle, rng:NextNumber(4, 14)) * CFrame.Angles(0, math.rad(45), 0)
		local body = add(frame * CFrame.new(0, height / 2 - 0.15, 0), Vector3.new(0.75, height, 0.75), color,
			Enum.Material.Glacier)
		body.Reflectance = 0.15
		-- Ponta afilada e translúcida continuando a estalagmite.
		add(frame * CFrame.new(0, height - 0.15 + 0.4, 0), Vector3.new(0.35, 1.1, 0.35), color:Lerp(WHITE, 0.5), GLASS,
			nil, 0.2)
	end
	-- Pingentes pendurados na borda de cima, encostados nas faces da base.
	local hangs = {
		CFrame.new(half.X + 0.12, -0.55, -1.2), CFrame.new(half.X + 0.12, -0.45, 1.3), CFrame.new(-1, -0.5, half.Z + 0.12),
	}
	for _, offset in ipairs(hangs) do
		add(top * offset * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.22, rng:NextNumber(0.9, 1.2), 0.22),
			color:Lerp(WHITE, 0.55), GLASS, nil, 0.2)
	end
end

-- Cryon 3 — Aurório: cristais altos e claros com faixas de aurora (verde, ciano, violeta) em onda.
function kits.aurora(ctx)
	local rng, add, color = ctx.rng, ctx.add, ctx.color
	local bands = { color, Color3.fromHex("#4FE3FF"), Color3.fromHex("#B58CFF") }
	local tallest, tallestHeight = nil, 0
	for index = 1, 4 do
		local at, angle = spot(ctx.top, rng, 1.9, 2.3, index, 4)
		local height = rng:NextNumber(2.6, 3.6)
		local width = rng:NextNumber(0.8, 1.0)
		local frame = tiltOut(at, angle, rng:NextNumber(8, 18)) * CFrame.new(0, height / 2 - 0.15, 0)
			* CFrame.Angles(0, math.rad(45), 0)
		local body = add(frame, Vector3.new(width, height, width), color:Lerp(WHITE, 0.35), GLASS, nil, 0.25)
		body.Reflectance = 0.3
		for band = 1, 2 do
			local part = add(frame * CFrame.new(0, height * (band == 1 and -0.15 or 0.2), 0),
				Vector3.new(width * 1.06, 0.16, width * 1.06), bands[(index + band) % 3 + 1], NEON, nil, 0.1)
			ctx.pulse(part, 0.05, 0.6, 1.6, index * 0.9 + band * 1.4)
		end
		if height > tallestHeight then
			tallest, tallestHeight = frame, height
		end
	end
	if tallest then
		add(tallest * CFrame.new(0, tallestHeight / 2, 0) * ON_VERTEX, Vector3.new(0.6, 0.6, 0.6), color:Lerp(WHITE, 0.4),
			NEON)
	end
end

-- Nebulon 1 — Prismita: prismas octogonais rosa com reflexo iridescente; um deitado.
function kits.prism(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local shifts = { Color3.fromHex("#B58CFF"), Color3.fromHex("#7CE8FF"), Color3.fromHex("#FFC2F7") }
	for index = 1, 5 do
		local width = rng:NextNumber(0.7, 1.0)
		local height = rng:NextNumber(1.8, 3.0)
		local frame
		if index == 1 then
			-- Prisma caído, deitado na tangente (paralelo à borda +X da base).
			frame = top * CFrame.new(2.55, width / 2 - 0.1, rng:NextNumber(-0.3, 0.3)) * CFrame.Angles(math.rad(90), 0, 0)
			height = math.min(height, 2.4)
		else
			local at, angle = spot(top, rng, 1.9, 2.3, index - 1, 4)
			frame = tiltOut(at, angle + math.pi * 0.5, rng:NextNumber(15, 40)) * CFrame.new(0, height / 2 - 0.2, 0)
		end
		local body = add(frame, Vector3.new(width, height, width), color, GLASS, nil, 0.1)
		body.Reflectance = 0.45
		-- Segunda caixa girada 45°: corte octogonal com outra cor (reflexo de arco-íris).
		add(frame * CFrame.Angles(0, math.rad(45), 0), Vector3.new(width * 0.98, height * 0.96, width * 0.98),
			color:Lerp(shifts[index % 3 + 1], 0.55), GLASS, nil, 0.35)
		if index >= 3 then
			add(frame * CFrame.new(0, height / 2, 0) * ON_VERTEX, Vector3.new(width * 0.55, width * 0.55, width * 0.55),
				color:Lerp(WHITE, 0.55), NEON)
		end
	end
end

-- Nebulon 2 — Pedra do vazio: esfera escura com núcleo violeta e dois anéis orbitando,
-- cercada de montes de ardósia com brilhos violeta.
function kits.void(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local pivot = top * CFrame.new(2.5, 0.8, 0)
	local orb = add(pivot, Vector3.new(1.7, 1.7, 1.7), Color3.fromHex("#120C24"), GLASS, BALL, 0.3)
	orb.Reflectance = 0.4
	local core = add(pivot, Vector3.new(0.85, 0.85, 0.85), color:Lerp(WHITE, 0.15), NEON, BALL)
	ctx.pulse(core, 0, 0.35, 1.8, 0)
	for _, tilt in ipairs({ 25, -40 }) do
		local halo = add(pivot * CFrame.Angles(math.rad(tilt), 0, math.rad(90 + tilt * 0.5)), Vector3.new(0.06, 2.5, 2.5),
			color:Lerp(WHITE, 0.2), NEON, CYLINDER, 0.55)
		ctx.spin(halo, pivot, tilt > 0 and 1.1 or -0.8)
	end
	local slate = Color3.fromHex("#1A1330")
	for index = 1, 4 do
		local angle = math.rad(90 + (index - 1) * 60) + rng:NextNumber(-0.2, 0.2)
		local size = rng:NextNumber(1.2, 1.6)
		local at = top * CFrame.new(math.cos(angle) * 2.3, size * 0.15, math.sin(angle) * 1.9)
		add(at, Vector3.new(size, size, size), slate, Enum.Material.Slate, BALL)
		-- Brilho violeta meio cravado no alto do monte.
		local spark = add(at * CFrame.new(0, size * 0.45, 0), Vector3.new(0.3, 0.3, 0.3), color:Lerp(WHITE, 0.3), NEON, BALL)
		ctx.pulse(spark, 0, 0.6, 2.4, index * 1.3)
	end
end

-- Nebulon 3 — Asterita: estrela 3D dourado-branca girando (núcleo, aura e 6 pontas),
-- apoiada pela ponta de baixo, com estrelinhas cravadas em volta. O mais brilhante.
function kits.star(ctx)
	local rng, add, color, top = ctx.rng, ctx.add, ctx.color, ctx.top
	local pivot = top * CFrame.new(2.4, 1.55, 0)
	local gold = Color3.fromHex("#FFD23F"):Lerp(color, 0.4)
	local core = add(pivot, Vector3.new(1.0, 1.0, 1.0), Color3.fromHex("#FFFBEA"), NEON, BALL)
	local aura = add(pivot, Vector3.new(1.6, 1.6, 1.6), color, NEON, BALL, 0.6)
	ctx.spin(core, pivot, 0.9)
	ctx.spin(aura, pivot, 0.9)
	ctx.pulse(aura, 0.55, 0.3, 2.6, 0)
	-- Pontas: verticais longas (a de baixo afunda na base) e horizontais curtas.
	local spikes = {
		{ CFrame.new(), 1.5 }, { CFrame.Angles(math.pi, 0, 0), 1.5 },
		{ CFrame.Angles(0, math.rad(45), math.rad(90)), 0.9 }, { CFrame.Angles(0, math.rad(45), math.rad(-90)), 0.9 },
		{ CFrame.Angles(0, math.rad(45), 0) * CFrame.Angles(math.rad(90), 0, 0), 0.9 },
		{ CFrame.Angles(0, math.rad(45), 0) * CFrame.Angles(math.rad(-90), 0, 0), 0.9 },
	}
	for _, spike in ipairs(spikes) do
		local length = spike[2]
		local part = add(pivot * spike[1] * CFrame.new(0, 0.3 + length / 2, 0) * CFrame.Angles(0, math.rad(45), 0),
			Vector3.new(0.3, length, 0.3), gold, NEON)
		ctx.spin(part, pivot, 0.9)
	end
	-- Estrelinhas (cubos em pé num vértice) cravadas na base, do lado oposto.
	for index = 1, 4 do
		local angle = math.rad(110 + (index - 1) * 47) + rng:NextNumber(-0.15, 0.15)
		local at = top * CFrame.new(math.cos(angle) * 2.2, 0.12, math.sin(angle) * 1.9)
		local star = add(at * ON_VERTEX, Vector3.new(0.45, 0.45, 0.45), gold:Lerp(WHITE, 0.3), NEON)
		ctx.pulse(star, 0, 0.5, 3, index)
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
	local function markSpin(part)
		for index = #entry.parts, 1, -1 do
			if entry.parts[index].part == part then
				entry.parts[index].spin = true
				return
			end
		end
	end

	-- A base vira rocha do planeta com reflexo da cor do minério (só aparência local).
	base.Material = planetRock.Material
	base.Color = planetRock.Color:Lerp(color, 0.12)

	local half = base.Size / 2
	local top = base.CFrame * CFrame.new(0, half.Y, 0)
	local floor = base.CFrame * CFrame.new(0, -half.Y + 0.08, 0)
	-- Anel no chão: em neon nos minérios com brilho (mais valiosos), liso nos demais.
	local ringBase = style.Sparkle and 0.8 or 0.72
	local ring = piece(floor * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.12, 9.6, 9.6), color,
		style.Sparkle and NEON or Enum.Material.SmoothPlastic, CYLINDER, ringBase)
	table.insert(rings, { part = ring, phase = rng:NextNumber(0, 6.28), base = ringBase })
	entry.ring = ring
	entry.floor = floor
	entry.color = color
	entry.top = top

	-- Pedregulhos nos cantos quebram a silhueta de caixa da base, com um veio do
	-- minério cada (rente à superfície: 0,34 × tamanho < raio da bola).
	addingRock = true
	local rockColor = planetRock.Color
	local veinMaterial = (planetRock.NeonVeins or style.Material == Enum.Material.Basalt) and NEON
		or Enum.Material.SmoothPlastic
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local size = rng:NextNumber(2.4, 3.2)
		local at = base.CFrame * CFrame.new(corner[1] * (half.X - 0.6), -half.Y + size * 0.32, corner[2] * (half.Z - 0.5))
			* CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), rng:NextNumber(0, 3))
		add(at, Vector3.new(size, size, size), rockColor:Lerp(color, rng:NextNumber(0.04, 0.12)), planetRock.Material, BALL)
		local vein = add(at * CFrame.Angles(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0, 6.28), 0)
			* CFrame.new(0, size * 0.42, 0), Vector3.new(0.45, 0.12, size * 0.4), color:Lerp(WHITE, 0.1), veinMaterial)
		vein.Reflectance = 0.3
	end

	-- Pedregulhos/neve ao redor (meio afundados no chão).
	for index = 1, 3 do
		local angle = (index - 1) / 3 * math.pi * 2 + rng:NextNumber(0, 1.5)
		local size = rng:NextNumber(0.8, 1.4)
		add(floor * CFrame.new(math.cos(angle) * 4.2, size * 0.2, math.sin(angle) * 3.7),
			Vector3.new(size, size, size), planetRock.PebbleColor or rockColor:Lerp(color, 0.08), planetRock.Pebble, BALL)
	end

	addingRock = false
	kit({
		top = top,
		half = half,
		rng = rng,
		color = color,
		style = style,
		detail = DETAIL[oreType] or NO_DETAIL,
		add = add,
		-- Gira a peça em torno do eixo Y que passa por pivot (grupos giram juntos).
		spin = function(part, pivot, speed)
			local center = CFrame.new(pivot.Position)
			table.insert(spinners, { part = part, pivot = center, rel = center:ToObjectSpace(part.CFrame), angle = 0,
				speed = speed or 0.8 })
			markSpin(part)
		end,
		-- Brilho pulsante: transparência entre base e base + amount.
		pulse = function(part, baseTransparency, amount, speed, phase)
			table.insert(pulsers, { part = part, base = baseTransparency, amount = amount, speed = speed, phase = phase or 0 })
		end,
	})

	if style.Sparkle and entry.parts[1] then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(color:Lerp(WHITE, 0.5))
		sparkle.LightEmission = 1
		sparkle.Rate = ore.Planet and 7 or 5
		sparkle.Lifetime = NumberRange.new(0.8, 1.6)
		sparkle.Speed = NumberRange.new(0.5, 1.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 0),
		})
		sparkle.Parent = entry.parts[#entry.parts].part
	end

	decor[base] = entry
	local cleaned = false
	local function cleanup()
		if cleaned then return end
		cleaned = true
		for _, item in ipairs(entry.parts) do item.part:Destroy() end
		ring:Destroy()
		if decor[base] == entry then decor[base] = nil end
	end
	base.Destroying:Connect(cleanup)
	-- Com streaming a base pode sair do Workspace sem ser destruída.
	base.AncestryChanged:Connect(function()
		if not base:IsDescendantOf(workspace) then cleanup() end
	end)
end

-- Lascas do minério voando a partir do topo do depósito.
local function chips(entry, amount)
	for _ = 1, amount do
		local size = math.random(25, 50) / 100
		local chip = piece(entry.top * CFrame.new(math.random(-10, 10) / 10, 0.6, math.random(-10, 10) / 10)
			* CFrame.Angles(math.random() * 3, math.random() * 3, 0), Vector3.new(size, size, size),
			entry.color:Lerp(WHITE, math.random() * 0.3), Enum.Material.SmoothPlastic)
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

-- Reação aos golpes: tremor e lascas; na quebra, clarão, onda de choque e "renascer".
hitSignal.Event:Connect(function(base, broke)
	local entry = decor[base]
	if not entry or reduced() then return end
	chips(entry, broke and 9 or 3)
	if broke then collect(entry) end
	if not broke then
		for _, item in ipairs(entry.parts) do
			-- Peças que giram não tremem (o giro reposiciona a cada quadro).
			if item.spin then continue end
			local jolt = Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 0.35
			item.part.CFrame = item.cframe + jolt
			TweenService:Create(item.part, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = item.cframe,
			}):Play()
		end
		return
	end
	for _, item in ipairs(entry.parts) do
		if item.rock then continue end
		item.part.Size = item.size * 0.25
		item.part.Color = WHITE
		TweenService:Create(item.part, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = item.size,
			Color = item.color,
		}):Play()
	end
	local wave = piece(entry.floor * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.15, 3, 3),
		entry.color:Lerp(WHITE, 0.3), NEON, CYLINDER, 0.2)
	local tween = TweenService:Create(wave, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, 16, 16),
		Transparency = 1,
	})
	tween.Completed:Once(function() wave:Destroy() end)
	tween:Play()
end)

-- Pulso dos anéis e brilhos, giro de diamante/estrela/anéis do vazio (20 quadros/s).
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 20 or reduced() then return end
	local step = elapsed
	elapsed = 0
	local t = os.clock()
	for index = #rings, 1, -1 do
		local ring = rings[index]
		if ring.part.Parent then
			ring.part.Transparency = ring.base + math.sin(t * 2 + ring.phase) * 0.08
		else
			table.remove(rings, index)
		end
	end
	for index = #pulsers, 1, -1 do
		local pulse = pulsers[index]
		if pulse.part.Parent then
			pulse.part.Transparency = pulse.base + (math.sin(t * pulse.speed + pulse.phase) * 0.5 + 0.5) * pulse.amount
		else
			table.remove(pulsers, index)
		end
	end
	for index = #spinners, 1, -1 do
		local spinner = spinners[index]
		if spinner.part.Parent then
			spinner.angle += step * spinner.speed
			spinner.part.CFrame = spinner.pivot * CFrame.Angles(0, spinner.angle, 0) * spinner.rel
		else
			table.remove(spinners, index)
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
