-- Valores do GDD; alcance provisório. Depósitos renovam imediatamente.
return table.freeze({
	Power = 5,
	-- Pets: bônus percentual sobre o poder da ferramenta. Espaços em PetSlots.
	-- Obtidos só em ovos (gacha com Créditos, sem Robux); raridade do GDD.
	Pets = table.freeze({
		table.freeze({ Id = "Lumini", Name = "Lumini", Bonus = 0.1, Rarity = "Comum", Color = "#55B5FF", Look = "blob" }),
		table.freeze({ Id = "Rokko", Name = "Rokko", Bonus = 0.15, Rarity = "Incomum", Color = "#9A7B5A", Look = "rock" }),
		table.freeze({ Id = "Nebbi", Name = "Nebbi", Bonus = 0.2, Rarity = "Raro", Color = "#B58CFF", Look = "cloud" }),
		table.freeze({ Id = "Zapi", Name = "Zapi", Bonus = 0.25, Rarity = "Raro", Color = "#FFE23D", Look = "bolt" }),
		table.freeze({ Id = "Glacio", Name = "Glacio", Bonus = 0.32, Rarity = "Épico", Color = "#8FE8FF", Look = "ice" }),
		table.freeze({ Id = "Solari", Name = "Solari", Bonus = 0.4, Rarity = "Épico", Color = "#FF9A2E", Look = "sun" }),
	}),
	-- Cores de raridade (apresentação).
	Rarities = table.freeze({
		Comum = "#B9C3D6", Incomum = "#2EE59D", Raro = "#22B8FF", ["Épico"] = "#B05CFF",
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
	}),
	-- Primeiro ovo sempre dá este pet (a missão "Amigo alienígena" não depende de sorte).
	FirstEggPet = "Lumini",
	-- Pet repetido devolve esta fração do preço do ovo em Créditos.
	DuplicateRefund = 0.5,
	-- Garantia: depois de (PityOpens - 1) aberturas seguidas do mesmo ovo sem pet
	-- destas raridades, a próxima abertura desse ovo sai com uma delas.
	PityOpens = 10,
	PityRarities = table.freeze({ Raro = true, ["Épico"] = true }),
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
			[3] = "Acesso à caverna azul",
			[4] = "Segundo espaço de pet",
			[5] = "Missão do transmissor e Abismo do Oeste",
			[8] = "Terceiro espaço de pet",
		}),
	}),
	-- Campanha introdutória de ORBI (GDD §10). Recompensas: hipótese modesta.
	Missions = table.freeze({
		table.freeze({ Id = "FirstContact", Title = "Primeiro contato", Kind = "Mine", Target = "Iron", Count = 5,
			Goal = "Minere 5 ferro espacial", Credits = 50, Fragments = 1,
			Orbi = "Olá, explorador! Sou ORBI. Clique nos depósitos de ferro espacial e extraia cinco unidades." }),
		table.freeze({ Id = "FirstSale", Title = "Primeira venda", Kind = "Sell", Count = 1,
			Goal = "Venda minérios na Estação de Venda", Credits = 75, Fragments = 1,
			Orbi = "Ótimo trabalho! Leve sua carga até a Estação de Venda e troque por Créditos." }),
		table.freeze({ Id = "BetterTech", Title = "Tecnologia aprimorada", Kind = "Buy", Count = 1,
			Goal = "Compre uma melhoria na Loja Orion", Credits = 100, Fragments = 1,
			Orbi = "Com Créditos você melhora o equipamento. Visite a Loja Orion e compre sua primeira melhoria." }),
		table.freeze({ Id = "AlienFriend", Title = "Amigo alienígena", Kind = "Pet", Target = "Lumini", Count = 1,
			Goal = "Abra um Ovo Estelar no OVNI e equipe Lumini", Credits = 150, Fragments = 1,
			Orbi = "Detectei ovos alienígenas no OVNI! Abra um Ovo Estelar: dele sempre nasce Lumini na primeira vez." }),
		table.freeze({ Id = "UnknownSignal", Title = "Sinal desconhecido", Kind = "Transmitter", Count = 1,
			Goal = "Reative o transmissor da caverna azul", Credits = 250, Fragments = 1,
			Orbi = "Um sinal estranho vem da caverna azul. Ao chegar ao nível 3, reative o transmissor lá dentro." }),
	}),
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
	-- Os bônus de poder dos pets equipados são somados e limitados a BonusCap (+100%, GDD).
	PetSlots = table.freeze({
		Base = 1,
		ByLevel = table.freeze({ { Level = 4, Slots = 2 }, { Level = 8, Slots = 3 } }),
		BonusCap = 1,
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
	}),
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
	}),
})
