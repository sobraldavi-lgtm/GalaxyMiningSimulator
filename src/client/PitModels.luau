-- Desenho do Buraco Sem Fundo (só apresentação): paredes de cada faixa de 25 andares,
-- pedras com cara, a toupeira Toninha, o amigo imaginário e o elevador.
-- Frente = -Z. Nenhuma peça colide nem recebe clique: quem recebe é a peça do servidor.
local PetModels = require(script.Parent:WaitForChild("PetModels"))

local PitModels = {}
local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, GOLD, STEEL = hex("#1B1A20"), hex("#FFFDF8"), hex("#F2B632"), hex("#7C848C")
local Smooth, Neon, Wood, Metal, Fabric = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.WoodPlanks, Enum.Material.Metal, Enum.Material.Fabric
local Ball, Cylinder = Enum.PartType.Ball, Enum.PartType.Cylinder
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

-- Uma faixa por mundo que passa por cima, na ordem de Config.Pit.Rooms. A/B = xadrez da
-- parede, Rock = pedra, Gem = brilho dela, Deco = enfeite que sai da parede.
local Bands = {
	{ A = "#7A5A44", B = "#6B4D3B", Rock = "#9A7B62", Gem = "#5BE0C6", Deco = "gem" },
	{ A = "#3A3036", B = "#2E262B", Rock = "#4B3F45", Gem = "#FF7A2E", Deco = "lava" },
	{ A = "#8CC6E6", B = "#79B4DA", Rock = "#CBEAF7", Gem = "#3E8FE0", Deco = "icicle" },
	{ A = "#4A2F78", B = "#3E2768", Rock = "#6D4AA8", Gem = "#FF8AE2", Deco = "gem" },
	{ A = "#FFC94A", B = "#F5B52E", Rock = "#FFD873", Gem = "#E8402A", Deco = "hole", Hole = "#D9921C" },
	{ A = "#DDF4F7", B = "#8FD6E0", Rock = "#BFE9EF", Gem = "#FF8FB8", Deco = "bubble" },
	{ A = "#2F5D50", B = "#2F5D50", Rock = "#5E8F7E", Gem = "#FFE27A", Deco = "chalk" },
	{ A = "#2A3D8F", B = "#35B24A", Rock = "#3FA9F5", Gem = "#FFD23F", Deco = "pixel" },
	{ A = "#6D5FC9", B = "#8F84E3", Rock = "#C9C2FF", Gem = "#FFE08A", Deco = "patch" },
	{ A = "#F0443E", B = "#FFC93C", Rock = "#35C2B0", Gem = "#FF7EB6", Deco = "balloon" },
	{ A = "#FF7EB6", B = "#FFD23F", Rock = "#FF9CCB", Gem = "#6A4BE0", Deco = "sixseven" },
	{ A = "#B5533C", B = "#E9D8B4", Rock = "#C98B5B", Gem = "#FFE9A8", Deco = "home" },
}
for _, band in ipairs(Bands) do
	for _, key in ipairs({ "A", "B", "Rock", "Gem", "Hole" }) do
		if band[key] then band[key] = hex(band[key]) end
	end
end
function PitModels.band(depth)
	return Bands[math.clamp((math.max(depth, 1) - 1) // 25 + 1, 1, #Bands)]
end

local function plain(parent, name, size, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material or Smooth
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = parent
	return part
end
PitModels.plain = plain

-- ---------- Parede ----------

-- Enfeite de um painel. Devolve { peça, posição em relação ao painel }; o painel olha
-- para o centro com -Z e tem `width` × `height`.
local decorators = {
	gem = function(part, band, roll)
		part.Size, part.Color, part.Material = v(1.1, 2.6, 1.1), band.Gem, Neon
		return rot(roll() * 60 - 30, roll() * 90, 45)
	end,
	lava = function(part, band, roll)
		part.Size, part.Color, part.Material = v(0.7, 9, 0.5), band.Gem, Neon
		return rot(0, 0, roll() * 70 - 35)
	end,
	icicle = function(part, band, roll)
		part.Size, part.Color, part.Material = v(1, 4.6, 1), WHITE, Enum.Material.Glass
		return cf(0, 2, -0.6) * rot(8, 45, 0)
	end,
	hole = function(part, band, roll)
		part.Shape = Cylinder
		local size = 2 + roll() * 3
		part.Size, part.Color = v(0.5, size, size), band.Hole
		return rot(0, 90, 0)
	end,
	bubble = function(part, band, roll)
		part.Shape = Ball
		local size = 1 + roll() * 2.2
		part.Size, part.Color, part.Material = v(size, size, size), band.Gem:Lerp(WHITE, 0.5), Enum.Material.Glass
		return cf(0, 0, -0.5)
	end,
	chalk = function(part, band, roll)
		part.Size, part.Color = v(4 + roll() * 3, 0.35, 0.3), WHITE
		return rot(0, 0, roll() * 30 - 15)
	end,
	pixel = function(part, band, roll)
		part.Size, part.Color = v(2.2, 2.2, 1.4), band.Gem
		return cf()
	end,
	patch = function(part, band, roll)
		part.Size, part.Color, part.Material = v(3.4, 3.4, 0.5), band.Gem, Fabric
		return rot(0, 0, roll() * 24 - 12)
	end,
	balloon = function(part, band, roll)
		part.Shape = Ball
		part.Size, part.Color = v(2.6, 2.6, 2.6), roll() < 0.5 and band.Gem or band.Rock
		return cf(0, 0, -1)
	end,
	sixseven = function(part, band, roll)
		part.Size, part.Color, part.Material = v(0.8, 4.6, 0.6), band.Gem, Neon
		return rot(0, 0, 20)
	end,
	home = function(part, band, roll)
		part.Size, part.Color, part.Material = v(2.8, 2.8, 0.4), band.Gem, Neon -- janelinha acesa
		return cf()
	end,
}

-- Pinta um painel para o andar `depth`. side/row dão o xadrez.
function PitModels.paintPanel(panel, deco, depth, side, row, roll)
	local band = PitModels.band(depth)
	local dark = ((depth - 1) % 25) / 25 * 0.22 -- cada faixa escurece até o Rochedo dela
	panel.Color = ((side + row) % 2 == 0 and band.A or band.B):Lerp(INK, dark)
	panel.Material = band.Deco == "patch" and Fabric or band.Deco == "home" and Enum.Material.Brick or Smooth
	if not deco then return nil end
	deco.Shape, deco.Material = Enum.PartType.Block, Smooth
	return cf((roll() - 0.5) * 4.5, (roll() - 0.5) * 9, -0.9) * decorators[band.Deco](deco, band, roll)
end

-- ---------- Pedras ----------

local MOOD = { Normal = "calm", Cave = "worried", Swarm = "happy", Vault = "sly", Big = "sleepy", Boss = "angry",
	Queue = "calm", Jelly = "happy", Nap = "sleepy" }
local JELLY = { hex("#FF6FA8"), hex("#7BDC5A"), hex("#FFB13D"), hex("#6FC3FF") }

-- Pedra com cara. size = tamanho total (várias peças do servidor lado a lado viram uma só).
-- options: Turn (senha na Fila do Pão), Small (metade de gelatina), Porter (o Rochedo do 300).
function PitModels.rock(kind, depth, size, roll, options)
	options = options or {}
	local band = PitModels.band(depth)
	local model = Instance.new("Model")
	model.Name = "Pedra"
	local k = PetModels.kit(model)
	local color = kind == "Vault" and STEEL or band.Rock
	local mood = MOOD[kind] or "calm"
	local unit = math.min(size.X, size.Y) -- tamanho da cara
	local front = cf(0, size.Y * 0.08, -size.Z * 0.42)
	local art = { model = model, faces = {}, cracks = {}, size = size }
	if kind == "Vault" then
		-- Cofre: caixa de metal com porta, volante e moedas em cima.
		k.soft("Cofre", v(size.X, size.Y, size.Z) * 0.92, cf(), hex("#5A6672"), 0.3, Metal)
		k.part("Porta", v(size.X * 0.74, size.Y * 0.74, 0.3), front * cf(0, -size.Y * 0.08, 0.02), hex("#8A97A5"), Metal)
		for _, side in ipairs({ -1, 1 }) do
			k.part("Dobradica", v(0.4, 0.8, 0.4), front * cf(-size.X * 0.4, side * size.Y * 0.22, -0.05), GOLD, Metal)
		end
		k.part("Volante", v(0.3, 1.3, 1.3), front * cf(0, -size.Y * 0.24, -0.25) * rot(0, 90, 0), GOLD, Metal, Cylinder)
		for index = 1, 5 do
			k.part("Moeda", v(0.24, 1, 1), cf((roll() - 0.5) * size.X * 0.6, size.Y * 0.49 + index * 0.06, (roll() - 0.5) * size.Z * 0.5) * rot(roll() * 20, 0, 90 + roll() * 16 - 8), GOLD, Metal, Cylinder)
		end
	elseif kind == "Jelly" then
		-- Gelatina de forminha: três andares que balançam, com brilho e um prato embaixo.
		local jelly = JELLY[math.floor(roll() * #JELLY) + 1]
		k.rod("Prato", size.Y * 0.06, size.X * 1.06, cf(0, -size.Y * 0.47, 0), WHITE)
		for step, tier in ipairs({ { 0.94, 0.36, -0.27 }, { 0.8, 0.34, 0.05 }, { 0.6, 0.24, 0.32 } }) do
			local piece = k.soft("Corpo", v(size.X * tier[1], size.Y * tier[2], size.Z * tier[1] * 0.92), cf(0, size.Y * tier[3], 0), jelly:Lerp(WHITE, (step - 1) * 0.12), unit * 0.09, Enum.Material.Glass)
			piece.Reflectance = 0.05
		end
		k.part("Reflexo", v(unit * 0.07, size.Y * 0.2, 0.08), front * cf(-size.X * 0.36, size.Y * 0.02, -0.04) * rot(0, 0, 10), WHITE, Neon)
		k.oval("Cereja", v(0.2, 0.2, 0.2) * unit, cf(0, size.Y * 0.5, 0), hex("#C2182B"))
	else
		k.soft("Corpo", v(size.X * 0.92, size.Y * 0.9, size.Z * 0.84), cf(0, -size.Y * 0.03, 0), color, unit * 0.16)
		-- Lascas em volta quebram a silhueta de caixa.
		local lumps = kind == "Swarm" and 3 or 6
		for index = 1, lumps do
			local angle = index / lumps * math.pi * 2 + roll() * 0.6
			local lump = unit * (0.24 + roll() * 0.14)
			local at = v(math.cos(angle) * size.X * 0.42, -size.Y * 0.36 + roll() * size.Y * 0.12, math.sin(angle) * size.Z * 0.36)
			if options.Porter and at.Z < 0 then at *= v(1, 1, -1) end -- nada na frente do uniforme
			k.part("Lasca", v(lump, lump, lump), cf(at) * rot(roll() * 90, roll() * 90, roll() * 90), color:Lerp(INK, 0.14 + roll() * 0.1))
		end
		k.part("Topo", v(size.X * 0.5, size.Y * 0.16, size.Z * 0.5), cf(-size.X * 0.08, size.Y * 0.44, 0) * rot(roll() * 10, roll() * 40, roll() * 14 - 7), color:Lerp(WHITE, 0.18))
		-- Pepitas brilhantes.
		for index = 1, kind == "Swarm" and 2 or math.floor(3 + size.X / 3) do
			local side = index % 2 == 0 and 1 or -1
			local gem = unit * (0.13 + roll() * 0.08)
			local out = kind == "Boss" and 0.42 + roll() * 0.08 or 0.2 + roll() * 0.22 -- o Rochedo não pode esconder a cara
			k.part("Pepita", v(gem, gem * 1.7, gem), cf(side * size.X * out, size.Y * (0.24 + roll() * 0.2), -size.Z * (0.24 + roll() * 0.14)) * rot(roll() * 50 - 25, roll() * 90, side * (20 + roll() * 30)), band.Gem, kind == "Boss" and Smooth or Neon)
		end
	end
	-- Rosto: três humores guardados, só um à vista (calmo, com medo, chorando).
	local eye = unit * (kind == "Boss" and 0.3 or 0.42)
	local spread = unit * (kind == "Boss" and 0.24 or 0.21)
	local face = front * cf(0, unit * 0.08, -0.06)
	if kind == "Boss" then face = front * cf(0, unit * 0.16, -0.12) end
	k.look(face, spread, { size = eye, lid = mood == "sleepy" and color:Lerp(INK, 0.2) or nil, iris = kind == "Boss" and hex("#FFE9A8") or nil })
	local function brow(angle, y)
		local list = {}
		for _, side in ipairs({ -1, 1 }) do
			table.insert(list, k.part("Sobrancelha", v(eye * 0.62, eye * 0.16, 0.18), face * cf(side * spread, eye * y, -0.1) * rot(0, 0, side * angle), INK))
		end
		return list
	end
	local function mouth(width, height, color2)
		return k.oval("Boca", v(width, height, 0.2) * unit, face * cf(0, -unit * 0.24, -0.04), color2 or INK)
	end
	local calm = brow(mood == "angry" and 22 or mood == "sly" and 14 or mood == "worried" and -16 or 0, 0.44)
	table.insert(calm, mouth(mood == "happy" and 0.2 or 0.17, mood == "happy" and 0.14 or 0.045))
	local scared = brow(-20, 0.52)
	table.insert(scared, mouth(0.13, 0.17))
	local crying = brow(-28, 0.5)
	table.insert(crying, mouth(0.24, 0.12))
	for _, side in ipairs({ -1, 1 }) do
		table.insert(crying, k.oval("Lagrima", v(0.09, 0.2, 0.06) * unit, face * cf(side * spread * 1.25, -unit * 0.12, -0.12), hex("#7FD8FF"), Neon))
	end
	art.faces = { calm, scared, crying }
	if kind == "Queue" then
		-- Senha da padaria presa na testa e um pão debaixo do braço.
		local ticket = front * cf(0, size.Y * 0.46, -0.2) * rot(-8, 0, 0)
		art.ticket = k.part("Senha", v(unit * 0.5, unit * 0.42, 0.14), ticket, hex("#8A8F98"))
		k.part("Pregador", v(unit * 0.1, unit * 0.12, 0.22), ticket * cf(0, unit * 0.22, -0.02), hex("#C2412D"))
		art.arrow = k.part("Seta", v(unit * 0.24, unit * 0.24, unit * 0.24), cf(0, size.Y * 0.98, 0) * rot(45, 0, 45), hex("#FFD23F"), Neon)
		k.soft("Pao", v(unit * 0.17, unit * 0.86, unit * 0.17), cf(size.X * 0.46, -size.Y * 0.02, -size.Z * 0.3) * rot(-14, 0, -22), hex("#D9923F"), unit * 0.04)
		for notch = -1, 1 do
			k.part("Corte", v(unit * 0.15, unit * 0.04, 0.06), cf(size.X * 0.46, -size.Y * 0.02, -size.Z * 0.3) * rot(-14, 0, -22) * cf(0, notch * unit * 0.2, -unit * 0.09) * rot(0, 0, 24), hex("#F6D28B"))
		end
		if options.Turn == 2 then -- a de óculos reclama
			for _, side in ipairs({ -1, 1 }) do
				k.part("Oculos", v(unit * 0.3, unit * 0.035, 0.1), face * cf(side * spread, eye * 0.4, -0.16), hex("#2B4F9E"))
				k.part("Oculos", v(unit * 0.3, unit * 0.035, 0.1), face * cf(side * spread, -eye * 0.4, -0.16), hex("#2B4F9E"))
				for _, edge in ipairs({ -1, 1 }) do k.part("Oculos", v(unit * 0.035, eye * 0.84, 0.1), face * cf(side * spread + edge * unit * 0.14, 0, -0.16), hex("#2B4F9E")) end
			end
		end
	elseif kind == "Nap" then
		-- Touca de dormir com pompom; as pálpebras fechadas só aparecem quando ela cochila.
		for step, cone in ipairs({ { 0.62, 0.2, 0, 0.5 }, { 0.44, 0.2, 0.05, 0.64 }, { 0.28, 0.18, 0.15, 0.76 } }) do
			k.oval("Touca", v(unit * cone[1], unit * cone[2] * 1.5, unit * cone[1]), cf(cone[3] * unit, size.Y * cone[4], 0), step % 2 == 1 and hex("#6A56C8") or hex("#8A78E0"), Fabric)
		end
		k.oval("Pompom", v(0.2, 0.2, 0.2) * unit, cf(0.3 * unit, size.Y * 0.74, 0), WHITE, Fabric)
		art.lids = {}
		for _, side in ipairs({ -1, 1 }) do
			table.insert(art.lids, k.oval("Dormindo", v(eye * 0.62, eye * 0.66, 0.2), face * cf(side * spread, 0, -0.08), color))
			table.insert(art.lids, k.part("Dormindo", v(eye * 0.5, eye * 0.1, 0.12), face * cf(side * spread, -eye * 0.08, -0.2) * rot(0, 0, side * 10), INK))
		end
		table.insert(art.lids, k.oval("Dormindo", v(0.12, 0.12, 0.12) * unit, face * cf(unit * 0.02, -unit * 0.13, -0.2), hex("#BFF1FB"), Enum.Material.Glass))
		function art.sleep(on)
			for _, part in ipairs(art.lids) do part.Transparency = on and 0 or 1 end
		end
		art.sleep(false)
	end
	if kind == "Boss" then
		-- Rochedo: bigode de musgo e um chapéu de chef de obra que não serve.
		for _, side in ipairs({ -1, 1 }) do
			k.oval("Bigode", v(unit * 0.3, unit * 0.09, 0.5), face * cf(side * unit * 0.12, -unit * 0.15, -0.2) * rot(0, 0, side * -14), hex("#5E8B3E"), Fabric)
			k.soft("Punho", v(3, 3, 3), cf(side * size.X * 0.56, -size.Y * 0.18, -size.Z * 0.42), color:Lerp(INK, 0.12), 0.5)
		end
		if options.Porter then
			-- O último é porteiro do prédio da Vó: quepe, botões e crachá.
			k.rod("Quepe", 1.5, 5.6, cf(0, size.Y * 0.5, -0.2) * rot(-6, 0, 0), hex("#23407A"))
			k.rod("Quepe", 0.9, 6.6, cf(0, size.Y * 0.59, 0) * rot(-6, 0, 0), hex("#2E539E"))
			k.rod("Galao", 0.5, 5.8, cf(0, size.Y * 0.47, -0.2) * rot(-6, 0, 0), GOLD)
			k.part("Aba", v(4.6, 0.3, 2.2), cf(0, size.Y * 0.44, -size.Z * 0.42), INK)
			k.oval("Emblema", v(1.1, 1.1, 0.4), cf(0, size.Y * 0.53, -size.Z * 0.42 + 0.5), GOLD, Metal)
			k.part("Cracha", v(2.6, 1.5, 0.2), cf(size.X * 0.27, -size.Y * 0.2, -size.Z * 0.46), WHITE)
			k.part("Cracha", v(2.6, 0.42, 0.24), cf(size.X * 0.27, -size.Y * 0.16, -size.Z * 0.46), hex("#C2412D"))
			for step = 0, 2 do k.oval("Botao", v(0.8, 0.8, 0.4), cf(0, -size.Y * (0.18 + step * 0.12), -size.Z * 0.46), GOLD, Metal) end
		else
			k.oval("Capacete", v(5.4, 3, 5.4), cf(size.X * 0.12, size.Y * 0.5, 0) * rot(0, 0, -10), GOLD)
			k.part("Aba", v(0.4, 6.4, 6.4), cf(size.X * 0.12, size.Y * 0.47, -0.4) * rot(0, 0, 80), GOLD, Smooth, Cylinder)
		end
	end
	-- Vez na fila: senha acesa e seta em cima.
	function art.call(on)
		if not art.ticket then return end
		art.ticket.Color = on and hex("#FFD23F") or hex("#D5D8DD")
		art.arrow.Transparency = on and 0 or 1
	end
	art.call(false)
	-- Rachaduras: surgem a cada quarto de vida perdido.
	for index = 1, 3 do
		local group = {}
		local x = ({ -0.3, 0.32, 0.02 })[index] * size.X
		local y = ({ 0.12, -0.12, 0.3 })[index] * size.Y
		local turn = ({ 24, -30, 8 })[index]
		local at = front * cf(x, y, -0.02) * rot(0, 0, turn)
		for step = 0, 2 do
			table.insert(group, k.part("Rachadura", v(0.16, unit * 0.18, 0.14) * (kind == "Boss" and 1.5 or 1), at * cf((step % 2) * unit * 0.07, -step * unit * 0.14, 0) * rot(0, 0, step % 2 == 0 and 24 or -24), INK))
		end
		art.cracks[index] = group
	end
	function art.show(ratio)
		local mark = ratio <= 0.25 and 3 or ratio <= 0.6 and 2 or 1
		for index, parts in ipairs(art.faces) do
			for _, part in ipairs(parts) do part.Transparency = index == mark and 0 or 1 end
		end
		for index, parts in ipairs(art.cracks) do
			for _, part in ipairs(parts) do part.Transparency = ratio <= 1 - index * 0.25 and 0 or 1 end
		end
	end
	art.show(1)
	return art
end

-- ---------- Personagens ----------

-- Toupeira Toninha: capacete de obra com lanterna, colete e unhas enormes.
function PitModels.mole()
	local model = Instance.new("Model")
	model.Name = "Toninha"
	local k = PetModels.kit(model)
	local fur, dark, pink = hex("#5B4A6B"), hex("#473953"), hex("#FF8FB0")
	k.soft("Corpo", v(2, 1.9, 1.7), cf(0, -0.7, 0.1), fur, 0.4)
	k.part("Colete", v(2.06, 1, 1.76), cf(0, -0.75, 0.1), hex("#F26B1D"))
	k.part("Faixa", v(2.1, 0.2, 1.8), cf(0, -0.75, 0.1), hex("#FFE27A"), Neon)
	k.soft("Cabeca", v(1.9, 1.5, 1.6), cf(0, 0.75, -0.1), fur, 0.36)
	local face = cf(0, 0.86, -0.92)
	k.look(face, 0.42, { size = 0.62 })
	k.oval("Focinho", v(0.9, 0.7, 0.7), face * cf(0, -0.32, -0.12), dark)
	k.oval("Nariz", v(0.46, 0.38, 0.4), face * cf(0, -0.24, -0.46), pink)
	for _, side in ipairs({ -1, 1 }) do
		k.part("Dente", v(0.13, 0.26, 0.06), face * cf(side * 0.08, -0.62, -0.34), WHITE)
		k.part("Bigode", v(0.7, 0.04, 0.04), face * cf(side * 0.62, -0.3, -0.24) * rot(0, side * 12, side * 6), INK)
		local paw = k.soft("Pata", v(0.8, 0.7, 0.5), cf(side * 1.2, -0.5, -0.6) * rot(-20, 0, side * 14), pink, 0.16)
		for claw = -1, 1 do
			k.part("Unha", v(0.16, 0.5, 0.16), paw.CFrame * cf(claw * 0.24, 0.5, 0), WHITE)
		end
	end
	k.oval("Capacete", v(2.1, 1.2, 1.9), cf(0, 1.42, -0.05), GOLD)
	k.part("Aba", v(0.16, 2.4, 2.4), cf(0, 1.32, -0.15) * rot(0, 0, 90), GOLD, Smooth, Cylinder)
	k.part("Lanterna", v(0.3, 0.6, 0.6), cf(0, 1.62, -0.98) * rot(0, 90, 0), WHITE, Neon, Cylinder)
	return model, k
end

-- Amigo Imaginário: lençol com olhos e uma picareta de brinquedo.
function PitModels.ghost()
	local model = Instance.new("Model")
	model.Name = "AmigoImaginario"
	local k = PetModels.kit(model)
	local cloth = hex("#F4F7FF")
	k.oval("Cabeca", v(1.7, 1.7, 1.6), cf(0, 0.3, 0), cloth)
	k.rod("Corpo", 1.2, 1.64, cf(0, -0.4, 0), cloth)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		k.oval("Barra", v(0.6, 0.7, 0.6), cf(math.cos(angle) * 0.56, -1.02, math.sin(angle) * 0.56), cloth)
	end
	k.look(cf(0, 0.36, -0.78), 0.32, { size = 0.6 })
	k.blush(cf(0, 0.36, -0.76), 0.56, -0.26)
	k.oval("Boca", v(0.22, 0.26, 0.08), cf(0, -0.02, -0.8), INK)
	k.part("Cabo", v(0.14, 1.3, 0.14), cf(1, -0.1, -0.5) * rot(-30, 0, -20), hex("#8A5A35"))
	k.part("Ponta", v(1, 0.2, 0.2), cf(1.18, 0.45, -0.84) * rot(-30, 0, -20), hex("#FF7EB6"))
	for _, part in ipairs(model:GetChildren()) do
		if part.Name == "Cabeca" or part.Name == "Corpo" or part.Name == "Barra" then part.Transparency = 0.25 end
	end
	return model, k
end

-- Peças do modelo com a posição de descanso relativa ao centro, escaladas.
function PitModels.rest(model, scale)
	local list = {}
	for _, part in ipairs(model:GetChildren()) do
		part.Size *= scale or 1
		table.insert(list, { part = part, rest = part.CFrame.Rotation + part.CFrame.Position * (scale or 1) })
	end
	return list
end

-- ---------- Elevador ----------

-- Tablado redondo com corda, correntes e lampiões. Origem = centro do piso (y = 0).
function PitModels.lift(parent, radius, height)
	local model = Instance.new("Model")
	model.Name = "Elevador"
	local parts = {}
	local function add(name, size, frame, color, material, shape)
		local part = plain(model, name, size, color, material, shape)
		table.insert(parts, { part = part, rest = frame })
		return part
	end
	add("Tablado", v(1.4, radius * 2, radius * 2), cf(0, -0.72, 0) * rot(0, 0, 90), hex("#8A5A35"), Wood, Cylinder)
	add("Aro", v(1.1, radius * 2 + 1.2, radius * 2 + 1.2), cf(0, -0.9, 0) * rot(0, 0, 90), hex("#3C4349"), Metal, Cylinder)
	add("Alvo", v(0.1, 7, 7), cf(0, 0.0, 0) * rot(0, 0, 90), hex("#F2B632"), Smooth, Cylinder)
	add("AlvoDentro", v(0.12, 6, 6), cf(0, 0.0, 0) * rot(0, 0, 90), hex("#74492A"), Wood, Cylinder)
	local posts = 8
	for index = 1, posts do
		local turn = rot(0, (index - 0.5) / posts * 360, 0)
		local at = turn * cf(0, 1.3, -radius + 0.4)
		add("Poste", v(0.5, 2.6, 0.5), at, index % 2 == 0 and hex("#F2B632") or hex("#3C4349"), Smooth)
		local nextAt = rot(0, (index + 0.5) / posts * 360, 0) * cf(0, 1.3, -radius + 0.4)
		local from, to = at.Position + v(0, 0.9, 0), nextAt.Position + v(0, 0.9, 0)
		add("Corda", v(0.24, 0.24, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), hex("#D9B56C"), Fabric)
	end
	for index = 1, 4 do
		local at = rot(0, index * 90 + 45, 0) * cf(0, height / 2, -radius + 0.3)
		add("Corrente", v(0.45, height, 0.45), at, hex("#59636C"), Metal)
		local lamp = add("Lampiao", v(1.1, 1.4, 1.1), rot(0, index * 90 + 45, 0) * cf(0, 6.2, -radius + 1), hex("#FFE2A0"), Neon)
		add("Tampa", v(1.5, 0.3, 1.5), rot(0, index * 90 + 45, 0) * cf(0, 7, -radius + 1), hex("#3C4349"), Metal)
		if index % 2 == 0 then
			local light = Instance.new("PointLight")
			light.Color = hex("#FFE2A0")
			light.Range = 34
			light.Brightness = 1.6
			light.Parent = lamp
		end
	end
	model.Parent = parent
	return model, parts
end

return PitModels
