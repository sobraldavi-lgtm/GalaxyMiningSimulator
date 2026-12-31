# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + 4% por reforço) × (1 + bônus dos pets, máx. +230.000%) × (1 + Núcleo
  Estelar) × (1 + relíquias) × (1 + constelações + cachecol) × (Boost de Mineração ×2, se ativo) × (evento Turbo Coletivo) + treino (cliques, até o limite da mochila).
- Depósitos renovam imediatamente (decisão do usuário); cada jogador tem o próprio progresso.

| Minério | Área | Resistência | Peso | Venda |
| --- | --- | --- | --- | --- |
| Ferro espacial / Cobre lunar / Cristal azul | Campo Inicial | 10 / 25 / 60 | 1 / 2 / 3 | 5 / 12 / 30 |
| Prata / Ouro / Esmeralda | Minas do Leste | 120 / 250 / 500 | 4 / 5 / 6 | 60 / 120 / 250 |
| Rubi / Obsidiana / Diamante | Abismo do Oeste | 1.000 / 2.000 / 4.000 | 8 / 10 / 12 | 500 / 1.000 / 2.200 |
| Brasa vulcânica / Magmita / Pirônio | Vulkar | 30.000 / 60.000 / 130.000 | 14 / 16 / 18 | 16.500 / 35.000 / 72.000 |
| Gelita / Criolita / Aurório | Cryon | 180.000 / 320.000 / 550.000 | 20 / 22 / 25 | 115.000 / 210.000 / 370.000 |
| Prismita / Pedra do vazio / Asterita | Nebulon | 850.000 / 1.400.000 / 2.300.000 | 28 / 32 / 36 | 590.000 / 1.000.000 / 1.800.000 |
| Queijita / Ketchupita / Bacônio | Lanchônia | 3,2 mi / 6 mi / 11 mi | 45 / 50 / 56 | 3 mi / 5,8 mi / 12 mi |
| Sabonita / Espumita / Patolita | Banhônia | 22 mi / 45 mi / 85 mi | 63 / 71 / 80 | 24 mi / 48 mi / 95 mi |
| Borrachita / Gizita / Notadezita | Recreio | 180 mi / 370 mi / 720 mi | 90 / 102 / 115 | 210 mi / 430 mi / 870 mi |
| Moedita / Pixelita / Vidaextrita | Pixelônia | 1,6 bi / 3,3 bi / 6,6 bi | 130 / 146 / 165 | 2 bi / 4,2 bi / 8,6 bi |
| Travesseirita / Cobertita / Sonhonita | Pijâmia | 16 bi / 32 bi / 75 bi | 190 / 215 / 245 | 19 bi / 39 bi / 80 bi |
| Confetita / Balonita / Brigadeirita | Festolândia | 155 bi / 310 bi / 740 bi | 290 / 325 / 365 | 205 bi / 360 bi / 730 bi |
| Bananita / Auralita / Sessentassetita | Brainrot | 1,7 tri / 10 tri / 67 tri | 400 / 500 / 670 | 1,9 tri / 12 tri / 67 tri |

Valor ÷ resistência cresce levemente nos planetas (0,55 na Brasa vulcânica, igual ao Diamante, até 0,78 na Asterita; ≈ 1 a 1,3 da Lanchônia a Festolândia e ≈ 1 em Brainrot), então
o minério novo sempre rende mais Créditos por golpe quando o jogador consegue quebrá-lo.

## Venda perto da mina, veios dourados e meteoros (28/12/2026)

| Item | Regra | Por quê |
| --- | --- | --- |
| Estação de Venda e terminais dos planetas | 100% do preço | continua sendo a melhor venda |
| Postos das minas (`SalePost.Rate`) | 95% do preço | caminhada de ≈ 7 s em vez de ≈ 20 s |
| Venda automática | 80% do preço, nível 5 | nenhuma caminhada |
| Veio dourado (`GoldVein`) | 1,5% por quebra, garantido na 90ª; paga 8× o valor do minério (× bônus de venda), na hora | ≈ 1 a cada 50 quebras; soma ≈ 16% à renda |
| Meteoro (`Meteor`) | a cada 330 s, dura 120 s; 60 golpes, +40 por jogador a mais (máx. 400) | a vida é em golpes, então iniciante e veterano ajudam igual |
| Prêmio do meteoro | 20× o seu melhor minério viável + 1 Fragmento + 15 XP, com 8 golpes dados | quem só encosta não recebe |

O sorteio do veio acontece no servidor e é individual. Nada disso é vendido por Robux.
Pirônio (68 → 72 mil) e Asterita (1,7 → 1,8 mi) subiram ≈ 6%: com o balcão mais perto, o
peso importa menos e o minério mais forte deixava de ser o que mais rende no fim da fase.

## Áreas (barreiras validadas no servidor)

| Área | Requisitos | Observação |
| --- | --- | --- |
| Campo Inicial | livre | ao norte do spawn |
| Minas do Leste | nível 2 + 1.000 Créditos | ≈ depois das primeiras melhorias |
| Abismo do Oeste | Minas do Leste + nível 3 + 18.000 Créditos | fim do conteúdo de Terra Nova |
| Vulkar (planeta) | Abismo do Oeste + nível 8 + 3.500.000 Créditos + guardião de Terra Nova + andar 25 do Buraco | licença no Hangar |
| Cryon (planeta) | Vulkar + nível 12 + 63.000.000 Créditos + guardião de Vulkar + andar 50 do Buraco | licença no Hangar |
| Nebulon (planeta) | Cryon + nível 16 + 370.000.000 Créditos + guardião de Cryon + andar 75 do Buraco | licença no Hangar |
| Lanchônia (planeta) | Nebulon + nível 20 + 1,9 bi Créditos + guardião de Nebulon + andar 100 do Buraco | licença no Hangar |
| Banhônia (planeta) | Lanchônia + nível 24 + 15 bi Créditos + guardião da Lanchônia + andar 125 do Buraco | licença no Hangar |
| Recreio (planeta) | Banhônia + nível 28 + 130 bi Créditos + guardião da Banhônia + andar 150 do Buraco | licença no Hangar |
| Pixelônia (planeta) | Recreio + nível 32 + 1,3 tri Créditos + guardião do Recreio + andar 175 do Buraco | licença no Hangar |
| Pijâmia (planeta) | Pixelônia + nível 36 + 14 tri Créditos + guardião de Pixelônia + andar 200 do Buraco | licença no Hangar |
| Festolândia (planeta) | Pijâmia + nível 40 + 150 tri Créditos + guardião de Pijâmia + andar 225 do Buraco | licença no Hangar |
| Brainrot (planeta) | Festolândia + nível 44 + 2 qua Créditos + guardião de Festolândia + andar 250 do Buraco | licença no Hangar |

Os planetas são áreas (`Config.Zones` com `Planet`): a licença é comprada no Hangar
(Terra Nova ou terminal da nave de um planeta), com a mesma validação das outras áreas.
Cada licença custa menos que qualquer ferramenta ou mochila do próprio planeta, para
o jogador liberar o planeta antes de comprar o equipamento dele. Na simulação, o nível
nunca é o limite (o jogador chega a Vulkar perto do nível 20); o preço é que regula.

Áreas liberadas continuam após renascer. Quem entra sem permissão volta à entrada.

## Equipamentos e pets

- Terra Nova: 20 ferramentas (Broca de Titânio + Tool01–Tool19; poder 12 → 5.000;
  250 → 1,2 mi Créditos) e 20 mochilas (carga 20 → 3.600; 150 → 850 mil Créditos).
- Planetas: mais 37 ferramentas e 37 mochilas (3 por planeta até Nebulon, 4 por planeta depois), vendidas na Loja Orion e
  nos terminais de loja dos planetas. Total: 57 ferramentas e 57 mochilas.

| Planeta | Ferramentas (poder / preço) | Mochilas (carga / limite de treino / preço) |
| --- | --- | --- |
| Vulkar | Perfurador Vulcânico 7.000 / 13 mi; Martelo de Magma 10.000 / 21 mi; Lança Piroclástica 14.000 / 33 mi | Cinzas 4.300 / 185 / 9,8 mi; Lava 5.100 / 203 / 16 mi; Ígnea 6.000 / 222 / 26 mi |
| Cryon | Broca Criogênica 20.000 / 110 mi; Pico de Gelo Eterno 28.000 / 150 mi; Emissor Boreal 40.000 / 210 mi | Geada 7.000 / 242 / 87 mi; Glacial 8.200 / 263 / 120 mi; Boreal 9.600 / 285 / 180 mi |
| Nebulon | Cortador Prismático 55.000 / 510 mi; Martelo do Vazio 80.000 / 700 mi; Emissor de Asterita 115.000 / 950 mi | Prismática 11.200 / 308 / 410 mi; Vazio 13.000 / 332 / 560 mi; Asterita 15.000 / 357 / 780 mi |
| Lanchônia | Broca Salsichau 170.000 / 2,6 bi; Lâmina Sashimiau 250.000 / 3,7 bi; Martelo Hipoburger 370.000 / 6,1 bi; Picareta Coxinha Real 550.000 / 9,5 bi | Salsichau 19.000 / 385 / 2 bi; Fritouriço 22.500 / 410 / 2,7 bi; Hipoburger 26.500 / 440 / 4,1 bi; Rei Coxinha 31.000 / 475 / 6,5 bi |
| Banhônia | Emissor Patonildo 900.000 / 22 bi; Broca Papelúcio 1,35 mi / 41 bi; Martelo Desentupolvo 2 mi / 58 bi; Emissor Chuveirante 3 mi / 99 bi | Patonildo 37.000 / 510 / 16 bi; Papelúcio 43.500 / 550 / 24 bi; Desentupolvo 51.000 / 590 / 44 bi; Chuveirante 60.000 / 635 / 63 bi |
| Recreio | Broca Lapirafa 4,5 mi / 250 bi; Martelo Colacol 7 mi / 400 bi; Lâmina Dicionáguia 11 mi / 670 bi; Picareta Prova Surpresa 16 mi / 990 bi | Mochiluga 71.000 / 680 / 160 bi; Colacol 83.000 / 730 / 270 bi; Dicionáguia 97.000 / 785 / 430 bi; Prova Surpresa 115.000 / 845 / 720 bi |
| Pixelônia | Martelo Joystinha 24 mi / 2,9 tri; Broca Cartuchorro 37 mi / 4,6 tri; Lâmina Miaupixel 57 mi / 7,8 tri; Picareta Chefão Final 86 mi / 12 tri | Controlagarto 125.000 / 900 / 1,9 tri; Cartuchorro 138.000 / 960 / 3,2 tri; Miaupixel 153.000 / 1.020 / 5 tri; Chefão Final 170.000 / 1.090 / 8,2 tri |
| Pijâmia | Martelo Pantufoca 130 mi / 26 tri; Emissor Abajuruja 200 mi / 42 tri; Broca Bocejacaré 310 mi / 68 tri; Picareta Monstro da Cama 470 mi / 110 tri | Contovelha 185.000 / 1.160 / 17 tri; Abajuruja 205.000 / 1.240 / 30 tri; Bocejacaré 226.000 / 1.320 / 48 tri; Monstro da Cama 250.000 / 1.410 / 76 tri |
| Festolândia | Emissor Cornetucano 720 mi / 250 tri; Martelo Presentatu 1,1 bi / 400 tri; Lâmina Pinhacórnio 1,7 bi / 650 tri; Picareta Bolossal 2,6 bi / 1 qua | Bexigau 275.000 / 1.500 / 160 tri; Presentatu 305.000 / 1.600 / 270 tri; Pinhacórnio 340.000 / 1.710 / 440 tri; Bolossal 385.000 / 1.830 / 680 tri |
| Brainrot | Martelo Sapoleone 6,7 bi / 4,2 qua; Broca Espaguetini 24 bi / 11 qua; Emissor Vacalini 110 bi / 36 qua; Picareta 67 670 bi / 140 qua | Pombolini 420.000 / 2.000 / 3 qua; Sapoleone 500.000 / 2.700 / 6,8 qua; Espaguetini 580.000 / 4.000 / 20 qua; 67 670.000 / 6.700 / 68 qua |

- Ovos com Créditos (nunca com Robux), com chances visíveis, primeiro pet garantido (Gato) e garantia de Raro+ na 10ª abertura.
- Desde 31/12/2026 cada mundo tem três OVNIs, e cada um vende um ovo só com pets dali (planeta liberado). Os OVNIs estão em `Config.PetShips`:

| Mundo | OVNI pequeno | OVNI médio | OVNI grande |
| --- | --- | --- | --- |
| Terra Nova | **Ovo Estelar**, 75: Gato 70%, Corgi 25%, Coelho 5% | **Ovo Cometa**, 600: Corgi 40%, Coelho 35%, Axolote 20%, Panda 5% | **Ovo Supernova**, 2.500: Axolote 45%, Panda 35%, Unicórnio 20% |
| Vulkar | **Ovo de Brasa**, 1,4 mi: Dinossauro 70%, Cérbero 30% | **Ovo de Magma**, 2,4 mi: Dinossauro 60%, Cérbero 32%, Fênix 8% | **Ovo de Erupção**, 12 mi: Cérbero 75%, Fênix 25% |
| Cryon | **Ovo de Neve**, 10,2 mi: Pinguim 70%, Urso-polar 30% | **Ovo Glacial**, 17 mi: Pinguim 60%, Urso-polar 32%, Raposa 8% | **Ovo de Avalanche**, 85 mi: Urso-polar 75%, Raposa 25% |
| Nebulon | **Ovo de Poeira**, 52,2 mi: Coruja 70%, Capivara 30% | **Ovo Prismático**, 87 mi: Coruja 60%, Capivara 32%, Dragão 8% | **Ovo de Eclipse**, 435 mi: Capivara 75%, Dragão 25% |
| Lanchônia | **Ovo de Codorna**, 246 mi: Salsichau 70%, Fritouriço 30% | **Ovo Lanche**, 410 mi: Salsichau 45%, Fritouriço 30%, Sashimiau 17%, Hipoburger 7%, Rei Coxinha 1% | **Ovo de Banquete**, 4,1 bi: Sashimiau 72%, Hipoburger 24%, Rei Coxinha 4% |
| Banhônia | **Ovo de Sabonete**, 2,2 bi: Patonildo 70%, Papelúcio 30% | **Ovo de Espuma**, 3,7 bi: Patonildo 45%, Papelúcio 30%, Desentupolvo 17%, Banhossauro 7%, Chuveirante 1% | **Ovo de Banheira**, 37 bi: Desentupolvo 72%, Banhossauro 24%, Chuveirante 4% |
| Recreio | **Ovo de Borracha**, 21,6 bi: Lapirafa 70%, Mochiluga 30% | **Ovo de Caderno**, 36 bi: Lapirafa 45%, Mochiluga 30%, Colacol 17%, Dicionáguia 7%, Prova Surp. 1% | **Ovo de Boletim**, 360 bi: Colacol 72%, Dicionáguia 24%, Prova Surp. 4% |
| Pixelônia | **Ovo de 8 Bits**, 228 bi: Controlagarto 70%, Joystinha 30% | **Ovo de Pixel**, 380 bi: Controlagarto 45%, Joystinha 30%, Cartuchorro 17%, Miaupixel 7%, Chefão 1% | **Ovo de Fase Final**, 3,8 tri: Cartuchorro 72%, Miaupixel 24%, Chefão 4% |
| Pijâmia | **Ovo de Cochilo**, 2,2 tri: Contovelha 70%, Pantufoca 30% | **Ovo de Travesseiro**, 3,6 tri: Contovelha 45%, Pantufoca 30%, Abajuruja 17%, Bocejacaré 7%, Mons. Cama 1% | **Ovo de Sono Profundo**, 36 tri: Abajuruja 72%, Bocejacaré 24%, Mons. Cama 4% |
| Festolândia | **Ovo de Confete**, 19,2 tri: Bexigau 70%, Cornetucano 30% | **Ovo de Festa**, 32 tri: Bexigau 45%, Cornetucano 30%, Presentatu 17%, Pinhacórnio 7%, Bolossal 1% | **Ovo de Fogos**, 320 tri: Presentatu 72%, Pinhacórnio 24%, Bolossal 4% |
| Brainrot | **Ovo Meme**, 288 tri: Pombolini 70%, Sapoleone 30% | **Ovo Brainrot**, 480 tri: Pombolini 45%, Sapoleone 30%, Polvorino 17%, Vacalini 7%, Don 67 1% | **Ovo 67**, 4,8 qua: Polvorino 72%, Vacalini 24%, Don 67 4% |

  - **Médio:** o ovo que o mundo já tinha, com o mesmo preço e as mesmas chances.
  - **Pequeno:** 60% do preço do médio, só com os dois pets mais comuns.
  - **Grande:** 5 vezes o preço do médio nos mundos de três pets e 10 vezes nos de cinco, com 3 a 4 vezes a chance dos raros.
    Em média, um Lendário ou Secreto custa mais caro ali que no médio: o ovo caro compra tempo, não desconto (`tests/planets.spec.luau`).

- Bônus de poder de cada pet dos planetas:

| Planeta | Bônus de poder |
| --- | --- |
| Vulkar | Dinossauro (+50%), Cérbero (+65%), Fênix (+85%, Lendário) |
| Cryon | Pinguim (+60%), Urso-polar (+80%), Raposa Boreal (+105%, Lendário) |
| Nebulon | Coruja (+95%), Capivara (+120%), Dragão Galáctico (+160%, Lendário) |
| Lanchônia | Salsichau (+150%), Fritouriço (+170%), Sashimiau (+210%, Épico), Hipoburger (+280%, Lendário), Rei Coxinha I (+400%, Secreto) |
| Banhônia | Patonildo (+260%), Papelúcio (+300%), Desentupolvo (+370%, Épico), Banhossauro (+500%, Lendário), Dom Chuveirante (+750%, Secreto) |
| Recreio | Lapirafa (+480%), Mochiluga (+550%), Colacol (+700%, Épico), Dicionáguia (+950%, Lendário), Prova Surpresa (+1.500%, Secreto) |
| Pixelônia | Controlagarto (+900%), Joystinha (+1.050%), Cartuchorro (+1.350%, Épico), Miaupixel (+1.850%, Lendário), Chefão Final (+2.900%, Secreto) |
| Pijâmia | Contovelha (+1.700%), Pantufoca (+2.000%), Abajuruja (+2.600%, Épico), Bocejacaré (+3.500%, Lendário), Monstro da Cama (+5.600%, Secreto) |
| Festolândia | Bexigau (+3.300%), Cornetucano (+3.800%), Presentatu (+5.000%, Épico), Pinhacórnio (+6.800%, Lendário), Bolossal (+11.000%, Secreto) |
| Brainrot | Pombolini Tenisini (+12.000%), Sapoleone Torradini (+14.500%), Polvorino Espaguetini (+19.000%, Épico), Vacalini Foguetini (+27.000%, Lendário), Don Sessentassete (+67.000%, Secreto) |

  Cada ovo médio de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +230.000% (era +170.000%), para os três melhores pets de Brainrot caberem no nível da Galáxia (2 × 1.130 = 2.260).
- **Reforço de ferramenta** (`Reinforce`): +4% de poder por nível, até +20%. Cada nível custa 5%, 7%, 9%, 12% e 15% do preço da própria
  ferramenta. O limite é +20% porque, no fim de Terra Nova, uma ferramenta é só 23% melhor que a anterior: com mais que isso, comprar a
  próxima deixaria o jogador mais fraco.
- **Fusão** (`PetFusion`): cinco repetidos sobem um nível: +25%, +50% e +100% do bônus original do pet. No nível 1 cada repetido vale os mesmos
  5% da estrela que ele substitui, só que tudo de uma vez, na quinta. O salto maior fica no último nível, que pede quinze repetidos.

## Guardiões, rachadura e eventos (29/12/2026)

| Mundo | Guardião | Vida (1 jogador) | Relíquia |
| --- | --- | --- | --- |
| Terra Nova | Mãe do Gato | 1,7 mi | Coleira Gigante |
| Vulkar | Cérbero-Mor | 8,3 mi | Osso de Lava |
| Cryon | Urso Geleira | 32 mi | Cachecol Polar |
| Nebulon | Dragão do Vazio | 130 mi | Escama do Vazio |
| Lanchônia | Rei Coxinha XV | 1,1 bi | Coroa Crocante |
| Banhônia | Dom Chuveirante em Pessoa | 9,3 bi | Registro de Ouro |
| Recreio | Prova Final | 94 bi | Boletim Azul |
| Pixelônia | Chefão Final (de Verdade) | 1 tri | Ficha Infinita |
| Pijâmia | Pai do Monstro da Cama | 11 tri | Chinelo Voador |
| Festolândia | Bolossal de Casamento | 130 tri | Vela Eterna |
| Brainrot | Don Sessentassete Supremo | 74 qua | O Terceiro Número |

| Item | Regra | Por quê |
| --- | --- | --- |
| Tempo de luta | 100 s, e 15 s de descanso entre lutas | nos bots, a luta do meio dura de 52 a 89 s |
| Vida | calculada para a ferramenta do fim daquele mundo; um golpe tira no máximo 1/70 | quem chega forte demais ainda luta |
| Levar um golpe | 2 s sem bater | custa tempo, nunca Créditos |
| Escudo | com 60% de vida; três geradores de 8 golpes | obriga a sair do lugar |
| Fúria | abaixo de 35% de vida, um golpe a cada 3,8 s em vez de 5,2 s | final mais tenso |
| Em grupo | +60% de vida por ajudante, até 4 | juntar gente ajuda, sem ficar de graça |
| Derrota | +25% de dano contra ele, até 6 vezes | ninguém fica preso |
| Relíquia | +5% de poder; +10% sem levar golpe | motivo para voltar e tentar de novo |
| Meteoro na arena | tira 15% da vida do guardião | chamar a luta perto da hora do meteoro é uma jogada |
| Rachadura (`Crack`) | 1,5 vez o dano; pula depois de 3 quebras | premia atenção; ignorar não atrapalha |
| Eventos (`WorldEvents`) | um a cada 330 s, por 75 s | caem entre dois meteoros |
| Estrela do chão | 1,5 vez o melhor minério viável | vale a corrida, não vale ficar esperando |

## Buraco Sem Fundo, constelações e expedições (29/12/2026)

A força de um andar é o poder com que ele gasta exatamente o tempo que devolve; entre os pontos ela cresce por igual.

| Andar | 25 | 50 | 75 | 100 | 125 | 150 | 175 | 200 | 225 | 250 | 275 | 300 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Força | 22 mil | 105 mil | 400 mil | 1,6 mi | 10,5 mi | 87 mi | 860 mi | 8,9 bi | 100 bi | 2 tri | 200 tri | 8 qua |
| Abre | Vulkar | Cryon | Nebulon | Lanchônia | Banhônia | Recreio | Pixelônia | Pijâmia | Festolândia | Brainrot | — | o fim |

| Item | Regra | Por quê |
| --- | --- | --- |
| Relógio | começa em 60 s; +7 s por andar, +18 s a mais no Rochedo; teto de 90 s | nos bots, uma descida dura cerca de 4 min: cabe "mais uma" |
| Pressão (`Pressure`) | +4% de pedra por andar vencido na mesma descida | nenhuma descida é infinita, por mais forte que se seja |
| Começo | 20 andares acima do recorde, ou onde a força alcança, o que for mais raso | a parte difícil chega rápido |
| Tempo esgotado | fica metade do tesouro (75% com uma estrela) | faz a pergunta "subo agora?" pesar sem zerar o esforço |
| Derrota para o Rochedo (`LessonPower`) | +15% de força contra ele, até 6 vezes | dois dos 100 bots tinham travado no 300 |
| Núcleos | 1 por andar, mais 1 a cada 50 de profundidade; dobro em andar inédito, 7 vezes no Rochedo, triplo no Cofre | o caminho novo paga melhor que repetir |
| Estrelas (`Sky`) | 10, 40, 120, 350, 1.000 e 2.800 Núcleos em cada constelação | a primeira sai na primeira ou segunda descida; a última é meta de quem já zerou |
| Expedições | 15 min, 1 h, 4 h ou 8 h; as longas pagam menos por minuto | ajuda quem volta amanhã sem punir quem não volta |
| Cachecol da Vó | +25% de poder, no andar 300 | lembrança que os outros veem |
| Fila do Pão, Gelatina, Soneca (30/12/2026) | andares 251, 264 e 278 em diante; a vida somada das pedras é igual ou maior que a da Pedreira | mudam o jeito de jogar, não a força pedida |
| Feijoada da Vó (30/12/2026) | 12 pedidos de 25 a 40 minérios, 3 min de jogo entre um e outro; cada um paga 10 vezes o melhor minério | oito são missão: a campanha não termina sem voltar aos mundos |

### Desafio do dia (30/12/2026)

| Item | Valor | Por quê |
| --- | --- | --- |
| Força do jogador | 100, igual para todos | ranking justo, independente da campanha |
| Força pedida | 32 × 1,09 ^ andar | em 28 dias simulados: novato para entre os andares 15 e 20, comum entre 20 e 40, bom entre 23 e 45 |
| Duração | 3 a 6 min | três tentativas cabem em um quarto de hora |
| Selos | andares 8, 16 e 26 | quase todos ganham um por dia; o terceiro é para quem treina |
| Prêmio na campanha | nenhum | não pode encurtar o caminho até o fim |

## Progressão

- XP: 1 por minério em Terra Nova, 2 nos planetas (desde 29/12/2026), até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 61 missões de ORBI (eram 57); os 3 contratos repetíveis abrem depois da 7ª (transmissor) e correm
  junto com o resto da campanha.
- Prêmio diário (7 dias), venda automática no nível 5 (80% do valor).
- Renascer: 50.000 × 3ⁿ Créditos (era 50.000 × (n + 1)), +25% nas vendas por renascimento.
- Loja de Fragmentos: 3 melhorias permanentes, 8 níveis cada (eram 5).

## Simulação da economia (`tools/simulate_economy.py`)

`python3 tools/simulate_economy.py [--verbose]` lê os números do `MiningConfig.luau` e
simula um jogador eficiente: 1 golpe a cada 0,2 s, minério liberado de maior
Créditos/s, a venda que render mais (Estação a 20 s, posto a 7 s com 95%, terminal do
planeta pela distância da planta, ou venda automática a partir do nível 5), veios dourados
pela média, compra sempre o item mais barato disponível (próxima ferramenta,
próxima mochila, próxima área, ovos da fase) e pets "típicos" por fase (ex.: 3 Ovos de
Magma → Dinossauro + Cérbero + Panda = +147%). Antes de cada licença, três descidas no Buraco para alcançar o andar
pedido, com as estrelas que os Núcleos pagam. Sem treino, perks, boosts, renascimento, reforço, rachadura, estrelas de pet, relíquias, tempo de luta nem
Robux (cenário conservador). Sai com erro se alguma meta falhar. Resultado atual:

| Etapa | Tempo (acumulado) | Duração da fase |
| --- | --- | --- |
| Minas do Leste | 2,1 min | — |
| Abismo do Oeste | 6,1 min | — |
| Licença de Vulkar | 36,4 min | Terra Nova: 36,4 min |
| Licença de Cryon | 1h22 | Vulkar: 46,3 min |
| Licença de Nebulon | 2h18 | Cryon: 56,3 min |
| Licença da Lanchônia | 3h17 | Nebulon: 58,9 min |
| Licença da Banhônia | 4h18 | Lanchônia: 60,2 min |
| Licença do Recreio | 5h26 | Banhônia: 68,8 min |
| Licença de Pixelônia | 6h34 | Recreio: 67,4 min |
| Licença de Pijâmia | 7h46 | Pixelônia: 72,2 min |
| Licença de Festolândia | 9h01 | Pijâmia: 75,3 min |
| Licença de Brainrot | 10h20 | Festolândia: 78,6 min |
| Última compra (Picareta 67) | 10h52 | Brainrot: 31,7 min |

- Era 7h13 até a última compra, e agora a campanha só termina no andar 300, que a simulação não joga. Os 100 bots, que usam tudo o que ela
  ignora, dão a medida melhor: docs/RELATORIO-BOTS.md.
- Ferramentas dos planetas: cada uma em 4 a 9,8 min desde a compra anterior.
- Como em Terra Nova, dentro de um planeta o minério mais forte que o jogador já quebra
  costuma render mais; os minérios mais fracos servem para contratos e para quem
  acabou de chegar.

Limitações: não modela o tempo de decisão do jogador, a sorte dos ovos, os contratos,
os meteoros, o prêmio diário nem renascimentos; nenhum número foi validado com jogadores ou no Studio.
Depois de zerar, a renda passa de 300 tri por segundo. O quadro "Mais ricos" grava valores acima de 1e15
comprimidos (`DataService.luau`), porque o OrderedDataStore só guarda inteiros até 9,2e18.
`tests/balance.spec.luau` verifica a consistência dos dados (ordem de preço/poder,
chances somando 100, referências de pets, ovos, áreas e minérios).

## Robux (opcional)

VIP +10% nas vendas; Espaços de Pet +2; Mochila Dimensional +50% de carga;
Rastro Nebuloso (cosmético); Pacote de Fragmentos +5; Boosts ×2 por 15 min (tempo
corre só online). Todo o conteúdo pode ser concluído sem Robux; Créditos e ovos não são vendidos por Robux.
