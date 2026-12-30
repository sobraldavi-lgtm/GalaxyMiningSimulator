-- Bichos, ferramentas e mochilas de Lanchônia, o planeta-lanche (só apresentação).
-- Personagens originais: salsicha no pão, ouriço de batata frita, gato-sushi,
-- hipopótamo-hambúrguer e o Rei Coxinha. Mesmo pincel e mesmas regras de
-- BrainrotModels: frente em +Z, +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, CREAM = hex("#1B1A20"), hex("#FFFDF8"), hex("#F6ECD6")
local GOLD, STEEL, DARK, WOOD = hex("#FFC93C"), hex("#C9CED6"), hex("#2B2F36"), hex("#B98352")
local BUN, BUN_DARK, SEED = hex("#E8A24C"), hex("#C97F31"), hex("#FFF3D2")
local MUSTARD, KETCHUP, LETTUCE, CHEESE = hex("#FFC61F"), hex("#E0342B"), hex("#6DBE3F"), hex("#FFB52E")
local PATTY, FRY, FRY_DARK = hex("#6B3A24"), hex("#FFD25A"), hex("#F0B02E")
local SAUSAGE, SALMON, NORI = hex("#C9563A"), hex("#FF8A5C"), hex("#22352B")
local HIPPO, HIPPO_DARK, CRUST, CRUST_LIGHT = hex("#9A7FB5"), hex("#6E5688"), hex("#D98B2E"), hex("#F2B45A")
local PINK = hex("#F7A3A3")
local Metal, Neon, Glass, Wood = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local Snack = { heads = {}, tools = {}, packs = {}, pets = {} }
-- Olhos de cada cabeça: x, y, z, afastamento, tamanho.
Snack.eyes = {
	hotdog = { 0, 0.16, 0.43, 0.24, 0.42 }, fries = { 0, 0.04, 0.56, 0.25, 0.42 }, sushi = { 0, -0.08, 0.5, 0.32, 0.42 },
	hippo = { 0, 0.46, 0.5, 0.36, 0.44 }, coxinha = { 0, -0.02, 0.68, 0.27, 0.46 },
}
local heads, tools, packs, pets = Snack.heads, Snack.tools, Snack.packs, Snack.pets
local function eyes(b, look, aim)
	local e = Snack.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], aim or 0)
end
-- Zigue-zague de molho sobre uma superfície (plano XY na profundidade z).
local function squiggle(b, name, x0, x1, y, z, color, waves, height)
	local points = {}
	for index = 0, waves do table.insert(points, { x0 + (x1 - x0) * index / waves, y + (index % 2 == 0 and height or -height) }) end
	b.stroke(name, points, z, 0.13, 0.12, color)
end

-- ---------- Cabeças ----------
-- Salsichinha: focinho comprido, orelhas caídas e um topete de mostarda.
function heads.hotdog(b)
	b.soft("Cabeca", { 0, 0.08, 0 }, { 1.0, 0.9, 0.9 }, SAUSAGE)
	b.soft("Focinho", { 0, -0.18, 0.62 }, { 0.56, 0.42, 0.62 }, hex("#E07A50"), nil, 0.1)
	b.oval("Nariz", { 0, -0.02, 0.94 }, { 0.3, 0.22, 0.2 }, INK)
	b.box("Lingua", { 0.08, -0.46, 0.74 }, { 0.2, 0.26, 0.07 }, PINK, rot(-10, 0, 0))
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Orelha", { side * 0.6, -0.12, -0.02 }, { 0.24, 0.86, 0.5 }, hex("#8E3524"), rot(0, 0, side * 8), 0.08)
		b.oval("Bochecha", { side * 0.4, -0.12, 0.44 }, { 0.18, 0.12, 0.06 }, PINK)
	end
	for index, spec in ipairs({ { -0.22, 0.56, 0.1 }, { 0.02, 0.62, 0 }, { 0.24, 0.56, -0.1 } }) do
		b.box("Mostarda", { spec[1], spec[2], spec[3] }, { 0.36, 0.13, 0.16 }, MUSTARD, rot(0, index % 2 == 0 and -32 or 32, 0))
	end
	eyes(b, "hotdog")
end

-- Ouriço: carinha creme e espinhos que são batatas fritas.
function heads.fries(b)
	for row, spec in ipairs({ { 7, 0.98, -0.32, 0 }, { 6, 0.88, -0.06, 11 } }) do
		for index = 0, spec[1] - 1 do
			local lean = -78 + index * 156 / (spec[1] - 1) + spec[4]
			local reach = spec[2] - 0.12 * math.abs(index - (spec[1] - 1) / 2) / spec[1]
			b.box("Batata", { math.sin(rad(lean)) * reach * 0.86, 0.08 + math.cos(rad(lean)) * reach * 0.86, spec[3] }, { 0.24, 0.92, 0.24 },
				(index + row) % 2 == 0 and FRY or FRY_DARK, rot(-6, 0, -lean))
		end
	end
	b.oval("Cabeca", { 0, 0, 0.04 }, { 1.3, 1.16, 1.06 }, hex("#FFE9BC"))
	b.oval("Focinho", { 0, -0.2, 0.52 }, { 0.44, 0.32, 0.36 }, hex("#FFD79A"))
	b.oval("Nariz", { 0, -0.12, 0.72 }, { 0.22, 0.17, 0.14 }, INK)
	b.box("Boca", { 0, -0.36, 0.6 }, { 0.24, 0.05, 0.05 }, INK)
	for _, side in ipairs({ -1, 1 }) do b.oval("Bochecha", { side * 0.44, -0.2, 0.44 }, { 0.22, 0.14, 0.1 }, PINK) end
	eyes(b, "fries")
end

-- Gato-sushi: cabeça de arroz, manta de salmão e uma faixa de alga.
function heads.sushi(b)
	b.soft("Arroz", { 0, -0.12, 0 }, { 1.5, 0.92, 0.98 }, WHITE, nil, 0.18)
	for index, spec in ipairs({ { -0.62, -0.42 }, { 0.6, -0.3 }, { 0.1, -0.5 }, { -0.66, 0.12 }, { 0.66, 0.14 } }) do
		b.oval("Grao", { spec[1], spec[2], 0.46 }, { 0.2, 0.11, 0.1 }, CREAM, rot(0, 0, index * 47))
	end
	b.soft("Salmao", { 0, 0.44, 0.02 }, { 1.66, 0.34, 1.12 }, SALMON, nil, 0.09)
	for index = -1, 1 do b.box("Veio", { index * 0.46, 0.45, 0.02 }, { 0.09, 0.36, 1.13 }, hex("#FFD9C4"), rot(0, 0, 16)) end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Orelha", { side * 0.52, 0.66, 0.1 }, { 0.44, 0.44, 0.24 }, SALMON, rot(0, 0, 45 + side * 8))
		b.box("Orelha", { side * 0.52, 0.68, 0.23 }, { 0.24, 0.24, 0.04 }, hex("#FFD9C4"), rot(0, 0, 45 + side * 8))
		for _, y in ipairs({ -0.2, -0.36 }) do b.box("Bigode", { side * 0.8, y, 0.42 }, { 0.42, 0.04, 0.04 }, NORI, rot(0, 0, side * (y + 0.28) * 120)) end
		b.oval("Bochecha", { side * 0.58, -0.32, 0.48 }, { 0.22, 0.13, 0.08 }, PINK)
	end
	b.box("Nariz", { 0, -0.26, 0.51 }, { 0.15, 0.1, 0.06 }, hex("#F28CA6"))
	for _, side in ipairs({ -1, 1 }) do b.box("Boca", { side * 0.08, -0.37, 0.5 }, { 0.18, 0.05, 0.04 }, INK, rot(0, 0, side * 22)) end
	eyes(b, "sushi")
end

-- Hipopótamo-hambúrguer: a boca aberta é o sanduíche.
function heads.hippo(b, slim)
	b.soft("Cabeca", { 0, 0.32, -0.16 }, { 1.3, 0.86, 1.0 }, HIPPO)
	b.soft("Focinho", { 0, 0.1, 0.42 }, { 1.5, 0.56, 0.96 }, HIPPO, nil, 0.15)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.36, 0.26, 0.86 }, { 0.18, 0.2, 0.12 }, HIPPO_DARK)
		b.box("Dente", { side * 0.5, -0.26, 0.8 }, { 0.2, 0.26, 0.16 }, WHITE)
		b.oval("Orelha", { side * 0.62, 0.72, -0.28 }, { 0.34, 0.4, 0.2 }, HIPPO_DARK)
	end
	b.soft("Alface", { 0, -0.24, 0.24 }, { 1.62, 0.12, 1.36 }, LETTUCE, rot(0, 4, 0), 0.04)
	b.box("Alface", { -0.3, -0.31, 0.92 }, { 0.5, 0.2, 0.08 }, LETTUCE, rot(0, 0, 10))
	b.box("Alface", { 0.36, -0.3, 0.92 }, { 0.42, 0.18, 0.08 }, hex("#8AD15A"), rot(0, 0, -12))
	b.soft("Carne", { 0, -0.42, 0.22 }, { 1.5, 0.26, 1.26 }, PATTY, nil, 0.08)
	b.box("Queijo", { 0.1, -0.53, 0.24 }, { 1.3, 0.07, 1.3 }, CHEESE, rot(0, 12, 0))
	b.box("Queijo", { 0.34, -0.64, 0.9 }, { 0.34, 0.24, 0.06 }, CHEESE, rot(0, 12, 45))
	b.soft("Pao", { 0, -0.7, 0.2 }, { 1.52, 0.32, 1.28 }, BUN, nil, 0.1)
	if not slim then
		-- Pão de cima usado como boina, com gergelim.
		b.oval("Pao", { 0.04, 0.84, -0.22 }, { 1.24, 0.7, 1.1 }, BUN, rot(0, 0, -6))
		for index, spec in ipairs({ { -0.3, 1.08, 0.12 }, { 0.05, 1.16, 0.06 }, { 0.38, 1.02, 0.1 }, { -0.1, 1.0, 0.27 }, { 0.22, 0.98, 0.27 } }) do
			b.oval("Gergelim", { spec[1], spec[2], spec[3] }, { 0.12, 0.09, 0.07 }, SEED, rot(0, 0, index * 40))
		end
	end
	eyes(b, "hippo")
end

-- Rei Coxinha: gota empanada, coroa na pontinha e bigode de majestade.
function heads.coxinha(b)
	b.oval("Massa", { 0, -0.2, 0 }, { 1.62, 1.34, 1.5 }, CRUST)
	b.oval("Massa", { 0, 0.24, -0.02 }, { 1.24, 1.3, 1.16 }, CRUST)
	b.oval("Massa", { 0, 0.66, -0.03 }, { 0.8, 1.16, 0.76 }, hex("#E39B3A"))
	b.oval("Massa", { 0, 1.04, -0.03 }, { 0.42, 0.86, 0.42 }, hex("#E39B3A"))
	for index = 0, 10 do -- farelo crocante
		local angle, y = index * 137, -0.62 + index * 0.13
		local reach = y < 0 and 0.77 or 0.7 - y * 0.36
		local at = rot(0, angle, 0) * v(0, 0, reach)
		if not (at.Z > 0.3 and math.abs(at.X) < 0.5 and y < 0.3) then
			b.box("Farelo", { at.X, y, at.Z * 0.94 }, { 0.17, 0.13, 0.1 }, index % 2 == 0 and CRUST_LIGHT or hex("#B96A1C"), rot(0, angle, index * 31))
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Bigode", { side * 0.18, -0.36, 0.74 }, { 0.34, 0.13, 0.1 }, hex("#5B2F16"), rot(0, 0, side * -12))
		b.box("Bigode", { side * 0.4, -0.31, 0.7 }, { 0.22, 0.1, 0.08 }, hex("#5B2F16"), rot(0, 0, side * 46))
		b.oval("Bochecha", { side * 0.56, -0.24, 0.6 }, { 0.22, 0.14, 0.1 }, hex("#F08A5A"))
	end
	b.rod("Coroa", { 0, 1.02, -0.03 }, 0.2, 0.66, GOLD, nil, Metal)
	for index = 0, 4 do
		local at = rot(0, index * 72, 0) * v(0, 0, 0.29)
		b.box("Coroa", { at.X, 1.22, at.Z - 0.03 }, { 0.2, 0.2, 0.08 }, GOLD, rot(0, index * 72, 0) * rot(0, 0, 45), Metal)
		b.oval("Joia", { at.X * 1.12, 1.03, at.Z * 1.12 - 0.03 }, { 0.12, 0.12, 0.12 }, index % 2 == 0 and KETCHUP or LETTUCE)
	end
	eyes(b, "coxinha")
end

-- ---------- Ferramentas ----------
-- Broca Salsichau: um espetinho giratório com molho em espiral.
function tools.hotdog(b)
	handle(b, false, KETCHUP)
	b.soft("Pao", { 0, 1.5, -0.1 }, { 1.3, 1.5, 1.0 }, BUN, nil, 0.22)
	b.soft("Pao", { 0, 1.5, 0.1 }, { 0.8, 1.52, 1.0 }, CREAM, nil, 0.2)
	b.rod("Anel", { 0, 2.34, 0 }, 0.2, 1.12, STEEL, nil, Metal)
	for index = 0, 4 do
		local width = 0.86 - index * 0.13
		b.rod("Salsicha", { 0, 2.62 + index * 0.38, 0 }, 0.4, width, index % 2 == 0 and SAUSAGE or hex("#DB6A48"))
		b.rod("Mostarda", { 0, 2.8 + index * 0.38, 0 }, 0.13, width + 0.1, MUSTARD, rot(14, index * 50, 10))
	end
	b.rod("Palito", { 0, 4.56, 0 }, 0.4, 0.14, WOOD, nil, Wood)
	heads.hotdog(child(b, 0, 1.66, 0.62, nil, 0.92))
	return 1.7, v(0, 4.7, 0), v(0, 2.5, 0), v(0, 4.7, 0)
end

-- Lâmina Sashimiau: faca de sushiman, com o gato de guarda-mão.
function tools.sushi(b)
	handle(b, true, NORI)
	b.soft("Lamina", { 0.1, 3.3, -0.06 }, { 1.0, 2.0, 0.16 }, STEEL, nil, 0.05, Metal)
	b.box("Lamina", { 0.02, 4.4, -0.06 }, { 0.72, 0.72, 0.15 }, STEEL, rot(0, 0, 45), Metal)
	b.box("Fio", { 0.6, 3.3, -0.06 }, { 0.12, 2.0, 0.08 }, WHITE, nil, Metal)
	b.box("Ideograma", { -0.12, 3.7, 0.05 }, { 0.32, 0.07, 0.04 }, KETCHUP)
	b.box("Ideograma", { -0.12, 3.56, 0.05 }, { 0.07, 0.36, 0.04 }, KETCHUP)
	b.rod("Hashi", { -0.86, 3.1, -0.1 }, 2.5, 0.12, KETCHUP, rot(0, 0, 14))
	b.rod("Hashi", { -1.08, 3.0, -0.1 }, 2.5, 0.12, WOOD, rot(0, 0, 20), Wood)
	b.oval("Wasabi", { 0.92, 2.42, 0.12 }, { 0.5, 0.36, 0.46 }, hex("#9BCB4A"))
	heads.sushi(child(b, 0, 2.18, 0.28, nil, 1.08))
	return 2.4, v(0.3, 4.8, 0), v(0.1, 2.6, 0), v(0.2, 4.8, 0)
end

-- Martelo Hipoburger: dois pães são as faces da marreta.
function tools.hippo(b)
	handle(b, true, LETTUCE)
	b.rod("Carne", { 0, 2.6, -0.1 }, 0.5, 1.5, PATTY, rot(0, 0, 90))
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Alface", { side * 0.36, 2.6, -0.1 }, 0.16, 1.74, LETTUCE, rot(0, 0, 90))
		b.rod("Queijo", { side * 0.5, 2.6, -0.1 }, 0.12, 1.6, CHEESE, rot(0, 0, 90))
		b.rod("Pao", { side * 0.78, 2.6, -0.1 }, 0.46, 1.62, BUN, rot(0, 0, 90))
		b.oval("Pao", { side * 1.0, 2.6, -0.1 }, { 0.8, 1.6, 1.6 }, BUN)
		for index = 0, 4 do
			local at = rot(index * 72, 0, 0) * v(0, 0.42, 0)
			b.oval("Gergelim", { side * 1.34, 2.6 + at.Y, -0.1 + at.Z }, { 0.08, 0.15, 0.1 }, SEED)
		end
	end
	b.box("Queijo", { 0.3, 1.86, 0.5 }, { 0.3, 0.3, 0.08 }, CHEESE, rot(0, 0, 45))
	heads.hippo(child(b, 0, 2.94, 0.5, nil, 0.84))
	return 2.6, v(1.4, 2.6, 0), v(-1.3, 2.6, 0), v(1.3, 2.6, 0)
end

-- Picareta Coxinha Real: duas coxinhas de osso para fora e o rei no meio.
function tools.coxinha(b)
	handle(b, true, hex("#7A2E8E"))
	b.soft("Encaixe", { 0, 2.0, 0 }, { 0.9, 0.36, 0.7 }, GOLD, nil, 0.08, Metal)
	for _, side in ipairs({ -1, 1 }) do
		for index, spec in ipairs({ { 0.72, 2.72, 1.0, 1.1, -10 }, { 1.24, 2.62, 0.96, 0.82, -22 }, { 1.66, 2.4, 0.8, 0.54, -36 } }) do
			b.oval("Massa", { side * spec[1], spec[2], 0 }, { spec[3], spec[4], spec[4] }, index % 2 == 0 and CRUST_LIGHT or CRUST, rot(0, 0, side * spec[5]))
		end
		for index, spec in ipairs({ { 1.98, 2.1, 0.5, 0.26, -46 }, { 2.24, 1.8, 0.42, 0.16, -54 } }) do
			b.box("Osso", { side * spec[1], spec[2], 0 }, { spec[3], spec[4], spec[4] }, index == 1 and CREAM or STEEL, rot(0, 0, side * spec[5]), index == 1 and nil or Metal)
		end
		b.box("Farelo", { side * 0.94, 3.14, 0.24 }, { 0.2, 0.14, 0.14 }, hex("#B96A1C"), rot(0, 0, side * 24))
	end
	heads.coxinha(child(b, 0, 2.96, 0.18, nil, 1.02))
	return 2.8, v(2.3, 2.1, 0), v(-2.2, 1.9, 0), v(2.2, 1.9, 0)
end

-- ---------- Mochilas ----------
-- Pão de cachorro-quente com o cachorro dormindo de comprido.
function packs.hotdog(b)
	straps(b, KETCHUP)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pao", { side * 0.62, -0.1, 0.46 }, { 0.66, 1.9, 1.0 }, BUN, rot(0, 0, side * 3), 0.2)
		b.box("Miolo", { side * 0.34, -0.1, 0.8 }, { 0.2, 1.7, 0.42 }, CREAM)
	end
	b.soft("Salsicha", { 0, -0.2, 0.86 }, { 0.72, 2.0, 0.74 }, SAUSAGE, nil, 0.2)
	b.oval("Salsicha", { 0, -1.2, 0.86 }, { 0.7, 0.5, 0.7 }, hex("#DB6A48"))
	for index = 0, 3 do b.box("Mostarda", { 0, -0.82 + index * 0.2, 1.25 }, { 0.54, 0.12, 0.08 }, MUSTARD, rot(0, 0, index % 2 == 0 and 20 or -20)) end
	gauge(b, { -0.72, -0.1, 1.0 }, MUSTARD, 0.36, 0.9)
	heads.hotdog(child(b, 0, 1.02, 0.86, nil, 1.0))
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pata", { side * 0.42, 0.36, 1.22 }, { 0.26, 0.3, 0.26 }, SAUSAGE, nil, 0.06)
		b.shoe({ side * 0.42, -1.6, 0.6 }, side < 0 and MUSTARD or KETCHUP, 0.72)
	end
end

-- Caixinha de fritas com o ouriço espiando.
function packs.fries(b)
	straps(b, KETCHUP)
	for index = -3, 3 do
		b.box("Batata", { index * 0.27, 0.86 + (index % 2) * 0.22, 0.26 }, { 0.24, 1.5, 0.24 }, index % 2 == 0 and FRY or FRY_DARK, rot(0, 0, index * -5))
	end
	b.soft("Caixa", { 0, -0.36, 0.5 }, { 1.8, 1.4, 0.94 }, KETCHUP, nil, 0.12)
	b.soft("Caixa", { 0, -0.96, 0.5 }, { 1.56, 0.4, 0.86 }, hex("#B3241D"), nil, 0.1)
	for index = -1, 1 do b.box("Listra", { index * 0.56, -0.36, 0.98 }, { 0.22, 1.3, 0.04 }, WHITE) end
	gauge(b, { 0, -0.52, 1.02 }, FRY, 0.42, 0.84)
	heads.fries(child(b, 0, 0.72, 0.72, nil, 1.02))
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Pata", { side * 0.52, 0.3, 1.04 }, { 0.3, 0.24, 0.26 }, hex("#FFE9BC"))
		b.rod("Copo", { side * 1.2, -0.5, 0.5 }, 0.8, 0.5, side < 0 and WHITE or CHEESE)
		b.rod("Tampa", { side * 1.2, -0.06, 0.5 }, 0.1, 0.56, side < 0 and KETCHUP or LETTUCE)
		b.rod("Canudo", { side * 1.24, 0.26, 0.5 }, 0.6, 0.1, side < 0 and WHITE or KETCHUP, rot(0, 0, side * -12))
	end
end

-- Hambúrguer completo: o hipopótamo é o recheio.
function packs.hippo(b)
	straps(b, HIPPO_DARK)
	b.soft("Pao", { 0, -0.86, 0.6 }, { 2.0, 0.5, 1.4 }, BUN, nil, 0.16)
	b.soft("Queijo", { 0, -0.56, 0.6 }, { 2.04, 0.12, 1.44 }, CHEESE, nil, 0.04)
	b.soft("Carne", { 0, -0.34, 0.6 }, { 1.96, 0.36, 1.38 }, PATTY, nil, 0.1)
	b.soft("Alface", { 0, -0.1, 0.6 }, { 2.12, 0.14, 1.5 }, LETTUCE, nil, 0.05)
	b.soft("Tomate", { 0, 0.04, 0.6 }, { 1.9, 0.16, 1.34 }, KETCHUP, nil, 0.05)
	for index, x in ipairs({ -0.7, 0.72 }) do
		b.box("Queijo", { x, -0.68, 1.31 }, { 0.3, 0.3, 0.06 }, CHEESE, rot(0, 0, 45))
		b.box("Alface", { x * 0.7, -0.16, 1.36 }, { 0.5, 0.2, 0.08 }, LETTUCE, rot(0, 0, index == 1 and 10 or -10))
	end
	gauge(b, { 0, -0.5, 1.36 }, CHEESE, 0.42, 0.86)
	heads.hippo(child(b, 0, 0.92, 0.6, nil, 1.05))
	b.rod("Palito", { 0.8, 1.6, 0.2 }, 1.2, 0.08, WOOD, rot(0, 0, -14), Wood)
	b.oval("Azeitona", { 0.94, 2.16, 0.2 }, { 0.3, 0.34, 0.3 }, hex("#8FA23A"))
end

-- Trono do Rei Coxinha: manto, almofada e pote de catupiry dourado.
function packs.coxinha(b)
	straps(b, hex("#7A2E8E"))
	b.soft("Manto", { 0, -0.1, 0.34 }, { 2.1, 2.1, 0.5 }, hex("#B0232F"), nil, 0.16)
	b.soft("Arminho", { 0, -1.12, 0.36 }, { 2.2, 0.26, 0.62 }, WHITE, nil, 0.07)
	for index = -2, 2 do b.box("Arminho", { index * 0.42, -1.12, 0.69 }, { 0.09, 0.14, 0.04 }, INK) end
	b.soft("Pote", { 0, -0.62, 0.8 }, { 1.4, 0.86, 0.7 }, GOLD, nil, 0.14, Metal)
	gauge(b, { 0, -0.62, 1.18 }, hex("#FFF1A0"), 0.42, 0.72)
	heads.coxinha(child(b, 0, 0.62, 0.72, nil, 1.12))
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Coluna", { side * 1.12, 0.1, 0.36 }, 2.3, 0.2, GOLD, nil, Metal)
		b.oval("Bola", { side * 1.12, 1.34, 0.36 }, { 0.36, 0.36, 0.36 }, GOLD, nil, Metal)
		b.soft("Braco", { side * 0.92, 0.18, 1.02 }, { 0.44, 0.2, 0.2 }, CRUST, rot(0, 0, side * 24), 0.05)
	end
	b.rod("Cetro", { 1.22, 0.62, 1.16 }, 1.5, 0.12, GOLD, rot(0, 0, -8), Metal)
	b.oval("Azeitona", { 1.33, 1.42, 1.16 }, { 0.36, 0.42, 0.36 }, hex("#8FA23A"))
	b.oval("Azeitona", { 1.33, 1.62, 1.2 }, { 0.14, 0.12, 0.14 }, KETCHUP)
end

-- ---------- Pets ----------
-- b = pincel do pet (PetModels): b.head(look, x, y, z, escala) desenha a cabeça com
-- olhos que piscam; b.take() pega as últimas peças para k.swing.
function pets.hotdog(k, b)
	local root = b.soft("Corpo", { 0, -0.42, -0.36 }, { 0.8, 0.8, 2.3 }, SAUSAGE, nil, 0.2)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pao", { side * 0.52, -0.52, -0.36 }, { 0.42, 0.86, 1.9 }, BUN, rot(0, 0, side * 10), 0.14)
		b.box("Miolo", { side * 0.38, -0.12, -0.36 }, { 0.2, 0.12, 1.7 }, CREAM)
		for _, z in ipairs({ 0.36, -1.06 }) do k.part("Foot", v(0.32, 0.34, 0.4), b.frame(side * 0.4, -1.08, z), hex("#8E3524")) end
	end
	for index = 0, 5 do b.box("Mostarda", { 0, 0.02, 0.36 - index * 0.28 }, { 0.5, 0.13, 0.16 }, MUSTARD, rot(0, index % 2 == 0 and 34 or -34, 0)) end
	b.head("hotdog", 0, 0.42, 0.74, 1.16)
	b.take()
	b.rod("Cauda", { 0, -0.06, -1.66 }, 0.72, 0.2, SAUSAGE, rot(-38, 0, 0))
	b.oval("Cauda", { 0, 0.22, -1.88 }, { 0.24, 0.24, 0.24 }, KETCHUP)
	k.swing(b.take(), b.at3(0, -0.3, -1.4), Vector3.yAxis, 0.5, 9)
	return root
end

function pets.fries(k, b)
	local root = b.soft("Caixa", { 0, -0.52, -0.1 }, { 1.44, 0.96, 1.16 }, KETCHUP, nil, 0.12)
	for index = -1, 1 do b.box("Listra", { index * 0.44, -0.52, 0.49 }, { 0.18, 0.9, 0.04 }, WHITE) end
	for index = -1, 1 do b.box("Listra", { index * 0.44, -0.52, -0.69 }, { 0.18, 0.9, 0.04 }, WHITE) end
	b.box("Borda", { 0, -0.06, -0.1 }, { 1.52, 0.12, 1.24 }, hex("#B3241D"))
	b.head("fries", 0, 0.5, 0.06, 1.16)
	b.take()
	for row = 0, 2 do -- espinhos de batata nas costas
		for index = -2, 2 do
			b.box("Batata", { index * 0.28, 0.42 - row * 0.02, -0.4 - row * 0.24 }, { 0.22, 1.0 - row * 0.2, 0.22 }, (index + row) % 2 == 0 and FRY or FRY_DARK, rot(-14 - row * 16, 0, index * -9))
		end
	end
	k.swing(b.take(), b.at3(0, -0.1, -0.4), Vector3.zAxis, 0.05, 5)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.24, -0.42 }) do k.part("Foot", v(0.38, 0.3, 0.42), b.frame(side * 0.4, -1.12, z), hex("#FFE9BC")) end
		b.oval("Mao", { side * 0.76, -0.3, 0.42 }, { 0.3, 0.26, 0.3 }, hex("#FFE9BC"))
	end
	return root
end

function pets.sushi(k, b)
	local root = b.soft("Corpo", { 0, -0.56, -0.28 }, { 1.24, 0.82, 1.4 }, WHITE, nil, 0.2)
	b.soft("Salmao", { 0, -0.14, -0.3 }, { 1.36, 0.24, 1.5 }, SALMON, nil, 0.08)
	for index = -1, 1 do b.box("Veio", { 0, -0.12, -0.3 + index * 0.44 }, { 1.37, 0.25, 0.09 }, hex("#FFD9C4"), rot(0, 14, 0)) end
	b.box("Alga", { 0, -0.5, -0.5 }, { 1.4, 1.0, 0.36 }, NORI)
	b.head("sushi", 0, 0.56, 0.32, 1.12)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.24, -0.76 }) do k.part("Foot", v(0.34, 0.32, 0.38), b.frame(side * 0.36, -1.1, z), WHITE) end
	end
	b.take()
	b.rod("Cauda", { 0, 0.06, -1.1 }, 0.8, 0.24, SALMON, rot(-24, 0, 0))
	b.rod("Cauda", { 0, 0.62, -1.18 }, 0.5, 0.22, hex("#FFD9C4"), rot(14, 0, 0))
	b.oval("Wasabi", { 0, 0.94, -1.1 }, { 0.32, 0.32, 0.32 }, hex("#9BCB4A"))
	k.swing(b.take(), b.at3(0, -0.3, -0.95), Vector3.zAxis, 0.3, 2.6)
	-- Hashi nas costas, em bainha de espadachim.
	b.rod("Hashi", { -0.36, 0.3, -0.86 }, 2.0, 0.11, KETCHUP, rot(0, 0, 38))
	b.rod("Hashi", { 0.36, 0.3, -0.92 }, 2.0, 0.11, WOOD, rot(0, 0, -38), Wood)
	return root
end

function pets.hippo(k, b)
	local root = b.soft("Corpo", { 0, -0.5, -0.5 }, { 1.6, 1.06, 1.7 }, HIPPO, nil, 0.26)
	b.soft("Alface", { 0, -0.24, -0.5 }, { 1.74, 0.14, 1.84 }, LETTUCE, nil, 0.05)
	b.soft("Queijo", { 0, -0.12, -0.5 }, { 1.66, 0.12, 1.76 }, CHEESE, nil, 0.04)
	b.oval("Pao", { 0, 0.04, -0.56 }, { 1.64, 0.7, 1.74 }, BUN)
	for index = 0, 6 do
		local at = rot(0, index * 51, 0) * v(0, 0, 0.44)
		b.oval("Gergelim", { at.X, 0.35, -0.6 + at.Z }, { 0.14, 0.07, 0.1 }, SEED, rot(0, index * 40, 0))
	end
	b.head("hippo", 0, 0.44, 0.56, 1.1)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.16, -0.96 }) do
			k.part("Foot", v(0.5, 0.42, 0.52), b.frame(side * 0.46, -1.06, z), HIPPO)
			k.part("Foot", v(0.4, 0.12, 0.08), b.frame(side * 0.46, -1.2, z + 0.26), WHITE)
		end
	end
	b.take()
	b.rod("Cauda", { 0, -0.24, -1.46 }, 0.4, 0.14, HIPPO_DARK, rot(-50, 0, 0))
	b.oval("Cauda", { 0, -0.1, -1.62 }, { 0.22, 0.22, 0.22 }, KETCHUP)
	k.swing(b.take(), b.at3(0, -0.36, -1.32), Vector3.yAxis, 0.6, 10)
	return root
end

function pets.coxinha(k, b)
	b.head("coxinha", 0, 0.06, 0, 1.22)
	local root = k.model:GetChildren()[1]
	b.take()
	-- Manto de arminho nas costas.
	b.soft("Manto", { 0, -0.3, -0.92 }, { 1.7, 1.5, 0.22 }, hex("#B0232F"), rot(10, 0, 0), 0.06)
	b.soft("Arminho", { 0, -1.0, -1.06 }, { 1.84, 0.24, 0.32 }, WHITE, rot(10, 0, 0), 0.06)
	for index = -1, 1 do b.box("Arminho", { index * 0.5, -1.0, -1.24 }, { 0.09, 0.14, 0.04 }, INK) end
	k.swing(b.take(), b.at3(0, 0.36, -0.8), Vector3.xAxis, 0.12, 3)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Perna", { side * 0.36, -0.92, 0 }, 0.4, 0.2, CRUST)
		k.part("Foot", v(0.46, 0.22, 0.66), b.frame(side * 0.38, -1.14, 0.12), hex("#7A2E8E"))
		k.part("Foot", v(0.2, 0.2, 0.2), b.frame(side * 0.38, -1.06, 0.48), GOLD, Metal)
		b.take()
		b.soft("Braco", { side * 1.06, -0.16, 0.3 }, { 0.56, 0.22, 0.24 }, CRUST, rot(0, 0, side * 18), 0.06)
		b.oval("Mao", { side * 1.36, -0.04, 0.36 }, { 0.32, 0.3, 0.32 }, CRUST_LIGHT)
		if side > 0 then -- cetro: palito com azeitona
			b.rod("Cetro", { 1.4, 0.3, 0.44 }, 1.7, 0.1, GOLD, rot(0, 0, -6), Metal)
			b.oval("Azeitona", { 1.49, 1.18, 0.44 }, { 0.36, 0.44, 0.36 }, hex("#8FA23A"))
			b.oval("Azeitona", { 1.49, 1.4, 0.48 }, { 0.14, 0.12, 0.14 }, KETCHUP)
		end
		k.swing(b.take(), b.at3(side * 0.8, -0.2, 0.2), Vector3.zAxis, 0.2, 3.2, side)
	end
	return root
end

return Snack
