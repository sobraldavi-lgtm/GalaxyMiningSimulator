-- Som e música. Enquanto Id = 0, o jogo toca a trilha própria (client/MusicScore.luau) e os
-- efeitos montados com sons que já vêm no Roblox. Para usar uma faixa da Creator Store,
-- troque o 0 pelo número do áudio: ele precisa ser público ou da conta dona do jogo, e se
-- não carregar o Output avisa e a trilha própria volta. Passo a passo em docs/AUDIO.md.
return table.freeze({
	MusicVolume = 0.5, EffectsVolume = 1,
	Music = table.freeze({
		TerraNova = { Id = 0, Volume = 0.4 },
		Vulkar = { Id = 0, Volume = 0.4 },
		Cryon = { Id = 0, Volume = 0.4 },
		Nebulon = { Id = 0, Volume = 0.4 },
		Lanchonia = { Id = 0, Volume = 0.4 },
		Banhonia = { Id = 0, Volume = 0.4 },
		Recreio = { Id = 0, Volume = 0.4 },
		Pixelonia = { Id = 0, Volume = 0.4 },
		Pijamia = { Id = 0, Volume = 0.4 },
		Festolandia = { Id = 0, Volume = 0.4 },
		Brainrot = { Id = 0, Volume = 0.4 },
		Pit = { Id = 0, Volume = 0.4 }, -- Buraco Sem Fundo
		Grandma = { Id = 0, Volume = 0.4 }, -- andares 276 a 300
		Boss = { Id = 0, Volume = 0.45 }, -- guardiões e Rochedos
	}),
	Effects = table.freeze({
		click = { Id = 0, Volume = 0.35 }, -- botões
		open = { Id = 0, Volume = 0.25 }, -- janelas
		deny = { Id = 0, Volume = 0.3 }, -- "não pode"
		hit = { Id = 0, Volume = 0.45 }, -- golpe no minério
		crit = { Id = 0, Volume = 0.45 }, -- golpe triplo ou em dobro
		smash = { Id = 0, Volume = 0.5 }, -- pedra do Buraco quebrada
		reward = { Id = 0, Volume = 0.5 }, -- prêmio
		victory = { Id = 0, Volume = 0.5 }, -- guardião, Rochedo, recorde
		over = { Id = 0, Volume = 0.45 }, -- fim da descida
		land = { Id = 0, Volume = 0.45 }, -- elevador chegando
		alarm = { Id = 0, Volume = 0.35 }, -- últimos segundos
		split = { Id = 0, Volume = 0.45 }, -- gelatina que vira duas
		snore = { Id = 0, Volume = 0.35 }, -- pedra que cochilou
		phone = { Id = 0, Volume = 0.45 }, -- a Vó ligando
		page = { Id = 0, Volume = 0.35 }, -- bilhete ou página do diário
	}),
})
