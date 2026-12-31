# 100 bots jogando a campanha inteira

**Aviso:** são robôs num Roblox simulado (`tools/simulador`), não pessoas e não o Studio. Os scripts
do servidor e o mapa são os do jogo. O ritmo de clique, o tempo nos menus e as preferências de cada bot
são suposições minhas, listadas em `PERFIS`, no arquivo `tools/simular_bots.py`. Os tempos servem para
comparar uma opção com outra; o tempo de um jogador real pode ser bem diferente.

## Conferência rápida: fusão de pets (31/12/2026)

Duas rodadas de 20 bots em cada versão, com os mesmos dois sorteios iniciais (40 contra 40). A pergunta: **trocar as estrelas pela fusão encurtou a
campanha? Não.**

| Medida | Com estrelas | Com fusão |
| --- | --- | --- |
| Zeraram | 40 de 40 | 40 de 40 |
| Primeiro | 8h10 | 8h59 |
| Bot do meio | 11h00 | 10h42 |
| Média | 10h58 | 11h11 |
| Último | 15h22 | 15h42 |
| Ovos abertos, do meio | 84 | 90 |
| Pets repetidos, média | 50 | 61 |
| Fusões, do meio | não havia | 4 (de 1 a 10) |

- **Primeira fusão:** por volta de 3h de jogo no bot do meio. Todos fizeram pelo menos uma.
- **Níveis:** 154 fusões de Ouro, 17 de Cristal e 4 da Galáxia nos 40 bots. O pet da Galáxia ficou raro, como devia.
- **Bot travado:** na primeira rodada, um Econômico ficou seis horas no andar 299 com dinheiro sobrando. O jogo já dizia "Mais força agora: abrir ovo",
  mas o bot tinha um limite de três aberturas por ovo e ignorava o aviso. Agora ele segue o aviso depois de três derrotas sem recorde. A versão com
  estrelas rodou com o bot antigo, mais teimoso; mesmo assim, a nova não ficou mais curta.

## Conferência rápida: três OVNIs por mundo (31/12/2026)

Os mesmos 20 bots, com o mesmo sorteio inicial, indo até cada nave para abrir o ovo. A pergunta: **com 33 ovos, a campanha encurtou?**
Na primeira tentativa, sim, quase uma hora. Com dois ajustes, voltou ao tempo de antes.

| Medida | Um OVNI por mundo | Três, sem ajuste | Três, versão final |
| --- | --- | --- | --- |
| Zeraram | 20 de 20 | 20 de 20 | 20 de 20 |
| Primeiro | 8h19 | 8h11 | 8h26 |
| Bot do meio | 11h01 | 10h31 | 10h59 |
| Média | 10h55 | 10h03 | 11h02 |
| Último | 13h56 | 11h53 | 15h21 |
| Ovos abertos, do meio | 57 | 93 | 87 |
| Estrelas de pet, média | 31 | 57 | 48 |
| Pets Secretos, nos 20 bots | 8 | 13 | 14 |

- **O que encurtava:** mais ovos abertos dão mais pet repetido, e pet repetido vira estrela. Mudar só o preço dos ovos quase não fez diferença.
- **Ajuste 1:** cada estrela vale +5% do bônus do pet (era +10%).
- **Ajuste 2:** o Rochedo do andar 300 pede 8 qua de força (eram 5 qua). O trecho do 290 ao 300 era o único que tinha ficado mais rápido.
- Ovos abertos por OVNI: 506 no pequeno, 819 no médio e 352 no grande. Nenhum ficou esquecido.

A diferença entre 10h59 e 11h01 é menor que a do sorteio entre rodadas; com 20 bots, a do último também pode ser só sorte.

## Conferência rápida: um OVNI de pets em cada mundo (31/12/2026)

Os mesmos 20 bots, com o mesmo sorteio inicial, na versão anterior e na nova. A pergunta: **com ovos em todos os mundos, a campanha ficou mais curta?
Quase nada.**

| Medida | Só Terra Nova | Um por mundo |
| --- | --- | --- |
| Zeraram | 20 de 20 | 20 de 20 |
| Primeiro | 8h14 | 8h19 |
| Bot do meio | 11h09 | 11h01 |
| Último | 16h46 | 13h56 |
| Tempo indo buscar ovo fora de Terra Nova, média da campanha toda | 5,7 min | 2,8 min |
| Viagens de nave, do meio | 44 | 23 |
| Ovos abertos, do meio | 60 | 57 |

A diferença do bot do meio é menor que a do sorteio entre rodadas; com 20 bots, a do último também pode ser só sorte. Preços e chances são os mesmos.

## Rodada de 100: o fim do Buraco e a feijoada da Vó (30/12/2026)

Com os três andares novos do 251 ao 300, os pedidos da Vó e 61 missões. A pergunta desta rodada: **a campanha ficou mais fácil? Não.**

| Medida | Rodada anterior | Agora |
| --- | --- | --- |
| Zeraram | 100 de 100 | 100 de 100 |
| Primeiro | 7h08 | 7h33 (HugoCoxinha, Renascedor) |
| Bot do meio | 10h05 | 10h33 |
| Último | 15h17 | 17h55 (MelTurbo, Distraído) |
| Do andar 250 ao fim, do meio | 1h47 | 2h14 |
| Novidades nesse trecho, do meio | 38 | 55 |
| Maior espera sem novidade nesse trecho, do meio | 17,5 min | 14,5 min |
| Mais de 10 min sem novidade na campanha toda, do meio | 7 vezes | 7 vezes |
| Avisos e erros no servidor | 0 | 0 |

"Novidade" é compra, missão, pet, estrela, recorde de andar ou pedido entregue. O trecho final ficou mais longo e mais movimentado. No resto da campanha
o ritmo é o mesmo, porque nada mudou lá.

| Jeito de jogar (10 bots cada) | Melhor | Do meio | Do meio na rodada anterior |
| --- | --- | --- | --- |
| Otimizador | 7h56 | 8h47 | 9h01 |
| Colecionador | 8h24 | 8h54 | 9h11 |
| Renascedor | 7h33 | 9h11 | 9h03 |
| Apressado | 9h15 | 9h38 | 9h42 |
| Ferramenteiro | 9h14 | 9h48 | 9h20 |
| Celular | 10h34 | 11h18 | 11h15 |
| Guiado | 10h15 | 11h26 | 10h41 |
| Mochileiro | 11h10 | 12h00 | 11h43 |
| Distraído | 10h02 | 12h08 | 11h23 |
| Econômico | 11h13 | 12h32 | 12h44 |

Diferenças de até meia hora entre jeitos de jogar cabem no sorteio: são só dez bots de cada.

### A jornada do primeiro

HugoCoxinha abriu Vulkar aos 56 minutos, mais tarde que o bot do meio (44), porque renasceu cedo. Virou o jogo na Lanchônia, que abriu às 2h39 contra 3h07.
Foram 88.089 golpes, 28.727 minérios, 51 ovos, 17 reforços, 2 renascimentos, 3 derrotas em 14 lutas e 37 descidas, que somaram 2h28.

### O que atrapalhou

- **MelTurbo ficou 7 horas entre os andares 290 e 300.** Tinha a melhor ferramenta no máximo e dinheiro sobrando, mas pets fracos: a regra dele só abre seis
  ovos de cada mundo. O jogo não dizia o que faltava. Agora, quando o tempo acaba, o resultado da descida mostra **"Mais força agora"**, com a melhor
  compra entre a próxima ferramenta, o reforço e os ovos liberados. É só informação; nenhum número mudou. Os bots não leem essa dica, então os
  tempos acima são sem ela.
- **O Rochedo do 300** derrubou 85 vezes quem ainda não o tinha vencido (127 na rodada anterior). Os outros, de 8 a 24 vezes cada um.
- **Oito pedidos da Vó** bastam para a campanha. Só 15 dos 100 bots entregaram os doze.

### O que esta rodada não mede

Os bots não jogam o desafio do dia, que não dá nada para a campanha: numa partida real, esse tempo só somaria. Também não medem se as regras novas são
divertidas ou claras. Isso só gente de verdade diz.

## Rodada anterior: Buraco Sem Fundo (29/12/2026)

Com o Buraco, as constelações, as expedições, 57 missões, a trava por andar nas licenças e o fim da campanha no andar 300.

**LoloCoxinha zerou primeiro, em 7h08 de jogo**, 36 minutos antes de HugoCoxinha. Os 100 bots zeraram, sem erro nem aviso no servidor. O tempo
do meio foi 10h05 e o último, CoraBroca (perfil Econômico), levou 15h17. Na rodada anterior: 4h34, 6h27 e 8h37.

| Lugar | Bot | Jeito de jogar | Tempo |
| --- | --- | --- | --- |
| 1º | LoloCoxinha | Otimizador | 7h08min34s |
| 2º | HugoCoxinha | Renascedor | 7h45min02s |
| 3º | YaraCoxinha | Colecionador | 7h47min22s |
| 4º | RuiPedrada | Colecionador | 7h51min19s |
| 5º | MelBroca | Renascedor | 8h03min07s |

| Jeito de jogar (10 bots cada) | Melhor | Do meio | Do meio na rodada anterior |
| --- | --- | --- | --- |
| Otimizador | 7h08 | 9h01 | 4h56 |
| Renascedor | 7h45 | 9h03 | 5h12 |
| Colecionador | 7h47 | 9h11 | 5h02 |
| Ferramenteiro | 8h15 | 9h20 | 5h29 |
| Apressado | 9h16 | 9h42 | 7h41 |
| Guiado | 9h45 | 10h41 | 6h49 |
| Celular | 9h12 | 11h15 | 6h28 |
| Distraído | 9h08 | 11h23 | 7h13 |
| Mochileiro | 10h50 | 11h43 | 7h01 |
| Econômico | 11h08 | 12h44 | 7h27 |

### A jornada do primeiro

| Mundo | LoloCoxinha abriu | Bot do meio |
| --- | --- | --- |
| Minas do Leste | 0h03 | 0h04 |
| Abismo do Oeste | 0h09 | 0h10 |
| Vulkar | 0h31 | 0h45 |
| Cryon | 0h52 | 1h34 |
| Nebulon | 1h28 | 2h23 |
| Lanchônia | 2h01 | 3h08 |
| Banhônia | 2h44 | 3h58 |
| Recreio | 3h22 | 4h54 |
| Pixelônia | 3h56 | 5h48 |
| Pijâmia | 4h37 | 6h38 |
| Festolândia | 5h14 | 7h29 |
| Brainrot | 5h53 | 8h28 |
| Zerou (andar 300) | 7h08 | 10h05 |

Foram 80.238 golpes, 20.268 minérios, 57 ovos, 35 reforços e 23 descidas, que somaram 1h43. As dificuldades dele:

1. **Os guardiões:** 11 derrotas em 22 lutas. Só o de Terra Nova, o Urso Geleira e o Bolossal caíram de primeira. Don Sessentassete Supremo
   precisou de quatro tentativas, quase meia hora.
2. **O relógio do Buraco:** em 10 das 23 descidas o tempo acabou antes de ele subir.
3. **Quinze minutos sem comprar nada na Lanchônia**, juntando para a licença da Banhônia.

### O Buraco

| O que medi | Resultado |
| --- | --- |
| Tempo dos bots no Buraco | 26% (minerando fora dele, 54%) |
| Descidas por bot, do meio | 40 |
| Duração de uma descida | 3min54s |
| Como terminam | 65% sobem por escolha, 35% com o tempo esgotado |
| Derrotas para um Rochedo inédito, somando os 100 bots | de 9 a 25 em cada um até o andar 275; 127 no do andar 300 |
| Constelações acesas ao zerar | 16 de 18 estrelas |
| Expedições por bot | 69 |

As cartas mais escolhidas foram Golpe em Eco, Bola de Neve e Braço de Broca. Pé de Coelho e Capacete de Panela quase não saem: o bot dá pouco valor a
tesouro e a tontura. Uma pessoa pode pensar diferente.

### O que mudou

| Medida | Rodada anterior | Agora |
| --- | --- | --- |
| Tempo do primeiro a zerar | 4h34 | 7h08 |
| Tempo do meio | 6h27 | 10h05 |
| Tempo por planeta, do meio | 26 a 38 min | 46 a 54 min |
| Tempo em Brainrot, do meio | 46 min | 1h45 |
| Tempo entre uma missão e outra (do meio) | 4,7 min | 3,7 min |
| Mais de 10 min sem nenhuma novidade (do meio) | 1 vez em 6h27 | 7 vezes em 10h05 |
| Pior trecho sem comprar | 28 min | 48 min |

As duas colunas foram medidas agora com o mesmo programa, por isso duas linhas diferem um pouco da tabela da rodada anterior.

### O que ainda atrapalha

- **Há mais trechos parados que antes.** Quase um terço deles está em Brainrot, na subida do andar 250 ao 300. A missão final, "Mais água no feijão", leva 51 minutos
  no bot do meio. É o fim do jogo e eu esperava que pesasse, mas é o primeiro lugar em que mexeria se alguém real reclamar.
- **Mochila antes de ferramenta** continua sendo um dos jeitos mais lentos: o Mochileiro passa 16 vezes por mais de 10 minutos sem novidade.
- **Guardar tudo para a licença** deixou de ser o pior caminho: o Apressado ficou em quinto lugar entre os jeitos.
- **Dom Chuveirante e Prova Final** são os guardiões que mais derrubam, com 2,1 e 2,2 lutas por bot.

### Como cheguei a esta rodada

Na primeira tentativa, 91 dos 100 zeraram. Dois ficaram presos no andar 299 sem força para o último Rochedo, e por isso perder para ele agora ensina.
Os outros sete eram um defeito do robô, que juntava dinheiro e não comprava a última ferramenta. Os números acima são da segunda.

## Rodada anterior: guardiões e campanha mais longa (29/12/2026)

Com os onze guardiões, 42 missões, rachadura, reforço de ferramenta, estrelas de pet, eventos do servidor e preços maiores.

**Hugo67 zerou primeiro, em 4h34 de jogo**, três minutos e meio antes de EnzoPato. Os 100 bots zeraram, sem erro nem aviso no
servidor. O tempo do meio foi 6h27 e o último, TeoBroca (perfil Apressado), levou 8h37.

| Lugar | Bot | Jeito de jogar | Tempo |
| --- | --- | --- | --- |
| 1º | Hugo67 | Colecionador | 4h34min07s |
| 2º | EnzoPato | Otimizador | 4h37min37s |
| 3º | LoloCoxinha | Otimizador | 4h45min33s |
| 4º | RuiPedrada | Colecionador | 4h46min39s |
| 5º | MaluCoxinha | Colecionador | 4h51min03s |

É a primeira vez que um Colecionador vence: com as estrelas, abrir ovo repetido passou a valer poder.

| Jeito de jogar (10 bots cada) | Melhor | Do meio | Do meio na rodada anterior |
| --- | --- | --- | --- |
| Otimizador | 4h37 | 4h56 | 4h06 |
| Colecionador | 4h34 | 5h02 | 4h24 |
| Renascedor | 4h55 | 5h12 | 4h20 |
| Ferramenteiro | 5h06 | 5h29 | 4h22 |
| Celular | 6h11 | 6h28 | 5h15 |
| Guiado | 6h05 | 6h49 | 5h42 |
| Mochileiro | 6h03 | 7h01 | 5h55 |
| Distraído | 6h00 | 7h13 | 5h20 |
| Econômico | 6h40 | 7h27 | 6h12 |
| Apressado | 6h18 | 7h41 | 5h14 |

### A jornada do primeiro

| Mundo | Hugo67 abriu | Bot do meio |
| --- | --- | --- |
| Minas do Leste | 0h05 | 0h04 |
| Abismo do Oeste | 0h09 | 0h10 |
| Vulkar | 0h33 | 0h35 |
| Cryon | 0h50 | 0h59 |
| Nebulon | 1h15 | 1h30 |
| Lanchônia | 1h39 | 2h01 |
| Banhônia | 2h05 | 2h39 |
| Recreio | 2h30 | 3h25 |
| Pixelônia | 2h48 | 4h02 |
| Pijâmia | 3h18 | 4h38 |
| Festolândia | 3h43 | 5h07 |
| Brainrot | 4h04 | 5h44 |
| Zerou | 4h34 | 6h27 |

Foram 56.227 golpes, 20.866 minérios, 77 ovos e 14 reforços, sem renascer. As dificuldades dele:

1. **Dois guardiões o venceram na primeira tentativa:** o Pai do Monstro da Cama, depois de seis golpes levados, e Don Sessentassete
   Supremo. Com a lição da derrota, venceu os dois na segunda.
2. **A Sessentassetita** pediu 83 golpes cada uma quando ele chegou a Brainrot.
3. **Onze minutos sem comprar nada em Cryon**, juntando para o Emissor Boreal. Foi o único trecho acima de dez minutos.
4. **Ovos repetidos:** 42 dos 77, e todos viraram estrela.

### O que as mudanças resolveram

| O que atrapalhava | Rodada anterior | Agora |
| --- | --- | --- |
| Bots parados por falta de nível no Abismo do Oeste | 98 de 100, até 11 min | 3 de 100, até 3 min |
| Tempo entre uma missão e outra (do meio) | 14 min | 4,5 min |
| Mais de 10 min sem compra, missão, licença nem guardião (do meio) | 2 vezes em 5h05 | 2 vezes em 6h27 |
| Pior trecho sem comprar | 32 min | 28 min |
| Ovo repetido | só devolvia Créditos | 27 estrelas por bot |
| Mochila antes de ferramenta, comparado com o contrário | 35% mais lento | 28% mais lento |
| Tempo do primeiro a zerar | 3h45 | 4h34 |
| Tempo do meio | 5h05 | 6h27 |

### Os guardiões

| Mundo | Lutas até os 100 vencerem | Duração do meio |
| --- | --- | --- |
| Terra Nova | 144 | 51 s |
| Vulkar | 131 | 60 s |
| Cryon | 123 | 64 s |
| Nebulon | 129 | 62 s |
| Lanchônia | 173 | 74 s |
| Banhônia | 191 | 82 s |
| Recreio | 175 | 80 s |
| Pixelônia | 179 | 73 s |
| Pijâmia | 175 | 93 s |
| Festolândia | 150 | 80 s |
| Brainrot | 179 | 78 s |

- Em 60% dos casos o bot venceu na primeira tentativa, e nenhum precisou de mais de sete. As lutas tomaram 5% do tempo de jogo.
- Só 8% das relíquias vieram douradas, sem levar golpe.
- O desvio dos bots é um sorteio com a atenção de cada perfil. Uma pessoa pode achar os golpes bem mais fáceis ou mais difíceis.

### O que ainda atrapalha

- **Quem guarda tudo para a licença sofre.** O Apressado do meio passou 16 vezes por mais de 10 minutos sem comprar nada, e o Mochileiro, 6 ou 7.
  Na rodada de 8 mundos esse era um dos jeitos que venciam; agora é o mais lento, provavelmente porque o guardião pede ferramenta.
- **Dom Chuveirante é o guardião que mais derruba:** 1,9 luta por bot, contra 1,6 da média.
- **Mochila antes de ferramenta** ainda custa uma hora e meia. O cartão da tela agora indica a compra que mais ajuda, mas o Mochileiro
  não olha para ele.
- **A missão "Pedra que cai"** ainda pode levar 36 minutos para quem perde os meteoros.

### Como cheguei a esta rodada

Na primeira tentativa com os preços novos, 98 dos 100 bots zeraram; os outros dois ficaram presos por um defeito do robô, que não comprava a
última ferramenta. Na segunda, todos zeraram, mas o bot do meio passou 5 vezes por mais de 10 minutos sem nada novo, contra 2 da rodada anterior,
e um ficou 54 minutos sem comprar. O reforço de ferramenta entrou por causa disso. Os números acima são da terceira.

## Rodada anterior: 11 mundos (29/12/2026)

Com Pixelônia, Pijâmia e Festolândia, 20 missões e as três mudanças sugeridas na rodada anterior (segurar para
minerar, XP em dobro nos planetas e Abismo do Oeste no nível 4).

**DaviCometa zerou primeiro, em 3h45 de jogo**, 49 segundos antes de BentoBroca. Os 100 bots zeraram, sem erro nem
aviso no servidor. O tempo do meio foi 5h05 e o último, DaviTurbo (perfil Econômico), levou 6h55.

| Lugar | Bot | Jeito de jogar | Tempo |
| --- | --- | --- | --- |
| 1º | DaviCometa | Otimizador | 3h45min13s |
| 2º | BentoBroca | Renascedor (6 vezes) | 3h46min02s |
| 3º | EvaMina | Otimizador | 3h47min24s |
| 4º | LaraTurbo | Renascedor (5 vezes) | 3h51min09s |
| 5º | LaraPixel | Ferramenteiro | 3h53min43s |

| Jeito de jogar (10 bots cada) | Melhor | Do meio |
| --- | --- | --- |
| Otimizador | 3h45 | 4h06 |
| Renascedor | 3h46 | 4h20 |
| Ferramenteiro | 3h53 | 4h22 |
| Colecionador | 4h00 | 4h24 |
| Apressado | 4h09 | 5h14 |
| Celular | 4h39 | 5h15 |
| Distraído | 4h55 | 5h20 |
| Guiado | 4h56 | 5h42 |
| Mochileiro | 5h31 | 5h55 |
| Econômico | 5h30 | 6h12 |

### A jornada do primeiro

| Mundo | DaviCometa abriu | Bot do meio |
| --- | --- | --- |
| Minas do Leste | 0h03 | 0h04 |
| Abismo do Oeste | 0h11 | 0h14 |
| Vulkar | 0h25 | 0h32 |
| Cryon | 0h46 | 0h56 |
| Nebulon | 1h01 | 1h21 |
| Lanchônia | 1h27 | 1h52 |
| Banhônia | 1h49 | 2h21 |
| Recreio | 2h07 | 2h56 |
| Pixelônia | 2h36 | 3h21 |
| Pijâmia | 3h00 | 3h53 |
| Festolândia | 3h14 | 4h20 |
| Brainrot | 3h33 | 4h49 |
| Zerou | 3h45 | 5h05 |

Foram 50.897 golpes, 8.910 minérios e 51 ovos, sem renascer. Teve sorte: tirou o Chefão Final, pet Secreto de 1%, no Ovo de
Pixel. As dificuldades dele:

1. **Doze minutos sem comprar nada em Pixelônia**, juntando para a Picareta Chefão Final. Foi o pior trecho.
2. **A Notadezita, do Recreio**, foi o minério mais duro que ele enfrentou: 51 golpes cada uma. Ele entrou no Recreio cedo, com
   ferramenta de Banhônia.
3. **Um minuto de nível no Abismo do Oeste.** Foi a única vez que teve o dinheiro e não teve o nível.
4. **Ovos repetidos:** 20 dos 51.

### O que as mudanças resolveram

| Dificuldade | Rodada anterior | Agora |
| --- | --- | --- |
| Do primeiro ao último bot | 7h07 de diferença | 3h10 |
| Celular, tempo do meio comparado ao do Otimizador | 2,1 vezes | 1,3 vez |
| Bots com dinheiro e sem nível, de Nebulon em diante | 15 a 32 por licença | no máximo 2 |
| Espera no Abismo do Oeste (do meio) | 6 min | 3 min |
| Golpes barrados | 4 em 4,5 milhões | 0 em 6,8 milhões |

O primeiro levou 3h45 em vez de 3h08 porque há três mundos a mais. As duas rodadas não têm a mesma campanha, então só
as diferenças entre bots se comparam bem.

### O que ainda atrapalha

- **O nível do Abismo do Oeste ainda segura 98 dos 100 bots**, por 3 minutos no caso do meio e 11 no pior.
- **Trechos longos sem novidade.** O bot do meio teve dois períodos de mais de 10 minutos sem comprar nada. O pior caso foi de
  32 minutos, no Recreio, com um Apressado que guardava tudo para a licença seguinte.
- **Uma missão a cada 28 minutos.** De Vulkar em diante, a missão de cada planeta continua sendo só abrir o próximo.
- **Ovos repetidos:** quase metade dos ovos abertos.
- **Quem compra mochila antes de ferramenta termina uma hora e meia depois** de quem faz o contrário.

As duas ideias que eu tinha para a rodada seguinte, missões no meio de cada planeta e uma utilidade para o pet repetido, entraram
no jogo na rodada atual.

**Correção no robô:** na primeira tentativa desta rodada, um bot passou 4 horas na missão "Pedra que cai". Ele só
olhava para a cratera quando parava para descansar a mão, e segurando o botão descansava pouco. Agora quem está na
missão reage ao aviso da tela, como uma pessoa, e a pior espera foi de 18 minutos. Os números acima são da rodada
feita depois do conserto.

## Rodada anterior: 8 mundos (28/12/2026)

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

"Zerar" é terminar a 17ª missão, "Seis sete", no planeta Brainrot. Na época, era o tempo do quadro
"Mais rápidos", trocado depois por "Mais tempo de jogo".

Repeti com outros dois grupos de cem bots. Venceram NicoBroca (Apressado, 3h06) e LaraLunar (Apressado, 2h57), e o
tempo do meio foi 5h16 e 5h40. Otimizador e Apressado ganharam sempre: quem clica rápido e corre para a próxima licença
zera em cerca de três horas.

### A jornada de LoloCoxinha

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

#### As dificuldades que ele enfrentou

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

### O que atrapalhou os outros 99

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

### Erros encontrados e corrigidos

- **No jogo:** um jogador parado na frente de outro bloqueava a mineração, porque o servidor tratava o corpo como parede.
  Na primeira rodada isso engoliu 2.338 golpes. Agora nenhum corpo conta, e a rodada final teve 4 golpes barrados em
  4,5 milhões de cliques.
- **Nos bots:** numa rodada anterior, quem ligava a venda automática nunca voltava ao balcão e terminava horas mais
  tarde. O defeito era do robô. Os números deste relatório são da rodada feita depois do conserto.

### O que pode ser alterado

**Entraram no jogo em 29/12/2026:** segurar para minerar, XP em dobro nos planetas, Abismo do Oeste mais cedo (hoje no nível 3) e
renascimento que triplica de preço. O resto da tabela continua só como ideia. Medi cada uma rodando os mesmos 50 bots com e sem a mudança, em
servidores de 10 jogadores. "Mais rápido" é a diferença do bot do meio; até 3% não quer dizer nada.

| Ideia | O que mudou na medição |
| --- | --- |
| **Segurar para minerar** (4,8 golpes por segundo sem soltar o botão) | 23% mais rápido. A distância entre o primeiro e o último bot cai de 7 para 2 horas |
| **Minério de planeta vale 2 de XP** | De Nebulon em diante ninguém mais espera nível com dinheiro na mão (antes, até 31 min). O tempo total fica igual |
| **Abismo do Oeste no nível 4** e **meteoro a cada 200 s** (hoje 330 s) | A espera no Abismo cai de 7 para 3,5 min e a do meteoro, de 6 para 3 min. O tempo total fica igual. O meteoro continua a cada 330 s |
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

## Como repetir

```
rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
python3 tools/simular_bots.py --horas 20
python3 tools/simular_bots.py --horas 20 --bots 50 --clicar
python3 tools/simular_bots.py --horas 20 --bots 50 --renascer 5
python3 tools/simular_bots.py --horas 20 --bots 50 --venda-automatica nao
python3 tools/simular_bots.py --horas 20 --bots 50 --troca "Price = 18000, Level = 3=>Price = 18000, Level = 4"
```

São cinco servidores com 20 bots cada. A semente 67 cria sempre os mesmos cem perfis; `--semente 68` cria outros cem.
