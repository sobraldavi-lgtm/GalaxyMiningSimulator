-- Escreve o relevo dos mundos no Terrain ao iniciar o servidor (ver TerrainShape).
-- Só cenário: não muda regras, preços ou posições de jogo. O resultado é sempre o
-- mesmo, porque depende apenas do mapa e de sementes fixas.
local TerrainShape = require(script.Parent:WaitForChild("TerrainShape"))
local terrain = workspace.Terrain
local CELL = TerrainShape.CELL
local TILE = 16 -- células por lado de cada bloco escrito
local AIR = Enum.Material.Air

-- Cores dos materiais (iguais às dos discos de cada mundo, para a emenda sumir).
for material, color in pairs({
	Ground = Color3.new(0.57, 0.446, 0.349), Rock = Color3.new(0.4, 0.318, 0.262), Sandstone = Color3.new(0.66, 0.5, 0.38),
	Basalt = Color3.new(0.37, 0.25, 0.226), CrackedLava = Color3.fromRGB(255, 120, 40),
	Snow = Color3.new(0.9, 0.94, 0.98), Glacier = Color3.new(0.55, 0.74, 0.88), Ice = Color3.new(0.42, 0.58, 0.74),
	Slate = Color3.new(0.33, 0.29, 0.52), Limestone = Color3.new(0.6, 0.43, 0.68),
	LeafyGrass = Color3.new(0.89, 0.5, 0.66), Salt = Color3.new(0.97, 0.88, 0.74), Mud = Color3.new(0.42, 0.26, 0.2),
	Sand = Color3.new(0.98, 0.78, 0.36), Brick = Color3.new(0.8, 0.52, 0.27), Cobblestone = Color3.new(0.6, 0.35, 0.18),
	Pavement = Color3.new(0.86, 0.96, 0.98), Concrete = Color3.new(0.5, 0.82, 0.87),
	Grass = Color3.new(0.27, 0.5, 0.4), WoodPlanks = Color3.new(0.72, 0.5, 0.3),
}) do
	terrain:SetMaterialColor(Enum.Material[material], color)
end

-- Peças que o relevo contorna. Pisos, bordas e o que flutua ficam de fora.
local SKIP = { Ground = true, Rim = true, Backdrop = true, Horizon = true }
local ORE_MARGIN = 20 -- além do alcance de mineração
local function footprints(root, centerX)
	local list = {}
	local function visit(node, margin)
		for _, child in ipairs(node:GetChildren()) do
			if not SKIP[child.Name] then
				local own = child.Name == "OreDeposits" and ORE_MARGIN or margin
				if child:IsA("BasePart") then
					local size, frame = child.Size, child.CFrame
					if math.max(size.X, size.Y, size.Z) >= 2.4 then
						local r, u, b = frame.RightVector * size.X / 2, frame.UpVector * size.Y / 2, frame.LookVector * size.Z / 2
						local x, y, z = math.abs(r.X) + math.abs(u.X) + math.abs(b.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(b.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(b.Z)
						local at = frame.Position
						if at.Y - y < 12 and at.Y + y > 0 then
							table.insert(list, { at.X - centerX - x, at.X - centerX + x, at.Z - z, at.Z + z, own })
						end
					end
				end
				visit(child, own)
			end
		end
	end
	visit(root, 0)
	return list
end

local function write(world, columns)
	local n, half = columns.n, columns.half
	for tileZ = 0, n - 1, TILE do
		for tileX = 0, n - 1, TILE do
			-- Faixa vertical ocupada neste bloco.
			local low, high = math.huge, -math.huge
			for j = tileZ + 1, math.min(tileZ + TILE, n) do
				for i = tileX + 1, math.min(tileX + TILE, n) do
					local top = columns.top[(j - 1) * n + i]
					if top then
						low, high = math.min(low, columns.bottom[(j - 1) * n + i]), math.max(high, top)
					end
				end
			end
			if high > low then
				local y0, y1 = math.floor(low / CELL) - 1, math.ceil(high / CELL) + 1
				local width, depth = math.min(TILE, n - tileX), math.min(TILE, n - tileZ)
				local materials, occupancy = table.create(width), table.create(width)
				for x = 1, width do
					local mx, ox = table.create(y1 - y0), table.create(y1 - y0)
					for y = 1, y1 - y0 do
						mx[y], ox[y] = table.create(depth, AIR), table.create(depth, 0)
					end
					for z = 1, depth do
						local at = (tileZ + z - 1) * n + tileX + x
						local top = columns.top[at]
						if top then
							local bottom = columns.bottom[at]
							local surface = Enum.Material[columns.material[at]]
							local under = Enum.Material[world.Under]
							for y = 1, y1 - y0 do
								local floor = (y0 + y - 1) * CELL
								local filled = math.clamp((math.min(top, floor + CELL) - math.max(bottom, floor)) / CELL, 0, 1)
								if filled > 0.02 then
									ox[y][z] = filled
									mx[y][z] = floor + CELL > top - CELL * 2 and surface or under
								end
							end
						end
					end
					materials[x], occupancy[x] = mx, ox
				end
				local corner = Vector3.new(world.X + (tileX - half) * CELL, y0 * CELL, (tileZ - half) * CELL)
				local region = Region3.new(corner, corner + Vector3.new(width, y1 - y0, depth) * CELL)
				terrain:WriteVoxels(region, CELL, materials, occupancy)
			end
		end
		task.wait() -- uma fileira por quadro: o servidor continua respondendo
	end
end

for _, world in ipairs(TerrainShape.Worlds) do
	local root = workspace
	for _, name in ipairs(world.Path) do root = root:WaitForChild(name) end
	write(world, TerrainShape.columns(world, footprints(root, world.X)))
	task.wait()
end
workspace:SetAttribute("TerrainReady", true)
