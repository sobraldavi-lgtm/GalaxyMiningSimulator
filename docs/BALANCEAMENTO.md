# Balanceamento inicial (hipóteses para testes)

Todos os números ficam em `src/shared/MiningConfig.luau` (jogo) e
`src/shared/Monetization.luau` (Robux). Nenhum valor abaixo foi validado com
jogadores reais; ajuste depois dos primeiros testes.

## Mineração

- Golpes necessários = ⌈resistência ÷ poder total⌉ (GDD). Intervalo mínimo de **0,2 s**
  entre golpes aceitos pelo servidor; alcance de **18 studs** com linha de visão.
- Poder total = poder da ferramenta × (1 + bônus dos pets, máx. +100%) × (1 + Núcleo
  Estelar) × (Boost de Mineração ×2, se ativo) + treino (cliques, até o limite da mochila).
- Depósitos renovam imediatamente (decisão do usuário); cada jogador tem o próprio progresso.

| Minério | Área | Resistência | Peso | Venda |
| --- | --- | --- | --- | --- |
| Ferro espacial / Cobre lunar / Cristal azul | Campo Inicial | 10 / 25 / 60 | 1 / 2 / 3 | 5 / 12 / 30 |
| Prata / Ouro / Esmeralda | Minas do Leste | 120 / 250 / 500 | 4 / 5 / 6 | 60 / 120 / 250 |
| Rubi / Obsidiana / Diamante | Abismo do Oeste | 1.000 / 2.000 / 4.000 | 8 / 10 / 12 | 500 / 1.000 / 2.200 |

## Áreas (barreiras validadas no servidor)

| Área | Requisitos | Observação |
| --- | --- | --- |
| Campo Inicial | livre | ao norte do spawn |
| Minas do Leste | nível 2 + 1.000 Créditos | ≈ depois das primeiras melhorias |
| Abismo do Oeste | Minas do Leste + nível 5 + 15.000 Créditos | fim do conteúdo inicial |

Áreas liberadas continuam após renascer. Quem entra sem permissão volta à entrada.

## Equipamentos e pets

- 20 ferramentas (poder 5 → 5.000; 250 → 1,2 mi Créditos) e 20 mochilas
  (carga 20 → 3.600; 150 → 850 mil Créditos).
- Ovos com Créditos: Estelar 75, Cometa 600, Supernova 2.500, com chances visíveis,
  primeiro pet garantido (Lumini) e garantia de Raro+ na 10ª abertura.
- **Espaços de pet:** 1 no início, 2 no nível 4 (GDD), 3 no nível 8; +2 com o passe.
  Bônus somados, teto de +100%.

## Progressão

- XP: 1 por minério, até 10 por venda. Níveis 0/100/250/450/700 XP, depois +300 por nível.
- 5 missões de ORBI (tutorial) e depois 3 contratos repetíveis.
- Prêmio diário (7 dias), venda automática no nível 5 (80% do valor).
- Renascer: 50.000 × (n + 1) Créditos, +25% nas vendas por renascimento.
- Loja de Fragmentos: 3 melhorias permanentes, 5 níveis cada.

## Robux (opcional)

VIP +10% nas vendas; Espaços de Pet +2; Mochila Dimensional +50% de carga;
Rastro Nebuloso (cosmético); Pacote de Fragmentos +5; Boosts ×2 por 15 min (tempo
corre só online). Todo o conteúdo pode ser concluído sem Robux.
