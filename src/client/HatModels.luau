-- Chapéus do desafio do dia e da panela da Vó (Config.Hats). Só apresentação: usados na
-- cabeça dos jogadores (Hats.client) e nos retratos da interface (Portrait).
-- Origem = topo da cabeça; a cabeça de referência tem 1,2 stud. Frente = -Z.
local PetModels = require(script.Parent:WaitForChild("PetModels"))
local BrainrotModels = require(script.Parent:WaitForChild("BrainrotModels"))

local HatModels = {}
local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, GOLD, RED = hex("#1B1A20"), hex("#FFFDF8"), hex("#F2B632"), hex("#C2412D")
local Neon, Metal, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local v, cf, rad = Vector3.new, CFrame.new, math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local builders = {}

function builders.Cone(k)
	local orange = hex("#F26B1D")
	k.soft("Base", v(1.7, 0.16, 1.7), cf(0, 0.02, 0), orange, 0.05)
	for step = 0, 6 do
		local width = 1.16 - step * 0.15
		k.rod("Cone", 0.27, width, cf(0, 0.2 + step * 0.24, 0), (step == 2 or step == 4) and WHITE or orange)
	end
end

-- Devolve as peças da hélice, que giram na cabeça.
function builders.Propeller(k)
	local tones = { hex("#E2453C"), hex("#FFD23F"), hex("#3E8FE0"), hex("#43B05C") }
	k.oval("Copa", v(1.44, 1.2, 1.44), cf(0, -0.02, 0), tones[3], Fabric)
	for index = 0, 3 do
		local turn = rot(0, index * 90 + 45, 0)
		k.oval("Gomo", v(0.62, 1.16, 0.62), turn * cf(0, 0.0, -0.44), tones[index + 1], Fabric)
	end
	k.soft("Aba", v(1.1, 0.1, 0.66), cf(0, -0.04, -0.92) * rot(8, 0, 0), tones[1], 0.03, Fabric)
	k.rod("Haste", 0.34, 0.12, cf(0, 0.72, 0), INK)
	k.oval("Bolinha", v(0.24, 0.24, 0.24), cf(0, 0.94, 0), tones[2])
	return { k.soft("Helice", v(1.7, 0.07, 0.3), cf(0, 0.86, 0) * rot(14, 0, 0), tones[2], 0.02), k.part("Helice", v(0.3, 0.07, 1.7), cf(0, 0.86, 0) * rot(0, 0, 14), tones[1]) }
end

function builders.Duck(k)
	local yellow, beak = hex("#FFD23F"), hex("#F28A1D")
	k.oval("Corpo", v(1.24, 0.9, 1.5), cf(0, 0.36, 0.08), yellow)
	k.oval("Rabo", v(0.5, 0.42, 0.6), cf(0, 0.62, 0.76) * rot(-34, 0, 0), yellow)
	k.oval("Cabeca", v(0.94, 0.94, 0.92), cf(0, 1.08, -0.42), yellow)
	k.soft("Bico", v(0.5, 0.15, 0.36), cf(0, 0.98, -0.98), beak, 0.05)
	k.look(cf(0, 1.18, -0.87), 0.24, { size = 0.5 })
	for _, side in ipairs({ -1, 1 }) do
		k.oval("Asa", v(0.24, 0.5, 0.84), cf(side * 0.6, 0.42, 0.16) * rot(0, side * 8, side * -10), hex("#F2B920"))
	end
	for index, spot in ipairs({ { -0.7, 0.06, -0.4, 0.5 }, { 0.72, 0.04, -0.2, 0.44 }, { 0.5, 0.02, 0.66, 0.5 }, { -0.56, 0.04, 0.56, 0.42 }, { 0.16, 0, -0.72, 0.4 }, { -0.28, 0, -0.7, 0.34 } }) do
		k.oval("Espuma", v(spot[4], spot[4] * 0.8, spot[4]), cf(spot[1], spot[2], spot[3]), index % 2 == 0 and WHITE or hex("#DDF6FB"))
	end
end

function builders.Toast(k)
	local crust, bread = hex("#A9662F"), hex("#F0CE8E")
	local slice = cf(0, 0.8, 0) * rot(0, 0, 7)
	k.soft("Casca", v(1.5, 1.36, 0.36), slice, crust, 0.1)
	for _, side in ipairs({ -1, 1 }) do k.oval("Casca", v(0.92, 0.6, 0.36), slice * cf(side * 0.34, 0.62, 0), crust) end
	k.soft("Miolo", v(1.24, 1.1, 0.42), slice * cf(0, 0, 0), bread, 0.08)
	for _, side in ipairs({ -1, 1 }) do k.oval("Miolo", v(0.72, 0.46, 0.42), slice * cf(side * 0.3, 0.54, 0), bread) end
	k.look(slice * cf(0, 0.04, -0.25), 0.28, { size = 0.58 })
	k.blush(slice * cf(0, 0.04, -0.23), 0.46, -0.24)
	k.oval("Boca", v(0.2, 0.22, 0.06), slice * cf(0, -0.28, -0.24), INK)
	k.soft("Manteiga", v(0.46, 0.36, 0.14), slice * cf(0.08, 0.56, -0.26) * rot(0, 0, -12), hex("#FFE66B"), 0.04)
	k.part("Torradeira", v(1.7, 0.3, 0.72), cf(0, 0.1, 0), hex("#8A97A5"), Metal)
	for _, side in ipairs({ -1, 1 }) do k.part("Vapor", v(0.08, 0.36, 0.08), cf(side * 0.36, 1.98, 0) * rot(0, 0, side * 14), WHITE) end
end

function builders.Boulder(k)
	local stone = hex("#7B828C")
	k.soft("Corpo", v(1.44, 1.2, 1.24), cf(0, 0.56, 0), stone, 0.2)
	for index = 0, 4 do
		local turn = rot(0, index * 72 + 20, 0)
		k.part("Lasca", v(0.4, 0.4, 0.4), turn * cf(0, 0.12, -0.66) * rot(30, 20 * index, 40), stone:Lerp(INK, 0.18))
	end
	local face = cf(0, 0.66, -0.64)
	k.look(face, 0.3, { size = 0.6, iris = hex("#FFE9A8") })
	for _, side in ipairs({ -1, 1 }) do
		k.part("Sobrancelha", v(0.4, 0.1, 0.1), face * cf(side * 0.3, 0.26, -0.06) * rot(0, 0, side * 22), INK)
		k.oval("Bigode", v(0.42, 0.15, 0.2), face * cf(side * 0.17, -0.24, -0.06) * rot(0, 0, side * -14), hex("#5E8B3E"), Fabric)
	end
	k.oval("Capacete", v(1.14, 0.7, 1.14), cf(0.1, 1.2, 0) * rot(0, 0, -10), GOLD)
	k.rod("Aba", 0.1, 1.36, cf(0.1, 1.12, -0.06) * rot(0, 0, -10), GOLD)
end

function builders.Crown67(k)
	local pink = hex("#FF7EB6")
	k.rod("Aro", 0.42, 1.5, cf(0, 0.12, 0), GOLD, Metal)
	k.rod("Veludo", 0.36, 1.3, cf(0, 0.26, 0), hex("#6A4BE0"), Fabric)
	for index = 0, 7 do
		local turn = rot(0, index * 45, 0)
		k.part("Ponta", v(0.34, 0.34, 0.14), turn * cf(0, 0.42, -0.66) * rot(0, 0, 45), GOLD, Metal)
		k.oval("Conta", v(0.17, 0.17, 0.17), turn * cf(0, 0.7, -0.66), index % 2 == 0 and pink or hex("#7CE7FF"), Neon)
	end
	-- Traço de cada algarismo, com contorno. O X é espelhado porque a frente é -Z.
	local function digit(points, x, color, tilt)
		local frame = cf(x, 0.5, -0.1) * rot(0, 0, tilt)
		for index = 2, #points do
			local from, to = points[index - 1], points[index]
			local a, b = v(-from[1], from[2], 0), v(-to[1], to[2], 0)
			local delta = b - a
			local at = frame * cf((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(delta.Y, delta.X))
			k.part("Contorno", v(delta.Magnitude + 0.2, 0.28, 0.16), at, INK)
			k.part("Numero", v(delta.Magnitude + 0.12, 0.2, 0.28), at, color)
		end
	end
	digit(BrainrotModels.SIX, 0.36, hex("#FFD23F"), -8)
	digit(BrainrotModels.SEVEN, -0.36, pink, 8)
end

function builders.Pan(k)
	-- Panela de cabeça para baixo, feijão escorrendo e colher de pau atravessada.
	k.rod("Borda", 0.16, 1.72, cf(0, 0.02, 0), RED:Lerp(INK, 0.25))
	k.rod("Panela", 0.9, 1.54, cf(0, 0.5, 0), RED)
	k.rod("Fundo", 0.1, 1.36, cf(0, 0.98, 0), RED:Lerp(WHITE, 0.18))
	for _, side in ipairs({ -1, 1 }) do
		k.soft("Alca", v(0.34, 0.16, 0.6), cf(side * 0.9, 0.42, 0), INK, 0.05)
	end
	k.oval("Caldo", v(0.7, 0.16, 0.6), cf(-0.2, 1.05, -0.2), hex("#5A3322"))
	k.oval("Caldo", v(0.26, 0.6, 0.12), cf(-0.3, 0.78, -0.74), hex("#5A3322"))
	for index, spot in ipairs({ { -0.3, 1.14, -0.24 }, { 0, 1.13, -0.16 }, { -0.14, 1.13, -0.4 }, { -0.3, 0.56, -0.8 } }) do
		k.oval("Feijao", v(0.24, 0.15, 0.15), cf(spot[1], spot[2], spot[3]) * rot(0, index * 50, 0), hex("#2A1A1E"))
	end
	k.part("Cabo", v(1.5, 0.12, 0.14), cf(0.5, 1.2, 0.2) * rot(0, 26, 12), hex("#B98347"), Enum.Material.Wood)
	k.oval("Colher", v(0.46, 0.14, 0.38), cf(-0.24, 1.08, 0.56) * rot(0, 26, 12), hex("#B98347"), Enum.Material.Wood)
end

-- Devolve o modelo e as peças que giram (a hélice), se houver.
function HatModels.build(id: string)
	local builder = builders[id]
	if not builder then return nil end
	local model = Instance.new("Model")
	model.Name = "Chapeu"
	local spinning = builder(PetModels.kit(model))
	return model, spinning
end

return HatModels
