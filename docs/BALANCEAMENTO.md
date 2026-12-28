# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + bônus dos pets, máx. +15.000%) × (1 + Núcleo
  Estelar) × (Boost de Mineração ×2, se ativo) + treino (cliques, até o limite da mochila).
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
| Bananita / Auralita / Sessentassetita | Brainrot | 1,7 bi / 10 bi / 67 bi | 130 / 250 / 670 | 2,2 bi / 13 bi / 67 bi |

Valor ÷ resistência cresce levemente nos planetas (0,55 na Brasa vulcânica, igual ao Diamante, até 0,78 na Asterita; ≈ 1 a 1,3 da Lanchônia a Brainrot), então
o minério novo sempre rende mais Créditos por golpe quando o jogador consegue quebrá-lo.

## Venda perto da mina, veios dourados e meteoros (28/12/2026)

| Item | Regra | Por quê |
| --- | --- | --- |
| Estação de Venda e terminais dos planetas | 100% do preço | continua sendo a melhor venda |
| Postos das minas (`SalePost.Rate`) | 90% do preço | caminhada de ≈ 7 s em vez de ≈ 20 s |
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
| Abismo do Oeste | Minas do Leste + nível 5 + 15.000 Créditos | fim do conteúdo de Terra Nova |
| Vulkar (planeta) | Abismo do Oeste + nível 8 + 2.000.000 Créditos | licença no Hangar |
| Cryon (planeta) | Vulkar + nível 12 + 25.000.000 Créditos | licença no Hangar |
| Nebulon (planeta) | Cryon + nível 16 + 120.000.000 Créditos | licença no Hangar |
| Lanchônia (planeta) | Nebulon + nível 20 + 570 mi Créditos | licença no Hangar |
| Banhônia (planeta) | Lanchônia + nível 24 + 4,1 bi Créditos | licença no Hangar |
| Recreio (planeta) | Banhônia + nível 28 + 34 bi Créditos | licença no Hangar |
| Brainrot (planeta) | Recreio + nível 32 + 450 bi Créditos | licença no Hangar |

Os planetas são áreas (`Config.Zones` com `Planet`): a licença é comprada no Hangar
(Terra Nova ou terminal da nave de um planeta), com a mesma validação das outras áreas.
Cada licença custa menos que qualquer ferramenta ou mochila do próprio planeta, para
o jogador liberar o planeta antes de comprar o equipamento dele. Na simulação, o nível
nunca é o limite (o jogador chega a Vulkar perto do nível 20); o preço é que regula.

Áreas liberadas continuam após renascer. Quem entra sem permissão volta à entrada.

## Equipamentos e pets

- Terra Nova: 20 ferramentas (Broca de Titânio + Tool01–Tool19; poder 12 → 5.000;
  250 → 1,2 mi Créditos) e 20 mochilas (carga 20 → 3.600; 150 → 850 mil Créditos).
- Planetas: mais 25 ferramentas e 25 mochilas (3 por planeta até Nebulon, 4 por planeta depois), vendidas na Loja Orion e
  nos terminais de loja dos planetas. Total: 45 ferramentas e 45 mochilas.

| Planeta | Ferramentas (poder / preço) | Mochilas (carga / limite de treino / preço) |
| --- | --- | --- |
| Vulkar | Perfurador Vulcânico 7.000 / 6 mi; Martelo de Magma 10.000 / 9,5 mi; Lança Piroclástica 14.000 / 15 mi | Cinzas 4.300 / 185 / 4,5 mi; Lava 5.100 / 203 / 7,5 mi; Ígnea 6.000 / 222 / 12 mi |
| Cryon | Broca Criogênica 20.000 / 33 mi; Pico de Gelo Eterno 28.000 / 46 mi; Emissor Boreal 40.000 / 65 mi | Geada 7.000 / 242 / 27 mi; Glacial 8.200 / 263 / 38 mi; Boreal 9.600 / 285 / 55 mi |
| Nebulon | Cortador Prismático 55.000 / 160 mi; Martelo do Vazio 80.000 / 220 mi; Emissor de Asterita 115.000 / 300 mi | Prismática 11.200 / 308 / 130 mi; Vazio 13.000 / 332 / 180 mi; Asterita 15.000 / 357 / 250 mi |
| Lanchônia | Broca Salsichau 170 mil / 740 mi; Lâmina Sashimiau 250 mil / 1,1 bi; Martelo Hipoburger 370 mil / 1,8 bi; Picareta Coxinha Real 550 mil / 2,8 bi | Salsichau 19.000 / 385 / 620 mi; Fritouriço 22.500 / 410 / 800 mi; Hipoburger 26.500 / 440 / 1,2 bi; Rei Coxinha 31.000 / 475 / 1,9 bi |
| Banhônia | Emissor Patonildo 900 mil / 6 bi; Broca Papelúcio 1,35 mi / 11 bi; Martelo Desentupolvo 2 mi / 16 bi; Emissor Chuveirante 3 mi / 27 bi | Patonildo 37.000 / 510 / 4,4 bi; Papelúcio 43.500 / 550 / 6,6 bi; Desentupolvo 51.000 / 590 / 12 bi; Chuveirante 60.000 / 635 / 17 bi |
| Recreio | Broca Lapirafa 4,5 mi / 62 bi; Martelo Colacol 7 mi / 99 bi; Lâmina Dicionáguia 11 mi / 170 bi; Picareta Prova Surpresa 16 mi / 250 bi | Mochiluga 71.000 / 680 / 41 bi; Colacol 83.000 / 730 / 67 bi; Dicionáguia 97.000 / 785 / 110 bi; Prova Surpresa 115.000 / 845 / 180 bi |
| Brainrot | Martelo Sapoleone 40 mi / 990 bi; Broca Espaguetini 150 mi / 2,7 tri; Emissor Vacalini 670 mi / 8,6 tri; Picareta 67 6,7 bi / 32 tri | Pombolini 150.000 / 1.000 / 660 bi; Sapoleone 240.000 / 1.500 / 1,6 tri; Espaguetini 400.000 / 2.500 / 4,8 tri; Poeira 67 670.000 / 6.700 / 16 tri |

- Ovos com Créditos (nunca com Robux): Estelar 75, Cometa 600, Supernova 2.500, com
  chances visíveis, primeiro pet garantido (Gato) e garantia de Raro+ na 10ª abertura.
- Ovos dos planetas, só no OVNI de Terra Nova e com o planeta liberado:

| Ovo | Preço | Planeta | Chances (bônus de poder) |
| --- | --- | --- | --- |
| Ovo de Magma | 1.200.000 | Vulkar | Dinossauro 60% (+50%), Cérbero 32% (+65%), Fênix 8% (+85%, Lendário) |
| Ovo Glacial | 6.000.000 | Cryon | Pinguim 60% (+60%), Urso-polar 32% (+80%), Raposa Boreal 8% (+105%, Lendário) |
| Ovo Prismático | 30.000.000 | Nebulon | Coruja 60% (+95%), Capivara 32% (+120%), Dragão Galáctico 8% (+160%, Lendário) |
| Ovo Lanche | 130 mi | Lanchônia | Salsichau 45% (+150%), Fritouriço 30% (+170%), Sashimiau 17% (+210%, Épico), Hipoburger 7% (+280%, Lendário), Rei Coxinha I 1% (+400%, Secreto) |
| Ovo de Espuma | 1,1 bi | Banhônia | Patonildo 45% (+260%), Papelúcio 30% (+300%), Desentupolvo 17% (+370%, Épico), Banhossauro 7% (+500%, Lendário), Dom Chuveirante 1% (+750%, Secreto) |
| Ovo de Caderno | 9,4 bi | Recreio | Lapirafa 45% (+480%), Mochiluga 30% (+550%), Colacol 17% (+700%, Épico), Dicionáguia 7% (+950%, Lendário), Prova Surpresa 1% (+1.500%, Secreto) |
| Ovo Brainrot | 93 bi | Brainrot | Pombolini 45% (+1.600%), Sapoleone 30% (+1.900%), Polvorino 17% (+2.400%, Épico), Vacalini 7% (+3.300%, Lendário), Don Sessentassete 1% (+6.700%, Secreto) |

  Cada ovo de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +15.000% (era +1.300%). Os três melhores pets somam 6.700 + 3.300 +
  2.400 = 12.400%; os cinco, com o passe de espaços, 15.900%, e aí o teto vale.

## Progressão

- XP: 1 por minério, até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 17 missões de ORBI; os 3 contratos repetíveis abrem depois da 7ª (transmissor) e correm
  junto com o resto da campanha.
- Prêmio diário (7 dias), venda automática no nível 5 (80% do valor).
- Renascer: 50.000 × (n + 1) Créditos, +25% nas vendas por renascimento.
- Loja de Fragmentos: 3 melhorias permanentes, 5 níveis cada.

## Simulação da economia (`tools/simulate_economy.py`)

`python3 tools/simulate_economy.py [--verbose]` lê os números do `MiningConfig.luau` e
simula um jogador eficiente: 1 golpe a cada 0,2 s, minério liberado de maior
Créditos/s, a venda que render mais (Estação a 20 s, posto a 7 s com 90%, terminal do
planeta pela distância da planta, ou venda automática a partir do nível 5), veios dourados
pela média, compra sempre o item mais barato disponível (próxima ferramenta,
próxima mochila, próxima área, ovos da fase) e pets "típicos" por fase (ex.: 3 Ovos de
Magma → Dinossauro + Cérbero + Panda = +147%). Sem treino, perks, boosts, renascimento nem
Robux (cenário conservador). Sai com erro se alguma meta falhar. Resultado atual:

| Etapa | Tempo (acumulado) | Duração da fase |
| --- | --- | --- |
| Minas do Leste | 2,5 min | — |
| Abismo do Oeste | 8,0 min | — |
| Licença de Vulkar | 26,1 min | Terra Nova: 26,1 min |
| Licença de Cryon | 46,7 min | Vulkar: 20,6 min |
| Licença de Nebulon | 1h13 | Cryon: 26,4 min |
| Licença da Lanchônia | 1h42 | Nebulon: 29,5 min |
| Licença da Banhônia | 2h12 | Lanchônia: 30,1 min |
| Licença do Recreio | 2h44 | Banhônia: 32,0 min |
| Licença de Brainrot | 3h17 | Recreio: 32,4 min |
| Última compra (Picareta 67) | 3h43 | Brainrot: 26,4 min |

- Ferramentas dos planetas: cada uma em 2,2–4,2 min desde a compra anterior.
- Créditos/s ao liberar cada planeta: 10.576 → 27.454 (Vulkar), 101.048 → 132.469
  (Cryon), 418.229 → 545.471 (Nebulon), 1,71 → 2,77 mi (Lanchônia),
  17,0 → 20,3 mi (Banhônia), 136 → 180 mi (Recreio), 1,66 → 1,79 bi (Brainrot); no fim de cada fase o minério mais forte do
  planeta é o que mais rende.
- Golpes por minério (poder real da simulação ao chegar → no fim da fase):
  Vulkar 4/8/15 → 1/2/4; Cryon 6/10/16 → 2/3/5; Nebulon 7/12/19 → 2/4/6; Lanchônia 8/14/25 → 2/2/4; Banhônia 7/15/27 → 1/2/4;
  Recreio 7/15/28 → 1/2/3; Brainrot 8/42/280 → 1/1/1 (a Sessentassetita pede as
  ferramentas do próprio planeta). O minério mais
  forte de cada planeta exige 15+ golpes com o equipamento da fase anterior.
- Como em Terra Nova, dentro de um planeta o minério mais forte que o jogador já quebra
  costuma render mais; os minérios mais fracos servem para contratos e para quem
  acabou de chegar.

Limitações: não modela o tempo de decisão do jogador, a sorte dos ovos, os contratos,
os meteoros, o prêmio diário nem renascimentos; nenhum número foi validado com jogadores ou no Studio.
`tests/balance.spec.luau` verifica a consistência dos dados (ordem de preço/poder,
chances somando 100, referências de pets, ovos, áreas e minérios).

## Robux (opcional)

VIP +10% nas vendas; Espaços de Pet +2; Mochila Dimensional +50% de carga;
Rastro Nebuloso (cosmético); Pacote de Fragmentos +5; Boosts ×2 por 15 min (tempo
corre só online). Todo o conteúdo pode ser concluído sem Robux; Créditos e ovos não são vendidos por Robux.
