-- Bichos, ferramentas e mochilas de Pijâmia, o planeta-pijama (só apresentação).
-- Personagens originais: ovelha que conta a si mesma, foca-pantufa, coruja-abajur,
-- jacaré que só boceja e a cama que comeu o monstro que morava debaixo dela. Mesmo
-- pincel de BrainrotModels: frente em +Z, +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, DARK = hex("#1B1A20"), hex("#FFFDF8"), hex("#2B2F36")
local GOLD, MOON, NIGHT, NIGHT_DARK = hex("#FFC93C"), hex("#FFE08A"), hex("#5B50A0"), hex("#3D3573")
local WOOL, WOOL_SHADE, FACE = hex("#FBF8FF"), hex("#DAD2F0"), hex("#6E628F")
local SLIPPER, SLIPPER_DARK, SEAL, SEAL_DARK = hex("#F29CB8"), hex("#D0708F"), hex("#AEBBD0"), hex("#7C8AA3")
local SHADE, SHADE_DARK, OWL, OWL_DARK = hex("#FFD27A"), hex("#E8A542"), hex("#9A6B4A"), hex("#6E472E")
local GATOR, GATOR_DARK, MOUTH, TONGUE = hex("#6DBE7B"), hex("#46895A"), hex("#A83A52"), hex("#F47C8E")
local BED, BED_DARK, SHEET, QUILT, FUR = hex("#8A5A3A"), hex("#623C25"), hex("#F6F0E4"), hex("#6A56C8"), hex("#4A3A92")
local PINK, WOODY = hex("#F7A3A3"), hex("#C89564")
local Metal, Neon, Fabric, Wood = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Fabric, Enum.Material.Wood
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local Pajama = { heads = {}, tools = {}, packs = {}, pets = {} }
Pajama.eyes = {
	sheep = { 0, 0.02, 0.5, 0.25, 0.42 }, slipper = { 0, 0.14, 0.52, 0.28, 0.44 }, lamp = { 0, 0.02, 0.44, 0.3, 0.54 },
	yawn = { 0, 0.98, 0.14, 0.33, 0.5 }, bedmonster = { 0, 0.02, 0.5, 0.34, 0.5 },
}
local heads, tools, packs, pets = Pajama.heads, Pajama.tools, Pajama.packs, Pajama.pets
-- Olhos de sono: pálpebra grossa cobrindo a metade de cima.
local function lids(b, look, color, droop)
	local e = Pajama.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], 0)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Palpebra", { side * e[4], e[2] + e[5] * (droop or 0.34), e[3] + e[5] * 0.1 }, { e[5] * 1.16, e[5] * 0.76, e[5] * 0.5 }, color, rot(0, 0, side * -7))
	end
end
-- Touca de dormir caída para um lado, com pompom.
local function cap(b, x, y, z, size, color, side)
	local own = child(b, x, y, z, nil, size)
	own.rod("Barra", { 0, 0, 0 }, 0.24, 1.12, WHITE, nil, Fabric)
	for index, spec in ipairs({ { 0.02, 0.2, 0.98, 0.3 }, { 0.1, 0.42, 0.8, 0.3 }, { 0.26, 0.62, 0.6, 0.32 }, { 0.5, 0.72, 0.42, 0.34 }, { 0.74, 0.66, 0.28, 0.32 } }) do
		own.rod("Touca", { side * spec[1], spec[2], 0 }, spec[4], spec[3], index % 2 == 0 and color:Lerp(WHITE, 0.3) or color, rot(0, 0, side * -(index - 1) * 24), Fabric)
	end
	own.oval("Pompom", { side * 0.92, 0.5, 0 }, { 0.34, 0.34, 0.34 }, WHITE, nil, Fabric)
end
local function zzz(b, x, y, z, size, color)
	for index = 0, 2 do
		local s = size * (0.6 + index * 0.35)
		local px, py = x + index * size * 0.62, y + index * size * 0.72
		b.stroke("Zzz", { { px - s * 0.3, py + s * 0.3 }, { px + s * 0.3, py + s * 0.3 }, { px - s * 0.3, py - s * 0.3 }, { px + s * 0.3, py - s * 0.3 } }, z, s * 0.16, 0.08, color)
	end
end
local function pillow(b, x, y, z, w, h, d, color, turn)
	local own = child(b, x, y, z, turn)
	own.soft("Travesseiro", { 0, 0, 0 }, { w, h, d }, color, nil, math.min(w, h, d) * 0.3, Fabric)
	own.box("Costura", { 0, 0, 0 }, { w + 0.08, h * 0.12, d + 0.08 }, color:Lerp(INK, 0.12), nil, Fabric)
end

-- ---------- Cabeças ----------
-- Ovelha: contou até cem e ainda está acordada (quase).
function heads.sheep(b)
	b.soft("Cara", { 0, -0.08, 0.14 }, { 0.92, 0.92, 0.8 }, FACE, nil, 0.2)
	b.oval("Focinho", { 0, -0.3, 0.5 }, { 0.62, 0.42, 0.3 }, FACE:Lerp(WHITE, 0.2))
	b.box("Boca", { 0, -0.34, 0.65 }, { 0.2, 0.05, 0.03 }, INK)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.12, -0.22, 0.63 }, { 0.08, 0.09, 0.05 }, INK)
		b.oval("Orelha", { side * 0.72, -0.02, 0.1 }, { 0.54, 0.26, 0.22 }, FACE, rot(0, 0, side * -24))
		b.oval("Bochecha", { side * 0.38, -0.2, 0.5 }, { 0.18, 0.12, 0.08 }, TONGUE)
		b.oval("La", { side * 0.44, 0.44, 0.06 }, { 0.62, 0.58, 0.66 }, WOOL, nil, Fabric)
		b.oval("La", { side * 0.4, 0.3, -0.34 }, { 0.66, 0.8, 0.62 }, WOOL_SHADE, nil, Fabric)
	end
	b.oval("La", { 0, 0.54, 0.18 }, { 0.72, 0.6, 0.66 }, WOOL, nil, Fabric)
	b.oval("La", { 0, 0.5, -0.2 }, { 0.9, 0.7, 0.8 }, WOOL, nil, Fabric)
	cap(b, 0, 0.84, -0.04, 0.72, NIGHT, 1)
	lids(b, "sheep", FACE, 0.36)
end

-- Foca com a cabeça saindo da pantufa.
function heads.slipper(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.2, 1.12, 1.16 }, SEAL)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Focinho", { side * 0.17, -0.18, 0.54 }, { 0.42, 0.36, 0.34 }, WHITE)
		b.oval("Bochecha", { side * 0.46, -0.08, 0.42 }, { 0.2, 0.13, 0.08 }, TONGUE)
		for index = 0, 1 do b.box("Bigode", { side * 0.5, -0.18 - index * 0.13, 0.6 }, { 0.44, 0.04, 0.04 }, DARK, rot(0, side * -14, side * (8 - index * 16))) end
	end
	b.oval("Nariz", { 0, -0.04, 0.7 }, { 0.24, 0.17, 0.14 }, INK)
	b.oval("Topete", { 0, 0.52, 0.12 }, { 0.36, 0.26, 0.4 }, SEAL_DARK, rot(20, 0, 0))
	-- Gola fofa da pantufa.
	for index = 0, 7 do
		local turn = rad(index * 45)
		b.oval("Gola", { math.sin(turn) * 0.56, -0.56, math.cos(turn) * 0.56 }, { 0.5, 0.4, 0.5 }, index % 2 == 0 and WHITE or WOOL_SHADE, nil, Fabric)
	end
	lids(b, "slipper", SEAL_DARK, 0.4)
end

-- Coruja de abajur: puxou a cordinha, acordou.
function heads.lamp(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.2, 1.0, 0.92 }, OWL, nil, 0.22)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Disco", { side * 0.3, 0.02, 0.4 }, { 0.72, 0.76, 0.18 }, hex("#F1D7AE"))
		b.box("Pena", { side * 0.3, -0.44, 0.38 }, { 0.26, 0.26, 0.1 }, OWL_DARK, rot(0, 0, 45))
	end
	b.soft("Bico", { 0, -0.12, 0.56 }, { 0.22, 0.3, 0.26 }, GOLD, nil, 0.06)
	-- Cúpula: aros que afinam, com luz por baixo.
	b.rod("Luz", { 0, 0.52, 0 }, 0.1, 1.3, MOON, nil, Neon)
	for index, width in ipairs({ 1.62, 1.44, 1.26, 1.08, 0.9 }) do b.rod("Cupula", { 0, 0.44 + index * 0.19, 0 }, 0.2, width, index % 2 == 0 and SHADE:Lerp(WHITE, 0.24) or SHADE, nil, Fabric) end
	b.rod("Barra", { 0, 0.55, 0 }, 0.09, 1.7, SHADE_DARK, nil, Fabric)
	b.rod("Barra", { 0, 1.5, 0 }, 0.09, 0.98, SHADE_DARK, nil, Fabric)
	b.oval("Pino", { 0, 1.62, 0 }, { 0.2, 0.22, 0.2 }, GOLD, nil, Metal)
	b.rod("Cordinha", { 0.66, 0.26, 0.4 }, 0.56, 0.05, GOLD, nil, Metal)
	b.oval("Cordinha", { 0.66, -0.06, 0.4 }, { 0.16, 0.18, 0.16 }, GOLD, nil, Metal)
	local e = Pajama.eyes.lamp
	b.look({ e[1], e[2], e[3] }, e[4], e[5], 0)
end

-- Jacaré no meio do bocejo: bocão aberto, língua mole e touca.
function heads.yawn(b)
	-- Maxilar de cima, inclinado para trás.
	local top = child(b, 0, 0.2, -0.1, rot(-25, 0, 0))
	top.soft("Focinho", { 0, 0.02, 0.62 }, { 1.0, 0.36, 1.4 }, GATOR, nil, 0.12)
	top.box("Ceu", { 0, -0.17, 0.62 }, { 0.82, 0.06, 1.24 }, MOUTH)
	for _, side in ipairs({ -1, 1 }) do
		top.oval("Narina", { side * 0.24, 0.24, 1.14 }, { 0.26, 0.2, 0.26 }, GATOR)
		top.oval("Narina", { side * 0.24, 0.27, 1.24 }, { 0.1, 0.1, 0.1 }, INK)
		for index = 0, 2 do top.box("Dente", { side * 0.42, -0.22, 0.24 + index * 0.4 }, { 0.1, 0.2, 0.2 }, WHITE, rot(45, 0, 0)) end
	end
	for index = -1, 1 do top.box("Dente", { index * 0.22, -0.26, 1.26 }, { 0.14, 0.2, 0.1 }, WHITE, rot(0, 0, 45)) end
	-- Maxilar de baixo e língua.
	b.soft("Queixo", { 0, -0.42, 0.5 }, { 1.0, 0.3, 1.5 }, GATOR, nil, 0.1)
	b.box("Boca", { 0, -0.26, 0.5 }, { 0.82, 0.06, 1.3 }, MOUTH)
	b.box("Garganta", { 0, 0.02, -0.06 }, { 0.84, 0.7, 0.16 }, hex("#6B2136"))
	b.soft("Lingua", { 0, -0.18, 0.62 }, { 0.5, 0.14, 1.1 }, TONGUE, rot(-6, 0, 0), 0.05)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 2 do b.box("Dente", { side * 0.42, -0.22, 0.4 + index * 0.36 }, { 0.1, 0.17, 0.17 }, WHITE, rot(45, 0, 0)) end
		b.oval("Orbita", { side * 0.34, 0.9, -0.1 }, { 0.64, 0.72, 0.56 }, GATOR)
		b.oval("Bochecha", { side * 0.52, -0.22, -0.02 }, { 0.12, 0.2, 0.24 }, TONGUE)
	end
	b.soft("Nuca", { 0, 0.16, -0.36 }, { 1.04, 1.24, 0.6 }, GATOR, nil, 0.16)
	cap(b, 0, 1.2, -0.3, 0.7, SLIPPER, -1)
	lids(b, "yawn", GATOR_DARK, 0.3)
end

-- A cama-monstro: cabeceira atrás, colchão como maxilar e dois olhos no escuro.
function heads.bedmonster(b)
	b.soft("Cabeceira", { 0, 0.62, -0.62 }, { 2.0, 1.9, 0.22 }, BED, nil, 0.08, Wood)
	b.soft("Cabeceira", { 0, 0.62, -0.5 }, { 1.5, 1.3, 0.1 }, BED_DARK, nil, 0.05, Wood)
	-- Colchão (parte de cima da boca) com travesseiro e colcha.
	b.soft("Colchao", { 0, 0.62, 0.06 }, { 1.86, 0.44, 1.3 }, SHEET, nil, 0.12, Fabric)
	b.soft("Colcha", { 0, 0.72, 0.28 }, { 1.92, 0.34, 0.94 }, QUILT, nil, 0.1, Fabric)
	b.box("Dobra", { 0, 0.88, -0.14 }, { 1.9, 0.08, 0.2 }, SHEET, nil, Fabric)
	for index, spec in ipairs({ { -0.62, 0.5, GOLD }, { 0, 0.3, SLIPPER }, { 0.62, 0.5, GATOR } }) do b.box("Remendo", { spec[1], 0.9 + index * 0.002, spec[2] }, { 0.36, 0.05, 0.36 }, spec[3], rot(0, index * 24, 0), Fabric) end
	pillow(b, 0, 1.12, -0.24, 1.24, 0.6, 0.26, WHITE, rot(-16, 0, 0))
	-- O escuro embaixo.
	b.soft("Escuro", { 0, 0.0, -0.02 }, { 1.7, 0.94, 0.94 }, FUR, nil, 0.14)
	b.box("Estrado", { 0, -0.54, 0.06 }, { 1.92, 0.24, 1.3 }, BED, nil, Wood)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Pe", { side * 0.94, 0.02, 0.58 }, { 0.2, 1.5, 0.2 }, BED_DARK, nil, Wood)
		b.oval("Bola", { side * 0.94, 0.84, 0.58 }, { 0.28, 0.28, 0.28 }, GOLD, nil, Metal)
		b.oval("Bola", { side * 0.9, 1.62, -0.6 }, { 0.32, 0.32, 0.32 }, GOLD, nil, Metal)
	end
	for index = -3, 3 do
		b.box("Dente", { index * 0.24, 0.36, 0.6 }, { 0.19, 0.19, 0.1 }, WHITE, rot(0, 0, 45))
		if index % 2 ~= 0 then b.box("Dente", { index * 0.24, -0.38, 0.6 }, { 0.17, 0.17, 0.1 }, WHITE, rot(0, 0, 45)) end
	end
	-- Olhos amarelos no escuro (o branco vem de lids; aqui, a luz em volta).
	for _, side in ipairs({ -1, 1 }) do b.oval("Clarao", { side * 0.34, 0.02, 0.46 }, { 0.62, 0.66, 0.1 }, GOLD, nil, Neon) end
	local e = Pajama.eyes.bedmonster
	b.look({ e[1], e[2], e[3] }, e[4], e[5], 0)
end

-- ---------- Ferramentas ----------
-- Martelo Pantufoca: marreta tão fofa que o minério quebra de sono.
function tools.slipper(b)
	handle(b, true, SLIPPER)
	b.soft("Pantufa", { 0, 2.3, 0.1 }, { 2.3, 0.84, 1.1 }, SLIPPER, nil, 0.24, Fabric)
	b.soft("Sola", { 0, 1.84, 0.1 }, { 2.36, 0.2, 1.16 }, WHITE, nil, 0.06, Fabric)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Batente", { side * 1.22, 2.34, 0.1 }, { 0.36, 1.06, 1.24 }, SLIPPER_DARK, nil, 0.14, Fabric)
		b.oval("Pompom", { side * 0.84, 2.78, 0.3 }, { 0.42, 0.42, 0.42 }, WHITE, nil, Fabric)
		b.soft("Nadadeira", { side * 0.72, 2.3, 0.74 }, { 0.56, 0.16, 0.36 }, SEAL_DARK, rot(0, 0, side * -26), 0.05)
	end
	heads.slipper(child(b, 0, 3.24, 0.24, nil, 1.0))
	return 2.6, v(1.5, 2.4, 0), v(-1.4, 2.4, 0), v(1.4, 2.4, 0)
end

-- Emissor Abajuruja: abajur que ilumina o ponto certo do minério.
function tools.lamp(b)
	handle(b, false, SHADE)
	b.rod("Base", { 0, 0.94, 0 }, 0.26, 1.1, OWL_DARK, nil, Wood)
	b.rod("Coluna", { 0, 1.3, 0 }, 0.6, 0.42, WOODY, nil, Wood)
	b.rod("Coluna", { 0, 1.44, 0 }, 0.16, 0.66, GOLD, nil, Metal)
	b.soft("Corpo", { 0, 1.72, 0 }, { 0.9, 0.5, 0.74 }, OWL, nil, 0.14)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Asa", { side * 0.72, 1.76, 0.02 }, { 0.2, 0.9, 0.62 }, OWL_DARK, rot(0, 0, side * 28), 0.06)
	end
	heads.lamp(child(b, 0, 2.4, 0.06, nil, 1.02))
	-- Lente e raios saindo pela cúpula.
	b.rod("Lente", { 0, 4.14, 0.06 }, 0.2, 0.62, MOON, nil, Neon)
	for index = -1, 1 do b.rod("Raio", { index * 0.42, 4.5 - math.abs(index) * 0.12, 0.06 }, 0.5, 0.13, GOLD, rot(0, 0, index * -28), Neon) end
	return 2.2, v(0, 4.7, 0), v(0, 3, 0), v(0, 4.6, 0)
end

-- Broca Bocejacaré: o focinho é a broca, os dentes fazem o resto.
function tools.yawn(b)
	handle(b, false, GATOR)
	b.rod("Gola", { 0, 0.92, 0 }, 0.3, 1.24, SLIPPER, nil, Fabric)
	b.rod("Gola", { 0, 1.14, 0 }, 0.2, 1.04, WHITE, nil, Fabric)
	-- Cabeça de perfil para cima: maxilares abertos em V, vistos de frente.
	heads.yawn(child(b, 0, 1.96, 0.1, rot(-14, 0, 0), 1.04))
	b.soft("Nuca", { 0, 2.1, -0.4 }, { 0.96, 1.7, 0.7 }, GATOR_DARK, nil, 0.16)
	for index = 0, 4 do
		local width = 0.98 - index * 0.17
		b.rod("Broca", { 0, 3.1 + index * 0.3, -0.36 }, 0.28, width, index % 2 == 0 and WHITE or SHEET:Lerp(INK, 0.14), rot(index % 2 == 0 and 9 or -9, 0, 0), Metal)
	end
	b.rod("Ponta", { 0, 4.66, -0.36 }, 0.44, 0.16, GOLD, nil, Metal)
	zzz(b, 0.74, 3.2, 0.1, 0.44, MOON)
	return 2.2, v(0, 4.8, 0), v(0, 3, 0), v(0, 4.7, 0)
end

-- Picareta Monstro da Cama: a cama no meio, tentáculos de um lado, garra do outro.
function tools.bedmonster(b)
	handle(b, true, QUILT)
	b.soft("Encaixe", { 0, 1.96, 0 }, { 1.0, 0.34, 0.7 }, BED_DARK, nil, 0.08, Wood)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 4 do
			local size = 0.6 - index * 0.09
			b.oval("Tentaculo", { side * (1.12 + index * 0.34), 2.92 - index * index * 0.075, -0.1 }, { 0.62, size, size }, index % 2 == 0 and QUILT or FUR, rot(0, 0, side * -(8 + index * 13)))
			if index < 4 then b.oval("Ventosa", { side * (1.12 + index * 0.34), 2.8 - index * index * 0.075 - size * 0.2, 0.12 }, { 0.17, 0.17, 0.12 }, SLIPPER) end
		end
		b.box("Garra", { side * 2.62, 1.42, -0.1 }, { 0.2, 0.5, 0.2 }, WHITE, rot(0, 0, side * -14))
	end
	heads.bedmonster(child(b, 0, 2.86, 0.06, nil, 0.98))
	return 3, v(2.6, 1.6, 0), v(-2.4, 2, 0), v(2.4, 2, 0)
end

-- ---------- Mochilas ----------
-- Ovelha-almofada, número cem na etiqueta.
function packs.sheep(b)
	straps(b, FACE)
	b.soft("Corpo", { 0, -0.3, 0.56 }, { 1.6, 1.6, 0.9 }, WOOL, nil, 0.3, Fabric)
	for index = 0, 8 do
		local turn = rad(index * 40)
		b.oval("La", { math.sin(turn) * 0.82, -0.32 + math.cos(turn) * 0.76, 0.66 }, { 0.68, 0.68, 0.8 }, index % 2 == 0 and WOOL or WOOL_SHADE, nil, Fabric)
	end
	b.soft("Etiqueta", { 0, -0.44, 1.1 }, { 1.06, 0.8, 0.12 }, SLIPPER, nil, 0.04, Fabric)
	gauge(b, { -0.34, -0.44, 1.2 }, MOON, 0.3, 0.6)
	b.stroke("Cem", { { -0.06, -0.24 }, { 0.02, -0.18 }, { 0.02, -0.68 } }, 1.18, 0.09, 0.05, NIGHT_DARK)
	for index = 0, 1 do
		local x = 0.2 + index * 0.24
		b.stroke("Cem", { { x - 0.07, -0.2 }, { x + 0.07, -0.2 }, { x + 0.07, -0.66 }, { x - 0.07, -0.66 }, { x - 0.07, -0.2 } }, 1.18, 0.08, 0.05, NIGHT_DARK)
	end
	for _, side in ipairs({ -1, 1 }) do b.soft("Pata", { side * 0.52, -1.3, 0.8 }, { 0.36, 0.4, 0.4 }, FACE, nil, 0.08) end
	heads.sheep(child(b, 0, 0.94, 0.66, nil, 1.12))
end

-- Coruja no abajur, com a base servindo de tanque de luz.
function packs.lamp(b)
	straps(b, OWL_DARK)
	b.soft("Corpo", { 0, -0.36, 0.56 }, { 1.64, 1.5, 1.0 }, OWL, nil, 0.26)
	b.oval("Peito", { 0, -0.4, 1.0 }, { 1.2, 1.24, 0.3 }, hex("#F1D7AE"))
	for row = 0, 1 do for index = -1, 1 do b.box("Pena", { index * 0.34 + row * 0.17 - 0.08, -0.02 - row * 0.8, 1.13 }, { 0.2, 0.2, 0.05 }, OWL_DARK, rot(0, 0, 45)) end end
	gauge(b, { 0, -0.44, 1.18 }, MOON, 0.42, 0.66)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Asa", { side * 0.96, -0.3, 0.54 }, { 0.26, 1.3, 0.86 }, OWL_DARK, rot(0, 0, side * 8), 0.08)
		b.box("Pe", { side * 0.36, -1.18, 0.86 }, { 0.42, 0.14, 0.46 }, GOLD)
	end
	b.rod("Base", { 0, -1.32, 0.56 }, 0.2, 1.5, WOODY, nil, Wood)
	heads.lamp(child(b, 0, 0.74, 0.66, nil, 1.12))
end

-- Saco de dormir com o jacaré bocejando para fora.
function packs.yawn(b)
	straps(b, SLIPPER_DARK)
	b.soft("Saco", { 0, -0.42, 0.54 }, { 1.8, 1.7, 1.0 }, SLIPPER, nil, 0.3, Fabric)
	for index = -1, 1 do b.box("Gomo", { 0, -0.42 + index * 0.44, 0.54 }, { 1.84, 0.07, 1.04 }, SLIPPER_DARK, nil, Fabric) end
	b.box("Ziper", { 0.62, -0.3, 1.05 }, { 0.09, 1.3, 0.05 }, GOLD, nil, Metal)
	gauge(b, { -0.1, -0.62, 1.1 }, GATOR, 0.42, 0.82)
	b.rod("Rolo", { 0, -1.4, 0.56 }, 2.1, 0.5, WHITE, rot(0, 0, 90), Fabric)
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Fivela", { side * 0.6, -1.4, 0.56 }, 0.16, 0.56, NIGHT, rot(0, 0, 90), Fabric)
		b.soft("Pata", { side * 0.7, 0.42, 0.98 }, { 0.36, 0.26, 0.36 }, GATOR, nil, 0.07)
	end
	heads.yawn(child(b, 0, 0.82, 0.42, rot(8, 0, 0), 1.02))
end

-- A cama inteira nas costas, com os tentáculos segurando o dono.
function packs.bedmonster(b)
	straps(b, FUR)
	heads.bedmonster(child(b, 0, 0.1, 0.76, nil, 1.12))
	b.soft("Gaveta", { 0, -0.9, 0.76 }, { 2.0, 0.6, 1.1 }, BED, nil, 0.08, Wood)
	b.box("Gaveta", { 0, -0.9, 1.32 }, { 1.7, 0.4, 0.06 }, BED_DARK, nil, Wood)
	gauge(b, { 0, -0.9, 1.38 }, QUILT, 1.0, 0.36)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Puxador", { side * 0.7, -0.9, 1.38 }, { 0.16, 0.16, 0.1 }, GOLD, nil, Metal)
		for index = 0, 3 do
			local size = 0.42 - index * 0.06
			b.oval("Tentaculo", { side * (1.1 + index * 0.16), -1.0 - index * 0.26 + index * index * 0.05, 0.7 + index * 0.08 }, { size, 0.44, size }, index % 2 == 0 and QUILT or FUR, rot(0, 0, side * (20 + index * 10)))
		end
	end
	zzz(b, 0.8, 1.86, 0.6, 0.4, MOON)
end

-- ---------- Pets ----------
function pets.sheep(k, b)
	local root = b.oval("Corpo", { 0, -0.36, -0.4 }, { 1.5, 1.3, 1.7 }, WOOL, nil, Fabric)
	for index = 0, 9 do
		local turn, up = rad(index * 36), index % 2 == 0 and 0.1 or -0.36
		b.oval("La", { math.sin(turn) * 0.62, -0.36 + up, -0.44 + math.cos(turn) * 0.72 }, { 0.72, 0.66, 0.72 }, index % 2 == 0 and WOOL or WOOL_SHADE, nil, Fabric)
	end
	b.head("sheep", 0, 0.46, 0.52, 1.06)
	-- Plaquinha com o número cem.
	b.soft("Placa", { 0, -0.62, 0.62 }, { 0.72, 0.4, 0.1 }, SLIPPER, nil, 0.03)
	b.stroke("Cem", { { -0.24, -0.52 }, { -0.19, -0.48 }, { -0.19, -0.76 } }, 0.69, 0.06, 0.04, NIGHT_DARK)
	for index = 0, 1 do
		local x = -0.02 + index * 0.2
		b.stroke("Cem", { { x - 0.05, -0.5 }, { x + 0.05, -0.5 }, { x + 0.05, -0.74 }, { x - 0.05, -0.74 }, { x - 0.05, -0.5 } }, 0.69, 0.05, 0.04, NIGHT_DARK)
	end
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.1, -0.86 }) do k.part("Foot", v(0.3, 0.42, 0.32), b.frame(side * 0.42, -1.06, z), FACE) end
	end
	b.take()
	b.oval("Cauda", { 0, -0.2, -1.36 }, { 0.42, 0.42, 0.42 }, WHITE, nil, Fabric)
	k.swing(b.take(), b.at3(0, -0.3, -1.1), Vector3.yAxis, 0.5, 6)
	return root
end

function pets.slipper(k, b)
	-- A pantufa inteira é o corpo; as nadadeiras saem pelos lados.
	local root = b.soft("Pantufa", { 0, -0.62, 0.1 }, { 1.5, 0.86, 2.1 }, SLIPPER, nil, 0.3, Fabric)
	b.soft("Sola", { 0, -1.08, 0.1 }, { 1.6, 0.2, 2.24 }, WHITE, nil, 0.07, Fabric)
	b.oval("Bico", { 0, -0.5, 0.96 }, { 1.3, 0.86, 0.8 }, SLIPPER, nil, Fabric)
	b.oval("Pompom", { 0, -0.14, 1.1 }, { 0.46, 0.46, 0.46 }, WHITE, nil, Fabric)
	for _, side in ipairs({ -1, 1 }) do b.oval("Remendo", { side * 0.7, -0.62, 0.5 }, { 0.16, 0.36, 0.36 }, GOLD, nil, Fabric) end
	b.head("slipper", 0, 0.42, -0.16, 1.12)
	k.part("Foot", v(1.3, 0.14, 1.8), b.frame(0, -1.2, 0.1), SLIPPER_DARK)
	for _, side in ipairs({ -1, 1 }) do
		b.take()
		b.soft("Nadadeira", { side * 1.0, -0.3, -0.14 }, { 0.76, 0.16, 0.44 }, SEAL_DARK, rot(0, 0, side * -22), 0.05)
		k.swing(b.take(), b.at3(side * 0.64, -0.2, -0.14), Vector3.zAxis, side * 0.4, 5)
	end
	b.take()
	for _, side in ipairs({ -1, 1 }) do b.soft("Cauda", { side * 0.26, -0.4, -1.3 }, { 0.46, 0.16, 0.56 }, SEAL_DARK, rot(18, side * -28, 0), 0.05) end
	k.swing(b.take(), b.at3(0, -0.5, -1), Vector3.xAxis, 0.4, 6)
	return root
end

function pets.lamp(k, b)
	local root = b.soft("Corpo", { 0, -0.38, -0.06 }, { 1.06, 1.0, 0.92 }, OWL, nil, 0.22)
	b.oval("Peito", { 0, -0.4, 0.34 }, { 0.8, 0.86, 0.3 }, hex("#F1D7AE"))
	for row = 0, 1 do for index = -1, 1 do b.box("Pena", { index * 0.24 + row * 0.1 - 0.05, -0.2 - row * 0.28, 0.49 }, { 0.13, 0.13, 0.04 }, OWL_DARK, rot(0, 0, 45)) end end
	b.rod("Base", { 0, -1.04, -0.06 }, 0.14, 0.98, WOODY, nil, Wood)
	b.rod("Base", { 0, -1.18, -0.06 }, 0.14, 1.28, WOODY:Lerp(INK, 0.16), nil, Wood)
	b.head("lamp", 0, 0.6, 0.06, 1.1)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Foot", v(0.32, 0.14, 0.42), b.frame(side * 0.26, -0.92, 0.3), GOLD)
		b.take()
		b.soft("Asa", { side * 0.72, -0.3, -0.08 }, { 0.22, 0.92, 0.66 }, OWL_DARK, rot(0, 0, side * 16), 0.07)
		b.soft("Asa", { side * 0.82, -0.62, -0.12 }, { 0.16, 0.5, 0.5 }, OWL_DARK:Lerp(WHITE, 0.18), rot(0, 0, side * 24), 0.05)
		k.swing(b.take(), b.at3(side * 0.56, 0.06, -0.08), Vector3.zAxis, side * 0.4, 5)
	end
	-- Mariposa rodando a luz.
	b.take()
	for _, side in ipairs({ -1, 1 }) do b.oval("Mariposa", { 1.24 + side * 0.13, 1.3, 0.3 }, { 0.3, 0.24, 0.06 }, WOOL_SHADE, rot(0, side * 30, side * 20)) end
	b.oval("Mariposa", { 1.24, 1.28, 0.3 }, { 0.09, 0.26, 0.09 }, FACE)
	k.swing(b.take(), b.at3(0, 1.3, 0.06), Vector3.yAxis, 1.2, 2.2)
	return root
end

function pets.yawn(k, b)
	local root = b.soft("Corpo", { 0, -0.66, -0.66 }, { 1.12, 0.74, 1.6 }, GATOR, nil, 0.2)
	b.soft("Barriga", { 0, -0.86, -0.6 }, { 0.9, 0.36, 1.5 }, hex("#DCEFB4"), nil, 0.1)
	for index = 0, 3 do b.box("Crista", { 0, -0.22, -0.2 - index * 0.36 }, { 0.2, 0.26, 0.26 }, GATOR_DARK, rot(45, 0, 0)) end
	b.head("yawn", 0, 0.2, 0.1, 1.02)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -0.08, -1.16 }) do
			k.part("Foot", v(0.42, 0.34, 0.46), b.frame(side * 0.56, -1.02, z), GATOR_DARK)
			k.part("Foot", v(0.46, 0.14, 0.56), b.frame(side * 0.56, -1.18, z + 0.06), SLIPPER) -- pantufas
		end
	end
	b.take()
	for index = 0, 3 do b.soft("Cauda", { 0, -0.72 + index * 0.05, -1.56 - index * 0.36 }, { 0.8 - index * 0.17, 0.52 - index * 0.1, 0.46 }, index % 2 == 0 and GATOR or GATOR_DARK, nil, 0.1) end
	k.swing(b.take(), b.at3(0, -0.7, -1.4), Vector3.yAxis, 0.35, 2.4)
	-- Travesseiro debaixo do braço e zzz.
	pillow(b, 0.94, -0.62, -0.1, 0.5, 0.86, 0.72, WHITE, rot(0, 0, -10))
	b.take()
	zzz(b, 0.8, 1.5, 0.0, 0.42, MOON)
	k.swing(b.take(), b.at3(0.6, 1.1, 0), Vector3.zAxis, 0.24, 2)
	return root
end

function pets.bedmonster(k, b)
	b.head("bedmonster", 0, 0.22, 0, 1.16)
	local root = k.model:GetChildren()[1]
	for index, spec in ipairs({ { -0.7, 0.44 }, { 0.7, 0.44 }, { -0.7, -0.5 }, { 0.7, -0.5 } }) do
		k.part("Foot", v(0.44, 0.52, 0.44), b.frame(spec[1], -0.74, spec[2]), index % 2 == 0 and QUILT or FUR)
		k.part("Foot", v(0.5, 0.34, 0.66), b.frame(spec[1], -1.08, spec[2] + 0.08), SLIPPER)
		b.oval("Pompom", { spec[1], -0.94, spec[2] + 0.36 }, { 0.22, 0.22, 0.2 }, WHITE, nil, Fabric)
	end
	for _, side in ipairs({ -1, 1 }) do
		b.take()
		-- Tentáculos: um segura um ursinho-almofada, o outro acena.
		for index = 0, 4 do
			local size = 0.42 - index * 0.05
			b.oval("Tentaculo", { side * (1.14 + index * 0.18), -0.24 + index * 0.24, 0.3 + index * 0.06 }, { 0.44, size, size }, index % 2 == 0 and QUILT or FUR, rot(0, 0, side * (30 + index * 14)))
			if index % 2 == 1 then b.oval("Ventosa", { side * (1.06 + index * 0.18), -0.26 + index * 0.24, 0.5 + index * 0.06 }, { 0.15, 0.15, 0.1 }, SLIPPER) end
		end
		if side > 0 then
			b.oval("Lua", { 2.0, 1.1, 0.56 }, { 0.6, 0.6, 0.24 }, MOON)
			b.oval("Lua", { 1.9, 1.12, 0.66 }, { 0.09, 0.1, 0.08 }, INK)
			b.oval("Lua", { 2.1, 1.12, 0.66 }, { 0.09, 0.1, 0.08 }, INK)
		end
		k.swing(b.take(), b.at3(side * 0.96, -0.3, 0.2), Vector3.zAxis, side * 0.3, 3, side > 0 and 0 or 1.2)
	end
	return root
end

return Pajama
