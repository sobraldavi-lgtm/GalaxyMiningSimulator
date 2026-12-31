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
		Planet = upgrade.Planet, -- nil em Terra Nova; nos planetas dá o tema visual
		Look = upgrade.Look, -- modelo próprio (CharacterModels)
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
	-- Mundos divertidos: comida, banho e material escolar, todos com cara.
	Queijita = { Kit = "cheese", Icon = "cheeseOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Ketchupita = { Kit = "ketchup", Icon = "ketchupOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Baconio = { Kit = "bacon", Icon = "baconOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	Sabonita = { Kit = "soap", Icon = "soapOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Espumita = { Kit = "suds", Icon = "sudsOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Patolita = { Kit = "ducky", Icon = "duckOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	Borrachita = { Kit = "eraser", Icon = "eraserOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Gizita = { Kit = "chalk", Icon = "chalkOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Notadez = { Kit = "grade", Icon = "gradeOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	-- Pixelônia, Pijâmia e Festolândia: fichas, travesseiros e brigadeiro.
	Moedita = { Kit = "token", Icon = "tokenOre", Material = Enum.Material.Metal, Center = true },
	Pixelita = { Kit = "pixels", Icon = "pixelOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Vidaextrita = { Kit = "extralife", Icon = "lifeOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	Travesseirita = { Kit = "pillows", Icon = "pillowOre", Material = Enum.Material.Fabric, Center = true },
	Cobertita = { Kit = "blanket", Icon = "blanketOre", Material = Enum.Material.Fabric, Center = true },
	Sonhonita = { Kit = "dream", Icon = "dreamOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	Confetita = { Kit = "confetti", Icon = "confettiOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Balonita = { Kit = "balloons", Icon = "balloonOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Brigadeirita = { Kit = "brigadeiro", Icon = "brigadeiroOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
	-- Brainrot: cacho de bananas de olhos arregalados, cristal com aura e o 67.
	-- Center = o kit desenha também o centro do depósito.
	Bananite = { Kit = "banana", Icon = "bananaOre", Material = Enum.Material.SmoothPlastic, Center = true },
	Auralite = { Kit = "auraglow", Icon = "auraOre", Material = Enum.Material.Glass, Center = true, Sparkle = true },
	SixSevenium = { Kit = "sixseven", Icon = "sixSevenOre", Material = Enum.Material.SmoothPlastic, Center = true, Sparkle = true },
})

-- Planetas: cor e ícone (ícones desenhados em VisualTheme.illustration).
ArtStyle.PlanetIcon = table.freeze({
	TerraNova = "planetTerra", Vulkar = "planetVulkar", Cryon = "planetCryon", Nebulon = "planetNebulon",
	Lanchonia = "planetLanchonia", Banhonia = "planetBanhonia", Recreio = "planetRecreio",
	Pixelonia = "planetPixelonia", Pijamia = "planetPijamia", Festolandia = "planetFestolandia", Brainrot = "planetBrainrot",
})
local planetById = {}
for _, planet in ipairs(Config.Planets) do planetById[planet.Id] = planet end
function ArtStyle.planet(id: string?)
	return id and planetById[id] or nil
end
-- Listas divididas por mundo: para cada planeta (na ordem da campanha) as entradas
-- dele. O planeta onde o jogador está vem primeiro quando `here` é passado.
function ArtStyle.byWorld(list, planetOf, here: string?)
	local sections = {}
	for index, planet in ipairs(Config.Planets) do
		local section = { planet = planet, order = planet.Id == here and 0 or index, here = planet.Id == here, list = {} }
		for _, entry in ipairs(list) do
			if (planetOf(entry) or "TerraNova") == planet.Id then table.insert(section.list, entry) end
		end
		if #section.list > 0 then table.insert(sections, section) end
	end
	table.sort(sections, function(a, b) return a.order < b.order end)
	return sections
end
local orePlanet = {}
for _, zone in ipairs(Config.Zones) do
	for _, ore in ipairs(zone.Ores) do orePlanet[ore] = zone.Planet end
end
function ArtStyle.orePlanet(oreId: string): string?
	return orePlanet[oreId]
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
	local text = string.format("%.0f", math.floor(n))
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
	Gold = "gem", Zone = "pin", Meteor = "meteor", Crack = "crack", Guardian = "crown", Hatch = "egg", Fuse = "fusion", Reinforce = "pickaxe", PitDepth = "pit", Pot = "pot", Sky = "sky", Expedition = "map" }
function ArtStyle.missionIcon(kind: string?): string
	return kind and missionIcons[kind] or "mission"
end

-- Progresso mostrado de uma missão: valor atual, alvo e texto. As de liberar
-- área mostram a parte que falta: primeiro o nível, depois os Créditos.
local zoneById = {}
for _, zone in ipairs(Config.Zones) do zoneById[zone.Id] = zone end
local function short(n)
	for _, unit in ipairs({ { 1e15, " qua" }, { 1e12, " tri" }, { 1e9, " bi" }, { 1e6, " mi" }, { 1e3, " mil" } }) do
		if n >= unit[1] then return (string.format("%.1f", math.floor(n / unit[1] * 10) / 10):gsub("%.0$", ""):gsub("%.", ",")) .. unit[2] end
	end
	return tostring(math.floor(n))
end
-- Guardião que ainda tranca a licença desta área (nil se não há ou já foi vencido).
local guardianById = {}
for _, guardian in ipairs(Config.Guardians) do guardianById[guardian.Id] = guardian end
function ArtStyle.guardian(id) return guardianById[id] end
function ArtStyle.guardianInTheWay(zone, s)
	if not zone.Guardian or (s and s.Relics and s.Relics[zone.Guardian]) then return nil end
	return guardianById[zone.Guardian]
end

-- Andar do Buraco Sem Fundo que ainda tranca a licença desta área (nil se já chegou lá).
function ArtStyle.depthInTheWay(zone, s)
	if not zone.Depth or (s and (s.PitBest or 0) >= zone.Depth) then return nil end
	return zone.Depth
end

-- Mundo em que um minério nasce, pelo nome.
function ArtStyle.oreWorld(oreType): string
	local ore = Config.Ores[oreType]
	for _, planet in ipairs(Config.Planets) do if ore and planet.Id == (ore.Planet or "TerraNova") then return planet.Name end end
	return "Terra Nova"
end

-- Pedido aberto da Vó: ingrediente, quanto já tem e segundos até ela ligar (0 = pode trazer).
function ArtStyle.potRequest(s)
	local pot = s and s.Pot
	local item = pot and pot.Open and Config.Pot.Items[pot.Done + 1]
	if not item then return nil end
	return item, pot.Progress, pot.Wait
end

function ArtStyle.missionProgress(mission, s)
	if mission.Kind == "Transmitter" and s.Level < Config.Progression.CaveLevel then
		return s.Level, Config.Progression.CaveLevel, "Nível " .. s.Level .. "/" .. Config.Progression.CaveLevel
	end
	local zone = mission.Kind == "Zone" and zoneById[mission.Target]
	if zone then
		if s.Level < zone.Level then return s.Level, zone.Level, "Nível " .. s.Level .. "/" .. zone.Level end
		if ArtStyle.guardianInTheWay(zone, s) then return 0, 1, "Falta o guardião" end
		local depth = ArtStyle.depthInTheWay(zone, s)
		if depth then return s.PitBest or 0, depth, "Andar " .. (s.PitBest or 0) .. "/" .. depth end
		return s.Credits, zone.Price, short(math.min(s.Credits, zone.Price)) .. " de " .. short(zone.Price) .. " Cr"
	end
	if mission.Kind == "PitDepth" then
		local best = math.min(s.PitBest or 0, mission.Count)
		return best, mission.Count, "Andar " .. best .. "/" .. mission.Count
	end
	if mission.Kind == "Fuse" then
		-- Quantos repetidos já tem o pet mais perto da fusão.
		local best, need = 0, Config.PetFusion.Copies
		for _, copies in pairs(s.PetCopies or {}) do best = math.max(best, math.min(copies, need)) end
		return best, need, best == need and "Pronto para fundir" or "Repetidos " .. best .. "/" .. need
	end
	if mission.Kind == "Pot" then
		local done = math.min(s.Pot and s.Pot.Done or 0, mission.Count)
		return done, mission.Count, "Panela " .. done .. "/" .. mission.Count
	end
	return s.MissionProgress, mission.Count, math.min(s.MissionProgress, mission.Count) .. "/" .. mission.Count
end

return ArtStyle
