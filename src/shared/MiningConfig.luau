-- Valores do GDD; alcance provisório. Depósitos renovam imediatamente.
return table.freeze({
	Power = 5,
	-- Pets: bônus percentual sobre o poder da ferramenta. Espaços em PetSlots.
	-- Obtidos só em ovos (gacha com Créditos, sem Robux); raridade do GDD.
	-- Pets: o Id é interno e fica gravado no progresso (nunca mudar); Name, Color e
	-- Look são só apresentação. O modelo 3D de cada Look está em client/PetModels.
	Pets = table.freeze({
		table.freeze({ Id = "Lumini", Name = "Gato", Bonus = 0.1, Rarity = "Comum", Color = "#F59B42", Look = "cat" }),
		table.freeze({ Id = "Rokko", Name = "Corgi", Bonus = 0.15, Rarity = "Incomum", Color = "#E0934B", Look = "corgi" }),
		table.freeze({ Id = "Nebbi", Name = "Coelho", Bonus = 0.2, Rarity = "Raro", Color = "#E7C9D8", Look = "bunny" }),
		table.freeze({ Id = "Zapi", Name = "Axolote", Bonus = 0.25, Rarity = "Raro", Color = "#F9A9C4", Look = "axolotl" }),
		table.freeze({ Id = "Glacio", Name = "Panda", Bonus = 0.32, Rarity = "Épico", Color = "#8FBF6A", Look = "panda" }),
		table.freeze({ Id = "Solari", Name = "Unicórnio", Bonus = 0.4, Rarity = "Épico", Color = "#C58BEA", Look = "unicorn" }),
		-- Expansão dos planetas (Planet = planeta de origem; ovos desses pets exigem o planeta liberado).
		table.freeze({ Id = "Pyrra", Name = "Dinossauro", Bonus = 0.5, Rarity = "Raro", Color = "#6CBF5A", Look = "dino", Planet = "Vulkar" }),
		table.freeze({ Id = "Magmor", Name = "Cérbero", Bonus = 0.65, Rarity = "Épico", Color = "#C2412D", Look = "cerberus", Planet = "Vulkar" }),
		table.freeze({ Id = "Fenix", Name = "Fênix", Bonus = 0.85, Rarity = "Lendário", Color = "#F7852A", Look = "phoenix", Planet = "Vulkar" }),
		table.freeze({ Id = "Pinguix", Name = "Pinguim", Bonus = 0.6, Rarity = "Raro", Color = "#4F74A8", Look = "penguin", Planet = "Cryon" }),
		table.freeze({ Id = "Yetin", Name = "Urso-polar", Bonus = 0.8, Rarity = "Épico", Color = "#2F8FA8", Look = "bear", Planet = "Cryon" }),
		table.freeze({ Id = "Aurora", Name = "Raposa Boreal", Bonus = 1.05, Rarity = "Lendário", Color = "#5FC7BC", Look = "fox", Planet = "Cryon" }),
		table.freeze({ Id = "Prismo", Name = "Coruja", Bonus = 0.95, Rarity = "Raro", Color = "#7B56B8", Look = "owl", Planet = "Nebulon" }),
		table.freeze({ Id = "Vazix", Name = "Capivara", Bonus = 1.2, Rarity = "Épico", Color = "#A9754A", Look = "capybara", Planet = "Nebulon" }),
		table.freeze({ Id = "Astralis", Name = "Dragão Galáctico", Bonus = 1.6, Rarity = "Lendário", Color = "#5B3FA8", Look = "dragon", Planet = "Nebulon" }),
		-- Brainrot: bichos originais deste jogo no espírito do meme (nenhum é personagem de terceiros).
		table.freeze({ Id = "Pombolini", Name = "Pombolini Tenisini", Bonus = 1.7, Rarity = "Raro", Color = "#8C93A8", Look = "pigeon", Planet = "Brainrot" }),
		table.freeze({ Id = "Sapoleone", Name = "Sapoleone Torradini", Bonus = 2, Rarity = "Raro", Color = "#6CC24A", Look = "toaster", Planet = "Brainrot" }),
		table.freeze({ Id = "Polvorino", Name = "Polvorino Espaguetini", Bonus = 2.5, Rarity = "Épico", Color = "#E2574C", Look = "octopus", Planet = "Brainrot" }),
		table.freeze({ Id = "Vacalini", Name = "Vacalini Foguetini", Bonus = 3.5, Rarity = "Lendário", Color = "#F2F0EA", Look = "cowrocket", Planet = "Brainrot" }),
		table.freeze({ Id = "SixSeven", Name = "Don Sessentassete", Short = "Don 67", Bonus = 6.7, Rarity = "Secreto", Color = "#FFD21F", Look = "sixseven", Planet = "Brainrot" }),
	}),
	-- Cores de raridade (apresentação).
	Rarities = table.freeze({
		Comum = "#B9C3D6", Incomum = "#2EE59D", Raro = "#22B8FF", ["Épico"] = "#B05CFF", ["Lendário"] = "#FFC531",
		Secreto = "#FF4FA3",
	}),
	-- Ovos do OVNI (gacha). Chances em pontos percentuais; cada ovo soma 100.
	-- Valores são hipótese para testes. As chances são sempre mostradas ao jogador.
	Eggs = table.freeze({
		table.freeze({ Id = "StarEgg", Name = "Ovo Estelar", Price = 75, Color = "#55B5FF",
			Odds = table.freeze({ { "Lumini", 70 }, { "Rokko", 25 }, { "Nebbi", 5 } }) }),
		table.freeze({ Id = "CometEgg", Name = "Ovo Cometa", Price = 600, Color = "#B58CFF",
			Odds = table.freeze({ { "Rokko", 40 }, { "Nebbi", 35 }, { "Zapi", 20 }, { "Glacio", 5 } }) }),
		table.freeze({ Id = "NovaEgg", Name = "Ovo Supernova", Price = 2500, Color = "#FF9A2E",
			Odds = table.freeze({ { "Zapi", 45 }, { "Glacio", 35 }, { "Solari", 20 } }) }),
		-- Ovos dos planetas: Zone = área/planeta que precisa estar liberado para comprar.
		table.freeze({ Id = "MagmaEgg", Name = "Ovo de Magma", Price = 1200000, Color = "#FF6A2A", Zone = "Vulkar",
			Odds = table.freeze({ { "Pyrra", 60 }, { "Magmor", 32 }, { "Fenix", 8 } }) }),
		table.freeze({ Id = "FrostEgg", Name = "Ovo Glacial", Price = 6000000, Color = "#9FE8FF", Zone = "Cryon",
			Odds = table.freeze({ { "Pinguix", 60 }, { "Yetin", 32 }, { "Aurora", 8 } }) }),
		table.freeze({ Id = "PrismEgg", Name = "Ovo Prismático", Price = 30000000, Color = "#FF7BF2", Zone = "Nebulon",
			Odds = table.freeze({ { "Prismo", 60 }, { "Vazix", 32 }, { "Astralis", 8 } }) }),
		table.freeze({ Id = "BrainrotEgg", Name = "Ovo Brainrot", Price = 250000000, Color = "#FF7EB6", Zone = "Brainrot",
			Odds = table.freeze({ { "Pombolini", 45 }, { "Sapoleone", 30 }, { "Polvorino", 17 }, { "Vacalini", 7 }, { "SixSeven", 1 } }) }),
	}),
	-- Primeiro ovo sempre dá este pet (a missão "Amigo alienígena" não depende de sorte).
	FirstEggPet = "Lumini",
	-- Pet repetido devolve esta fração do preço do ovo em Créditos.
	DuplicateRefund = 0.5,
	-- Garantia: depois de (PityOpens - 1) aberturas seguidas do mesmo ovo sem pet
	-- destas raridades, a próxima abertura desse ovo sai com uma delas.
	PityOpens = 10,
	PityRarities = table.freeze({ Raro = true, ["Épico"] = true, ["Lendário"] = true, Secreto = true }),
	-- Abrir vários ovos de uma vez (custa o preço × quantidade, sem desconto).
	MultiOpen = 3,
	-- Progressão do explorador. Níveis 1–5 vêm do GDD; o resto são hipóteses
	-- de balanceamento escolhidas com o usuário para testar (ajustar após testes).
	Progression = table.freeze({
		XpPerOre = 1,
		XpPerSale = 10, -- máximo por venda; limitado à quantidade de minérios vendidos
		LevelXp = table.freeze({ 0, 100, 250, 450, 700 }),
		LevelStepAfter = 300, -- hipótese: XP extra por nível depois do 5
		CaveLevel = 3, -- GDD: nível 3 dá acesso à caverna azul
		LevelRewards = table.freeze({
			[2] = "Minas do Leste disponíveis",
			[3] = "Transmissor da caverna azul",
			[4] = "Segundo espaço de pet",
			[5] = "Abismo do Oeste disponível",
			[8] = "Terceiro espaço de pet e licença para Vulkar",
			[12] = "Licença para Cryon",
			[16] = "Licença para Nebulon",
			[20] = "Licença para Brainrot",
		}),
	}),
	-- Campanha introdutória de ORBI (GDD §10). Recompensas: hipótese modesta.
	Missions = table.freeze({
		table.freeze({ Id = "FirstContact", Title = "Primeiro contato", Kind = "Mine", Target = "Iron", Count = 5,
			Goal = "Minere 5 ferro espacial", Credits = 50, Fragments = 1,
			Orbi = "Olá, explorador! Sou ORBI. Quebre os depósitos de ferro espacial e traga cinco pedras." }),
		table.freeze({ Id = "FirstSale", Title = "Primeira venda", Kind = "Sell", Count = 1,
			Goal = "Venda minérios na Estação ou no posto da mina", Credits = 75, Fragments = 1,
			Orbi = "Ótimo trabalho! Leve sua carga até a Estação de Venda e troque por Créditos." }),
		table.freeze({ Id = "BetterTech", Title = "Tecnologia aprimorada", Kind = "Buy", Count = 1,
			Goal = "Compre uma melhoria na Loja Orion", Credits = 100, Fragments = 1,
			Orbi = "Com Créditos você melhora o equipamento. Visite a Loja Orion e compre sua primeira melhoria." }),
		table.freeze({ Id = "AlienFriend", Title = "Amigo alienígena", Kind = "Pet", Target = "Lumini", Count = 1,
			Goal = "Abra um Ovo Estelar no OVNI e equipe o Gato", Credits = 150, Fragments = 1,
			Orbi = "Tem bicho preso no OVNI de resgate! Abra um Ovo Estelar: na primeira vez sempre nasce um gato." }),
		table.freeze({ Id = "GoldVein", Title = "Veio dourado", Kind = "Gold", Count = 1,
			Goal = "Quebre um depósito dourado", Credits = 150, Fragments = 1,
			Orbi = "Às vezes um depósito volta todo dourado e paga oito vezes mais. O próximo vem assim. Quebre!" }),
		table.freeze({ Id = "EastMines", Title = "Mina nova", Kind = "Zone", Target = "East", Count = 1,
			Goal = "Libere as Minas do Leste", Credits = 150, Fragments = 1,
			Orbi = "Tem prata, ouro e esmeralda a leste. Junte 1.000 Créditos, chegue ao nível 2 e compre a passagem." }),
		table.freeze({ Id = "UnknownSignal", Title = "Sinal desconhecido", Kind = "Transmitter", Count = 1,
			Goal = "Reative o transmissor da caverna azul", Credits = 250, Fragments = 1,
			Orbi = "Um sinal estranho vem da caverna azul. Ao chegar ao nível 3, reative o transmissor lá dentro." }),
		-- Segunda parte da campanha: contratos já ficam abertos em paralelo.
		table.freeze({ Id = "StarFall", Title = "Pedra que cai", Kind = "Meteor", Count = 1,
			Goal = "Ajude a quebrar um meteoro", Credits = 500, Fragments = 2,
			Orbi = "O sinal era um aviso: meteoros! Quando um cair na cratera, corra e bata junto com todo mundo." }),
		table.freeze({ Id = "WestAbyss", Title = "Abismo", Kind = "Zone", Target = "West", Count = 1,
			Goal = "Libere o Abismo do Oeste", Credits = 1500, Fragments = 2,
			Orbi = "O Abismo do Oeste guarda rubi, obsidiana e diamante. Leve uma ferramenta forte." }),
		table.freeze({ Id = "ToVulkar", Title = "Rumo ao fogo", Kind = "Zone", Target = "Vulkar", Count = 1,
			Goal = "Compre a licença de Vulkar", Credits = 200000, Fragments = 3,
			Orbi = "A nave aguenta uma viagem longa. Compre a licença de Vulkar e cuidado com a lava." }),
		table.freeze({ Id = "ToCryon", Title = "Rumo ao gelo", Kind = "Zone", Target = "Cryon", Count = 1,
			Goal = "Compre a licença de Cryon", Credits = 2500000, Fragments = 4,
			Orbi = "Cryon é um lago congelado com minério embaixo. Leve casaco." }),
		table.freeze({ Id = "ToNebulon", Title = "Rumo ao escuro", Kind = "Zone", Target = "Nebulon", Count = 1,
			Goal = "Compre a licença de Nebulon", Credits = 12000000, Fragments = 5,
			Orbi = "Nebulon é o último ponto do mapa oficial. Ninguém da Orion voltou de lá com a mochila vazia." }),
		table.freeze({ Id = "ToBrainrot", Title = "Fora do mapa", Kind = "Zone", Target = "Brainrot", Count = 1,
			Goal = "Compre a licença de Brainrot", Credits = 67000000, Fragments = 6,
			Orbi = "Achei um planeta que não está em nenhum mapa. Tem um pombo de tênis lá. Não me peça para explicar." }),
		table.freeze({ Id = "SixSevenOre", Title = "Seis sete", Kind = "Mine", Target = "SixSevenium", Count = 67,
			Goal = "Minere 67 Sessentassetita", Credits = 670000000, Fragments = 7,
			Orbi = "O minério tem a forma de um 67. Traga 67 deles. Nem eu sei por quê." }),
	}),
	-- Missões inseridas na versão 3 do salvamento (entre a 4ª e o transmissor).
	-- Quem já tinha terminado a campanha antiga continua logo depois do transmissor.
	ContractsAfter = "UnknownSignal", -- contratos abrem depois desta missão
	-- Postos de venda ao lado das minas de Terra Nova: menos caminhada, preço menor
	-- que o da Estação de Venda e maior que o da venda automática. Hipótese.
	SalePost = table.freeze({ Rate = 0.9 }),
	-- Veio dourado: ao quebrar um depósito, o próximo pode vir dourado. Mesma
	-- resistência; quebrá-lo paga na hora ValueFactor × o valor do minério (× bônus
	-- de venda), além do minério. PityOres = máximo de quebras sem dourado. Hipótese.
	GoldVein = table.freeze({ Chance = 0.015, PityOres = 90, ValueFactor = 8, Color = "#FFC93C" }),
	-- Meteoro cooperativo: cai na cratera de cada mundo com jogadores. A vida é em
	-- golpes (não em poder), para iniciante e veterano ajudarem igual. Quem deu
	-- MinHits golpes recebe RewardOres × seu melhor minério viável. Hipótese.
	Meteor = table.freeze({ Name = "Meteoro", Color = "#FF8A3D", FirstDelay = 150, Interval = 330, Warning = 15,
		Duration = 120, Hits = 60, HitsPerExtraPlayer = 40, MaxHits = 400, MinHits = 8,
		RewardOres = 20, Fragments = 1, Xp = 15 }),
	-- Renascimento (pedido do usuário; valores são hipótese para testes).
	-- Reinicia Créditos, carga, ferramentas, mochilas e treino; mantém pets,
	-- nível, XP, missões e Fragmentos. Cada renascimento soma bônus na venda.
	Rebirth = table.freeze({
		BaseCost = 50000, -- custo = BaseCost × (renascimentos + 1)
		SaleBonus = 0.25, -- +25% de Créditos por venda, por renascimento
	}),
	-- Prêmio diário (calendário de 7 dias, dia UTC). Créditos × bônus de venda do
	-- jogador, para continuar relevante após renascer. Hipótese para testes.
	DailyRewards = table.freeze({
		table.freeze({ Credits = 100, Fragments = 0 }),
		table.freeze({ Credits = 200, Fragments = 0 }),
		table.freeze({ Credits = 300, Fragments = 1 }),
		table.freeze({ Credits = 500, Fragments = 0 }),
		table.freeze({ Credits = 800, Fragments = 0 }),
		table.freeze({ Credits = 1200, Fragments = 0 }),
		table.freeze({ Credits = 2000, Fragments = 2 }),
	}),
	-- Venda automática ao encher a mochila: liberada no nível indicado e com
	-- valor reduzido, para a Estação de Venda continuar valendo mais. Hipótese.
	AutoSell = table.freeze({ Level = 5, Rate = 0.8 }),
	-- Contratos da Orion: missões repetíveis depois da campanha de ORBI. Hipótese.
	Contracts = table.freeze({
		Slots = 3,
		MineCount = 20, -- quantidade do minério pedido
		MineMaxHits = 6, -- só pede minérios que quebram em até 6 golpes com o poder atual
		MineRewardFactor = 1, -- Créditos = valor de venda do lote × fator
		EarnBackpacks = 2, -- meta de Créditos = 2 mochilas cheias do melhor minério viável
		EarnRewardFactor = 0.25,
		HatchCount = 2,
		HatchFragments = 2,
	}),
	-- Loja de Fragmentos Estelares: melhorias permanentes (não se perdem ao
	-- renascer). Costs = preço em Fragmentos de cada nível. Hipótese para testes.
	Perks = table.freeze({
		table.freeze({ Id = "Capacity", Name = "Bolsos Dimensionais", Effect = "de carga na mochila", Short = "carga",
			PerLevel = 0.1, Costs = table.freeze({ 3, 5, 8, 12, 17 }), Color = "#22E1FF", Icon = "pack" }),
		table.freeze({ Id = "Sale", Name = "Contrato Premium", Effect = "de Créditos nas vendas", Short = "vendas",
			PerLevel = 0.05, Costs = table.freeze({ 3, 5, 8, 12, 17 }), Color = "#FFC531", Icon = "coin" }),
		table.freeze({ Id = "Power", Name = "Núcleo Estelar", Effect = "de poder de mineração", Short = "poder",
			PerLevel = 0.05, Costs = table.freeze({ 3, 5, 8, 12, 17 }), Color = "#A65BFF", Icon = "bolt" }),
	}),
	-- Preferências do jogador que o servidor aceita salvar (só booleanos).
	ClientSettings = table.freeze({
		"GalaxyReduceMotion", "GalaxyMute", "GalaxyHideDamage", "GalaxyHideOrePlates",
		"GalaxyHideDust", "GalaxyHideGuide", "GalaxyLowGraphics", "GalaxyHideTrail",
	}),
	-- Espaços de pet equipados: 1 no início e mais por nível de explorador
	-- (GDD: segundo espaço no nível 4). O passe "Espaços de Pet" soma PassBonus.
	-- Os bônus de poder dos pets equipados são somados e limitados a BonusCap (+1.300%).
	PetSlots = table.freeze({
		Base = 1,
		ByLevel = table.freeze({ { Level = 4, Slots = 2 }, { Level = 8, Slots = 3 } }),
		-- +100% no GDD original; +500% com Nebulon; +1.300% com os pets de Brainrot
		-- (cabem os três melhores: 6,7 + 3,5 + 2,5).
		BonusCap = 13,
	}),
	-- Áreas de mineração. Ores = minérios que só podem ser extraídos com a área
	-- liberada (validado no servidor). Price em Créditos, Level = nível mínimo,
	-- Requires = área anterior. Bounds/Exit em studs (X, Z) para as barreiras e
	-- para devolver quem entrar sem permissão. Áreas liberadas não se perdem ao renascer.
	Zones = table.freeze({
		table.freeze({ Id = "Starter", Name = "Campo Inicial", Color = "#22E1FF", Price = 0, Level = 1,
			Ores = table.freeze({ "Iron", "Copper", "Crystal" }),
			Description = "Ferro, cobre e cristal azul. Livre desde o início." }),
		table.freeze({ Id = "East", Name = "Minas do Leste", Color = "#FFC531", Price = 1000, Level = 2, Requires = "Starter",
			Ores = table.freeze({ "Silver", "Gold", "Emerald" }),
			Center = table.freeze({ 105, -134 }), Size = table.freeze({ 42, 32 }), Exit = table.freeze({ 70, -134 }),
			Description = "Prata cósmica, ouro estelar e esmeralda alienígena." }),
		table.freeze({ Id = "West", Name = "Abismo do Oeste", Color = "#FF4D8D", Price = 15000, Level = 5, Requires = "East",
			Ores = table.freeze({ "Ruby", "Obsidian", "Diamond" }),
			Center = table.freeze({ -105, -134 }), Size = table.freeze({ 42, 32 }), Exit = table.freeze({ -70, -134 }),
			Description = "Rubi solar, obsidiana negra e diamante galáctico." }),
		-- Planetas: cada um é uma área liberada no Hangar (mesma validação de nível,
		-- preço e área anterior). Center/Size = ilha inteira; quem estiver lá sem a
		-- licença volta para Terra Nova (Exit). NoWalls: sem paredes de barreira.
		table.freeze({ Id = "Vulkar", Name = "Vulkar", Planet = "Vulkar", Color = "#FF6A2A", Price = 2000000, Level = 8,
			Requires = "West", NoWalls = true,
			Ores = table.freeze({ "Emberite", "Magmite", "Pyronium" }),
			Center = table.freeze({ 2400, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta vulcânico: brasa vulcânica, magmita e pirônio." }),
		table.freeze({ Id = "Cryon", Name = "Cryon", Planet = "Cryon", Color = "#4FC3FF", Price = 25000000, Level = 12,
			Requires = "Vulkar", NoWalls = true,
			Ores = table.freeze({ "Frostite", "Cryolite", "Aurorium" }),
			Center = table.freeze({ 4800, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta congelado: gelita, criolita e aurório." }),
		table.freeze({ Id = "Nebulon", Name = "Nebulon", Planet = "Nebulon", Color = "#C04BFF", Price = 120000000, Level = 16,
			Requires = "Cryon", NoWalls = true,
			Ores = table.freeze({ "Prismite", "Voidstone", "Asterite" }),
			Center = table.freeze({ 7200, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta misterioso: prismita, pedra do vazio e asterita." }),
		table.freeze({ Id = "Brainrot", Name = "Brainrot", Planet = "Brainrot", Color = "#FF7EB6", Price = 670000000, Level = 20,
			Requires = "Nebulon", NoWalls = true,
			Ores = table.freeze({ "Bananite", "Auralite", "SixSevenium" }),
			Center = table.freeze({ 9600, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "O último planeta: bananita, auralita e sessentassetita." }),
	}),
	-- Planetas da galáxia de Asterion (apresentação e viagem). Origin = centro da
	-- ilha em studs (X, Z); Workspace.Planets.<Id> contém o cenário (ver
	-- docs/EXPANSAO-PLANETAS.md). Zone = área que dá a licença (nil = sempre liberado).
	Planets = table.freeze({
		table.freeze({ Id = "TerraNova", Name = "Terra Nova", Subtitle = "Planeta inicial", Color = "#3CF0B0",
			Origin = table.freeze({ 0, 0 }) }),
		table.freeze({ Id = "Vulkar", Name = "Vulkar", Subtitle = "Planeta vulcânico", Color = "#FF6A2A", Zone = "Vulkar",
			Origin = table.freeze({ 2400, 0 }) }),
		table.freeze({ Id = "Cryon", Name = "Cryon", Subtitle = "Planeta congelado", Color = "#4FC3FF", Zone = "Cryon",
			Origin = table.freeze({ 4800, 0 }) }),
		table.freeze({ Id = "Nebulon", Name = "Nebulon", Subtitle = "Planeta misterioso", Color = "#C04BFF", Zone = "Nebulon",
			Origin = table.freeze({ 7200, 0 }) }),
		table.freeze({ Id = "Brainrot", Name = "Brainrot", Subtitle = "Planeta sem explicação", Color = "#FF7EB6", Zone = "Brainrot",
			Origin = table.freeze({ 9600, 0 }) }),
	}),
	TravelCooldown = 3, -- segundos entre viagens (validado no servidor)
	HitInterval = 0.2,
	TrainingClicksPerPoint = 10,
	-- O limite de poder de treino vem da Mochila de Poeira Cósmica equipada (PowerCap).
	Reach = 18,
	BackpackCapacity = 20,
	StartingBackpack = "Dust01",
	-- 20 Mochilas de Poeira Cósmica da Terra Nova, em ordem de progressão.
	Backpacks = table.freeze({
		table.freeze({ Id = "Dust01", Name = "Poeira Cinzenta", Capacity = 20, PowerCap = 3, Price = 0, Color = "#9AA3B5" }),
		table.freeze({ Id = "Dust02", Name = "Poeira Lunar", Capacity = 50, PowerCap = 5, Price = 150, Color = "#B9C7E0" }),
		table.freeze({ Id = "Dust03", Name = "Poeira Ferrosa", Capacity = 80, PowerCap = 8, Price = 400, Color = "#C9D4E8" }),
		table.freeze({ Id = "Dust04", Name = "Poeira Cúprica", Capacity = 120, PowerCap = 11, Price = 900, Color = "#FF9A52" }),
		table.freeze({ Id = "Dust05", Name = "Poeira Azulada", Capacity = 170, PowerCap = 15, Price = 1800, Color = "#3FA9FF" }),
		table.freeze({ Id = "Dust06", Name = "Poeira de Cometa", Capacity = 230, PowerCap = 19, Price = 3200, Color = "#5CE1E6" }),
		table.freeze({ Id = "Dust07", Name = "Poeira Estelar", Capacity = 300, PowerCap = 24, Price = 5500, Color = "#7C5CFF" }),
		table.freeze({ Id = "Dust08", Name = "Poeira Solar", Capacity = 380, PowerCap = 30, Price = 9000, Color = "#FFCA3A" }),
		table.freeze({ Id = "Dust09", Name = "Poeira Nebulosa", Capacity = 470, PowerCap = 36, Price = 14000, Color = "#FF6FB5" }),
		table.freeze({ Id = "Dust10", Name = "Poeira Aurora", Capacity = 580, PowerCap = 43, Price = 21000, Color = "#36D985" }),
		table.freeze({ Id = "Dust11", Name = "Poeira Quasar", Capacity = 700, PowerCap = 51, Price = 31000, Color = "#B05CFF" }),
		table.freeze({ Id = "Dust12", Name = "Poeira Pulsar", Capacity = 840, PowerCap = 60, Price = 45000, Color = "#00D8FF" }),
		table.freeze({ Id = "Dust13", Name = "Poeira Galáctica", Capacity = 1000, PowerCap = 70, Price = 65000, Color = "#5C7CFF" }),
		table.freeze({ Id = "Dust14", Name = "Poeira Vórtice", Capacity = 1200, PowerCap = 81, Price = 95000, Color = "#9B30FF" }),
		table.freeze({ Id = "Dust15", Name = "Poeira Cósmica", Capacity = 1450, PowerCap = 93, Price = 140000, Color = "#FF3D81" }),
		table.freeze({ Id = "Dust16", Name = "Poeira Antimatéria", Capacity = 1750, PowerCap = 106, Price = 200000, Color = "#FF5252" }),
		table.freeze({ Id = "Dust17", Name = "Poeira Supernova", Capacity = 2100, PowerCap = 120, Price = 290000, Color = "#FF8A1F" }),
		table.freeze({ Id = "Dust18", Name = "Poeira Buraco Negro", Capacity = 2500, PowerCap = 135, Price = 420000, Color = "#4A4A6A" }),
		table.freeze({ Id = "Dust19", Name = "Poeira Eterna", Capacity = 3000, PowerCap = 151, Price = 600000, Color = "#FFE066" }),
		table.freeze({ Id = "Dust20", Name = "Poeira de Asterion", Capacity = 3600, PowerCap = 168, Price = 850000, Color = "#FFFFFF" }),
		-- Planetas (Planet = tema visual; compradas na Loja Orion ou nos terminais de loja dos planetas).
		table.freeze({ Id = "Dust21", Name = "Poeira de Cinzas", Capacity = 4300, PowerCap = 185, Price = 4500000, Color = "#FF6A2A", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust22", Name = "Poeira de Lava", Capacity = 5100, PowerCap = 203, Price = 7500000, Color = "#FF3B1F", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust23", Name = "Poeira Ígnea", Capacity = 6000, PowerCap = 222, Price = 12000000, Color = "#FFD23F", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust24", Name = "Poeira de Geada", Capacity = 7000, PowerCap = 242, Price = 27000000, Color = "#9FE8FF", Planet = "Cryon" }),
		table.freeze({ Id = "Dust25", Name = "Poeira Glacial", Capacity = 8200, PowerCap = 263, Price = 38000000, Color = "#4FC3FF", Planet = "Cryon" }),
		table.freeze({ Id = "Dust26", Name = "Poeira Boreal", Capacity = 9600, PowerCap = 285, Price = 55000000, Color = "#7CFFCB", Planet = "Cryon" }),
		table.freeze({ Id = "Dust27", Name = "Poeira Prismática", Capacity = 11200, PowerCap = 308, Price = 130000000, Color = "#FF7BF2", Planet = "Nebulon" }),
		table.freeze({ Id = "Dust28", Name = "Poeira do Vazio", Capacity = 13000, PowerCap = 332, Price = 180000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		table.freeze({ Id = "Dust29", Name = "Poeira de Asterita", Capacity = 15000, PowerCap = 357, Price = 250000000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Brainrot: Look = modelo próprio em client/BrainrotModels.
		table.freeze({ Id = "Dust30", Name = "Poeira Pombolini", Capacity = 19000, PowerCap = 385, Price = 800000000, Color = "#8C93A8", Planet = "Brainrot", Look = "pigeon" }),
		table.freeze({ Id = "Dust31", Name = "Poeira Sapoleone", Capacity = 26000, PowerCap = 420, Price = 1900000000, Color = "#6CC24A", Planet = "Brainrot", Look = "toaster" }),
		table.freeze({ Id = "Dust32", Name = "Poeira Espaguetini", Capacity = 38000, PowerCap = 470, Price = 4500000000, Color = "#E2574C", Planet = "Brainrot", Look = "octopus" }),
		table.freeze({ Id = "Dust33", Name = "Poeira 67", Capacity = 67000, PowerCap = 670, Price = 15000000000, Color = "#FFD21F", Planet = "Brainrot", Look = "sixseven" }),
	}),
	Upgrades = table.freeze({
		TitaniumDrill = table.freeze({ Name = "Broca de Titânio", Kind = "Tool", Power = 12, Price = 250, Color = "#00D8FF" }),
		Tool01 = table.freeze({ Name = "Broca de Cobalto", Kind = "Tool", Power = 20, Price = 500, Color = "#B07A4A" }),
		Tool02 = table.freeze({ Name = "Pico de Prata", Kind = "Tool", Power = 32, Price = 900, Color = "#C9D4E8" }),
		Tool03 = table.freeze({ Name = "Broca de Cristal", Kind = "Tool", Power = 50, Price = 1500, Color = "#5CE1E6" }),
		Tool04 = table.freeze({ Name = "Martelo Sônico", Kind = "Tool", Power = 75, Price = 2500, Color = "#7C9CFF" }),
		Tool05 = table.freeze({ Name = "Laser de Mineração", Kind = "Tool", Power = 110, Price = 4000, Color = "#FF5252" }),
		Tool06 = table.freeze({ Name = "Perfurador Térmico", Kind = "Tool", Power = 160, Price = 6500, Color = "#FF8A1F" }),
		Tool07 = table.freeze({ Name = "Broca de Plasma", Kind = "Tool", Power = 230, Price = 10000, Color = "#FF6FB5" }),
		Tool08 = table.freeze({ Name = "Pulso Gravitacional", Kind = "Tool", Power = 320, Price = 15000, Color = "#7C5CFF" }),
		Tool09 = table.freeze({ Name = "Extrator de Nêutrons", Kind = "Tool", Power = 440, Price = 23000, Color = "#36D985" }),
		Tool10 = table.freeze({ Name = "Lança de Quasar", Kind = "Tool", Power = 600, Price = 35000, Color = "#00D8FF" }),
		Tool11 = table.freeze({ Name = "Cortador de Antimatéria", Kind = "Tool", Power = 800, Price = 52000, Color = "#B05CFF" }),
		Tool12 = table.freeze({ Name = "Broca Estelar", Kind = "Tool", Power = 1050, Price = 78000, Color = "#FFCA3A" }),
		Tool13 = table.freeze({ Name = "Desintegrador Iônico", Kind = "Tool", Power = 1350, Price = 115000, Color = "#5C7CFF" }),
		Tool14 = table.freeze({ Name = "Martelo de Pulsar", Kind = "Tool", Power = 1700, Price = 170000, Color = "#FF3D81" }),
		Tool15 = table.freeze({ Name = "Lâmina de Nebulosa", Kind = "Tool", Power = 2100, Price = 250000, Color = "#9B30FF" }),
		Tool16 = table.freeze({ Name = "Broca de Supernova", Kind = "Tool", Power = 2600, Price = 370000, Color = "#FF7A2F" }),
		Tool17 = table.freeze({ Name = "Colapsador Dimensional", Kind = "Tool", Power = 3200, Price = 550000, Color = "#4A4A6A" }),
		Tool18 = table.freeze({ Name = "Extrator Buraco Negro", Kind = "Tool", Power = 4000, Price = 800000, Color = "#2B2B3F" }),
		Tool19 = table.freeze({ Name = "Broca de Asterion", Kind = "Tool", Power = 5000, Price = 1200000, Color = "#FFE066" }),
		-- Planetas (Planet = tema visual da ferramenta).
		Tool20 = table.freeze({ Name = "Perfurador Vulcânico", Kind = "Tool", Power = 7000, Price = 6000000, Color = "#FF6A2A", Planet = "Vulkar" }),
		Tool21 = table.freeze({ Name = "Martelo de Magma", Kind = "Tool", Power = 10000, Price = 9500000, Color = "#FF3B1F", Planet = "Vulkar" }),
		Tool22 = table.freeze({ Name = "Lança Piroclástica", Kind = "Tool", Power = 14000, Price = 15000000, Color = "#FFD23F", Planet = "Vulkar" }),
		Tool23 = table.freeze({ Name = "Broca Criogênica", Kind = "Tool", Power = 20000, Price = 33000000, Color = "#9FE8FF", Planet = "Cryon" }),
		Tool24 = table.freeze({ Name = "Pico de Gelo Eterno", Kind = "Tool", Power = 28000, Price = 46000000, Color = "#4FC3FF", Planet = "Cryon" }),
		Tool25 = table.freeze({ Name = "Emissor Boreal", Kind = "Tool", Power = 40000, Price = 65000000, Color = "#7CFFCB", Planet = "Cryon" }),
		Tool26 = table.freeze({ Name = "Cortador Prismático", Kind = "Tool", Power = 55000, Price = 160000000, Color = "#FF7BF2", Planet = "Nebulon" }),
		Tool27 = table.freeze({ Name = "Martelo do Vazio", Kind = "Tool", Power = 80000, Price = 220000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		Tool28 = table.freeze({ Name = "Emissor de Asterita", Kind = "Tool", Power = 115000, Price = 300000000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Brainrot: Look = modelo próprio em client/BrainrotModels.
		Tool29 = table.freeze({ Name = "Martelo Sapoleone", Kind = "Tool", Power = 260000, Price = 1200000000, Color = "#6CC24A", Planet = "Brainrot", Look = "toaster" }),
		Tool30 = table.freeze({ Name = "Broca Espaguetini", Kind = "Tool", Power = 670000, Price = 2700000000, Color = "#E2574C", Planet = "Brainrot", Look = "octopus" }),
		Tool31 = table.freeze({ Name = "Emissor Vacalini", Kind = "Tool", Power = 2000000, Price = 6700000000, Color = "#F2F0EA", Planet = "Brainrot", Look = "cowrocket" }),
		Tool32 = table.freeze({ Name = "Picareta 67", Kind = "Tool", Power = 6700000, Price = 20000000000, Color = "#FFD21F", Planet = "Brainrot", Look = "sixseven" }),
	}),
	-- Color é só apresentação (HUD e brilho no mundo); não afeta regras.
	Ores = table.freeze({
		Iron = table.freeze({ Name = "Ferro espacial", Resistance = 10, Weight = 1, Value = 5, Color = "#BED7FF" }),
		Copper = table.freeze({ Name = "Cobre lunar", Resistance = 25, Weight = 2, Value = 12, Color = "#FF9650" }),
		Crystal = table.freeze({ Name = "Cristal azul", Resistance = 60, Weight = 3, Value = 30, Color = "#3CAAFF" }),
		Silver = table.freeze({ Name = "Prata cósmica", Resistance = 120, Weight = 4, Value = 60, Color = "#D2DEF2" }),
		Gold = table.freeze({ Name = "Ouro estelar", Resistance = 250, Weight = 5, Value = 120, Color = "#FFC832" }),
		Emerald = table.freeze({ Name = "Esmeralda alienígena", Resistance = 500, Weight = 6, Value = 250, Color = "#28F082" }),
		Ruby = table.freeze({ Name = "Rubi solar", Resistance = 1000, Weight = 8, Value = 500, Color = "#FF2D4B" }),
		Obsidian = table.freeze({ Name = "Obsidiana negra", Resistance = 2000, Weight = 10, Value = 1000, Color = "#7332CD" }),
		Diamond = table.freeze({ Name = "Diamante galáctico", Resistance = 4000, Weight = 12, Value = 2200, Color = "#B4F0FF" }),
		-- Vulkar
		Emberite = table.freeze({ Name = "Brasa vulcânica", Resistance = 30000, Weight = 14, Value = 16500, Color = "#FF6A2A", Planet = "Vulkar" }),
		Magmite = table.freeze({ Name = "Magmita", Resistance = 60000, Weight = 16, Value = 35000, Color = "#FF3B1F", Planet = "Vulkar" }),
		Pyronium = table.freeze({ Name = "Pirônio", Resistance = 110000, Weight = 18, Value = 72000, Color = "#FFD23F", Planet = "Vulkar" }),
		-- Cryon
		Frostite = table.freeze({ Name = "Gelita", Resistance = 180000, Weight = 20, Value = 115000, Color = "#9FE8FF", Planet = "Cryon" }),
		Cryolite = table.freeze({ Name = "Criolita", Resistance = 320000, Weight = 22, Value = 210000, Color = "#4FC3FF", Planet = "Cryon" }),
		Aurorium = table.freeze({ Name = "Aurório", Resistance = 550000, Weight = 25, Value = 370000, Color = "#7CFFCB", Planet = "Cryon" }),
		-- Nebulon
		Prismite = table.freeze({ Name = "Prismita", Resistance = 850000, Weight = 28, Value = 590000, Color = "#FF7BF2", Planet = "Nebulon" }),
		Voidstone = table.freeze({ Name = "Pedra do vazio", Resistance = 1400000, Weight = 32, Value = 1000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		Asterite = table.freeze({ Name = "Asterita", Resistance = 2300000, Weight = 36, Value = 1800000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Brainrot: exagerados de propósito (último planeta).
		Bananite = table.freeze({ Name = "Bananita", Resistance = 3500000, Weight = 40, Value = 4500000, Color = "#FFD83D", Planet = "Brainrot" }),
		Auralite = table.freeze({ Name = "Auralita", Resistance = 15000000, Weight = 50, Value = 18000000, Color = "#B46CFF", Planet = "Brainrot" }),
		SixSevenium = table.freeze({ Name = "Sessentassetita", Resistance = 67000000, Weight = 67, Value = 67000000, Color = "#FF7EB6", Planet = "Brainrot" }),
	}),
})
