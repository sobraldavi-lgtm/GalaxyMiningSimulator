# Monetização — configuração dos Game Passes e Developer Products

Todos os IDs ficam em **um único arquivo**: `src/shared/Monetization.luau`.
Hoje todos estão com `Id = 0`. Com `Id = 0` o item aparece na Loja Premium como
**"Em breve / INDISPONÍVEL"** e nenhuma compra é aberta. Nenhum ID foi inventado.

Os preços **não** ficam no código: a Loja Premium consulta o preço real no
`MarketplaceService` e mostra "R$ N". Se a consulta falhar, mostra "Preço indisponível".

## Tabela dos produtos

### Game Passes (permanentes)

| Chave (`Key`) | Nome no jogo | Benefício exato | Onde é aplicado |
| --- | --- | --- | --- |
| `VIP` | VIP Orion | +10% de Créditos em todas as vendas; etiqueta "★ VIP" dourada sobre o personagem | `InventoryModel:GetSaleMultiplier`, `Premium.server.luau` |
| `PetSlots` | Espaços de Pet +2 | +2 espaços para equipar pets. O teto de bônus de pets (+500%) continua valendo | `InventoryModel:GetPetSlots` |
| `BigBackpack` | Mochila Dimensional | +50% de capacidade em qualquer mochila | `InventoryModel:CapacityFactor` |
| `NebulaTrail` | Rastro Nebuloso | Só cosmético: rastro de nebulosa no personagem; pode ser desligado em Ajustes | `Premium.server.luau` |

### Developer Products (repetíveis)

| Chave (`Key`) | Nome no jogo | Entrega exata |
| --- | --- | --- |
| `FragmentPack` | Pacote de Fragmentos | +5 Fragmentos Estelares (só compram melhorias permanentes; não compram ovos) |
| `MiningBoost` | Boost de Mineração | Poder de mineração ×2 por 15 minutos |
| `CoinBoost` | Boost de Créditos | Créditos de vendas ×2 por 15 minutos (inclui venda automática; não afeta prêmio diário nem missões) |

**Duração dos boosts:** o tempo **só corre enquanto o jogador está no jogo** e pausa ao
sair; o tempo restante é salvo com o progresso. Comprar de novo soma 15 minutos, até
4 horas acumuladas (`MaxBoostSeconds`). Isso é mostrado no cartão do produto e no HUD.

### Ajustes feitos na seleção sugerida

- **Pacote de moedas foi trocado por Pacote de Fragmentos.** Créditos compram ovos
  aleatórios, e a regra do projeto é não vender por Robux a moeda que compra itens
  aleatórios. Fragmentos só compram as melhorias determinísticas da Loja de Fragmentos.
- **Não há pets pagos** nem ovos pagos. Se quiser vender um pet no futuro, ele deve
  ser um pet específico e garantido (sem sorteio).
- O Boost de Mineração não vale dentro do Buraco Sem Fundo: recorde de andar não se compra. Núcleos também não são vendidos.
- O desafio do dia usa a mesma força para todos: nenhum passe, boost ou melhoria muda o resultado. Selos, chapéus e tentativas extras não são vendidos.
- Os boosts e o VIP aceleram ganhos de Créditos obtidos jogando; não vendem Créditos.
  Por isso também ajudam no Top 50 (Mais ricos). Hoje o ranking não dá
  prêmio; se um dia der, separe quem usou boost.
  Se preferir uma postura ainda mais conservadora, deixe `CoinBoost` com `Id = 0`.

## Passo a passo (exige a sua conta — não foi feito por mim)

1. Publique o lugar: no Studio, **File > Publish to Roblox** (crie a experiência).
2. No **Creator Hub** (create.roblox.com) > **Creations** > sua experiência > **Monetization**:
   - **Passes** > *Create a Pass*: crie os 4 passes da tabela (nome, descrição e
     imagem). Depois abra cada passe > **Sales** > ative *Item for Sale* e defina o preço.
   - **Developer Products** > *Create a Developer Product*: crie os 3 produtos e defina o preço.
3. Copie o **ID** de cada item (aparece na página do item / no menu "Copy Asset ID").
4. Abra `src/shared/Monetization.luau` e troque `Id = 0` pelo número, por exemplo:

   ```lua
   Key = "VIP", Id = 0,            -- antes
   Key = "VIP", Id = 123456789,    -- depois (use o SEU ID real)
   ```

   | Item | Linha a editar em `src/shared/Monetization.luau` |
   | --- | --- |
   | VIP Orion | `Key = "VIP", Id = 0` |
   | Espaços de Pet +2 | `Key = "PetSlots", Id = 0` |
   | Mochila Dimensional | `Key = "BigBackpack", Id = 0` |
   | Rastro Nebuloso | `Key = "NebulaTrail", Id = 0` |
   | Pacote de Fragmentos | `Key = "FragmentPack", Id = 0` |
   | Boost de Mineração | `Key = "MiningBoost", Id = 0` |
   | Boost de Créditos | `Key = "CoinBoost", Id = 0` |

5. Rode `rojo build` (ou sincronize com `rojo serve`) e publique de novo.
6. **Game Settings > Security**: ative *Enable Studio Access to API Services* para testar
   salvamento e recibos no Studio. No Studio, as compras abrem uma janela de **compra de
   teste** (não cobra Robux); confirme esse aviso na janela antes de clicar.

## Como as compras são tratadas (resumo técnico)

- **Developer Products** são concedidos **somente** em `MarketplaceService.ProcessReceipt`
  (`src/server/MonetizationService.luau`). Fechar a janela de compra no cliente nunca
  concede nada; o cliente só mostra "Aguardando confirmação do servidor…".
- **Idempotência:** o `PurchaseId` é gravado no mesmo perfil do jogador que a
  recompensa. Só respondemos `PurchaseGranted` depois que esse perfil foi salvo. Em
  qualquer falha (jogador fora do servidor, perfil não carregado, falha de gravação)
  respondemos `NotProcessedYet`, e o Roblox entrega o recibo de novo mais tarde. Um
  recibo já registrado nunca é concedido duas vezes. O histórico guarda os 200 mais
  recentes.
- **Passes:** a posse é verificada no servidor com `UserOwnsGamePassAsync` a cada
  entrada (com novas tentativas se a API falhar) e ativada na hora pelo evento de
  servidor `PromptGamePassPurchaseFinished`. A posse não é salva no DataStore; é
  sempre consultada no Roblox.

## Pendências que dependem da sua conta

- Criar os 4 passes e 3 produtos e preencher os IDs.
- Definir os preços em Robux (a interface lê o preço do Roblox).
- Testar uma compra de teste de cada item no Studio e uma compra real no jogo
  publicado (servidor ao vivo), observando o Output do servidor.
