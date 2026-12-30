-- Catálogo dos personagens (só apresentação): junta as cabeças, ferramentas,
-- mochilas e pets de todos os mundos num lugar só. PetModels, GearModels, OreArt e
-- a interface pedem por `Look` e não precisam saber de que mundo cada bicho é.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local sources = { Base, require(script.Parent:WaitForChild("ClassicModels")), require(script.Parent:WaitForChild("SnackModels")),
	require(script.Parent:WaitForChild("BathModels")), require(script.Parent:WaitForChild("SchoolModels")),
	require(script.Parent:WaitForChild("ArcadeModels")), require(script.Parent:WaitForChild("PajamaModels")), require(script.Parent:WaitForChild("PartyModels")) }

local Characters = { brush = Base.brush, child = Base.child, digit = Base.digit, heads = {}, eyes = {}, tools = {}, packs = {}, pets = {} }
for _, source in ipairs(sources) do
	for _, kind in ipairs({ "heads", "eyes", "tools", "packs", "pets" }) do
		for look, entry in pairs(source[kind] or {}) do Characters[kind][look] = entry end
	end
end
-- Cabeças cujo desenho já inclui os olhos; nas de ClassicModels eles vêm da tabela.
local classic = sources[2].heads

-- Cabeça completa (com olhos) num pincel já posicionado.
function Characters.head(b, look)
	Characters.heads[look](b)
	local e = classic[look] and Characters.eyes[look]
	if e then b.look({ e[1], e[2], e[3] }, e[4], e[5], 0) end
end

function Characters.tool(look, sink)
	-- A face visível da ferramenta é -Z.
	local b = Base.brush(sink, CFrame.Angles(0, math.rad(180), 0), 1)
	local height, tip, trailA, trailB = Characters.tools[look](b)
	local function back(point) return Vector3.new(-point.X, point.Y, -point.Z) end
	return { tip = back(tip), head = Vector3.new(0, height, 0), trailA = back(trailA), trailB = back(trailB), face = true }
end
function Characters.pack(look, sink)
	Characters.packs[look](Base.brush(sink, CFrame.identity, 1))
end

return Characters
