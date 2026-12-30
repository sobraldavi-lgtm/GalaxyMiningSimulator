-- "Mais força agora": depois de perder no Buraco, o que comprar para ficar mais forte. Entre o
-- que já cabe no bolso, o que mais aumenta a força; se nada couber, a melhor por Crédito.
-- Só informa. Compara a próxima ferramenta, o reforço da atual e os ovos já liberados
-- (média das chances, contando estrelas de repetidos).
local StrengthTip = {}

local function isOpen(s, zone)
	return zone == nil or zone == "TerraNova" or (s.Zones or {})[zone] == true
end

-- Quanto a força média cresce ao abrir um ovo (0,05 = +5%).
local function eggGain(config, s, egg)
	local bonus = {}
	for _, pet in ipairs(config.Pets) do bonus[pet.Id] = pet.Bonus end
	local function value(id, extra)
		local stars = math.min((s.PetStars[id] or 0) + extra, config.PetStars.Max)
		return bonus[id] * (1 + stars * config.PetStars.Bonus)
	end
	local weakest = #s.EquippedPets < s.PetSlots and 0 or math.huge
	for _, id in ipairs(s.EquippedPets) do weakest = math.min(weakest, value(id, 0)) end
	local total = 0
	for _, odd in ipairs(egg.Odds) do
		local id, chance = odd[1], odd[2] / 100
		local after = value(id, s.OwnedPets[id] and 1 or 0)
		local before = table.find(s.EquippedPets, id) and value(id, 0) or weakest
		total += chance * math.max(0, after - before)
	end
	return total / (1 + s.PetBonus)
end

-- { Text, Icon, Cost, Gain, Paid } da melhor compra, ou nil quando não há o que comprar.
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
		if isOpen(s, egg.Zone) then offer(egg.Name, "egg", egg.Price, eggGain(config, s, egg)) end
	end
	return best
end

return StrengthTip
