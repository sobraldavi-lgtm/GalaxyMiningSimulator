# Galaxy Mining Simulator

Simulador de mineração espacial no Roblox (Luau + Rojo). Ciclo: minerar → encher a
mochila → vender → comprar ferramentas e mochilas → liberar áreas e planetas → pets → renascer.

## Abrir e jogar (mais rápido)

1. Baixe `GalaxyMiningSimulator.rbxlx` (gerado por `rojo build`; também disponível em
   cada execução da aba **Actions** do GitHub, seção *Artifacts*).
2. Abra o arquivo no Roblox Studio e clique em **Play** (F5). **Use sempre o arquivo
   novo, não um lugar antigo:** o Output do servidor deve mostrar
   `[Galaxy] Versão 2026.12.31-5`. Sem essa linha, o Studio está rodando código antigo
   (foi a causa do erro `InventoryService:128: attempt to call a nil value`).
3. Sem acesso às APIs, o jogo roda em **modo de teste** (progresso só em memória e aviso
   "MODO DE TESTE"). Para testar o salvamento, veja "Testar o salvamento no Studio".
4. No Studio, as linhas `[AssetAudit]` do Output listam qualquer `rbxassetid` e scripts
   fora do projeto que estejam no lugar (o jogo em si não usa nenhum).

Para gerar o arquivo você mesmo (na pasta do projeto, com Rojo 7.7.1):

```powershell
rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
```

Para editar com sincronização ao vivo, veja "Sincronizar com o Studio" abaixo.

## Publicar

1. Studio: **File > Publish to Roblox**.
2. Configure passes e produtos e preencha os IDs: [docs/MONETIZACAO.md](docs/MONETIZACAO.md).
3. Ajuste a experiência no Creator Hub (ícone, descrição, questionário de maturidade,
   acesso público). Nada disso foi feito automaticamente. Ícone, três imagens, descrição e
   respostas sugeridas estão prontos em [arte/pagina/PAGINA.md](arte/pagina/PAGINA.md).
4. Quem pode entrar (regras do Roblox lidas em resumos de busca; confira no Creator Hub):
   - **16 anos ou mais:** sem custo; pede conta com pelo menos 2 dias e confirmação de idade
     ([regras de publicação](https://create.roblox.com/docs/production/publishing/publish-games-and-places)).
   - **Todas as idades (Kids e Select):** pede também verificação da conta, avaliação do jogo e assinatura por
     2 meses ou uma taxa reembolsável
     ([Kids e Select](https://create.roblox.com/docs/production/publishing/kids-and-select)). A decisão de pagar é do dono da conta.

## Documentos

| Documento | Conteúdo |
| --- | --- |
| [docs/MONETIZACAO.md](docs/MONETIZACAO.md) | Passes, produtos, onde inserir cada ID, regras de compra |
| [docs/BALANCEAMENTO.md](docs/BALANCEAMENTO.md) | Números de áreas, planetas, equipamentos, pets e resultado da simulação |
| [docs/EXPANSAO-PLANETAS.md](docs/EXPANSAO-PLANETAS.md) | Contrato da expansão dos planetas (nomes, coordenadas, regras) |
| [docs/RELATORIO-TESTES.md](docs/RELATORIO-TESTES.md) | O que foi testado, como, e o que falta testar no Studio |
| [docs/GDD.md](docs/GDD.md) | Design e decisões |

## Mapa (Terra Nova)

Spawn no centro, livre de lojas. Cada instalação tem portal e placa próprios:
Campo Inicial de mineração ao **norte**, Loja Orion a **oeste** (x = −140),
Estação de Venda a **sudeste** (≈105 studs do spawn), três OVNIs de pets a **sudoeste**,
Hangar a **leste** distante, praça do Top 50 perto do spawn. Dois **postos de venda** (95% do preço)
ficam ao lado da mina central, e a **cratera** dos meteoros fica entre a praça e a mina. Áreas desbloqueáveis: **Minas do
Leste** e **Abismo do Oeste**, cercadas por barreiras com requisitos na placa e
terminal de acesso; o servidor também recusa mineração e devolve quem entra sem permissão.

## Planetas e viagem

Além de Terra Nova há dez planetas, cada um uma ilha própria (`Workspace.Planets`) com
planta própria, 3 minérios, terminal de venda, terminal de loja, terminal da nave e cratera:

| Planeta | Requisitos da licença | Minérios |
| --- | --- | --- |
| Vulkar (vulcânico) | Abismo do Oeste + nível 8 + 2.800.000 Créditos | brasa vulcânica, magmita, pirônio |
| Cryon (congelado) | Vulkar + nível 12 + 42.000.000 Créditos | gelita, criolita, aurório |
| Nebulon (misterioso) | Cryon + nível 16 + 220.000.000 Créditos | prismita, pedra do vazio, asterita |
| Lanchônia (lanchonete) | Nebulon + nível 20 + 1.100.000.000 Créditos | queijita, ketchupita, bacônio |
| Banhônia (banheiro) | Lanchônia + nível 24 + 8.800.000.000 Créditos | sabonita, espumita, patolita |
| Recreio (escola) | Banhônia + nível 28 + 75.000.000.000 Créditos | borrachita, gizita, notadezita |
| Pixelônia (fliperama) | Recreio + nível 32 + 740.000.000.000 Créditos | moedita, pixelita, vidaextrita |
| Pijâmia (hora de dormir) | Pixelônia + nível 36 + 7.200.000.000.000 Créditos | travesseirita, cobertita, sonhonita |
| Festolândia (aniversário) | Pijâmia + nível 40 + 70.000.000.000.000 Créditos | confetita, balonita, brigadeirita |
| Brainrot (o último) | Festolândia + nível 44 + 1.000.000.000.000.000 Créditos | bananita, auralita, sessentassetita |

Os três mundos mais novos têm brinquedos, que não dão recompensa (`src/client/WorldToys.client.luau`): um
fliperama que funciona e uma pista de dança em Pixelônia, metade da gravidade em Pijâmia, e em Festolândia
bexigas que estouram e um bolo com velas para assoprar.

Cada licença também exige vencer o **guardião** do mundo anterior. Toque o gongo da cratera para chamá-lo, desvie do
que ficar vermelho no chão e quebre os geradores quando ele erguer o escudo. Cada vitória dá uma relíquia com poder
permanente. Regras em `src/server/GuardianFight.luau` e `GuardianService.luau`; desenho em `src/client/Guardian.client.luau`.

Entre uma compra e outra há também a **rachadura** (o depósito aceso recebe 1,5 vez o dano), o **reforço** da ferramenta
(Mochila, de +1 a +5), a **fusão** de pets repetidos (cinco iguais viram um melhor, na Máquina de Fusão de cada mundo) e um **evento do servidor** a cada 5 minutos e meio.

Como viajar: vá ao **Hangar** (leste de Terra Nova) ou ao terminal da nave de um
planeta e use o prompt **Ver nave e destinos**. O mapa galáctico mostra os planetas;
compre a licença ali e escolha **viajar**. O servidor valida licença, personagem vivo e
intervalo entre viagens (3 s) e leva você à plataforma de chegada; para voltar, use o
terminal da nave do planeta. Ferramentas e mochilas dos planetas são vendidas na Loja
Orion e nos terminais de loja; os ovos se abrem nos OVNIs, três em cada mundo (pequeno, médio e
grande), cada um com um ovo só de pets dali: chegue perto e use **E** (abrir 1) ou **F** (abrir 3). Números: [docs/BALANCEAMENTO.md](docs/BALANCEAMENTO.md).

## Estrutura

| Caminho | Destino no Studio | Responsabilidade futura |
| --- | --- | --- |
| src/client | StarterPlayer/StarterPlayerScripts/Client | Entrada, interfaces e efeitos |
| src/server | ServerScriptService/Server | Regras e dados do jogo |
| src/shared | ReplicatedStorage/Shared | Módulos e configurações compartilhados |
| src/first/Loading.client.luau | ReplicatedFirst/GalaxyLoading | Tela de carregamento |
| src/client/Cutscene.client.luau | Client/Cutscene | Cena de entrada (só apresentação, neste cliente) |
| src/world/terra-nova.project.json | Workspace/TerraNova | Cenário estático inicial |
| docs/GDD.md | Documentação | Design e balanceamento |
| ROADMAP.md | Documentação | Entregas e progresso |
| AGENTS.md | Instruções | Regras para trabalhar neste projeto |

Cliente e servidor contêm scripts Bootstrap de diagnóstico.
O cenário TerraNova e o SpawnLocation padrão são gerenciados pelo Rojo.
O restante do Workspace é preservado, incluindo o Baseplate original.
Dentro de TerraNova e Planets, conectar o Rojo **remove** o que não está nos arquivos: são
peças de versões antigas guardadas no lugar salvo.
Depois de editar o cenário ou rodar um gerador, execute `python3 tools/fechar_cenario.py`:
ele grava o CFrame de cada peça (o Studio não lê Position ao abrir um arquivo) e mantém essa regra.
Depois do `rojo build`, `python3 tools/conferir_lugar.py` confirma que o Studio lê o arquivo inteiro.
Editar as peças de TerraNova no arquivo do cenário: alterações feitas apenas no Studio
não são exportadas automaticamente para o projeto.
As pastas Client, Server e Shared também são gerenciadas pelo Rojo.

## Preparar o ambiente

1. Instalar Rojo CLI para Windows e o plugin correspondente no Studio.
2. Conferir no terminal: `rojo --version`.
3. Registrar a versão instalada antes de adicionar código.

Documentação oficial:
- [Instalação](https://rojo.space/docs/v7/getting-started/installation/)
- [Primeiro projeto e sincronização](https://rojo.space/docs/v7/getting-started/new-game/)

## Sincronizar com o Studio

No PowerShell, na pasta deste projeto:

```powershell
rojo serve default.project.json
```

Manter o terminal aberto. Abrir um Baseplate novo no Roblox Studio,
abrir o plugin Rojo e conectar a localhost, porta 34872.
Conferir a prévia das alterações antes de aceitar a sincronização.

**Antes do `rojo serve`, atualize a pasta local** com a versão do GitHub (no
GitHub Desktop: *Fetch origin* e *Pull*; no terminal: `git pull`). Se o Rojo servir
uma pasta antiga, o Studio roda o código antigo e o Output não mostra
`[Galaxy] Versão 2026.12.31-5`.

Rojo envia alterações dos arquivos locais para o Studio.
Editar scripts gerenciados nos arquivos locais; não contar com exportação automática
de mudanças feitas no Studio para os arquivos. Git salva o histórico local;
GitHub hospeda uma cópia remota. Nenhum deles publica automaticamente o jogo.

## Verificação após instalar Rojo

```powershell
New-Item -ItemType Directory -Force build
rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
```

O build valida a conversão, mas não substitui o teste no Studio.

1. Com Rojo conectado, verificar Client, Server e Shared nos destinos da tabela.
2. Conferir os scripts Bootstrap e suas mensagens no Output.
3. Alterar a mensagem no arquivo local e verificar sua atualização no Studio.
4. Iniciar Play e conferir Output; parar e remover o diagnóstico se for temporário.

Os scripts Bootstrap imprimem mensagens de diagnóstico do cliente e do servidor.

## Testar Terra Nova

Encerrar Play antes de sincronizar. Se o cenário não atualizar, reconectar o plugin
ao servidor Rojo deste projeto e conferir a prévia das alterações.
No Explorer, selecionar Workspace/TerraNova e pressionar F para enquadrar o cenário.
Em Play, conferir o nascimento no centro e caminhar até a loja à esquerda,
o hangar à direita e os depósitos à frente. Placas identificam as áreas.
Minérios respondem a cliques/toques e R2 no controle, com resistência validada no servidor.
O balcão da loja permite vender minérios usando E, toque ou X no controle.
Mochila, Créditos e equipamento aparecem na HUD. Perto dos expositores: F compra
Broca de Titânio (250 Créditos, poder 12); G compra Mochila Reforçada (150, capacidade 50).
As compras equipam imediatamente e não podem ser cobradas duas vezes.
Minérios recebem contorno ao mirar; golpes e extrações têm feedback visual.
HUD mostra Créditos, carga e poder com animações; o painel inferior mostra a
resistência do minério selecionado, e a Mochila abre em janela própria.
Depósitos renovam imediatamente após quebrar; golpes respeitam intervalo de 0,2 s.
Atalhos: L Loja, B Mochila, M Missões, N Menu, G Prêmio, J Áreas, C Céu, R Renascer, K Premium,
T Top 50, P Ajustes, Tab lista de jogadores; B no controle fecha janelas.
Design System 5.1 (visual noturno de galáxia), telas e roteiro de revisão visual: docs/UI-GUIDE.md.
A tela de carregamento fica em src/first (ReplicatedFirst).
Roteiro de teste e parâmetros provisórios: docs/MINING-TEST.md.
Conferir colisões, legibilidade das placas e ausência de novos erros no Output.

## Git e GitHub

Este projeto possui repositório Git próprio, separado do repositório pai em Documents.
Executar os comandos Git nesta pasta. O remoto será criado somente depois de
confirmar conta, nome e visibilidade com o usuário.

## Estado de validação

JSON e caminhos verificados. Rojo CLI 7.7.1 instalado em
`C:\Users\Usuário\Documents\Codex\tools\rojo\7.7.1` e adicionado ao PATH do usuário.
Plugin instalado por `rojo plugin install`. Build concluído com sucesso em
`build/GalaxyMiningSimulator.rbxlx`. Sincronização e execução dos diagnósticos
confirmadas pelo usuário. Cenário Terra Nova: build e XML verificados;
validação visual e circulação no Studio pendentes. Protótipo de mineração empacotado
com sucesso; inventário e venda passaram nos testes de regras, e todos os scripts
compilaram no Luau 0.745. Execução integrada e multiplayer ainda pendentes no Studio.

## Salvamento, missões e Top 50

O progresso (Créditos, carga, ferramentas, mochilas, pets, XP, missões, Fragmentos
e renascimentos) é salvo por `src/server/DataService.luau` com DataStore. O treino
de poder é por sessão, como define o GDD.

- Trava de sessão: só um servidor grava os dados de cada jogador por vez.
- Salva a cada 2 minutos, ao sair do jogo, ao renascer e ao fechar o servidor.
- Se não conseguir carregar, o jogador é desconectado com aviso, para não
  sobrescrever o progresso salvo com dados vazios.
- Produção nunca roda "em memória": se o DataStore falhar, o carregamento falha e o
  jogador é avisado, em vez de começar com perfil vazio.

### Testar o salvamento no Studio

1. Crie uma **experiência de teste separada** (no Studio: *File > Publish to Roblox As…*
   > *Create new experience*, por exemplo "Galaxy Mining – TESTE", privada). Cada
   experiência tem seus próprios DataStores, então os testes não tocam nos dados dos
   jogadores reais.
2. Nessa experiência de teste: *Game Settings > Security >*
   **Enable Studio Access to API Services** (ligado) e *Save*.
3. Play: o Output deve mostrar `[DataService] DataStore ativo no Studio, armazenamento
   'GalaxyMiningPlayers_v1_Studio'`. Mesmo que você ative a API no lugar de produção,
   o Studio grava nesse armazenamento `_Studio`, separado do `GalaxyMiningPlayers_v1`
   dos jogadores (mude `STUDIO_SEPARATE_STORE` em `src/server/DataService.luau` só se
   quiser, de propósito, testar com os dados reais).
4. Jogue, saia (Stop), dê Play de novo e confira que o progresso voltou.
5. Sem a permissão, o aviso é `Studio sem acesso às APIs…` e o HUD mostra
   "MODO DE TESTE · progresso não será salvo". Um erro diferente (falha real do
   serviço) aparece como `DataStore falhou no Studio (…)`.

Testes de regras e simulações, fora do Studio, com o Luau CLI:

```
luau tests/inventory.spec.luau
luau tests/progression.spec.luau
luau tests/premium.spec.luau
luau tests/receipts.spec.luau
luau tests/guardian.spec.luau
luau tests/pit.spec.luau
sh tools/run_datastore_test.sh
sh tools/run_clientstate_test.sh
python3 tools/check_mining_sight.py   # linha de visão da mineração no mapa
```

O jogo inteiro também roda num Roblox simulado (não substitui o Studio), depois do
`rojo build`. O primeiro cenário confere a cena de entrada do começo ao fim; o segundo,
o botão "Pular" com movimento reduzido; os outros, o relevo e a mira do clique:

```
python3 tools/simulador/simular.py tools/simulador/cenario_entrada.luau
python3 tools/simulador/simular.py tools/simulador/cenario_pular.luau
python3 tools/simulador/simular.py tools/simulador/cenario_relevo.luau
python3 tools/simulador/simular.py tools/simulador/cenario_mira.luau
python3 tools/simulador/simular.py tools/simulador/cenario_ranking.luau
python3 tools/simulador/simular.py tools/simulador/cenario_guardiao.luau
python3 tools/simulador/simular.py tools/simulador/cenario_chuva.luau
python3 tools/simulador/simular.py tools/simulador/cenario_reforco.luau
```

Para ver a campanha inteira jogada por 100 bots (uns 15 minutos; resultado em
`docs/RELATORIO-BOTS.md`) ou medir uma mudança de balanceamento antes de fazê-la:

```
python3 tools/simular_bots.py
python3 tools/simular_bots.py --troca "Growth = 3,=>Growth = 2,"
```

O visual do mapa foi aplicado uma vez com `python3 tools/restyle_retro.py` (recusa rodar
de novo). A fronteira (serra, poço, máquinas, nave) e a
cor do terreno vêm de `python3 tools/build_frontier.py`, que pode rodar de novo à vontade.
Depois de qualquer gerador de cenário (`build_frontier`, `build_planets`, `build_planet_art`), rode
`python3 tools/build_terrain_scenery.py`: ele tira as pedras de enfeite que o Terrain substituiu.
O estilo da interface fica em `src/client/VisualTheme.luau` e a direção de arte
("Companhia de Mineração Orion") em `docs/DIRECAO-DE-ARTE.md`.

Missões de ORBI aparecem no rastreador da HUD e no menu Missões (tecla M). O
transmissor da missão 5 fica na Caverna Azul. O terminal do hangar fica na plataforma da Orion Scout, e o
renascimento fica no menu Renascer (tecla R).

**Buraco Sem Fundo:** a torre torta de cada mundo (tecla E no elevador). Regras puras em `src/server/PitRun.luau`, ligação com o
jogo em `src/server/PitService.luau`, tela em `src/client/Pit.client.luau` e bichos de pedra em `src/client/PitModels.luau`. A
entrada é gerada por `tools/build_pit.py`; os três OVNIs de pets de cada mundo, por `tools/build_ovnis.py`; a Máquina de Fusão, por `tools/build_fusao.py`. **Céu** (tecla C): constelações, expedições e diário, em `src/client/Sky.client.luau`.

**Desafio do dia:** o botão azul na entrada do Buraco. A regra e o sorteio de cada dia ficam em `src/shared/PitDaily.luau`, a tela em
`src/client/DailyView.luau` e os chapéus em `src/client/HatModels.luau`.

**Som e música:** receitas de efeitos em `src/client/Sound.luau`, melodias em `src/client/MusicScore.luau`, IDs e volumes em
`src/shared/AudioConfig.luau`. Como trocar por áudio de verdade: `docs/AUDIO.md`.

**Medição:** `src/server/Telemetry.luau`; como ler os gráficos: `docs/MEDICAO.md`.

**Teste no Studio:** botão TESTE no alto da tela, só no Studio. Roteiro de 20 minutos em `docs/TESTE-RAPIDO-STUDIO.md`.

**Top 50 global:** os onze mundos têm uma praça com três quadros (mais ricos, mais renascidos e
mais tempo de jogo); o quarto, "Mais fundo", fica na placa do Buraco, e o quinto, "Desafio do dia", só na janela. O terminal da praça ou a tecla T abre a lista completa. As regras ficam em
`src/server/RankingService.luau` (OrderedDataStore, com sufixo `_Studio` nos testes) e as categorias
em `Config.Ranking`; a praça de cada mundo é gerada por `tools/ranking_plaza.py`.

## Guia, preferências, desempenho e analytics

- **Guia de objetivo:** um feixe e um marcador apontam para o objetivo da missão
  atual (ou para a Estação de Venda quando a mochila enche). Pode ser desligado
  em Ajustes.
- **Preferências salvas:** as opções de Ajustes são salvas com o progresso. O
  servidor aceita só as chaves de `ClientSettings` em `MiningConfig`, com valores
  verdadeiro/falso.
- **Efeitos do cenário:** desligar em Ajustes retira o céu galáctico, as
  animações e a decoração dos minérios, para aparelhos lentos.
- **Analytics** (Creator Hub > Analytics): funil do tutorial (primeira entrada
  e cada missão concluída) e economia de Créditos (fontes: vendas e missões;
  gastos: loja, pets e renascimento). Os eventos só aparecem com o jogo
  publicado e nunca interferem na partida.

## Verificação sem o Studio

Sem o Luau CLI, dois verificadores em Python ajudam a pegar erros comuns antes do teste:

```
python3 tools/check_blocks.py src/*/*.luau tests/*.luau
python3 tools/lint_luau.py src/*/*.luau
```

`python3 tools/simulate_economy.py` simula a progressão de um jogador eficiente com os
números do `MiningConfig.luau` e confere as metas de balanceamento (docs/BALANCEAMENTO.md);
`luau tests/balance.spec.luau` confere a consistência dos dados (ainda fora do CI).

O segundo aponta locais usados antes de serem declarados, que em Luau viram uma
global nula e só falham em tempo de execução. Nenhum dos dois substitui o
`luau-analyze` nem o teste no Studio.

## Verificação automática (GitHub Actions)

A cada envio, `.github/workflows/verificacao.yml` roda no GitHub: os verificadores
em Python, a compilação de todos os scripts com `luau-compile`, os testes de regra
(inventário, progressão, pets/áreas/premium, planetas, simulação de recibos e de
DataStore) e o
`rojo build`, que fica disponível para download como artefato da execução.
O resultado aparece na aba Actions do repositório. Não usa segredos nem publica
o jogo. A verificação cobre sintaxe, regras e a montagem do lugar; o
comportamento em jogo (telas, 3D, DataStore) ainda precisa de teste no Studio.

