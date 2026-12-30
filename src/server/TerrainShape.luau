-- Forma do terreno de todos os mundos: só contas, sem tocar no Workspace.
-- Recebe onde há construções e devolve altura, base e material de cada coluna de
-- 4 studs. Terrain.server escreve o resultado no Terrain do Roblox.
--
-- Regras do relevo:
--  * o disco de peças continua sendo o piso da área de jogo; colinas nascem só nos
--    espaços vazios, tanto mais altas quanto mais longe de qualquer construção;
--  * depósitos de minério têm folga maior que o alcance de mineração, então o
--    terreno nunca tapa a linha de visão conferida pelo servidor;
--  * na borda, uma cordilheira esconde o limite do disco.
local TerrainShape = {}

TerrainShape.CELL = 4
local CELL = TerrainShape.CELL
local FLOOR = 0.5 -- topo do disco de peças

local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- Ruído suave de 0 a 1, em oitavas.
local function fbm(x, z, seed, scale)
	local total, amplitude, sum = 0, 1, 0
	x, z = x / scale, z / scale
	for octave = 1, 4 do
		total += (math.noise(x, z, seed + octave * 7.3) + 0.5) * amplitude
		sum += amplitude
		amplitude *= 0.5
		x, z = x * 2.03 + 11.7, z * 2.03 - 5.1
	end
	return math.clamp(total / sum, 0, 1)
end
-- Cristas de montanha: 1 na crista, 0 no vale.
local function ridge(x, z, seed, scale)
	local a = 1 - math.abs(math.noise(x / scale, z / scale, seed) * 2)
	local b = 1 - math.abs(math.noise(x / scale * 2.2, z / scale * 2.2, seed + 9) * 2)
	return math.clamp(a * a * 0.7 + b * b * 0.3, 0, 1)
end

-- Cone com cratera. Devolve altura e se o ponto é lava.
local function volcano(dx, dz, radius, height, crater)
	local r = math.sqrt(dx * dx + dz * dz)
	if r > radius then return 0, false end
	local angle = math.atan2(dz, dx)
	local flank = (1 - r / radius)
	local h = height * flank ^ 1.35 * (1 + 0.1 * math.sin(angle * 7 + r * 0.05))
	local rim = height * (1 - crater / radius) ^ 1.35
	if r < crater then return rim - 9 * smooth(crater, crater * 0.45, r), r < crater * 0.72 end
	-- Rios de lava descendo: faixas que serpenteiam em volta do cone.
	local wander = angle + math.sin(r * 0.11) * 0.14
	for _, stream in ipairs({ 1.72, 0.75, 2.75 }) do
		if math.abs(wander - stream) < 3.2 / math.max(r, 8) then return h - 1.6, true end
	end
	return h, false
end

-- Folder = caminho no Workspace; Radius = raio do disco; Outer = fim da cordilheira.
local PILLOWS = { "Snow", "Salt", "Glacier", "Snow", "Sandstone" }
-- Cliff = inclinação a partir da qual a face vira paredão (material Steep).
-- Relief(x, z, r) -> altura da cordilheira/marcos e material opcional.
TerrainShape.Worlds = {
	{
		Name = "TerraNova", Cliff = 1.0, Path = { "TerraNova" }, X = 0, Radius = 250, Outer = 340, Hill = 11, Seed = 3,
		Top = "Ground", Steep = "Rock", Under = "Rock", Peak = "Sandstone", PeakHeight = 30,
		Relief = function(x, z, r)
			local h = 10 + 34 * ridge(x, z, 4, 95) + 8 * fbm(x, z, 5, 40)
			-- Serra atrás da mina: o fundo do cenário de quem chega.
			h += 26 * math.exp(-((x / 120) ^ 2 + ((z + 262) / 46) ^ 2))
			return h
		end,
	},
	{
		Name = "Vulkar", Cliff = 9, Path = { "Planets", "Vulkar" }, X = 2400, Radius = 160, Outer = 262, Hill = 10, Seed = 21,
		Top = "Basalt", Steep = "Basalt", Under = "Basalt", Peak = "Basalt", PeakHeight = 999,
		Relief = function(x, z, r)
			return 8 + 40 * ridge(x, z, 22, 70)
		end,
		Landmark = function(x, z)
			local best, lava = volcano(x - 6, z + 178, 92, 104, 17)
			for _, cone in ipairs({ { 168, -98, 58, 52, 9 }, { -176, -72, 62, 60, 10 }, { -128, 158, 46, 38, 7 } }) do
				local h, hot = volcano(x - cone[1], z - cone[2], cone[3], cone[4], cone[5])
				if h > best then best, lava = h, hot end
			end
			return best, lava and "CrackedLava" or nil
		end,
	},
	{
		Name = "Cryon", Cliff = 1.75, Path = { "Planets", "Cryon" }, X = 4800, Radius = 160, Outer = 262, Hill = 9, Seed = 41,
		Top = "Snow", Steep = "Glacier", Under = "Ice", Peak = "Snow", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Picos agudos: a potência afina as cristas.
			return 6 + 74 * ridge(x, z, 42, 82) ^ 2.1 + 6 * fbm(x, z, 43, 30)
		end,
		Landmark = function(x, z)
			local best = 0
			for _, peak in ipairs({ { 0, -188, 78, 112 }, { -58, -176, 50, 66 }, { 62, -182, 54, 74 } }) do
				local dx, dz = x - peak[1], z - peak[2]
				local r = math.sqrt(dx * dx + dz * dz)
				if r < peak[3] then
					local facets = 1 + 0.16 * math.sin(math.atan2(dz, dx) * 5 + r * 0.04)
					best = math.max(best, peak[4] * (1 - r / peak[3]) ^ 1.25 * facets)
				end
			end
			return best, nil
		end,
	},
	{
		Name = "Nebulon", Cliff = 1.0, Path = { "Planets", "Nebulon" }, X = 7200, Radius = 160, Outer = 258, Hill = 9, Seed = 61,
		Top = "Slate", Steep = "Limestone", Under = "Slate", Peak = "Slate", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Mesas em degraus: patamares planos com paredes íngremes.
			local raw = 62 * ridge(x, z, 62, 88) ^ 1.3 + 8
			local step = 13
			local level = math.floor(raw / step)
			return (level + smooth(0.55, 1, raw / step - level)) * step
		end,
	},
	{
		Name = "Lanchonia", Cliff = 2.1, Path = { "Planets", "Lanchonia" }, X = 12000, Radius = 160, Outer = 262, Hill = 7, Seed = 120,
		Top = "Sand", Steep = "Brick", Under = "Cobblestone", Peak = "Sand", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Pilhas de pão de forma: blocos de topo plano, cada um com a sua altura.
			local cell = 46
			local i, j = math.floor(x / cell), math.floor(z / cell)
			local height = 16 + 46 * (math.noise(i * 2.7, j * 3.1, 120) + 0.5)
			local edge = math.min(x / cell - i, 1 - (x / cell - i), z / cell - j, 1 - (z / cell - j))
			return 6 + height * smooth(0.02, 0.16, edge)
		end,
	},
	{
		Name = "Banhonia", Cliff = 1.15, Path = { "Planets", "Banhonia" }, X = 14400, Radius = 160, Outer = 262, Hill = 9, Seed = 144,
		Top = "Concrete", Steep = "Pavement", Under = "Concrete", Peak = "Pavement", PeakHeight = 9,
		Relief = function(x, z, r)
			-- Espuma: bolhas de vários tamanhos amontoadas.
			local best = 8
			for size, cell in ipairs({ 74, 40, 24 }) do
				for i = math.floor(x / cell) - 1, math.floor(x / cell) + 1 do
					for j = math.floor(z / cell) - 1, math.floor(z / cell) + 1 do
						local jitter = math.noise(i * 3.3 + size, j * 4.7, 144)
						local radius = cell * (0.62 + jitter * 0.3)
						local dx, dz = x - (i + 0.5 + jitter * 0.7) * cell, z - (j + 0.5 - jitter * 0.7) * cell
						local dome = 1 - (dx * dx + dz * dz) / (radius * radius)
						if dome > 0 then best = math.max(best, 8 + radius * 0.95 * math.sqrt(dome) + (3 - size) * 2) end
					end
				end
			end
			return best
		end,
	},
	{
		Name = "Recreio", Cliff = 1.3, Path = { "Planets", "Recreio" }, X = 16800, Radius = 160, Outer = 262, Hill = 9, Seed = 168,
		Top = "Grass", Steep = "WoodPlanks", Under = "WoodPlanks", Peak = "Grass", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Arquibancada do pátio: degraus largos subindo em ondas em volta da ilha.
			local wave = 26 + 20 * math.sin(math.atan2(z, x) * 5) + 14 * fbm(x, z, 169, 60)
			return 5 + math.floor(math.clamp((r - 158) / 11, 0, 7)) * wave / 7
		end,
	},
	{
		Name = "Pixelonia", Cliff = 0.9, Path = { "Planets", "Pixelonia" }, X = 19200, Radius = 160, Outer = 262, Hill = 9, Seed = 192,
		Top = "Grass", Steep = "Brick", Under = "Brick", Peak = "Grass", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Fase de videogame: torres quadradas com altura em degraus de 8 studs.
			local cell = 24
			local i, j = math.floor(x / cell), math.floor(z / cell)
			local tower = math.noise(i * 0.71, j * 0.83, 192) + 0.35 * math.noise(i * 2.9, j * 3.1, 193)
			return 8 * math.clamp(math.floor(2.6 + tower * 5.4 + (r - 165) / 40), 1, 7)
		end,
	},
	{
		Name = "Pijamia", Cliff = 2.2, Path = { "Planets", "Pijamia" }, X = 21600, Radius = 160, Outer = 262, Hill = 10, Seed = 216,
		Top = "Snow", Steep = "Limestone", Under = "Limestone", Peak = "Snow", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Travesseiros: almofadas quadradas e gordas, cada uma virada para um lado
			-- e com a sua cor (o segundo valor devolvido), como uma colcha de retalhos.
			local best, cell, fabric = 6, 64, nil
			for i = math.floor(x / cell) - 1, math.floor(x / cell) + 1 do
				for j = math.floor(z / cell) - 1, math.floor(z / cell) + 1 do
					local jitter = math.noise(i * 3.1, j * 4.3, 216)
					local turn = jitter * 3
					local dx, dz = x - (i + 0.5 + jitter * 0.5) * cell, z - (j + 0.5 - jitter * 0.5) * cell
					local u, v = (dx * math.cos(turn) - dz * math.sin(turn)) / 40, (dx * math.sin(turn) + dz * math.cos(turn)) / 32
					local puff = (1 - u ^ 4) * (1 - v ^ 4)
					local height = math.abs(u) < 1 and math.abs(v) < 1 and (32 + jitter * 34) * math.sqrt(puff) or 0
					if height > best then best, fabric = height, PILLOWS[(i * 3 + j * 5) % #PILLOWS + 1] end
				end
			end
			return best, fabric
		end,
	},
	{
		Name = "Festolandia", Cliff = 1.4, Path = { "Planets", "Festolandia" }, X = 24000, Radius = 160, Outer = 262, Hill = 8, Seed = 240,
		Top = "Salt", Steep = "Sandstone", Under = "Mud", Peak = "Salt", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Bolos de andares: discos de topo plano, com um ou dois andares menores em cima.
			local best, cell = 7, 66
			for i = math.floor(x / cell) - 1, math.floor(x / cell) + 1 do
				for j = math.floor(z / cell) - 1, math.floor(z / cell) + 1 do
					local jitter = math.noise(i * 3.9, j * 2.7, 240)
					local dx, dz = x - (i + 0.5 + jitter * 0.5) * cell, z - (j + 0.5 - jitter * 0.5) * cell
					local away = math.sqrt(dx * dx + dz * dz) / (36 + jitter * 12)
					local floors = away < 0.36 and 3 or away < 0.68 and 2 or away < 1 and 1 or 0
					if floors > 0 then best = math.max(best, 4 + floors * (14 + jitter * 10)) end
				end
			end
			return best
		end,
	},
	{
		Name = "Brainrot", Cliff = 2.1, Path = { "Planets", "Brainrot" }, X = 9600, Radius = 160, Outer = 262, Hill = 8, Seed = 67,
		Top = "LeafyGrass", Steep = "Salt", Under = "Mud", Peak = "LeafyGrass", PeakHeight = 999,
		Relief = function(x, z, r)
			-- Morros redondos como balas de goma: cúpulas numa malha torta.
			local best = 6
			local cell = 58
			for i = math.floor(x / cell) - 1, math.floor(x / cell) + 1 do
				for j = math.floor(z / cell) - 1, math.floor(z / cell) + 1 do
					local jitter = math.noise(i * 3.7, j * 5.1, 67)
					local dx, dz = x - (i + 0.5 + jitter * 0.6) * cell, z - (j + 0.5 - jitter * 0.6) * cell
					local dome = 1 - (dx * dx + dz * dz) / (38 + jitter * 16) ^ 2
					if dome > 0 then best = math.max(best, (44 + jitter * 40) * math.sqrt(dome)) end
				end
			end
			return best
		end,
	},
}

-- parts: lista de { x0, x1, z0, z1, folga } em coordenadas relativas ao centro.
-- Devolve { n, first, top = {}, bottom = {}, material = {} } com índice
-- (j - 1) * n + i; top = nil onde não há terreno.
function TerrainShape.columns(world, parts)
	local half = math.ceil(world.Outer / CELL)
	local n = half * 2
	local count = n * n
	-- Distância (studs) até a construção mais próxima: propagação em duas passadas.
	local distance = table.create(count, 9999)
	for _, part in ipairs(parts) do
		local i0, i1 = math.max(1, math.floor(part[1] / CELL) + half + 1), math.min(n, math.floor(part[2] / CELL) + half + 1)
		local j0, j1 = math.max(1, math.floor(part[3] / CELL) + half + 1), math.min(n, math.floor(part[4] / CELL) + half + 1)
		for j = j0, j1 do
			for i = i0, i1 do
				local at = (j - 1) * n + i
				distance[at] = math.min(distance[at], -(part[5] or 0))
			end
		end
	end
	local D, G = CELL, CELL * 1.414
	for j = 1, n do
		for i = 1, n do
			local at = (j - 1) * n + i
			local best = distance[at]
			if i > 1 then best = math.min(best, distance[at - 1] + D) end
			if j > 1 then
				best = math.min(best, distance[at - n] + D)
				if i > 1 then best = math.min(best, distance[at - n - 1] + G) end
				if i < n then best = math.min(best, distance[at - n + 1] + G) end
			end
			distance[at] = best
		end
	end
	for j = n, 1, -1 do
		for i = n, 1, -1 do
			local at = (j - 1) * n + i
			local best = distance[at]
			if i < n then best = math.min(best, distance[at + 1] + D) end
			if j < n then
				best = math.min(best, distance[at + n] + D)
				if i < n then best = math.min(best, distance[at + n + 1] + G) end
				if i > 1 then best = math.min(best, distance[at + n - 1] + G) end
			end
			distance[at] = best
		end
	end

	local tint = {} -- material próprio do relevo naquele ponto (travesseiros coloridos)
	local out = { n = n, half = half, top = {}, bottom = {}, material = {}, distance = distance }
	for j = 1, n do
		for i = 1, n do
			local x, z = (i - half - 0.5) * CELL, (j - half - 0.5) * CELL
			local r = math.sqrt(x * x + z * z)
			local at = (j - 1) * n + i
			-- Contorno irregular da ilha.
			local shore = world.Outer - 6 - 34 * fbm(x, z, world.Seed + 2, 60)
			if r < shore then
				local room = math.max(0, distance[at] - 6)
				-- Colinas da área de jogo: suaves o bastante para subir andando.
				local hill = world.Hill * fbm(x, z, world.Seed, 46) * 1.7 - world.Hill * 0.62
				local h = math.min(hill, room * 0.42)
				local material
				-- Cordilheira da borda.
				local edge = smooth(world.Radius - 34, world.Radius + 18, r)
				if edge > 0 then
					local wall, fabric = world.Relief(x, z, r)
					wall = math.min(wall * edge, room * 0.95)
					if wall > h then h, tint[at] = wall, fabric end
				end
				if world.Landmark then
					local mark, special = world.Landmark(x, z)
					mark = math.min(mark, room * 1.05)
					if mark > h then h, material = mark, special end
				end
				-- Fora do disco não há piso: o terreno nunca desce abaixo dele.
				local outside = r > world.Radius - 10
				h *= 1 - smooth(shore - 26, shore, r) * 0.75
				if outside then h = math.max(h, 1.5) end
				if h > 1 then
					out.top[at] = FLOOR + h - 0.8
					if outside then
						local t = math.clamp((r - world.Radius) / (shore - world.Radius), 0, 1)
						out.bottom[at] = -8 - 46 * (1 - t) ^ 0.8 * (0.55 + 0.9 * fbm(x, z, world.Seed + 6, 34))
					else
						out.bottom[at] = -2
					end
					out.material[at] = material or false
				end
			end
		end
	end
	-- Material pela inclinação e pela altura.
	for j = 1, n do
		for i = 1, n do
			local at = (j - 1) * n + i
			local top = out.top[at]
			if top and out.material[at] == false then
				local slope = 0
				for _, near in ipairs({ at - 1, at + 1, at - n, at + n }) do
					slope = math.max(slope, math.abs(top - (out.top[near] or FLOOR)))
				end
				out.material[at] = slope > CELL * world.Cliff and world.Steep or tint[at] or top > world.PeakHeight and world.Peak or world.Top
			end
		end
	end
	return out
end

return TerrainShape
