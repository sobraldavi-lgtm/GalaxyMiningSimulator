# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + bônus dos pets, máx. +500%) × (1 + Núcleo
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
| Bananita / Auralita / Sessentassetita | Brainrot | 3.500.000 / 15.000.000 / 67.000.000 | 40 / 50 / 67 | 4.500.000 / 18.000.000 / 67.000.000 |

Valor ÷ resistência cresce levemente nos planetas (0,55 na Brasa vulcânica, igual ao Diamante, até 0,78 na Asterita; em Brainrot, de 1,29 a 1), então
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
| Brainrot (planeta) | Nebulon + nível 20 + 670.000.000 Créditos | licença no Hangar |

Os planetas são áreas (`Config.Zones` com `Planet`): a licença é comprada no Hangar
(Terra Nova ou terminal da nave de um planeta), com a mesma validação das outras áreas.
Cada licença custa menos que qualquer ferramenta ou mochila do próprio planeta, para
o jogador liberar o planeta antes de comprar o equipamento dele. Na simulação, o nível
nunca é o limite (o jogador chega a Vulkar perto do nível 20); o preço é que regula.

Áreas liberadas continuam após renascer. Quem entra sem permissão volta à entrada.

## Equipamentos e pets

- Terra Nova: 20 ferramentas (Broca de Titânio + Tool01–Tool19; poder 12 → 5.000;
  250 → 1,2 mi Créditos) e 20 mochilas (carga 20 → 3.600; 150 → 850 mil Créditos).
- Planetas: mais 13 ferramentas e 13 mochilas (3 por planeta, 4 em Brainrot), vendidas na Loja Orion e
  nos terminais de loja dos planetas. Total: 33 ferramentas e 33 mochilas.

| Planeta | Ferramentas (poder / preço) | Mochilas (carga / limite de treino / preço) |
| --- | --- | --- |
| Vulkar | Perfurador Vulcânico 7.000 / 6 mi; Martelo de Magma 10.000 / 9,5 mi; Lança Piroclástica 14.000 / 15 mi | Cinzas 4.300 / 185 / 4,5 mi; Lava 5.100 / 203 / 7,5 mi; Ígnea 6.000 / 222 / 12 mi |
| Cryon | Broca Criogênica 20.000 / 33 mi; Pico de Gelo Eterno 28.000 / 46 mi; Emissor Boreal 40.000 / 65 mi | Geada 7.000 / 242 / 27 mi; Glacial 8.200 / 263 / 38 mi; Boreal 9.600 / 285 / 55 mi |
| Nebulon | Cortador Prismático 55.000 / 160 mi; Martelo do Vazio 80.000 / 220 mi; Emissor de Asterita 115.000 / 300 mi | Prismática 11.200 / 308 / 130 mi; Vazio 13.000 / 332 / 180 mi; Asterita 15.000 / 357 / 250 mi |
| Brainrot | Martelo Sapoleone 260.000 / 1,2 bi; Broca Espaguetini 670.000 / 2,7 bi; Emissor Vacalini 2 mi / 6,7 bi; Picareta 67 6,7 mi / 20 bi | Pombolini 19.000 / 385 / 800 mi; Sapoleone 26.000 / 420 / 1,9 bi; Espaguetini 38.000 / 470 / 4,5 bi; Poeira 67 67.000 / 670 / 15 bi |

- Ovos com Créditos (nunca com Robux): Estelar 75, Cometa 600, Supernova 2.500, com
  chances visíveis, primeiro pet garantido (Gato) e garantia de Raro+ na 10ª abertura.
- Ovos dos planetas, só no OVNI de Terra Nova e com o planeta liberado:

| Ovo | Preço | Planeta | Chances (bônus de poder) |
| --- | --- | --- | --- |
| Ovo de Magma | 1.200.000 | Vulkar | Dinossauro 60% (+50%), Cérbero 32% (+65%), Fênix 8% (+85%, Lendário) |
| Ovo Glacial | 6.000.000 | Cryon | Pinguim 60% (+60%), Urso-polar 32% (+80%), Raposa Boreal 8% (+105%, Lendário) |
| Ovo Prismático | 30.000.000 | Nebulon | Coruja 60% (+95%), Capivara 32% (+120%), Dragão Galáctico 8% (+160%, Lendário) |
| Ovo Brainrot | 250.000.000 | Brainrot | Pombolini 45% (+170%), Sapoleone 30% (+200%), Polvorino 17% (+250%, Épico), Vacalini 7% (+350%, Lendário), Don Sessentassete 1% (+670%, Secreto) |

  Cada ovo de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +1.300% (era +500%; ampliado para caberem os três melhores
  pets de Brainrot: 670 + 350 + 250 = 1.270%).

## Progressão

- XP: 1 por minério, até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 14 missões de ORBI; os 3 contratos repetíveis abrem depois da 7ª (transmissor) e correm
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
| Licença de Brainrot | 1h43 | Nebulon: 30,5 min |
| Última compra (Picareta 67) | 2h18 | Brainrot: 35,3 min |

- Ferramentas dos planetas: cada uma em 2,2–5,2 min desde a compra anterior.
- Créditos/s ao liberar cada planeta: 10.576 → 27.454 (Vulkar), 101.048 → 132.469
  (Cryon), 418.229 → 545.471 (Nebulon), 1.712.407 → 3.187.717 (Brainrot); no fim de cada fase o minério mais forte do
  planeta é o que mais rende.
- Golpes por minério (poder real da simulação ao chegar → no fim da fase):
  Vulkar 4/8/15 → 1/2/4; Cryon 6/10/16 → 2/3/5; Nebulon 7/12/19 → 2/4/6; Brainrot 8/34/148 → 1/1/2 (a Sessentassetita pede as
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
