# Relatório de testes — versão 2026.12.15 (2ª entrega)

**Importante:** este trabalho foi feito num ambiente Linux sem Roblox Studio.
**Nada foi executado no Roblox Studio nem num servidor publicado.** Abaixo, cada item
diz exatamente como foi verificado.

Legenda: **Executado** = código rodado de verdade (Luau CLI / Rojo) · **Simulado** =
código real do servidor rodado com APIs falsas do Roblox · **Revisão** = só leitura
do código · **Pendente** = precisa ser feito por você no Studio/servidor publicado.

## Erros do seu Output: causas e correções

| Erro | Causa encontrada | Correção |
| --- | --- | --- |
| `InventoryService:128: attempt to call a nil value` (em `publish`, chamado por `load` e `handleAction`) | O Studio estava rodando uma **cópia antiga** do script (commit `72b754c`, 08/11). As linhas batem exatamente: ali `publish` (linha 98) chamava `today()` na linha 128, mas `local function today()` só era declarada na linha 135, então dentro de `publish` o nome era uma global `nil`. | Já corrigido no código desde `48d7812` (`today()` declarado antes de `publish`). Para não se repetir: o servidor agora escreve `[Galaxy] Versão 2026.12.15` no Output e a versão aparece em Ajustes; `tools/lint_luau.py` e `luau-analyze` acusam local usado antes da declaração. **Abra o `.rbxlx` novo** (ou rode `rojo serve` desta pasta). |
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

0. **Versão certa:** o Output do servidor deve mostrar `[Galaxy] Versão 2026.12.15`.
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
6. **Pets:** OVNI → Ovo Estelar → Lumini equipada; chegar ao nível 4 e equipar 2 pets;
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
