# Guia de interface do Galaxy Mining Simulator

Direção visual **"Elegância Cósmica"** (Design System 6.0): espaço profundo, fosco e metálico, com contornos grossos em tinta escura e botões 3D vivos. **O neon é acento, não superfície:** ele fica nas ações (botões), no progresso (barras), nos estados (equipado, próxima meta) e em detalhes pequenos do mundo (lâmpadas, orbes, pontas de cristal). A referência de estilo é [Ninja Legends](https://www.roblox.com/games/3956818381/Ninja-Legends), sem copiar seus elementos.

### Regras do neon

- **Interface:** bordas internas e anéis de cor ficam sutis (transparência 0,7 ou mais). O brilho forte é reservado para botões, medidores e destaques de estado.
- **Mundo** (`VisualWorld.client.luau`): peças em neon com mais de 6 studs no maior lado viram foscas na mesma cor, só no cliente. Depósitos e peças mineráveis não são alterados.
- **Iluminação:** bloom com limiar alto (1,8) e intensidade 0,4, para só os pontos realmente brilhantes irradiarem; saturação baixa e reflexo metálico maior.
- **Modelos:** cristais são de vidro e plástico liso, com pontas brilhantes; pets usam neon só em antenas, raios e chamas; ferramentas ganham neon a partir do 10º nível.

| Cor | Hex | Uso |
| --- | --- | --- |
| Tinta | `#05030F` | Contornos, sombras e vinheta |
| Vazio / Noite / Ameixa | `#070418` / `#0C0726` / `#1A1048` | Degradê dos painéis e janelas |
| Real | `#2E1C9E` | Brilho superior e nebulosas |
| Ciano | `#22E1FF` | Mineração, carga e progresso |
| Violeta | `#A65BFF` | Poder e missões |
| Rosa | `#FF5FB8` | Pets e celebrações |
| Ouro | `#FFC531` | Créditos, itens equipados e metas |
| Menta | `#2EE59D` | Compra possível, sucesso e ajustes |
| Vermelho | `#FF3D57` | Mochila cheia, erros e botão fechar |

## Detalhes fixos do cenário

`tools/build_map_details.py` gera `src/world/terra-nova-details.project.json` (em `Workspace/TerraNova/Details`), visível no Studio mesmo sem dar Play:

- **Globo holográfico** de Terra Nova sobre a praça, com anel, lua e um feixe subindo do ponto de chegada.
- **Seis acampamentos de mineradores** em áreas livres: barraca em cúpula, fogueira acesa, bancos, caixotes com amostras de minério, poste com lanterna e bandeira.
- **Equipamento ao lado da mina:** carrinhos de minério em trilhos, caixotes, barris e lâmpadas de trabalho, nas laterais da plataforma, fora da linha de visão dos depósitos.

A ferramenta confere cada posição contra a base de todas as peças existentes (caminhos, crateras, pontes, construções) e sempre gera o mesmo arquivo. Para mudar, edite a ferramenta e rode de novo.

## Mundo à noite

- **Iluminação** (`default.project.json`): meia-noite, ambiente índigo e violeta, bloom contido, 5.000 estrelas, sem sol nem lua, e atmosfera violeta escura no horizonte.
- **Céu galáctico** (`VisualWorld.client.luau`, só no cliente): galáxia espiral girando devagar, nebulosas gigantes, faixa de "Via Láctea", estrelas cadentes e as nuvens do cenário transformadas em nebulosas escuras e esfumaçadas.
- **Vinheta** escura nas bordas da tela. A mineração ignora a vinheta e os contêineres transparentes ao decidir se um clique caiu na interface.

Use sempre cor **e** texto juntos para comunicar função e estado.

## Minérios, pets e ferramentas (3D, só no cliente)

Família, kit de formas e ícone de cada item ficam em `src/client/ArtStyle.luau`, para que modelos 3D e ícones de HUD e loja combinem.

- **Minérios** (`OreArt.client.luau`): a base vira rocha escura e cada tipo ganha um conjunto próprio. Ferro, cobre (com pátina) e ouro (com faíscas) têm pepitas metálicas; prata, lascas espelhadas; cristal, esmeralda e rubi, aglomerados de cristal com pontas brilhantes; obsidiana, espinhos negros com veios violeta; diamante, uma gema grande girando e lascas. Todos têm anel de neon pulsando no chão. Cada golpe faz o conjunto tremer; a quebra dá um clarão, uma onda de choque e o conjunto renasce. As peças decorativas não colidem e não recebem cliques (`CanQuery = false`), e o servidor não as conhece.
- **Pets** (`Pets.client.luau`): olhos grandes com pupila e brilho, bochechas, pés e acessórios por espécie (antenas, cristais, nuvens, raios, picos de gelo, anel e chamas). Eles quicam, inclinam, piscam, têm sombra no chão e etiqueta com nome e bônus. Aparecem **para todos os jogadores** a partir do atributo `EquippedPet`.
- **Ferramentas** (`Gear.client.luau`): modelo na mão de cada jogador, a partir do atributo `EquippedTool` publicado pelo servidor. São cinco famílias pelo nome do item (picareta, broca, martelo, lâmina, emissor) na cor do item. Do 10º nível em diante ganham neon e luz, e do 14º faíscas. Balançam a cada golpe aceito e soltam um brilho ao trocar de ferramenta.
- **Mochilas** (`Backpacks.client.luau`): visíveis nas costas de todos (atributo `EquippedBackpack`). Por nível: lona com bolso (1–3); cápsulas laterais de poeira cósmica que enchem conforme a carga do jogador local (4–7); corpo metálico, painel e antena piscante (8–11); propulsores com chamas (12–15); halo e gema lendários (16–20).
- **Detalhes extras:** pedregulhos com veios do minério nos cantos da base e lascas voando a cada golpe; ferramentas com cabo de madeira (1–4), metal com anéis de cor (5+), neon (10+) e halo lendário (15+), além de rastro de luz no golpe (5+); pets com aura por raridade (faíscas no Incomum e no Raro; anel, luz e faíscas no Épico) e pulinho a cada golpe do dono.
- **Rodada de detalhes (14/11):** ao quebrar, pedaços do minério voam em arco até o jogador; mochilas ganham chaveiro de estrela, saco de dormir e zíper (tecido, níveis 1–7) e bolsos laterais (níveis 1–3); ferramentas ganham gemas no cabo, uma a cada 4 níveis (até 5); pets Raros e Épicos deixam um rastro colorido; a borda do mapa ganha grupos de agulhas de rocha com cristal no topo (com colisão local) e o horizonte, duas cortinas de aurora bem translúcidas.
- **Ícones novos:** picareta, martelo, lâmina, emissor, pepita, lasca, diamante e cinco variações de pet.

## Componentes (`src/client/VisualTheme.luau`)

- **Botão 3D** (`Theme.action`): base sólida escura e face colorida com brilho; a face afunda ao pressionar e cresce no hover/foco. O texto fica em `Face/Label`: use `Theme.setText` e `Theme.setTint`, nunca `button.Text`. Opções: `Size`, `Icon`, `TextSize`, `Radius`, `Depth`, `Silent`.
- **Navegação** (`Theme.navigationAction`): botão quadrado 3D com ícone grande, legenda e atalho.
- **Painel** (`Theme.panel`, com borda interna de neon), **poço** (`Theme.well`), **medidor** (`Theme.meter`, com brilho) e **esfera de ícone** (`Theme.badge`, com reflexo).
- **Janela** (`Theme.window`): sombra, moldura de neon, nebulosas (`Theme.nebula`), céu estrelado cintilante e cabeçalho colorido com ícone saindo pela borda e botão X 3D.
- **Efeitos** num único loop compartilhado: `Theme.rays` (raios giratórios), `Theme.shimmer` (faixa de brilho), `Theme.starfield` (estrelas) e `Theme.confetti`.
- **Interruptor** (`Theme.toggle`) com ícone, ON/OFF e som.
- **Tipografia:** `FredokaOne` em títulos, números e botões; Gotham em textos de apoio. **Números** no padrão brasileiro (`1.250`, `5,5`, `1,25 mi`).
- **Ícones** feitos de Frames, sem imagens externas: loja, mochila, missão, ajustes, broca, moeda, raio, gema, pet, estrela, cadeado, robô, alfinete, alvo, som, movimento e brilho.
- **Som** (`src/client/Sound.luau`): clique, golpe, recompensa e abertura de janela, com sons embutidos do Roblox (`rbxasset://sounds/...`).

Tudo que anima respeita **Movimento reduzido**.

## Tela limpa (31/12/2026)

O usuário jogou 32 minutos e achou a tela poluída. Regra desde então: **o meio da tela é do jogo; cada informação aparece num lugar só, e só quando serve para agir.**

| Onde (tela larga) | O que fica |
| --- | --- |
| Canto superior esquerdo | Créditos, Carga e Poder numa faixa de 396×48; nível e XP numa linha fina embaixo (os números aparecem ao passar o mouse) |
| Lateral esquerda | Quatro teclas: Loja, Mochila, Missões e **Menu (N)**, que abre as outras sete |
| Canto superior direito | Missão e próxima compra, cada uma com um cartão de 250×58; o botão "Comprar", "Reforçar" ou "Ir vender" só aparece quando dá para agir. Evento e meteoro entram embaixo, enquanto duram |
| Base, no meio | Painel do minério mirado, com uma linha |
| Canto inferior esquerdo | Fala do ORBI, só quando ele tem algo novo |
| Canto inferior direito | Chat do Roblox, menor (`ChatWindowConfiguration`) |

- A lista de jogadores do Roblox começa fechada no computador; **Tab** abre.
- Avisos do tipo "+1 minério", "venda feita" e "poder +1" saíram: o contador já mostra.
- Painéis fixos cobrem cerca de 7% de uma janela de 1593×701. `cenario_ovnis` falha se passarem de 9%, se um cobrir outro ou se houver mais de quatro teclas.

- **Nada em pasta dentro da `PlayerGui`:** ao renascer, o Roblox apaga dela tudo que não é uma tela direta com `ResetOnSpawn = false`. Painéis vão direto na
  `PlayerGui`; sinais entre scripts (`ObjectValue`, `BindableEvent`) ficam no jogador. `cenario_renascer` falha se alguém esquecer.
- **Painéis das estruturas** (`StandPanel.luau`): os OVNIs e a Máquina de Fusão não abrem menu. O painel fica ao lado da estrutura, desvia dos cartões do alto e, no
  toque, a própria tecla desenhada é o botão. No celular em pé ele sobe, e durante a fusão desce, para não tapar o pet nascendo.

## Telas

- **Carregamento** (`src/first/Loading.client.luau`, em ReplicatedFirst): céu estrelado, planeta com anel e lua orbitando, logotipo, barra de progresso e dicas.
- **HUD (tela larga):** ver "Tela limpa", acima. Em celular, os mostradores ficam numa faixa fina no topo e o teclado inteiro numa gaveta (botão Menu); o cartão de compra só aparece como alerta.
- **Prêmio diário (G):** janela com os 7 dias (resgatado, HOJE!, em breve), a sequência atual e o botão RESGATAR; abre sozinha uma vez por sessão quando há prêmio, e o botão Prêmio mostra "!".
- **Contratos da Orion:** seção na janela de Missões e no rastreador da HUD (o contrato mais perto de terminar), com celebração "CONTRATO CONCLUÍDO!"; o guia aponta para o minério de contratos de mineração.
- **Venda automática:** em Ajustes, interruptor a partir do nível 5 (antes disso, uma linha bloqueada explica o requisito).
- **Estátua do ORBI e vagalumes:** um marco do ORBI acenando, de frente para a praça, num ponto livre perto do centro (com colisão local), e vagalumes subindo de parte das flores-lanterna.
- **Pets, acabamento de desenho:** contorno escuro (Highlight, nos 12 pets mais próximos da câmera), olhar para a câmera ou para o dono quando parados, pezinhos que balançam ao andar, Coelho e Unicórnio pairando mais alto e etiqueta com a raridade colorida.
- **Mapa** (`MapDetails.client.luau`): cerca de 140 grupos de flora alienígena (cogumelos com pintas brilhantes, grama, brotos de cristal e flores-lanterna) só no chão aberto, sem cobrir caminhos, crateras ou construções; títulos de zona ao entrar em cada área (Praça, Mina, Caverna Azul, Loja, Venda, Pets, Hangar).
- **Loja de Fragmentos:** quarta aba da loja (a barra lateral agora rola em telas baixas). Cada cartão mostra o nível, uma barra de nível, o efeito atual → próximo e o preço em ◆; o "!" da Loja também acende quando há Fragmentos para uma melhoria.
- **Moedas na venda:** ao vender, moedas se espalham e voam até o contador de Créditos.
- **Radar** (`Radar.client.luau`): **desligado de início**; liga em Ajustes > Radar. Mostrador redondo à direita, abaixo dos cartões, só em telas largas e altas (900×640 ou mais). Gira com a câmera e mostra Mina, Loja, Venda, Pets e nave ou Hangar; os que estão a mais de 170 studs ficam na borda, translúcidos.
- **Feixes de luz:** colunas finas e translúcidas na cor de cada área sobre a Mina, a Loja, a Estação de Venda, a Estação de Pets e o Hangar, para achar os prédios de longe.
- **Contorno do minério:** ao alcance, o contorno de seleção usa a cor do próprio minério (âmbar quando fora de alcance).
- **Selos de aviso na navegação:** "!" vermelho pulsando na Loja (há ferramenta ou mochila melhor, ou o primeiro ovo, ao alcance do saldo), no Renascer (já dá para renascer) e na Mochila (cheia). Quando um item melhor passa a caber no saldo, aparece uma vez por sessão o aviso "Já dá para comprar: …".
- **Combo de mineração:** aparece sobre o painel a partir de 10 golpes seguidos (até 1,2 s entre eles). É só visual e não dá bônus.
- **Notificações:** até três, em pílulas com ícone e cor pelo `Tone` do servidor.
- **Mochila:** resumo e grade de minérios (cor, quantidade, preço e peso); aba Pets com o botão "EQUIPAR MELHOR", raios atrás do pet equipado e cadeado nos que faltam resgatar.
- **Missões:** prévia com ORBI em balão de fala e as cinco missões do GDD como "EM BREVE". O sistema de missões não existe ainda.
- **Ajustes** (salvos com o progresso): Movimento reduzido, Sons, Números de dano, Placas dos minérios, Poeira cósmica, Guia de objetivo e Efeitos do cenário (modo de desempenho).
- **Guia de objetivo** (`Guide.client.luau`): feixe ciano e dourado do personagem até o alvo e marcador com nome e distância; some a 14 studs do alvo.
- **Loja Orion:** cartões 3D na cor do item, com comparação com o equipamento atual, selo **PRÓXIMA** com brilho e raios, progresso até o preço, contadores por categoria e confete nas compras.
- **Mineração:** painel de uma linha na base, com ícone, nome, "faltam N golpes" e barra; contorno colorido, clarão e números de dano, além de sons de golpe e de quebra. A dica de controles só aparece nos primeiros golpes.
- **Placas dos minérios:** acima de cada grupo de depósitos, até 48 studs, com nome, resistência, golpes necessários com o poder atual (⌈resistência ÷ poder⌉, como no GDD) e um selo FÁCIL, MÉDIO, DIFÍCIL ou EXTREMO. A placa do minério mirado some: o painel de baixo já diz tudo.
- **Prompts:** cartões holográficos com tecla 3D que se enche ao segurar; no toque, a tecla é um botão.
- **Mundo vivo** (só no cliente): planetas e anéis giram, ilhas, orbes e postes flutuam, nuvens derivam, estrelas dos postes rodam, chamas dos foguetes tremulam e hologramas dos portais pulsam. Só peças decorativas sem colisão de `TerraNova/Expansion` se movem.
- **Ovos (gacha):** não há menu (pedido do usuário). O ovo se abre na nave, em `EggStands.client.luau`: o ovo desenhado gira no feixe de luz (o do OVNI grande usa coroa) e, a até 14 studs, um painel aparece ao lado dele com o retrato, a chance na cor da raridade e a marca ✔ de cada bicho que você já tem, o contador "raro em N" (garantia) e duas teclas com o preço: **E** abre 1, **F** abre 3 (X e Y no controle; no celular, tocar na tecla). Sem saldo, as teclas ficam cinza. O painel acompanha o ovo e desvia dos cartões do alto e das bordas; em pé, no celular, ele sobe para cima do ovo. A loja não vende ovo. O álbum de pets diz a melhor chance, o ovo, o OVNI e o mundo de cada pet que falta, e puxa a linha laranja até lá (passando pela nave, se for em outro mundo). Ao abrir (1 ou 3 lado a lado), os ovos tremem cada vez mais, racha num clarão e revela o pet com raios, selo de raridade e "NOVO!" ou "REPETIDO".
- **Celebração:** raios, confete e cartão central no resgate de pet; vinheta "TERRA NOVA" depois do carregamento.

- **Hangar com onze mundos:** o mapa escolhe quantas colunas usar para os planetas ficarem o maior possível
  em cada formato de tela.
- **Luta do guardião** (`Guardian.client.luau`): barra com nome, vida, tempo e a ordem do momento, à direita dos mostradores no PC e abaixo da
  missão no celular em pé. Durante a luta somem a faixa do lugar, o rádio do ORBI, os avisos de treino e o painel sem alvo.
  Tudo que vai machucar aparece antes em vermelho no chão, com cerquinha na beira para ler em qualquer cor de piso.
- **Rachadura** (`Crack.client.luau`): riscos acesos na pedra, brasas e placa "Dano 1,5x".
- **Evento do servidor** (`WorldEvents.client.luau`): faixa com ícone, nome, efeito e tempo, abaixo da faixa do meteoro.
- **Reforço:** linha própria na Mochila, com cinco marcas, e no cartão "Próxima compra" quando é a melhor compra. Cada nível é um anel
  dourado na ponta do cabo.
- **Relíquias:** terceira aba da Mochila, com o retrato dos onze guardiões e quais já caíram.
- **Descida** (`Pit.client.luau`): a HUD da superfície some. Em cima ficam andar, relógio, recorde e o que já dá para levar; embaixo, a mão de cartas.
  Na parada, só as cartas na tela, com o botão verde dizendo quanto se leva subindo agora. "Desistir" pede confirmação.
- **Resultado da descida:** mostra a próxima estrela e a próxima porta com barra, e o botão "Descer de novo" é o maior.
- **Céu** (`Sky.client.luau`): Constelações (o próximo ponto de cada desenho mostra o preço), Expedições e Diário. O botão da barra acende quando há estrela
  ao alcance ou pet esperando. Nas missões do Céu, tocar no rastreador abre a aba certa.
- **Brinquedos dos mundos** (`WorldToys.client.luau`): fliperama, pista de dança, bexigas e velas. Só neste
  cliente e sem recompensa. Movimento reduzido e Gráficos leves tiram confete, fogos e brilhos.

## Controles

| Ação | Teclado/mouse | Controle | Toque |
| --- | --- | --- | --- |
| Loja / Mochila / Missões / Ajustes | L / B / M / P | Seleção na barra | Botões da barra |
| Céu / Top 50 | C / T | Seleção na barra | Botões da barra |
| Carta na parada do Buraco | 1 a 4 | Seleção e A | Toque na carta |
| Desafio do dia | Botão azul na entrada do Buraco | Seleção e A | Botão azul na entrada do Buraco |
| Minerar | Clique ou segurar | R2 ou segurar | Toque ou segurar; botão Minerar |
| Fechar janela | X ou clique fora | B | X ou toque fora |
| Interagir com terminal | E (segurar quando indicado) | X | Tocar na tecla do prompt |

## Revisão no Studio

1. Conferir no Output se nenhum som `rbxasset://sounds/...` falhou ao carregar.
2. Testar telas de celular em paisagem: pílulas, janelas e a grade da loja.
3. Conferir prompts com teclado, controle e toque, incluindo segurar para vender.
4. Conferir se as animações do cenário não atravessam construções e se o desempenho continua estável.
5. Testar os estados de mochila cheia, item "PRÓXIMA", pet equipado, compra e resgate de Gato, com e sem Movimento reduzido.
