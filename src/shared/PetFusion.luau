-- Níveis de fusão dos pets (Config.PetFusion): nome, cor e bônus num lugar só.
-- O servidor decide quem funde; isto só traduz o nível para texto e número.
local PetFusion = {}

-- Nível 1 = Ouro, 2 = Cristal, 3 = Galáxia; nil para o pet normal.
function PetFusion.step(config, level)
	return config.PetFusion.Levels[level or 0]
end

-- "Rokko de Ouro"
function PetFusion.title(config, pet, level)
	local step = PetFusion.step(config, level)
	return step and pet.Name .. " " .. step.Name or pet.Name
end

-- Bônus de poder (0,1 = +10%) do pet naquele nível.
function PetFusion.bonus(config, pet, level)
	local step = PetFusion.step(config, level)
	return pet.Bonus * (1 + (step and step.Bonus or 0))
end

return PetFusion
