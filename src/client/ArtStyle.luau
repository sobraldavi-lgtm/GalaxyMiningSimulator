-- Estilo de arte compartilhado: família de cada ferramenta, estilo de cada
-- minério e ícone de cada pet. Usado pelos ícones (HUD/loja) e pelos modelos 3D.
-- Só apresentação.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))

local ArtStyle = {}

-- Ferramentas, em ordem de preço, para saber o "nível" visual de cada uma.
local toolOrder = {}
for id, upgrade in pairs(Config.Upgrades) do
	table.insert(toolOrder, { id = id, upgrade = upgrade })
end
table.sort(toolOrder, function(a, b) return a.upgrade.Price < b.upgrade.Price end)
local toolTier = { Basic = 0 }
for index, entry in ipairs(toolOrder) do
	toolTier[entry.id] = index
end
ArtStyle.ToolCount = #toolOrder

-- Família pelo nome: picareta, broca, martelo, lâmina ou emissor (sci-fi).
function ArtStyle.toolFamily(name: string): string
	if name:find("Pico") or name:find("Picareta") or name:find("Básico") then return "pickaxe" end
	if name:find("Broca") or name:find("Perfurador") then return "drill" end
	if name:find("Martelo") then return "hammer" end
	if name:find("Lâmina") or name:find("Cortador") or name:find("Lança") then return "blade" end
	return "laser"
end

-- Dados visuais da ferramenta pelo id (ou "Basic").
function ArtStyle.tool(id: string?)
	local upgrade = id and Config.Upgrades[id]
	if not upgrade then
		return { Id = "Basic", Name = "Extrator Básico", Family = "pickaxe", Tier = 0,
			Color = Color3.fromHex("#8E9296") }
	end
	return {
		Id = id,
		Name = upgrade.Name,
		Family = ArtStyle.toolFamily(upgrade.Name),
		Tier = toolTier[id] or 1,
		Color = Color3.fromHex(upgrade.Color or "#2F7F86"),
		Planet = upgrade.Planet, -- nil em Terra Nova; "Vulkar"/"Cryon"/"Nebulon" dá o tema visual
		Look = upgrade.Look, -- modelo próprio (Brainrot)
	}
end

-- Ícone vetorial por família de ferramenta.
ArtStyle.ToolIcon = table.freeze({
	pickaxe = "pickaxe", drill = "drill", hammer = "hammer", blade = "blade", laser = "laser",
})

-- Estilo de cada minério: kit de formas 3D e ícone.
ArtStyle.Ore = table.freeze({
	Iron = { Kit = "nugget", Icon = "nugget", Material = Enum.Material.Metal },
	Copper = { Kit = "nugget", Icon = "nugget", Material = Enum.Material.Metal, Patina = Color3.fromHex("#5E9C86") },
	Silver = { Kit = "shard", Icon = "gem", Material = Enum.Material.Metal },
	Gold = { Kit = "nugget", Icon = "nugget", Material = Enum.Material.Metal, Sparkle = true },
	Crystal = { Kit = "crystal", Icon = "gem", Material = Enum.Material.Glass },
	Emerald = { Kit = "crystal", Icon = "gem", Material = Enum.Material.Glass },
	Ruby = { Kit = "crystal", Icon = "gem", Material = Enum.Material.Glass, Sparkle = true },
	Obsidian = { Kit = "spike", Icon = "shard", Material = Enum.Material.Basalt },
	Diamond = { Kit = "diamond", Icon = "diamond", Material = Enum.Material.Glass, Sparkle = true },
	-- Vulkar: rocha vulcânica com veios incandescentes.
	Emberite = { Kit = "ember", Icon = "ember", Material = Enum.Material.Basalt },
	Magmite = { Kit = "magma", Icon = "magma", Material = Enum.Material.CrackedLava },
	Pyronium = { Kit = "flame", Icon = "flame", Material = Enum.Material.CrackedLava, Sparkle = true },
	-- Cryon: gelo e cristais frios.
	Frostite = { Kit = "frost", Icon = "frost", Material = Enum.Material.Ice },
	Cryolite = { Kit = "icicle", Icon = "icicle", Material = Enum.Material.Glacier },
	Aurorium = { Kit = "aurora", Icon = "aurora", Material = Enum.Material.Glass, Sparkle = true },
	-- Nebulon: prismas, vazio e estrelas.
	Prismite = { Kit = "prism", Icon = "prism", Material = Enum.Material.Glass, Sparkle = true },
	Voidstone = { Kit = "void", Icon = "void", Material = Enum.Material.Slate },
	Asterite = { Kit = "star", Icon = "starOre", Material = Enum.Material.Glass, Sparkle = true },
	-- Brainrot: cacho de bananas de olhos arregalados, cristal com aura e o 67.
	-- Center = o kit desenha também o centro do depósito.
	Bananite = { Kit = "banana", Icon = "bananaOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Auralite = { Kit = "auraglow", Icon = "auraOre", Material = Enum.Material.Glass, Center = true, Sparkle = true },
	SixSevenium = { Kit = "sixseven", Icon = "sixSevenOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
})

-- Planetas: cor e ícone (ícones desenhados em VisualTheme.illustration).
ArtStyle.PlanetIcon = table.freeze({
	TerraNova = "planetTerra", Vulkar = "planetVulkar", Cryon = "planetCryon", Nebulon = "planetNebulon",
	Brainrot = "planetBrainrot",
})
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end
function ArtStyle.planet(id: string?)
	return id and planetById[id] or nil
end
function ArtStyle.planetIcon(id: string?): string
	return id and ArtStyle.PlanetIcon[id] or "rocket"
end

function ArtStyle.oreIcon(oreType: string): string
	local style = ArtStyle.Ore[oreType]
	return style and style.Icon or "gem"
end

-- Dados de um pet pelo id (fonte única para HUD, loja e modelos).
local petById = {}
for _, pet in ipairs(Config.Pets) do petById[pet.Id] = pet end
function ArtStyle.pet(id: string?)
	return id and petById[id] or nil
end

-- Ícone de cada pet pelo formato (Look).
ArtStyle.PetIcon = table.freeze({
	blob = "pet", rock = "petRock", cloud = "petCloud", bolt = "petBolt", ice = "petIce", sun = "petSun",
	salamander = "petSalamander", golem = "petGolem", phoenix = "petPhoenix",
	penguin = "petPenguin", yeti = "petYeti", fox = "petFox",
	prism = "petPrism", wisp = "petWisp", whale = "petWhale",
})

function ArtStyle.petIcon(look: string?): string
	return look and ArtStyle.PetIcon[look] or "pet"
end

-- Texto e ícone de um contrato da Orion (missão repetível).
local function thousands(n)
	local text = string.format("%d", math.floor(n))
	local count = 1
	while count > 0 do text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1.%2") end
	return text
end
function ArtStyle.contract(contract)
	if contract.Kind == "Mine" then
		local ore = Config.Ores[contract.Target]
		return "Minerar " .. contract.Count .. " " .. (ore and ore.Name or "minérios"), "pickaxe",
			ore and Color3.fromHex(ore.Color) or Color3.fromHex("#2F7F86")
	elseif contract.Kind == "Earn" then
		return "Ganhar " .. thousands(contract.Count) .. " Cr em vendas", "coin", Color3.fromHex("#E8B42C")
	end
	return "Abrir " .. contract.Count .. " ovos de pet", "egg", Color3.fromHex("#7A4E9A")
end

-- Ícone de cada tipo de missão de ORBI.
local missionIcons = { Mine = "pickaxe", Sell = "coin", Buy = "shop", Pet = "pet", Transmitter = "robot",
	Gold = "gem", Zone = "pin", Meteor = "meteor" }
function ArtStyle.missionIcon(kind: string?): string
	return kind and missionIcons[kind] or "mission"
end

-- Progresso mostrado de uma missão: valor atual, alvo e texto. As de liberar
-- área mostram a parte que falta: primeiro o nível, depois os Créditos.
local zoneById = {}
for _, zone in ipairs(Config.Zones) do zoneById[zone.Id] = zone end
local function short(n)
	for _, unit in ipairs({ { 1e12, " tri" }, { 1e9, " bi" }, { 1e6, " mi" }, { 1e3, " mil" } }) do
		if n >= unit[1] then return (string.format("%.1f", math.floor(n / unit[1] * 10) / 10):gsub("%.0$", ""):gsub("%.", ",")) .. unit[2] end
	end
	return tostring(math.floor(n))
end
function ArtStyle.missionProgress(mission, s)
	if mission.Kind == "Transmitter" and s.Level < Config.Progression.CaveLevel then
		return s.Level, Config.Progression.CaveLevel, "Nível " .. s.Level .. "/" .. Config.Progression.CaveLevel
	end
	local zone = mission.Kind == "Zone" and zoneById[mission.Target]
	if zone then
		if s.Level < zone.Level then return s.Level, zone.Level, "Nível " .. s.Level .. "/" .. zone.Level end
		return s.Credits, zone.Price, short(math.min(s.Credits, zone.Price)) .. " de " .. short(zone.Price) .. " Cr"
	end
	return s.MissionProgress, mission.Count, math.min(s.MissionProgress, mission.Count) .. "/" .. mission.Count
end

return ArtStyle
