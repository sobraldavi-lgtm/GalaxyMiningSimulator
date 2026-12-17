# Expansão dos planetas — contrato de desenvolvimento

Expansão pedida pelo usuário (16/12/2026): 3 planetas novos do GDD (**Vulkar**,
**Cryon**, **Nebulon**), cada um com 3 minérios, 3 ferramentas, 3 mochilas, 3 pets e
1 ovo. Este documento é a fonte única de nomes, coordenadas e responsabilidades:
os dados já estão em `src/shared/MiningConfig.luau` (seções `Ores`, `Upgrades`
Tool20–28, `Backpacks` Dust21–29, `Pets`, `Eggs`, `Zones` Vulkar/Cryon/Nebulon,
`Planets`, `TravelCooldown`) e em `src/client/ArtStyle.luau`.

## Regras do jogo

- Cada planeta é uma **área** (`Config.Zones`, campo `Planet`) liberada no Hangar com a
  mesma validação de `UnlockZone`: nível, Créditos e área anterior
  (Vulkar ← Abismo do Oeste, Cryon ← Vulkar, Nebulon ← Cryon). `NoWalls = true`:
  sem paredes; quem estiver na ilha sem licença volta para Terra Nova (`Exit`).
- **Viagem:** ação `Travel` com o id do planeta. O servidor valida licença, vida,
  personagem e intervalo (`Config.TravelCooldown`) e teleporta para a `ArrivalPad` do
  planeta (Terra Nova: `TerraNova.Hangar.LandingPad`). Define o atributo do jogador
  `CurrentPlanet` (`"TerraNova"`, `"Vulkar"`, `"Cryon"`, `"Nebulon"`), também ao renascer
  (renasce em Terra Nova → `"TerraNova"`).
- Minérios de planeta só podem ser minerados com o planeta liberado (mesma regra de
  `CanMine` das áreas).
- Vender: o terminal de venda de cada planeta funciona como a Estação de Venda.
  Comprar ferramentas e mochilas: o terminal de loja de cada planeta funciona como a
  Loja Orion. Ovos: só no OVNI de Terra Nova; ovos com `Zone` exigem a área liberada.
- Pets: bônus somados limitados a `PetSlots.BonusCap` (agora +500%). Raridade nova:
  `Lendário`.
- Tudo é validado no servidor; o cliente só pede e apresenta.

## Planetas no mundo

`Workspace.Planets` (Folder) → `<Id>` (Model) para Vulkar, Cryon e Nebulon.
Origem `O = (Origin[1], 0, Origin[2])` de `Config.Planets` (Vulkar X=2400, Cryon
X=4800, Nebulon X=7200; Z=0). Coordenadas abaixo são **relativas à origem**.
Chão caminhável com topo em **y = 0,5** (como Terra Nova); ilha de raio 160.

Filhos obrigatórios de cada planeta (nomes exatos, usados pelo servidor e cliente):

| Nome | Tipo | Posição relativa | Uso |
| --- | --- | --- | --- |
| `Ground` | Model | disco raio 160 | chão |
| `ArrivalPad` | Part 18×1,2×18 | (0, 0,6, 70) | chegada da viagem (teleporte para cima dela) |
| `ShipTerminal` | Part | (0, 3, 92) | prompt `OpenHangar` (abre o Hangar/mapa da galáxia) |
| `SaleStation` | Model com `Counter` (Part) | Counter em (60, 2,5, 40) | prompt `SellMinerals` |
| `ShopTerminal` | Part | (-60, 3, 40) | prompt `OpenShop` |
| `MiningPlatform` | Part | centro (0, 0,7, -58), 80×0,4×44, topo y=0,9 | piso da mina |
| `OreDeposits` | Folder → `<OreId>` (Folder) → `Base0..2`, `Sample0..2` (Parts), `Name` (Part invisível com BillboardGui) | colunas x = -24, 0, 24 (1º, 2º, 3º minério da área); linhas z = -46, -58, -70 (índices 0, 1, 2); Base 7×3×6 em y=2,4; Sample 2,5×5×2,5 em y=5 | mesma convenção de `TerraNova.OreDeposits` |
| `Signs` | Model | perto dos terminais | placas legíveis |
| `Art` | Model (`$path` → `planet-<id>-art.project.json`) | resto da ilha | cenário decorativo |

**Áreas reservadas** (o cenário decorativo não pode ocupar; nada sólido ali):
retângulo da mina x∈[-45, 45], z∈[-95, -25]; círculo r=26 em (0, 80); círculos
r=18 em (60, 40) e (-60, 40); caminhos de 12 studs de largura de (0, 70) até
(0, -25), e de (0, 70) até (60, 40) e até (-60, 40). Peças decorativas fora disso;
além do raio 165 só decoração sem colisão (horizonte).

Os prompts dos terminais são criados pelo servidor (não no mapa).

## Ações e atributos

- `InventoryState:FireServer("Travel", planetId)` — viagem.
- `InventoryState:FireServer("UnlockZone", "Vulkar")` — licença (já existe).
- Atributo `Player.CurrentPlanet` (string), `Player.UnlockedZones` (já existe).
- Snapshot: `Zones` já traz as áreas liberadas (inclui planetas).

## Estilo de arte (`ArtStyle.luau`, já preenchido)

- Kits de minério (`ArtStyle.Ore[id].Kit`): `ember`, `magma`, `flame`, `frost`,
  `icicle`, `aurora`, `prism`, `void`, `star`. Ícones: `ember`, `magma`, `flame`,
  `frost`, `icicle`, `aurora`, `prism`, `void`, `starOre`.
- Formatos de pet (`Look`): `salamander`, `golem`, `phoenix`, `penguin`, `yeti`, `fox`,
  `prism`, `wisp`, `whale`; ícones `petSalamander` … `petWhale` (`ArtStyle.PetIcon`).
- Planetas: ícones `planetTerra`, `planetVulkar`, `planetCryon`, `planetNebulon`.
- Ferramentas e mochilas de planeta têm `Planet` (tema visual: Vulkar = fogo/lava,
  Cryon = gelo/geada, Nebulon = prisma/vazio).
- Direção visual: "Holograma Orbital" (azul profundo, roxo, ciano; neon só como
  destaque). Vulkar: basalto escuro, fendas de lava laranja. Cryon: gelo azul-claro,
  neve, aurora verde. Nebulon: cristais prismáticos rosa/violeta, vazio escuro, estrelas.
- Só recursos internos (`rbxasset://`) e peças/Frames; **nenhum** `rbxassetid` externo.
- Desempenho em celular: peças decorativas `Anchored`, `CanQuery = false`,
  `CanTouch = false`, `CastShadow = false` quando possível; respeitar
  `GalaxyLowGraphics` e `GalaxyReduceMotion` (atributos do `PlayerGui`).

## Responsáveis por arquivo (cada agente só edita os seus)

| Agente | Arquivos |
| --- | --- |
| D1 Servidor | `src/server/InventoryModel.luau`, `InventoryService.luau`, `Mining.server.luau`, `Zones.server.luau`, `tests/*.spec.luau` (exceto `balance.spec.luau`), `tests/support/*`, `.github/workflows/verificacao.yml` |
| D2 Mundo | `tools/build_planets.py`, `src/world/planet-vulkar.project.json`, `planet-cryon.project.json`, `planet-nebulon.project.json`, seção `Workspace` do `default.project.json` |
| D3 Interface | `src/client/Progression.client.luau`, `Inventory.client.luau`, `Shop.client.luau`, `Zones.client.luau`, `Mining.client.luau`, `Prompts.client.luau` |
| D4 Ambiente | `src/client/PlanetAmbience.client.luau` (novo), `MapDetails.client.luau`, `VisualWorld.client.luau`, `Guide.client.luau`, `Radar.client.luau` |
| D5 Balanceamento e docs | valores numéricos de `MiningConfig.luau` (sem mudar ids/estrutura), `tools/simulate_economy.py`, `tests/balance.spec.luau`, `docs/BALANCEAMENTO.md`, `docs/GDD.md`, `ROADMAP.md`, `README.md`, `AGENTS.md` |
| A1 Minérios | `src/client/OreArt.client.luau`, `src/server/VisualPolish.server.luau` |
| A2 Pets | `src/client/Pets.client.luau` |
| A3 Ferramentas e mochilas | `src/client/Gear.client.luau`, `src/client/Backpacks.client.luau` |
| A4 Ícones | `src/client/VisualTheme.luau` (só `Theme.illustration`/`Theme.badge`) |
| A5 Cenário dos planetas | `tools/build_planet_art.py`, `src/world/planet-*-art.project.json` |

Ninguém faz commit; o integrador revisa, testa e faz o commit.
