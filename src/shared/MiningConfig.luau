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
		-- Lanchônia: a lanchonete que virou planeta. Bichos originais deste jogo.
		table.freeze({ Id = "Salsichau", Name = "Salsichau Quentini", Short = "Salsichau", Bonus = 1.5, Rarity = "Raro", Color = "#E8843C", Look = "hotdog", Planet = "Lanchonia" }),
		table.freeze({ Id = "Fritourico", Name = "Fritouriço Croc", Short = "Fritouriço", Bonus = 1.7, Rarity = "Raro", Color = "#F2C230", Look = "fries", Planet = "Lanchonia" }),
		table.freeze({ Id = "Sashimiau", Name = "Sashimiau Arrozini", Short = "Sashimiau", Bonus = 2.1, Rarity = "Épico", Color = "#FF8A5C", Look = "sushi", Planet = "Lanchonia" }),
		table.freeze({ Id = "Hipoburger", Name = "Hipoburger Duplo", Short = "Hipoburger", Bonus = 2.8, Rarity = "Lendário", Color = "#9A7FB5", Look = "hippo", Planet = "Lanchonia" }),
		table.freeze({ Id = "ReiCoxinha", Name = "Rei Coxinha I", Short = "Rei Coxinha", Bonus = 4, Rarity = "Secreto", Color = "#E39B3A", Look = "coxinha", Planet = "Lanchonia" }),
		-- Banhônia: um banheiro do tamanho de um mundo. Bichos originais deste jogo.
		table.freeze({ Id = "Patonildo", Name = "Patonildo Quaquá", Short = "Patonildo", Bonus = 2.6, Rarity = "Raro", Color = "#FFD028", Look = "duck", Planet = "Banhonia" }),
		table.freeze({ Id = "Papelucio", Name = "Papelúcio Faraó", Short = "Papelúcio", Bonus = 3, Rarity = "Raro", Color = "#F4F1EA", Look = "mummy", Planet = "Banhonia" }),
		table.freeze({ Id = "Desentupolvo", Name = "Desentupolvo Glub", Short = "Desentupolvo", Bonus = 3.7, Rarity = "Épico", Color = "#D8483C", Look = "plunger", Planet = "Banhonia" }),
		table.freeze({ Id = "Banhossauro", Name = "Banhossauro Rex", Short = "Banhossauro", Bonus = 5, Rarity = "Lendário", Color = "#5CBF8A", Look = "bathrex", Planet = "Banhonia" }),
		table.freeze({ Id = "Chuveirante", Name = "Dom Chuveirante", Short = "Chuveirante", Bonus = 7.5, Rarity = "Secreto", Color = "#7FA8D8", Look = "shower", Planet = "Banhonia" }),
		-- Recreio: a escola em que o sinal nunca toca. Bichos originais deste jogo.
		table.freeze({ Id = "Lapirafa", Name = "Lapirafa Ponta Fina", Short = "Lapirafa", Bonus = 4.8, Rarity = "Raro", Color = "#FFC23A", Look = "pencil", Planet = "Recreio" }),
		table.freeze({ Id = "Mochiluga", Name = "Mochiluga Zíper", Short = "Mochiluga", Bonus = 5.5, Rarity = "Raro", Color = "#D8483C", Look = "turtle", Planet = "Recreio" }),
		table.freeze({ Id = "Colacol", Name = "Colacol Grudento", Short = "Colacol", Bonus = 7, Rarity = "Épico", Color = "#F6F6F2", Look = "glue", Planet = "Recreio" }),
		table.freeze({ Id = "Dicionaguia", Name = "Dicionáguia Verbete", Short = "Dicionáguia", Bonus = 9.5, Rarity = "Lendário", Color = "#3F6FB0", Look = "book", Planet = "Recreio" }),
		table.freeze({ Id = "ProvaSurpresa", Name = "Prova Surpresa", Short = "Prova Surp.", Bonus = 15, Rarity = "Secreto", Color = "#FDFBF2", Look = "exam", Planet = "Recreio" }),
		-- Pixelônia: um fliperama do tamanho de um mundo. Bichos originais deste jogo.
		table.freeze({ Id = "Controlagarto", Name = "Controlagarto Combo", Short = "Controlagarto", Bonus = 9, Rarity = "Raro", Color = "#6BC24A", Look = "gamepad", Planet = "Pixelonia" }),
		table.freeze({ Id = "Joystinha", Name = "Joystinha Turbo", Short = "Joystinha", Bonus = 10.5, Rarity = "Raro", Color = "#E23B3B", Look = "joystick", Planet = "Pixelonia" }),
		table.freeze({ Id = "Cartuchorro", Name = "Cartuchorro Sopra-Sopra", Short = "Cartuchorro", Bonus = 13.5, Rarity = "Épico", Color = "#6E7686", Look = "cartridge", Planet = "Pixelonia" }),
		table.freeze({ Id = "Miaupixel", Name = "Miaupixel Oito-Bits", Short = "Miaupixel", Bonus = 18.5, Rarity = "Lendário", Color = "#F2A03C", Look = "voxelcat", Planet = "Pixelonia" }),
		table.freeze({ Id = "ChefaoFinal", Name = "Chefão Final", Bonus = 29, Rarity = "Secreto", Color = "#7A4FE0", Look = "boss", Planet = "Pixelonia" }),
		-- Pijâmia: aqui até a gravidade está com sono. Bichos originais deste jogo.
		table.freeze({ Id = "Contovelha", Name = "Contovelha Cem", Short = "Contovelha", Bonus = 17, Rarity = "Raro", Color = "#F4F1FF", Look = "sheep", Planet = "Pijamia" }),
		table.freeze({ Id = "Pantufoca", Name = "Pantufoca Quentinha", Short = "Pantufoca", Bonus = 20, Rarity = "Raro", Color = "#F29CB8", Look = "slipper", Planet = "Pijamia" }),
		table.freeze({ Id = "Abajuruja", Name = "Abajuruja Boa-Noite", Short = "Abajuruja", Bonus = 26, Rarity = "Épico", Color = "#FFD27A", Look = "lamp", Planet = "Pijamia" }),
		table.freeze({ Id = "Bocejacare", Name = "Bocejacaré Soneca", Short = "Bocejacaré", Bonus = 35, Rarity = "Lendário", Color = "#6DBE7B", Look = "yawn", Planet = "Pijamia" }),
		table.freeze({ Id = "MonstroCama", Name = "Monstro da Cama", Short = "Mons. Cama", Bonus = 56, Rarity = "Secreto", Color = "#6A56C8", Look = "bedmonster", Planet = "Pijamia" }),
		-- Festolândia: a festa que nunca acabou. Bichos originais deste jogo.
		table.freeze({ Id = "Bexigau", Name = "Bexigau Estica-Estica", Short = "Bexigau", Bonus = 33, Rarity = "Raro", Color = "#F0443E", Look = "balloondog", Planet = "Festolandia" }),
		table.freeze({ Id = "Cornetucano", Name = "Cornetucano Fiu-Fiu", Short = "Cornetucano", Bonus = 38, Rarity = "Raro", Color = "#2B2F36", Look = "toucan", Planet = "Festolandia" }),
		table.freeze({ Id = "Presentatu", Name = "Presentatu Laço", Short = "Presentatu", Bonus = 50, Rarity = "Épico", Color = "#35C2B0", Look = "gift", Planet = "Festolandia" }),
		table.freeze({ Id = "Pinhacornio", Name = "Pinhacórnio Doce", Short = "Pinhacórnio", Bonus = 68, Rarity = "Lendário", Color = "#FF7BB8", Look = "pinata", Planet = "Festolandia" }),
		table.freeze({ Id = "Bolossal", Name = "Bolossal Parabéns", Short = "Bolossal", Bonus = 110, Rarity = "Secreto", Color = "#FFD9E6", Look = "cake", Planet = "Festolandia" }),
		-- Brainrot: bichos originais deste jogo no espírito do meme (nenhum é personagem de terceiros).
		table.freeze({ Id = "Pombolini", Name = "Pombolini Tenisini", Bonus = 120, Rarity = "Raro", Color = "#8C93A8", Look = "pigeon", Planet = "Brainrot" }),
		table.freeze({ Id = "Sapoleone", Name = "Sapoleone Torradini", Bonus = 145, Rarity = "Raro", Color = "#6CC24A", Look = "toaster", Planet = "Brainrot" }),
		table.freeze({ Id = "Polvorino", Name = "Polvorino Espaguetini", Bonus = 190, Rarity = "Épico", Color = "#E2574C", Look = "octopus", Planet = "Brainrot" }),
		table.freeze({ Id = "Vacalini", Name = "Vacalini Foguetini", Bonus = 270, Rarity = "Lendário", Color = "#F2F0EA", Look = "cowrocket", Planet = "Brainrot" }),
		table.freeze({ Id = "SixSeven", Name = "Don Sessentassete", Short = "Don 67", Bonus = 670, Rarity = "Secreto", Color = "#FFD21F", Look = "sixseven", Planet = "Brainrot" }),
	}),
	-- Cores de raridade (apresentação).
	Rarities = table.freeze({
		Comum = "#B9C3D6", Incomum = "#2EE59D", Raro = "#22B8FF", ["Épico"] = "#B05CFF", ["Lendário"] = "#FFC531",
		Secreto = "#FF4FA3",
	}),
	-- OVNIs de cada mundo, do ovo mais barato ao mais caro. Id = nome do modelo no cenário.
	PetShips = table.freeze({
		table.freeze({ Id = "PetShopSmall", Name = "OVNI pequeno", Detail = "Os pets mais comuns, por menos" }),
		table.freeze({ Id = "PetShop", Name = "OVNI médio", Detail = "Todos os pets deste mundo" }),
		table.freeze({ Id = "PetShopBig", Name = "OVNI grande", Detail = "Mais chance dos raros, por muito mais" }),
	}),
	-- Ovo só abre a esta distância (studs) do OVNI que o vende; o servidor confere (o prompt aparece a 14).
	PetShipRange = 20,
	-- Ovos (gacha): cada OVNI vende um, só com pets do próprio mundo. Chances em pontos percentuais; cada ovo soma 100.
	-- Valores são hipótese para testes. As chances são sempre mostradas ao jogador.
	Eggs = table.freeze({
		-- Terra Nova: Ship = OVNI que vende o ovo (Config.PetShips).
		table.freeze({ Id = "StarEgg", Name = "Ovo Estelar", Price = 75, Color = "#55B5FF", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Lumini", 70 }, { "Rokko", 25 }, { "Nebbi", 5 } }) }),
		table.freeze({ Id = "CometEgg", Name = "Ovo Cometa", Price = 600, Color = "#B58CFF", Ship = "PetShop",
			Odds = table.freeze({ { "Rokko", 40 }, { "Nebbi", 35 }, { "Zapi", 20 }, { "Glacio", 5 } }) }),
		table.freeze({ Id = "NovaEgg", Name = "Ovo Supernova", Price = 2500, Color = "#FF9A2E", Ship = "PetShopBig",
			Odds = table.freeze({ { "Zapi", 45 }, { "Glacio", 35 }, { "Solari", 20 } }) }),
		-- Planetas: Zone = área que precisa estar liberada e mundo em que o OVNI fica. O pequeno tem os
		-- pets mais comuns por menos; o grande, os raros por muito mais (o Secreto não fica mais barato).
		table.freeze({ Id = "BrasaEgg", Name = "Ovo de Brasa", Price = 1440000, Color = "#D9573A", Zone = "Vulkar", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Pyrra", 70 }, { "Magmor", 30 } }) }),
		table.freeze({ Id = "MagmaEgg", Name = "Ovo de Magma", Price = 2400000, Color = "#FF6A2A", Zone = "Vulkar", Ship = "PetShop",
			Odds = table.freeze({ { "Pyrra", 60 }, { "Magmor", 32 }, { "Fenix", 8 } }) }),
		table.freeze({ Id = "ErupcaoEgg", Name = "Ovo de Erupção", Price = 12000000, Color = "#FFC02E", Zone = "Vulkar", Ship = "PetShopBig",
			Odds = table.freeze({ { "Magmor", 75 }, { "Fenix", 25 } }) }),
		table.freeze({ Id = "NeveEgg", Name = "Ovo de Neve", Price = 10200000, Color = "#EAF6FF", Zone = "Cryon", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Pinguix", 70 }, { "Yetin", 30 } }) }),
		table.freeze({ Id = "FrostEgg", Name = "Ovo Glacial", Price = 17000000, Color = "#9FE8FF", Zone = "Cryon", Ship = "PetShop",
			Odds = table.freeze({ { "Pinguix", 60 }, { "Yetin", 32 }, { "Aurora", 8 } }) }),
		table.freeze({ Id = "AvalancheEgg", Name = "Ovo de Avalanche", Price = 85000000, Color = "#4F9BE8", Zone = "Cryon", Ship = "PetShopBig",
			Odds = table.freeze({ { "Yetin", 75 }, { "Aurora", 25 } }) }),
		table.freeze({ Id = "PoeiraEgg", Name = "Ovo de Poeira", Price = 52200000, Color = "#8C7BD8", Zone = "Nebulon", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Prismo", 70 }, { "Vazix", 30 } }) }),
		table.freeze({ Id = "PrismEgg", Name = "Ovo Prismático", Price = 87000000, Color = "#FF7BF2", Zone = "Nebulon", Ship = "PetShop",
			Odds = table.freeze({ { "Prismo", 60 }, { "Vazix", 32 }, { "Astralis", 8 } }) }),
		table.freeze({ Id = "EclipseEgg", Name = "Ovo de Eclipse", Price = 435000000, Color = "#FFB648", Zone = "Nebulon", Ship = "PetShopBig",
			Odds = table.freeze({ { "Vazix", 75 }, { "Astralis", 25 } }) }),
		table.freeze({ Id = "CodornaEgg", Name = "Ovo de Codorna", Price = 246000000, Color = "#E6D2AE", Zone = "Lanchonia", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Salsichau", 70 }, { "Fritourico", 30 } }) }),
		table.freeze({ Id = "LancheEgg", Name = "Ovo Lanche", Price = 410000000, Color = "#FFB52E", Zone = "Lanchonia", Ship = "PetShop",
			Odds = table.freeze({ { "Salsichau", 45 }, { "Fritourico", 30 }, { "Sashimiau", 17 }, { "Hipoburger", 7 }, { "ReiCoxinha", 1 } }) }),
		table.freeze({ Id = "BanqueteEgg", Name = "Ovo de Banquete", Price = 4100000000, Color = "#E2453C", Zone = "Lanchonia", Ship = "PetShopBig",
			Odds = table.freeze({ { "Sashimiau", 72 }, { "Hipoburger", 24 }, { "ReiCoxinha", 4 } }) }),
		table.freeze({ Id = "SaboneteEgg", Name = "Ovo de Sabonete", Price = 2220000000, Color = "#F7A8C4", Zone = "Banhonia", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Patonildo", 70 }, { "Papelucio", 30 } }) }),
		table.freeze({ Id = "BanhoEgg", Name = "Ovo de Espuma", Price = 3700000000, Color = "#7FD8E8", Zone = "Banhonia", Ship = "PetShop",
			Odds = table.freeze({ { "Patonildo", 45 }, { "Papelucio", 30 }, { "Desentupolvo", 17 }, { "Banhossauro", 7 }, { "Chuveirante", 1 } }) }),
		table.freeze({ Id = "BanheiraEgg", Name = "Ovo de Banheira", Price = 37000000000, Color = "#3FA0E0", Zone = "Banhonia", Ship = "PetShopBig",
			Odds = table.freeze({ { "Desentupolvo", 72 }, { "Banhossauro", 24 }, { "Chuveirante", 4 } }) }),
		table.freeze({ Id = "BorrachaEgg", Name = "Ovo de Borracha", Price = 21600000000, Color = "#F28FA6", Zone = "Recreio", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Lapirafa", 70 }, { "Mochiluga", 30 } }) }),
		table.freeze({ Id = "RecreioEgg", Name = "Ovo de Caderno", Price = 36000000000, Color = "#6FA8E8", Zone = "Recreio", Ship = "PetShop",
			Odds = table.freeze({ { "Lapirafa", 45 }, { "Mochiluga", 30 }, { "Colacol", 17 }, { "Dicionaguia", 7 }, { "ProvaSurpresa", 1 } }) }),
		table.freeze({ Id = "BoletimEgg", Name = "Ovo de Boletim", Price = 360000000000, Color = "#E8B32E", Zone = "Recreio", Ship = "PetShopBig",
			Odds = table.freeze({ { "Colacol", 72 }, { "Dicionaguia", 24 }, { "ProvaSurpresa", 4 } }) }),
		table.freeze({ Id = "OitoBitsEgg", Name = "Ovo de 8 Bits", Price = 228000000000, Color = "#6BC24A", Zone = "Pixelonia", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Controlagarto", 70 }, { "Joystinha", 30 } }) }),
		table.freeze({ Id = "PixelEgg", Name = "Ovo de Pixel", Price = 380000000000, Color = "#37C8E8", Zone = "Pixelonia", Ship = "PetShop",
			Odds = table.freeze({ { "Controlagarto", 45 }, { "Joystinha", 30 }, { "Cartuchorro", 17 }, { "Miaupixel", 7 }, { "ChefaoFinal", 1 } }) }),
		table.freeze({ Id = "FaseFinalEgg", Name = "Ovo de Fase Final", Price = 3800000000000, Color = "#C14BFF", Zone = "Pixelonia", Ship = "PetShopBig",
			Odds = table.freeze({ { "Cartuchorro", 72 }, { "Miaupixel", 24 }, { "ChefaoFinal", 4 } }) }),
		table.freeze({ Id = "CochiloEgg", Name = "Ovo de Cochilo", Price = 2160000000000, Color = "#F4B8D0", Zone = "Pijamia", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Contovelha", 70 }, { "Pantufoca", 30 } }) }),
		table.freeze({ Id = "PijamaEgg", Name = "Ovo de Travesseiro", Price = 3600000000000, Color = "#A79BFF", Zone = "Pijamia", Ship = "PetShop",
			Odds = table.freeze({ { "Contovelha", 45 }, { "Pantufoca", 30 }, { "Abajuruja", 17 }, { "Bocejacare", 7 }, { "MonstroCama", 1 } }) }),
		table.freeze({ Id = "SonoEgg", Name = "Ovo de Sono Profundo", Price = 36000000000000, Color = "#4A4FC8", Zone = "Pijamia", Ship = "PetShopBig",
			Odds = table.freeze({ { "Abajuruja", 72 }, { "Bocejacare", 24 }, { "MonstroCama", 4 } }) }),
		table.freeze({ Id = "ConfeteEgg", Name = "Ovo de Confete", Price = 19200000000000, Color = "#35C2B0", Zone = "Festolandia", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Bexigau", 70 }, { "Cornetucano", 30 } }) }),
		table.freeze({ Id = "FestaEgg", Name = "Ovo de Festa", Price = 32000000000000, Color = "#FF6FA8", Zone = "Festolandia", Ship = "PetShop",
			Odds = table.freeze({ { "Bexigau", 45 }, { "Cornetucano", 30 }, { "Presentatu", 17 }, { "Pinhacornio", 7 }, { "Bolossal", 1 } }) }),
		table.freeze({ Id = "FogosEgg", Name = "Ovo de Fogos", Price = 320000000000000, Color = "#FFC93C", Zone = "Festolandia", Ship = "PetShopBig",
			Odds = table.freeze({ { "Presentatu", 72 }, { "Pinhacornio", 24 }, { "Bolossal", 4 } }) }),
		table.freeze({ Id = "MemeEgg", Name = "Ovo Meme", Price = 288000000000000, Color = "#6CC24A", Zone = "Brainrot", Ship = "PetShopSmall",
			Odds = table.freeze({ { "Pombolini", 70 }, { "Sapoleone", 30 } }) }),
		table.freeze({ Id = "BrainrotEgg", Name = "Ovo Brainrot", Price = 480000000000000, Color = "#FF7EB6", Zone = "Brainrot", Ship = "PetShop",
			Odds = table.freeze({ { "Pombolini", 45 }, { "Sapoleone", 30 }, { "Polvorino", 17 }, { "Vacalini", 7 }, { "SixSeven", 1 } }) }),
		table.freeze({ Id = "Egg67", Name = "Ovo 67", Price = 4800000000000000, Color = "#FFD21F", Zone = "Brainrot", Ship = "PetShopBig",
			Odds = table.freeze({ { "Polvorino", 72 }, { "Vacalini", 24 }, { "SixSeven", 4 } }) }),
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
		XpPerPlanetOre = 2, -- minérios fora de Terra Nova ensinam mais (ver docs/RELATORIO-BOTS.md)
		XpPerSale = 10, -- máximo por venda; limitado à quantidade de minérios vendidos
		LevelXp = table.freeze({ 0, 100, 250, 450, 700 }),
		LevelStepAfter = 300, -- hipótese: XP extra por nível depois do 5
		CaveLevel = 3, -- GDD: nível 3 dá acesso à caverna azul
		LevelRewards = table.freeze({
			[2] = "Minas do Leste disponíveis",
			[3] = "Abismo do Oeste e transmissor da caverna azul",
			[4] = "Segundo espaço de pet",
			[5] = "Venda automática",
			[8] = "Terceiro espaço de pet e licença para Vulkar",
			[12] = "Licença para Cryon",
			[16] = "Licença para Nebulon",
			[20] = "Licença para Lanchônia",
			[24] = "Licença para Banhônia",
			[28] = "Licença para Recreio",
			[32] = "Licença para Pixelônia",
			[36] = "Licença para Pijâmia",
			[40] = "Licença para Festolândia",
			[44] = "Licença para Brainrot",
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
		table.freeze({ Id = "HotCrack", Title = "Olho na rachadura", Kind = "Crack", Count = 3,
			Goal = "Quebre 3 depósitos com a rachadura acesa", Credits = 100, Fragments = 1,
			Orbi = "Vê a rachadura acesa no depósito? Ali a pedra é mais fraca. Ela muda de lugar: vá atrás dela!" }),
		table.freeze({ Id = "AlienFriend", Title = "Amigo alienígena", Kind = "Pet", Target = "Lumini", Count = 1,
			Goal = "Abra um Ovo Estelar no OVNI pequeno e equipe o Gato", Credits = 150, Fragments = 1,
			Orbi = "Tem bicho preso no OVNI pequeno! Abra um Ovo Estelar: na primeira vez sempre nasce um gato." }),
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
		table.freeze({ Id = "PitFirst", Title = "Quem cavou isto?", Kind = "PitDepth", Count = 5,
			Goal = "Desça ao andar 5 do Buraco", Credits = 600, Fragments = 2,
			Orbi = "Achei um buraco que não está em mapa nenhum. A cada cinco andares dá para subir com o tesouro ou escolher uma carta e descer mais. Quem será que cavou?" }),
		table.freeze({ Id = "StarFall", Title = "Pedra que cai", Kind = "Meteor", Count = 1,
			Goal = "Ajude a quebrar um meteoro", Credits = 500, Fragments = 2,
			Orbi = "O sinal era um aviso: meteoros! Quando um cair na cratera, corra e bata junto com todo mundo." }),
		table.freeze({ Id = "WestAbyss", Title = "Abismo", Kind = "Zone", Target = "West", Count = 1,
			Goal = "Libere o Abismo do Oeste", Credits = 1500, Fragments = 2,
			Orbi = "O Abismo do Oeste guarda rubi, obsidiana e diamante. Leve uma ferramenta forte." }),
		table.freeze({ Id = "FirstStar", Title = "Luz no céu", Kind = "Sky", Count = 1,
			Goal = "Acenda uma estrela no Céu", Credits = 2000, Fragments = 2,
			Orbi = "Os Núcleos que saem do buraco acendem estrelas de verdade! Abra o Céu e ligue a primeira. Vale para sempre." }),
		table.freeze({ Id = "Reinforce", Title = "Martelada final", Kind = "Reinforce", Count = 1,
			Goal = "Reforce a sua ferramenta na Mochila", Credits = 3000, Fragments = 2,
			Orbi = "Não espere a próxima ferramenta: reforce a que está na sua mão! Abra a Mochila e aperte Reforçar. Cada reforço é um anel dourado no cabo." }),
		table.freeze({ Id = "FirstTrip", Title = "Folga? Nada disso", Kind = "Expedition", Count = 1,
			Goal = "Mande um pet em expedição", Credits = 5000, Fragments = 2,
			Orbi = "Pet parado engorda! Mande um que não está com você numa expedição. Ele trabalha até com o jogo fechado." }),
		table.freeze({ Id = "BossTerraNova", Title = "A mãe do gato", Kind = "Guardian", Target = "TerraNova", Count = 1,
			Goal = "Vença a Mãe do Gato na cratera de Terra Nova", Credits = 20000, Fragments = 3,
			Orbi = "Tem uma gata do tamanho de uma casa na cratera e ela quer o filhote de volta. Desvie dos golpes e bata nela. Sem ela por perto, a rota para Vulkar abre." }),
		table.freeze({ Id = "Pit25", Title = "Cara de poucos amigos", Kind = "PitDepth", Count = 25,
			Goal = "Vença o Rochedo do andar 25", Credits = 100000, Fragments = 3,
			Orbi = "O Rochedo mora no andar 25 e segura a rota de Vulkar por baixo. Ele guarda uma página de diário. Traga para mim?" }),
		table.freeze({ Id = "ToVulkar", Title = "Rumo ao fogo", Kind = "Zone", Target = "Vulkar", Count = 1,
			Goal = "Compre a licença de Vulkar", Credits = 200000, Fragments = 3,
			Orbi = "A nave aguenta uma viagem longa. Compre a licença de Vulkar e cuidado com a lava." }),
		table.freeze({ Id = "MidVulkar", Title = "Bota que não derrete", Kind = "Mine", Target = "Magmite", Count = 30,
			Goal = "Minere 30 Magmita", Credits = 400000, Fragments = 3,
			Orbi = "A Magmita gruda na bota. Traga trinta antes que a sola derreta." }),
		table.freeze({ Id = "BossVulkar", Title = "Três cabeças", Kind = "Guardian", Target = "Vulkar", Count = 1,
			Goal = "Vença o Cérbero-Mor na cratera de Vulkar", Credits = 800000, Fragments = 4,
			Orbi = "O Cérbero-Mor guarda a rota de Cryon. São três cabeças e nenhuma concorda com a outra. Aproveite." }),
		table.freeze({ Id = "Pit50", Title = "Página dois", Kind = "PitDepth", Count = 50,
			Goal = "Vença o Rochedo do andar 50", Credits = 2000000, Fragments = 3,
			Orbi = "A letra do diário é tão bonita... Desça até o andar 50 e veja se acha mais uma página." }),
		table.freeze({ Id = "ToCryon", Title = "Rumo ao gelo", Kind = "Zone", Target = "Cryon", Count = 1,
			Goal = "Compre a licença de Cryon", Credits = 2500000, Fragments = 4,
			Orbi = "Cryon é um lago congelado com minério embaixo. Leve casaco." }),
		table.freeze({ Id = "MidCryon", Title = "Ouro gelado", Kind = "Gold", Count = 3,
			Goal = "Quebre 3 veios dourados", Credits = 2000000, Fragments = 3,
			Orbi = "O frio deixa os veios dourados mais fáceis de ver. Quebre três deles." }),
		table.freeze({ Id = "BossCryon", Title = "Sono interrompido", Kind = "Guardian", Target = "Cryon", Count = 1,
			Goal = "Vença o Urso Geleira na cratera de Cryon", Credits = 4000000, Fragments = 4,
			Orbi = "Alguém acordou o urso antes da primavera. Foi você, com a broca. Resolva isso." }),
		table.freeze({ Id = "Pit75", Title = "Café de pedra", Kind = "PitDepth", Count = 75,
			Goal = "Vença o Rochedo do andar 75", Credits = 9000000, Fragments = 4,
			Orbi = "Quem escreve esse diário gosta de café. Eu também ia gostar, se tivesse boca. Andar 75, por favor." }),
		table.freeze({ Id = "ToNebulon", Title = "Rumo ao escuro", Kind = "Zone", Target = "Nebulon", Count = 1,
			Goal = "Compre a licença de Nebulon", Credits = 12000000, Fragments = 5,
			Orbi = "Nebulon é o último ponto do mapa oficial. Ninguém da Orion voltou de lá com a mochila vazia." }),
		table.freeze({ Id = "MidNebulon", Title = "Ninho no escuro", Kind = "Hatch", Target = "PrismEgg", Count = 3,
			Goal = "Abra 3 Ovos Prismáticos no OVNI médio de Nebulon", Credits = 9000000, Fragments = 3,
			Orbi = "Achei ninhos vazios em Nebulon. Os ovos estão no OVNI médio. Abra três." }),
		table.freeze({ Id = "BossNebulon", Title = "O dono do escuro", Kind = "Guardian", Target = "Nebulon", Count = 1,
			Goal = "Vença o Dragão do Vazio na cratera de Nebulon", Credits = 18000000, Fragments = 4,
			Orbi = "O Dragão do Vazio dorme em cima do mapa que eu preciso. Peça com jeito. Ou com a picareta." }),
		table.freeze({ Id = "Pit100", Title = "Três dígitos", Kind = "PitDepth", Count = 100,
			Goal = "Vença o Rochedo do andar 100", Credits = 40000000, Fragments = 4,
			Orbi = "Cem andares! Ninguém da Orion chegou tão fundo. Que eu saiba." }),
		table.freeze({ Id = "ToLanchonia", Title = "Fome de viagem", Kind = "Zone", Target = "Lanchonia", Count = 1,
			Goal = "Compre a licença de Lanchônia", Credits = 50000000, Fragments = 6,
			Orbi = "Nebulon era o fim do mapa oficial. Este aqui estava num cardápio. Leve guardanapo." }),
		table.freeze({ Id = "MidLanchonia", Title = "Pedido número 30", Kind = "Mine", Target = "Ketchupita", Count = 30,
			Goal = "Minere 30 Ketchupita", Credits = 60000000, Fragments = 4,
			Orbi = "Pedido número 30: trinta Ketchupitas para viagem. Sem cebola." }),
		table.freeze({ Id = "BossLanchonia", Title = "Realeza frita", Kind = "Guardian", Target = "Lanchonia", Count = 1,
			Goal = "Vença o Rei Coxinha XV na cratera de Lanchônia", Credits = 120000000, Fragments = 4,
			Orbi = "O Rei Coxinha XV proibiu voos para Banhônia. Ele tem medo de água. Mostre quem manda na cozinha." }),
		table.freeze({ Id = "Pit125", Title = "Chuva de hambúrguer", Kind = "PitDepth", Count = 125,
			Goal = "Vença o Rochedo do andar 125", Credits = 400000000, Fragments = 4,
			Orbi = "O sinal da caverna azul ficou mais forte. Ele vem de baixo. Vá até o andar 125." }),
		table.freeze({ Id = "ToBanhonia", Title = "Lave as mãos", Kind = "Zone", Target = "Banhonia", Count = 1,
			Goal = "Compre a licença de Banhônia", Credits = 400000000, Fragments = 6,
			Orbi = "Depois de tanto lanche, um banho. O planeta inteiro é de azulejo e o pato está te olhando." }),
		table.freeze({ Id = "MidBanhonia", Title = "Vazamento", Kind = "Crack", Count = 25,
			Goal = "Quebre 25 depósitos com a rachadura acesa", Credits = 500000000, Fragments = 4,
			Orbi = "Tem vazamento no planeta inteiro. Siga as rachaduras e quebre vinte e cinco." }),
		table.freeze({ Id = "BossBanhonia", Title = "Água gelada", Kind = "Guardian", Target = "Banhonia", Count = 1,
			Goal = "Vença Dom Chuveirante em Pessoa na cratera de Banhônia", Credits = 1000000000, Fragments = 4,
			Orbi = "Dom Chuveirante fechou o registro da nave. Cuidado com a onda: pule na hora certa." }),
		table.freeze({ Id = "Pit150", Title = "Alguém tem neto", Kind = "PitDepth", Count = 150,
			Goal = "Vença o Rochedo do andar 150", Credits = 3500000000, Fragments = 4,
			Orbi = "Essa pessoa tem um neto que fala demais. Coitada. Andar 150!" }),
		table.freeze({ Id = "ToRecreio", Title = "Bateu o sinal", Kind = "Zone", Target = "Recreio", Count = 1,
			Goal = "Compre a licença de Recreio", Credits = 3400000000, Fragments = 7,
			Orbi = "Existe um planeta onde o recreio não acaba. Só cuidado com a Prova Surpresa." }),
		table.freeze({ Id = "MidRecreio", Title = "Aluno repetente", Kind = "Fuse", Count = 1,
			Goal = "Junte 5 pets repetidos e faça uma fusão", Credits = 4000000000, Fragments = 4,
			Orbi = "Pet repetido não é azar, é ingrediente! Junte cinco do mesmo e leve à Máquina de Fusão: sai um pet de Ouro." }),
		table.freeze({ Id = "BossRecreio", Title = "Valendo nota", Kind = "Guardian", Target = "Recreio", Count = 1,
			Goal = "Vença a Prova Final na cratera de Recreio", Credits = 8000000000, Fragments = 4,
			Orbi = "A Prova Final está solta na cratera. É sem consulta. Estude os golpes dela e passe direto." }),
		table.freeze({ Id = "Pit175", Title = "Antena nova", Kind = "PitDepth", Count = 175,
			Goal = "Vença o Rochedo do andar 175", Credits = 32000000000, Fragments = 4,
			Orbi = "Uma antena de presente... Engraçado, a minha também foi presente. Desça até o 175." }),
		table.freeze({ Id = "ToPixelonia", Title = "Insira uma ficha", Kind = "Zone", Target = "Pixelonia", Count = 1,
			Goal = "Compre a licença de Pixelônia", Credits = 30000000000, Fragments = 8,
			Orbi = "Este planeta inteiro é um fliperama. Leve fichas e não deixe o Chefão Final te ver." }),
		table.freeze({ Id = "MidPixelonia", Title = "Fase bônus", Kind = "Meteor", Count = 1,
			Goal = "Ajude a quebrar mais um meteoro", Credits = 40000000000, Fragments = 5,
			Orbi = "Fase bônus! O próximo meteoro vale ficha. Corra para a cratera quando a faixa aparecer." }),
		table.freeze({ Id = "BossPixelonia", Title = "Última fase", Kind = "Guardian", Target = "Pixelonia", Count = 1,
			Goal = "Vença o Chefão Final (de Verdade) na cratera de Pixelônia", Credits = 80000000000, Fragments = 4,
			Orbi = "O outro era a primeira forma. Este é o Chefão Final de Verdade. Eu acho." }),
		table.freeze({ Id = "Pit200", Title = "Pedra, papel e pedra", Kind = "PitDepth", Count = 200,
			Goal = "Vença o Rochedo do andar 200", Credits = 320000000000, Fragments = 5,
			Orbi = "Estou com um pressentimento estranho no meu circuito 7. Vá até o andar 200." }),
		table.freeze({ Id = "ToPijamia", Title = "Hora de dormir", Kind = "Zone", Target = "Pijamia", Count = 1,
			Goal = "Compre a licença de Pijâmia", Credits = 270000000000, Fragments = 8,
			Orbi = "Fale baixo. Em Pijâmia tudo está dormindo, até a gravidade. Dê um pulo e veja." }),
		table.freeze({ Id = "MidPijamia", Title = "Cobertor curto", Kind = "Mine", Target = "Cobertita", Count = 30,
			Goal = "Minere 30 Cobertita", Credits = 350000000000, Fragments = 5,
			Orbi = "O cobertor daqui cobre o pé ou cobre a cabeça. Com trinta Cobertitas, cobre os dois." }),
		table.freeze({ Id = "BossPijamia", Title = "Debaixo da cama", Kind = "Guardian", Target = "Pijamia", Count = 1,
			Goal = "Vença o Pai do Monstro da Cama na cratera de Pijâmia", Credits = 700000000000, Fragments = 4,
			Orbi = "O Pai do Monstro da Cama não deixa ninguém sair depois das dez. Fale baixo e bata forte." }),
		table.freeze({ Id = "Pit225", Title = "Trezentos metros de lã", Kind = "PitDepth", Count = 225,
			Goal = "Vença o Rochedo do andar 225", Credits = 3000000000000, Fragments = 5,
			Orbi = "Quem tricota no fundo de um buraco? Só conheci uma pessoa que tricotava assim. Andar 225." }),
		table.freeze({ Id = "ToFestolandia", Title = "Convite no espaço", Kind = "Zone", Target = "Festolandia", Count = 1,
			Goal = "Compre a licença de Festolândia", Credits = 2500000000000, Fragments = 9,
			Orbi = "Chegou um convite: festa no planeta inteiro! Assopre as velas do bolo e faça um pedido." }),
		table.freeze({ Id = "MidFestolandia", Title = "Hora do presente", Kind = "Hatch", Target = "FestaEgg", Count = 3,
			Goal = "Abra 3 Ovos de Festa no OVNI médio de Festolândia", Credits = 3500000000000, Fragments = 5,
			Orbi = "Festa sem presente não é festa. Abra três Ovos de Festa no OVNI médio." }),
		table.freeze({ Id = "BossFestolandia", Title = "Penetra na festa", Kind = "Guardian", Target = "Festolandia", Count = 1,
			Goal = "Vença o Bolossal de Casamento na cratera de Festolândia", Credits = 7000000000000, Fragments = 4,
			Orbi = "O Bolossal de Casamento tem sete andares e nenhum convite para você. Assopre as velas dele." }),
		table.freeze({ Id = "Pit250", Title = "Luz acesa", Kind = "PitDepth", Count = 250,
			Goal = "Vença o Rochedo do andar 250", Credits = 28000000000000, Fragments = 6,
			Orbi = "Ela deixou a luz acesa. Por favor, vá até o andar 250. Por favor." }),
		table.freeze({ Id = "ToBrainrot", Title = "Fora do mapa", Kind = "Zone", Target = "Brainrot", Count = 1,
			Goal = "Compre a licença de Brainrot", Credits = 40000000000000, Fragments = 10,
			Orbi = "Achei um planeta que não está em nenhum mapa. Tem um pombo de tênis lá. Não me peça para explicar." }),
		table.freeze({ Id = "SixSevenOre", Title = "Seis sete", Kind = "Mine", Target = "SixSevenium", Count = 67,
			Goal = "Minere 67 Sessentassetita", Credits = 6700000000000000, Fragments = 12,
			Orbi = "O minério tem a forma de um 67. Traga 67 deles. Nem eu sei por quê." }),
		table.freeze({ Id = "BossBrainrot", Title = "Sessenta e sete vezes", Kind = "Guardian", Target = "Brainrot", Count = 1,
			Goal = "Vença Don Sessentassete Supremo na cratera de Brainrot", Credits = 67000000000000000, Fragments = 15,
			Orbi = "É ele. O maior número entre 66 e 68. Vença Don Sessentassete Supremo e a galáxia é sua." }),
		table.freeze({ Id = "Pit260", Title = "Bilhete na porta", Kind = "PitDepth", Count = 260,
			Goal = "Chegue ao andar 260", Credits = 70000000000000000, Fragments = 12,
			Orbi = "A galáxia já é sua, mas ainda falta o fim da história. Ela deixou bilhetes lá embaixo. Andar 260!" }),
		table.freeze({ Id = "Pot3", Title = "Receita de família", Kind = "Pot", Count = 3,
			Goal = "Leve 3 ingredientes para a feijoada da Vó", Credits = 80000000000000000, Fragments = 12,
			Orbi = "Ela ligou! Está fazendo feijoada e faltam uns ingredientes. Cada um mora em um mundo. Vamos passear?" }),
		table.freeze({ Id = "Pit275", Title = "Batidas na parede", Kind = "PitDepth", Count = 275,
			Goal = "Vença o Rochedo do andar 275", Credits = 90000000000000000, Fragments = 15,
			Orbi = "Ela ouviu você bater! Tem um Rochedo na frente da porta dela. Andar 275." }),
		table.freeze({ Id = "Pit290", Title = "Limpe os pés", Kind = "PitDepth", Count = 290,
			Goal = "Chegue ao andar 290", Credits = 120000000000000000, Fragments = 18,
			Orbi = "Dá para sentir o cheiro do alho daqui. E eu nem tenho nariz! Andar 290." }),
		table.freeze({ Id = "Pot8", Title = "Panela cheia", Kind = "Pot", Count = 8,
			Goal = "Leve 8 ingredientes para a feijoada da Vó", Credits = 150000000000000000, Fragments = 20,
			Orbi = "Não se chega na casa da Vó de mãos vazias. Falta ingrediente nessa panela!" }),
		table.freeze({ Id = "Pit300", Title = "Mais água no feijão", Kind = "PitDepth", Count = 300,
			Goal = "Chegue ao fundo: andar 300 do Buraco Sem Fundo", Credits = 300000000000000000, Fragments = 30,
			Orbi = "Eu lembro dela. Eu lembro! Vá até o andar 300 e diga que eu já estou descendo." }),
	}),
	-- Ordem das 20 missões até a versão 4 do salvamento: o progresso antigo é
	-- convertido pelo Id (InventoryModel.fromData). Não alterar.
	LegacyMissions = table.freeze({ "FirstContact", "FirstSale", "BetterTech", "AlienFriend", "GoldVein", "EastMines",
		"UnknownSignal", "StarFall", "WestAbyss", "ToVulkar", "ToCryon", "ToNebulon", "ToLanchonia", "ToBanhonia",
		"ToRecreio", "ToPixelonia", "ToPijamia", "ToFestolandia", "ToBrainrot", "SixSevenOre" }),
	-- Ordem das 42 missões da versão 5 do salvamento, pelo mesmo motivo. Não alterar.
	LegacyMissions5 = table.freeze({
		"FirstContact", "FirstSale", "BetterTech", "HotCrack", "AlienFriend", "GoldVein", "EastMines", "UnknownSignal",
		"StarFall", "WestAbyss", "Reinforce", "BossTerraNova", "ToVulkar", "MidVulkar", "BossVulkar", "ToCryon",
		"MidCryon", "BossCryon", "ToNebulon", "MidNebulon", "BossNebulon", "ToLanchonia", "MidLanchonia", "BossLanchonia",
		"ToBanhonia", "MidBanhonia", "BossBanhonia", "ToRecreio", "MidRecreio", "BossRecreio", "ToPixelonia",
		"MidPixelonia", "BossPixelonia", "ToPijamia", "MidPijamia", "BossPijamia", "ToFestolandia", "MidFestolandia",
		"BossFestolandia", "ToBrainrot", "SixSevenOre", "BossBrainrot",
	}),
	-- Ordem das 57 missões da versão 6 do salvamento, pelo mesmo motivo. Não alterar.
	LegacyMissions6 = table.freeze({
		"FirstContact", "FirstSale", "BetterTech", "HotCrack", "AlienFriend", "GoldVein", "EastMines", "UnknownSignal",
		"PitFirst", "StarFall", "WestAbyss", "FirstStar", "Reinforce", "FirstTrip", "BossTerraNova", "Pit25", "ToVulkar",
		"MidVulkar", "BossVulkar", "Pit50", "ToCryon", "MidCryon", "BossCryon", "Pit75", "ToNebulon", "MidNebulon", "BossNebulon",
		"Pit100", "ToLanchonia", "MidLanchonia", "BossLanchonia", "Pit125", "ToBanhonia", "MidBanhonia", "BossBanhonia", "Pit150",
		"ToRecreio", "MidRecreio", "BossRecreio", "Pit175", "ToPixelonia", "MidPixelonia", "BossPixelonia", "Pit200", "ToPijamia",
		"MidPijamia", "BossPijamia", "Pit225", "ToFestolandia", "MidFestolandia", "BossFestolandia", "Pit250", "ToBrainrot",
		"SixSevenOre", "BossBrainrot", "Pit275", "Pit300",
	}),
	ContractsAfter = "UnknownSignal", -- contratos abrem depois desta missão
	-- Postos de venda ao lado das minas de Terra Nova: menos caminhada, preço menor
	-- que o da Estação de Venda e maior que o da venda automática. Hipótese.
	SalePost = table.freeze({ Rate = 0.95 }),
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
	-- Rachadura: em cada trio de depósitos do mesmo minério, um fica rachado para o
	-- jogador e recebe Factor × o dano. Depois de Breaks quebras ela pula para outro
	-- do trio. Premia quem presta atenção; ignorar não atrapalha. Hipótese.
	Crack = table.freeze({ Factor = 1.5, Breaks = 3, Color = "#FF5A1F" }),
	-- Guardiões: um chefão por mundo, chamado na cratera. É preciso vencer o de um
	-- mundo para comprar a licença do seguinte. Regras em server/GuardianFight.luau.
	--  Health = vida para um jogador (dano, não golpes): calculada para a ferramenta
	--  do fim daquele mundo. Cada golpe tira no máximo Health / MinBlows.
	--  Relíquia: bônus permanente de poder; vencer sem levar nenhum golpe a deixa dourada.
	Guardian = table.freeze({
		Duration = 100, -- segundos de luta depois da entrada
		Intro = 3, Cooldown = 15, Arena = 36, -- raio em que os golpes dele alcançam
		MinBlows = 70, RewardBlows = 25, PerfectBlows = 60, -- golpes dados para o prêmio e para a luta perfeita
		HealthPerHelper = 0.6, MaxHelpers = 4, -- vida extra por jogador na arena ao começar
		Stun = 2, -- segundos sem conseguir bater depois de levar um golpe
		AttackEvery = 5.2, RageEvery = 3.8, RageAt = 0.35, -- abaixo de 35% de vida ele acelera
		ShieldAt = 0.6, Totems = 3, TotemHits = 8, -- com 60% de vida ergue o escudo
		Wave = table.freeze({ Warning = 1.3, Speed = 26, From = 6, Clear = 1.2, Grace = 0.22 }),
		Slam = table.freeze({ Warning = 1.6, Radius = 7.5 }),
		Sweep = table.freeze({ Warning = 1.7, Angle = 100 }),
		MeteorDamage = 0.15, -- meteoro que cai durante a luta acerta o guardião
		RelicPower = 0.05, GoldRelicPower = 0.1,
		LessonPower = 0.25, LessonMax = 6, -- cada derrota ensina os golpes dele: mais dano contra esse guardião até vencer
		FirstOres = 40, FirstFragments = 3, FirstXp = 60, PerfectFragments = 2,
		RepeatOres = 15, RepeatXp = 10,
	}),
	Guardians = table.freeze({
		table.freeze({ Id = "TerraNova", Name = "Mãe do Gato", Look = "cat", Color = "#F59B42", Health = 1700000, Attacks = table.freeze({ "Slam", "Wave" }), Relic = "Coleira Gigante",
			Lines = table.freeze({ "MIAU! Cadê o meu filhote?!", "Você chocou MEU BEBÊ num ovo?", "Tá bom, pode ficar. Mas dê comida." }) }),
		table.freeze({ Id = "Vulkar", Name = "Cérbero-Mor", Look = "cerberus", Color = "#C2412D", Health = 8300000, Attacks = table.freeze({ "Slam", "Sweep", "Slam" }), Relic = "Osso de Lava",
			Lines = table.freeze({ "GRRR! E AU! E AUUU!", "As três cabeças votaram: você sai.", "A do meio pediu desculpas." }) }),
		table.freeze({ Id = "Cryon", Name = "Urso Geleira", Look = "bear", Color = "#2F8FA8", Health = 32000000, Attacks = table.freeze({ "Wave", "Slam", "Sweep" }), Relic = "Cachecol Polar",
			Lines = table.freeze({ "Faltavam TRÊS MESES de sono!", "Quem ligou essa broca?!", "Vou voltar a dormir. Apague a luz." }) }),
		table.freeze({ Id = "Nebulon", Name = "Dragão do Vazio", Look = "dragon", Color = "#5B3FA8", Health = 130000000, Attacks = table.freeze({ "Sweep", "Wave", "Slam" }), Relic = "Escama do Vazio",
			Lines = table.freeze({ "Eu guardava este mapa há mil anos!", "O vazio não gosta de visitas.", "Leve o mapa. A rota ia errada mesmo." }) }),
		table.freeze({ Id = "Lanchonia", Name = "Rei Coxinha XV", Look = "coxinha", Color = "#E39B3A", Health = 1100000000, Attacks = table.freeze({ "Slam", "Slam", "Wave", "Sweep" }), Relic = "Coroa Crocante",
			Lines = table.freeze({ "Ajoelhe-se ou vire recheio!", "Este reino é FRITO, não assado!", "Fui mordido pela ponta. Que desonra." }) }),
		table.freeze({ Id = "Banhonia", Name = "Dom Chuveirante em Pessoa", Short = "Dom Chuveirante", Look = "shower", Color = "#7FA8D8", Health = 9300000000, Attacks = table.freeze({ "Wave", "Sweep", "Wave", "Slam" }), Relic = "Registro de Ouro",
			Lines = table.freeze({ "Você entrou SEM LAVAR O PÉ?!", "Escolha: gelado ou fervendo.", "Acabou a água. Acabou para mim." }) }),
		table.freeze({ Id = "Recreio", Name = "Prova Final", Look = "exam", Color = "#E23B3B", Health = 94000000000, Attacks = table.freeze({ "Sweep", "Slam", "Wave" }), Relic = "Boletim Azul",
			Lines = table.freeze({ "GUARDEM TUDO. INCLUSIVE A PICARETA.", "Questão 1: por que você não estudou?", "Dez com estrelinha. Pode ir." }) }),
		table.freeze({ Id = "Pixelonia", Name = "Chefão Final (de Verdade)", Short = "Chefão de Verdade", Look = "boss", Color = "#7A4FE0", Health = 1000000000000, Attacks = table.freeze({ "Slam", "Wave", "Sweep", "Slam" }), Relic = "Ficha Infinita",
			Lines = table.freeze({ "O outro era o meu ESTAGIÁRIO!", "Segunda forma! Digo, terceira!", "GAME OVER para mim. Boa partida." }) }),
		table.freeze({ Id = "Pijamia", Name = "Pai do Monstro da Cama", Short = "Pai do Monstro", Look = "bedmonster", Color = "#6A56C8", Health = 11000000000000, Attacks = table.freeze({ "Wave", "Slam", "Sweep" }), Relic = "Chinelo Voador",
			Lines = table.freeze({ "JÁ PASSOU DAS DEZ!", "Vou contar até três. Dois e meio...", "Cinco minutinhos a mais. Só hoje." }) }),
		table.freeze({ Id = "Festolandia", Name = "Bolossal de Casamento", Short = "Bolossal", Look = "cake", Color = "#FF6FA8", Health = 130000000000000, Attacks = table.freeze({ "Sweep", "Wave", "Slam", "Slam" }), Relic = "Vela Eterna",
			Lines = table.freeze({ "Seu nome NÃO está na lista!", "Ninguém corta este bolo!", "Leve uma fatia. E um docinho." }) }),
		table.freeze({ Id = "Brainrot", Name = "Don Sessentassete Supremo", Short = "Don Supremo", Look = "sixseven", Color = "#FFD21F", Health = 74000000000000000, Attacks = table.freeze({ "Wave", "Slam", "Sweep", "Wave" }), Relic = "O Terceiro Número",
			Lines = table.freeze({ "SEEEEIS... SETEEEEEE!", "Quantos golpes faltam? Uns 67.", "Você venceu. Nota: 6 e 7." }) }),
	}),
	-- Fusão (ideia do usuário): pet repetido fica guardado junto do que você já tem e, a cada
	-- Copies repetidos, a Máquina de Fusão do mundo sobe um nível dele. Bonus soma ao bônus
	-- original (não acumula: Galáxia é o dobro). O repetido continua devolvendo parte do preço.
	PetFusion = table.freeze({ Copies = 5, Range = 20, Levels = table.freeze({
		table.freeze({ Id = "Gold", Name = "de Ouro", Bonus = 0.25, Color = "#FFC53D" }),
		table.freeze({ Id = "Crystal", Name = "de Cristal", Bonus = 0.5, Color = "#7FE3FF" }),
		table.freeze({ Id = "Galaxy", Name = "da Galáxia", Bonus = 1, Color = "#A66BFF" }),
	}) }),
	-- Reforço: melhora a ferramenta que está na mão, de +1 a +5, em qualquer lugar.
	-- Costs = parte do preço da própria ferramenta. Vale só para ela: a próxima começa
	-- do zero, e por isso toda ferramenta tem de ser melhor que a anterior com +5.
	Reinforce = table.freeze({ Bonus = 0.04, Costs = table.freeze({ 0.05, 0.07, 0.09, 0.12, 0.15 }), Zone = "West" }),
	-- Eventos de mundo: valem no servidor inteiro, em todos os mundos, entre meteoros.
	-- GoldFactor multiplica a chance de veio dourado; Shards = estrelas para catar no chão.
	WorldEvents = table.freeze({
		FirstDelay = 235, Interval = 330, Duration = 75,
		List = table.freeze({
			table.freeze({ Id = "GoldRush", Name = "Febre do Ouro", Detail = "Veios dourados aparecem 6 vezes mais", Color = "#FFC93C", Icon = "gem", GoldFactor = 6 }),
			table.freeze({ Id = "StarRain", Name = "Chuva de Estrelas", Detail = "Corra e pegue as estrelas do chão", Color = "#7CE7FF", Icon = "star", Shards = 14 }),
			table.freeze({ Id = "Fair", Name = "Feira da Orion", Detail = "Toda venda paga 40% a mais", Color = "#3CF0B0", Icon = "coin", Sale = 1.4 }),
			table.freeze({ Id = "Turbo", Name = "Turbo Coletivo", Detail = "Todo mundo bate 40% mais forte", Color = "#FF5A5A", Icon = "bolt", Power = 1.4 }),
			table.freeze({ Id = "Study", Name = "Hora do Estudo", Detail = "Cada minério ensina o triplo", Color = "#A78BFF", Icon = "sparkle", Xp = 3 }),
		}),
		ShardOres = 1.5, ShardRadius = 55, ShardReach = 8, -- cada estrela paga 1,5 × seu melhor minério
	}),
	-- Buraco Sem Fundo: mina infinita, uma descida diferente a cada vez. Regras em
	-- server/PitRun.luau; peças e viagem em server/PitService.luau.
	--  Power = força (poder de mineração) com que um andar gasta o tempo que ele devolve;
	--  entre os pontos cresce por igual, e depois do último cresce PowerAfter por andar.
	--  Vida de um andar = Power × Blows × pressão: cada andar vencido na mesma descida
	--  deixa a pedra Pressure mais dura, então toda descida tem fim, por mais forte que se seja. A cada Stop andares há uma parada: escolher uma
	--  carta e continuar, ou subir com tudo. Se o tempo acaba, só Keep do tesouro fica.
	Pit = table.freeze({
		Name = "Buraco Sem Fundo", Color = "#7A4FE0", Zone = "East", -- abre junto com as Minas do Leste
		Stop = 5, Boss = 25, Bottom = 300,
		StartTime = 60, FloorTime = 7, BossTime = 18, MaxTime = 90, Fall = 1.1, -- segundos
		Blows = 24, BossBlows = 75, Pressure = 0.04,
		Checkpoint = 20, -- a descida começa este tanto acima do recorde
		Keep = 0.5,
		Cores = table.freeze({ PerFloor = 1, PerDepth = 50, Boss = 6, New = 2, Vault = 3 }), -- andar inédito paga New vezes
		Ores = 6, Xp = 2, -- por andar: Créditos (× o melhor minério viável) e XP
		Choices = 3,
		LessonPower = 0.15, LessonMax = 6, -- perder para um Rochedo ainda não vencido ensina: mais força contra ele até vencer
		SpotFactor = 2, SpotHits = 4, -- ponto fraco: dano em dobro, muda de lugar a cada 4 golpes
		Cave = table.freeze({ Every = 2.6, Warning = 1.2, Radius = 4.2, Stun = 1.2 }), -- desabamento
		FriendEvery = 0.5,
		DealChance = 0.35,
		Power = table.freeze({
			table.freeze({ 0, 50 }), table.freeze({ 5, 400 }), table.freeze({ 10, 2200 }), table.freeze({ 25, 22000 }),
			table.freeze({ 50, 105000 }), table.freeze({ 75, 400000 }), table.freeze({ 100, 1600000 }), table.freeze({ 125, 10500000 }),
			table.freeze({ 150, 87000000 }), table.freeze({ 175, 860000000 }), table.freeze({ 200, 8.9e9 }), table.freeze({ 225, 1e11 }),
			table.freeze({ 250, 2e12 }), table.freeze({ 275, 2e14 }), table.freeze({ 300, 8e15 }),
		}),
		PowerAfter = 1.15,
		Kinds = table.freeze({
			Normal = table.freeze({ Name = "Pedreira", Hint = "Quebre tudo", Rocks = 3, Weight = 50, Life = 1 }),
			Swarm = table.freeze({ Name = "Pedrinhas", Hint = "Um monte de pedra pequena", Rocks = 6, Weight = 16, Life = 0.85 }),
			Big = table.freeze({ Name = "Pedregulho", Hint = "Bata no ponto que brilha", Rocks = 1, Weight = 14, Life = 1.25, Spots = 3 }),
			Vault = table.freeze({ Name = "Cofre", Hint = "Tesouro triplo!", Rocks = 2, Weight = 9, Life = 0.9 }),
			Cave = table.freeze({ Name = "Desabamento", Hint = "Fuja da sombra no chão", Rocks = 3, Weight = 11, Life = 0.85, Falls = true }),
			Boss = table.freeze({ Name = "Rochedo", Hint = "Acerte o ponto que brilha e fuja das sombras", Rocks = 1, Weight = 0, Life = 1, Spots = 3, Falls = true }),
			-- Só no fundo: From = primeiro andar em que aparece (e onde sempre aparece na primeira visita).
			Queue = table.freeze({ Name = "Fila do Pão", Hint = "Quebre na ordem dos números", Rocks = 4, Weight = 22, Life = 1.05, From = 251, Turns = true }),
			Jelly = table.freeze({ Name = "Gelatina", Hint = "Cada uma vira duas!", Rocks = 2, Weight = 22, Life = 0.55, From = 264, Split = 0.5 }),
			Nap = table.freeze({ Name = "Soneca", Hint = "Pedra esquecida dorme e cresce", Rocks = 3, Weight = 20, Life = 1, From = 278,
				Heal = table.freeze({ After = 2.4, Every = 0.6, Part = 0.08 }) }),
		}),
		Rarities = table.freeze({
			table.freeze({ Name = "Comum", Weight = 60, Color = "#C9D1D6" }), table.freeze({ Name = "Rara", Weight = 30, Color = "#5AB8FF" }),
			table.freeze({ Name = "Épica", Weight = 10, Color = "#FFB52E" }),
		}),
		-- Max = quantas vezes a mesma carta pode sair numa descida (nil = sem limite).
		Cards = table.freeze({
			table.freeze({ Id = "Arm", Name = "Braço de Broca", Text = "+30% de força", Rarity = 1, Max = 5, Icon = "bolt" }),
			table.freeze({ Id = "Clock", Name = "Relógio de Bolso", Text = "+15 segundos agora", Rarity = 1, Icon = "clock" }),
			table.freeze({ Id = "Coffee", Name = "Café de Pedra", Text = "+1,5 s a cada andar", Rarity = 1, Max = 3, Icon = "coffee" }),
			table.freeze({ Id = "Shell", Name = "Casca de Ovo", Text = "Pedras 15% mais fracas", Rarity = 1, Max = 3, Icon = "egg" }),
			table.freeze({ Id = "Spark", Name = "Estilhaço", Text = "Pedra quebrada machuca as outras", Rarity = 1, Max = 2, Icon = "burst" }),
			table.freeze({ Id = "Pan", Name = "Capacete de Panela", Text = "Desabamento não te deixa tonto. +10% de força", Rarity = 1, Max = 1, Icon = "helmet" }),
			table.freeze({ Id = "Rabbit", Name = "Pé de Coelho", Text = "+25% de tesouro e mais cofres", Rarity = 1, Max = 2, Icon = "bunny" }),
			table.freeze({ Id = "Dynamite", Name = "Dinamite de Festa", Text = "Pedras já chegam com 20% a menos", Rarity = 2, Max = 2, Icon = "dynamite" }),
			table.freeze({ Id = "Echo", Name = "Golpe em Eco", Text = "Cada 5º golpe vale por 3", Rarity = 2, Max = 2, Icon = "echo" }),
			table.freeze({ Id = "Snow", Name = "Bola de Neve", Text = "+3% de força por andar descido", Rarity = 2, Max = 2, Icon = "snow" }),
			table.freeze({ Id = "Eye", Name = "Olho Clínico", Text = "10% dos golpes saem triplos. Ponto fraco dói mais", Rarity = 2, Max = 2, Icon = "eye" }),
			table.freeze({ Id = "Express", Name = "Elevador Expresso", Text = "Desce 3 andares de uma vez", Rarity = 2, Icon = "lift" }),
			table.freeze({ Id = "Wind", Name = "Segundo Fôlego", Text = "Quando o tempo acabar, ganhe mais 20 s", Rarity = 3, Max = 1, Icon = "wind" }),
			table.freeze({ Id = "Friend", Name = "Amigo Imaginário", Text = "Um fantasminha bate junto com você", Rarity = 3, Max = 2, Icon = "ghost" }),
			table.freeze({ Id = "Glass", Name = "Tudo ou Nada", Text = "Dobro de força, 2 s a menos por andar", Rarity = 3, Max = 1, Icon = "dice" }),
			table.freeze({ Id = "SixSeven", Name = "Golpe 67", Text = "Cada 67º golpe quebra a pedra na hora", Rarity = 3, Max = 1, Icon = "sixseven" }),
		}),
		Effects = table.freeze({ Arm = 0.3, Clock = 15, Coffee = 1.5, Shell = 0.15, Spark = 0.25, Pan = 0.1, Rabbit = 0.25, Dynamite = 0.2, Echo = 2,
			EchoEvery = 5, Snow = 0.03, EyeChance = 0.1, EyeFactor = 3, EyeSpot = 1, Express = 3, Wind = 20, Friend = 0.3, Glass = 1, GlassTime = 2,
			SixSeven = 67, SixSevenBoss = 12 }),
		-- Toupeira Toninha: às vezes aparece na parada com uma troca no lugar da carta.
		Mole = "Toupeira Toninha",
		Deals = table.freeze({
			table.freeze({ Id = "Epic", Text = "Metade do tesouro por esta carta", Treasure = 0.5, Card = 3 }),
			table.freeze({ Id = "Time", Text = "Um terço do tesouro por 30 segundos", Treasure = 1 / 3, Seconds = 30 }),
			table.freeze({ Id = "Double", Text = "12 segundos por mais meio tesouro", Cost = 12, Gain = 0.5 }),
		}),
		-- Uma página do diário a cada Rochedo vencido. World = mundo que passa por cima.
		Rooms = table.freeze({
			table.freeze({ World = "TerraNova", Title = "Dia 1", Text = "Cavei este buraco para fugir de uma reunião. Ela ainda não acabou. Assinado: V." }),
			table.freeze({ World = "Vulkar", Title = "Dia 9", Text = "Achei uma pedra com cara de brava. Chamei de Rochedo. Ele fechou a cara. Já era fechada." }),
			table.freeze({ World = "Cryon", Title = "Dia 40", Text = "O café acabou. Aprendi a fazer café de pedra. Não recomendo. Recomendo um pouco." }),
			table.freeze({ World = "Nebulon", Title = "Dia 88", Text = "Cem andares! Fiz um bolo para comemorar. A toupeira comeu o bolo. E as velas." }),
			table.freeze({ World = "Lanchonia", Title = "Dia 131", Text = "Caiu um hambúrguer do teto. Acho que passei por baixo de um planeta-lanche. Foi um bom dia." }),
			table.freeze({ World = "Banhonia", Title = "Dia 160", Text = "Está pingando água de banho. Meu neto prometeu que nunca vai cavar tão fundo. Ele fala demais." }),
			table.freeze({ World = "Recreio", Title = "Dia 202", Text = "Meu neto tirou dez na escola de robôs! Mandei uma antena nova de presente. Será que serviu?" }),
			table.freeze({ World = "Pixelonia", Title = "Dia 256", Text = "O Rochedo joga pedra, papel e tesoura comigo. Ele só escolhe pedra. Eu só escolho papel." }),
			table.freeze({ World = "Pijamia", Title = "Dia 300", Text = "Tricotei um cobertor de trezentos metros, um para cada andar. Aqui embaixo é frio e quentinho." }),
			table.freeze({ World = "Festolandia", Title = "Dia 365", Text = "Hoje faz um ano. Será que ele lembra de mim? Deixei a luz acesa no andar 300." }),
			table.freeze({ World = "Brainrot", Title = "Dia ???", Text = "Ouço batidas lá em cima. Alguém está descendo! Vou pôr mais água no feijão." }),
			table.freeze({ World = "Brainrot", Title = "O fundo", Text = "Sou a Vó ÓRBITA. O ORBI é meu neto. Entre, coma, e diga a ele que a reunião pode acabar sem mim." }),
		}),
		-- Bilhetes da Vó: um a cada parada do trecho final, entre um Rochedo e outro.
		Notes = table.freeze({
			table.freeze({ Depth = 255, Text = "Vizinho novo? Faça silêncio depois das dez. As pedras acordam cedo. Vó Órbita, apto. 300." }),
			table.freeze({ Depth = 260, Text = "As pedras fazem fila para o pão. Se furar a fila, a de óculos reclama." }),
			table.freeze({ Depth = 265, Text = "Fiz gelatina. Ficou viva. Não conte para a vigilância sanitária." }),
			table.freeze({ Depth = 270, Text = "Se vir a Toninha, diga que ela me deve um bolo. E as velas." }),
			table.freeze({ Depth = 280, Text = "Hora da soneca aqui embaixo. Quem acordar uma pedra põe para dormir de novo." }),
			table.freeze({ Depth = 285, Text = "Está frio? O cachecol está quase pronto. Falta só a ponta." }),
			table.freeze({ Depth = 290, Text = "Limpe os pés no tapete. O tapete é o andar inteiro." }),
			table.freeze({ Depth = 295, Text = "Já pus a mesa. São três pratos: um meu, um do ORBI e um seu." }),
		}),
		-- O último Rochedo fala enquanto apanha: a frase aparece quando a vida dele chega a Life.
		LastWords = table.freeze({
			table.freeze({ Life = 1, Text = "Sou o porteiro. Tem hora marcada?" }), table.freeze({ Life = 0.75, Text = "Visita só com a lista na mão!" }),
			table.freeze({ Life = 0.5, Text = "Espera. Isso no seu sapato é barro?" }), table.freeze({ Life = 0.25, Text = "Você é amigo do netinho dela?" }),
			table.freeze({ Life = 0.08, Text = "Por que não falou antes? Pode entrar..." }),
		}),
		-- Desafio do dia: a mesma descida para todo mundo, com força igual para todos. Não dá
		-- Núcleos, Créditos nem recorde: só Selos, que liberam chapéus (Config.Hats).
		-- Rules troca as regras acima; o resto vem de shared/PitDaily.luau.
		Daily = table.freeze({
			Tries = 3, Power = 100, Base = 32, Growth = 1.09, -- força pedida = Base × Growth ^ andar
			Stamps = table.freeze({ 8, 16, 26 }), -- andares do dia que valem o 1º, o 2º e o 3º Selo
			Rules = table.freeze({ Boss = 10, StartTime = 50, FloorTime = 6, BossTime = 12, DealChance = 0,
				Exclude = table.freeze({ Rabbit = true }), From = table.freeze({ Queue = 3, Jelly = 6, Nap = 11 }), Weights = table.freeze({ Vault = 0 }) }),
			-- Um tempero por dia, na ordem, sempre igual para todos.
			Twists = table.freeze({
				table.freeze({ Name = "Dia da Fila", Text = "Filas por toda parte", Icon = "book", Weights = table.freeze({ Queue = 5 }) }),
				table.freeze({ Name = "Dia do Eco", Text = "Você começa com Golpe em Eco", Icon = "echo", Cards = table.freeze({ Echo = 1 }) }),
				table.freeze({ Name = "Relógio Nervoso", Text = "Começa com 25 s, mas cada andar dá 2 s a mais", Icon = "clock", StartTime = 25, FloorTime = 8 }),
				table.freeze({ Name = "Dia da Gelatina", Text = "Quase tudo vira dois", Icon = "burst", Weights = table.freeze({ Jelly = 5 }) }),
				table.freeze({ Name = "Chuva de Pedra", Text = "Cai pedra do teto em todos os andares", Icon = "helmet", FallsAll = true }),
				table.freeze({ Name = "Dia 67", Text = "Você começa com o Golpe 67", Icon = "sixseven", Cards = table.freeze({ SixSeven = 1 }) }),
				table.freeze({ Name = "Carta Dobrada", Text = "Cada carta escolhida vale por duas", Icon = "dice", Double = true }),
			}),
		}),
		-- Presente da Vó, para quem chega ao fundo: poder permanente e um cachecol à vista de todos.
		Scarf = table.freeze({ Name = "Cachecol da Vó", Power = 0.25 }),
	}),
	-- Pedidos da Vó: do andar From em diante ela liga pedindo ingredientes, um de cada vez,
	-- cada um em um mundo. Wait = segundos de jogo entre um pedido e o próximo.
	Pot = table.freeze({
		Name = "Feijoada da Vó", From = 250, Wait = 180, RewardOres = 10,
		Items = table.freeze({
			table.freeze({ Name = "Feijão-preto", Ore = "Obsidian", Count = 30, Say = "Feijão bom é feijão-preto. Traga obsidiana: cozinha em três dias." }),
			table.freeze({ Name = "Pimenta", Ore = "Emberite", Count = 25, Say = "Está sem graça. Me vê uma pimenta de Vulkar, daquelas que acendem." }),
			table.freeze({ Name = "Couve", Ore = "Emerald", Count = 30, Say = "Esmeralda bem picadinha passa por couve. Ninguém nunca reclamou." }),
			table.freeze({ Name = "Gelo do suco", Ore = "Frostite", Count = 25, Say = "O suco esquentou. Vá a Cryon e traga gelo. Com luva, menino!" }),
			table.freeze({ Name = "Bacon", Ore = "Baconio", Count = 30, Say = "Lanchônia tem o melhor bacônio da galáxia. Peça sem mostarda." }),
			table.freeze({ Name = "Sal estelar", Ore = "Prismite", Count = 25, Say = "Uma pitada de prisma de Nebulon. Pitada de vó: uns vinte e cinco." }),
			table.freeze({ Name = "Espuma da louça", Ore = "Espumita", Count = 30, Say = "Quem come lava. Já traz a espuma de Banhônia." }),
			table.freeze({ Name = "Giz do cardápio", Ore = "Gizita", Count = 25, Say = "Vou escrever o cardápio na parede. Pegue giz no Recreio, do branco." }),
			table.freeze({ Name = "Arroz de oito bits", Ore = "Pixelita", Count = 30, Say = "Arroz soltinho, só em Pixelônia. Cada grão tem quatro cantos." }),
			table.freeze({ Name = "Toalha de mesa", Ore = "Cobertita", Count = 25, Say = "A toalha está na lavanderia. Um cobertor de Pijâmia quebra o galho." }),
			table.freeze({ Name = "Sobremesa", Ore = "Brigadeirita", Count = 30, Say = "Brigadeiro da Festolândia. Traga trinta: vinte e oito vão chegar." }),
			table.freeze({ Name = "Tempero secreto", Ore = "SixSevenium", Count = 40, Say = "O último é segredo. Começa com seis e termina com sete." }),
		}),
	}),
	-- Chapéus: só enfeite, à vista de todos. Stamps = Selos do desafio do dia; Pot = panela completa.
	Hats = table.freeze({
		table.freeze({ Id = "Cone", Name = "Cone de Obra", Stamps = 1, Color = "#F26B1D" }),
		table.freeze({ Id = "Propeller", Name = "Boné de Hélice", Stamps = 6, Color = "#3E8FE0" }),
		table.freeze({ Id = "Duck", Name = "Pato de Banho", Stamps = 15, Color = "#FFD23F" }),
		table.freeze({ Id = "Toast", Name = "Torrada Quente", Stamps = 30, Color = "#C98B5B" }),
		table.freeze({ Id = "Boulder", Name = "Rochedo Mirim", Stamps = 50, Color = "#6D7480" }),
		table.freeze({ Id = "Crown67", Name = "Coroa 67", Stamps = 80, Color = "#FF7EB6" }),
		table.freeze({ Id = "Pan", Name = "Panela da Vó", Pot = true, Color = "#C2412D" }),
	}),
	-- Constelações: estrelas permanentes compradas com Núcleos (só o Buraco dá). Cada uma
	-- pede a anterior da mesma constelação; Complete vale ao acender todas.
	Sky = table.freeze({
		table.freeze({ Id = "Cat", Name = "Gato Maior", Detail = "Força", Color = "#FFB454", Stars = table.freeze({
			table.freeze({ Id = "Cat1", Cost = 10, Power = 0.05, Text = "+5% de poder" }),
			table.freeze({ Id = "Cat2", Cost = 40, Power = 0.05, Text = "+5% de poder" }),
			table.freeze({ Id = "Cat3", Cost = 120, Power = 0.08, Text = "+8% de poder" }),
			table.freeze({ Id = "Cat4", Cost = 350, Power = 0.08, Text = "+8% de poder" }),
			table.freeze({ Id = "Cat5", Cost = 1000, Power = 0.12, Text = "+12% de poder" }),
			table.freeze({ Id = "Cat6", Cost = 2800, Power = 0.12, Text = "+12% de poder" }),
		}), Complete = table.freeze({ Power = 0.2, Text = "+20% de poder" }) }),
		table.freeze({ Id = "Mole", Name = "Toupeira do Norte", Detail = "Buraco Sem Fundo", Color = "#B58CFF", Stars = table.freeze({
			table.freeze({ Id = "Mole1", Cost = 10, PitTime = 10, Text = "Descida começa com 10 s a mais" }),
			table.freeze({ Id = "Mole2", Cost = 40, PitReroll = 1, Text = "Troque as cartas uma vez por descida" }),
			table.freeze({ Id = "Mole3", Cost = 120, PitTreasure = 0.25, Text = "+25% de tesouro" }),
			table.freeze({ Id = "Mole4", Cost = 350, PitFloor = 0.5, Text = "+0,5 s a cada andar" }),
			table.freeze({ Id = "Mole5", Cost = 1000, PitKeep = 0.25, Text = "Guarda 75% do tesouro se o tempo acabar" }),
			table.freeze({ Id = "Mole6", Cost = 2800, PitCard = 1, Text = "Comece a descida com uma carta" }),
		}), Complete = table.freeze({ PitChoices = 1, Text = "Quatro cartas para escolher" }) }),
		table.freeze({ Id = "Pig", Name = "Porquinho", Detail = "Riqueza", Color = "#6FE3A5", Stars = table.freeze({
			table.freeze({ Id = "Pig1", Cost = 10, Sale = 0.05, Text = "+5% nas vendas" }),
			table.freeze({ Id = "Pig2", Cost = 40, Capacity = 0.1, Text = "+10% de carga" }),
			table.freeze({ Id = "Pig3", Cost = 120, Trips = 1, Text = "Mais uma expedição ao mesmo tempo" }),
			table.freeze({ Id = "Pig4", Cost = 350, Gold = 0.5, Text = "Veios dourados 50% mais comuns" }),
			table.freeze({ Id = "Pig5", Cost = 1000, Sale = 0.1, Text = "+10% nas vendas" }),
			table.freeze({ Id = "Pig6", Cost = 2800, Crack = 0.5, Text = "Rachadura vale o dobro" }),
		}), Complete = table.freeze({ Sale = 0.15, Text = "+15% nas vendas" }) }),
	}),
	-- Expedições: pets que não estão equipados trabalham sozinhos, também com o jogador
	-- fora do jogo. O prêmio é calculado na partida e espera para sempre: ninguém perde
	-- nada por demorar a voltar. Pay = Rate × minutos × OresPerMinute × melhor minério.
	Expeditions = table.freeze({
		Zone = "West", Slots = 2, OresPerMinute = 4, LevelPay = 0.2,
		Options = table.freeze({
			table.freeze({ Id = "Walk", Name = "Passeio", Minutes = 15, Rate = 1, Cores = 1 }),
			table.freeze({ Id = "Trip", Name = "Viagem", Minutes = 60, Rate = 0.8, Cores = 4 }),
			table.freeze({ Id = "Quest", Name = "Aventura", Minutes = 240, Rate = 0.55, Cores = 12 }),
			table.freeze({ Id = "Camp", Name = "Acampamento", Minutes = 480, Rate = 0.4, Cores = 20 }),
		}),
		RarityPay = table.freeze({ Comum = 1, Incomum = 1.15, Raro = 1.3, ["Épico"] = 1.5, ["Lendário"] = 1.8, Secreto = 2.2 }),
	}),
	-- Renascimento (pedido do usuário; valores são hipótese para testes).
	-- Reinicia Créditos, carga, ferramentas, mochilas e treino; mantém pets,
	-- nível, XP, missões e Fragmentos. Cada renascimento soma bônus na venda.
	Rebirth = table.freeze({
		BaseCost = 50000, Growth = 3, -- custo = BaseCost × Growth ^ renascimentos
		SaleBonus = 0.25, -- +25% de Créditos por venda, por renascimento
	}),
	-- Top 50 global (docs/GDD.md, "Top 50 global"). Só apresentação: não dá prêmio.
	-- Store = nome do OrderedDataStore; Snapshot = campo do estado do jogador;
	-- o maior valor vence e valor 0 nunca entra no ranking.
	Ranking = table.freeze({
		Size = 50,
		Categories = table.freeze({
			table.freeze({ Id = "Lifetime", Store = "Lifetime", Snapshot = "LifetimeCredits", Name = "Mais ricos",
				Detail = "Créditos ganhos em toda a vida", Kind = "credits", Icon = "coin", Color = "#F2B632" }),
			table.freeze({ Id = "Rebirths", Store = "Rebirths", Snapshot = "Rebirths", Name = "Mais renascidos",
				Detail = "Quantas vezes renasceu", Kind = "count", Icon = "rebirth", Color = "#4FB3A5" }),
			table.freeze({ Id = "PlayTime", Store = "PlayTime", Snapshot = "PlaySeconds", Name = "Mais tempo de jogo",
				Detail = "Horas minerando pela galáxia", Kind = "time", Icon = "clock", Color = "#FF7EB6" }),
			table.freeze({ Id = "Depth", Store = "Depth", Snapshot = "PitBest", Name = "Mais fundo",
				Detail = "Andar mais fundo do Buraco Sem Fundo", Kind = "floor", Icon = "pit", Color = "#9B7BFF" }),
			-- Um ranking novo por dia (UTC). O valor junta andar e pedaço do andar seguinte: 1237 = andar 12 e 37%.
			table.freeze({ Id = "Daily", Store = "Daily", Snapshot = "DailyScore", Name = "Desafio do dia", Daily = true,
				Detail = "Melhor descida de hoje. Todos com a mesma força", Kind = "daily", Icon = "daily", Color = "#5AB8FF" }),
		}),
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
	AutoSell = table.freeze({ Level = 5, Rate = 0.9 }),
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
			PerLevel = 0.1, Costs = table.freeze({ 3, 5, 8, 12, 17, 24, 32, 42 }), Color = "#22E1FF", Icon = "pack" }),
		table.freeze({ Id = "Sale", Name = "Contrato Premium", Effect = "de Créditos nas vendas", Short = "vendas",
			PerLevel = 0.05, Costs = table.freeze({ 3, 5, 8, 12, 17, 24, 32, 42 }), Color = "#FFC531", Icon = "coin" }),
		table.freeze({ Id = "Power", Name = "Núcleo Estelar", Effect = "de poder de mineração", Short = "poder",
			PerLevel = 0.05, Costs = table.freeze({ 3, 5, 8, 12, 17, 24, 32, 42 }), Color = "#A65BFF", Icon = "bolt" }),
	}),
	-- Preferências do jogador que o servidor aceita salvar (só booleanos).
	ClientSettings = table.freeze({
		"GalaxyReduceMotion", "GalaxyMute", "GalaxyHideDamage", "GalaxyHideOrePlates",
		"GalaxyHideDust", "GalaxyHideGuide", "GalaxyLowGraphics", "GalaxyHideTrail", "GalaxyMuteMusic",
		"GalaxyShowRadar",
	}),
	-- Espaços de pet equipados: 1 no início e mais por nível de explorador
	-- (GDD: segundo espaço no nível 4). O passe "Espaços de Pet" soma PassBonus.
	-- Os bônus de poder dos pets equipados são somados e limitados a BonusCap (+230.000%).
	PetSlots = table.freeze({
		Base = 1,
		ByLevel = table.freeze({ { Level = 4, Slots = 2 }, { Level = 8, Slots = 3 } }),
		-- +100% no GDD original; +500% com Nebulon; +170.000% com os pets de Brainrot
		-- (três melhores de Cristal: 1,5 × (670 + 270 + 190) = 1.695); +230.000% com a fusão,
		-- para caberem os três melhores da Galáxia: 2 × 1.130 = 2.260.
		BonusCap = 2300,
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
		table.freeze({ Id = "West", Name = "Abismo do Oeste", Color = "#FF4D8D", Price = 18000, Level = 3, Requires = "East",
			Ores = table.freeze({ "Ruby", "Obsidian", "Diamond" }),
			Center = table.freeze({ -105, -134 }), Size = table.freeze({ 42, 32 }), Exit = table.freeze({ -70, -134 }),
			Description = "Rubi solar, obsidiana negra e diamante galáctico." }),
		-- Planetas: cada um é uma área liberada no Hangar (mesma validação de nível,
		-- preço e área anterior). Center/Size = ilha inteira; quem estiver lá sem a
		-- licença volta para Terra Nova (Exit). NoWalls: sem paredes de barreira.
		-- Guardian = quem é preciso vencer antes; Depth = andar do Buraco Sem Fundo a alcançar.
		table.freeze({ Id = "Vulkar", Name = "Vulkar", Planet = "Vulkar", Color = "#FF6A2A", Price = 3500000, Level = 8,
			Requires = "West", Guardian = "TerraNova", Depth = 25, NoWalls = true,
			Ores = table.freeze({ "Emberite", "Magmite", "Pyronium" }),
			Center = table.freeze({ 2400, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta vulcânico: brasa vulcânica, magmita e pirônio." }),
		table.freeze({ Id = "Cryon", Name = "Cryon", Planet = "Cryon", Color = "#4FC3FF", Price = 63000000, Level = 12,
			Requires = "Vulkar", Guardian = "Vulkar", Depth = 50, NoWalls = true,
			Ores = table.freeze({ "Frostite", "Cryolite", "Aurorium" }),
			Center = table.freeze({ 4800, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta congelado: gelita, criolita e aurório." }),
		table.freeze({ Id = "Nebulon", Name = "Nebulon", Planet = "Nebulon", Color = "#C04BFF", Price = 370000000, Level = 16,
			Requires = "Cryon", Guardian = "Cryon", Depth = 75, NoWalls = true,
			Ores = table.freeze({ "Prismite", "Voidstone", "Asterite" }),
			Center = table.freeze({ 7200, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta misterioso: prismita, pedra do vazio e asterita." }),
		table.freeze({ Id = "Lanchonia", Name = "Lanchônia", Planet = "Lanchonia", Color = "#FFB52E", Price = 1900000000, Level = 20,
			Requires = "Nebulon", Guardian = "Nebulon", Depth = 100, NoWalls = true,
			Ores = table.freeze({ "Queijita", "Ketchupita", "Baconio" }),
			Center = table.freeze({ 12000, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-lanche: queijita, ketchupita e bacônio." }),
		table.freeze({ Id = "Banhonia", Name = "Banhônia", Planet = "Banhonia", Color = "#38C6D9", Price = 15000000000, Level = 24,
			Requires = "Lanchonia", Guardian = "Lanchonia", Depth = 125, NoWalls = true,
			Ores = table.freeze({ "Sabonita", "Espumita", "Patolita" }),
			Center = table.freeze({ 14400, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-banheiro: sabonita, espumita e patolita." }),
		table.freeze({ Id = "Recreio", Name = "Recreio", Planet = "Recreio", Color = "#4F8FE8", Price = 130000000000, Level = 28,
			Requires = "Banhonia", Guardian = "Banhonia", Depth = 150, NoWalls = true,
			Ores = table.freeze({ "Borrachita", "Gizita", "Notadez" }),
			Center = table.freeze({ 16800, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-escola: borrachita, gizita e notadezita." }),
		table.freeze({ Id = "Pixelonia", Name = "Pixelônia", Planet = "Pixelonia", Color = "#8CE03A", Price = 1300000000000, Level = 32,
			Requires = "Recreio", Guardian = "Recreio", Depth = 175, NoWalls = true,
			Ores = table.freeze({ "Moedita", "Pixelita", "Vidaextrita" }),
			Center = table.freeze({ 19200, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-fliperama: moedita, pixelita e vidaextrita." }),
		table.freeze({ Id = "Pijamia", Name = "Pijâmia", Planet = "Pijamia", Color = "#A79BFF", Price = 14000000000000, Level = 36,
			Requires = "Pixelonia", Guardian = "Pixelonia", Depth = 200, NoWalls = true,
			Ores = table.freeze({ "Travesseirita", "Cobertita", "Sonhonita" }),
			Center = table.freeze({ 21600, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-pijama: travesseirita, cobertita e sonhonita." }),
		table.freeze({ Id = "Festolandia", Name = "Festolândia", Planet = "Festolandia", Color = "#F0443E", Price = 150000000000000, Level = 40,
			Requires = "Pijamia", Guardian = "Pijamia", Depth = 225, NoWalls = true,
			Ores = table.freeze({ "Confetita", "Balonita", "Brigadeirita" }),
			Center = table.freeze({ 24000, 0 }), Size = table.freeze({ 340, 340 }), Exit = table.freeze({ 0, 8 }),
			Description = "Planeta-festa: confetita, balonita e brigadeirita." }),
		table.freeze({ Id = "Brainrot", Name = "Brainrot", Planet = "Brainrot", Color = "#FF7EB6", Price = 2000000000000000, Level = 44,
			Requires = "Festolandia", Guardian = "Festolandia", Depth = 250, NoWalls = true,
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
		table.freeze({ Id = "Lanchonia", Name = "Lanchônia", Subtitle = "Planeta-lanche", Color = "#FFB52E", Zone = "Lanchonia",
			Origin = table.freeze({ 12000, 0 }) }),
		table.freeze({ Id = "Banhonia", Name = "Banhônia", Subtitle = "Planeta-banheiro", Color = "#38C6D9", Zone = "Banhonia",
			Origin = table.freeze({ 14400, 0 }) }),
		table.freeze({ Id = "Recreio", Name = "Recreio", Subtitle = "Planeta-escola", Color = "#4F8FE8", Zone = "Recreio",
			Origin = table.freeze({ 16800, 0 }) }),
		table.freeze({ Id = "Pixelonia", Name = "Pixelônia", Subtitle = "Planeta-fliperama", Color = "#8CE03A", Zone = "Pixelonia",
			Origin = table.freeze({ 19200, 0 }) }),
		table.freeze({ Id = "Pijamia", Name = "Pijâmia", Subtitle = "Planeta-pijama", Color = "#A79BFF", Zone = "Pijamia",
			Origin = table.freeze({ 21600, 0 }) }),
		table.freeze({ Id = "Festolandia", Name = "Festolândia", Subtitle = "Planeta-festa", Color = "#F0443E", Zone = "Festolandia",
			Origin = table.freeze({ 24000, 0 }) }),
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
		table.freeze({ Id = "Dust21", Name = "Poeira de Cinzas", Capacity = 4300, PowerCap = 185, Price = 9800000, Color = "#FF6A2A", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust22", Name = "Poeira de Lava", Capacity = 5100, PowerCap = 203, Price = 16000000, Color = "#FF3B1F", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust23", Name = "Poeira Ígnea", Capacity = 6000, PowerCap = 222, Price = 26000000, Color = "#FFD23F", Planet = "Vulkar" }),
		table.freeze({ Id = "Dust24", Name = "Poeira de Geada", Capacity = 7000, PowerCap = 242, Price = 87000000, Color = "#9FE8FF", Planet = "Cryon" }),
		table.freeze({ Id = "Dust25", Name = "Poeira Glacial", Capacity = 8200, PowerCap = 263, Price = 120000000, Color = "#4FC3FF", Planet = "Cryon" }),
		table.freeze({ Id = "Dust26", Name = "Poeira Boreal", Capacity = 9600, PowerCap = 285, Price = 180000000, Color = "#7CFFCB", Planet = "Cryon" }),
		table.freeze({ Id = "Dust27", Name = "Poeira Prismática", Capacity = 11200, PowerCap = 308, Price = 410000000, Color = "#FF7BF2", Planet = "Nebulon" }),
		table.freeze({ Id = "Dust28", Name = "Poeira do Vazio", Capacity = 13000, PowerCap = 332, Price = 560000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		table.freeze({ Id = "Dust29", Name = "Poeira de Asterita", Capacity = 15000, PowerCap = 357, Price = 780000000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Mundos divertidos: Look = modelo próprio em client/CharacterModels.
		table.freeze({ Id = "Dust34", Name = "Poeira Salsichau", Capacity = 19000, PowerCap = 385, Price = 2000000000, Color = "#E8843C", Planet = "Lanchonia", Look = "hotdog" }),
		table.freeze({ Id = "Dust35", Name = "Poeira Fritouriço", Capacity = 22500, PowerCap = 410, Price = 2700000000, Color = "#F2C230", Planet = "Lanchonia", Look = "fries" }),
		table.freeze({ Id = "Dust36", Name = "Poeira Hipoburger", Capacity = 26500, PowerCap = 440, Price = 4100000000, Color = "#9A7FB5", Planet = "Lanchonia", Look = "hippo" }),
		table.freeze({ Id = "Dust37", Name = "Poeira Rei Coxinha", Capacity = 31000, PowerCap = 475, Price = 6500000000, Color = "#E39B3A", Planet = "Lanchonia", Look = "coxinha" }),
		table.freeze({ Id = "Dust38", Name = "Poeira Patonildo", Capacity = 37000, PowerCap = 510, Price = 16000000000, Color = "#FFD028", Planet = "Banhonia", Look = "duck" }),
		table.freeze({ Id = "Dust39", Name = "Poeira Papelúcio", Capacity = 43500, PowerCap = 550, Price = 24000000000, Color = "#F4F1EA", Planet = "Banhonia", Look = "mummy" }),
		table.freeze({ Id = "Dust40", Name = "Poeira Desentupolvo", Capacity = 51000, PowerCap = 590, Price = 44000000000, Color = "#D8483C", Planet = "Banhonia", Look = "plunger" }),
		table.freeze({ Id = "Dust41", Name = "Poeira Chuveirante", Capacity = 60000, PowerCap = 635, Price = 63000000000, Color = "#7FA8D8", Planet = "Banhonia", Look = "shower" }),
		table.freeze({ Id = "Dust42", Name = "Poeira Mochiluga", Capacity = 71000, PowerCap = 680, Price = 160000000000, Color = "#D8483C", Planet = "Recreio", Look = "turtle" }),
		table.freeze({ Id = "Dust43", Name = "Poeira Colacol", Capacity = 83000, PowerCap = 730, Price = 270000000000, Color = "#F6F6F2", Planet = "Recreio", Look = "glue" }),
		table.freeze({ Id = "Dust44", Name = "Poeira Dicionáguia", Capacity = 97000, PowerCap = 785, Price = 430000000000, Color = "#3F6FB0", Planet = "Recreio", Look = "book" }),
		table.freeze({ Id = "Dust45", Name = "Poeira Prova Surpresa", Capacity = 115000, PowerCap = 845, Price = 720000000000, Color = "#FDFBF2", Planet = "Recreio", Look = "exam" }),
		table.freeze({ Id = "Dust46", Name = "Poeira Controlagarto", Capacity = 125000, PowerCap = 900, Price = 1900000000000, Color = "#6BC24A", Planet = "Pixelonia", Look = "gamepad" }),
		table.freeze({ Id = "Dust47", Name = "Poeira Cartuchorro", Capacity = 138000, PowerCap = 960, Price = 3200000000000, Color = "#6E7686", Planet = "Pixelonia", Look = "cartridge" }),
		table.freeze({ Id = "Dust48", Name = "Poeira Miaupixel", Capacity = 153000, PowerCap = 1020, Price = 5000000000000, Color = "#F2A03C", Planet = "Pixelonia", Look = "voxelcat" }),
		table.freeze({ Id = "Dust49", Name = "Poeira Chefão Final", Capacity = 170000, PowerCap = 1090, Price = 8200000000000, Color = "#7A4FE0", Planet = "Pixelonia", Look = "boss" }),
		table.freeze({ Id = "Dust50", Name = "Poeira Contovelha", Capacity = 185000, PowerCap = 1160, Price = 17000000000000, Color = "#F4F1FF", Planet = "Pijamia", Look = "sheep" }),
		table.freeze({ Id = "Dust51", Name = "Poeira Abajuruja", Capacity = 205000, PowerCap = 1240, Price = 30000000000000, Color = "#FFD27A", Planet = "Pijamia", Look = "lamp" }),
		table.freeze({ Id = "Dust52", Name = "Poeira Bocejacaré", Capacity = 226000, PowerCap = 1320, Price = 48000000000000, Color = "#6DBE7B", Planet = "Pijamia", Look = "yawn" }),
		table.freeze({ Id = "Dust53", Name = "Poeira Monstro da Cama", Capacity = 250000, PowerCap = 1410, Price = 76000000000000, Color = "#6A56C8", Planet = "Pijamia", Look = "bedmonster" }),
		table.freeze({ Id = "Dust54", Name = "Poeira Bexigau", Capacity = 275000, PowerCap = 1500, Price = 160000000000000, Color = "#F0443E", Planet = "Festolandia", Look = "balloondog" }),
		table.freeze({ Id = "Dust55", Name = "Poeira Presentatu", Capacity = 305000, PowerCap = 1600, Price = 270000000000000, Color = "#35C2B0", Planet = "Festolandia", Look = "gift" }),
		table.freeze({ Id = "Dust56", Name = "Poeira Pinhacórnio", Capacity = 340000, PowerCap = 1710, Price = 440000000000000, Color = "#FF7BB8", Planet = "Festolandia", Look = "pinata" }),
		table.freeze({ Id = "Dust57", Name = "Poeira Bolossal", Capacity = 385000, PowerCap = 1830, Price = 680000000000000, Color = "#FFD9E6", Planet = "Festolandia", Look = "cake" }),
		table.freeze({ Id = "Dust30", Name = "Poeira Pombolini", Capacity = 420000, PowerCap = 2000, Price = 3000000000000000, Color = "#8C93A8", Planet = "Brainrot", Look = "pigeon" }),
		table.freeze({ Id = "Dust31", Name = "Poeira Sapoleone", Capacity = 500000, PowerCap = 2700, Price = 6800000000000000, Color = "#6CC24A", Planet = "Brainrot", Look = "toaster" }),
		table.freeze({ Id = "Dust32", Name = "Poeira Espaguetini", Capacity = 580000, PowerCap = 4000, Price = 20000000000000000, Color = "#E2574C", Planet = "Brainrot", Look = "octopus" }),
		table.freeze({ Id = "Dust33", Name = "Poeira 67", Capacity = 670000, PowerCap = 6700, Price = 68000000000000000, Color = "#FFD21F", Planet = "Brainrot", Look = "sixseven" }),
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
		Tool20 = table.freeze({ Name = "Perfurador Vulcânico", Kind = "Tool", Power = 7000, Price = 13000000, Color = "#FF6A2A", Planet = "Vulkar" }),
		Tool21 = table.freeze({ Name = "Martelo de Magma", Kind = "Tool", Power = 10000, Price = 21000000, Color = "#FF3B1F", Planet = "Vulkar" }),
		Tool22 = table.freeze({ Name = "Lança Piroclástica", Kind = "Tool", Power = 14000, Price = 33000000, Color = "#FFD23F", Planet = "Vulkar" }),
		Tool23 = table.freeze({ Name = "Broca Criogênica", Kind = "Tool", Power = 20000, Price = 110000000, Color = "#9FE8FF", Planet = "Cryon" }),
		Tool24 = table.freeze({ Name = "Pico de Gelo Eterno", Kind = "Tool", Power = 28000, Price = 150000000, Color = "#4FC3FF", Planet = "Cryon" }),
		Tool25 = table.freeze({ Name = "Emissor Boreal", Kind = "Tool", Power = 40000, Price = 210000000, Color = "#7CFFCB", Planet = "Cryon" }),
		Tool26 = table.freeze({ Name = "Cortador Prismático", Kind = "Tool", Power = 55000, Price = 510000000, Color = "#FF7BF2", Planet = "Nebulon" }),
		Tool27 = table.freeze({ Name = "Martelo do Vazio", Kind = "Tool", Power = 80000, Price = 700000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		Tool28 = table.freeze({ Name = "Emissor de Asterita", Kind = "Tool", Power = 115000, Price = 950000000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Mundos divertidos: Look = modelo próprio em client/CharacterModels.
		Tool33 = table.freeze({ Name = "Broca Salsichau", Kind = "Tool", Power = 170000, Price = 2600000000, Color = "#E8843C", Planet = "Lanchonia", Look = "hotdog" }),
		Tool34 = table.freeze({ Name = "Lâmina Sashimiau", Kind = "Tool", Power = 250000, Price = 3700000000, Color = "#FF8A5C", Planet = "Lanchonia", Look = "sushi" }),
		Tool35 = table.freeze({ Name = "Martelo Hipoburger", Kind = "Tool", Power = 370000, Price = 6100000000, Color = "#9A7FB5", Planet = "Lanchonia", Look = "hippo" }),
		Tool36 = table.freeze({ Name = "Picareta Coxinha Real", Kind = "Tool", Power = 550000, Price = 9500000000, Color = "#E39B3A", Planet = "Lanchonia", Look = "coxinha" }),
		Tool37 = table.freeze({ Name = "Emissor Patonildo", Kind = "Tool", Power = 900000, Price = 22000000000, Color = "#FFD028", Planet = "Banhonia", Look = "duck" }),
		Tool38 = table.freeze({ Name = "Broca Papelúcio", Kind = "Tool", Power = 1350000, Price = 41000000000, Color = "#F4F1EA", Planet = "Banhonia", Look = "mummy" }),
		Tool39 = table.freeze({ Name = "Martelo Desentupolvo", Kind = "Tool", Power = 2000000, Price = 58000000000, Color = "#D8483C", Planet = "Banhonia", Look = "plunger" }),
		Tool40 = table.freeze({ Name = "Emissor Chuveirante", Kind = "Tool", Power = 3000000, Price = 99000000000, Color = "#7FA8D8", Planet = "Banhonia", Look = "shower" }),
		Tool41 = table.freeze({ Name = "Broca Lapirafa", Kind = "Tool", Power = 4500000, Price = 250000000000, Color = "#FFC23A", Planet = "Recreio", Look = "pencil" }),
		Tool42 = table.freeze({ Name = "Martelo Colacol", Kind = "Tool", Power = 7000000, Price = 400000000000, Color = "#F6F6F2", Planet = "Recreio", Look = "glue" }),
		Tool43 = table.freeze({ Name = "Lâmina Dicionáguia", Kind = "Tool", Power = 11000000, Price = 670000000000, Color = "#3F6FB0", Planet = "Recreio", Look = "book" }),
		Tool44 = table.freeze({ Name = "Picareta Prova Surpresa", Kind = "Tool", Power = 16000000, Price = 990000000000, Color = "#FDFBF2", Planet = "Recreio", Look = "exam" }),
		Tool45 = table.freeze({ Name = "Martelo Joystinha", Kind = "Tool", Power = 24000000, Price = 2900000000000, Color = "#E23B3B", Planet = "Pixelonia", Look = "joystick" }),
		Tool46 = table.freeze({ Name = "Broca Cartuchorro", Kind = "Tool", Power = 37000000, Price = 4600000000000, Color = "#6E7686", Planet = "Pixelonia", Look = "cartridge" }),
		Tool47 = table.freeze({ Name = "Lâmina Miaupixel", Kind = "Tool", Power = 57000000, Price = 7800000000000, Color = "#F2A03C", Planet = "Pixelonia", Look = "voxelcat" }),
		Tool48 = table.freeze({ Name = "Picareta Chefão Final", Kind = "Tool", Power = 86000000, Price = 12000000000000, Color = "#7A4FE0", Planet = "Pixelonia", Look = "boss" }),
		Tool49 = table.freeze({ Name = "Martelo Pantufoca", Kind = "Tool", Power = 130000000, Price = 26000000000000, Color = "#F29CB8", Planet = "Pijamia", Look = "slipper" }),
		Tool50 = table.freeze({ Name = "Emissor Abajuruja", Kind = "Tool", Power = 200000000, Price = 42000000000000, Color = "#FFD27A", Planet = "Pijamia", Look = "lamp" }),
		Tool51 = table.freeze({ Name = "Broca Bocejacaré", Kind = "Tool", Power = 310000000, Price = 68000000000000, Color = "#6DBE7B", Planet = "Pijamia", Look = "yawn" }),
		Tool52 = table.freeze({ Name = "Picareta Monstro da Cama", Kind = "Tool", Power = 470000000, Price = 110000000000000, Color = "#6A56C8", Planet = "Pijamia", Look = "bedmonster" }),
		Tool53 = table.freeze({ Name = "Emissor Cornetucano", Kind = "Tool", Power = 720000000, Price = 250000000000000, Color = "#2B2F36", Planet = "Festolandia", Look = "toucan" }),
		Tool54 = table.freeze({ Name = "Martelo Presentatu", Kind = "Tool", Power = 1100000000, Price = 400000000000000, Color = "#35C2B0", Planet = "Festolandia", Look = "gift" }),
		Tool55 = table.freeze({ Name = "Lâmina Pinhacórnio", Kind = "Tool", Power = 1700000000, Price = 650000000000000, Color = "#FF7BB8", Planet = "Festolandia", Look = "pinata" }),
		Tool56 = table.freeze({ Name = "Picareta Bolossal", Kind = "Tool", Power = 2600000000, Price = 1000000000000000, Color = "#FFD9E6", Planet = "Festolandia", Look = "cake" }),
		Tool29 = table.freeze({ Name = "Martelo Sapoleone", Kind = "Tool", Power = 6700000000, Price = 4200000000000000, Color = "#6CC24A", Planet = "Brainrot", Look = "toaster" }),
		Tool30 = table.freeze({ Name = "Broca Espaguetini", Kind = "Tool", Power = 24000000000, Price = 11000000000000000, Color = "#E2574C", Planet = "Brainrot", Look = "octopus" }),
		Tool31 = table.freeze({ Name = "Emissor Vacalini", Kind = "Tool", Power = 110000000000, Price = 36000000000000000, Color = "#F2F0EA", Planet = "Brainrot", Look = "cowrocket" }),
		Tool32 = table.freeze({ Name = "Picareta 67", Kind = "Tool", Power = 670000000000, Price = 140000000000000000, Color = "#FFD21F", Planet = "Brainrot", Look = "sixseven" }),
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
		Pyronium = table.freeze({ Name = "Pirônio", Resistance = 130000, Weight = 18, Value = 72000, Color = "#FFD23F", Planet = "Vulkar" }),
		-- Cryon
		Frostite = table.freeze({ Name = "Gelita", Resistance = 180000, Weight = 20, Value = 115000, Color = "#9FE8FF", Planet = "Cryon" }),
		Cryolite = table.freeze({ Name = "Criolita", Resistance = 320000, Weight = 22, Value = 210000, Color = "#4FC3FF", Planet = "Cryon" }),
		Aurorium = table.freeze({ Name = "Aurório", Resistance = 550000, Weight = 25, Value = 370000, Color = "#7CFFCB", Planet = "Cryon" }),
		-- Nebulon
		Prismite = table.freeze({ Name = "Prismita", Resistance = 850000, Weight = 28, Value = 590000, Color = "#FF7BF2", Planet = "Nebulon" }),
		Voidstone = table.freeze({ Name = "Pedra do vazio", Resistance = 1400000, Weight = 32, Value = 1000000, Color = "#6B4BFF", Planet = "Nebulon" }),
		Asterite = table.freeze({ Name = "Asterita", Resistance = 2300000, Weight = 36, Value = 1800000, Color = "#FFF4B0", Planet = "Nebulon" }),
		-- Lanchônia
		Queijita = table.freeze({ Name = "Queijita", Resistance = 3200000, Weight = 45, Value = 3000000, Color = "#FFC02E", Planet = "Lanchonia" }),
		Ketchupita = table.freeze({ Name = "Ketchupita", Resistance = 6000000, Weight = 50, Value = 5800000, Color = "#E5382E", Planet = "Lanchonia" }),
		Baconio = table.freeze({ Name = "Bacônio", Resistance = 11000000, Weight = 56, Value = 12000000, Color = "#D9574A", Planet = "Lanchonia" }),
		-- Banhônia
		Sabonita = table.freeze({ Name = "Sabonita", Resistance = 22000000, Weight = 63, Value = 24000000, Color = "#F29CC4", Planet = "Banhonia" }),
		Espumita = table.freeze({ Name = "Espumita", Resistance = 45000000, Weight = 71, Value = 48000000, Color = "#CDF2FA", Planet = "Banhonia" }),
		Patolita = table.freeze({ Name = "Patolita", Resistance = 85000000, Weight = 80, Value = 95000000, Color = "#FFD028", Planet = "Banhonia" }),
		-- Recreio
		Borrachita = table.freeze({ Name = "Borrachita", Resistance = 180000000, Weight = 90, Value = 210000000, Color = "#F47C8E", Planet = "Recreio" }),
		Gizita = table.freeze({ Name = "Gizita", Resistance = 370000000, Weight = 102, Value = 430000000, Color = "#F3F3EC", Planet = "Recreio" }),
		Notadez = table.freeze({ Name = "Notadezita", Resistance = 720000000, Weight = 115, Value = 870000000, Color = "#E23B3B", Planet = "Recreio" }),
		-- Pixelônia
		Moedita = table.freeze({ Name = "Moedita", Resistance = 1600000000, Weight = 130, Value = 2000000000, Color = "#FFC93C", Planet = "Pixelonia" }),
		Pixelita = table.freeze({ Name = "Pixelita", Resistance = 3300000000, Weight = 146, Value = 4200000000, Color = "#37C8E8", Planet = "Pixelonia" }),
		Vidaextrita = table.freeze({ Name = "Vidaextrita", Resistance = 6600000000, Weight = 165, Value = 8600000000, Color = "#FF4F6D", Planet = "Pixelonia" }),
		-- Pijâmia
		Travesseirita = table.freeze({ Name = "Travesseirita", Resistance = 16000000000, Weight = 190, Value = 19000000000, Color = "#F4F1FF", Planet = "Pijamia" }),
		Cobertita = table.freeze({ Name = "Cobertita", Resistance = 32000000000, Weight = 215, Value = 39000000000, Color = "#7C8CF0", Planet = "Pijamia" }),
		Sonhonita = table.freeze({ Name = "Sonhonita", Resistance = 75000000000, Weight = 245, Value = 80000000000, Color = "#FFE08A", Planet = "Pijamia" }),
		-- Festolândia
		Confetita = table.freeze({ Name = "Confetita", Resistance = 155000000000, Weight = 290, Value = 205000000000, Color = "#35C2B0", Planet = "Festolandia" }),
		Balonita = table.freeze({ Name = "Balonita", Resistance = 310000000000, Weight = 325, Value = 360000000000, Color = "#F0443E", Planet = "Festolandia" }),
		Brigadeirita = table.freeze({ Name = "Brigadeirita", Resistance = 740000000000, Weight = 365, Value = 730000000000, Color = "#7A4327", Planet = "Festolandia" }),
		-- Brainrot: exagerados de propósito (último planeta).
		Bananite = table.freeze({ Name = "Bananita", Resistance = 1700000000000, Weight = 400, Value = 1900000000000, Color = "#FFD83D", Planet = "Brainrot" }),
		Auralite = table.freeze({ Name = "Auralita", Resistance = 10000000000000, Weight = 500, Value = 12000000000000, Color = "#B46CFF", Planet = "Brainrot" }),
		SixSevenium = table.freeze({ Name = "Sessentassetita", Resistance = 67000000000000, Weight = 670, Value = 67000000000000, Color = "#FF7EB6", Planet = "Brainrot" }),
	}),
})
