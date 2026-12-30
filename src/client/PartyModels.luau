-- Bichos, ferramentas e mochilas de Festolândia, o planeta-festa (só apresentação).
-- Personagens originais: cachorro de bexiga, tucano-língua-de-sogra, tatu-presente,
-- unicórnio-pinhata e um bolo que não quer ser cortado. Mesmo pincel de
-- BrainrotModels: frente em +Z, +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, DARK, STEEL = hex("#1B1A20"), hex("#FFFDF8"), hex("#2B2F36"), hex("#C9CED6")
local RED, RED_DARK, GOLD, TEAL, PINK, BLUE = hex("#F0443E"), hex("#B82A2C"), hex("#FFC93C"), hex("#35C2B0"), hex("#FF7BB8"), hex("#4F86F0")
local TEAL_DARK, LIME, BLUSH = hex("#1F8478"), hex("#9ADB4A"), hex("#F7A3A3")
local PLUME, BILL, CREAM, SPONGE, CHOCO = hex("#2B2F36"), hex("#FF9A2E"), hex("#FFF6E6"), hex("#FFD9E6"), hex("#6B3A22")
local FLAME = hex("#FFB33C")
local Metal, Neon, Smooth = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.SmoothPlastic
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
local PARTY = { RED, GOLD, TEAL, PINK, BLUE }

local Party = { heads = {}, tools = {}, packs = {}, pets = {} }
Party.eyes = {
	balloondog = { 0, 0.2, 0.36, 0.25, 0.4 }, toucan = { 0, 0.2, 0.46, 0.31, 0.46 }, gift = { 0, 0.14, 0.42, 0.28, 0.42 },
	pinata = { 0, 0.12, 0.46, 0.32, 0.46 }, cake = { 0, 0.08, 0.86, 0.32, 0.5 },
}
local heads, tools, packs, pets = Party.heads, Party.tools, Party.packs, Party.pets
local function eyes(b, look, aim)
	local e = Party.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], aim or 0)
end
-- Gomo de bexiga: elipse brilhante com um reflexo.
local function gomo(b, x, y, z, w, h, d, color, turn)
	b.oval("Bexiga", { x, y, z }, { w, h, d }, color, turn)
	b.oval("Reflexo", { x - w * 0.2, y + h * 0.26, z + d * 0.36 }, { w * 0.18, h * 0.24, d * 0.12 }, WHITE, turn)
end
local function hat(b, x, y, z, size, color, stripe, turn)
	local own = child(b, x, y, z, turn, size)
	for index = 0, 4 do own.rod("Chapeu", { 0, index * 0.24, 0 }, 0.26, 0.9 - index * 0.18, index % 2 == 0 and color or stripe) end
	own.oval("Pompom", { 0, 1.18, 0 }, { 0.3, 0.3, 0.3 }, WHITE, nil, Enum.Material.Fabric)
end
local function bow(b, x, y, z, size, color) -- laço
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Laco", { x + side * size * 0.42, y + size * 0.08, z }, { size * 0.8, size * 0.5, size * 0.3 }, color, rot(0, 0, side * 24))
		b.oval("Laco", { x + side * size * 0.44, y + size * 0.08, z + size * 0.09 }, { size * 0.4, size * 0.2, size * 0.2 }, color:Lerp(INK, 0.3), rot(0, 0, side * 24))
		b.soft("Fita", { x + side * size * 0.24, y - size * 0.34, z }, { size * 0.22, size * 0.6, size * 0.12 }, color, rot(0, 0, side * 24), size * 0.03)
	end
	b.oval("No", { x, y, z + size * 0.08 }, { size * 0.34, size * 0.34, size * 0.3 }, color)
end
local function candle(b, x, y, z, height, color)
	b.rod("Vela", { x, y + height / 2, z }, height, 0.16, color)
	b.rod("Vela", { x, y + height * 0.36, z }, height * 0.16, 0.175, WHITE)
	b.rod("Vela", { x, y + height * 0.72, z }, height * 0.16, 0.175, WHITE)
	b.oval("Chama", { x, y + height + 0.16, z }, { 0.18, 0.32, 0.18 }, FLAME, nil, Neon)
end
local function confetti(b, spots, z)
	for index, spot in ipairs(spots) do b.box("Confete", { spot[1], spot[2], z + index * 0.012 }, { 0.17, 0.08, 0.03 }, PARTY[index % 5 + 1], rot(0, 0, index * 47)) end
end

-- ---------- Cabeças ----------
-- Cachorro de bexiga: focinho comprido, orelhas de linguiça e nozinho no nariz.
function heads.balloondog(b)
	gomo(b, 0, 0.06, 0, 1.0, 0.98, 0.9, RED)
	gomo(b, 0, -0.18, 0.62, 0.7, 0.62, 0.98, RED)
	b.box("No", { 0, -0.12, 1.14 }, { 0.2, 0.2, 0.14 }, RED_DARK, rot(0, 0, 45))
	b.box("No", { 0, -0.12, 1.22 }, { 0.24, 0.24, 0.05 }, RED, rot(0, 0, 45))
	for _, side in ipairs({ -1, 1 }) do
		gomo(b, side * 0.46, 0.78, -0.1, 0.5, 1.0, 0.5, RED, rot(0, 0, side * -16))
		b.oval("Torcao", { side * 0.3, 0.42, -0.04 }, { 0.24, 0.2, 0.24 }, RED_DARK)
		b.oval("Bochecha", { side * 0.42, -0.08, 0.36 }, { 0.16, 0.13, 0.08 }, PINK)
	end
	eyes(b, "balloondog")
end

-- Tucano: o bico é uma língua-de-sogra, listrada e enrolada na ponta.
function heads.toucan(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.1, 1.02, 0.96 }, PLUME, nil, 0.24)
	b.oval("Babador", { 0, -0.42, 0.26 }, { 0.92, 0.6, 0.6 }, CREAM)
	for _, side in ipairs({ -1, 1 }) do b.oval("Anel", { side * 0.31, 0.2, 0.37 }, { 0.62, 0.64, 0.16 }, BLUE) end
	b.rod("Bocal", { 0, -0.2, 0.56 }, 0.2, 0.52, GOLD, rot(90, 0, 0), Metal)
	for index = 0, 4 do -- papel listrado se desenrolando
		b.rod("Bico", { 0, -0.2 - index * 0.02, 0.74 + index * 0.19 }, 0.2, 0.46 - index * 0.012, index % 2 == 0 and BILL or RED, rot(90, 0, 0))
	end
	b.rod("Rolo", { 0, -0.18, 1.68 }, 0.38, 0.48, BILL, rot(0, 0, 90))
	b.rod("Rolo", { 0, -0.18, 1.68 }, 0.4, 0.3, RED, rot(0, 0, 90))
	b.rod("Rolo", { 0, -0.18, 1.68 }, 0.42, 0.14, GOLD, rot(0, 0, 90))
	hat(b, 0, 0.56, -0.08, 0.78, PINK, GOLD, rot(-6, 0, -8))
	eyes(b, "toucan")
end

-- Tatu: cabeça comprida saindo do presente, orelhinhas e laço na testa.
function heads.gift(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 0.98, 0.88, 0.92 }, TEAL, nil, 0.2)
	b.soft("Focinho", { 0, -0.2, 0.62 }, { 0.5, 0.4, 0.7 }, TEAL, nil, 0.12)
	b.oval("Nariz", { 0, -0.1, 0.98 }, { 0.26, 0.2, 0.16 }, INK)
	b.box("Boca", { 0, -0.32, 0.9 }, { 0.24, 0.05, 0.12 }, TEAL_DARK)
	for index = 0, 2 do b.box("Placa", { 0, 0.4 - index * 0.05, 0.2 - index * 0.28 }, { 0.8, 0.12, 0.2 }, TEAL_DARK, rot(-10 - index * 6, 0, 0)) end
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Orelha", { side * 0.4, 0.58, -0.12 }, { 0.3, 0.56, 0.2 }, TEAL, rot(0, 0, side * -16))
		b.oval("Orelha", { side * 0.4, 0.56, -0.04 }, { 0.17, 0.36, 0.12 }, BLUSH, rot(0, 0, side * -16))
		b.oval("Bochecha", { side * 0.4, -0.14, 0.42 }, { 0.18, 0.13, 0.08 }, BLUSH)
	end
	bow(b, 0, 0.6, 0.24, 0.56, RED)
	eyes(b, "gift")
end

-- Unicórnio de pinhata: franjas de papel em camadas e chifre de casquinha.
local FRINGE = { PINK, GOLD, TEAL, WHITE, PINK, BLUE }
function heads.pinata(b)
	b.soft("Cabeca", { 0, 0.02, 0 }, { 1.04, 1.06, 0.92 }, PINK, nil, 0.14)
	for index = 0, 4 do -- franjas em volta da cabeça
		b.box("Franja", { 0, 0.44 - index * 0.22, 0 }, { 1.1 + index % 2 * 0.02, 0.16, 0.98 + index % 2 * 0.02 }, FRINGE[index + 1])
	end
	b.soft("Focinho", { 0, -0.3, 0.56 }, { 0.74, 0.5, 0.5 }, CREAM, nil, 0.14)
	b.box("Franja", { 0, -0.12, 0.6 }, { 0.78, 0.1, 0.46 }, BLUE)
	b.box("Boca", { 0, -0.42, 0.82 }, { 0.32, 0.05, 0.04 }, CHOCO)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.18, -0.24, 0.82 }, { 0.09, 0.1, 0.05 }, CHOCO)
		b.soft("Orelha", { side * 0.44, 0.74, -0.06 }, { 0.26, 0.42, 0.2 }, side < 0 and TEAL or GOLD, rot(0, 0, side * -18), 0.06)
	end
	for index = 0, 3 do b.rod("Chifre", { 0, 0.72 + index * 0.2, 0.22 + index * 0.05 }, 0.22, 0.36 - index * 0.08, index % 2 == 0 and GOLD or WHITE, rot(14, 0, 0)) end
	for index = 0, 3 do b.soft("Crina", { 0, 0.56 - index * 0.3, -0.52 }, { 0.42, 0.34, 0.26 }, PARTY[index + 1], rot(index * 6, 0, index % 2 == 0 and 8 or -8), 0.06) end
	eyes(b, "pinata")
end

-- Bolo bravo: dois andares, cobertura escorrendo e velas acesas.
function heads.cake(b)
	b.rod("Andar", { 0, -0.1, 0 }, 1.12, 1.76, SPONGE)
	b.rod("Recheio", { 0, -0.34, 0 }, 0.14, 1.8, RED)
	b.rod("Cobertura", { 0, 0.5, 0 }, 0.24, 1.88, CREAM)
	for index = 0, 9 do -- pingos de cobertura e chantili embaixo
		local turn = rad(index * 36 + 18)
		local x, z = math.sin(turn), math.cos(turn)
		if not (z > 0.75) then b.oval("Pingo", { x * 0.86, 0.28 - index % 3 * 0.07, z * 0.86 }, { 0.3, 0.62 + index % 3 * 0.16, 0.3 }, CREAM) end
		b.oval("Chantili", { math.sin(turn + 0.3) * 0.88, -0.62, math.cos(turn + 0.3) * 0.88 }, { 0.42, 0.34, 0.42 }, WHITE)
	end
	b.rod("Andar", { 0, 0.88, -0.04 }, 0.56, 1.12, PINK)
	b.rod("Cobertura", { 0, 1.18, -0.04 }, 0.16, 1.22, CREAM)
	for index = 0, 4 do
		local turn = rad(index * 72)
		b.oval("Cereja", { math.sin(turn) * 0.72, 0.68, math.cos(turn) * 0.72 }, { 0.24, 0.24, 0.24 }, RED)
	end
	for index = -1, 1 do candle(b, index * 0.32, 1.24, -0.04 - math.abs(index) * 0.1, 0.5, PARTY[index + 3]) end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Sobrancelha", { side * 0.32, 0.4, 0.86 }, { 0.44, 0.12, 0.12 }, CHOCO, rot(0, 0, side * 18))
		b.box("Boca", { side * 0.36, -0.3, 0.86 }, { 0.16, 0.08, 0.05 }, CHOCO, rot(0, 0, side * 44))
	end
	b.box("Boca", { 0, -0.36, 0.9 }, { 0.62, 0.2, 0.06 }, CHOCO)
	for index = -1, 1 do b.box("Dente", { index * 0.18, -0.31, 0.94 }, { 0.13, 0.1, 0.04 }, WHITE) end
	eyes(b, "cake")
end

-- ---------- Ferramentas ----------
-- Emissor Cornetucano: sopra e o minério racha de susto.
function tools.toucan(b)
	handle(b, false, BILL)
	b.soft("Corpo", { 0, 1.18, 0 }, { 0.96, 0.84, 0.8 }, PLUME, nil, 0.2)
	b.oval("Barriga", { 0, 1.16, 0.34 }, { 0.72, 0.72, 0.26 }, CREAM)
	for _, side in ipairs({ -1, 1 }) do b.soft("Asa", { side * 0.66, 1.2, 0 }, { 0.2, 0.86, 0.6 }, PLUME, rot(0, 0, side * 22), 0.06) end
	heads.toucan(child(b, 0, 2.02, 0.04, nil, 0.96))
	-- Corneta dourada apontada para cima, atrás da cabeça.
	for index = 0, 4 do b.rod("Corneta", { 0, 2.5 + index * 0.34, -0.42 }, 0.36, 0.3 + index * index * 0.055, index % 2 == 0 and GOLD or RED, nil, index % 2 == 0 and Metal or Smooth) end
	b.rod("Boca", { 0, 4.06, -0.42 }, 0.08, 1.02, FLAME, nil, Neon)
	confetti(b, { { -0.6, 4.4 }, { -0.24, 4.7 }, { 0.2, 4.46 }, { 0.62, 4.62 }, { 0.42, 4.94 }, { -0.44, 4.98 } }, -0.4)
	return 2.2, v(0, 4.4, 0), v(0, 2.6, 0), v(0, 4.3, 0)
end

-- Martelo Presentatu: a marreta é um presente; ninguém sabe o que tem dentro.
function tools.gift(b)
	handle(b, true, TEAL)
	b.soft("Caixa", { 0, 2.44, -0.06 }, { 2.1, 1.16, 1.16 }, TEAL, nil, 0.1)
	b.box("Fita", { 0, 2.44, -0.06 }, { 2.16, 0.26, 1.22 }, RED)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Tampa", { side * 1.14, 2.44, -0.06 }, { 0.34, 1.34, 1.34 }, GOLD, nil, 0.08)
		b.box("Fita", { side * 1.14, 2.44, -0.06 }, { 0.38, 0.28, 1.38 }, RED)
		b.box("Fita", { side * 0.66, 2.44, -0.06 }, { 0.24, 1.2, 1.2 }, RED)
	end
	heads.gift(child(b, 0, 2.66, 0.5, nil, 0.98))
	bow(b, 0, 3.4, -0.16, 0.8, RED)
	return 2.6, v(1.5, 2.5, 0), v(-1.4, 2.5, 0), v(1.4, 2.5, 0)
end

-- Lâmina Pinhacórnio: franjas de papel em volta de um fio de açúcar.
function tools.pinata(b)
	handle(b, true, PINK)
	for index = 0, 5 do
		local width, y = 1.06 - index * 0.12, 2.86 + index * 0.4
		b.box("Franja", { 0, y, -0.14 }, { width, 0.36, 0.2 }, FRINGE[index % 6 + 1])
		for step = -1, 1 do b.box("Franja", { step * width * 0.32, y - 0.2, -0.13 }, { width * 0.24, 0.14, 0.18 }, FRINGE[index % 6 + 1]) end
		b.box("Fio", { width / 2 + 0.08, y, -0.14 }, { 0.16, 0.42, 0.12 }, WHITE)
	end
	b.box("Ponta", { 0.02, 5.18, -0.14 }, { 0.42, 0.42, 0.14 }, WHITE, rot(0, 0, 45))
	for index, spec in ipairs({ { -0.92, 3.5 }, { 0.98, 3.9 }, { -0.78, 4.4 } }) do -- balas voando
		b.oval("Bala", { spec[1], spec[2], 0 }, { 0.3, 0.22, 0.22 }, PARTY[index + 1], rot(0, 0, index * 40))
		for _, side in ipairs({ -1, 1 }) do b.box("Bala", { spec[1] + math.cos(rad(index * 40)) * side * 0.2, spec[2] + math.sin(rad(index * 40)) * side * 0.2, 0 }, { 0.12, 0.2, 0.08 }, WHITE, rot(0, 0, index * 40)) end
	end
	heads.pinata(child(b, 0, 2.24, 0.32, nil, 1.0))
	return 2.4, v(0.1, 5.3, 0), v(0, 2.7, 0), v(0.1, 5.2, 0)
end

-- Picareta Bolossal: garfo de um lado, faca de bolo do outro.
function tools.cake(b)
	handle(b, true, RED)
	b.rod("Prato", { 0, 1.98, 0 }, 0.14, 2.1, WHITE)
	-- Garfo.
	b.box("Garfo", { -1.42, 2.72, -0.1 }, { 1.0, 0.24, 0.16 }, STEEL, rot(0, 0, 12), Metal)
	b.box("Garfo", { -1.94, 2.6, -0.1 }, { 0.2, 0.86, 0.18 }, STEEL, rot(0, 0, 12), Metal)
	for index = -1, 1 do b.box("Dente", { -2.32 + math.abs(index) * 0.03, 2.48 + index * 0.32, -0.1 }, { 0.66, 0.12, 0.14 }, STEEL, rot(0, 0, 18), Metal) end
	-- Faca com um pedaço de cobertura.
	b.soft("Faca", { 1.62, 2.62, -0.1 }, { 1.5, 0.5, 0.12 }, STEEL, rot(0, 0, -14), 0.04, Metal)
	b.box("Faca", { 2.38, 2.34, -0.1 }, { 0.4, 0.4, 0.11 }, STEEL, rot(0, 0, 31), Metal)
	b.oval("Cobertura", { 1.9, 2.78, 0 }, { 0.7, 0.2, 0.24 }, CREAM, rot(0, 0, -14))
	b.oval("Cereja", { 1.8, 2.96, 0 }, { 0.24, 0.24, 0.24 }, RED)
	heads.cake(child(b, 0, 2.74, 0, nil, 1.02))
	return 3, v(2.5, 2.3, 0), v(-2.4, 2.4, 0), v(2.4, 2.4, 0)
end

-- ---------- Mochilas ----------
-- Cachorro de bexiga abraçado, com um cacho de balões por cima.
function packs.balloondog(b)
	straps(b, RED_DARK)
	gomo(b, 0, -0.42, 0.56, 1.7, 1.5, 1.06, RED)
	gauge(b, { 0, -0.44, 1.14 }, GOLD, 0.42, 0.86)
	for _, side in ipairs({ -1, 1 }) do
		gomo(b, side * 0.86, -0.06, 0.78, 0.52, 0.96, 0.56, RED, rot(0, 0, side * 30))
		gomo(b, side * 0.66, -1.24, 0.72, 0.62, 0.72, 0.62, RED)
	end
	for index, spec in ipairs({ { -0.82, 2.36, GOLD }, { 0.02, 2.74, TEAL }, { 0.84, 2.4, PINK } }) do
		gomo(b, spec[1], spec[2], 0.1, 0.74, 0.86, 0.74, spec[3])
		b.box("Barbante", { spec[1] * 0.6, spec[2] - 0.96, 0.12 }, { 0.05, 1.2, 0.05 }, WHITE, rot(0, 0, (index - 2) * 24))
	end
	heads.balloondog(child(b, 0, 0.78, 0.66, nil, 1.08))
end

-- Tatu dentro do presente, segurando a tampa.
function packs.gift(b)
	straps(b, TEAL_DARK)
	b.soft("Caixa", { 0, -0.44, 0.6 }, { 1.86, 1.5, 1.14 }, GOLD, nil, 0.08)
	b.box("Fita", { 0, -0.44, 0.6 }, { 0.36, 1.54, 1.18 }, RED)
	b.box("Fita", { 0, -0.44, 0.6 }, { 1.9, 0.3, 1.18 }, RED)
	b.soft("Tampa", { 0, 0.32, 0.6 }, { 2.02, 0.26, 1.3 }, GOLD:Lerp(INK, 0.1), nil, 0.05)
	gauge(b, { -0.56, -0.8, 1.2 }, TEAL, 0.36, 0.56)
	for index, spec in ipairs({ { 0.56, -0.16 }, { 0.5, -0.8 }, { -0.54, -0.1 } }) do b.oval("Bolinha", { spec[1], spec[2], 1.17 }, { 0.26, 0.26, 0.06 }, index % 2 == 0 and PINK or TEAL) end
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pata", { side * 0.64, 0.5, 1.14 }, { 0.32, 0.22, 0.32 }, TEAL, nil, 0.06)
		b.soft("Placa", { side * 0.92, 0.94, 0.36 }, { 0.3, 0.9, 0.8 }, TEAL_DARK, rot(0, 0, side * 10), 0.1)
	end
	b.soft("Casco", { 0, 0.94, 0.24 }, { 1.6, 1.2, 0.7 }, TEAL_DARK, nil, 0.26)
	heads.gift(child(b, 0, 0.98, 0.74, nil, 1.12))
end

-- Pinhata pendurada, rasgada embaixo e pingando bala.
function packs.pinata(b)
	straps(b, BLUE)
	b.soft("Corpo", { 0, -0.3, 0.56 }, { 1.8, 1.5, 1.0 }, PINK, nil, 0.16)
	for index = 0, 5 do b.box("Franja", { 0, 0.32 - index * 0.25, 0.56 }, { 1.86 + index % 2 * 0.03, 0.18, 1.06 + index % 2 * 0.03 }, FRINGE[index + 1]) end
	gauge(b, { 0, -0.36, 1.16 }, PINK, 0.42, 0.9)
	b.box("Rasgo", { 0.56, -1.04, 0.9 }, { 0.5, 0.2, 0.5 }, INK)
	for index, spec in ipairs({ { 0.5, -1.3 }, { 0.78, -1.5 }, { 0.36, -1.62 }, { 0.62, -1.86 } }) do b.oval("Bala", { spec[1], spec[2], 0.94 }, { 0.26, 0.2, 0.2 }, PARTY[index], rot(0, 0, index * 50)) end
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Perna", { side * 0.7, -1.22, 0.4 }, { 0.42, 0.5, 0.44 }, side < 0 and TEAL or GOLD, nil, 0.08)
		b.box("Casco", { side * 0.7, -1.5, 0.4 }, { 0.44, 0.14, 0.46 }, WHITE)
	end
	b.rod("Corda", { 0, 2.42, 0.4 }, 1.0, 0.1, CREAM)
	heads.pinata(child(b, 0, 0.98, 0.68, nil, 1.14))
end

-- O bolo inteiro nas costas, no prato, com garfinho de brinde.
function packs.cake(b)
	straps(b, RED)
	b.rod("Prato", { 0, -1.2, 0.74 }, 0.14, 2.3, WHITE)
	b.rod("Prato", { 0, -1.32, 0.74 }, 0.14, 1.3, GOLD, nil, Metal)
	heads.cake(child(b, 0, -0.16, 0.74, nil, 1.12))
	gauge(b, { 0, -1.02, 2.0 }, FLAME, 0.9, 0.34)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Alca", { side * 1.08, -0.4, 0.3 }, { 0.2, 1.4, 0.4 }, RED, nil, 0.05)
	end
	b.box("Garfo", { 1.34, 0.1, 0.5 }, { 0.12, 1.7, 0.1 }, STEEL, rot(0, 0, -8), Metal)
	b.box("Garfo", { 1.47, 1.0, 0.5 }, { 0.46, 0.14, 0.1 }, STEEL, rot(0, 0, -8), Metal)
	for index = -1, 1 do b.box("Garfo", { 1.5 + index * 0.17, 1.26, 0.5 }, { 0.08, 0.5, 0.09 }, STEEL, rot(0, 0, -8), Metal) end
end

-- ---------- Pets ----------
function pets.balloondog(k, b)
	local root = b.oval("Bexiga", { 0, -0.34, -0.44 }, { 0.84, 0.8, 1.44 }, RED)
	b.oval("Reflexo", { -0.2, -0.06, -0.2 }, { 0.16, 0.12, 0.5 }, WHITE)
	gomo(b, 0, 0.06, 0.2, 0.62, 0.86, 0.6, RED, rot(18, 0, 0)) -- pescoço
	for _, z in ipairs({ 0.18, -1.02 }) do b.oval("Torcao", { 0, -0.34, z }, { 0.4, 0.4, 0.2 }, RED_DARK) end
	b.head("balloondog", 0, 0.7, 0.3, 0.98)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.16, -1.02 }) do
			local leg = k.oval("Foot", v(0.46, 0.92, 0.46), b.frame(side * 0.3, -0.8, z), RED)
			leg.Reflectance = 0.08
		end
	end
	b.take()
	gomo(b, 0, 0.14, -1.36, 0.34, 0.9, 0.34, RED, rot(-24, 0, 0))
	b.oval("Ponta", { 0, 0.64, -1.58 }, { 0.2, 0.24, 0.2 }, RED_DARK)
	k.swing(b.take(), b.at3(0, -0.28, -1.2), Vector3.zAxis, 0.45, 8)
	return root
end

function pets.toucan(k, b)
	local root = b.soft("Corpo", { 0, -0.36, -0.1 }, { 1.02, 1.12, 0.94 }, PLUME, nil, 0.24)
	b.oval("Barriga", { 0, -0.32, 0.32 }, { 0.78, 0.92, 0.36 }, CREAM)
	b.box("Gravata", { 0, 0.06, 0.52 }, { 0.2, 0.2, 0.1 }, RED, rot(0, 0, 45))
	for _, side in ipairs({ -1, 1 }) do b.soft("Gravata", { side * 0.24, 0.06, 0.5 }, { 0.28, 0.26, 0.1 }, RED, rot(0, 0, side * 10), 0.03) end
	b.head("toucan", 0, 0.62, 0.06, 1.04)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Foot", v(0.34, 0.16, 0.5), b.frame(side * 0.26, -1.1, 0.12), BLUE)
		b.rod("Perna", { side * 0.26, -0.98, 0 }, 0.24, 0.12, BLUE)
		b.take()
		b.soft("Asa", { side * 0.68, -0.26, -0.12 }, { 0.22, 1.0, 0.7 }, PLUME:Lerp(WHITE, 0.1), rot(0, 0, side * 14), 0.07)
		b.soft("Asa", { side * 0.76, -0.66, -0.16 }, { 0.16, 0.36, 0.5 }, RED, rot(0, 0, side * 20), 0.05)
		k.swing(b.take(), b.at3(side * 0.52, 0.14, -0.1), Vector3.zAxis, side * 0.5, 6)
	end
	for index = -1, 1 do b.soft("Cauda", { index * 0.22, -0.92, -0.72 }, { 0.24, 0.12, 0.74 }, PARTY[index + 3], rot(-26, index * -12, 0), 0.03) end
	return root
end

function pets.gift(k, b)
	-- Casco = caixa de presente com tampa e laço.
	local root = b.soft("Caixa", { 0, -0.44, -0.42 }, { 1.46, 1.06, 1.4 }, GOLD, nil, 0.08)
	b.box("Fita", { 0, -0.44, -0.42 }, { 0.3, 1.1, 1.44 }, RED)
	b.box("Fita", { 0, -0.44, -0.42 }, { 1.5, 1.1, 0.3 }, RED)
	b.soft("Tampa", { 0, 0.16, -0.42 }, { 1.62, 0.24, 1.56 }, GOLD:Lerp(INK, 0.1), nil, 0.05)
	b.box("Fita", { 0, 0.17, -0.42 }, { 0.32, 0.26, 1.6 }, RED)
	b.box("Fita", { 0, 0.17, -0.42 }, { 1.66, 0.26, 0.32 }, RED)
	for index, spec in ipairs({ { 0.74, -0.2, -0.02 }, { 0.74, -0.66, -0.78 }, { -0.74, -0.24, -0.8 }, { -0.74, -0.66, -0.04 } }) do b.oval("Bolinha", { spec[1], spec[2], spec[3] }, { 0.06, 0.26, 0.26 }, index % 2 == 0 and PINK or TEAL) end
	bow(b, 0, 0.52, -0.42, 0.86, RED)
	b.head("gift", 0, -0.14, 0.56, 0.98)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.1, -0.94 }) do k.part("Foot", v(0.4, 0.32, 0.48), b.frame(side * 0.48, -1.08, z), TEAL_DARK) end
	end
	b.take()
	for index = 0, 2 do b.rod("Cauda", { 0, -0.66 + index * 0.06, -1.24 - index * 0.24 }, 0.28, 0.36 - index * 0.09, index % 2 == 0 and TEAL or TEAL_DARK, rot(80, 0, 0)) end
	k.swing(b.take(), b.at3(0, -0.66, -1.1), Vector3.yAxis, 0.5, 6)
	return root
end

function pets.pinata(k, b)
	local root = b.soft("Corpo", { 0, -0.42, -0.44 }, { 1.0, 0.86, 1.5 }, PINK, nil, 0.14)
	for index = 0, 5 do b.box("Franja", { 0, -0.42, 0.18 - index * 0.25 }, { 1.05 + index % 2 * 0.02, 0.91 + index % 2 * 0.02, 0.17 }, FRINGE[index + 1]) end
	b.soft("Pescoco", { 0, 0.06, 0.2 }, { 0.64, 0.8, 0.56 }, TEAL, rot(16, 0, 0), 0.1)
	b.box("Franja", { 0, 0.0, 0.18 }, { 0.69, 0.16, 0.61 }, GOLD, rot(16, 0, 0))
	b.head("pinata", 0, 0.7, 0.42, 0.98)
	for side = -1, 1, 2 do
		for index, z in ipairs({ 0.06, -0.94 }) do
			k.part("Foot", v(0.34, 0.5, 0.36), b.frame(side * 0.32, -0.96, z), PARTY[(index + side) % 5 + 1])
			k.part("Foot", v(0.38, 0.14, 0.4), b.frame(side * 0.32, -1.18, z), WHITE)
		end
	end
	b.take()
	for index = 0, 3 do b.soft("Cauda", { (index % 2 - 0.5) * 0.12, -0.24 - index * 0.2, -1.32 - index * 0.1 }, { 0.36 - index * 0.04, 0.3, 0.3 }, PARTY[index + 1], rot(-20, 0, 0), 0.06) end
	k.swing(b.take(), b.at3(0, -0.2, -1.2), Vector3.yAxis, 0.6, 5)
	-- Balas caindo do rasgo.
	for index, spec in ipairs({ { 0.86, 0.1, -0.3 }, { 1.06, -0.28, -0.5 }, { 0.9, -0.64, -0.26 }, { 1.1, -0.94, -0.44 } }) do b.oval("Bala", { spec[1], spec[2], spec[3] }, { 0.26, 0.2, 0.2 }, PARTY[index], rot(0, 0, index * 50)) end
	k.swing(b.take(), b.at3(0.5, 0.2, -0.4), Vector3.zAxis, 0.18, 6)
	return root
end

function pets.cake(k, b)
	b.head("cake", 0, 0.12, 0, 1.12)
	local root = k.model:GetChildren()[1]
	b.rod("Prato", { 0, -0.72, 0 }, 0.12, 2.3, WHITE)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Perna", { side * 0.44, -1.0, 0 }, 0.44, 0.2, CHOCO)
		b.shoe({ side * 0.46, -1.5, 0.04 }, side < 0 and TEAL or RED, 1.0)
		b.take()
		-- Braços de biscoito: garfo numa mão, presente na outra.
		b.soft("Braco", { side * 1.26, 0.0, 0.16 }, { 0.62, 0.2, 0.2 }, CHOCO, rot(0, 0, side * 24), 0.05)
		b.soft("Luva", { side * 1.62, 0.2, 0.24 }, { 0.44, 0.42, 0.4 }, WHITE, nil, 0.1)
		if side > 0 then
			b.box("Garfo", { 1.68, 0.86, 0.3 }, { 0.12, 1.3, 0.1 }, STEEL, nil, Metal)
			b.box("Garfo", { 1.68, 1.5, 0.3 }, { 0.5, 0.13, 0.1 }, STEEL, nil, Metal)
			for index = -1, 1 do b.box("Garfo", { 1.68 + index * 0.19, 1.76, 0.3 }, { 0.09, 0.48, 0.09 }, STEEL, nil, Metal) end
		else
			b.soft("Presente", { -1.7, 0.66, 0.3 }, { 0.62, 0.52, 0.56 }, TEAL, nil, 0.05)
			b.box("Fita", { -1.7, 0.66, 0.3 }, { 0.14, 0.55, 0.59 }, GOLD)
			bow(b, -1.7, 1.02, 0.3, 0.4, GOLD)
		end
		k.swing(b.take(), b.at3(side * 1.0, -0.06, 0.1), Vector3.zAxis, 0.28, 4.4, side > 0 and 0 or 1.5)
	end
	return root
end

return Party
