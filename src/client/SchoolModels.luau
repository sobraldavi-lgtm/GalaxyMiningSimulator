-- Bichos, ferramentas e mochilas de Recreio, o planeta-escola (só apresentação).
-- Personagens originais: girafa-lápis, tartaruga-mochila, caracol de cola, águia-
-- dicionário e a Prova Surpresa. Mesmo pincel de BrainrotModels: frente em +Z,
-- +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE = hex("#1B1A20"), hex("#FFFDF8")
local GOLD, STEEL, DARK = hex("#FFC93C"), hex("#C9CED6"), hex("#2B2F36")
local PENCIL, PENCIL_DARK, RAW, ERASER = hex("#FFC23A"), hex("#E29A1E"), hex("#F1CFA0"), hex("#F47C8E")
local TURTLE, TURTLE_DARK, PACK, PACK_DARK = hex("#7CC36A"), hex("#569A4C"), hex("#D8483C"), hex("#A6312A")
local GLUE, GLUE_SHADE, CAP, SNAIL = hex("#F6F6F2"), hex("#D9DEE4"), hex("#FF8A2B"), hex("#BFE4F2")
local BOOK, BOOK_DARK, PAGE, FEATHER = hex("#3F6FB0"), hex("#2B4F82"), hex("#FBF3DC"), hex("#8A5A3A")
local SHEET, LINE, RED, BOARD = hex("#FDFBF2"), hex("#9CC3EA"), hex("#E2352E"), hex("#2F6B4F")
local PINK = hex("#F7A3A3")
local Metal, Neon, Glass, Wood = Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local School = { heads = {}, tools = {}, packs = {}, pets = {} }
School.eyes = {
	pencil = { 0, 0.18, 0.4, 0.3, 0.42 }, turtle = { 0, 0.12, 0.54, 0.29, 0.46 }, glue = { 0, 0.92, 0.18, 0.36, 0.48 },
	book = { 0, 0.12, 0.48, 0.27, 0.46 }, exam = { 0, 0.26, 0.16, 0.34, 0.48 },
}
local heads, tools, packs, pets = School.heads, School.tools, School.packs, School.pets
local function eyes(b, look, aim)
	local e = School.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], aim or 0)
end
-- Lápis em pé: corpo sextavado (três caixas giradas), madeira apontada e grafite.
local function pencil(b, x, y, z, length, width, color, turn, tip)
	local own = child(b, x, y, z, turn)
	for index = 0, 2 do
		own.box("Lapis", { 0, 0, 0 }, { width, length, width * 0.58 }, index == 1 and color:Lerp(WHITE, 0.18) or index == 2 and color:Lerp(INK, 0.12) or color, rot(0, index * 60, 0))
	end
	if tip then
		own.rod("Madeira", { 0, length / 2 + width * 0.22, 0 }, width * 0.46, width * 0.84, RAW)
		own.rod("Madeira", { 0, length / 2 + width * 0.62, 0 }, width * 0.4, width * 0.52, RAW)
		own.rod("Grafite", { 0, length / 2 + width * 0.98, 0 }, width * 0.36, width * 0.24, INK)
	end
	return own
end

-- ---------- Cabeças ----------
-- Girafa-lápis: chifres de borracha e pontinha de grafite no topete.
function heads.pencil(b)
	b.soft("Cabeca", { 0, 0.1, 0 }, { 1.02, 0.9, 0.86 }, PENCIL, nil, 0.16)
	b.soft("Focinho", { 0, -0.24, 0.52 }, { 0.8, 0.46, 0.62 }, RAW, nil, 0.12)
	b.box("Boca", { 0, -0.36, 0.84 }, { 0.34, 0.05, 0.04 }, hex("#8A5A34"))
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.17, -0.14, 0.83 }, { 0.1, 0.12, 0.06 }, hex("#8A5A34"))
		b.oval("Orelha", { side * 0.7, 0.24, -0.1 }, { 0.5, 0.24, 0.16 }, PENCIL_DARK, rot(0, 0, side * -16))
		b.rod("Chifre", { side * 0.26, 0.72, -0.08 }, 0.4, 0.17, STEEL, rot(0, 0, side * -8), Metal)
		b.rod("Chifre", { side * 0.3, 0.98, -0.08 }, 0.26, 0.26, ERASER, rot(0, 0, side * -8))
		b.box("Pinta", { side * 0.5, -0.02, -0.16 }, { 0.06, 0.26, 0.24 }, PENCIL_DARK, rot(20, 0, 0))
		b.oval("Bochecha", { side * 0.42, -0.14, 0.44 }, { 0.18, 0.12, 0.08 }, ERASER)
	end
	b.box("Pinta", { 0, 0.5, 0.34 }, { 0.26, 0.2, 0.2 }, PENCIL_DARK, rot(0, 0, 45))
	eyes(b, "pencil")
end

-- Tartaruga de óculos e boné virado.
function heads.turtle(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.3, 1.16, 1.2 }, TURTLE)
	b.box("Boca", { 0, -0.24, 0.55 }, { 0.44, 0.06, 0.06 }, TURTLE_DARK)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Bochecha", { side * 0.44, -0.18, 0.44 }, { 0.22, 0.14, 0.1 }, PINK)
		b.box("Boca", { side * 0.25, -0.2, 0.54 }, { 0.12, 0.06, 0.05 }, TURTLE_DARK, rot(0, 0, side * 36))
		b.rod("Oculos", { side * 0.29, 0.12, 0.5 }, 0.08, 0.62, DARK, rot(90, 0, 0))
	end
	b.box("Oculos", { 0, 0.14, 0.52 }, { 0.2, 0.08, 0.08 }, DARK)
	b.oval("Bone", { 0, 0.42, -0.06 }, { 1.24, 0.7, 1.18 }, BOOK)
	b.soft("Aba", { 0.1, 0.36, -0.68 }, { 0.8, 0.1, 0.5 }, BOOK_DARK, rot(12, 8, 0), 0.03)
	b.oval("Botao", { 0, 0.78, -0.06 }, { 0.2, 0.12, 0.2 }, GOLD)
	eyes(b, "turtle")
end

-- Caracol de cola: olhos em antenas e um fio de cola na testa.
function heads.glue(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.0, 0.84, 0.9 }, SNAIL, nil, 0.18)
	b.box("Boca", { 0, -0.12, 0.46 }, { 0.42, 0.07, 0.05 }, hex("#5E92A8"))
	for _, side in ipairs({ -1, 1 }) do
		b.box("Boca", { side * 0.24, -0.07, 0.46 }, { 0.14, 0.07, 0.05 }, hex("#5E92A8"), rot(0, 0, side * 40))
		b.oval("Bochecha", { side * 0.38, -0.02, 0.42 }, { 0.2, 0.13, 0.08 }, PINK)
		b.rod("Antena", { side * 0.32, 0.6, 0 }, 0.6, 0.18, SNAIL, rot(0, 0, side * -8))
		b.oval("Antena", { side * 0.36, 0.92, 0 }, { 0.5, 0.5, 0.42 }, SNAIL)
	end
	b.oval("Cola", { 0, 0.42, 0.1 }, { 0.66, 0.24, 0.7 }, WHITE)
	b.oval("Cola", { -0.16, 0.24, 0.45 }, { 0.2, 0.4, 0.12 }, WHITE)
	b.oval("Cola", { 0.18, 0.3, 0.45 }, { 0.16, 0.26, 0.12 }, WHITE)
	eyes(b, "glue")
end

-- Águia-dicionário: penas de página, bico de ouro e capelo de formatura.
function heads.book(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.06, 0.98, 0.94 }, PAGE, nil, 0.18)
	for index, spec in ipairs({ { -0.42, -0.52, 16 }, { 0, -0.6, 0 }, { 0.42, -0.52, -16 } }) do
		b.box("Pena", { spec[1], spec[2], 0.2 }, { 0.4, 0.4, 0.5 }, index == 2 and PAGE or hex("#EFE2BE"), rot(0, 0, 45 + spec[3]))
	end
	b.soft("Bico", { 0, -0.12, 0.62 }, { 0.36, 0.3, 0.44 }, GOLD, nil, 0.08)
	b.box("Bico", { 0, -0.3, 0.8 }, { 0.22, 0.26, 0.16 }, hex("#E79A1C"), rot(18, 0, 0))
	for _, side in ipairs({ -1, 1 }) do
		b.box("Sobrancelha", { side * 0.29, 0.4, 0.5 }, { 0.42, 0.12, 0.16 }, FEATHER, rot(0, 0, side * 16))
		b.rod("Oculos", { side * 0.27, 0.12, 0.45 }, 0.08, 0.58, GOLD, rot(90, 0, 0), Metal)
	end
	b.box("Oculos", { 0, 0.14, 0.5 }, { 0.14, 0.06, 0.06 }, GOLD, nil, Metal)
	b.soft("Capelo", { 0, 0.56, -0.04 }, { 0.86, 0.26, 0.8 }, BOOK_DARK, nil, 0.08)
	b.box("Capelo", { 0, 0.74, -0.04 }, { 1.3, 0.09, 1.3 }, DARK, rot(0, 45, 0))
	b.oval("Capelo", { 0, 0.82, -0.04 }, { 0.18, 0.12, 0.18 }, GOLD)
	b.box("Borla", { 0.52, 0.56, 0.3 }, { 0.07, 0.42, 0.07 }, GOLD)
	b.box("Borla", { 0.52, 0.28, 0.3 }, { 0.15, 0.2, 0.15 }, GOLD)
	eyes(b, "book")
end

-- Prova Surpresa: folha pautada, nota vermelha e sorriso de quem preparou pegadinha.
function heads.exam(b)
	b.box("Folha", { 0, 0, 0 }, { 1.62, 2.0, 0.18 }, SHEET)
	b.box("Folha", { 0.06, -0.05, -0.12 }, { 1.62, 2.0, 0.08 }, hex("#E4DFCE"), rot(0, 0, -3))
	b.box("Margem", { -0.6, 0, 0.1 }, { 0.05, 1.96, 0.02 }, RED)
	for index = 0, 3 do b.box("Pauta", { 0, -0.86 + index * 0.2, 0.1 }, { 1.58, 0.04, 0.02 }, LINE) end
	for index = 0, 1 do b.box("Resposta", { 0.1 - index * 0.14, -0.6 - index * 0.2, 0.11 }, { 0.8 - index * 0.2, 0.06, 0.02 }, DARK) end
	-- Nota 10 dentro do círculo, no canto (riscada: é pegadinha).
	b.rod("Nota", { 0.52, 0.76, 0.1 }, 0.05, 0.66, RED, rot(90, 0, 0))
	b.rod("Nota", { 0.52, 0.76, 0.12 }, 0.05, 0.54, SHEET, rot(90, 0, 0))
	b.box("Nota", { 0.41, 0.76, 0.16 }, { 0.08, 0.32, 0.04 }, RED)
	b.stroke("Nota", { { 0.54, 0.88 }, { 0.68, 0.88 }, { 0.68, 0.64 }, { 0.54, 0.64 }, { 0.54, 0.88 } }, 0.16, 0.07, 0.04, RED)
	b.stroke("Nome", { { -0.5, 0.84 }, { -0.36, 0.78 }, { -0.22, 0.86 }, { -0.08, 0.78 }, { 0.06, 0.84 } }, 0.12, 0.05, 0.03, BOOK)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Sobrancelha", { side * 0.34, 0.56, 0.2 }, { 0.46, 0.11, 0.09 }, INK, rot(0, 0, side * 20))
		b.box("Sorriso", { side * 0.44, -0.2, 0.13 }, { 0.2, 0.09, 0.05 }, INK, rot(0, 0, side * 44))
	end
	b.box("Sorriso", { 0, -0.27, 0.13 }, { 0.8, 0.22, 0.05 }, INK)
	for index = -2, 2 do b.box("Dente", { index * 0.15, -0.24, 0.17 }, { 0.12, 0.13, 0.03 }, WHITE) end
	-- Clipe
	b.box("Clipe", { -0.42, 1.02, 0.02 }, { 0.26, 0.5, 0.26 }, STEEL, nil, Metal)
	b.box("Clipe", { -0.42, 0.98, 0.14 }, { 0.13, 0.32, 0.06 }, SHEET)
	eyes(b, "exam")
end

-- ---------- Ferramentas ----------
-- Broca Lapirafa: um lápis gigante no apontador.
function tools.pencil(b)
	handle(b, false, ERASER)
	b.rod("Borracha", { 0, 0.94, -0.06 }, 0.3, 0.98, ERASER)
	b.rod("Virola", { 0, 1.16, -0.06 }, 0.2, 1.06, STEEL, nil, Metal)
	pencil(b, 0, 2.1, -0.06, 1.8, 1.02, PENCIL)
	for index = 0, 4 do
		local width = 0.98 - index * 0.17
		b.rod("Madeira", { 0, 3.1 + index * 0.24, -0.06 }, 0.26, width, index % 2 == 0 and RAW or hex("#E3BB85"), rot(index % 2 == 0 and 8 or -8, 0, 0))
	end
	b.rod("Grafite", { 0, 4.3, -0.06 }, 0.4, 0.2, INK)
	-- Aparas voando em espiral.
	for index, spec in ipairs({ { 0.78, 3.0, 30 }, { -0.72, 3.4, -40 }, { 0.6, 3.86, 60 } }) do
		b.box("Apara", { spec[1], spec[2], 0.1 }, { 0.5, 0.06, 0.34 }, index == 2 and PENCIL or RAW, rot(20, spec[3], spec[3]))
	end
	heads.pencil(child(b, 0, 2.0, 0.62, nil, 0.98))
	return 2, v(0, 4.5, 0), v(0, 2.8, 0), v(0, 4.5, 0)
end

-- Martelo Colacol: tubo de cola deitado; gruda onde bate.
function tools.glue(b)
	handle(b, true, CAP)
	b.soft("Tubo", { -0.1, 2.5, -0.1 }, { 1.7, 1.16, 1.0 }, GLUE, nil, 0.2)
	b.box("Rotulo", { -0.1, 2.5, -0.1 }, { 1.1, 1.19, 1.03 }, BOOK)
	b.rod("Tampa", { 1.0, 2.5, -0.1 }, 0.5, 0.9, CAP, rot(0, 0, 90))
	b.rod("Tampa", { 1.36, 2.5, -0.1 }, 0.36, 0.6, CAP, rot(0, 0, 90))
	b.rod("Tampa", { 1.6, 2.5, -0.1 }, 0.2, 0.32, hex("#E06A1C"), rot(0, 0, 90))
	b.soft("Fundo", { -1.14, 2.5, -0.1 }, { 0.4, 1.36, 1.2 }, GLUE_SHADE, nil, 0.1)
	b.oval("Cola", { 1.78, 2.34, -0.1 }, { 0.34, 0.5, 0.34 }, WHITE)
	b.oval("Cola", { 1.8, 1.92, -0.1 }, { 0.2, 0.32, 0.2 }, WHITE)
	b.oval("Cola", { -1.3, 1.9, 0.2 }, { 0.3, 0.6, 0.24 }, WHITE)
	heads.glue(child(b, 0, 2.62, 0.52, nil, 0.96))
	return 2.5, v(1.8, 2.5, 0), v(-1.4, 2.5, 0), v(1.5, 2.5, 0)
end

-- Lâmina Dicionáguia: régua afiada com asas de livro.
function tools.book(b)
	handle(b, true, GOLD)
	b.soft("Regua", { 0, 3.44, -0.1 }, { 0.92, 2.3, 0.14 }, hex("#F4D35E"), nil, 0.04)
	b.box("Regua", { 0, 4.62, -0.1 }, { 0.65, 0.65, 0.13 }, STEEL, rot(0, 0, 45), Metal)
	b.box("Fio", { 0.48, 3.44, -0.1 }, { 0.1, 2.3, 0.08 }, STEEL, nil, Metal)
	for index = 0, 8 do b.box("Traco", { -0.36 + (index % 2) * -0.03, 2.56 + index * 0.23, -0.01 }, { index % 2 == 0 and 0.26 or 0.16, 0.04, 0.03 }, INK) end
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 2 do -- páginas abertas em leque
			b.soft("Pagina", { side * (0.78 + index * 0.1), 2.18 + index * 0.24, -0.06 - index * 0.08 }, { 1.0 - index * 0.12, 0.34, 0.12 }, index == 0 and BOOK or PAGE, rot(0, 0, side * (14 + index * 15)), 0.03)
		end
	end
	heads.book(child(b, 0, 2.3, 0.3, nil, 1.0))
	return 2.4, v(0.2, 4.9, 0), v(0, 2.6, 0), v(0.1, 4.9, 0)
end

-- Picareta Prova Surpresa: lápis e caneta vermelha cruzados atrás da prova.
function tools.exam(b)
	handle(b, true, RED)
	b.shoe({ 0, -1.46, 0 }, INK, 0.66)
	b.soft("Encaixe", { 0, 1.96, 0 }, { 0.8, 0.34, 0.6 }, DARK, nil, 0.08, Metal)
	-- Braços: lápis amarelo de um lado, caneta vermelha do outro.
	pencil(b, -1.16, 2.96, -0.16, 1.3, 0.56, PENCIL, rot(0, 0, 112), true)
	local pen = child(b, 1.16, 2.96, -0.16, rot(0, 0, -112))
	pen.rod("Caneta", { 0, 0, 0 }, 1.3, 0.5, RED)
	pen.rod("Caneta", { 0, 0.76, 0 }, 0.28, 0.4, GOLD, nil, Metal)
	pen.rod("Caneta", { 0, 1.02, 0 }, 0.28, 0.24, STEEL, nil, Metal)
	pen.rod("Caneta", { 0, 1.22, 0 }, 0.2, 0.12, DARK)
	pen.box("Presilha", { 0.28, -0.1, 0 }, { 0.08, 0.9, 0.12 }, GOLD, nil, Metal)
	heads.exam(child(b, 0, 3.06, 0.1, nil, 1.08))
	return 3, v(2.3, 2.5, 0), v(-2.2, 2.4, 0), v(2.2, 2.4, 0)
end

-- ---------- Mochilas ----------
-- A tartaruga é a mochila: casco vermelho com zíper, bolso e chaveiro.
function packs.turtle(b)
	straps(b, PACK_DARK)
	b.soft("Casco", { 0, -0.2, 0.56 }, { 1.96, 1.8, 1.1 }, PACK, nil, 0.3)
	b.soft("Bolso", { 0, -0.6, 1.1 }, { 1.36, 0.8, 0.36 }, PACK_DARK, nil, 0.12)
	for index = -4, 4 do b.box("Ziper", { index * 0.19, 0.28 - index * index * 0.012, 1.1 }, { 0.12, 0.1, 0.07 }, index % 2 == 0 and GOLD or STEEL, nil, Metal) end
	b.box("Puxador", { 0.78, 0.08, 1.14 }, { 0.12, 0.3, 0.07 }, GOLD, rot(0, 0, -14), Metal)
	gauge(b, { 0, -0.56, 1.3 }, TURTLE, 0.42, 0.72)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pata", { side * 1.08, 0.26, 0.82 }, { 0.36, 0.7, 0.42 }, TURTLE, rot(0, 0, side * -30), 0.1)
		b.soft("Pata", { side * 0.7, -1.24, 0.76 }, { 0.46, 0.4, 0.5 }, TURTLE_DARK, nil, 0.1)
		b.rod("Garrafa", { side * 1.12, -0.56, 0.5 }, 0.8, 0.4, side < 0 and LINE or CAP)
		b.rod("Garrafa", { side * 1.12, -0.08, 0.5 }, 0.2, 0.26, WHITE)
	end
	heads.turtle(child(b, 0, 1.12, 0.7, nil, 1.08))
end

-- Tubo de cola com o caracol escorregando para fora.
function packs.glue(b)
	straps(b, CAP)
	b.soft("Tubo", { 0, -0.24, 0.5 }, { 1.76, 1.76, 0.96 }, GLUE, nil, 0.24)
	b.box("Rotulo", { 0, -0.4, 0.5 }, { 1.79, 0.92, 0.99 }, BOOK)
	b.box("Rotulo", { 0, -0.4, 0.5 }, { 1.8, 0.62, 1.0 }, WHITE)
	gauge(b, { 0, -0.4, 1.02 }, LINE, 0.42, 0.84)
	b.stroke("Nome", { { -0.7, -0.3 }, { -0.58, -0.46 }, { -0.46, -0.3 }, { -0.36, -0.46 } }, 1.02, 0.08, 0.04, RED)
	b.stroke("Nome", { { 0.36, -0.3 }, { 0.48, -0.46 }, { 0.6, -0.3 }, { 0.7, -0.46 } }, 1.02, 0.08, 0.04, RED)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Cola", { side * 0.6, 0.62, 0.74 }, { 0.8, 0.36, 0.8 }, WHITE)
		b.oval("Cola", { side * 0.82, 0.22, 0.96 }, { 0.26, 0.9, 0.2 }, WHITE)
	end
	b.rod("Bico", { 1.1, 0.9, 0.3 }, 0.5, 0.46, CAP, rot(0, 0, -20))
	b.rod("Bico", { 1.22, 1.24, 0.3 }, 0.34, 0.24, CAP, rot(0, 0, -20))
	heads.glue(child(b, 0, 0.94, 0.68, nil, 1.14))
end

-- Pilha de livros com a águia no alto.
function packs.book(b)
	straps(b, BOOK_DARK)
	for index, spec in ipairs({ { -0.92, 0.5, 2.0, BOOK, 0 }, { -0.42, 0.46, 1.8, RED, 4 }, { 0.04, 0.44, 1.9, BOARD, -3 } }) do
		b.soft("Livro", { 0, spec[1], 0.56 }, { spec[3], spec[2], 1.16 }, spec[4], rot(0, spec[5], 0), 0.05)
		b.box("Paginas", { 0.05, spec[1], 0.6 }, { spec[3] - 0.1, spec[2] - 0.16, 1.14 }, PAGE, rot(0, spec[5], 0))
		if index ~= 2 then b.box("Fita", { 0.62, spec[1] - 0.2, 1.2 }, { 0.14, 0.5, 0.04 }, GOLD) end
	end
	gauge(b, { -0.5, -0.46, 1.22 }, GOLD, 0.42, 1.0)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 2 do -- asas de página
			b.soft("Asa", { side * (1.16 + index * 0.22), 0.94 - index * 0.32, 0.4 - index * 0.06 }, { 0.44, 1.0, 0.12 }, index == 0 and BOOK or PAGE, rot(0, 0, side * (-16 - index * 14)), 0.04)
		end
		b.box("Garra", { side * 0.32, 0.34, 1.0 }, { 0.3, 0.16, 0.36 }, GOLD)
	end
	b.soft("Corpo", { 0, 0.6, 0.56 }, { 0.96, 0.66, 0.8 }, FEATHER, nil, 0.18)
	heads.book(child(b, 0, 1.36, 0.6, nil, 1.06))
end

-- Prancheta da Prova Surpresa com ampulheta e lápis de reserva.
function packs.exam(b)
	straps(b, INK)
	b.soft("Prancheta", { 0, 0, 0.36 }, { 2.1, 2.5, 0.24 }, hex("#9A6238"), nil, 0.07, Wood)
	b.soft("Presilha", { 0, 1.32, 0.44 }, { 0.9, 0.3, 0.34 }, STEEL, nil, 0.08, Metal)
	heads.exam(child(b, 0, 0.18, 0.62, nil, 1.12))
	gauge(b, { 0, -0.94, 0.86 }, RED, 0.4, 0.62)
	pencil(b, 1.24, 0.1, 0.5, 1.6, 0.36, PENCIL, rot(0, 0, -6), true)
	pencil(b, 1.5, -0.1, 0.4, 1.3, 0.34, TURTLE, rot(0, 0, -14), true)
	-- Ampulheta: o tempo acabou.
	for _, y in ipairs({ -0.86, 0.36 }) do b.rod("Ampulheta", { -1.32, y, 0.5 }, 0.14, 0.66, hex("#9A6238"), nil, Wood) end
	b.oval("Vidro", { -1.32, 0.02, 0.5 }, { 0.5, 0.62, 0.5 }, LINE, nil, Glass)
	b.oval("Vidro", { -1.32, -0.5, 0.5 }, { 0.5, 0.62, 0.5 }, LINE, nil, Glass)
	b.oval("Areia", { -1.32, -0.62, 0.52 }, { 0.42, 0.34, 0.44 }, GOLD)
	for _, side in ipairs({ -1, 1 }) do b.shoe({ side * 0.5, -1.86, 0.5 }, side < 0 and RED or BOOK, 0.86) end
end

-- ---------- Pets ----------
function pets.pencil(k, b)
	-- Corpo de estojo, pescoço de lápis.
	local root = b.soft("Corpo", { 0, -0.56, -0.44 }, { 0.96, 0.8, 1.5 }, PENCIL, nil, 0.18)
	for _, spec in ipairs({ { 0.48, -0.44, -0.1 }, { -0.48, -0.6, -0.5 }, { 0.48, -0.62, -0.84 }, { -0.48, -0.4, -0.96 } }) do
		b.box("Pinta", { spec[1], spec[2], spec[3] }, { 0.06, 0.3, 0.32 }, PENCIL_DARK, rot(24, 0, 0))
	end
	pencil(b, 0, 0.34, 0.16, 1.5, 0.52, PENCIL, rot(12, 0, 0))
	b.rod("Virola", { 0, -0.24, 0.06 }, 0.2, 0.64, STEEL, rot(12, 0, 0), Metal)
	b.head("pencil", 0, 1.34, 0.46, 1.04)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.08, -0.94 }) do
			k.part("Foot", v(0.26, 0.4, 0.28), b.frame(side * 0.32, -1.02, z), PENCIL)
			k.part("Foot", v(0.29, 0.14, 0.31), b.frame(side * 0.32, -1.18, z), ERASER)
		end
	end
	b.take()
	b.rod("Cauda", { 0, -0.36, -1.3 }, 0.6, 0.12, PENCIL_DARK, rot(-36, 0, 0))
	b.oval("Cauda", { 0, -0.14, -1.52 }, { 0.26, 0.3, 0.26 }, INK)
	k.swing(b.take(), b.at3(0, -0.44, -1.1), Vector3.yAxis, 0.5, 5)
	return root
end

function pets.turtle(k, b)
	local root = b.soft("Casco", { 0, -0.3, -0.4 }, { 1.7, 1.2, 1.7 }, PACK, nil, 0.32)
	b.soft("Casco", { 0, -0.82, -0.4 }, { 1.8, 0.24, 1.8 }, PACK_DARK, nil, 0.08)
	b.soft("Bolso", { 0, -0.34, -1.24 }, { 1.1, 0.66, 0.26 }, PACK_DARK, nil, 0.08)
	b.box("Ziper", { 0, -0.08, -1.39 }, { 0.9, 0.07, 0.04 }, GOLD, nil, Metal)
	for index = -4, 4 do b.box("Ziper", { index * 0.17, 0.32 - index * index * 0.016, -0.36 }, { 0.11, 0.1, 0.09 }, index % 2 == 0 and GOLD or STEEL, nil, Metal) end
	b.box("Alca", { 0, 0.42, -0.9 }, { 0.6, 0.14, 0.16 }, PACK_DARK)
	b.head("turtle", 0, 0.42, 0.76, 1.08)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.24, -1.0 }) do k.part("Foot", v(0.46, 0.38, 0.52), b.frame(side * 0.72, -1.06, z), TURTLE) end
		b.box("Alca", { side * 0.6, -0.24, 0.42 }, { 0.2, 0.9, 0.1 }, PACK_DARK, rot(-14, 0, side * 6))
	end
	b.take()
	-- Chaveiro de estrela balançando.
	b.rod("Chaveiro", { 0.92, -0.3, -0.7 }, 0.3, 0.06, STEEL, nil, Metal)
	b.box("Chaveiro", { 0.94, -0.56, -0.7 }, { 0.09, 0.3, 0.3 }, GOLD)
	b.box("Chaveiro", { 0.94, -0.56, -0.7 }, { 0.09, 0.3, 0.3 }, GOLD, rot(45, 0, 0))
	k.swing(b.take(), b.at3(0.92, -0.14, -0.7), Vector3.xAxis, 0.5, 4)
	return root
end

function pets.glue(k, b)
	local root = b.soft("Corpo", { 0, -0.94, -0.14 }, { 1.0, 0.42, 2.2 }, SNAIL, nil, 0.14)
	b.oval("Rastro", { 0, -1.14, -1.3 }, { 0.8, 0.12, 0.9 }, WHITE)
	k.part("Foot", v(0.8, 0.12, 1.6), b.frame(0, -1.16, -0.1), hex("#A5D3E4"))
	-- Casco: tubo de cola inclinado, de tampa laranja.
	local tube = Base.child(b, 0, -0.06, -0.5, rot(-16, 0, 0))
	tube.soft("Tubo", { 0, 0, 0 }, { 1.24, 1.4, 1.0 }, GLUE, nil, 0.22)
	tube.box("Rotulo", { 0, -0.1, 0 }, { 1.27, 0.74, 1.03 }, BOOK)
	tube.box("Rotulo", { 0, -0.1, 0 }, { 1.28, 0.46, 1.04 }, WHITE)
	for _, side in ipairs({ -1, 1 }) do
		tube.box("Letra", { side * 0.66, -0.1, 0 }, { 0.03, 0.26, 0.26 }, RED, rot(45, 0, 0))
	end
	tube.rod("Tampa", { 0, 0.82, 0 }, 0.3, 0.74, CAP)
	tube.rod("Tampa", { 0, 1.08, 0 }, 0.3, 0.44, CAP)
	tube.oval("Cola", { 0, 1.3, 0 }, { 0.3, 0.34, 0.3 }, WHITE)
	tube.oval("Cola", { 0.36, 0.52, 0.42 }, { 0.26, 0.6, 0.24 }, WHITE)
	b.head("glue", 0, -0.12, 0.78, 1.0)
	return root
end

function pets.book(k, b)
	local root = b.soft("Corpo", { 0, -0.36, -0.1 }, { 1.0, 1.0, 0.9 }, FEATHER, nil, 0.2)
	b.soft("Peito", { 0, -0.34, 0.32 }, { 0.72, 0.84, 0.2 }, PAGE, nil, 0.06)
	for index = 0, 2 do b.box("Linha", { 0, -0.12 - index * 0.18, 0.43 }, { 0.5 - index * 0.06, 0.05, 0.02 }, BOOK_DARK) end
	b.head("book", 0, 0.66, 0.1, 1.12)
	for index = -1, 1 do b.soft("Cauda", { index * 0.26, -0.86, -0.72 }, { 0.3, 0.12, 0.8 }, index == 0 and PAGE or BOOK, rot(-24, index * -14, 0), 0.03) end
	for _, side in ipairs({ -1, 1 }) do
		k.part("Foot", v(0.34, 0.16, 0.44), b.frame(side * 0.28, -1.06, 0.12), GOLD)
		b.take()
		-- Asa = meio livro aberto: capa azul por trás, páginas na frente.
		b.soft("Capa", { side * 1.2, -0.02, -0.26 }, { 1.4, 1.26, 0.12 }, BOOK, rot(0, side * 12, side * 10), 0.04)
		b.box("Paginas", { side * 1.18, 0.0, -0.13 }, { 1.26, 1.12, 0.16 }, PAGE, rot(0, side * 12, side * 10))
		for index = 0, 3 do b.box("Texto", { side * (1.18 - (index == 3 and 0.18 or 0)), 0.32 - index * 0.2, -0.03 }, { index == 3 and 0.6 or 0.96, 0.06, 0.03 }, index == 0 and RED or BOOK_DARK, rot(0, side * 12, side * 10)) end
		b.box("Fita", { side * 1.6, -0.66, -0.12 }, { 0.12, 0.4, 0.04 }, GOLD, rot(0, 0, side * 10))
		k.swing(b.take(), b.at3(side * 0.5, 0, -0.2), Vector3.yAxis, side * 0.5, 4.4)
	end
	return root
end

function pets.exam(k, b)
	b.head("exam", 0, 0.34, 0, 1.18)
	local root = k.model:GetChildren()[1]
	for _, side in ipairs({ -1, 1 }) do
		b.rod("Perna", { side * 0.42, -1.0, -0.04 }, 0.44, 0.15, INK)
		b.shoe({ side * 0.44, -1.52, 0.04 }, side < 0 and RED or BOOK, 0.94)
		b.take()
		b.soft("Braco", { side * 1.2, 0.02, 0.1 }, { 0.62, 0.16, 0.16 }, INK, rot(0, 0, side * 20), 0.04)
		b.soft("Luva", { side * 1.56, 0.16, 0.16 }, { 0.36, 0.34, 0.3 }, WHITE, nil, 0.08)
		if side > 0 then -- caneta vermelha corrigindo o ar
			b.rod("Caneta", { 1.62, 0.72, 0.22 }, 1.2, 0.2, RED, rot(0, 0, -10))
			b.rod("Caneta", { 1.73, 1.38, 0.22 }, 0.16, 0.13, STEEL, rot(0, 0, -10), Metal)
			b.box("Presilha", { 1.7, 0.6, 0.34 }, { 0.07, 0.6, 0.05 }, GOLD, rot(0, 0, -10), Metal)
		else -- cronômetro
			b.rod("Relogio", { -1.66, 0.52, 0.2 }, 0.2, 0.68, GOLD, rot(90, 0, 0), Metal)
			b.rod("Relogio", { -1.66, 0.52, 0.28 }, 0.08, 0.54, WHITE, rot(90, 0, 0))
			b.box("Ponteiro", { -1.66, 0.6, 0.34 }, { 0.06, 0.24, 0.03 }, INK)
			b.box("Ponteiro", { -1.58, 0.52, 0.34 }, { 0.2, 0.06, 0.03 }, RED)
			b.rod("Relogio", { -1.66, 0.92, 0.2 }, 0.16, 0.16, GOLD, nil, Metal)
		end
		k.swing(b.take(), b.at3(side * 0.94, -0.06, 0.05), Vector3.zAxis, 0.3, 5, side > 0 and 0 or 1.5)
	end
	return root
end

return School
