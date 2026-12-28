# 100 bots jogando a campanha inteira (28/12/2026)

**Aviso:** são robôs num Roblox simulado (`tools/simulador`), não pessoas e não o Studio. Os scripts
do servidor e o mapa são os do jogo. O ritmo de clique, o tempo nos menus e as preferências de cada bot
são suposições minhas, listadas em `PERFIS`, no arquivo `tools/simular_bots.py`. Os tempos servem para
comparar uma opção com outra; o tempo de um jogador real pode ser bem diferente.

## Resultado

**LoloCoxinha zerou primeiro, em 3h08 de jogo**, só 47 segundos antes de TinaPedrada. Os 100 bots
zeraram, sem erro nem aviso no servidor. O tempo do meio foi 5h30 e a última, LaraCoxinha (do perfil
Celular), levou 10h15.

| Lugar | Bot | Jeito de jogar | Tempo | Cliques por segundo |
| --- | --- | --- | --- | --- |
| 1º | LoloCoxinha | Otimizador | 3h08min12s | 4,8 |
| 2º | TinaPedrada | Apressado | 3h08min59s | 4,4 |
| 3º | MaxPixel | Otimizador | 3h09min41s | 4,5 |
| 4º | RaulBroca | Otimizador | 3h09min45s | 4,3 |
| 5º | GabiBroca | Apressado | 3h12min45s | 4,2 |

| Jeito de jogar (10 bots cada) | Melhor | Do meio |
| --- | --- | --- |
| Otimizador (faz conta antes de comprar) | 3h08 | 3h18 |
| Apressado (guarda tudo para a próxima licença) | 3h08 | 3h27 |
| Renascedor (renasce de uma a seis vezes) | 3h24 | 4h00 |
| Ferramenteiro (ferramenta primeiro) | 3h47 | 4h19 |
| Colecionador (quer todos os pets) | 3h49 | 5h02 |
| Mochileiro (mochila primeiro) | 5h07 | 5h45 |
| Econômico (compra o mais barato) | 5h30 | 6h23 |
| Guiado (só segue as missões) | 5h41 | 6h36 |
| Celular (toque mais lento) | 6h07 | 6h50 |
| Distraído (passeia, erra a conta, demora no menu) | 6h24 | 8h31 |

"Zerar" é terminar a 17ª missão, "Seis sete", no planeta Brainrot. É o mesmo tempo que aparece no quadro
"Mais rápidos" do Top 50.

Repeti com outros dois grupos de cem bots. Venceram NicoBroca (Apressado, 3h06) e LaraLunar (Apressado, 2h57), e o
tempo do meio foi 5h16 e 5h40. Otimizador e Apressado ganharam sempre: quem clica rápido e corre para a próxima licença
zera em cerca de três horas.

## A jornada de LoloCoxinha

| Mundo | Abriu | Bot do meio | Tinha o dinheiro antes, mas faltava nível |
| --- | --- | --- | --- |
| Minas do Leste | 0h03 | 0h04 | |
| Abismo do Oeste | 0h16 | 0h19 | 7 min |
| Vulkar | 0h26 | 0h49 | |
| Cryon | 0h49 | 1h22 | |
| Nebulon | 1h10 | 1h59 | 2 min |
| Lanchônia | 1h41 | 2h40 | **17 min** |
| Banhônia | 2h02 | 3h20 | 7 min |
| Recreio | 2h23 | 4h11 | 2 min |
| Brainrot | 2h47 | 4h59 | |
| Zerou | 3h08 | 5h30 | |

Foram 38.587 cliques, 7.949 minérios, 39 ovos e 21 viagens, sem renascer nenhuma vez. O segredo foi gastar em
ferramenta e não em mochila: comprou 18 mochilas, contra 25 do bot do meio, e abriu cada licença assim que podia.

### As dificuldades que ele enfrentou

1. **Dinheiro na mão e porta fechada.** Cinco licenças esperaram pelo nível, 35 minutos somados. A pior foi a
   da Lanchônia: ele juntou o preço com 1h24 e só chegou ao nível 20 com 1h41. Cada minério vale 1 de XP
   em qualquer mundo, então quem joga bem junta dinheiro mais rápido que XP.
2. **Vinte e dois minutos sem comprar nada.** Foi em Nebulon, na mesma espera. Antes de Banhônia houve outro
   trecho de 10 minutos.
3. **Quinze minutos na missão "Pedra que cai"**, que só anda quando um meteoro cai.
4. **A última missão é comprida.** São 67 Sessentassetitas. Quando ele chegou ao Brainrot, cada uma pedia 197
   golpes; ele precisou de mais dois pets, uma ferramenta e três mochilas para baixar para 82.
5. **Dedo cansado.** Minerar foi 76% da partida, um clique por golpe. Nenhuma pessoa mantém 4,8 cliques por segundo
   por mais de duas horas.
6. **Ovos repetidos.** Dos 39 ovos, 17 vieram com pet que ele já tinha.

## O que atrapalhou os outros 99

- **A velocidade do dedo decide quase tudo.** Minerar toma 68% do tempo de jogo.

  | Cliques por segundo | Bots | Tempo do meio |
  | --- | --- | --- |
  | 1,5 a 2,5 | 12 | 8h31 |
  | 2,5 a 3,2 | 30 | 6h38 |
  | 3,2 a 4 | 39 | 4h47 |
  | 4 a 5 | 19 | 3h23 |

- **O nível 5 do Abismo do Oeste parou todos os 100 bots**, que já tinham os 15.000 Créditos. A espera do meio foi de
  6 minutos e a maior, de 12. Nas licenças de Nebulon em diante, de 15 a 32 bots passaram por isso; a pior espera foi de
  31 minutos, na Lanchônia.
- **Esperar o meteoro** levou 11 minutos para o bot do meio e 49 no pior caso. A vida do meteoro conta todos os jogadores
  do planeta, mesmo quem não foi até ele. Com 20 jogadores no servidor a missão demorou quase o dobro do que com 10.
- **Poucas missões nos planetas.** Depois de Vulkar, a única missão de cada planeta é abrir o próximo: passam 38
  minutos entre uma e outra, para o bot do meio.
- **Trechos sem novidade.** O bot do meio teve três períodos de mais de 10 minutos sem comprar nada; o maior durou
  14 minutos.
- **Ovos repetidos:** 45% dos ovos abertos.

Voltar a Terra Nova para abrir ovos, que eu achava que seria um problema, custou só 1% do tempo.

## Erros encontrados e corrigidos

- **No jogo:** um jogador parado na frente de outro bloqueava a mineração, porque o servidor tratava o corpo como parede.
  Na primeira rodada isso engoliu 2.338 golpes. Agora nenhum corpo conta, e a rodada final teve 4 golpes barrados em
  4,5 milhões de cliques.
- **Nos bots:** numa rodada anterior, quem ligava a venda automática nunca voltava ao balcão e terminava horas mais
  tarde. O defeito era do robô. Os números deste relatório são da rodada feita depois do conserto.

## O que pode ser alterado

**Nada disto está no jogo.** Medi cada ideia rodando os mesmos 50 bots com e sem a mudança, em
servidores de 10 jogadores. "Mais rápido" é a diferença do bot do meio; até 3% não quer dizer nada.

| Ideia | O que mudou na medição |
| --- | --- |
| **Segurar para minerar** (4,8 golpes por segundo sem soltar o botão) | 23% mais rápido. A distância entre o primeiro e o último bot cai de 7 para 2 horas |
| **Minério de planeta vale 2 de XP** | De Nebulon em diante ninguém mais espera nível com dinheiro na mão (antes, até 31 min). O tempo total fica igual |
| **Abismo do Oeste no nível 4** e **meteoro a cada 200 s** (hoje 330 s) | A espera no Abismo cai de 7 para 3,5 min e a do meteoro, de 6 para 3 min. O tempo total fica igual |
| **Renascimento mais caro** (preço × 4 a cada vez) | Hoje, renascer 5 vezes no começo deixa a campanha 19% mais rápida para 47 de 50 bots. Com o preço novo, 11% |
| **Venda automática pagando mais** (hoje 80%) | Quem liga termina 7% mais tarde (45 de 50 bots). Ela é apresentada como vantagem e atrapalha |

Sobre renascer: o preço sobe pouco (50 mil a mais por vez) e o bônus não tem limite. Um bot que só renascia chegou a 38
renascimentos em 5 horas, um a cada 5 minutos no fim, sem passar de Cryon. O quadro "Mais renascidos" vai premiar quem faz
isso.

Ideias que não medi, porque os bots não se entediam:

- Duas missões no meio de cada planeta (por exemplo, minerar o segundo minério e falar com uma estátua), para cobrir os 38
  minutos entre licenças.
- Pet repetido virar algo útil, como melhorar o pet que já existe. Hoje devolve metade do preço.
- A vida do meteoro contar só quem bateu nele.

**Por onde eu começaria:** segurar para minerar, XP em dobro nos planetas e Abismo no nível 4. São mudanças pequenas e atacam as
travas mais comuns. O clique continua valendo; segurar seria uma opção.

## Como repetir

```
rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
python3 tools/simular_bots.py --horas 20
python3 tools/simular_bots.py --horas 20 --bots 50 --segurar
python3 tools/simular_bots.py --horas 20 --bots 50 --renascer 5
python3 tools/simular_bots.py --horas 20 --bots 50 --venda-automatica nao
python3 tools/simular_bots.py --horas 20 --bots 50 --troca "Price = 15000, Level = 5=>Price = 15000, Level = 4"
```

São cinco servidores com 20 bots cada. A semente 67 cria sempre os mesmos cem perfis; `--semente 68` cria outros cem.
