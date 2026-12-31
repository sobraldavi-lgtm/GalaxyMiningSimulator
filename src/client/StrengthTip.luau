-- "Mais força agora": depois de perder no Buraco, o que fazer para ficar mais forte. Uma fusão
-- pronta vem antes de tudo, porque não custa nada. Depois, entre o que já cabe no bolso, o que
-- mais aumenta a força; se nada couber, a melhor por Crédito.
-- Só informa. Compara a próxima ferramenta, o reforço da atual e os ovos já liberados
-- (média das chances; um repetido vale um quinto do próximo nível de fusão).
local StrengthTip = {}

local function isOpen(s, zone)
	return zone == nil or zone == "TerraNova" or (s.Zones or {})[zone] == true
end

-- Bônus de um pet em um nível de fusão.
local function petValue(config, bonus, level)
	local step = config.PetFusion.Levels[level]
	return bonus * (1 + (step and step.Bonus or 0))
end

local function weakestPet(config, s, bonus)
	local weakest = #s.EquippedPets < s.PetSlots and 0 or math.huge
	for _, id in ipairs(s.EquippedPets) do weakest = math.min(weakest, petValue(config, bonus[id], s.PetLevels[id] or 0)) end
	return weakest
end

-- Quanto a força média cresce ao abrir um ovo (0,05 = +5%).
local function eggGain(config, s, egg, bonus, weakest)
	local total = 0
	for _, odd in ipairs(egg.Odds) do
		local id, chance, level = odd[1], odd[2] / 100, s.PetLevels[odd[1]] or 0
		local now = petValue(config, bonus[id], level)
		if not s.OwnedPets[id] then
			total += chance * math.max(0, now - weakest)
		elseif level < #config.PetFusion.Levels then
			local before = table.find(s.EquippedPets, id) and now or weakest
			total += chance * math.max(0, petValue(config, bonus[id], level + 1) - before) / config.PetFusion.Copies
		end
	end
	return total / (1 + s.PetBonus)
end

-- { Text, Icon, Cost, Gain, Paid } do melhor passo, ou nil quando não há o que fazer.
function StrengthTip.of(config, s)
	local best
	local function offer(text, icon, cost, gain)
		if gain <= 0.001 or cost <= 0 then return end
		local paid = cost <= s.Credits
		local score = paid and gain or gain / cost
		if not best or paid and not best.Paid or paid == best.Paid and score > best.Score then
			best = { Text = text, Icon = icon, Cost = cost, Gain = gain, Paid = paid, Score = score }
		end
	end
	local bonus, names = {}, {}
	for _, pet in ipairs(config.Pets) do bonus[pet.Id], names[pet.Id] = pet.Bonus, pet.Name end
	local weakest = weakestPet(config, s, bonus)
	local turn = s.NextFusion
	if turn and turn.Copies >= config.PetFusion.Copies then
		local id, level = turn.PetId, s.PetLevels[turn.PetId] or 0
		local before = table.find(s.EquippedPets, id) and petValue(config, bonus[id], level) or weakest
		local gain = (petValue(config, bonus[id], level + 1) - before) / (1 + s.PetBonus)
		if gain > 0.001 then
			return { Text = "fundir " .. names[id] .. " na Máquina de Fusão", Icon = "fusion", Cost = 0, Gain = gain, Paid = true }
		end
	end
	local now = s.ToolPower * (1 + (s.ToolLevel or 0) * config.Reinforce.Bonus)
	for id, tool in pairs(config.Upgrades) do
		if tool.Kind == "Tool" and not s.OwnedUpgrades[id] and isOpen(s, tool.Planet) then
			offer(tool.Name, "drill", tool.Price, tool.Power / now - 1)
		end
	end
	if s.ReinforceCost then
		offer("reforçar a ferramenta", "pickaxe", s.ReinforceCost, s.ToolPower * config.Reinforce.Bonus / now)
	end
	for _, egg in ipairs(config.Eggs) do
		if isOpen(s, egg.Zone) then offer(egg.Name, "egg", egg.Price, eggGain(config, s, egg, bonus, weakest)) end
	end
	return best
end

return StrengthTip
