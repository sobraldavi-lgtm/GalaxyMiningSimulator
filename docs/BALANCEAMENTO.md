# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + 4% por reforço) × (1 + bônus dos pets, máx. +170.000%) × (1 + Núcleo
  Estelar) × (1 + relíquias) × (Boost de Mineração ×2, se ativo) × (evento Turbo Coletivo) + treino (cliques, até o limite da mochila).
- Depósitos renovam imediatamente (decisão do usuário); cada jogador tem o próprio progresso.

| Minério | Área | Resistência | Peso | Venda |
| --- | --- | --- | --- | --- |
| Ferro espacial / Cobre lunar / Cristal azul | Campo Inicial | 10 / 25 / 60 | 1 / 2 / 3 | 5 / 12 / 30 |
| Prata / Ouro / Esmeralda | Minas do Leste | 120 / 250 / 500 | 4 / 5 / 6 | 60 / 120 / 250 |
| Rubi / Obsidiana / Diamante | Abismo do Oeste | 1.000 / 2.000 / 4.000 | 8 / 10 / 12 | 500 / 1.000 / 2.200 |
| Brasa vulcânica / Magmita / Pirônio | Vulkar | 30.000 / 60.000 / 110.000 | 14 / 16 / 18 | 16.500 / 35.000 / 72.000 |
| Gelita / Criolita / Aurório | Cryon | 180.000 / 320.000 / 550.000 | 20 / 22 / 25 | 115.000 / 210.000 / 370.000 |
| Prismita / Pedra do vazio / Asterita | Nebulon | 850.000 / 1.400.000 / 2.300.000 | 28 / 32 / 36 | 590.000 / 1.000.000 / 1.800.000 |
| Queijita / Ketchupita / Bacônio | Lanchônia | 3,2 mi / 6 mi / 11 mi | 45 / 50 / 56 | 3 mi / 5,8 mi / 12 mi |
| Sabonita / Espumita / Patolita | Banhônia | 22 mi / 45 mi / 85 mi | 63 / 71 / 80 | 24 mi / 48 mi / 95 mi |
| Borrachita / Gizita / Notadezita | Recreio | 180 mi / 370 mi / 720 mi | 90 / 102 / 115 | 210 mi / 430 mi / 870 mi |
| Moedita / Pixelita / Vidaextrita | Pixelônia | 1,6 bi / 3,3 bi / 6,6 bi | 130 / 146 / 165 | 2 bi / 4,2 bi / 8,6 bi |
| Travesseirita / Cobertita / Sonhonita | Pijâmia | 16 bi / 32 bi / 64 bi | 190 / 215 / 245 | 19 bi / 39 bi / 80 bi |
| Confetita / Balonita / Brigadeirita | Festolândia | 155 bi / 310 bi / 620 bi | 290 / 325 / 365 | 205 bi / 360 bi / 730 bi |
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
| Vulkar (planeta) | Abismo do Oeste + nível 8 + 2.800.000 Créditos + guardião de Terra Nova | licença no Hangar |
| Cryon (planeta) | Vulkar + nível 12 + 42.000.000 Créditos + guardião de Vulkar | licença no Hangar |
| Nebulon (planeta) | Cryon + nível 16 + 220.000.000 Créditos + guardião de Cryon | licença no Hangar |
| Lanchônia (planeta) | Nebulon + nível 20 + 1,1 bi Créditos + guardião de Nebulon | licença no Hangar |
| Banhônia (planeta) | Lanchônia + nível 24 + 8,8 bi Créditos + guardião da Lanchônia | licença no Hangar |
| Recreio (planeta) | Banhônia + nível 28 + 75 bi Créditos + guardião da Banhônia | licença no Hangar |
| Pixelônia (planeta) | Recreio + nível 32 + 740 bi Créditos + guardião do Recreio | licença no Hangar |
| Pijâmia (planeta) | Pixelônia + nível 36 + 7,2 tri Créditos + guardião de Pixelônia | licença no Hangar |
| Festolândia (planeta) | Pijâmia + nível 40 + 70 tri Créditos + guardião de Pijâmia | licença no Hangar |
| Brainrot (planeta) | Festolândia + nível 44 + 1 qua Créditos + guardião de Festolândia | licença no Hangar |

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
| Vulkar | Perfurador Vulcânico 7.000 / 8,7 mi; Martelo de Magma 10.000 / 14 mi; Lança Piroclástica 14.000 / 22 mi | Cinzas 4.300 / 185 / 6,5 mi; Lava 5.100 / 203 / 11 mi; Ígnea 6.000 / 222 / 17 mi |
| Cryon | Broca Criogênica 20.000 / 56 mi; Pico de Gelo Eterno 28.000 / 78 mi; Emissor Boreal 40.000 / 110 mi | Geada 7.000 / 242 / 46 mi; Glacial 8.200 / 263 / 65 mi; Boreal 9.600 / 285 / 94 mi |
| Nebulon | Cortador Prismático 55.000 / 300 mi; Martelo do Vazio 80.000 / 410 mi; Emissor de Asterita 115.000 / 560 mi | Prismática 11.200 / 308 / 240 mi; Vazio 13.000 / 332 / 330 mi; Asterita 15.000 / 357 / 460 mi |
| Lanchônia | Broca Salsichau 170.000 / 1,5 bi; Lâmina Sashimiau 250.000 / 2,2 bi; Martelo Hipoburger 370.000 / 3,6 bi; Picareta Coxinha Real 550.000 / 5,6 bi | Salsichau 19.000 / 385 / 1,2 bi; Fritouriço 22.500 / 410 / 1,6 bi; Hipoburger 26.500 / 440 / 2,4 bi; Rei Coxinha 31.000 / 475 / 3,8 bi |
| Banhônia | Emissor Patonildo 900.000 / 13 bi; Broca Papelúcio 1,35 mi / 24 bi; Martelo Desentupolvo 2 mi / 34 bi; Emissor Chuveirante 3 mi / 58 bi | Patonildo 37.000 / 510 / 9,5 bi; Papelúcio 43.500 / 550 / 14 bi; Desentupolvo 51.000 / 590 / 26 bi; Chuveirante 60.000 / 635 / 37 bi |
| Recreio | Broca Lapirafa 4,5 mi / 140 bi; Martelo Colacol 7 mi / 220 bi; Lâmina Dicionáguia 11 mi / 370 bi; Picareta Prova Surpresa 16 mi / 550 bi | Mochiluga 71.000 / 680 / 90 bi; Colacol 83.000 / 730 / 150 bi; Dicionáguia 97.000 / 785 / 240 bi; Prova Surpresa 115.000 / 845 / 400 bi |
| Pixelônia | Martelo Joystinha 24 mi / 1,4 tri; Broca Cartuchorro 37 mi / 2,2 tri; Lâmina Miaupixel 57 mi / 3,7 tri; Picareta Chefão Final 86 mi / 5,6 tri | Controlagarto 125.000 / 900 / 910 bi; Cartuchorro 138.000 / 960 / 1,5 tri; Miaupixel 153.000 / 1.020 / 2,4 tri; Chefão Final 170.000 / 1.090 / 3,9 tri |
| Pijâmia | Martelo Pantufoca 130 mi / 13 tri; Emissor Abajuruja 200 mi / 21 tri; Broca Bocejacaré 310 mi / 34 tri; Picareta Monstro da Cama 470 mi / 56 tri | Contovelha 185.000 / 1.160 / 8,7 tri; Abajuruja 205.000 / 1.240 / 15 tri; Bocejacaré 226.000 / 1.320 / 24 tri; Monstro da Cama 250.000 / 1.410 / 38 tri |
| Festolândia | Emissor Cornetucano 720 mi / 130 tri; Martelo Presentatu 1,1 bi / 210 tri; Lâmina Pinhacórnio 1,7 bi / 340 tri; Picareta Bolossal 2,6 bi / 530 tri | Bexigau 275.000 / 1.500 / 84 tri; Presentatu 305.000 / 1.600 / 140 tri; Pinhacórnio 340.000 / 1.710 / 230 tri; Bolossal 385.000 / 1.830 / 360 tri |
| Brainrot | Martelo Sapoleone 6,7 bi / 2,1 qua; Broca Espaguetini 24 bi / 5,7 qua; Emissor Vacalini 110 bi / 18 qua; Picareta 67 670 bi / 68 qua | Pombolini 420.000 / 2.000 / 1,5 qua; Sapoleone 500.000 / 2.700 / 3,4 qua; Espaguetini 580.000 / 4.000 / 10 qua; 67 670.000 / 6.700 / 34 qua |

- Ovos com Créditos (nunca com Robux): Estelar 75, Cometa 600, Supernova 2.500, com
  chances visíveis, primeiro pet garantido (Gato) e garantia de Raro+ na 10ª abertura.
- Ovos dos planetas, só no OVNI de Terra Nova e com o planeta liberado:

| Ovo | Preço | Planeta | Chances (bônus de poder) |
| --- | --- | --- | --- |
| Ovo de Magma | 1,6 mi | Vulkar | Dinossauro 60% (+50%), Cérbero 32% (+65%), Fênix 8% (+85%, Lendário) |
| Ovo Glacial | 9 mi | Cryon | Pinguim 60% (+60%), Urso-polar 32% (+80%), Raposa Boreal 8% (+105%, Lendário) |
| Ovo Prismático | 51 mi | Nebulon | Coruja 60% (+95%), Capivara 32% (+120%), Dragão Galáctico 8% (+160%, Lendário) |
| Ovo Lanche | 240 mi | Lanchônia | Salsichau 45% (+150%), Fritouriço 30% (+170%), Sashimiau 17% (+210%, Épico), Hipoburger 7% (+280%, Lendário), Rei Coxinha I 1% (+400%, Secreto) |
| Ovo de Espuma | 2,2 bi | Banhônia | Patonildo 45% (+260%), Papelúcio 30% (+300%), Desentupolvo 17% (+370%, Épico), Banhossauro 7% (+500%, Lendário), Dom Chuveirante 1% (+750%, Secreto) |
| Ovo de Caderno | 20 bi | Recreio | Lapirafa 45% (+480%), Mochiluga 30% (+550%), Colacol 17% (+700%, Épico), Dicionáguia 7% (+950%, Lendário), Prova Surpresa 1% (+1.500%, Secreto) |
| Ovo de Pixel | 180 bi | Pixelônia | Controlagarto 45% (+900%), Joystinha 30% (+1.050%), Cartuchorro 17% (+1.350%, Épico), Miaupixel 7% (+1.850%, Lendário), Chefão Final 1% (+2.900%, Secreto) |
| Ovo de Travesseiro | 1,8 tri | Pijâmia | Contovelha 45% (+1.700%), Pantufoca 30% (+2.000%), Abajuruja 17% (+2.600%, Épico), Bocejacaré 7% (+3.500%, Lendário), Monstro da Cama 1% (+5.600%, Secreto) |
| Ovo de Festa | 17 tri | Festolândia | Bexigau 45% (+3.300%), Cornetucano 30% (+3.800%), Presentatu 17% (+5.000%, Épico), Pinhacórnio 7% (+6.800%, Lendário), Bolossal 1% (+11.000%, Secreto) |
| Ovo Brainrot | 240 tri | Brainrot | Pombolini Tenisini 45% (+12.000%), Sapoleone Torradini 30% (+14.500%), Polvorino Espaguetini 17% (+19.000%, Épico), Vacalini Foguetini 7% (+27.000%, Lendário), Don Sessentassete 1% (+67.000%, Secreto) |

  Cada ovo de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +170.000% (era +125.000%), para as estrelas valerem também nos pets de Brainrot.
- **Reforço de ferramenta** (`Reinforce`): +4% de poder por nível, até +20%. Cada nível custa 5%, 7%, 9%, 12% e 15% do preço da própria
  ferramenta. O limite é +20% porque, no fim de Terra Nova, uma ferramenta é só 23% melhor que a anterior: com mais que isso, comprar a
  próxima deixaria o jogador mais fraco.
- **Estrelas** (`PetStars`): até 5 por pet, cada uma com +10% do bônus original dele.

## Guardiões, rachadura e eventos (29/12/2026)

| Mundo | Guardião | Vida (1 jogador) | Relíquia |
| --- | --- | --- | --- |
| Terra Nova | Mãe do Gato | 1,5 mi | Coleira Gigante |
| Vulkar | Cérbero-Mor | 6,9 mi | Osso de Lava |
| Cryon | Urso Geleira | 25 mi | Cachecol Polar |
| Nebulon | Dragão do Vazio | 99 mi | Escama do Vazio |
| Lanchônia | Rei Coxinha XV | 730 mi | Coroa Crocante |
| Banhônia | Dom Chuveirante em Pessoa | 6,2 bi | Registro de Ouro |
| Recreio | Prova Final | 59 bi | Boletim Azul |
| Pixelônia | Chefão Final (de Verdade) | 600 bi | Ficha Infinita |
| Pijâmia | Pai do Monstro da Cama | 6,1 tri | Chinelo Voador |
| Festolândia | Bolossal de Casamento | 66 tri | Vela Eterna |
| Brainrot | Don Sessentassete Supremo | 32 qua | O Terceiro Número |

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

## Progressão

- XP: 1 por minério em Terra Nova, 2 nos planetas (desde 29/12/2026), até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 42 missões de ORBI (eram 20); os 3 contratos repetíveis abrem depois da 7ª (transmissor) e correm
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
Magma → Dinossauro + Cérbero + Panda = +147%). Sem treino, perks, boosts, renascimento, reforço, rachadura, estrelas, relíquias, tempo de luta nem
Robux (cenário conservador). Sai com erro se alguma meta falhar. Resultado atual:

| Etapa | Tempo (acumulado) | Duração da fase |
| --- | --- | --- |
| Minas do Leste | 2,1 min | — |
| Abismo do Oeste | 6,1 min | — |
| Licença de Vulkar | 24,4 min | Terra Nova: 24,4 min |
| Licença de Cryon | 50,9 min | Vulkar: 26,5 min |
| Licença de Nebulon | 1h25 | Cryon: 34,9 min |
| Licença da Lanchônia | 2h06 | Nebulon: 40,7 min |
| Licença da Banhônia | 2h48 | Lanchônia: 42,5 min |
| Licença do Recreio | 3h35 | Banhônia: 46,4 min |
| Licença de Pixelônia | 4h24 | Recreio: 49,0 min |
| Licença de Pijâmia | 5h11 | Pixelônia: 46,8 min |
| Licença de Festolândia | 5h57 | Pijâmia: 46,4 min |
| Licença de Brainrot | 6h42 | Festolândia: 45,3 min |
| Última compra (Picareta 67) | 7h13 | Brainrot: 30,7 min |

- Era 4h58 até a última compra. Os 100 bots, que usam tudo o que a simulação ignora, dão a medida melhor: docs/RELATORIO-BOTS.md.
- Ferramentas dos planetas: cada uma em 2,6 a 6,9 min desde a compra anterior.
- Golpes por minério (poder real da simulação ao chegar → no fim da fase): Banhônia 6/12/22 → 1/2/3; Recreio 6/11/22 → 1/2/3;
  Pixelônia 5/11/21 → 1/2/3; Pijâmia 5/10/20 → 1/1/2; Festolândia 5/10/19 → 1/1/2; Brainrot 5/28/187 → 1/1/1 (a Sessentassetita pede as
  ferramentas do próprio planeta).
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
