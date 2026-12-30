-- Cabecinhas dos pets de Terra Nova, Vulkar, Cryon e Nebulon para enfeitar
-- ferramentas e mochilas (só apresentação). São os mesmos bichos de PetModels em
-- versão compacta: poucas peças, frente em +Z, centro na altura dos olhos.
local Base = require(script.Parent:WaitForChild("BrainrotModels"))
local function hex(value) return Color3.fromHex(value) end
local INK, WHITE, GOLD, PINK = hex("#1B1A20"), hex("#FFFDF8"), hex("#FFC93C"), hex("#F28CA6")
local Neon, Metal = Enum.Material.Neon, Enum.Material.Metal
local rad = math.rad
local function rot(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

local Classic = { heads = {} }
Classic.eyes = {
	cat = { 0, 0.08, 0.5, 0.33, 0.4 }, corgi = { 0, 0.1, 0.5, 0.35, 0.4 }, bunny = { 0, 0.08, 0.5, 0.33, 0.42 },
	axolotl = { 0, 0.02, 0.5, 0.42, 0.36 }, panda = { 0, 0.08, 0.52, 0.32, 0.36 }, unicorn = { 0, 0.14, 0.48, 0.34, 0.42 },
	dino = { 0, 0.2, 0.46, 0.36, 0.42 }, cerberus = { 0, 0.12, 0.5, 0.31, 0.4 }, phoenix = { 0, 0.1, 0.48, 0.31, 0.42 },
	penguin = { 0, 0.06, 0.52, 0.29, 0.4 }, bear = { 0, 0.12, 0.5, 0.31, 0.38 }, fox = { 0, 0.08, 0.48, 0.34, 0.4 },
	owl = { 0, 0.1, 0.54, 0.34, 0.54 }, capybara = { 0, 0.2, 0.46, 0.42, 0.34 }, dragon = { 0, 0.18, 0.46, 0.36, 0.42 },
}
local heads = Classic.heads

-- Cabeça chanfrada, orelhas e focinho comuns à maioria.
local function skull(b, fur, x, y, z) b.soft("Cabeca", { 0, 0, 0 }, { x or 1.4, y or 1.14, z or 1.0 }, fur, nil, 0.18) end
local function muzzle(b, tone, nose, wide)
	b.soft("Focinho", { 0, -0.27, 0.55 }, { wide or 0.62, 0.36, 0.28 }, tone, nil, 0.08)
	b.oval("Nariz", { 0, -0.16, 0.72 }, { 0.22, 0.16, 0.12 }, nose or INK)
end
local function points(b, fur, inner, spread, size, tilt)
	for _, side in ipairs({ -1, 1 }) do
		b.box("Orelha", { side * spread, 0.56, 0 }, { size, size, 0.22 }, fur, rot(0, 0, 45 + side * (tilt or 8)))
		b.box("Orelha", { side * spread, 0.55, 0.13 }, { size * 0.56, size * 0.56, 0.04 }, inner, rot(0, 0, 45 + side * (tilt or 8)))
	end
end

function heads.cat(b)
	local fur = hex("#F59B42")
	skull(b, fur)
	points(b, fur, PINK, 0.42, 0.52)
	muzzle(b, hex("#FFF1DC"), PINK)
	for index = -1, 1 do b.box("Listra", { index * 0.22, 0.5, 0.34 }, { 0.11, 0.26, 0.4 }, hex("#D9722A")) end
end
function heads.corgi(b)
	local fur = hex("#E0934B")
	skull(b, fur)
	b.box("Faixa", { 0, 0.16, 0.5 }, { 0.28, 0.8, 0.04 }, hex("#FFF6E8"))
	muzzle(b, hex("#FFF6E8"), INK, 0.7)
	b.box("Lingua", { 0.05, -0.52, 0.64 }, { 0.2, 0.26, 0.07 }, PINK)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Orelha", { side * 0.5, 0.74, 0 }, { 0.42, 0.7, 0.2 }, fur, rot(0, 0, side * -14), 0.08)
		b.box("Orelha", { side * 0.5, 0.72, 0.11 }, { 0.22, 0.44, 0.04 }, PINK, rot(0, 0, side * -14))
	end
end
function heads.bunny(b)
	local fur = hex("#F0DCE6")
	skull(b, fur)
	muzzle(b, WHITE, PINK, 0.5)
	b.box("Dente", { 0, -0.48, 0.62 }, { 0.2, 0.18, 0.06 }, WHITE)
	for _, side in ipairs({ -1, 1 }) do
		b.soft("Orelha", { side * 0.34, 0.98, 0 }, { 0.36, 1.1, 0.22 }, fur, rot(0, 0, side * -9), 0.08)
		b.box("Orelha", { side * 0.34, 0.98, 0.12 }, { 0.18, 0.8, 0.04 }, PINK, rot(0, 0, side * -9))
	end
end
function heads.axolotl(b)
	local skin = hex("#F9A9C4")
	skull(b, skin, 1.5, 1.0, 1.0)
	b.box("Boca", { 0, -0.24, 0.52 }, { 0.5, 0.06, 0.04 }, hex("#B85C7A"))
	for _, side in ipairs({ -1, 1 }) do
		for index = -1, 1 do b.box("Guelra", { side * 0.92, 0.1 + index * 0.3, -0.1 }, { 0.56, 0.17, 0.14 }, hex("#E2567F"), rot(0, 0, side * index * 26)) end
	end
end
function heads.panda(b)
	skull(b, WHITE)
	muzzle(b, hex("#F1EDE4"), INK, 0.52)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Orelha", { side * 0.54, 0.6, -0.04 }, { 0.46, 0.46, 0.28 }, INK)
		b.oval("Mancha", { side * 0.34, 0.04, 0.46 }, { 0.5, 0.58, 0.16 }, INK, rot(0, 0, side * 24))
	end
	b.box("Bambu", { 0.52, -0.42, 0.62 }, { 0.62, 0.12, 0.12 }, hex("#7DB64A"), rot(0, 0, 14))
end
function heads.unicorn(b)
	skull(b, WHITE, 1.24, 1.16)
	muzzle(b, hex("#F6D9EA"), hex("#C58BEA"), 0.7)
	for index = 0, 2 do b.rod("Chifre", { 0, 0.74 + index * 0.24, 0.24 }, 0.26, 0.28 - index * 0.08, GOLD, rot(8, 0, 0), Metal) end
	for index, tone in ipairs({ "#FF8FBF", "#8FD0FF", "#C58BEA" }) do b.soft("Crina", { -0.5 - index * 0.06, 0.62 - index * 0.32, -0.12 }, { 0.36, 0.42, 0.6 }, hex(tone), rot(0, 0, 18), 0.09) end
	for _, side in ipairs({ -1, 1 }) do b.box("Orelha", { side * 0.42, 0.62, 0 }, { 0.26, 0.26, 0.16 }, WHITE, rot(0, 0, 45)) end
end
function heads.dino(b)
	local skin = hex("#6CBF5A")
	skull(b, skin, 1.2, 1.0)
	b.soft("Focinho", { 0, -0.2, 0.62 }, { 1.0, 0.52, 0.6 }, skin, nil, 0.12)
	b.box("Barriga", { 0, -0.42, 0.6 }, { 0.86, 0.14, 0.62 }, hex("#D9F0A8"))
	for index = -1, 1 do b.box("Dente", { index * 0.26, -0.38, 0.93 }, { 0.13, 0.15, 0.06 }, WHITE, rot(0, 0, 45)) end
	for index = 0, 2 do b.box("Placa", { 0, 0.58 - index * 0.06, 0.16 - index * 0.32 }, { 0.12, 0.36, 0.36 }, hex("#FF8A3D"), rot(45, 0, 0)) end
end
function heads.cerberus(b)
	local fur, dark = hex("#C2412D"), hex("#5A1E1A")
	for _, side in ipairs({ -1, 1 }) do -- as duas cabeças menores
		local small = Base.child(b, side * 0.92, -0.16, -0.2, rot(0, side * 18, 0), 0.58)
		skull(small, hex("#A83423"), 1.2)
		points(small, dark, hex("#FF8A3D"), 0.4, 0.42)
		muzzle(small, hex("#F0A080"))
		small.look({ 0, 0.12, 0.5 }, 0.3, 0.38, -side)
	end
	skull(b, fur, 1.24)
	points(b, dark, hex("#FF8A3D"), 0.42, 0.46)
	muzzle(b, hex("#F0A080"))
	for _, side in ipairs({ -1, 1 }) do b.box("Presa", { side * 0.2, -0.46, 0.66 }, { 0.1, 0.2, 0.08 }, WHITE) end
	b.box("Brasa", { 0, 0.6, 0.1 }, { 0.3, 0.42, 0.24 }, hex("#FF9A2E"), rot(0, 0, 45), Neon)
end
function heads.phoenix(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.26, 1.2, 1.16 }, hex("#F7852A"))
	b.box("Bico", { 0, -0.14, 0.62 }, { 0.3, 0.24, 0.36 }, GOLD, rot(16, 0, 0))
	for index, spec in ipairs({ { 0, 0.92, 0, "#FFD23F", 0.86 }, { -0.28, 0.78, 26, "#FF5A2A", 0.66 }, { 0.28, 0.78, -26, "#FF5A2A", 0.66 }, { -0.5, 0.52, 48, "#C2412D", 0.5 }, { 0.5, 0.52, -48, "#C2412D", 0.5 } }) do
		b.soft("Crista", { spec[1], spec[2], -0.06 * index }, { 0.24, spec[5], 0.2 }, hex(spec[4]), rot(0, 0, spec[3]), 0.07)
	end
	for _, side in ipairs({ -1, 1 }) do b.oval("Bochecha", { side * 0.44, -0.18, 0.44 }, { 0.22, 0.14, 0.1 }, hex("#FFD23F")) end
end
function heads.penguin(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.4, 1.26, 1.22 }, hex("#34527E"))
	b.oval("Rosto", { 0, -0.08, 0.26 }, { 1.06, 0.96, 0.84 }, WHITE)
	b.box("Bico", { 0, -0.16, 0.74 }, { 0.32, 0.17, 0.3 }, hex("#FF9A2E"), rot(10, 0, 0))
	-- Gorro de lã com pompom.
	b.rod("Gorro", { 0, 0.52, -0.04 }, 0.24, 1.2, hex("#E2453C"), rot(0, 0, 4))
	b.oval("Gorro", { 0.02, 0.66, -0.04 }, { 1.06, 0.66, 1.04 }, hex("#F06A5C"))
	b.oval("Pompom", { 0.06, 1.04, -0.04 }, { 0.34, 0.34, 0.34 }, WHITE)
end
function heads.bear(b)
	skull(b, hex("#F2F6F8"), 1.44, 1.2, 1.04)
	muzzle(b, hex("#DCE8EE"), INK, 0.66)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Orelha", { side * 0.54, 0.62, -0.02 }, { 0.46, 0.46, 0.28 }, hex("#F2F6F8"))
		b.oval("Orelha", { side * 0.54, 0.6, 0.11 }, { 0.26, 0.26, 0.08 }, hex("#9CC3D8"))
	end
	b.soft("Cachecol", { 0, -0.7, 0 }, { 1.3, 0.28, 1.0 }, hex("#2F8FA8"), nil, 0.08)
	b.soft("Cachecol", { 0.42, -0.92, 0.5 }, { 0.32, 0.5, 0.14 }, hex("#2F8FA8"), rot(0, 0, -8), 0.05)
end
function heads.fox(b)
	local fur = hex("#5FC7BC")
	skull(b, fur, 1.36, 1.04)
	points(b, fur, hex("#7A5BE8"), 0.46, 0.6, 10)
	muzzle(b, WHITE, INK, 0.52)
	for _, side in ipairs({ -1, 1 }) do b.box("Bochecha", { side * 0.6, -0.26, 0.3 }, { 0.42, 0.42, 0.4 }, WHITE, rot(0, 0, 45)) end
	b.box("Marca", { 0, 0.42, 0.5 }, { 0.22, 0.22, 0.05 }, hex("#B8FFE6"), rot(0, 0, 45), Neon)
end
function heads.owl(b)
	b.oval("Cabeca", { 0, 0, 0 }, { 1.46, 1.26, 1.14 }, hex("#7B56B8"))
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Disco", { side * 0.34, 0.08, 0.44 }, { 0.78, 0.84, 0.24 }, hex("#D9C6F2"))
		b.box("Tufo", { side * 0.54, 0.62, 0.04 }, { 0.22, 0.56, 0.2 }, hex("#553A8C"), rot(0, 0, side * -30))
	end
	b.box("Bico", { 0, -0.14, 0.64 }, { 0.2, 0.2, 0.22 }, GOLD, rot(0, 0, 45))
	b.box("Estrela", { 0, 0.52, 0.42 }, { 0.2, 0.2, 0.08 }, hex("#FFF4B0"), rot(0, 0, 45), Neon)
end
function heads.capybara(b)
	local fur = hex("#A9754A")
	skull(b, fur, 1.3, 1.0, 1.0)
	b.soft("Focinho", { 0, -0.16, 0.6 }, { 1.06, 0.66, 0.6 }, hex("#8F5F3A"), nil, 0.14)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.2, 0.02, 0.9 }, { 0.16, 0.12, 0.08 }, hex("#4A2F1E"))
		b.oval("Orelha", { side * 0.48, 0.56, -0.16 }, { 0.3, 0.3, 0.18 }, hex("#8F5F3A"))
		b.box("Palpebra", { side * 0.42, 0.34, 0.54 }, { 0.42, 0.16, 0.16 }, fur)
	end
	b.oval("Planeta", { 0, 0.78, 0 }, { 0.52, 0.52, 0.52 }, hex("#C04BFF"))
	b.rod("Anel", { 0, 0.78, 0 }, 0.05, 0.86, GOLD, rot(16, 0, 12))
end
function heads.dragon(b)
	local skin = hex("#5B3FA8")
	skull(b, skin, 1.24, 1.06)
	b.soft("Focinho", { 0, -0.18, 0.62 }, { 0.92, 0.5, 0.62 }, hex("#6E50C0"), nil, 0.12)
	for _, side in ipairs({ -1, 1 }) do
		b.oval("Narina", { side * 0.22, -0.04, 0.92 }, { 0.14, 0.12, 0.08 }, hex("#FF7BF2"))
		b.rod("Chifre", { side * 0.42, 0.66, -0.1 }, 0.44, 0.24, GOLD, rot(0, 0, side * -20), Metal)
		b.rod("Chifre", { side * 0.54, 1.0, -0.1 }, 0.34, 0.14, hex("#FFF4B0"), rot(0, 0, side * -4), Metal)
		b.box("Aleta", { side * 0.76, 0.02, -0.2 }, { 0.4, 0.4, 0.1 }, hex("#FF7BF2"), rot(0, 0, 45))
	end
	for index = 0, 1 do b.box("Placa", { 0, 0.58, 0.14 - index * 0.36 }, { 0.12, 0.3, 0.3 }, hex("#FF7BF2"), rot(45, 0, 0)) end
end

return Classic
