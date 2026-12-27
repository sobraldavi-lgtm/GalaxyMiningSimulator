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
| Brasa vulcânica / Magmita / Pirônio | Vulkar | 30.000 / 60.000 / 110.000 | 14 / 16 / 18 | 16.500 / 35.000 / 68.000 |
| Gelita / Criolita / Aurório | Cryon | 180.000 / 320.000 / 550.000 | 20 / 22 / 25 | 115.000 / 210.000 / 370.000 |
| Prismita / Pedra do vazio / Asterita | Nebulon | 850.000 / 1.400.000 / 2.300.000 | 28 / 32 / 36 | 590.000 / 1.000.000 / 1.700.000 |

Valor ÷ resistência cresce levemente nos planetas (0,55 na Brasa vulcânica, igual ao Diamante, até 0,74 na Asterita), então
o minério novo sempre rende mais Créditos por golpe quando o jogador consegue quebrá-lo.

## Áreas (barreiras validadas no servidor)

| Área | Requisitos | Observação |
| --- | --- | --- |
| Campo Inicial | livre | ao norte do spawn |
| Minas do Leste | nível 2 + 1.000 Créditos | ≈ depois das primeiras melhorias |
| Abismo do Oeste | Minas do Leste + nível 5 + 15.000 Créditos | fim do conteúdo de Terra Nova |
| Vulkar (planeta) | Abismo do Oeste + nível 8 + 2.000.000 Créditos | licença no Hangar |
| Cryon (planeta) | Vulkar + nível 12 + 25.000.000 Créditos | licença no Hangar |
| Nebulon (planeta) | Cryon + nível 16 + 120.000.000 Créditos | licença no Hangar |

Os planetas são áreas (`Config.Zones` com `Planet`): a licença é comprada no Hangar
(Terra Nova ou terminal da nave de um planeta), com a mesma validação das outras áreas.
Cada licença custa menos que qualquer ferramenta ou mochila do próprio planeta, para
o jogador liberar o planeta antes de comprar o equipamento dele. Na simulação, o nível
nunca é o limite (o jogador chega a Vulkar perto do nível 20); o preço é que regula.

Áreas liberadas continuam após renascer. Quem entra sem permissão volta à entrada.

## Equipamentos e pets

- Terra Nova: 20 ferramentas (Broca de Titânio + Tool01–Tool19; poder 12 → 5.000;
  250 → 1,2 mi Créditos) e 20 mochilas (carga 20 → 3.600; 150 → 850 mil Créditos).
- Planetas: mais 9 ferramentas e 9 mochilas (3 por planeta), vendidas na Loja Orion e
  nos terminais de loja dos planetas. Total: 29 ferramentas e 29 mochilas.

| Planeta | Ferramentas (poder / preço) | Mochilas (carga / limite de treino / preço) |
| --- | --- | --- |
| Vulkar | Perfurador Vulcânico 7.000 / 6 mi; Martelo de Magma 10.000 / 9,5 mi; Lança Piroclástica 14.000 / 15 mi | Cinzas 4.300 / 185 / 4,5 mi; Lava 5.100 / 203 / 7,5 mi; Ígnea 6.000 / 222 / 12 mi |
| Cryon | Broca Criogênica 20.000 / 33 mi; Pico de Gelo Eterno 28.000 / 46 mi; Emissor Boreal 40.000 / 65 mi | Geada 7.000 / 242 / 27 mi; Glacial 8.200 / 263 / 38 mi; Boreal 9.600 / 285 / 55 mi |
| Nebulon | Cortador Prismático 55.000 / 160 mi; Martelo do Vazio 80.000 / 220 mi; Emissor de Asterita 115.000 / 300 mi | Prismática 11.200 / 308 / 130 mi; Vazio 13.000 / 332 / 180 mi; Asterita 15.000 / 357 / 250 mi |

- Ovos com Créditos (nunca com Robux): Estelar 75, Cometa 600, Supernova 2.500, com
  chances visíveis, primeiro pet garantido (Gato) e garantia de Raro+ na 10ª abertura.
- Ovos dos planetas, só no OVNI de Terra Nova e com o planeta liberado:

| Ovo | Preço | Planeta | Chances (bônus de poder) |
| --- | --- | --- | --- |
| Ovo de Magma | 1.200.000 | Vulkar | Dinossauro 60% (+50%), Cérbero 32% (+65%), Fênix 8% (+85%, Lendário) |
| Ovo Glacial | 6.000.000 | Cryon | Pinguim 60% (+60%), Urso-polar 32% (+80%), Raposa Boreal 8% (+105%, Lendário) |
| Ovo Prismático | 30.000.000 | Nebulon | Coruja 60% (+95%), Capivara 32% (+120%), Dragão Galáctico 8% (+160%, Lendário) |

  Cada ovo de planeta custa ≈ 2–4 min de mineração na fase dele (abrir 3 de uma vez).
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +500% (era +100%; ampliado para os pets dos planetas — três
  Dragão Galáctico somam +480%).

## Progressão

- XP: 1 por minério, até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 5 missões de ORBI (tutorial) e depois 3 contratos repetíveis.
- Prêmio diário (7 dias), venda automática no nível 5 (80% do valor).
- Renascer: 50.000 × (n + 1) Créditos, +25% nas vendas por renascimento.
- Loja de Fragmentos: 3 melhorias permanentes, 5 níveis cada.

## Simulação da economia (`tools/simulate_economy.py`)

`python3 tools/simulate_economy.py [--verbose]` lê os números do `MiningConfig.luau` e
simula um jogador eficiente: 1 golpe a cada 0,2 s, minério liberado de maior
Créditos/s, 20 s de caminhada por venda (ou venda automática a 80% a partir do nível
5, se render mais), compra sempre o item mais barato disponível (próxima ferramenta,
próxima mochila, próxima área, ovos da fase) e pets "típicos" por fase (ex.: 3 Ovos de
Magma → Dinossauro + Cérbero + Panda = +147%). Sem treino, perks, boosts, renascimento nem
Robux (cenário conservador). Sai com erro se alguma meta falhar. Resultado atual:

| Etapa | Tempo (acumulado) | Duração da fase |
| --- | --- | --- |
| Minas do Leste | 4,0 min | — |
| Abismo do Oeste | 11,2 min | — |
| Licença de Vulkar | 33,2 min | Terra Nova: 33,2 min |
| Licença de Cryon | 59,3 min | Vulkar: 26,1 min |
| Licença de Nebulon | 1h30 | Cryon: 31,3 min |
| Última compra (Emissor de Asterita) | 2h00 | Nebulon: 29,9 min |

- Ferramentas dos planetas: cada uma em 2,8–4,9 min desde a compra anterior.
- Créditos/s ao liberar cada planeta: 8.800 → 21.935 (Vulkar), 79.064 → 112.690
  (Cryon), 351.683 → 438.688 (Nebulon); no fim de cada fase o minério mais forte do
  planeta é o que mais rende.
- Golpes por minério (poder real da simulação ao chegar → no fim da fase):
  Vulkar 4/8/15 → 1/2/4; Cryon 6/10/16 → 2/3/5; Nebulon 7/12/19 → 2/4/6. O minério mais
  forte de cada planeta exige 15+ golpes com o equipamento da fase anterior.
- Como em Terra Nova, dentro de um planeta o minério mais forte que o jogador já quebra
  costuma render mais; os minérios mais fracos servem para contratos e para quem
  acabou de chegar.

Limitações: não modela o tempo de decisão do jogador, a sorte dos ovos, os contratos,
o prêmio diário nem renascimentos; nenhum número foi validado com jogadores ou no Studio.
`tests/balance.spec.luau` verifica a consistência dos dados (ordem de preço/poder,
chances somando 100, referências de pets, ovos, áreas e minérios).

## Robux (opcional)

VIP +10% nas vendas; Espaços de Pet +2; Mochila Dimensional +50% de carga;
Rastro Nebuloso (cosmético); Pacote de Fragmentos +5; Boosts ×2 por 15 min (tempo
corre só online). Todo o conteúdo pode ser concluído sem Robux; Créditos e ovos não são vendidos por Robux.
