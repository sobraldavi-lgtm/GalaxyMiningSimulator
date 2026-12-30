-- Bichos, ferramentas e mochilas de Banhônia, o planeta-banheiro (só apresentação).
-- Personagens originais: pato de borracha, múmia de papel higiênico, desentupidor-
-- polvo, tiranossauro de touca e o elefante-chuveiro. Mesmo pincel de
-- BrainrotModels: frente em +Z, +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE = hex("#1B1A20"), hex("#FFFDF8")
local GOLD, STEEL, DARK, WOOD = hex("#FFC93C"), hex("#D3DAE0"), hex("#2B2F36"), hex("#C98F57")
local DUCK, DUCK_DARK, BILL = hex("#FFD028"), hex("#F2B312"), hex("#FF8A2B")
local PAPER, PAPER_DARK, TUBE = hex("#F7F4EC"), hex("#DDD6C6"), hex("#B98A5E")
local NILE, RUBBER, RUBBER_DARK, CUP = hex("#2F6FD0"), hex("#D8483C"), hex("#A8302A"), hex("#FF9C8A")
local REX, REX_LIGHT, CAP, FOAM = hex("#5CBF8A"), hex("#C9F0CF"), hex("#FF8FBF"), hex("#F2FBFF")
local ELE, ELE_DARK, TOWEL, WATER = hex("#8FB0DC"), hex("#6A8CBC"), hex("#FFF1D6"), hex("#7FE3F7")
local PINK = hex("#F7A3A3")
local Metal, Neon, Glass, Wood = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local Bath = { heads = {}, tools = {}, packs = {}, pets = {} }
Bath.eyes = {
	duck = { 0, 0.14, 0.52, 0.29, 0.44 }, mummy = { 0, 0.06, 0.66, 0.25, 0.4 }, plunger = { 0, -0.02, 0.7, 0.3, 0.48 },
	bathrex = { 0, 0.36, 0.42, 0.4, 0.44 }, shower = { 0, 0.16, 0.56, 0.38, 0.46 },
}
local heads, tools, packs, pets = Bath.heads, Bath.tools, Bath.packs, Bath.pets
local function eyes(b, look, aim)
	local e = Bath.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], aim or 0)
end
-- Montinho de espuma: bolas de tamanhos diferentes, sempre as mesmas.
local function foam(b, x, y, z, size, count)
	for index = 0, (count or 5) - 1 do
		local angle = index * 2.4
		local reach = index == 0 and 0 or 0.42
		local s = size * (0.62 + (index * 0.37) % 0.4)
		b.oval("Espuma", { x + math.cos(angle) * reach * size, y + (index % 2) * 0.12 * size, z + math.sin(angle) * reach * size }, { s, s * 0.9, s }, index % 3 == 2 and hex("#DDF3FA") or FOAM)
	end
end
-- Bolha de sabão com reflexo.
local function bubble(b, x, y, z, size)
	b.sink("Bolha", v(size, size, size) * b.scale, b.frame(x, y, z), WATER, Glass, Enum.PartType.Ball, { transparency = 0.45 })
	b.oval("Brilho", { x - size * 0.2, y + size * 0.24, z + size * 0.4 }, { size * 0.22, size * 0.16, size * 0.08 }, WHITE)
end

-- ---------- Cabeças ----------
-- Pato de borracha com óculos de natação na testa.
function heads.duck(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.36, 1.26, 1.26 }, DUCK)
	b.soft("Bico", { 0, -0.12, 0.72 }, { 0.72, 0.16, 0.5 }, BILL, rot(-8, 0, 0), 0.05)
	b.soft("Bico", { 0, -0.27, 0.66 }, { 0.56, 0.13, 0.38 }, hex("#E06A1C"), rot(6, 0, 0), 0.04)
	b.box("Topete", { 0, 0.68, -0.22 }, { 0.18, 0.34, 0.2 }, DUCK_DARK, rot(-34, 0, 0))
	b.box("Topete", { 0.02, 0.62, -0.42 }, { 0.16, 0.3, 0.18 }, DUCK_DARK, rot(-62, 0, 0))
	b.box("Tira", { 0, 0.44, -0.02 }, { 1.24, 0.13, 1.12 }, NILE)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Lente", { side * 0.25, 0.5, 0.52 }, 0.16, 0.44, NILE, rot(62, 0, 0))
		b.rod("Lente", { side * 0.25, 0.53, 0.58 }, 0.14, 0.32, WATER, rot(62, 0, 0), Glass)
		b.oval("Bochecha", { side * 0.5, -0.16, 0.42 }, { 0.22, 0.14, 0.12 }, hex("#FF9F5A"))
	end
	eyes(b, "duck")
end

-- Múmia de papel higiênico: rolo de papel com pano de faraó.
function heads.mummy(b)
	b.rod("Rolo", { 0, -0.02, 0 }, 1.24, 1.36, PAPER)
	for index, y in ipairs({ -0.42, -0.2, 0.34 }) do b.rod("Dobra", { 0, y, 0 }, 0.05, 1.39, PAPER_DARK, rot(index % 2 == 0 and 6 or -5, 0, 4)) end
	b.box("Fresta", { 0, 0.06, 0.6 }, { 1.0, 0.36, 0.2 }, hex("#4A3B33"))
	b.rod("Tubo", { 0, 0.62, 0 }, 0.1, 0.62, TUBE)
	b.rod("Tubo", { 0, 0.66, 0 }, 0.06, 0.44, hex("#5B3F29"))
	-- Pano listrado de faraó dos lados e no alto da testa.
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 3 do
			b.box("Pano", { side * (0.72 + index * 0.05), 0.36 - index * 0.28, 0.06 }, { 0.22, 0.28, 0.9 }, index % 2 == 0 and GOLD or NILE, rot(0, 0, side * 8))
		end
	end
	b.box("Pano", { 0, 0.44, 0.5 }, { 1.3, 0.24, 0.4 }, GOLD)
	b.box("Pano", { 0, 0.33, 0.6 }, { 1.24, 0.08, 0.24 }, NILE)
	b.box("Serpente", { 0, 0.68, 0.7 }, { 0.14, 0.32, 0.14 }, GOLD, rot(-12, 0, 0), Metal)
	b.oval("Serpente", { 0, 0.86, 0.72 }, { 0.22, 0.2, 0.2 }, RUBBER)
	-- Folha solta, picotada.
	b.box("Folha", { 0.34, -0.72, 0.68 }, { 0.5, 0.62, 0.04 }, PAPER, rot(-8, 0, -4))
	b.box("Picote", { 0.34, -0.72, 0.71 }, { 0.46, 0.03, 0.02 }, PAPER_DARK, rot(-8, 0, -4))
	eyes(b, "mummy")
end

-- Desentupidor-polvo: a borracha é a cabeça, o cabo é o chapéu.
function heads.plunger(b)
	for index, spec in ipairs({ { -0.44, 0.2, 1.64 }, { -0.26, 0.2, 1.52 }, { -0.04, 0.26, 1.4 }, { 0.2, 0.24, 1.2 }, { 0.4, 0.18, 0.92 }, { 0.56, 0.16, 0.56 } }) do
		b.rod("Borracha", { 0, spec[1], 0 }, spec[2], spec[3], index == 1 and RUBBER_DARK or RUBBER)
	end
	b.oval("Brilho", { -0.42, 0.3, 0.46 }, { 0.2, 0.3, 0.1 }, CUP, rot(0, -40, 24))
	b.rod("Cabo", { 0, 1.1, 0 }, 0.96, 0.24, WOOD, nil, Wood)
	b.oval("Cabo", { 0, 1.58, 0 }, { 0.32, 0.32, 0.32 }, WOOD, nil, Wood)
	b.rod("Virola", { 0, 0.7, 0 }, 0.12, 0.38, GOLD, nil, Metal)
	b.box("Boca", { 0, -0.34, 0.76 }, { 0.36, 0.1, 0.06 }, hex("#6E1C18"))
	b.oval("Lingua", { 0.04, -0.39, 0.78 }, { 0.2, 0.1, 0.06 }, CUP)
	for _, side in ipairs({ -1, 1 }) do b.oval("Bochecha", { side * 0.6, -0.26, 0.54 }, { 0.22, 0.14, 0.1 }, CUP) end
	eyes(b, "plunger")
end

-- Tiranossauro no banho: touca de bolinhas e bigode de espuma.
function heads.bathrex(b)
	b.soft("Cranio", { 0, 0.22, -0.12 }, { 1.16, 0.9, 1.1 }, REX, nil, 0.16)
	b.soft("Focinho", { 0, 0.02, 0.6 }, { 0.98, 0.52, 0.86 }, REX, nil, 0.12)
	b.soft("Queixo", { 0, -0.36, 0.42 }, { 0.86, 0.22, 0.94 }, hex("#46A374"), nil, 0.06)
	b.box("Boca", { 0, -0.24, 0.46 }, { 0.9, 0.08, 0.94 }, hex("#7A2F3A"))
	for index = -2, 2 do b.box("Dente", { index * 0.2, -0.24, 1.0 }, { 0.11, 0.14, 0.08 }, WHITE) end
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 1 do b.box("Dente", { side * 0.47, -0.24, 0.5 + index * 0.28 }, { 0.07, 0.14, 0.11 }, WHITE) end
		b.oval("Narina", { side * 0.24, 0.2, 1.0 }, { 0.13, 0.12, 0.08 }, hex("#2E7A55"))
		b.oval("Orbita", { side * 0.4, 0.42, 0.24 }, { 0.5, 0.5, 0.46 }, REX)
		b.oval("Bochecha", { side * 0.5, 0.0, 0.64 }, { 0.08, 0.16, 0.24 }, PINK)
	end
	-- Touca de banho com elástico franzido.
	b.oval("Touca", { 0, 0.78, -0.2 }, { 1.36, 0.86, 1.26 }, CAP)
	b.rod("Elastico", { 0, 0.62, -0.18 }, 0.13, 1.3, WHITE, rot(-8, 0, 0))
	for _, spec in ipairs({ { -0.36, 1.0, 0.2 }, { 0.3, 1.08, 0.14 }, { 0, 0.86, 0.4 }, { -0.5, 0.86, -0.2 }, { 0.54, 0.86, -0.16 } }) do
		b.oval("Bolinha", { spec[1], spec[2], spec[3] }, { 0.18, 0.18, 0.12 }, WHITE)
	end
	foam(b, 0.34, 1.1, 0.02, 0.34, 3)
	eyes(b, "bathrex")
end

-- Dom Chuveirante: elefante de turbante; a tromba é um chuveiro e as presas, torneiras.
function heads.shower(b, still)
	b.soft("Cabeca", { 0, 0.06, 0 }, { 1.4, 1.2, 1.1 }, ELE, nil, 0.24)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Orelha", { side * 1.02, 0.02, -0.2 }, { 0.84, 1.14, 0.2 }, ELE_DARK, rot(0, side * -18, side * 6), 0.07)
		b.soft("Orelha", { side * 1.02, 0.0, -0.1 }, { 0.56, 0.8, 0.12 }, hex("#F2B6C6"), rot(0, side * -18, side * 6), 0.04)
		-- Torneiras: a vermelha é quente, a azul é fria.
		b.rod("Torneira", { side * 0.4, -0.38, 0.66 }, 0.34, 0.17, GOLD, rot(90, 0, 0), Metal)
		b.oval("Torneira", { side * 0.4, -0.38, 0.88 }, { 0.32, 0.32, 0.16 }, side < 0 and RUBBER or NILE)
		b.box("Torneira", { side * 0.4, -0.38, 0.95 }, { 0.36, 0.09, 0.08 }, GOLD, rot(0, 0, 45), Metal)
		b.box("Torneira", { side * 0.4, -0.38, 0.95 }, { 0.36, 0.09, 0.08 }, GOLD, rot(0, 0, -45), Metal)
		b.box("Sobrancelha", { side * 0.38, 0.46, 0.6 }, { 0.36, 0.08, 0.1 }, hex("#4A6796"), rot(0, 0, side * -12))
	end
	-- Tromba cromada: sai, desce, sobe e vira ducha.
	b.soft("Tromba", { 0, -0.16, 0.62 }, { 0.4, 0.4, 0.4 }, ELE, nil, 0.1)
	b.rod("Tromba", { 0, -0.2, 0.96 }, 0.46, 0.27, STEEL, rot(78, 0, 0), Metal)
	b.rod("Tromba", { 0, -0.14, 1.22 }, 0.4, 0.25, STEEL, rot(20, 0, 0), Metal)
	b.rod("Anel", { 0, -0.2, 0.8 }, 0.1, 0.36, GOLD, rot(78, 0, 0), Metal)
	b.rod("Ducha", { 0, 0.04, 1.34 }, 0.16, 0.6, STEEL, rot(58, 0, 0), Metal)
	b.rod("Ducha", { 0, 0.0, 1.42 }, 0.06, 0.48, DARK, rot(58, 0, 0))
	if not still then
		for index = -1, 1 do b.oval("Gota", { index * 0.2, -0.24 - math.abs(index) * 0.14, 1.58 + math.abs(index) * 0.06 }, { 0.12, 0.22, 0.12 }, WATER) end
	end
	-- Turbante de toalha com broche.
	b.soft("Turbante", { 0, 0.72, -0.04 }, { 1.5, 0.36, 1.16 }, TOWEL, rot(0, 0, 4), 0.14)
	b.soft("Turbante", { 0.04, 1.0, -0.08 }, { 1.16, 0.36, 0.94 }, WHITE, rot(0, 0, -6), 0.14)
	b.soft("Turbante", { 0.1, 1.28, -0.12 }, { 0.7, 0.32, 0.62 }, TOWEL, rot(0, 0, -14), 0.12)
	b.oval("Broche", { 0, 0.76, 0.58 }, { 0.3, 0.36, 0.14 }, GOLD, nil, Metal)
	b.oval("Broche", { 0, 0.76, 0.64 }, { 0.17, 0.22, 0.1 }, RUBBER)
	eyes(b, "shower")
end

-- ---------- Ferramentas ----------
-- Emissor Patonildo: pistola d'água de pato.
function tools.duck(b)
	handle(b, false, NILE)
	b.rod("Tanque", { 0, 1.5, -0.3 }, 1.3, 0.8, WATER, nil, Glass, { transparency = 0.25 })
	b.rod("Agua", { 0, 1.3, -0.3 }, 0.84, 0.66, NILE)
	for _, y in ipairs({ 0.88, 2.14 }) do b.rod("Tampa", { 0, y, -0.3 }, 0.16, 0.92, DUCK_DARK) end
	b.soft("Casco", { 0, 1.6, 0.16 }, { 0.92, 1.5, 0.7 }, DUCK, nil, 0.16)
	b.rod("Cano", { 0, 2.9, -0.04 }, 1.3, 0.5, DUCK)
	for index = 0, 2 do b.rod("Anel", { 0, 2.56 + index * 0.42, -0.04 }, 0.13, 0.76 - index * 0.06, index % 2 == 0 and BILL or NILE) end
	b.rod("Bico", { 0, 3.72, -0.04 }, 0.36, 0.34, BILL)
	bubble(b, 0, 4.12, -0.04, 0.5)
	bubble(b, 0.36, 4.46, 0.06, 0.28)
	for _, side in ipairs({ -1, 1 }) do b.soft("Asa", { side * 0.66, 1.54, 0.04 }, { 0.2, 0.92, 0.72 }, DUCK_DARK, rot(0, 0, side * -14), 0.06) end
	heads.duck(child(b, 0, 2.16, 0.5, nil, 0.98))
	return 2, v(0, 4.3, 0), v(0, 2.6, 0), v(0, 4.3, 0)
end

-- Broca Papelúcio: rolo que se desenrola em ponta.
function tools.mummy(b)
	handle(b, false, GOLD)
	b.rod("Suporte", { 0, 1.02, 0 }, 0.26, 0.9, STEEL, nil, Metal)
	for _, side in ipairs({ -1, 1 }) do b.box("Suporte", { side * 0.84, 1.66, -0.14 }, { 0.14, 1.5, 0.24 }, STEEL, nil, Metal) end
	b.box("Suporte", { 0, 1.0, -0.14 }, { 1.8, 0.16, 0.24 }, STEEL, nil, Metal)
	for index = 0, 6 do
		local width = 1.1 - index * 0.15
		b.rod("Papel", { 0, 2.5 + index * 0.27, -0.06 }, 0.24, width, index % 2 == 0 and PAPER or PAPER_DARK, rot(index % 2 == 0 and 10 or -10, index * 45, 0))
	end
	b.rod("Ponta", { 0, 4.44, -0.06 }, 0.3, 0.16, GOLD, nil, Metal)
	b.box("Folha", { 0.62, 3.0, 0.1 }, { 0.56, 0.06, 0.5 }, PAPER, rot(0, 0, -34))
	b.box("Folha", { 0.96, 2.6, 0.1 }, { 0.5, 0.05, 0.5 }, PAPER, rot(0, 0, -62))
	heads.mummy(child(b, 0, 1.72, 0.18, nil, 1.0))
	return 1.8, v(0, 4.6, 0), v(0, 2.5, 0), v(0, 4.6, 0)
end

-- Martelo Desentupolvo: duas borrachas batem, o polvo segura.
function tools.plunger(b)
	handle(b, true, RUBBER)
	b.rod("Eixo", { 0, 2.5, -0.1 }, 1.6, 0.42, WOOD, rot(0, 0, 90), Wood)
	for _, side in ipairs({ -1, 1 }) do
		for index, spec in ipairs({ { 0.62, 0.2, 0.66 }, { 0.82, 0.22, 1.0 }, { 1.04, 0.24, 1.3 }, { 1.28, 0.26, 1.52 }, { 1.46, 0.12, 1.62 } }) do
			b.rod("Borracha", { side * spec[1], 2.5, -0.1 }, spec[2], spec[3], index == 5 and RUBBER_DARK or index % 2 == 0 and hex("#E55A4C") or RUBBER, rot(0, 0, 90))
		end
		b.rod("Vao", { side * 1.51, 2.5, -0.1 }, 0.06, 1.24, hex("#6E1C18"), rot(0, 0, 90))
		b.soft("Tentaculo", { side * 0.62, 2.12, 0.5 }, { 0.62, 0.22, 0.24 }, RUBBER, rot(0, 0, side * 24), 0.06)
		b.oval("Ventosa", { side * 0.9, 2.28, 0.6 }, { 0.24, 0.24, 0.14 }, CUP)
	end
	heads.plunger(child(b, 0, 2.66, 0.34, nil, 0.86))
	return 2.5, v(1.6, 2.5, 0), v(-1.5, 2.5, 0), v(1.5, 2.5, 0)
end

-- Emissor Chuveirante: ducha imperial com o elefante no registro.
function tools.shower(b)
	handle(b, false, NILE)
	b.rod("Base", { 0, 1.0, -0.1 }, 0.4, 1.0, GOLD, nil, Metal)
	b.rod("Cano", { 0, 2.3, -0.2 }, 2.6, 0.5, STEEL, nil, Metal)
	for index = 0, 5 do b.rod("Mangueira", { 0, 1.36 + index * 0.3, -0.2 }, 0.12, 0.62, index % 2 == 0 and GOLD or STEEL, rot(8, index * 40, 0), Metal) end
	b.rod("Ducha", { 0, 3.5, -0.1 }, 0.24, 0.9, GOLD, nil, Metal)
	b.rod("Ducha", { 0, 3.72, -0.1 }, 0.26, 1.4, STEEL, nil, Metal)
	b.rod("Ducha", { 0, 3.88, -0.1 }, 0.08, 1.2, DARK)
	for index = 0, 6 do
		local at = rot(0, index * 60, 0) * v(0, 0, index == 0 and 0 or 0.4)
		b.rod("Jato", { at.X, 4.24 + (index % 3) * 0.12, at.Z - 0.1 }, 0.5, 0.1, WATER, nil, Neon)
	end
	heads.shower(child(b, 0, 1.94, 0.42, nil, 0.92), true)
	return 2.2, v(0, 4.4, 0), v(0, 2.6, 0), v(0, 4.4, 0)
end

-- ---------- Mochilas ----------
-- Banheira de espuma com o pato dentro.
function packs.duck(b)
	straps(b, NILE)
	b.soft("Banheira", { 0, -0.5, 0.62 }, { 2.1, 1.0, 1.24 }, WHITE, nil, 0.2)
	b.soft("Borda", { 0, 0.02, 0.62 }, { 2.3, 0.2, 1.44 }, STEEL, nil, 0.06)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Pe", { side * 0.74, -1.12, 0.86 }, { 0.36, 0.34, 0.4 }, GOLD, nil, Metal)
		foam(b, side * 0.74, 0.22, 0.78, 0.66, 4)
	end
	gauge(b, { 0, -0.52, 1.28 }, NILE, 0.42, 0.78)
	b.oval("Corpo", { 0, 0.3, 0.58 }, { 1.3, 0.8, 1.1 }, DUCK)
	heads.duck(child(b, 0, 1.02, 0.66, nil, 1.1))
	bubble(b, -0.96, 1.0, 0.6, 0.44)
	bubble(b, 1.0, 1.44, 0.5, 0.32)
end

-- Sarcófago de rolos.
function packs.mummy(b)
	straps(b, NILE)
	b.soft("Sarcofago", { 0, -0.34, 0.46 }, { 1.86, 1.66, 0.94 }, GOLD, nil, 0.22)
	for index = 0, 2 do b.box("Faixa", { 0, -0.94 + index * 0.44, 0.46 }, { 1.9, 0.16, 0.98 }, NILE) end
	gauge(b, { 0, -0.42, 0.98 }, WATER, 0.42, 0.96)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Braco", { side * 0.46, 0.16, 1.0 }, { 0.82, 0.24, 0.22 }, PAPER, rot(0, 0, side * -28), 0.06)
		b.rod("Rolo", { side * 1.16, -0.7, 0.5 }, 0.62, 0.64, PAPER)
		b.rod("Tubo", { side * 1.16, -0.38, 0.5 }, 0.05, 0.26, TUBE)
		b.rod("Rolo", { side * 1.16, -0.04, 0.5 }, 0.6, 0.58, PAPER_DARK)
		b.rod("Tubo", { side * 1.16, 0.28, 0.5 }, 0.05, 0.24, TUBE)
	end
	heads.mummy(child(b, 0, 1.06, 0.5, nil, 1.12))
end

-- Caixa acoplada: o polvo saiu do encanamento.
function packs.plunger(b)
	straps(b, STEEL)
	b.soft("Caixa", { 0, -0.42, 0.52 }, { 1.9, 1.34, 0.96 }, WHITE, nil, 0.16)
	b.soft("Tampa", { 0, 0.3, 0.52 }, { 2.04, 0.2, 1.1 }, hex("#CFE9EF"), nil, 0.06)
	b.rod("Botao", { 0.64, -0.1, 1.02 }, 0.1, 0.34, STEEL, rot(90, 0, 0), Metal)
	gauge(b, { -0.5, -0.46, 1.02 }, NILE, 0.42, 0.84)
	b.rod("Cano", { 0.64, -1.24, 0.5 }, 0.4, 0.36, STEEL, nil, Metal)
	b.rod("Cano", { -0.64, -1.24, 0.5 }, 0.4, 0.36, STEEL, nil, Metal)
	for index, spec in ipairs({ { -0.98, 0.42, 34 }, { -0.5, 0.2, 80 }, { 0.5, 0.2, -80 }, { 0.98, 0.42, -34 } }) do
		b.soft("Tentaculo", { spec[1], spec[2], 0.98 }, { 0.74, 0.26, 0.26 }, index % 2 == 0 and hex("#E55A4C") or RUBBER, rot(0, 0, spec[3]), 0.07)
		b.oval("Ventosa", { spec[1] * 1.22, spec[2] - 0.22, 1.12 }, { 0.24, 0.24, 0.14 }, CUP)
	end
	heads.plunger(child(b, 0, 0.98, 0.6, nil, 1.06))
end

-- Box de luxo: cortina, azulejos e a caixa d'água do Dom Chuveirante.
function packs.shower(b)
	straps(b, GOLD)
	b.soft("Box", { 0, -0.36, 0.46 }, { 2.0, 1.6, 0.86 }, hex("#BFEAF0"), nil, 0.14)
	for x = -1, 1 do for y = -1, 1 do
		if x ~= 0 then b.box("Azulejo", { x * 0.68, -0.36 + y * 0.46, 0.9 }, { 0.42, 0.4, 0.05 }, (x + y) % 2 == 0 and WHITE or hex("#7FD0DE")) end
	end end
	gauge(b, { 0, -0.38, 0.94 }, WATER, 0.46, 1.1)
	b.rod("Varao", { 0, 0.52, 0.94 }, 2.4, 0.12, GOLD, rot(0, 0, 90), Metal)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 1 do b.soft("Cortina", { side * (1.02 - index * 0.2), -0.24, 0.98 + index % 2 * 0.06 }, { 0.2, 1.4, 0.16 }, index == 0 and CAP or WHITE, nil, 0.05) end
		b.oval("Pe", { side * 0.7, -1.24, 0.5 }, { 0.4, 0.34, 0.44 }, GOLD, nil, Metal)
	end
	heads.shower(child(b, 0, 1.2, 0.48, nil, 1.06))
	foam(b, -0.7, 0.66, 0.7, 0.5, 3)
	foam(b, 0.72, 0.66, 0.66, 0.5, 3)
end

-- ---------- Pets ----------
function pets.duck(k, b)
	local root = b.oval("Corpo", { 0, -0.52, -0.18 }, { 1.7, 1.18, 1.9 }, DUCK)
	b.oval("Peito", { 0, -0.5, 0.44 }, { 1.1, 0.86, 0.7 }, hex("#FFE27A"))
	b.head("duck", 0, 0.56, 0.24, 1.12)
	-- Boia listrada na cintura.
	b.rod("Boia", { 0, -0.62, -0.14 }, 0.34, 1.96, WHITE)
	for index = 0, 3 do
		local turn = rot(0, index * 90 + 45, 0)
		local at = turn * v(0, 0, 0.84)
		b.box("Boia", { at.X, -0.62, at.Z - 0.14 }, { 0.6, 0.37, 0.34 }, RUBBER, turn)
	end
	b.take()
	b.soft("Cauda", { 0, -0.12, -1.14 }, { 0.5, 0.24, 0.5 }, DUCK_DARK, rot(34, 0, 0), 0.06)
	k.swing(b.take(), b.at3(0, -0.3, -0.9), Vector3.yAxis, 0.4, 9)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Foot", v(0.46, 0.12, 0.66), b.frame(side * 0.36, -1.2, 0.18), BILL)
		b.take()
		b.soft("Asa", { side * 0.92, -0.3, -0.3 }, { 0.22, 0.5, 0.96 }, DUCK_DARK, rot(-14, 0, side * -10), 0.07)
		k.swing(b.take(), b.at3(side * 0.8, -0.1, -0.1), Vector3.zAxis, side * 0.4, 7)
	end
	return root
end

function pets.mummy(k, b)
	local root = b.soft("Corpo", { 0, -0.62, 0 }, { 0.96, 0.8, 0.8 }, PAPER, nil, 0.18)
	for index = 0, 2 do b.box("Faixa", { 0, -0.86 + index * 0.24, 0 }, { 1.0, 0.05, 0.84 }, PAPER_DARK, rot(0, 0, index % 2 == 0 and 8 or -9)) end
	b.box("Colar", { 0, -0.3, 0.06 }, { 1.06, 0.14, 0.86 }, GOLD, nil, Metal)
	b.head("mummy", 0, 0.52, 0, 1.16)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Foot", v(0.38, 0.34, 0.5), b.frame(side * 0.27, -1.1, 0.06), PAPER)
		b.take()
		-- Braços esticados de múmia.
		b.soft("Braco", { side * 0.56, -0.38, 0.62 }, { 0.28, 0.28, 1.0 }, PAPER, rot(-8, 0, 0), 0.07)
		b.box("Faixa", { side * 0.56, -0.35, 0.6 }, { 0.31, 0.31, 0.07 }, PAPER_DARK, rot(-8, 0, 0))
		b.oval("Mao", { side * 0.56, -0.28, 1.14 }, { 0.34, 0.32, 0.3 }, WHITE)
		k.swing(b.take(), b.at3(side * 0.56, -0.4, 0.1), Vector3.xAxis, 0.18, 3, side * 1.2)
	end
	b.take()
	-- Rabo de papel arrastando.
	b.box("Folha", { 0, -0.78, -0.62 }, { 0.6, 0.05, 0.6 }, PAPER, rot(-30, 0, 0))
	b.box("Folha", { 0, -1.02, -1.14 }, { 0.6, 0.05, 0.62 }, PAPER, rot(-16, 0, 0))
	b.box("Picote", { 0, -0.94, -0.86 }, { 0.6, 0.03, 0.05 }, PAPER_DARK)
	k.swing(b.take(), b.at3(0, -0.6, -0.4), Vector3.yAxis, 0.24, 4)
	return root
end

function pets.plunger(k, b)
	b.head("plunger", 0, 0.24, 0, 1.24)
	local root = k.model:GetChildren()[1]
	b.take()
	for index = 0, 7 do
		local turn = rot(0, index * 45 + 22.5, 0)
		local tone = index % 2 == 0 and RUBBER or hex("#E55A4C")
		for step, spec in ipairs({ { 0.62, -0.56, { 0.32, 0.62, 0.32 }, -20 }, { 0.94, -0.98, { 0.3, 0.28, 0.66 }, 8 }, { 1.3, -0.92, { 0.34, 0.34, 0.2 }, 0 } }) do
			local at = turn * v(0, 0, spec[1])
			b.soft(step == 3 and "Ventosa" or "Tentaculo", { at.X, spec[2], at.Z }, spec[3], step == 3 and CUP or tone, turn * rot(spec[4], 0, 0), 0.08)
		end
		k.swing(b.take(), b.at3(0, -0.4, 0), Vector3.yAxis, 0.13, 4, index * 1.7)
	end
	return root
end

function pets.bathrex(k, b)
	local root = b.soft("Corpo", { 0, -0.3, -0.3 }, { 1.16, 1.2, 1.24 }, REX, nil, 0.24)
	b.oval("Barriga", { 0, -0.4, 0.24 }, { 0.86, 1.0, 0.44 }, REX_LIGHT)
	b.head("bathrex", 0, 0.76, 0.26, 1.04)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Coxa", { side * 0.54, -0.74, -0.24 }, { 0.42, 0.66, 0.72 }, hex("#46A374"), nil, 0.12)
		k.part("Foot", v(0.44, 0.26, 0.78), b.frame(side * 0.56, -1.12, -0.04), REX)
		b.take()
		b.soft("Braco", { side * 0.6, -0.08, 0.42 }, { 0.2, 0.22, 0.46 }, REX, rot(24, 0, 0), 0.06)
		if side > 0 then -- escova de costas na mãozinha
			b.rod("Escova", { 0.6, 0.26, 0.72 }, 1.0, 0.11, WOOD, rot(-10, 0, -10), Wood)
			b.soft("Escova", { 0.69, 0.82, 0.62 }, { 0.36, 0.42, 0.18 }, WOOD, rot(-10, 0, -10), 0.05, Wood)
			b.box("Cerda", { 0.69, 0.82, 0.76 }, { 0.3, 0.36, 0.14 }, WATER, rot(-10, 0, -10))
		end
		k.swing(b.take(), b.at3(side * 0.6, -0.1, 0.2), Vector3.xAxis, 0.26, 4, side)
	end
	b.take()
	b.soft("Cauda", { 0, -0.5, -1.1 }, { 0.74, 0.6, 0.7 }, REX, rot(12, 0, 0), 0.14)
	b.soft("Cauda", { 0, -0.62, -1.6 }, { 0.5, 0.4, 0.6 }, REX, rot(6, 0, 0), 0.1)
	b.soft("Cauda", { 0, -0.6, -2.02 }, { 0.3, 0.26, 0.5 }, hex("#46A374"), rot(-14, 0, 0), 0.06)
	k.swing(b.take(), b.at3(0, -0.4, -0.8), Vector3.yAxis, 0.22, 3)
	foam(b, 0, 0.36, -0.86, 0.6, 4)
	foam(b, -0.62, -0.9, 0.42, 0.44, 3)
	b.take()
	bubble(b, -1.06, 0.7, 0.2, 0.4)
	bubble(b, -1.24, 1.2, -0.1, 0.26)
	k.swing(b.take(), b.at3(-0.4, 0.4, 0), Vector3.zAxis, 0.12, 2)
	return root
end

function pets.shower(k, b)
	local root = b.soft("Corpo", { 0, -0.42, -0.5 }, { 1.4, 1.1, 1.5 }, ELE, nil, 0.26)
	-- Manto de toalha com barra dourada.
	b.soft("Toalha", { 0, 0.06, -0.56 }, { 1.5, 0.3, 1.3 }, WHITE, nil, 0.1)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Toalha", { side * 0.75, -0.3, -0.56 }, { 0.1, 0.72, 1.2 }, WHITE, rot(0, 0, side * 4))
		b.box("Barra", { side * 0.78, -0.62, -0.56 }, { 0.1, 0.13, 1.22 }, GOLD, rot(0, 0, side * 4), Metal)
		for _, z in ipairs({ 0.0, -0.98 }) do
			k.part("Foot", v(0.46, 0.5, 0.5), b.frame(side * 0.42, -1.02, z), ELE)
			k.part("Foot", v(0.4, 0.12, 0.08), b.frame(side * 0.42, -1.18, z + 0.25), WHITE)
		end
	end
	b.head("shower", 0, 0.62, 0.42, 1.08)
	b.take()
	b.rod("Cauda", { 0, -0.3, -1.4 }, 0.6, 0.13, ELE_DARK, rot(-32, 0, 0))
	foam(b, 0, -0.02, -1.6, 0.36, 3)
	k.swing(b.take(), b.at3(0, -0.4, -1.2), Vector3.yAxis, 0.4, 5)
	bubble(b, 1.24, 0.9, 0.5, 0.36)
	bubble(b, -1.3, 0.5, 0.6, 0.28)
	bubble(b, 0.94, 1.5, 0.1, 0.22)
	k.swing(b.take(), b.at3(0, 0.4, 0), Vector3.yAxis, 0.3, 1.4)
	return root
end

return Bath
