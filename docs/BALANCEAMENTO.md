# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + bônus dos pets, máx. +125.000%) × (1 + Núcleo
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
| Moedita / Pixelita / Vidaextrita | Pixelônia | 1,6 bi / 3,3 bi / 6,6 bi | 130 / 146 / 165 | 2 bi / 4,2 bi / 8,6 bi |
| Travesseirita / Cobertita / Sonhonita | Pijâmia | 16 bi / 32 bi / 64 bi | 190 / 215 / 245 | 19 bi / 39 bi / 80 bi |
| Confetita / Balonita / Brigadeirita | Festolândia | 155 bi / 310 bi / 620 bi | 290 / 325 / 365 | 175 bi / 360 bi / 730 bi |
| Bananita / Auralita / Sessentassetita | Brainrot | 1,7 tri / 10 tri / 67 tri | 400 / 500 / 670 | 1,9 tri / 12 tri / 67 tri |

Valor ÷ resistência cresce levemente nos planetas (0,55 na Brasa vulcânica, igual ao Diamante, até 0,78 na Asterita; ≈ 1 a 1,3 da Lanchônia a Festolândia e ≈ 1 em Brainrot), então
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
| Abismo do Oeste | Minas do Leste + nível 4 + 15.000 Créditos | fim do conteúdo de Terra Nova |
| Vulkar (planeta) | Abismo do Oeste + nível 8 + 2.000.000 Créditos | licença no Hangar |
| Cryon (planeta) | Vulkar + nível 12 + 25.000.000 Créditos | licença no Hangar |
| Nebulon (planeta) | Cryon + nível 16 + 120.000.000 Créditos | licença no Hangar |
| Lanchônia (planeta) | Nebulon + nível 20 + 570 mi Créditos | licença no Hangar |
| Banhônia (planeta) | Lanchônia + nível 24 + 4,1 bi Créditos | licença no Hangar |
| Recreio (planeta) | Banhônia + nível 28 + 34 bi Créditos | licença no Hangar |
| Pixelônia (planeta) | Recreio + nível 32 + 300 bi Créditos | licença no Hangar |
| Pijâmia (planeta) | Pixelônia + nível 36 + 2,7 tri Créditos | licença no Hangar |
| Festolândia (planeta) | Pijâmia + nível 40 + 25 tri Créditos | licença no Hangar |
| Brainrot (planeta) | Festolândia + nível 44 + 400 tri Créditos | licença no Hangar |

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
| Vulkar | Perfurador Vulcânico 7.000 / 6 mi; Martelo de Magma 10.000 / 9,5 mi; Lança Piroclástica 14.000 / 15 mi | Cinzas 4.300 / 185 / 4,5 mi; Lava 5.100 / 203 / 7,5 mi; Ígnea 6.000 / 222 / 12 mi |
| Cryon | Broca Criogênica 20.000 / 33 mi; Pico de Gelo Eterno 28.000 / 46 mi; Emissor Boreal 40.000 / 65 mi | Geada 7.000 / 242 / 27 mi; Glacial 8.200 / 263 / 38 mi; Boreal 9.600 / 285 / 55 mi |
| Nebulon | Cortador Prismático 55.000 / 160 mi; Martelo do Vazio 80.000 / 220 mi; Emissor de Asterita 115.000 / 300 mi | Prismática 11.200 / 308 / 130 mi; Vazio 13.000 / 332 / 180 mi; Asterita 15.000 / 357 / 250 mi |
| Lanchônia | Broca Salsichau 170 mil / 740 mi; Lâmina Sashimiau 250 mil / 1,1 bi; Martelo Hipoburger 370 mil / 1,8 bi; Picareta Coxinha Real 550 mil / 2,8 bi | Salsichau 19.000 / 385 / 620 mi; Fritouriço 22.500 / 410 / 800 mi; Hipoburger 26.500 / 440 / 1,2 bi; Rei Coxinha 31.000 / 475 / 1,9 bi |
| Banhônia | Emissor Patonildo 900 mil / 6 bi; Broca Papelúcio 1,35 mi / 11 bi; Martelo Desentupolvo 2 mi / 16 bi; Emissor Chuveirante 3 mi / 27 bi | Patonildo 37.000 / 510 / 4,4 bi; Papelúcio 43.500 / 550 / 6,6 bi; Desentupolvo 51.000 / 590 / 12 bi; Chuveirante 60.000 / 635 / 17 bi |
| Recreio | Broca Lapirafa 4,5 mi / 62 bi; Martelo Colacol 7 mi / 99 bi; Lâmina Dicionáguia 11 mi / 170 bi; Picareta Prova Surpresa 16 mi / 250 bi | Mochiluga 71.000 / 680 / 41 bi; Colacol 83.000 / 730 / 67 bi; Dicionáguia 97.000 / 785 / 110 bi; Prova Surpresa 115.000 / 845 / 180 bi |
| Pixelônia | Martelo Joystinha 24 mi / 560 bi; Broca Cartuchorro 37 mi / 900 bi; Lâmina Miaupixel 57 mi / 1,5 tri; Picareta Chefão Final 86 mi / 2,3 tri | Controlagarto 125.000 / 900 / 370 bi; Cartuchorro 138.000 / 960 / 610 bi; Miaupixel 153.000 / 1.020 / 1 tri; Chefão Final 170.000 / 1.090 / 1,6 tri |
| Pijâmia | Martelo Pantufoca 130 mi / 5 tri; Emissor Abajuruja 200 mi / 8,1 tri; Broca Bocejacaré 310 mi / 13 tri; Picareta Monstro da Cama 470 mi / 21 tri | Contovelha 185.000 / 1.160 / 3,3 tri; Abajuruja 205.000 / 1.240 / 5,5 tri; Bocejacaré 226.000 / 1.320 / 9 tri; Monstro da Cama 250.000 / 1.410 / 14,5 tri |
| Festolândia | Emissor Cornetucano 720 mi / 46 tri; Martelo Presentatu 1,1 bi / 74 tri; Lâmina Pinhacórnio 1,7 bi / 120 tri; Picareta Bolossal 2,6 bi / 190 tri | Bexigau 275.000 / 1.500 / 30 tri; Presentatu 305.000 / 1.600 / 50 tri; Pinhacórnio 340.000 / 1.710 / 82 tri; Bolossal 385.000 / 1.830 / 130 tri |
| Brainrot | Martelo Sapoleone 6,7 bi / 800 tri; Broca Espaguetini 24 bi / 2,2 qua; Emissor Vacalini 110 bi / 7 qua; Picareta 67 670 bi / 26 qua | Pombolini 420.000 / 2.000 / 560 tri; Sapoleone 500.000 / 2.700 / 1,3 qua; Espaguetini 580.000 / 4.000 / 3,9 qua; 67 670.000 / 6.700 / 13 qua |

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
| Ovo de Pixel | 82 bi | Pixelônia | Controlagarto 45% (+900%), Joystinha 30% (+1.050%), Cartuchorro 17% (+1.350%, Épico), Miaupixel 7% (+1.850%, Lendário), Chefão Final 1% (+2.900%, Secreto) |
| Ovo de Travesseiro | 740 bi | Pijâmia | Contovelha 45% (+1.700%), Pantufoca 30% (+2.000%), Abajuruja 17% (+2.600%, Épico), Bocejacaré 7% (+3.500%, Lendário), Monstro da Cama 1% (+5.600%, Secreto) |
| Ovo de Festa | 6,8 tri | Festolândia | Bexigau 45% (+3.300%), Cornetucano 30% (+3.800%), Presentatu 17% (+5.000%, Épico), Pinhacórnio 7% (+6.800%, Lendário), Bolossal 1% (+11.000%, Secreto) |
| Ovo Brainrot | 85 tri | Brainrot | Pombolini Tenisini 45% (+12.000%), Sapoleone Torradini 30% (+14.500%), Polvorino Espaguetini 17% (+19.000%, Épico), Vacalini Foguetini 7% (+27.000%, Lendário), Don Sessentassete 1% (+67.000%, Secreto) |

  Cada ovo de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +125.000% (era +15.000%). Os três melhores pets somam 67.000 + 27.000 +
  19.000 = 113.000%; os cinco, com o passe de espaços, 139.500%, e aí o teto vale.

## Progressão

- XP: 1 por minério em Terra Nova, 2 nos planetas (desde 29/12/2026), até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 20 missões de ORBI; os 3 contratos repetíveis abrem depois da 7ª (transmissor) e correm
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
| Abismo do Oeste | 7,2 min | — |
| Licença de Vulkar | 25,7 min | Terra Nova: 25,7 min |
| Licença de Cryon | 46,3 min | Vulkar: 20,6 min |
| Licença de Nebulon | 1h12 | Cryon: 26,4 min |
| Licença da Lanchônia | 1h42 | Nebulon: 29,5 min |
| Licença da Banhônia | 2h12 | Lanchônia: 30,1 min |
| Licença do Recreio | 2h44 | Banhônia: 32,0 min |
| Licença de Pixelônia | 3h15 | Recreio: 30,9 min |
| Licença de Pijâmia | 3h43 | Pixelônia: 28,1 min |
| Licença de Festolândia | 4h10 | Pijâmia: 27,2 min |
| Licença de Brainrot | 4h37 | Festolândia: 26,8 min |
| Última compra (Picareta 67) | 4h58 | Brainrot: 20,9 min |

- Ferramentas dos planetas: cada uma em 2,2–4,2 min desde a compra anterior.
- Créditos/s ao liberar cada planeta: 10.576 → 27.454 (Vulkar), 101.048 → 132.469
  (Cryon), 418.229 → 545.471 (Nebulon), 1,71 → 2,77 mi (Lanchônia),
  17,0 → 20,3 mi (Banhônia), 136 → 180 mi (Recreio), 1,66 → 1,78 bi (Pixelônia),
  16,3 → 16,6 bi (Pijâmia), 153 → 157 bi (Festolândia), 1,39 → 1,66 tri (Brainrot); no fim de cada fase o minério mais forte do
  planeta é o que mais rende.
- Golpes por minério (poder real da simulação ao chegar → no fim da fase):
  Vulkar 4/8/15 → 1/2/4; Cryon 6/10/16 → 2/3/5; Nebulon 7/12/19 → 2/4/6; Lanchônia 8/14/25 → 2/2/4; Banhônia 7/15/27 → 1/2/4;
  Recreio 7/15/28 → 1/2/3; Pixelônia e Pijâmia 7/14/28 → 1/2/3; Festolândia 7/14/27 → 1/2/3; Brainrot 8/42/281 → 1/1/1 (a Sessentassetita pede as
  ferramentas do próprio planeta). O minério mais
  forte de cada planeta exige 15+ golpes com o equipamento da fase anterior.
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
