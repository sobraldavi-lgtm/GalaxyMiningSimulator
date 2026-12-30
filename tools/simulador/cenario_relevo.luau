-- O relevo não pode atrapalhar o jogo: nenhuma construção soterrada, nenhum
-- depósito com a linha de visão tapada, rampas subíveis na área de jogo.
Sim.start()
while not workspace:GetAttribute("TerrainReady") do Sim.step() end
local columns = 0
for _ in pairs(Sim.ground) do columns += 1 end
assert(columns > 20000, "relevo não foi escrito: " .. columns)
local function height(x, z) return (Sim.groundAt(x, z)) or 0.5 end

local checked, deposits, buried = 0, 0, {}
local IGNORE = { Ground = true, Horizon = true, Backdrop = true }
local function visit(node, inOre)
	for _, child in ipairs(node:GetChildren()) do
		if not IGNORE[child.Name] then
			local ore = inOre or child.Name == "OreDeposits"
			if child:IsA("BasePart") then
				local at, size = child.Position, child.Size
				if math.max(size.X, size.Y, size.Z) >= 2.4 and at.Y - size.Y / 2 < 8 and at.Y > 0 then
					checked += 1
					-- Na orla (últimos 10 studs do disco) os rios de lava entram na serra de propósito.
					local offset = Vector3.new(at.X - math.round(at.X / 2400) * 2400, 0, at.Z).Magnitude
					local shore = math.abs(at.X) < 1200 and 236 or 146
					if offset < shore and height(at.X, at.Z) > 1 then table.insert(buried, child:GetFullName()) end
				end
				if ore and child.Name:sub(1, 4) == "Base" then
					deposits += 1
					for step = 0, 23 do
						local angle = step / 24 * math.pi * 2
						for _, reach in ipairs({ 6, 12, 18 }) do
							local top = height(at.X + math.cos(angle) * reach, at.Z + math.sin(angle) * reach)
							assert(top <= 1, "relevo perto demais de " .. child:GetFullName())
						end
					end
				end
			end
			visit(child, ore)
		end
	end
end
visit(workspace.TerraNova, false)
visit(workspace.Planets, false)
assert(#buried == 0, #buried .. " peças soterradas: " .. table.concat(buried, " "))
assert(checked > 300 and deposits >= 36, "poucas peças conferidas: " .. checked .. "/" .. deposits)

-- Área de jogo: degrau entre colunas vizinhas (4 studs) sobe até 4,5 studs (~48 graus).
for _, world in ipairs({ { 0, 200 }, { 2400, 115 }, { 4800, 115 }, { 7200, 115 }, { 9600, 115 } }) do
	for x = -world[2], world[2], 4 do
		for z = -world[2], world[2], 4 do
			if x * x + z * z < world[2] ^ 2 then
				local here = height(world[1] + x, z)
				local rise = math.max(math.abs(here - height(world[1] + x + 4, z)), math.abs(here - height(world[1] + x, z + 4)))
				assert(rise <= 4.5, string.format("rampa íngreme demais em %d, %d: %.1f", world[1] + x, z, rise))
			end
		end
	end
end
print(string.format("relevo: %d colunas, %d peças livres, %d depósitos com visão livre", columns, checked, deposits))
