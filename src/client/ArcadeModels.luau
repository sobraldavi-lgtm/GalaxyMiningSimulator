-- Bichos, ferramentas e mochilas de Pixelônia, o planeta-fliperama (só apresentação).
-- Personagens originais: camaleão-controle, joaninha-joystick, cachorro-cartucho, gato
-- de cubinhos e o Chefão Final, um gabinete que ganhou vida. Mesmo pincel de
-- BrainrotModels: frente em +Z, +Y para cima, x à direita de quem olha.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local handle, gauge, straps, child = Base.handle, Base.gauge, Base.straps, Base.child

local function hex(value) return Color3.fromHex(value) end
local INK, WHITE = hex("#1B1A20"), hex("#FFFDF8")
local GOLD, STEEL, DARK, SHELL = hex("#FFC93C"), hex("#C9CED6"), hex("#2B2F36"), hex("#E9E7DE")
local LIZARD, LIZARD_DARK, BELLY = hex("#6BC24A"), hex("#468A2F"), hex("#D6EFA2")
local RED, RED_DARK, CYAN, LIME = hex("#E23B3B"), hex("#A8272B"), hex("#37C8E8"), hex("#8CE03A")
local CART, CART_DARK, LABEL, TONGUE = hex("#7C8496"), hex("#565D6E"), hex("#FFE9B0"), hex("#F47C8E")
local TABBY, TABBY_DARK, CREAM = hex("#F2A03C"), hex("#C46E1E"), hex("#FFE9C9")
local BOSS, BOSS_DARK, SCREEN, FIRE = hex("#7A4FE0"), hex("#4F2FA3"), hex("#15131F"), hex("#FF8A2B")
local PINK = hex("#F7A3A3")
local Metal, Neon = Enum.Material.Metal, Enum.Material.Neon
local v, rad = Vector3.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local Arcade = { heads = {}, tools = {}, packs = {}, pets = {} }
Arcade.eyes = {
	gamepad = { 0, 0.24, 0.42, 0.46, 0.5 }, joystick = { 0, 0.02, 0.5, 0.27, 0.46 }, cartridge = { 0, 0.3, 0.36, 0.3, 0.46 },
	voxelcat = { 0, 0.08, 0.5, 0.26, 0.4 }, boss = { 0, 0.3, 0.38, 0.32, 0.46 },
}
local heads, tools, packs, pets = Arcade.heads, Arcade.tools, Arcade.packs, Arcade.pets
local function eyes(b, look, aim)
	local e = Arcade.eyes[look]
	b.look({ e[1], e[2], e[3] }, e[4], e[5], aim or 0)
end

-- Peças de controle reaproveitadas.
local function cross(b, x, y, z, size, color) -- direcional
	b.box("Direcional", { x, y, z }, { size, size * 0.34, 0.12 }, color or DARK)
	b.box("Direcional", { x, y, z }, { size * 0.34, size, 0.12 }, color or DARK)
	b.oval("Direcional", { x, y, z + 0.05 }, { size * 0.2, size * 0.2, 0.08 }, STEEL)
end
local function buttons(b, x, y, z, size) -- quatro botões coloridos
	for index, spec in ipairs({ { 0, 1, GOLD }, { 1, 0, RED }, { 0, -1, LIME }, { -1, 0, CYAN } }) do
		b.rod("Botao", { x + spec[1] * size, y + spec[2] * size, z + index * 0.002 }, 0.14, size * 1.05, spec[3], rot(90, 0, 0))
	end
end
local function coin(b, x, y, z, size, turn)
	local own = child(b, x, y, z, turn)
	own.rod("Ficha", { 0, 0, 0 }, size * 0.2, size, GOLD, rot(90, 0, 0), Metal)
	own.rod("Ficha", { 0, 0, 0 }, size * 0.23, size * 0.74, hex("#E79A1C"), rot(90, 0, 0), Metal)
	own.box("Ficha", { 0, 0, 0 }, { size * 0.2, size * 0.42, size * 0.26 }, GOLD, nil, Metal)
end
-- Desenho de pixels: linhas de texto, um quadradinho por letra (sequências viram uma peça só).
local function pixels(b, name, rows, x, y, z, cell, depth, colors, material)
	for line, text in ipairs(rows) do
		local start = 1
		for index = 2, #text + 1 do
			if text:sub(index, index) ~= text:sub(start, start) then
				local color = colors[text:sub(start, start)]
				if color then
					b.box(name, { x + ((start + index - 1) / 2 - #text / 2 - 0.5) * cell, y + (#rows / 2 - line + 0.5) * cell, z }, { (index - start) * cell, cell, depth }, color, nil, material)
				end
				start = index
			end
		end
	end
end
local HEART = { ".RR.RR.", "RWRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..." }

-- ---------- Cabeças ----------
-- Camaleão: olhos em torre, cada um para um lado, e botões de disparo na crista.
function heads.gamepad(b)
	b.soft("Cabeca", { 0, 0, 0 }, { 1.12, 0.84, 0.98 }, LIZARD, nil, 0.2)
	b.soft("Queixo", { 0, -0.28, 0.24 }, { 0.92, 0.3, 0.72 }, BELLY, nil, 0.08)
	b.box("Boca", { 0, -0.14, 0.52 }, { 0.72, 0.06, 0.05 }, LIZARD_DARK)
	for index = 0, 2 do b.soft("Crista", { 0, 0.52 - index * 0.04, 0.06 - index * 0.3 }, { 0.22, 0.4 - index * 0.06, 0.26 }, index == 1 and GOLD or LIZARD_DARK, rot(-14, 0, 0), 0.05) end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Boca", { side * 0.4, -0.08, 0.5 }, { 0.16, 0.06, 0.05 }, LIZARD_DARK, rot(0, 0, side * 42))
		b.oval("Torre", { side * 0.46, 0.24, 0.16 }, { 0.68, 0.68, 0.62 }, LIZARD)
		b.oval("Torre", { side * 0.46, 0.24, 0.3 }, { 0.58, 0.6, 0.4 }, LIZARD_DARK)
		b.soft("Gatilho", { side * 0.4, 0.66, -0.12 }, { 0.42, 0.16, 0.34 }, DARK, rot(0, 0, side * -14), 0.04)
	end
	if b.eyes then
		local e = Arcade.eyes.gamepad
		for _, side in ipairs({ -1, 1 }) do
			b.oval("Branco", { side * e[4], e[2], e[3] }, { 0.46, 0.5, 0.16 }, WHITE)
			b.oval("Olho", { side * e[4] + side * 0.07, e[2] + side * 0.05, e[3] + 0.06 }, { 0.24, 0.28, 0.12 }, INK)
			b.oval("Brilho", { side * e[4] + side * 0.07 - 0.05, e[2] + side * 0.05 + 0.07, e[3] + 0.11 }, { 0.09, 0.1, 0.05 }, WHITE)
		end
	end
end

-- Joaninha: a antena é uma alavanca de fliperama.
function heads.joystick(b)
	b.oval("Cabeca", { 0, -0.02, 0 }, { 1.22, 1.08, 1.12 }, DARK)
	b.oval("Capuz", { 0, 0.2, -0.1 }, { 1.32, 0.92, 1.14 }, RED)
	for _, spot in ipairs({ { 0.4, 0.44, 0.24, 0.24 }, { -0.44, 0.42, 0.2, 0.2 }, { 0, 0.6, -0.34, 0.26 } }) do b.oval("Pinta", { spot[1], spot[2], spot[3] }, { spot[4], spot[4], spot[4] }, INK) end
	b.rod("Coifa", { 0, 0.66, 0 }, 0.14, 0.5, INK)
	b.rod("Coifa", { 0, 0.76, 0 }, 0.12, 0.36, DARK)
	b.rod("Alavanca", { 0.05, 1.08, 0 }, 0.7, 0.13, STEEL, rot(0, 0, -8), Metal)
	b.oval("Bola", { 0.11, 1.5, 0 }, { 0.5, 0.5, 0.5 }, RED)
	b.oval("Bola", { 0.02, 1.6, 0.18 }, { 0.14, 0.14, 0.08 }, WHITE)
	b.box("Boca", { 0, -0.3, 0.5 }, { 0.3, 0.07, 0.05 }, TONGUE)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Boca", { side * 0.18, -0.26, 0.49 }, { 0.12, 0.07, 0.05 }, TONGUE, rot(0, 0, side * 40))
		b.oval("Bochecha", { side * 0.44, -0.2, 0.42 }, { 0.2, 0.14, 0.08 }, TONGUE)
	end
	eyes(b, "joystick")
end

-- Cachorro-cartucho: rótulo na testa, orelhas moles e contatos dourados nos dentes.
function heads.cartridge(b)
	b.box("Cartucho", { 0, 0.18, 0 }, { 1.34, 1.24, 0.6 }, CART)
	b.box("Cartucho", { 0, 0.86, 0 }, { 1.06, 0.2, 0.6 }, CART)
	for index = -1, 1 do b.box("Ranhura", { index * 0.24, 0.84, 0.31 }, { 0.12, 0.18, 0.04 }, CART_DARK) end
	b.box("Rotulo", { 0, 0.34, 0.3 }, { 1.1, 0.72, 0.04 }, LABEL)
	b.box("Rotulo", { 0, 0.64, 0.31 }, { 1.1, 0.14, 0.04 }, RED)
	b.soft("Focinho", { 0, -0.14, 0.5 }, { 0.66, 0.44, 0.5 }, WHITE, nil, 0.12)
	b.oval("Nariz", { 0, 0.04, 0.76 }, { 0.28, 0.2, 0.16 }, INK)
	b.box("Lingua", { 0.12, -0.42, 0.62 }, { 0.2, 0.34, 0.08 }, TONGUE, rot(-8, 0, 0))
	for index = -3, 3 do b.box("Contato", { index * 0.16, -0.5, 0 }, { 0.09, 0.16, 0.5 }, GOLD, nil, Metal) end
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Orelha", { side * 0.82, 0.38, 0 }, { 0.32, 0.86, 0.42 }, CART_DARK, rot(0, 0, side * 14), 0.1)
		b.oval("Sobrancelha", { side * 0.3, 0.58, 0.34 }, { 0.26, 0.12, 0.08 }, CART_DARK, rot(0, 0, side * -12))
	end
	eyes(b, "cartridge")
end

-- Gato de oito bits: só cubos, até o bigode.
function heads.voxelcat(b)
	b.box("Cabeca", { 0, 0, 0 }, { 1.2, 0.96, 0.96 }, TABBY)
	b.box("Cabeca", { 0, 0, 0 }, { 1.36, 0.64, 0.8 }, TABBY)
	b.box("Focinho", { 0, -0.24, 0.5 }, { 0.64, 0.32, 0.16 }, CREAM)
	b.box("Nariz", { 0, -0.14, 0.6 }, { 0.16, 0.1, 0.08 }, TONGUE)
	for _, spec in ipairs({ { 0, -0.27, 0.08 }, { -0.16, -0.33, 0.16 }, { 0.16, -0.33, 0.16 } }) do b.box("Boca", { spec[1], spec[2], 0.585 }, { spec[3], 0.07, 0.03 }, INK) end
	for index = -1, 1 do b.box("Listra", { index * 0.24, 0.42, 0.3 }, { 0.13, 0.16, 0.42 }, TABBY_DARK) end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Orelha", { side * 0.44, 0.6, 0 }, { 0.4, 0.26, 0.4 }, TABBY)
		b.box("Orelha", { side * 0.5, 0.82, 0 }, { 0.24, 0.22, 0.4 }, TABBY)
		b.box("Orelha", { side * 0.46, 0.64, 0.2 }, { 0.2, 0.18, 0.04 }, TONGUE)
		b.box("Listra", { side * 0.66, -0.02, 0.06 }, { 0.08, 0.14, 0.5 }, TABBY_DARK)
		for index = 0, 1 do b.box("Bigode", { side * 0.66, -0.16 - index * 0.16, 0.46 }, { 0.4, 0.05, 0.05 }, INK) end
		if b.eyes then
			b.box("Branco", { side * 0.27, 0.08, 0.49 }, { 0.34, 0.4, 0.08 }, WHITE)
			b.box("Olho", { side * 0.27, 0.04, 0.53 }, { 0.2, 0.3, 0.06 }, INK)
			b.box("Brilho", { side * 0.27 - 0.05, 0.14, 0.565 }, { 0.09, 0.1, 0.03 }, WHITE)
		end
	end
end

-- Chefão Final: gabinete roxo, cara na tela, letreiro em brasa e dentes na entrada de fichas.
function heads.boss(b)
	b.box("Gabinete", { 0, 0.1, -0.1 }, { 1.7, 1.86, 0.9 }, BOSS)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Lateral", { side * 0.88, 0.16, -0.02 }, { 0.12, 2.04, 1.1 }, GOLD)
		b.box("Chifre", { side * 0.92, 1.24, -0.06 }, { 0.3, 0.34, 0.34 }, WHITE, rot(0, 0, side * -20))
		b.box("Chifre", { side * 1.06, 1.5, -0.06 }, { 0.2, 0.34, 0.22 }, WHITE, rot(0, 0, side * -4))
		b.box("Chifre", { side * 1.06, 1.72, -0.06 }, { 0.11, 0.2, 0.12 }, WHITE)
	end
	b.box("Letreiro", { 0, 1.12, 0.1 }, { 1.62, 0.4, 0.8 }, FIRE, nil, Neon)
	pixels(b, "Letreiro", { "R.R.R.R.R", "RRRRRRRRR" }, 0, 1.12, 0.52, 0.15, 0.06, { R = RED_DARK })
	b.box("Tela", { 0, 0.3, 0.32 }, { 1.5, 1.04, 0.1 }, SCREEN)
	b.box("Moldura", { 0, -0.26, 0.4 }, { 1.62, 0.14, 0.26 }, BOSS_DARK)
	-- Boca: a porta das fichas, cheia de dentes.
	b.box("Boca", { 0, -0.56, 0.36 }, { 1.24, 0.42, 0.1 }, SCREEN)
	for index = -2, 2 do
		b.box("Dente", { index * 0.24, -0.42, 0.43 }, { 0.15, 0.16, 0.08 }, WHITE)
		if index ~= 0 then b.box("Dente", { index * 0.24 - 0.06, -0.71, 0.43 }, { 0.13, 0.14, 0.08 }, WHITE) end
	end
	b.box("Ficha", { 0.06, -0.7, 0.45 }, { 0.09, 0.16, 0.06 }, GOLD, nil, Neon)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 2 do b.box("Sobrancelha", { side * (0.14 + index * 0.17), 0.58 + index * 0.08, 0.42 }, { 0.18, 0.13, 0.06 }, RED, nil, Neon) end
	end
	eyes(b, "boss")
end

-- ---------- Ferramentas ----------
-- Martelo Joystinha: a base do joystick é a marreta, e a alavanca vibra.
function tools.joystick(b)
	handle(b, true, RED)
	b.soft("Base", { 0, 2.36, -0.06 }, { 2.3, 0.94, 1.16 }, DARK, nil, 0.14)
	b.box("Faixa", { 0, 2.1, -0.06 }, { 2.34, 0.14, 1.2 }, RED)
	b.box("Faixa", { 0, 1.94, -0.06 }, { 2.2, 0.06, 1.1 }, GOLD)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Batente", { side * 1.28, 2.36, -0.06 }, { 0.34, 1.16, 1.3 }, STEEL, nil, 0.1, Metal)
		b.rod("Botao", { side * 0.84, 2.48, 0.54 }, 0.14, 0.36, side < 0 and CYAN or GOLD, rot(90, 0, 0))
		b.rod("Botao", { side * 0.76, 2.9, -0.06 }, 0.16, 0.42, side < 0 and LIME or RED)
	end
	heads.joystick(child(b, 0, 2.9, 0.3, nil, 1.0))
	return 2.4, v(1.4, 2.4, 0), v(-1.4, 2.4, 0), v(1.4, 2.4, 0)
end

-- Broca Cartuchorro: fichas afinando até a ponta, com o cachorro soprando o pó.
function tools.cartridge(b)
	handle(b, false, RED)
	b.soft("Console", { 0, 1.1, -0.06 }, { 1.5, 0.6, 1.1 }, SHELL, nil, 0.12)
	b.box("Console", { 0, 1.42, -0.06 }, { 1.2, 0.1, 0.7 }, DARK)
	b.oval("Luz", { 0.5, 1.12, 0.5 }, { 0.14, 0.14, 0.08 }, RED, nil, Neon)
	b.box("Botao", { -0.42, 1.12, 0.5 }, { 0.4, 0.14, 0.06 }, CART)
	for index = 0, 5 do
		local width = 1.16 - index * 0.17
		b.rod("Ficha", { 0, 2.86 + index * 0.27, -0.06 }, 0.24, width, index % 2 == 0 and GOLD or hex("#E79A1C"), rot(index % 2 == 0 and 7 or -7, 0, index % 2 == 0 and 5 or -5), Metal)
	end
	b.rod("Ponta", { 0, 4.52, -0.06 }, 0.42, 0.18, STEEL, nil, Metal)
	heads.cartridge(child(b, 0, 2.02, 0.1, nil, 0.98))
	return 2, v(0, 4.7, 0), v(0, 2.8, 0), v(0, 4.6, 0)
end

-- Lâmina Miaupixel: espada de quadradinhos, com serrilhado e tudo.
function tools.voxelcat(b)
	handle(b, true, TABBY)
	for index = 0, 5 do
		local y = 2.9 + index * 0.38
		b.box("Lamina", { 0, y, -0.14 }, { 0.92 - (index == 5 and 0.46 or 0), 0.38, 0.2 }, index % 2 == 0 and CYAN or hex("#8FE3F5"))
		b.box("Fio", { 0.5 - (index == 5 and 0.23 or 0), y, -0.14 }, { 0.2, 0.38, 0.16 }, WHITE)
		if index < 5 then b.box("Fio", { -0.5, y, -0.14 }, { 0.16, 0.38, 0.16 }, hex("#1E8FB0")) end
	end
	b.box("Ponta", { 0.02, 5.16, -0.14 }, { 0.22, 0.24, 0.18 }, WHITE)
	for _, side in ipairs({ -1, 1 }) do -- guarda em degraus
		b.box("Guarda", { side * 0.86, 2.14, -0.1 }, { 0.42, 0.42, 0.42 }, GOLD)
		b.box("Guarda", { side * 1.2, 2.36, -0.1 }, { 0.32, 0.42, 0.36 }, GOLD)
	end
	pixels(b, "Vida", HEART, 0.92, 3.42, 0.04, 0.09, 0.1, { R = RED, W = WHITE })
	heads.voxelcat(child(b, 0, 2.3, 0.32, nil, 1.04))
	return 2.4, v(0.1, 5.2, 0), v(0, 2.7, 0), v(0.1, 5.1, 0)
end

-- Picareta Chefão Final: o gabinete no meio e duas lâminas em degrau, uma de fogo.
function tools.boss(b)
	handle(b, true, BOSS)
	b.soft("Encaixe", { 0, 1.92, 0 }, { 0.9, 0.36, 0.7 }, DARK, nil, 0.08, Metal)
	for _, side in ipairs({ -1, 1 }) do
		for index = 0, 3 do
			local size = 0.66 - index * 0.13
			b.box("Braco", { side * (1.12 + index * 0.42), 3.04 - index * index * 0.13, -0.16 }, { 0.46, size, size * 0.8 },
				side < 0 and (index % 2 == 0 and STEEL or WHITE) or (index % 2 == 0 and FIRE or GOLD), nil, side < 0 and Metal or Neon)
		end
		b.box("Ponta", { side * 2.68, 1.7, -0.16 }, { 0.2, 0.36, 0.2 }, side < 0 and WHITE or RED, nil, side < 0 and Metal or Neon)
	end
	heads.boss(child(b, 0, 2.94, 0.06, nil, 0.98))
	coin(b, 0, 0.98, 0.3, 0.62)
	return 3, v(2.6, 1.9, 0), v(-2.4, 2.1, 0), v(2.4, 2.1, 0)
end

-- ---------- Mochilas ----------
-- Camaleão agarrado num controle do tamanho das costas.
function packs.gamepad(b)
	straps(b, LIZARD_DARK)
	b.soft("Controle", { 0, -0.24, 0.5 }, { 2.3, 1.16, 0.72 }, SHELL, nil, 0.24)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Punho", { side * 0.92, -0.92, 0.54 }, { 0.72, 1.1, 0.7 }, SHELL, rot(0, 0, side * 16), 0.22)
		b.rod("Analogico", { side * 0.42, -0.66, 0.9 }, 0.16, 0.42, DARK, rot(90, 0, 0))
		b.rod("Analogico", { side * 0.42, -0.66, 1.0 }, 0.12, 0.3, CART, rot(90, 0, 0))
		b.soft("Gatilho", { side * 0.84, 0.4, 0.46 }, { 0.6, 0.2, 0.44 }, DARK, nil, 0.05)
		b.soft("Pata", { side * 0.62, 0.4, 0.84 }, { 0.34, 0.24, 0.34 }, LIZARD, nil, 0.06)
	end
	cross(b, -0.76, -0.14, 0.88, 0.56)
	buttons(b, 0.76, -0.14, 0.86, 0.17)
	gauge(b, { 0, -0.2, 0.92 }, LIME, 0.36, 0.66)
	heads.gamepad(child(b, 0, 0.94, 0.56, nil, 1.18))
	-- Cabo enrolado como rabo de camaleão.
	b.stroke("Cabo", { { 0.9, -1.4 }, { 1.4, -1.52 }, { 1.66, -1.2 }, { 1.48, -0.94 }, { 1.26, -1.08 }, { 1.36, -1.24 } }, 0.5, 0.17, 0.2, LIZARD_DARK)
end

-- Console com o cachorro encaixado no lugar do cartucho.
function packs.cartridge(b)
	straps(b, CART_DARK)
	b.soft("Console", { 0, -0.62, 0.62 }, { 2.2, 0.98, 1.2 }, SHELL, nil, 0.16)
	b.box("Console", { 0, -0.1, 0.56 }, { 1.7, 0.12, 0.9 }, DARK)
	b.box("Faixa", { 0, -0.92, 0.62 }, { 2.24, 0.16, 1.24 }, CART)
	b.oval("Luz", { 0.9, -0.42, 1.24 }, { 0.14, 0.14, 0.08 }, RED, nil, Neon)
	for index = 0, 1 do b.box("Botao", { 0.66, -0.62 - index * 0.2, 1.24 }, { 0.46, 0.13, 0.06 }, index == 0 and RED or CART) end
	gauge(b, { -0.6, -0.62, 1.28 }, GOLD, 0.42, 0.64)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Pata", { side * 0.56, 0.06, 1.12 }, { 0.4, 0.26, 0.4 }, WHITE, nil, 0.08)
		coin(b, side * 1.28, -0.94 + side * 0.1, 0.62, 0.66, rot(0, side * 90, side * 12))
	end
	heads.cartridge(child(b, 0, 0.68, 0.62, nil, 1.16))
end

-- Bloco de pixels: gato no alto, três vidas embaixo.
function packs.voxelcat(b)
	straps(b, TABBY_DARK)
	b.box("Bloco", { 0, -0.32, 0.56 }, { 1.9, 1.7, 1.04 }, TABBY)
	b.box("Bloco", { 0, -0.32, 0.56 }, { 2.08, 1.4, 0.8 }, TABBY)
	b.box("Barriga", { 0, -0.34, 1.08 }, { 1.4, 1.24, 0.08 }, CREAM)
	for index = -1, 1 do
		b.box("Listra", { 1.05, 0.1 + index * 0.42, 0.56 }, { 0.06, 0.18, 0.6 }, TABBY_DARK)
		b.box("Listra", { -1.05, 0.1 + index * 0.42, 0.56 }, { 0.06, 0.18, 0.6 }, TABBY_DARK)
		pixels(b, "Vida", HEART, index * 0.44, -0.74, 1.15, 0.055, 0.08, { R = index < 1 and RED or CART, W = WHITE })
	end
	gauge(b, { 0, -0.16, 1.14 }, RED, 0.94, 0.44)
	for _, side in ipairs({ -1, 1 }) do b.box("Pata", { side * 0.6, -1.26, 0.8 }, { 0.46, 0.3, 0.6 }, CREAM) end
	for index, spec in ipairs({ { 1.2, -0.9 }, { 1.44, -0.66 }, { 1.44, -0.3 }, { 1.44, 0.06 } }) do b.box("Cauda", { spec[1], spec[2], 0.3 }, { 0.34, 0.36, 0.34 }, index % 2 == 0 and TABBY_DARK or TABBY) end
	heads.voxelcat(child(b, 0, 1.0, 0.62, nil, 1.24))
end

-- O Chefão nas costas, de capa de fogo e joystick de reserva.
function packs.boss(b)
	straps(b, INK)
	heads.boss(child(b, 0, 0.1, 0.62, nil, 1.2))
	b.soft("Painel", { 0, -1.12, 0.96 }, { 1.98, 0.3, 0.8 }, DARK, rot(14, 0, 0), 0.08)
	b.rod("Alavanca", { -0.6, -0.82, 1.14 }, 0.5, 0.1, STEEL, nil, Metal)
	b.oval("Bola", { -0.6, -0.52, 1.14 }, { 0.3, 0.3, 0.3 }, RED)
	for index, color in ipairs({ CYAN, LIME, GOLD }) do b.rod("Botao", { 0.02 + index * 0.24, -0.93, 1.1 }, 0.1, 0.22, color, rot(14, 0, 0)) end
	gauge(b, { 0, -1.52, 0.9 }, FIRE, 1.1, 0.36)
	for index = -2, 2 do -- chamas no alto
		local tall = 0.8 - math.abs(index) * 0.14
		b.box("Chama", { index * 0.34, 1.74 + tall / 2 - 0.2, 0.42 }, { 0.32, tall, 0.3 }, index % 2 == 0 and FIRE or GOLD, nil, Neon)
	end
end

-- ---------- Pets ----------
function pets.gamepad(k, b)
	-- Corpo = controle em pé; os punhos são as patas da frente.
	local root = b.soft("Controle", { 0, -0.42, -0.04 }, { 1.86, 0.92, 0.62 }, SHELL, nil, 0.2)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Punho", { side * 0.76, -0.82, 0.02 }, { 0.54, 0.7, 0.56 }, SHELL, rot(0, 0, side * 14), 0.16)
		b.soft("Gatilho", { side * 0.68, 0.08, -0.08 }, { 0.5, 0.16, 0.4 }, DARK, nil, 0.04)
		k.part("Foot", v(0.46, 0.22, 0.6), b.frame(side * 0.78, -1.12, 0.1), LIZARD)
	end
	cross(b, -0.58, -0.4, 0.3, 0.46)
	buttons(b, 0.58, -0.4, 0.28, 0.14)
	b.soft("Costas", { 0, -0.5, -0.5 }, { 1.1, 0.8, 0.7 }, LIZARD, nil, 0.2)
	b.head("gamepad", 0, 0.52, 0.12, 1.16)
	b.take()
	-- Cauda-cabo em espiral, com o plugue na ponta.
	local tail = Base.child(b, 0.3, -0.5, -0.9, rot(0, 64, 0))
	tail.stroke("Cabo", { { 0, 0 }, { 0.5, -0.24 }, { 0.98, 0.02 }, { 1.06, 0.5 }, { 0.72, 0.8 }, { 0.36, 0.6 }, { 0.42, 0.3 }, { 0.64, 0.34 } }, 0, 0.18, 0.2, LIZARD_DARK)
	tail.box("Plugue", { 0.68, 0.44, 0 }, { 0.24, 0.2, 0.26 }, GOLD, nil, Metal)
	k.swing(b.take(), b.at3(0, -0.5, -0.7), Vector3.yAxis, 0.3, 3)
	return root
end

function pets.joystick(k, b)
	local root = b.oval("Corpo", { 0, -0.5, -0.36 }, { 1.7, 1.24, 1.74 }, DARK)
	b.oval("Barriga", { 0, -0.62, 0.34 }, { 1.0, 0.8, 0.5 }, hex("#4A505C"))
	b.head("joystick", 0, 0.32, 0.42, 1.06)
	for _, side in ipairs({ -1, 1 }) do
		for index, z in ipairs({ 0.24, -0.34, -0.9 }) do k.part("Foot", v(0.24, 0.24, 0.32), b.frame(side * (0.66 + (index == 2 and 0.1 or 0)), -1.1, z), INK) end
		b.take()
		-- Asa dura: vermelha com pintas-botão coloridas.
		b.oval("Asa", { side * 0.46, -0.24, -0.5 }, { 1.0, 1.1, 1.66 }, RED, rot(0, 0, side * 8))
		for index, spec in ipairs({ { 0.72, 0.1, -0.1, CYAN }, { 0.84, -0.12, -0.62, GOLD }, { 0.4, 0.3, -0.66, LIME } }) do
			b.oval("Pinta", { side * spec[1], spec[2] - 0.04, spec[3] }, { 0.34, 0.34, 0.34 }, INK)
			b.oval("Botao", { side * (spec[1] + 0.05), spec[2] + 0.04 + index * 0.001, spec[3] }, { 0.22, 0.24, 0.22 }, spec[4])
		end
		k.swing(b.take(), b.at3(side * 0.1, 0.1, -0.1), Vector3.zAxis, side * 0.16, 9)
	end
	return root
end

function pets.cartridge(k, b)
	local root = b.soft("Corpo", { 0, -0.6, -0.42 }, { 0.98, 0.8, 1.34 }, CART, nil, 0.18)
	b.soft("Peito", { 0, -0.56, 0.2 }, { 0.72, 0.64, 0.24 }, WHITE, nil, 0.08)
	b.box("Coleira", { 0, -0.2, 0.1 }, { 0.84, 0.16, 0.72 }, RED)
	b.box("Ranhura", { 0, -0.18, -0.6 }, { 0.6, 0.06, 0.6 }, CART_DARK)
	b.head("cartridge", 0, 0.5, 0.26, 1.06)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.08, -0.88 }) do
			k.part("Foot", v(0.34, 0.4, 0.38), b.frame(side * 0.32, -1.04, z), CART)
			k.part("Foot", v(0.37, 0.14, 0.46), b.frame(side * 0.32, -1.18, z + 0.04), WHITE)
		end
	end
	b.take()
	b.rod("Cauda", { 0, -0.12, -1.16 }, 0.62, 0.2, CART_DARK, rot(-34, 0, 0))
	b.oval("Cauda", { 0, 0.16, -1.34 }, { 0.26, 0.26, 0.26 }, WHITE)
	k.swing(b.take(), b.at3(0, -0.4, -1), Vector3.yAxis, 0.6, 9)
	b.take()
	-- Pó que sai quando ele sopra.
	for index, spec in ipairs({ { 0.62, 0.12, 1.24, 0.24 }, { 0.84, 0.3, 1.42, 0.18 }, { 0.5, 0.4, 1.5, 0.14 } }) do b.oval("Po", { spec[1], spec[2], spec[3] + index * 0.01 }, { spec[4], spec[4], spec[4] }, SHELL) end
	k.swing(b.take(), b.at3(0.3, 0.2, 1), Vector3.zAxis, 0.4, 4)
	return root
end

function pets.voxelcat(k, b)
	local root = b.box("Corpo", { 0, -0.56, -0.42 }, { 0.96, 0.76, 1.44 }, TABBY)
	b.box("Barriga", { 0, -0.72, 0.31 }, { 0.6, 0.46, 0.06 }, CREAM)
	for index = 0, 2 do b.box("Listra", { 0, -0.36, -0.1 - index * 0.38 }, { 1.0, 0.42, 0.16 }, TABBY_DARK) end
	b.head("voxelcat", 0, 0.32, 0.3, 1.1)
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0.08, -0.92 }) do
			k.part("Foot", v(0.32, 0.36, 0.32), b.frame(side * 0.3, -1.02, z), TABBY)
			k.part("Foot", v(0.32, 0.16, 0.36), b.frame(side * 0.3, -1.18, z + 0.02), CREAM)
		end
	end
	b.take()
	for index, spec in ipairs({ { -0.3, -1.24 }, { -0.02, -1.46 }, { 0.28, -1.46 }, { 0.58, -1.46 }, { 0.84, -1.26 } }) do
		b.box("Cauda", { 0, spec[1], spec[2] }, { 0.28, 0.3, 0.3 }, index % 2 == 0 and TABBY_DARK or TABBY)
	end
	k.swing(b.take(), b.at3(0, -0.4, -1.1), Vector3.zAxis, 0.32, 3)
	-- Coração de vida extra girando em volta.
	pixels(b, "Vida", HEART, 1.02, 1.1, 0.2, 0.09, 0.1, { R = RED, W = WHITE })
	k.swing(b.take(), b.at3(1.02, 1.1, 0.2), Vector3.yAxis, 0.9, 2.4)
	return root
end

function pets.boss(k, b)
	b.head("boss", 0, 0.32, 0, 1.12)
	local root = k.model:GetChildren()[1]
	b.soft("Painel", { 0, -0.62, 0.42 }, { 1.86, 0.26, 0.7 }, DARK, rot(14, 0, 0), 0.07)
	for index, color in ipairs({ CYAN, LIME, GOLD }) do b.rod("Botao", { 0.04 + index * 0.24, -0.46, 0.54 }, 0.1, 0.22, color, rot(14, 0, 0)) end
	for _, side in ipairs({ -1, 1 }) do
		b.box("Perna", { side * 0.5, -0.98, -0.08 }, { 0.3, 0.44, 0.34 }, INK)
		b.shoe({ side * 0.5, -1.5, 0 }, side < 0 and RED or CYAN, 1.02)
		b.take()
		-- Mãos de luva: uma segura o joystick, a outra joga fichas.
		b.box("Braco", { side * 1.24, -0.04, 0.08 }, { 0.5, 0.2, 0.2 }, INK, rot(0, 0, side * 24))
		b.soft("Luva", { side * 1.62, 0.18, 0.18 }, { 0.48, 0.44, 0.42 }, WHITE, nil, 0.1)
		if side < 0 then
			b.soft("Joystick", { -1.68, 0.5, 0.24 }, { 0.6, 0.24, 0.5 }, DARK, nil, 0.06)
			b.rod("Alavanca", { -1.68, 0.86, 0.24 }, 0.5, 0.1, STEEL, nil, Metal)
			b.oval("Bola", { -1.68, 1.18, 0.24 }, { 0.36, 0.36, 0.36 }, RED)
		else
			for index = 0, 2 do coin(b, 1.7 + index * 0.06, 0.6 + index * 0.42, 0.22, 0.42, rot(0, index * 40, index * 12)) end
		end
		k.swing(b.take(), b.at3(side * 1.0, -0.12, 0.05), Vector3.zAxis, 0.3, 5, side > 0 and 0 or 1.5)
	end
	return root
end

return Arcade
