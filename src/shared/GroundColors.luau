-- Cores do relevo (Terrain). O Roblox tem poucos materiais de terreno e uma cor por
-- material no jogo inteiro; como os mundos ficam a mais de 2.000 studs uns dos outros,
-- cada um pode repintar os seus:
--  * Base: usada pelo servidor ao escrever o relevo (igual aos discos de cada mundo,
--    para a emenda sumir);
--  * Worlds: o cliente troca estas ao chegar no planeta e volta para a Base ao sair.
-- Só apresentação.
local rgb = Color3.new

local GroundColors = {}

GroundColors.Base = {
	Ground = rgb(0.57, 0.446, 0.349), Rock = rgb(0.4, 0.318, 0.262), Sandstone = rgb(0.66, 0.5, 0.38),
	Basalt = rgb(0.37, 0.25, 0.226), CrackedLava = Color3.fromRGB(255, 120, 40),
	Snow = rgb(0.9, 0.94, 0.98), Glacier = rgb(0.55, 0.74, 0.88), Ice = rgb(0.42, 0.58, 0.74),
	Slate = rgb(0.33, 0.29, 0.52), Limestone = rgb(0.6, 0.43, 0.68),
	LeafyGrass = rgb(0.89, 0.5, 0.66), Salt = rgb(0.97, 0.88, 0.74), Mud = rgb(0.42, 0.26, 0.2),
	Sand = rgb(0.98, 0.78, 0.36), Brick = rgb(0.8, 0.52, 0.27), Cobblestone = rgb(0.6, 0.35, 0.18),
	Pavement = rgb(0.86, 0.96, 0.98), Concrete = rgb(0.5, 0.82, 0.87),
	Grass = rgb(0.27, 0.5, 0.4), WoodPlanks = rgb(0.72, 0.5, 0.3),
}

GroundColors.Worlds = {
	Pixelonia = { Grass = rgb(0.46, 0.74, 0.27), Brick = rgb(0.8, 0.45, 0.24) },
	Pijamia = { Snow = rgb(0.62, 0.58, 0.88), Limestone = rgb(0.42, 0.37, 0.68), Salt = rgb(0.95, 0.66, 0.76),
		Glacier = rgb(0.56, 0.72, 0.95), Sandstone = rgb(0.99, 0.86, 0.6) },
	Festolandia = { Salt = rgb(0.98, 0.93, 0.86), Sandstone = rgb(0.94, 0.42, 0.5), Mud = rgb(0.5, 0.29, 0.19) },
}

-- Pinta o Terrain com as cores de um mundo (nil = só a Base).
function GroundColors.apply(terrain, planetId)
	local world = GroundColors.Worlds[planetId] or {}
	for material, color in pairs(GroundColors.Base) do
		terrain:SetMaterialColor(Enum.Material[material], world[material] or color)
	end
end

return GroundColors
