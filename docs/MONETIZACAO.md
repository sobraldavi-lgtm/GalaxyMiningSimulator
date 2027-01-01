# Monetização — configuração dos Game Passes e Developer Products

Todos os IDs ficam em **um único arquivo**: `src/shared/Monetization.luau`.
Os quatro passes estão preenchidos com os números que o dono criou no Creator Hub, conferidos no Roblox. Os três produtos
estão com `Id = 0`: foram criados como passes por engano e precisam ser refeitos em **Developer Products**. Com `Id = 0` o item
aparece na Loja premium como **"Em breve"** e nenhuma compra é aberta: serve para tirar um item da loja.

**Conferência:** no Studio, **TESTE > Passeio automático** pergunta ao Roblox por cada ID e mostra "Loja premium: 4 de 4 IDs certos" (7 de 7 quando os produtos entrarem) com os preços.
Ela acusa passe criado no lugar de produto, IDs trocados e item sem preço.

Os preços **não** ficam no código: a Loja Premium consulta o preço real no
`MarketplaceService` e mostra "N Robux" (por extenso, porque no Brasil "R$" quer dizer reais). Se a consulta falhar, mostra "Preço indisponível".

## Tabela dos produtos

### Game Passes (permanentes)

| Chave (`Key`) | Nome no jogo | Benefício exato | Onde é aplicado |
| --- | --- | --- | --- |
| `VIP` | VIP Orion | +10% de Créditos nas vendas, somado aos outros bônus; etiqueta "★ VIP" dourada sobre o personagem | `InventoryModel:GetSaleMultiplier`, `Premium.server.luau` |
| `PetSlots` | Espaços de Pet +2 | +2 espaços para equipar pets. O teto de bônus de pets (+230.000%) continua valendo: no fim do jogo, três pets de Galáxia já chegam perto dele | `InventoryModel:GetPetSlots` |
| `BigBackpack` | Mochila Dimensional | +50% de capacidade em qualquer mochila, somado aos outros bônus | `InventoryModel:CapacityFactor` |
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

## Textos, imagens e preços sugeridos

Imagens prontas em `arte/loja/` (512×512, feitas para este jogo; `gerar.cjs` refaz). Os preços são só sugestão: quem decide é o dono da conta,
e o jogo mostra o preço que estiver no Roblox.

| Imagem | Nome | Descrição para colar | Sugestão |
| --- | --- | --- | --- |
| `1-vip-orion.png` | VIP Orion | +10% de Créditos nas vendas, somado aos seus outros bônus, e etiqueta VIP dourada sobre o personagem. | 199 |
| `2-espacos-de-pet.png` | Espaços de Pet +2 | +2 espaços para equipar pets ao mesmo tempo. O bônus somado dos pets continua limitado a +230.000%. | 149 |
| `3-mochila-dimensional.png` | Mochila Dimensional | +50% de capacidade em qualquer mochila equipada, somado aos seus outros bônus. | 99 |
| `4-rastro-nebuloso.png` | Rastro Nebuloso | Só visual: um rastro de nebulosa atrás do personagem. Pode ser desligado em Ajustes. | 49 |
| `5-pacote-de-fragmentos.png` | Pacote de Fragmentos | +5 Fragmentos Estelares na hora, para as melhorias da aba Fragmentos. Não compram ovos. | 49 |
| `6-boost-de-mineracao.png` | Boost de Mineração | Poder de mineração x2 por 15 minutos. Não vale no Buraco. O tempo só corre com você no jogo. | 25 |
| `7-boost-de-creditos.png` | Boost de Créditos | Créditos de venda x2 por 15 minutos. Não vale para missões e prêmios. O tempo só corre com você no jogo. | 25 |

## Passo a passo (exige a sua conta — não foi feito por mim)

1. Publique o lugar: no Studio, **File > Publish to Roblox** (crie a experiência).
2. No **Creator Hub** (create.roblox.com) > **Creations** > sua experiência > **Monetization**:
   - **Passes** > *Create pass*: crie os 4 passes da tabela (nome, descrição e
     imagem). Depois abra cada passe > **Sales** > ative *Item for Sale* e defina o preço.
   - **Developer Products** > *Create developer product*: crie os 3 produtos e defina o preço.
3. Copie o **ID** de cada item (aparece na página do item / no menu "Copy Asset ID").
4. Ponha o número em `Id`, em `src/shared/Monetization.luau`. Estado atual:

   | Item | Chave | ID informado |
   | --- | --- | --- |
   | VIP Orion | `VIP` | 2136019577 |
   | Espaços de Pet +2 | `PetSlots` | 2135895816 |
   | Mochila Dimensional | `BigBackpack` | 2136065246 |
   | Rastro Nebuloso | `NebulaTrail` | 2136167176 |
   | Pacote de Fragmentos | `FragmentPack` | falta criar como Developer Product |
   | Boost de Mineração | `MiningBoost` | falta criar como Developer Product |
   | Boost de Créditos | `CoinBoost` | falta criar como Developer Product |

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

- Criar os 3 produtos em **Monetization > Developer Products** e informar os IDs.
- Tirar de venda os 3 passes criados por engano (Pacote de fragmentos, Boost de mineracao Intergaláctico e 2x Créditos - 15 minutos): quem comprar não recebe nada.
- Ajustar os preços em Robux quando quiser (a interface lê o preço do Roblox).
- Testar uma compra de teste de cada item no Studio e uma compra real no jogo
  publicado (servidor ao vivo), observando o Output do servidor.
