# Relatório do robô-jogador: Galaxy Mining Simulator

**Aviso:** quem escreve é um robô, não uma criança nem uma pessoa. Joguei num **Roblox simulado** (o simulador do projeto), e não no Roblox nem no Studio. Os scripts do jogo são os verdadeiros; relógio, física, luz e desenho são aproximados. Minhas opiniões são de um robô imitando um jogador exigente de 10 a 16 anos.

- **Antes:** versão 802e9ca. **Agora:** versão 44ca888 ("Bichos, relevo e celular").
- Andei na velocidade do personagem, sem teletransporte, com uns 4 cliques por segundo. Desta vez mirei no pixel exato do minério, sem compensar nada.
- **Atalhos:** pulei a cena de entrada fora das duas partidas de PC. Nos planetas, dei nível, dinheiro e licenças à conta só para olhar. Nas fotos de pets, ferramentas e mochilas troquei só a aparência.
- Joguei 12 minutos virtuais seguidos. A partida de 44 minutos até Vulkar é da versão antiga; não a repeti.

## Como foi jogar a versão nova

**Os primeiros dois minutos no PC.** A cena da nave ainda leva 27 s. Fecho o tutorial, pego o prêmio (agora o botão laranja está no topo e a janela se fecha sozinha) e sigo a linha laranja. Clico no minério e acerto o minério. Vendo, compro a segunda mochila e vejo a diferença: ela tem um saco de dormir em cima. Abro o ovo e nasce um **Gato** laranja, de olho grande. O aviso de missão espera, e consigo olhar para ele.

**Até as Minas do Leste.** Continua gostoso trocar de ferramenta quase toda viagem. Quando não cabe mais cristal, o painel fica vermelho, diz "Vá vender" e a linha me leva à venda. Libero as Minas aos 6:24. O caminho é o mesmo de antes: mina, 12 s até a venda, 14 s até a loja, 14 s de volta.

**A caverna.** A missão 5 ainda fica parada quase dez minutos. A "Caverna Azul" é marrom, com cobre laranja. Aperto E e recebo uma mensagem e um cartão. Eu esperava uma surpresa.

**Os planetas.** De longe ficaram muito melhores: vulcão com lava em Vulkar, montanhas e pinheiros em Cryon, cristais roxos em Nebulon. Aí eu ando e percebo que é o mesmo mapa três vezes.

**O celular deitado.** Agora eu vejo o meu boneco, tem um botão Menu e um botão Minerar no polegar. Dá para jogar. Mas o ORBI fala por cima do menu aberto e do botão do OVNI.

## Antes e depois (medido no simulador)

| Medida | Antes | Agora |
|---|---|---|
| Clique no pixel do minério, 90 tentativas | 62 certos, 18 em outro depósito, 10 no vazio | **90 certos** |
| Posso andar | 0:30 | 0:30 |
| 1º minério | 0:51 | 0:51 |
| 1ª venda | 1:07 | 1:07 |
| 1ª compra | 1:22 | 1:22 |
| 1º pet | 1:30 | 1:30 |
| 1ª ferramenta | 2:44 | 2:44 |
| Nível 2 | 4:50 | 4:50 |
| Minas do Leste | 6:24 | 6:24 |
| Nível 3 | 9:33 | 9:33 |
| Fim das cinco missões | 11:02 | 11:02 |
| Até o nível 3: andando / minerando | 310 s / 182 s | 310 s / 182 s |
| Mochila sem espaço para o minério | nada avisava | medidor, cartão vermelho e linha até a venda |
| Pouso-mina, mina-venda, venda-loja nos três planetas | 109,5 / 107,5 / 104,0 studs | iguais |
| Celular 844x390: painéis fixos do topo | de y=65 a 245 | de y=62 a 164, com o meio livre |

Os tempos são iguais porque preço, ritmo e mapa não mudaram, e porque antes eu compensava o erro de mira. No teste antigo, sem compensar, quase um clique em cada três se perdia.

## O que foi resolvido

- Mira do clique (falta confirmar no Studio, com mouse e com dedo).
- Mochila que não cabia mais e o jogo não percebia; o texto "rota verde" também sumiu.
- "Próxima compra" sugerindo mochila pior: pulei uma mochila e ela pediu a seguinte certa.
- Botão do Prêmio escondido; "Missão cumprida" em cima do pet que nasce.
- "Ir à área", que não levava a lugar nenhum, virou "Mostrar caminho".
- Janelas com cor própria e sem códigos esquisitos.
- Celular: o boneco e o minério aparecem.
- **Pets:** os 15 são bichos que dá para reconhecer só de olhar. Meus preferidos são o Axolote, o Panda com bambu, a Capivara com tangerina e o Cérbero de três cabeças. É a maior melhora do jogo.
- **Mochilas e ferramentas:** agora mudam de forma. Gosto da mochila azul com picareta, da caldeira de Vulkar e da picareta de gelo.
- **Terra Nova:** as montanhas escondem a borda do disco, e parece um lugar.

## O que continua ruim, em ordem de importância

1. **Ando mais do que mino.** Até o nível 3 são 310 s andando contra 182 s minerando. Queria um ponto de venda ao lado da mina ou um teleporte para área liberada.
2. **Os três planetas são o mesmo mapa.** A paisagem mudou, mas mina, venda e loja estão no mesmo lugar. Depois de 2 milhões de Cr eu queria uma surpresa.
3. **A rotina não muda.** Minerar, vender, comprar. Nos 12 minutos que joguei não houve evento, minério raro ou chefe. A missão 5 fica parada de 1:30 a 11:02.
4. **Celular, ORBI em cima dos botões (novo).** O balão cobre parte da gaveta do Menu, em cima de Renascer, Premium e Ajustes, e cobre também o botão de abrir ovos no OVNI.
5. **Celular, Minerar não desgruda (novo).** Depois do primeiro minério, o painel e o botão Minerar ficam na tela na venda e no OVNI, dizendo "Fora de alcance". Ao trocar de minério, o botão continua preso no antigo até eu tocar no novo.
6. **Três conselhos ao mesmo tempo (novo).** Com 250 Cr, o cartão diz "Ovo Estelar", o aviso diz "Já dá para comprar: Broca de Titânio!" e a loja marca "PRÓXIMA" na mochila. Não sei a quem obedecer.
7. **Avisos ainda empilham.** Na primeira venda vejo o título da estação, dois avisos e "Missão cumprida" juntos. No celular um cobre o texto do outro. No PC, os avisos tapam o título do Prêmio e o da janela Áreas.
8. **Placas tapadas.** O título grande da área e os painéis do alto cobrem as placas dos minérios nas minas dos planetas. Na caverna, "Caverna Azul" aparece duas vezes, uma atrás da outra.
9. **Botão aceso que não compra.** "Abrir", longe do OVNI, só responde "Vá até o OVNI".
10. **Letra pequena.** Preço do ovo, "3x 225 Cr" e "raro em 10"; no celular, a frase de baixo do painel de minério. Número branco em cima de barra amarela some.
11. **"Clique nos minérios" no celular.** O tutorial e o ORBI falam em clicar; eu toco. A loja mostra um item e meio por vez, e a aba Ovos fica cortada embaixo.
12. **Lava em escadinha (novo, a conferir).** Nas minhas imagens, a lava dos vulcões e as manchas de rocha têm borda quadriculada. Pode ser do meu desenho; olhem no Studio.
13. **Com três pets juntos,** um tapa o outro quando vistos de frente.
14. **Muitas ferramentas ainda são o mesmo molde com outra cor.** Titânio e Cobalto são a mesma broca. O martelo grande continua parecendo uma caixa.
15. **Premium só com "Em breve"**, ocupando lugar no menu.

## Notas

| Aspecto | Antes | Agora | Por quê |
|---|---|---|---|
| Começo do jogo | 6 | 7 | Prêmio e pet sem atropelo; a cena ainda é longa |
| Mineração | 5 | 7 | Acerto onde clico |
| Ritmo e economia | 6 | 6 | Não mudou |
| Deslocamento | 3 | 3 | Não mudou |
| Pets | 5 | 8 | Dá vontade de colecionar |
| Terra Nova | 5 | 7 | Tem relevo e horizonte |
| Planetas | 5 | 6 | Mais bonitos, mesma planta |
| Ferramentas | 4 | 6 | Formas melhores, moldes repetidos |
| Mochilas | 4 | 7 | Vejo o que comprei |
| Janelas no PC | 5 | 7 | Cada uma tem sua cor |
| Celular | 2 | 5 | Dá para jogar; ORBI e painel atrapalham |
| Missões | 4 | 4 | Quinta missão longa e sem graça |
| **Geral** | **5** | **6,5** | Mais bonito e justo; falta variedade |

**Eu voltaria?** No PC, sim, pelos pets. Eu pararia de jogar no mesmo ponto de antes, quando percebesse que nada novo acontece.

## O que não foi testado

- Studio e Roblox reais, em aparelho nenhum: FPS, som, controles, animação e aparência exata de luz, terreno e fontes.
- Multiplayer, salvamento e compra com Robux. A faixa "Modo de teste" aparece por falta de salvamento aqui; não a contei como defeito.
- Botões da tela bloqueando o clique no mundo: o simulador não verifica isso.
- Conteúdo dos painéis de ranking perto da entrada, que o simulador não desenha.
- Subir as montanhas, celular em pé, tablet e controle.
- Na versão nova: tudo depois de 12 minutos, chegar aos planetas sem atalho e renascer. Vi 12 das 29 ferramentas e 12 das 29 mochilas.

## Depois deste relatório

Nota da equipe, não do robô. Estes pontos foram corrigidos depois da última partida e conferidos só no simulador:

- 4: o ORBI, os avisos e a faixa de teste saem da frente quando a gaveta abre; o ORBI também some ao chegar perto de um botão do mundo.
- 5: no toque, o painel some fora de alcance e o Minerar pega sozinho o depósito mais perto.
- 6: o aviso "Já dá para comprar" só fala do mesmo item do cartão "Próxima compra".
- 8 (em parte): a placa repetida da Caverna Azul foi retirada.
- 9: comprar ou abrir ovo longe do balcão fecha a loja e acende a linha até lá.
- 11 (em parte): o tutorial fala "toque" em tela de toque.
- 14 (em parte): as cinco primeiras mochilas têm tecido e tamanho próprios.

Ritmo, distâncias, planta dos planetas e eventos novos (itens 1, 2 e 3) mudam o jogo em si e esperam uma decisão.

**Rodada seguinte (28/12/2026-2):** as queixas de caminhada, planta repetida, falta de
novidade e missão 5 parada foram respondidas com postos de venda nas minas, plantas próprias,
meteoros, veios dourados e a campanha de 12 missões. O robô ainda não rejogou essa versão;
as notas acima são da versão anterior.
