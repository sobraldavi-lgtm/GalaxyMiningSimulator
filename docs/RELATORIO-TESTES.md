# Relatório de testes — versão 2026.12.28-1 (7ª entrega)

## 7ª entrega: bichos, relevo, equipamento e celular

Um robô jogou a versão anterior no Roblox simulado e escreveu `docs/RELATORIO-JOGADOR.md`.
Boa parte desta entrega responde a ele. Preços, chances, bônus e poder não mudaram.

| Verificação desta entrega | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON e `rojo build` | Executado | OK |
| 8 suítes de testes (com o caso novo de mochila cheia) e simulação da economia | Executado / Simulado | PASS |
| Cena de entrada completa e pulada, com o relevo novo | Simulado | OK |
| `cenario_relevo`: nenhuma construção soterrada, 54 depósitos com visão livre, rampas subíveis | Simulado | OK |
| `cenario_mira`: 48 de 48 cliques e toques no depósito certo (antes, o robô acertou 62 de 90) | Simulado | OK |
| Partida até o primeiro pet no PC (1280x720) e no celular (844x390 e 390x844) | Simulado (desenho aproximado) | Revisado |
| Terrain, ViewportFrame, coordenadas reais de mouse e toque, FPS e som | **Não executado** (sem Studio) | Pendente: passos 31–35 |



## 6ª entrega: turno da noite na fronteira e cena de entrada

Detalhes do visual em `docs/DIRECAO-DE-ARTE.md` (direção 9.0). Regras, preços e remotes
não mudaram. Uma árvore da praça foi movida para abrir a área de pouso da cena.

| Verificação desta entrega | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON e `rojo build` | Executado | OK |
| 8 suítes de testes e simulação da economia | Executado / Simulado | PASS |
| Jogo inteiro no Roblox simulado (`tools/simulador`), sem erro de execução | Simulado | OK |
| Cena completa: câmera, personagem, HUD e prompts devolvidos; nave e tela removidas | Simulado | OK |
| "Pular" com movimento reduzido: câmera parada e tudo devolvido na hora | Simulado | OK |
| Imagens do mundo, dos planetas, do HUD e da cena | Simulado (desenho aproximado em three.js) | Revisado |
| Luz, partículas, fontes, som, celular, controle e desempenho reais | **Não executado** (sem Studio) | Pendente: passos 27–30 |


## 5ª entrega: novo visual "Companhia de Mineração Orion"

Redesenho completo por 6 agentes seguindo `docs/DIRECAO-DE-ARTE.md`: equipamento
industrial retrô no lugar do holograma neon. Regras, preços, remotes, nomes de
instâncias e posições do mapa não mudaram.

- **Interface:** painéis opacos com sombra sólida, laranja/osso/carvão/mostarda, Oswald
  nos títulos e RobotoMono nos números, 56 ícones em estilo adesivo, textos curtos e sem
  símbolos decorativos.
- **Terra Nova:** neon do cenário de 541 para 80 peças; metal pintado, concreto e luz de
  sódio; menos bloom. **Planetas:** neon de 370 para 123 peças; postos e acampamentos.
- **Objetos 3D:** minérios com brilho só no veio; pets sem auras, com coleira e plaqueta;
  ferramentas e mochilas com fita, tinta lascada e número de série.
- **Correções na integração:** etiquetas do radar e do modo de teste não bloqueiam o
  clique de mineração; a descrição do passe de espaços de pet dizia teto de +100% e o
  teto real é +500%; `tools/restyle_space.py` removido (repintaria o mapa novo).

| Verificação desta entrega | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON e `rojo build` | Executado | OK |
| 8 suítes de testes e simulação da economia | Executado / Simulado | PASS |
| API do tema: 38 funções, 25 cores e 56 ícones antigos continuam existindo | Executado (comparação com a versão anterior) | OK |
| Linha de visão: Terra Nova igual à anterior; planetas 720/720 livres | Simulado (geometria dos arquivos) | OK |
| Aparência no Roblox, fontes, celular, encaixe das peças 3D | **Não executado** (sem Studio) | Pendente: passos 23–26 abaixo |

## 4ª entrega: planetas Vulkar, Cryon e Nebulon

Feita por 10 agentes em paralelo, cada um dono de arquivos definidos em
`docs/EXPANSAO-PLANETAS.md` (contrato), e integrada/verificada em seguida.

**Conteúdo novo:** 3 planetas (ilhas em X = 2400, 4800, 7200) com área de pouso,
terminal da nave, venda, loja e mina; 9 minérios, 9 ferramentas (29 no total),
9 mochilas (29), 9 pets (raridade nova **Lendário**), 3 ovos pagos só com Créditos
(ficam no OVNI de Terra Nova e exigem a licença do planeta), teto de bônus de pets
+500%. Licença = nível + Créditos + planeta anterior, liberada no Hangar; viagem pelo
Hangar (ação `Travel` validada no servidor, intervalo de 3 s). Ambientação por planeta
(luz, névoa, partículas), guia/radar por planeta, ícones e modelos 3D novos, revisão
visual dos minérios, pets, ferramentas e mochilas existentes.

**Decisões de integração:**
- Ferramentas e mochilas de planeta só podem ser compradas com a licença do planeta
  (antes nada impedia comprá-las antes de liberar). Coberto por `tests/planets.spec.luau`.
- Textura de partículas corrigida de `sparkles_main.dna` (caminho inexistente) para
  `rbxasset://textures/particles/sparkles_main.dds` em 11 scripts — confirmar no Studio.
- Contratos agora só pedem minérios que o jogador pode minerar.

| Verificação desta entrega | Tipo | Resultado |
| --- | --- | --- |
| Compilação de todos os scripts, lint (0 avisos), `check_blocks`, `luau-analyze` (só globais do Roblox) | Executado | OK |
| Suítes: inventory, progression, premium, **planets**, **balance**, receipts, DataService, ClientState | Executado / Simulado | PASS |
| Simulação da economia (`tools/simulate_economy.py`): Vulkar aos ~33 min, Cryon ~59 min, Nebulon ~1h30, última compra ~2h | Simulado (modelo simplificado de jogador eficiente) | Metas atendidas |
| Linha de visão nos planetas: 720 posições por planeta, com o cenário incluído | Simulado (geometria dos arquivos) | 0 bloqueios |
| Cenário fora das áreas reservadas (mina, caminhos, estações) e orçamento de peças (≤ 250 jogável + ≤ 350 arte por planeta) | Simulado (geradores `tools/build_planets.py`, `tools/build_planet_art.py`) | OK |
| Ícones: 56 kinds dentro de 32×32, nenhum ícone referenciado faltando | Simulado (Luau com mocks) | OK |
| JSON e `rojo build` (~3,9 MB) | Executado | OK |
| Viagem, transição, Hangar no celular, aparência dos planetas, pets/ferramentas/mochilas 3D, desempenho | **Não executado** (sem Studio) | Pendente: passos 16–22 abaixo |

## 3ª entrega: clique, visual espacial e HUD

**Clique de mineração — causas encontradas e corrigidas**

| Problema | Como foi medido | Correção |
| --- | --- | --- |
| O servidor exigia um raio livre da cabeça até o **centro** do depósito; o depósito vizinho ou a amostra de cristal em cima bloqueavam. Golpes válidos eram recusados com "bloqueado por um obstáculo". | `python3 tools/check_mining_sight.py` sobre o mapa real: **15–35% das posições** dentro do alcance eram recusadas em cada depósito. | O raio ignora os outros depósitos e mira em 3 pontos (centro, topo da base, amostra); basta um visível. Recusas caíram para **0–4%**, só atrás de paredes reais (rochas da caverna, pilares). |
| Clicar na arte em volta do minério (cristais, pepitas, anel de brilho — de propósito sem clique) atravessava até o chão e virava "treino". | Revisão de `OreArt.client.luau` (`CanQuery = false`) e `Mining.client.luau`. | Clique até 5,5 studs da borda de uma base conta como clique nela (o servidor valida alcance e visão). |
| Textos e ícones soltos na tela (números de dano, título de área) contavam como "interface por cima" e engoliam o clique no mundo. | Revisão de `overHud`. | Só botões e painéis com fundo visível bloqueiam. |
| `StreamingEnabled` não estava definido: num Baseplate novo (como o README indicava) ele vem ligado e partes do mapa podem não chegar ao cliente, travando esperas dos scripts. | Revisão do `default.project.json` e do `.rbxlx`. | `Workspace.StreamingEnabled = false` no projeto (mapa pequeno, ~1.700 peças). |

**Visual espacial (mapa):** `tools/restyle_space.py` recoloriu 1.101 peças nos
arquivos do mapa: chão em rocha azul-violeta escura (Slate), caminhos e pontes em
piso de metal azul-aço, construções em metal escuro mantendo o tom de cada
instalação; neon e vidro inalterados como destaques. A borda neon das Minas do
Leste/Oeste cobria o piso inteiro (estava 0,05 stud acima dele) e virou só contorno.
Iluminação: ambiente mais azul, bloom mais forte nos neons, névoa azul-violeta.
Conferido com uma vista de cima gerada dos arquivos (não é captura do Roblox).

**HUD "Holograma Orbital":** `VisualTheme.luau` (usado por todas as telas) trocou o
estilo de desenho (contornos pretos grossos, botões 3D, fonte arredondada) por vidro
escuro translúcido, bordas finas em neon, cantoneiras de mira, botões holográficos com
estados normal/foco/pressionado/indisponível, barras de energia com divisões, títulos
em Michroma (com GothamBlack de reserva) e tela de carregamento no mesmo estilo.

| Verificação desta entrega | Tipo | Resultado |
| --- | --- | --- |
| Linha de visão em ~1.800 posições ao redor dos 27 depósitos | Simulado (geometria do mapa real, `tools/check_mining_sight.py`) | 0–4% recusadas, só atrás de paredes |
| Compilação, lint (0 avisos), `luau-analyze` sem globais desconhecidas | Executado | OK |
| 6 suítes de testes e simulações | Executado | PASS |
| JSON do mapa e `rojo build` (StreamingEnabled=false no arquivo) | Executado | OK |
| Aparência do HUD e do mapa no Roblox, clique no Studio/celular | **Não executado** (sem Studio) | Pendente: passos 0, 2, 11 e 15 abaixo |


**Importante:** este trabalho foi feito num ambiente Linux sem Roblox Studio.
**Nada foi executado no Roblox Studio nem num servidor publicado.** Abaixo, cada item
diz exatamente como foi verificado.

Legenda: **Executado** = código rodado de verdade (Luau CLI / Rojo) · **Simulado** =
código real do servidor rodado com APIs falsas do Roblox · **Revisão** = só leitura
do código · **Pendente** = precisa ser feito por você no Studio/servidor publicado.

## Erros do seu Output: causas e correções

| Erro | Causa encontrada | Correção |
| --- | --- | --- |
| `InventoryService:128: attempt to call a nil value` (em `publish`, chamado por `load` e `handleAction`) | O Studio estava rodando uma **cópia antiga** do script (commit `72b754c`, 08/11). As linhas batem exatamente: ali `publish` (linha 98) chamava `today()` na linha 128, mas `local function today()` só era declarada na linha 135, então dentro de `publish` o nome era uma global `nil`. | Já corrigido no código desde `48d7812` (`today()` declarado antes de `publish`). Para não se repetir: o servidor agora escreve `[Galaxy] Versão <data>` no Output e a versão aparece em Ajustes; `tools/lint_luau.py` e `luau-analyze` acusam local usado antes da declaração. **Abra o `.rbxlx` novo** (ou rode `rojo serve` desta pasta). |
| `ContentId: rbxassetid://203785492 failed … Asset type does not match` | O ID **não existe em nenhum arquivo nem em nenhum commit** do projeto: o jogo usa só recursos internos `rbxasset://`. Ele vem de um objeto antigo do seu lugar no Studio (o projeto usa `$ignoreUnknownInstances`, que preserva objetos fora do Rojo), de um modelo importado ou de um plugin. | Novo `AssetAudit.server.luau` (só no Studio): lista no Output cada `rbxassetid` com o caminho do objeto e a propriedade, destaca o `203785492` e aponta scripts fora das pastas do projeto. Abrindo o `.rbxlx` novo o objeto antigo não existe. Nenhum ID foi inventado. |
| `[DataService] DataStore indisponível…` | Aviso esperado no Studio sem permissão de API, mas qualquer falha momentânea também caía no "modo memória". | O DataService agora distingue **permissão do Studio** (403/"publish") de **falha real**, usa um armazenamento separado no Studio (`GalaxyMiningPlayers_v1_Studio`) e, em produção, **nunca** joga em memória: sem DataStore o carregamento falha e o jogador é avisado, sem perfil vazio. |

Também corrigido: **sincronização inicial do cliente.** Cinco LocalScripts escutavam o
mesmo RemoteEvent, e o Roblox só guarda na fila os eventos que chegam antes do
*primeiro* ouvinte, então Loja, Mochilas, Guia e Progresso podiam perder o estado
inicial. Agora um módulo único (`src/client/ClientState.luau`) guarda o último estado,
entrega na hora a quem se inscreve depois e repete o pedido até o perfil carregar.

## Executado aqui

| Verificação | Ferramenta | Resultado |
| --- | --- | --- |
| Compilação de todos os scripts (`src/*/*.luau`, testes) | `luau-compile` (release atual do Luau) | OK, sem erros |
| Blocos e locais usados antes de declarar | `tools/check_blocks.py`, `tools/lint_luau.py` | OK, 0 avisos |
| Globais desconhecidas (fora as do Roblox) | `luau-analyze` com filtro | Nenhuma |
| Montagem do lugar | `rojo build` 7.7.1 | OK, `GalaxyMiningSimulator.rbxlx` (~2,3 MB) com os scripts novos |
| Regras de inventário, compras, mochilas, ovos | `luau tests/inventory.spec.luau` | PASS |
| Progressão, missões, renascimento, salvamento (ida e volta, dados corrompidos) | `luau tests/progression.spec.luau` | PASS |
| Vários pets (espaços por nível, passe, teto +100%, formato antigo), áreas (nível, preço, ordem, mantidas ao renascer, salvas), VIP, Mochila Dimensional, produtos idempotentes, boosts (soma, teto, tempo salvo), nenhum produto vende Créditos, IDs todos 0 | `luau tests/premium.spec.luau` | PASS |
| Distâncias do mapa (spawn × venda × loja × pets × hangar × áreas) e peças sólidas sobre o spawn | script Python sobre os JSON do mapa | Venda a 105 studs, loja a 140, pets a 82, hangar a 135; nenhuma peça sólida sobre o spawn |

## Simulado (código real + APIs falsas)

| Cenário | Arquivo | Resultado |
| --- | --- | --- |
| ProcessReceipt: concessão normal e gravação do recibo junto com a recompensa | `tests/receipts.spec.luau` | PASS |
| Mesmo recibo reprocessado → sem duplicar | idem | PASS |
| Jogador ausente / perfil não carregado → `NotProcessedYet`, nada concedido | idem | PASS |
| Falha ao salvar → `NotProcessedYet`; nova tentativa confirma sem duplicar | idem | PASS |
| Servidor cai antes de salvar → ao reentrar, concedido exatamente uma vez | idem | PASS |
| Produto não configurado → pendente com aviso | idem | PASS |
| Passes: verificação no servidor, falha da API não remove passe, compra confirmada ativa, cancelada não | idem | PASS |
| ClientState: inscrito atrasado recebe o estado guardado; pedido repetido com espera crescente até a 1ª resposta e interrompido depois; erro num script não afeta os outros; dados inválidos ignorados | `sh tools/run_clientstate_test.sh` | PASS |
| DataService no Studio: API desligada (403) → memória com aviso de configuração e sem escrita; falha real → memória com aviso diferente; API ligada → nuvem no armazenamento `_Studio`. Produção sem `GetDataStore` → carregamento falha, salvamento não finge sucesso, dados preservados | `sh tools/run_datastore_test.sh` (cenários 10–14) | PASS |
| DataService: perfil novo ≠ falha; trava de sessão; outro servidor assume após tentativas sem receber perfil vazio; servidor antigo não sobrescreve; falhas momentâneas resolvidas; 5 tentativas limitadas; jogador que sai durante a espera não toma a trava | `sh tools/run_datastore_test.sh` | PASS |

As simulações verificam as decisões do código, não o comportamento real dos serviços
do Roblox (latência, limites de requisição, cache de `UserOwnsGamePassAsync`).

- **Eventos (28/12/2026):** `tools/simulador/cenario_eventos.luau` quebra um veio dourado, vende
  no posto (90%), espera o meteoro, recusa golpe de longe, quebra em 60 golpes e confere o
  prêmio. `cenario_meteoro_perdido.luau` confere a duração, que ninguém recebe se ele esfriar
  e que não cai em planeta vazio. `cenario_planetas.luau` minera os nove depósitos e vende em
  cada planeta, e confere o destino do guia em seis missões. O simulador tem um jogador só: a divisão da vida entre
  vários jogadores não foi executada.

## Somente revisão de código (não executado)

- Animação de desbloqueio de área (paredes se dissolvem, faíscas e som; reduzida com
  "Gráficos leves"/"Reduzir movimento"); títulos e feixes de luz das Minas do Leste e do
  Abismo do Oeste; banner de zona com largura relativa para celular em pé.
- Área bloqueada no menu Áreas: o toque explica o que falta (nível, Créditos, área
  anterior) em vez de pedir confirmação.
- `AssetAudit.server.luau` e a linha de versão no Output.

- Barreiras das áreas (`Zones.server.luau` / `Zones.client.luau`): paredes com
  `CanQuery = false` (não bloqueiam o raio de mineração) e abertura local por cliente.
- Loja Premium, janela Áreas, aba Pets com espaços, indicador de boosts, cartão
  "Como jogar", layout responsivo das linhas em telas estreitas.
- Cosméticos (etiqueta VIP, Rastro Nebuloso) e renderização de vários pets por jogador.
- Fluxo de `PromptGamePassPurchase` / `PromptProductPurchase` no cliente.
- Consulta de preços (`GetProductInfoAsync`, com `GetProductInfo` como alternativa).
  A documentação oficial (create.roblox.com) **não estava acessível** pela rede deste
  ambiente; usei as APIs conforme o conhecimento atual e deixei chamadas protegidas por `pcall`.

## Pendente — roteiro para você no Studio

0. **Versão certa:** o Output do servidor deve mostrar `[Galaxy] Versão 2026.12.28-2`.
   Se não mostrar, o Studio está com um lugar antigo. Confira também as linhas
   `[AssetAudit]` (nenhum script fora do projeto e nenhum `203785492`).
1. **Jogador novo:** Play → tela de carregamento, vinheta, cartão "Como jogar", ORBI.
2. **Mineração e mochila:** minerar ferro até encher (aviso "CARGA · CHEIA!"); tentar
   golpear muito rápido (o servidor ignora < 0,2 s); tentar minerar longe (> 18 studs).
3. **Venda:** Estação de Venda (sudeste) → Créditos sobem; missão 2 conclui.
4. **Compras:** Loja Orion (oeste) → ferramenta e mochila; saldo insuficiente mostra erro.
5. **Áreas:** tentar entrar nas Minas do Leste sem liberar (barreira; se atravessar,
   volta à entrada); placas "BLOQUEADA"; liberar no menu Áreas (J) com dois toques;
   barreira some só para você; minerar prata.
6. **Pets:** OVNI → Ovo Estelar → Gato equipada; chegar ao nível 4 e equipar 2 pets;
   "EQUIPAR MELHOR"; ver os pets seguindo o personagem.
7. **Salvamento:** com API Services ligada, sair e voltar → tudo preservado (Créditos,
   ferramentas, mochilas, pets equipados, áreas, boosts restantes, missões).
8. **Falha de carregamento:** difícil de forçar no Studio; o comportamento (expulsar
   com aviso, sem gravar dados padrão) foi coberto pela simulação.
9. **Passes e produtos:** com IDs preenchidos, compra de teste de cada item; conferir
   no Output do servidor que não há avisos de `[Monetization]`; sair e voltar durante
   um boost e conferir que o tempo pausou.
10. **Dois ou mais jogadores:** *Test > Clients and Servers* com 2 jogadores: depósitos
    independentes, pets e VIP visíveis para o outro, barreira aberta só para quem liberou.
11. **Celular:** *Device Emulator* (iPhone e tablet, deitado e em pé): navegação,
    janelas Áreas/Premium sem sobreposição, botão MINERAR, notificações.
12. **Output:** nenhum erro vermelho durante os passos acima (em especial, nenhum
    `attempt to call a nil value` e nenhum `Asset type does not match`).
13. **Reinício de personagem e reabertura:** resetar o personagem (Esc > Reset) com a
    Loja aberta; abrir e fechar cada janela várias vezes; conferir que os botões
    respondem uma vez por toque e que HUD/Loja continuam com os valores certos.
14. **Desbloqueio de área:** ao liberar as Minas do Leste, as paredes se dissolvem com
    faíscas; reentrar no jogo não repete a animação.
15. **Clique (3ª entrega):** minerar cada depósito de vários lados, inclusive por
    trás do vizinho e clicando nos cristais/anel em volta; no celular, tocar no
    minério e usar o botão MINERAR. Nenhuma mensagem "bloqueado por um obstáculo" fora
    de paredes reais.
16. **Licença e viagem (4ª entrega):** com Créditos e nível (use um save de teste),
    abrir o Hangar (terminal da nave), conferir requisitos ✔/✖, liberar Vulkar com dois
    toques e tocar VIAJAR: transição em hiperespaço, chegada na plataforma de pouso,
    banner "Vulkar". Tentar viajar duas vezes seguidas (intervalo de 3 s) e viajar para
    um planeta bloqueado (recusado com motivo).
17. **Planeta:** minerar os 3 minérios, vender no balcão do planeta, comprar na loja do
    planeta; voltar a Terra Nova pelo terminal da nave. Sem licença, caminhar/cair na
    ilha de um planeta deve devolver o jogador a Terra Nova.
18. **Equipamento de planeta:** tentar comprar uma ferramenta de Vulkar sem a licença
    (recusado com "Vulkar exige licença"); com a licença, comprar e ver o visual 3D na mão.
19. **Ovos dos planetas:** no OVNI, Ovo de Magma bloqueado até liberar Vulkar; chocar e
    ver um pet Lendário (anel e halo dourados — conferir se os anéis em Beam formam um
    círculo e não um "S"; se formarem "S", inverter o sinal de `CurveSize1` em `makeRing`).
20. **Ambientação:** céu/névoa/partículas de cada planeta e retorno à luz de Terra Nova;
    com "Gráficos leves" e "Reduzir movimento" ligados, partículas somem e não há tween.
21. **Visual 3D:** minérios novos, pets novos (bicos do pinguim e da fênix virados para
    frente), ferramentas e mochilas dos planetas; partículas com a textura
    `sparkles_main.dds` aparecendo (se ficarem quadradas/brancas, o caminho está errado).
22. **Desempenho no celular:** em cada planeta, FPS estável no *Device Emulator* e no
    aparelho real; Hangar em celular em pé sem sobreposição.
23. **Novo visual, interface (5ª entrega):** fontes Oswald, Nunito e RobotoMono aparecem;
    faixas de segurança cortadas dentro dos cabeçalhos; sombras certas dentro de listas
    com rolagem; botões afundam ao tocar. Abrir todas as janelas, no PC e no celular.
24. **Novo visual, mundo:** placas legíveis e viradas para o jogador (inclusive "VK-01
    POUSO"); Terra Nova não ficou escura demais com menos neon e bloom.
25. **Novo visual, objetos:** coleiras e anéis no lugar certo em cada pet; LED e plaqueta
    da mochila; número de série da ferramenta; cada minério reconhecível à distância.
    (Os halos dos Lendários citados no passo 19 não existem mais.)
26. **Clique:** com o modo de teste ativo, clicar num minério atrás da etiqueta "Modo de
    teste" e atrás da legenda do radar deve minerar normalmente.
27. **Cena de entrada:** Play → a cena começa quando o carregamento some; a nave não
    atravessa nada, a poeira do pouso fica baixa e a câmera termina atrás do personagem.
28. **Pular:** botão no mouse e no toque, Espaço, Enter e B do controle. Depois de pular em
    cada plano: andar, minerar e abrir menus funcionam. Repetir com "Movimento reduzido".
29. **Primeiros segundos:** faixa da zona, depois "Seu primeiro turno", depois o rádio do
    ORBI, sem sobreposição.
30. **Visual e desempenho:** Lighting.Technology em "Future" ou "ShadowMap" (o Rojo não
    define); áreas bloqueadas com cerca, que some ao liberar; clicar no minério novo;
    Vulkar e Nebulon legíveis; FPS no celular com e sem "Efeitos do cenário".
31. **Mira:** com o mouse na ponta de um cristal, o contorno acende nesse cristal (não no
    de trás) e o golpe conta nele. Repetir com toque direto no minério e com R2.
32. **Relevo:** esperar o Terrain aparecer nos cinco mundos; nada flutuando ou enterrado,
    pets andando sobre as colinas, nenhum buraco na borda. Quem cair da borda renasce.
33. **Retratos 3D:** loja, mochila e revelação do ovo mostram os bichos e itens girados para
    a frente; rolar as listas sem travar em celular fraco.
34. **Celular:** botão Menu abre e fecha a gaveta; "Minerar" não cobre o pulo do Roblox,
    deitado e em pé; o boneco e o minério ficam à vista.
35. **Mochila cheia:** minerar cristal até 18/20: o medidor fica vermelho, a linha laranja
    vira para a venda e o cartão diz "Vá vender".
36. **Postos de venda:** minerar na mina central e vender no posto ao lado: o valor é 90% do
    da Estação. Com a mochila cheia, a linha laranja vai ao balcão mais perto.
37. **Veio dourado:** na missão 5, o depósito seguinte ao que você quebrar fica dourado só na
    sua tela (conferir com 2 jogadores); quebrá-lo paga 8× e apaga o dourado.
38. **Meteoro:** esperar 2,5 min; aviso de 15 s, queda, tremor curto, barra de vida igual para
    todos. Com 2 jogadores a vida é 100. Quem deu menos de 8 golpes não recebe. Ficar em cima
    da cratera na queda não pode prender o personagem na pedra.
39. **Plantas novas:** andar pelos três planetas; nada flutuando, enterrado ou bloqueando a
    passagem; minerar os nove depósitos de cada um e vender no balcão.
40. **Save antigo:** entrar com uma conta que terminou as cinco missões: a campanha continua em
    "Pedra que cai" e os contratos seguem abertos.
41. **Brainrot:** comprar a licença (Festolândia, nível 44, 400 tri) e viajar. O chão é rosa, a mina
    forma um 67 vista do alto e as cinco estátuas ficam sobre os pedestais, mexendo devagar.
    Ligar "Movimento reduzido" e "Gráficos leves": as estátuas param. FPS no celular.
42. **Equipamento Brainrot:** equipar cada ferramenta e mochila em avatar R15 e R6: em pé na mão,
    a cara voltada para a câmera, sem atravessar o corpo; o golpe não tampa o minério.
43. **Ovo Brainrot:** abrir 1 e 3 no OVNI; cartão com cinco bichos, inclusive com o celular em pé.
    Conferir o Don Sessentassete (Secreto, 1%): revelação, mochila e bônus.

44. **Lanchônia, Banhônia e Recreio:** comprar cada licença no Hangar, viajar, minerar os nove
    depósitos, vender e comprar no terminal. Conferir cor do chão, exposição e FPS no celular.
45. **Estátuas e pula-pulas:** chegar perto de uma estátua: ela pula e o balão aparece na altura da
    câmera. Subir num pula-pula: o boneco sobe e cai sem dano nem travar; testar com ping alto.
46. **Equipamento novo:** as 12 ferramentas e 12 mochilas em avatar R15 e R6, sem atravessar o corpo.
47. **Rostos dos minérios:** todos têm olhos virados para a câmera e fazem careta no golpe.
48. **Loja por mundo:** tocar nos onze planetas do topo da loja rola a lista até a faixa certa, no PC e
    com o celular deitado e em pé.
49. **Hangar com onze mundos:** nomes e carimbos legíveis; tocar no planeta leva à linha dele.
50. **Top 50, quadros:** em cada mundo, andar do pouso até a praça: três quadros acesos, pódio com a
    foto do avatar, lista rolando devagar e a sua posição embaixo. Viajar e conferir que os quadros
    aparecem no mundo novo.
51. **Top 50, lista completa:** apertar E no terminal (ou a tecla T): três abas e 50 linhas, no PC e no
    celular. Sem a API de DataStore, o rodapé avisa "só este servidor".
52. **Top 50, dados:** com a API ligada no Studio, vender, sair e voltar: o valor continua na lista e o
    DataStore usado é `GalaxyTop_Lifetime_Studio`, e não `GalaxyTop_Lifetime`.
53. **Dois jogadores no mesmo depósito:** um na frente do outro: os dois conseguem minerar.
54. **Segurar para minerar:** segurar o botão do mouse, o dedo, o R2 e o botão Minerar: o golpe se repete e
    para ao soltar, ao abrir uma janela e ao apontar para o vazio. Clicar solto continua valendo. Repetir com ping alto.
55. **Mais tempo de jogo:** o terceiro quadro mostra horas e minutos e cresce; sair e voltar mantém o valor.
56. **Pixelônia, Pijâmia e Festolândia:** comprar cada licença, viajar, minerar os nove depósitos, vender e comprar.
    Conferir relevo, cores do chão e FPS no celular.
57. **Fliperama de Pixelônia:** chegar perto da máquina: o jogo começa, o pulo do boneco faz o Miaupixel pular
    e o recorde fica até sair do servidor. Conferir se o texto da tela está nítido e se o jogo para ao se afastar.
58. **Pista de dança:** cada quadrado acende ao ser pisado; com os 25 acesos aparece "PISTA PERFEITA!".
59. **Gravidade de Pijâmia:** o pulo fica mais alto e lento só ali. Ao viajar para outro mundo, a gravidade volta ao normal; morrer mantém você em Pijâmia.
60. **Festolândia:** encostar ou clicar numa bexiga estoura; "Assoprar as velas" apaga, solta fogos e as velas acendem
    de novo. Ligar "Movimento reduzido" e "Gráficos leves" e repetir. Com 2 jogadores, cada um vê o seu.
61. **Save antigo em Brainrot:** uma conta com a licença de Brainrot da versão anterior continua entrando no planeta e
    volta à missão "Insira uma ficha".
62. **Guardião, chamada:** tocar o gongo da cratera (E, toque ou X do controle): o guardião cai, fala e a barra dele aparece sem cobrir a
    cara. Repetir no PC e no celular, deitado e em pé.
63. **Guardião, golpes:** sair do círculo, pular a onda e sair do leque a tempo; depois levar cada um de propósito: o boneco cai por 2 s e
    volta a bater. Repetir com ping alto: o aviso no chão e o golpe do servidor precisam bater.
64. **Guardião, escudo e fim:** com 60% de vida, quebrar os três geradores; vencer, ver a relíquia e comprar a licença seguinte. Deixar o tempo
    acabar uma vez: aparece a lição de +25%.
65. **Guardião com 2 ou mais jogadores:** todos na arena veem a mesma luta, a vida cresce e cada um recebe o prêmio. Sair no meio não trava a luta.
66. **Rachadura:** um depósito de cada trio fica aceso, com a placa "Dano 1,5x"; depois de três quebras ela pula para outro.
67. **Reforço:** depois do Abismo do Oeste, reforçar pelo cartão da tela e pela Mochila: os anéis dourados aparecem no cabo. Trocar de ferramenta zera.
68. **Estrelas:** abrir ovos até repetir um pet: a estrela aparece na revelação e na aba Pets.
69. **Eventos:** esperar 4 minutos e ver a faixa do primeiro evento; na Chuva de Estrelas, pegar as estrelas do chão. Para adiantar, no console do servidor:
    `require(game.ServerScriptService.Server.WorldEventService).Play("StarRain")`.
70. **Save da versão anterior:** as missões continuam no mesmo ponto; quem já tinha zerado volta para a última luta.

71. **Buraco, entrada:** com as Minas do Leste abertas, apertar E no elevador da torre torta: mapa da profundidade, força, Núcleos e "Descer".
72. **Buraco, descida:** quebrar as pedras de alguns andares; o relógio sobe a cada andar, as paredes mudam e a HUD da superfície some.
73. **Buraco, parada:** no andar 5, escolher uma carta; na parada seguinte, subir pelo botão verde: o tesouro entra e o resultado aparece.
74. **Buraco, Rochedo:** no andar 25, seguir o ponto que brilha e sair das sombras. Perder uma vez: aparece a lição de +15%.
75. **Buraco, interrupções:** morrer, sair do jogo e perder a conexão no meio de uma descida. Ao voltar, o recorde e o tesouro ganho continuam lá.
76. **Buraco com 2 ou mais jogadores:** cada um no próprio poço, sem ver nem atrapalhar o outro.
77. **Céu, constelações:** tecla C, acender a primeira estrela e conferir o poder na HUD. Renascer: a estrela continua acesa.
78. **Céu, expedições:** depois do Abismo do Oeste, mandar um pet no Passeio, sair do jogo e voltar 15 minutos depois: "Receber" está lá.
79. **Céu, diário e fundo:** cada Rochedo libera uma página. No andar 300, o cachecol aparece no personagem para os outros jogadores.
80. **Quadro "Mais fundo":** na placa ao lado do elevador e na quarta aba do Top 50.
81. **Save da versão anterior:** as missões continuam no mesmo ponto, com as novas do Buraco pelo caminho.

82. **Passeio automático:** botão TESTE, no alto. Roteiro completo em `docs/TESTE-RAPIDO-STUDIO.md`; cole o relatório na conversa.
83. **Andares 251 a 300:** com o perfil emprestado, Fila do Pão, Gelatina e Soneca se explicam sem ler nada; o porteiro fala no 300.
84. **Feijoada da Vó:** com recorde 250 ou mais, o telefone toca; entregar o pedido faz o próximo demorar 3 minutos.
85. **Desafio do dia:** botão azul na entrada do Buraco. A força mostrada é 100 mesmo com perfil forte; três tentativas; Selos e chapéu na cabeça.
86. **Desafio com 2 jogadores:** as mesmas pedras e cartas para os dois; o quadro mostra o melhor de cada um.
87. **Som:** música muda ao trocar de mundo, entrar no Buraco e lutar; Música e Efeitos se desligam separadamente em Ajustes.
88. **Save da versão anterior:** quem já tinha vencido o andar 300 continua com a campanha concluída.

## Entrega: loja premium ligada (31/12/2026)

| Verificação | Tipo | Resultado |
| --- | --- | --- |
| Os sete textos pagos batem com as regras do jogo (bônus, limite de pets, Buraco) e os IDs não se repetem (`tests/premium.spec.luau`) | Executado | PASS |
| `cenario_premium`: preços na tela, compra cancelada, 4 passes, 3 produtos, recibo repetido e produto desconhecido | Simulado (servidor real, loja do Roblox de mentira) | OK |
| `cenario_conferencia`: o Passeio automático confere os IDs da loja | Simulado | OK |
| IDs informados pelo dono, consultados no endereço público do Roblox | Executado | Os 4 passes e os 3 produtos existem, são do tipo certo e têm preço. Na primeira lista os 3 produtos eram passes; o dono os refez e tirou os errados de venda |
| Passeio automático na 2026.12.31-5: "Loja premium: 7 de 7 IDs certos", menus, mineração, Buraco e 0 erros | **Studio, pelo usuário** | OK, menos a velocidade (abaixo) |
| Compra de teste do Boost de Mineração no Studio | **Studio, pelo usuário** | OK, o boost ligou |
| Teste com duas pessoas (ver um ao outro, minerar junto, Créditos e pets separados, progresso ao voltar) | **Pelo usuário**, na 2026.12.31-5 | OK, segundo o usuário ("passou"); sem medição de velocidade informada |
| Compra de teste dos outros seis itens e compra real no jogo publicado | **Não executado** | Pendente, com o dono da conta |

**Página do jogo (arte/pagina):** ícone e três imagens feitos com os modelos reais pelo simulador e conferidos por mim em tamanho cheio e reduzido (o ícone também em 150 px).
O usuário informou que já os colocou na página e que o jogo está público (01/01/2027 UTC). Eu não acessei a página nem a conta.

**Velocidade no Studio, comparando os relatórios do usuário** (quadros por segundo). Os mapas não mudaram entre os três últimos:

| Mundo | 2026.12.30-3 | 2026.12.31-3 | 2026.12.31-4 | 2026.12.31-5 |
| --- | --- | --- | --- | --- |
| Terra Nova | 31 | 26 | 8 | 25 |
| Lanchônia | 45 | 60 | 8 | 11 |
| Banhônia | 37 | 48 | 10 | 5 |
| Brainrot | 35 | 15 | 8 | 33 |

O mesmo mundo vai de 60 a 8 sem ninguém mexer nele. Medição dos scripts por quadro no simulador, fim de jogo com três pets, em cinco mundos: de 3,9 a 7,0 ms hoje,
contra 5,1 a 7,8 ms na 2026.12.30-3, sem contar os raios (de 3 a 5 por quadro, nativos no Roblox). Os scripts não explicam a queda. O peso de desenhar o mapa não pode ser
medido no simulador. O mais provável é o computador ou o Studio ocupado na hora; no aplicativo do Roblox o mesmo computador fez cerca de 37 no começo do jogo.

## Entrega: renascer no mesmo mundo (31/12/2026)

O usuário testou a 2026.12.31-3 no Studio: a fusão funcionou, 0 erros no Output, menus, mineração e Buraco certos. Seis mundos reprovaram por lentidão,
e morrer levava de volta a Terra Nova.

| Verificação | Tipo | Resultado |
| --- | --- | --- |
| Morrer em cada um dos dez planetas volta à chegada do mesmo mundo; sem licença, a Terra Nova; viajar logo depois de renascer vale (`cenario_renascer`) | Simulado (servidor real) | OK |
| `tests/framemeter.spec.luau` e `cenario_conferencia`: a conferência separa mundo lento de Studio em segundo plano | Executado / Simulado | PASS |
| Redefinir o personagem em outro planeta e voltar nele | **Studio, pelo usuário** (2026.12.31-4) | OK |
| Passeio automático na 2026.12.31-4 | **Studio, pelo usuário** | Tudo certo menos a velocidade (abaixo) |
| Salvamento no jogo publicado: comprar um pet, sair e entrar de novo | **Jogo publicado (fechado ao público), pelo usuário** | OK, o pet continua |
| Abrir e jogar no celular | **Jogo publicado, pelo usuário** | OK; velocidade no celular não medida |
| Velocidade no computador, fora do Studio | **Jogo publicado, pelo usuário** | CPU 27 ms, GPU 23 ms, memória 1.209 MB: cerca de 37 quadros por segundo pela conta (1000 / 27), não medidos direto |

**Leitura da lentidão:** os seis mundos marcaram 15 quadros por segundo cravados, Lanchônia marcou 60 e os outros ficaram no meio, como mistura dos dois. Segundo
relatos no fórum de desenvolvedores, o Studio cai para um quarto da velocidade quando a janela perde o foco, e um quarto de 60 é 15. É a explicação mais provável, não uma certeza.

**Segundo relatório, já na 2026.12.31-4:** tudo certo menos a velocidade, de 7 a 14 quadros por segundo em todos os mundos, com a janela em foco. O segundo plano
não explica isso. Entre as duas versões nada que desenha o mundo mudou (só o painel de teste e a regra de renascer), e Lanchônia tinha feito 60. A diferença deve vir do computador ou do Studio
naquele momento; não foi medida. No simulador, três voltas pelos mundos e 12 mortes não deixam nenhum objeto a mais. Por decisão do usuário, os mapas
não foram simplificados. No aplicativo do Roblox, com o jogo publicado, o computador do usuário ficou perto de 37 quadros por segundo no começo do jogo, o que aponta para o Studio, e não para o mapa. Os outros mundos não foram medidos fora do Studio.

## Entrega: fusão de pets (31/12/2026)

| Verificação | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON, `rojo build` e `conferir_lugar` | Executado | OK |
| Suítes de regras em `tests/`: cinco repetidos por nível, sobra guardada, último nível, salvar e carregar, estrela antiga vira repetido | Executado | PASS |
| `cenario_fusao`: uma máquina em cada um dos 11 mundos, só funde de perto; pratos, painel, animação, movimento reduzido, álbum, guia e missão | Simulado (servidor real) | OK |
| `cenario_renascer`: morrer duas vezes e usar venda, OVNI, máquina, placas e guia de novo | Simulado | OK |
| Fotos das 11 máquinas, do painel em 1593×701 e 390×844, do álbum e dos três visuais | Simulado (desenho aproximado) | Revisado |
| Campanha com 40 bots antes e 40 depois | Simulado | média de 10h58 e 11h11 |
| Brilho, faíscas e giro da máquina de verdade, tecla no controle, fps | **Não executado** (sem Studio) | Pendente: "Mundos" em `TESTE-RAPIDO-STUDIO.md` |

**Dois defeitos antigos corrigidos de passagem**, achados ao reler o código e confirmados pelo `cenario_renascer`:

- Ao renascer, o Roblox apaga da `PlayerGui` tudo que está em pastas. Depois da primeira morte sumiriam os avisos das estações (vender, loja, nave), as placas dos
  minérios e os painéis dos OVNIs. Agora ficam direto na `PlayerGui`, e os sinais entre scripts ficam no jogador.
- A linha laranja do guia parava depois da primeira morte, porque a ponta dela era destruída junto com o personagem antigo.

O simulador passou a limpar a `PlayerGui` a cada nascimento, como o Roblox faz segundo relatos no fórum de desenvolvedores; falta ver no Studio.

## Entrega: três OVNIs por mundo, ovo aberto na própria nave (31/12/2026)

| Verificação | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON, `rojo build` e `conferir_lugar` | Executado | OK |
| Suítes de regras em `tests/`: 33 ovos, só pets do mundo, ovo grande nunca mais barato por raro | Executado | PASS |
| `cenario_ovnis_mundos`: os 33 OVNIs, um a um; cada um só abre o seu ovo, nada abre a 60 studs, nenhum cenário no caminho | Simulado (servidor real) | OK |
| `cenario_ovnis`: painel no ovo, tocar na tecla abre 1 ou 3, tecla cinza sem saldo, loja sem ovos, linha até o OVNI certo | Simulado | OK |
| Fotos do painel em 1593×701, 844×390 e 390×844 | Simulado (desenho aproximado) | Revisado |
| Campanha com 20 bots antes e depois | Simulado | 11h01 e 10h59 no bot do meio |
| Teclas E e F, X e Y no controle, toque no painel, fps com 33 naves | **Não executado** (sem Studio) | Pendente: "Mundos" em `TESTE-RAPIDO-STUDIO.md` |

Corrigido de passagem: o OVNI médio de Terra Nova, o mais antigo, não tinha ovo no feixe de luz.

## Entrega: OVNI de pets em cada mundo e tela limpa (31/12/2026)

| Verificação | Tipo | Resultado |
| --- | --- | --- |
| Compilação, lint, `check_blocks`, JSON, `rojo build`, `conferir_lugar` e `check_mining_sight` | Executado | OK |
| Suítes de regras em `tests/` e simulação da economia | Executado / Simulado | PASS |
| Cenários do simulador, com o novo `cenario_ovnis` | Simulado | OK |
| Ovo abre ao lado do OVNI dos 11 mundos e é recusado a 60 studs | Simulado (servidor real) | OK |
| Painéis fixos: 7,4% de uma janela de 1593×701, sem sobreposição, quatro teclas | Simulado | OK |
| Fotos da HUD em 1593×701, 1920×1080, 844×390 e 390×844, e dos 11 OVNIs | Simulado (desenho aproximado) | Revisado |
| Campanha com 20 bots antes e depois | Simulado | 11h09 e 11h01 no bot do meio |
| Chat no canto de baixo, Tab para a lista de jogadores, rolagem da loja até os ovos do mundo, fps com os OVNIs | **Não executado** (sem Studio) | Pendente: "Tela" em `TESTE-RAPIDO-STUDIO.md` |

Corrigido de passagem: as placas dos postos de venda diziam "PAGA 90%", mas a regra paga 95% desde uma entrega anterior.

## Terceiro teste no Studio: 25 de 25 (30/12/2026)

O usuário rodou o passeio automático na versão `2026.12.30-3`, numa janela de 1593×701. **Este é um teste
de verdade, no Studio**, e não no simulador.

| Medida | Resultado |
| --- | --- |
| Itens certos | **25 de 25**, sem erro no Output do cliente nem do servidor |
| Mineração, nove menus, descida ao andar 231 e volta | Funcionaram |
| Quadros por segundo | Terra Nova 31, Vulkar 48, Cryon 45, Nebulon 38, Lanchônia 45, Banhônia 37, Recreio 42, Pixelônia 39, Pijâmia 39, Festolândia 39, Brainrot 35 |
| Pior quadro em Terra Nova | 38 ms, com 54 minérios à vista |
| Sons | 3 carregados, nenhum áudio próprio (as músicas dependem de IDs do usuário) |
| Salvamento | Só em memória (Studio sem acesso à API): **gravar e ler de verdade ainda não foi testado** |

Depois o usuário jogou 32 minutos sem sair de Terra Nova, aprovou o ritmo e disse duas coisas: a tela está
poluída e faltam OVNIs de pets nos outros mundos. A entrega seguinte responde às duas.

## Segundo teste no Studio: o arquivo pronto abria com o mapa empilhado (30/12/2026)

O usuário abriu o `GalaxyMiningSimulator.rbxlx` da versão `2026.12.30-2` e rodou o passeio automático:
13 de 25 itens certos. A cena de entrada terminou sem erro, e os nove menus, os sons e o Buraco
funcionaram. O mapa, não: o personagem nascia em cima de uma bola de terreno e caía ao andar.
Pelo Rojo, com os mesmos arquivos, o usuário confirmou que o mapa aparece certo.

| O que apareceu | Causa | Correção |
| --- | --- | --- |
| Mapa inteiro num ponto só; mineração "bloqueada por um obstáculo"; "personagem sem piso" | O projeto descrevia as 9.568 peças só com Position e Orientation. O Roblox não lê esses dois campos ao abrir um arquivo (na API, `CanLoad = false`); o Rojo ao vivo escreve direto na propriedade e funciona | Cada peça ganha também o CFrame, calculado por `tools/fechar_cenario.py` |
| "Ponto de chegada não encontrado" nos dez planetas | O personagem caiu em Terra Nova e morreu; os dez pedidos seguintes foram feitos sem personagem | Mesma causa. O relatório agora espera renascer e diz quando houve queda |
| Ícone em branco no marcador de missão | Letreiros criados por script usam a ordem "Global", em que o fundo cobre o desenho | Ordem "Sibling" em 21 letreiros e nas 340 placas do mapa; o lint passa a exigir |
| Avisos sobre `ChatServiceRunner`, `ChatScript`, `BubbleChat` | O arquivo não dizia a versão do chat e o Roblox usou a antiga | O projeto pede o chat atual, as sombras e os materiais que um lugar novo do Studio já traz; a auditoria ignora scripts do Roblox |

Todo `.rbxlx` gerado antes da versão `2026.12.30-3` tem esse defeito e deve ser descartado. O simulador
não pegava porque lia Position e Orientation. Agora ele os ignora, como o Studio, e o
`tools/conferir_lugar.py` compara cada propriedade do arquivo com a lista oficial da API: reprova o
arquivo antigo e aprova o novo. Conferido por cálculo: chão firme no nascimento e na chegada dos 11
mundos. O arquivo novo **ainda não foi aberto no Studio**.

## Primeiro teste no Studio: a cena de entrada travava (30/12/2026)

O usuário abriu o próprio lugar salvo (`fe.rbxl`), sincronizou a versão `2026.12.30-1` pelo Rojo
e apertou Play. A cortina da cena de entrada fechou e não abriu mais; "Pular" não respondia.

| O que apareceu | Causa | Correção |
| --- | --- | --- |
| `GetPivot is not a valid member of Folder "…Hangar.OrionScout"` (Cutscene:294) e tela travada | O lugar guardava uma nave de versão antiga (Folder) ao lado da nova (Model). A cena pegou a antiga e parou antes de ligar "Pular" e a vigia | A cena procura a nave que tem casco; "Pular" e a vigia ligam antes de qualquer montagem, e uma falha no meio mostra o erro e devolve o jogo na hora |
| Peças antigas misturadas ao mapa | O Rojo guarda o que encontra a mais, a não ser que o projeto diga o contrário. Empilhando as 15 versões do `main` que ainda compilam, sobram até 1.807 objetos | `$ignoreUnknownInstances: false` em todo o cenário (`tools/fechar_cenario.py`): conectar o Rojo remove as sobras. A auditoria avisa se ainda houver |
| Dois céus no Lighting | O modelo "Baseplate" do Studio traz céu e efeitos próprios | Durante o jogo só valem os do projeto |
| Chão muito escuro no editor: brilho mediano 27 de 255 | Terra Nova usava cerca de metade da luz ambiente dos outros mundos | Luz ambiente no nível dos outros mundos. **Conferir no Play**: o simulador desenha mais claro que o Roblox |
| `Script fora do projeto Rojo: …PlayerModule, Animate, Health, RbxCharacterSounds` | São do próprio Roblox | A auditoria ignora |
| `rbxassetid://203785492 … Asset type does not match` | Não está no projeto nem em nenhum objeto que a auditoria lê | Nada a corrigir no jogo |
| `DataStore falhou no Studio` | Lugar ainda não publicado | Esperado: o progresso fica só na memória |

O simulador não pegou esse erro porque aceitava qualquer método em qualquer classe e porque sempre
partia de um lugar limpo. Agora ele só aceita os métodos que a classe tem no Roblox, e dois cenários
novos cobrem o caso: `cenario_sobras` (lugar com peças antigas) e `cenario_tropeco` (a cena quebra
no meio). Os dois reprovam a versão anterior. A correção **ainda não foi vista no Studio**.

## Entrega: o fim do Buraco, desafio do dia, som e medição (30/12/2026)

| Verificação | Como | Resultado |
| --- | --- | --- |
| Regras dos andares novos, da feijoada, do desafio, dos Selos e da migração do save | `tests/pit.spec.luau`, `progression`, `inventory` executados | Passou |
| Desafio não dá Núcleos, Créditos, recorde nem força | `tests/pit.spec.luau` e simulador, `cenario_desafio` | Passou |
| Mesma descida e mesma força para dois jogadores com progresso diferente | simulador, `cenario_desafio` | Passou |
| Ranking do dia separado por data | `tests/datastore.spec.luau` executado | Passou |
| Fila, Gelatina, Soneca, bilhetes, telefone, entrega, porteiro e andar 300 | simulador, `cenario_fundo` | Passou |
| Melodias: tamanho dos compassos, uma por lugar, melodia e acordes no mesmo tom | `tests/music.spec.luau` executado | Passou |
| Contagens dentro dos limites do Roblox | simulador (registra cada envio) | Passou |
| Dica "Mais força agora" no fim da descida | `tests/pit.spec.luau` e simulador, `cenario_buraco` | Passou |
| Passeio automático do botão TESTE | simulador, `cenario_conferencia` | 25 de 25 itens |
| Campanha inteira com 100 bots | `tools/simular_bots.py` | `docs/RELATORIO-BOTS.md` |
| Como a música soa | ouvido humano | **Não conferido** |
| Gráficos do Creator Hub | jogo publicado | **Não conferido** |
| Execução no Roblox Studio | passos 82 a 88 | **Não executado** |

## Entrega: Buraco Sem Fundo (29/12/2026)

"Simulador" é o Roblox imitado em `tools/simulador`, com os scripts reais do jogo. Não é o Studio.

| Verificação | Como | Resultado |
| --- | --- | --- |
| Andares, cartas, paradas, Rochedo, lição, tesouro, constelações, expedições, salvamento v6 e missões da versão 5 | `tests/pit.spec.luau` executado | Passou |
| Licenças pedem o andar; entrada no mapa dos onze mundos | `tests/progression.spec.luau` e `tests/planets.spec.luau` executados | Passou |
| Portões, dois jogadores ao mesmo tempo, pedra do outro, cartas inválidas, tempo esgotado, renascer e sair no meio | simulador, `cenario_buraco` | Passou |
| Acender estrela, mandar e receber pet, diário e cachecol pela janela | simulador, `cenario_buraco` | Passou |
| Pedras do servidor e pedras na tela iguais a cada golpe | simulador, `cenario_buraco` | Passou, depois de corrigir um defeito (abaixo) |
| Guia aponta para o Buraco quando falta só o andar; quatro quadros do Top 50; vencer o guardião sem o andar não abre a licença | simulador, `cenario_planetas`, `cenario_ranking` e `cenario_guardiao` | Passou |
| Aparência da descida, do Rochedo, das janelas, da placa e do cachecol | imagens do simulador (PC, celular deitado e em pé) | Conferido na imagem |
| Economia | `tools/simulate_economy.py` | última compra às 10h52 (hipótese) |
| Campanha inteira com 100 bots | `tools/simular_bots.py` | `docs/RELATORIO-BOTS.md` |
| Execução no Roblox Studio | passos 71 a 81 | **Não executado** |

Defeito encontrado e corrigido nesta entrega: ao vencer um andar, o aviso de "pedra quebrada" podia chegar depois das pedras do andar seguinte e
apagar da tela uma pedra que ainda existia no servidor. O relógio corria com uma pedra invisível. O aviso agora diz de que andar é, e o
cenário falha com o código antigo.

## Entrega: guardiões da galáxia (29/12/2026)

"Simulador" é o Roblox imitado em `tools/simulador`, com os scripts reais do jogo. Não é o Studio.

| Verificação | Como | Resultado |
| --- | --- | --- |
| Luta (golpes, desvio, escudo, prêmio, lição), relíquias, reforço, estrelas, eventos, salvamento | `tests/guardian.spec.luau` executado | Passou |
| Missões na ordem nova e migração do save das versões 1 a 4 | `tests/progression.spec.luau` e `tests/planets.spec.luau` executados | Passou |
| Toda ferramenta é melhor que a anterior no reforço máximo | `tests/balance.spec.luau` executado | Passou |
| Rachadura, gongo, luta inteira, relíquia e licença | simulador, `cenario_guardiao` | Passou |
| Chuva de Estrelas do começo ao fim e Turbo Coletivo | simulador, `cenario_chuva` | Passou |
| Reforço pelo cartão e pela Mochila, anéis no cabo, troca de ferramenta | simulador, `cenario_reforco` | Passou |
| Guia aponta para o gongo, a rachadura e a nave na hora certa; minerar e vender nos dez planetas | simulador, `cenario_planetas` | Passou |
| Aparência dos onze guardiões, avisos no chão, barra, Relíquias, Mochila e Hangar | imagens do simulador (PC, celular deitado e em pé) | Conferido na imagem |
| Campanha inteira com 100 bots | `tools/simular_bots.py` | `docs/RELATORIO-BOTS.md` |
| Luta com 2 ou mais jogadores | bots no mesmo servidor | Só em simulação |
| Execução no Roblox Studio | passos 62 a 70 | **Não executado** |

## Entrega: três mundos novos e mudanças pedidas (29/12/2026)

| Verificação | Como | Resultado |
| --- | --- | --- |
| Regras (licenças, ovos, equipamento, 20 missões, teto, XP em dobro, migração do save) | `tests/*.spec.luau` executados | Passou |
| Economia | `tools/simulate_economy.py` | 27 a 28 min por planeta novo; última compra às 4h58 (hipótese) |
| Linha de visão dos depósitos | `tools/check_mining_sight.py` | Passou |
| Segurar para minerar | simulador, `cenario_mira` | Passou |
| Minerar os nove depósitos e vender em cada um dos dez planetas | simulador, `cenario_planetas` | Passou |
| Fliperama, pista, gravidade, bexigas e velas; nada disso paga | simulador, `cenario_brinquedos` | Passou |
| Três quadros nos onze mundos, com "Mais tempo de jogo" | simulador, `cenario_ranking` | Passou |
| "Mais ricos" com fortunas acima do limite do OrderedDataStore | `tests/datastore.spec.luau` executado | Passou |
| Mundos, bichos, equipamento, loja, mochila e hangar | imagens do simulador (PC, celular deitado e em pé) | Conferido na imagem |
| Campanha inteira com 100 bots | `tools/simular_bots.py` | `docs/RELATORIO-BOTS.md` |
| Execução no Roblox Studio | passos 54 a 61 | **Não executado** |

## Entrega: Top 50 global e 100 bots (28/12/2026)

| Verificação | Como | Resultado |
| --- | --- | --- |
| Ordem, corte em 50, falha de gravação, separação do Studio | `tests/datastore.spec.luau` executado | Passou |
| Cronômetro (para ao zerar, é salvo, perfil antigo não concorre) | `tests/progression.spec.luau` executado | Passou |
| Quadros, prompt e valor ao vivo nos oito mundos; janela com três abas e 50 linhas | simulador, `cenario_ranking` | Passou |
| Depósitos continuam visíveis com a praça no mapa | `tools/build_planets.py` (720 de 720 posições em cada planeta) | Passou |
| Aparência das oito praças e da janela | imagens do simulador | Conferido na imagem |
| Campanha inteira com 100 bots | `tools/simular_bots.py` | `docs/RELATORIO-BOTS.md` |
| Execução no Roblox Studio | passos 50 a 53 | **Não executado** |

## Entrega: Lanchônia, Banhônia e Recreio (28/12/2026)

| Verificação | Como | Resultado |
| --- | --- | --- |
| Regras (licenças, ovos, equipamento, missões 13 a 17, teto, salvamento) | `tests/*.spec.luau` executados | Passou |
| Economia | `tools/simulate_economy.py` | 30 a 33 min por planeta novo; última compra às 3h43 (hipótese) |
| Linha de visão dos depósitos | `tools/check_mining_sight.py` | Passou |
| Minerar os nove depósitos e vender em cada um dos sete planetas | simulador, `cenario_planetas` | Passou |
| Pets, equipamento, mundos, rostos, estátuas, loja, mochila e hangar | imagens do simulador (PC, celular deitado e em pé) | Conferido na imagem |
| Execução no Roblox Studio | passos 41 a 49 | **Não executado** |

O simulador tinha um defeito próprio, corrigido: cada teleporte do boneco dobrava um erro de
arredondamento e, depois de dezenas deles, a cabeça se afastava do corpo.

## Entrega: planeta Brainrot (28/12/2026)

Os números desta seção são os da entrega anterior; os atuais estão em `docs/BALANCEAMENTO.md`.

| Verificação | Como | Resultado |
| --- | --- | --- |
| Regras (licença, ovo, Picareta 67, missões 13 e 14, teto de bônus) | `tests/*.spec.luau` executados | Passou |
| Economia | `tools/simulate_economy.py` | Brainrot dura 35,3 min; última compra aos 2h18 (hipótese) |
| Minerar os nove depósitos e vender em cada planeta | simulador, `cenario_planetas` | Passou |
| Modelos, planeta, loja, mochila e hangar | imagens do simulador, PC e celular | Conferido na imagem |
| Execução no Roblox Studio | passos 41 a 43 | **Não executado** |
