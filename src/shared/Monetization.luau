-- Configuração central da loja premium (Robux).
--
-- ONDE INSERIR OS IDS: troque o `Id = 0` de cada item pelo ID numérico criado no
-- Creator Hub (veja docs/MONETIZACAO.md). Enquanto o Id for 0, o item aparece como
-- "Indisponível" e nenhuma compra é oferecida.
--
-- Preços NÃO ficam aqui: a interface consulta o preço real no MarketplaceService.
-- Este módulo é replicado ao cliente; IDs de passes e produtos são públicos e não
-- são segredos. Todas as concessões são decididas no servidor
-- (src/server/MonetizationService.luau).
return table.freeze({
	-- Game Passes: benefícios permanentes, verificados no servidor a cada entrada.
	GamePasses = table.freeze({
		table.freeze({
			Key = "VIP", Id = 0, Name = "VIP Orion", Icon = "star", Color = "#FFC531",
			Benefit = "+10% de Créditos nas vendas, somado aos seus outros bônus, e etiqueta VIP dourada sobre o personagem.",
			SaleBonus = 0.10,
		}),
		table.freeze({
			Key = "PetSlots", Id = 0, Name = "Espaços de Pet +2", Icon = "pet", Color = "#FF6FB5",
			Benefit = "+2 espaços para equipar pets ao mesmo tempo. O bônus somado dos pets continua limitado a +230.000%.",
			ExtraSlots = 2,
		}),
		table.freeze({
			Key = "BigBackpack", Id = 0, Name = "Mochila Dimensional", Icon = "pack", Color = "#22E1FF",
			Benefit = "+50% de capacidade em qualquer mochila equipada, somado aos seus outros bônus.",
			CapacityBonus = 0.5,
		}),
		table.freeze({
			Key = "NebulaTrail", Id = 0, Name = "Rastro Nebuloso", Icon = "sparkle", Color = "#A65BFF",
			Benefit = "Cosmético: rastro de nebulosa atrás do personagem. Não altera regras. Pode ser desligado em Ajustes.",
		}),
	}),
	-- Developer Products: compras repetíveis, concedidas só por ProcessReceipt.
	Products = table.freeze({
		-- Não há pacote de Créditos: Créditos compram ovos aleatórios, e moeda que compra
		-- itens aleatórios não é vendida por Robux. Fragmentos só compram melhorias
		-- permanentes e determinísticas (Loja de Fragmentos), nunca ovos.
		table.freeze({
			Key = "FragmentPack", Id = 0, Kind = "Fragments", Name = "Pacote de Fragmentos", Icon = "star",
			Color = "#FF6FB5", Amount = 5,
		}),
		table.freeze({
			Key = "MiningBoost", Id = 0, Kind = "Boost", Boost = "Mining", Name = "Boost de Mineração", Icon = "bolt",
			Color = "#A65BFF", Multiplier = 2, Duration = 15 * 60, Note = "Não vale no Buraco.",
		}),
		table.freeze({
			Key = "CoinBoost", Id = 0, Kind = "Boost", Boost = "Coins", Name = "Boost de Créditos", Icon = "coin",
			Color = "#2EE59D", Multiplier = 2, Duration = 15 * 60, Note = "Não vale para missões e prêmios.",
		}),
	}),
	-- Boosts: o tempo só corre enquanto o jogador está no jogo (pausa ao sair) e
	-- é salvo com o progresso. Compras repetidas somam tempo até MaxBoostSeconds.
	MaxBoostSeconds = 4 * 60 * 60,
	-- Recibos já concedidos guardados no perfil (idempotência). Os mais antigos são
	-- descartados acima deste número; o Roblox só repete recibos não confirmados.
	ReceiptHistory = 200,
})
