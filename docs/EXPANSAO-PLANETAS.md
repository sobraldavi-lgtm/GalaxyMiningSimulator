# Expansão dos planetas — contrato de desenvolvimento

Expansão pedida pelo usuário (16/12/2026): 3 planetas novos do GDD (**Vulkar**,
**Cryon**, **Nebulon**), cada um com 3 minérios, 3 ferramentas, 3 mochilas, 3 pets e
1 ovo. Este documento é a fonte única de nomes, coordenadas e responsabilidades:
os dados já estão em `src/shared/MiningConfig.luau` (seções `Ores`, `Upgrades`
Tool20–28, `Backpacks` Dust21–29, `Pets`, `Eggs`, `Zones` Vulkar/Cryon/Nebulon,
`Planets`, `TravelCooldown`) e em `src/client/ArtStyle.luau`.

**Brainrot** (28/12/2026) segue o mesmo contrato, com 3 minérios, 4 ferramentas (Tool29–32),
4 mochilas (Dust30–33), 5 pets e 1 ovo. Os modelos ficam em `src/client/BrainrotModels.luau`.

**Lanchônia, Banhônia e Recreio** (28/12/2026) entram entre Nebulon e Brainrot, cada um com 3 minérios,
4 ferramentas (Tool33–44), 4 mochilas (Dust34–45), 5 pets e 1 ovo. Ids `Lanchonia`, `Banhonia`,
`Recreio`. A ordem do jogo é a de `Config.Planets`; os números dos itens só identificam.

**Pixelônia, Pijâmia e Festolândia** (29/12/2026) entram entre Recreio e Brainrot, com a mesma conta de itens:
ferramentas Tool45–56, mochilas Dust46–57, ids `Pixelonia`, `Pijamia` e `Festolandia`. Salvamentos da versão 3
que já tinham passado da missão 16 voltam a ela; licenças que o jogador já tem concluem na hora.

- Bichos: `SnackModels`, `BathModels`, `SchoolModels`, `ArcadeModels`, `PajamaModels`, `PartyModels` e `ClassicModels` (bichos dos mundos antigos),
  reunidos em `CharacterModels.luau`. Uma cabeça serve a pet, ferramenta, mochila e estátua.
- `FunWorlds.client.luau`: estátuas sobre os pedestais `Art.Statues.<Id do pet>`, balão de fala e
  pula-pulas (`Art.BouncePads.Pad<n>`). Só apresentação, só no planeta atual.

- `WorldToys.client.luau`: brinquedos dos três mundos novos (fliperama jogável em `Art.ArcadeMachine.Screen`,
  pista de dança, metade da gravidade em Pijâmia, bexigas que estouram e velas do bolo). Só neste cliente e
  sem recompensa; ao sair do planeta, tudo volta ao normal, inclusive a gravidade.

## Regras do jogo

- Cada planeta é uma **área** (`Config.Zones`, campo `Planet`) liberada no Hangar com a
  mesma validação de `UnlockZone`: nível, Créditos e área anterior
  (Vulkar ← Abismo do Oeste, Cryon ← Vulkar, Nebulon ← Cryon, Lanchônia ← Nebulon, Banhônia ← Lanchônia, Recreio ← Banhônia, Pixelônia ← Recreio, Pijâmia ← Pixelônia, Festolândia ← Pijâmia, Brainrot ← Festolândia). `NoWalls = true`:
  sem paredes; quem estiver na ilha sem licença volta para Terra Nova (`Exit`).
- **Guardião** (29/12/2026): cada licença também exige `relics[Guardian]`, isto é, ter vencido o guardião do mundo anterior
  (`Config.Guardians`). A luta acontece na cratera (`MeteorSite`), chamada pelo `Gong`.
- **Viagem:** ação `Travel` com o id do planeta. O servidor valida licença, vida,
  personagem e intervalo (`Config.TravelCooldown`) e teleporta para a `ArrivalPad` do
  planeta (Terra Nova: `TerraNova.Hangar.LandingPad`). Define o atributo do jogador
  `CurrentPlanet` (`"TerraNova"`, `"Vulkar"`, `"Cryon"`, `"Nebulon"`, `"Lanchonia"`, `"Banhonia"`, `"Recreio"`, `"Pixelonia"`, `"Pijamia"`, `"Festolandia"`, `"Brainrot"`), que não muda ao morrer: o personagem
  volta à `ArrivalPad` do mundo em que estava (31/12/2026). Sem a licença, ou na primeira entrada, nasce em Terra Nova.
- Minérios de planeta só podem ser minerados com o planeta liberado (mesma regra de
  `CanMine` das áreas).
- Vender: o terminal de venda de cada planeta funciona como a Estação de Venda.
  Comprar ferramentas e mochilas: o terminal de loja de cada planeta funciona como a
  Loja Orion. Ovos: cada mundo tem três OVNIs (pequeno, médio e grande), e cada um vende
  um ovo só com pets daquele mundo. O ovo se abre na nave, sem menu, e o servidor só aceita a até 20 studs do balcão do
  OVNI que o vende (`Config.PetShips`, `src/shared/PetShips.luau`) e com a área liberada.
- Pets: bônus somados limitados a `PetSlots.BonusCap` (agora +230.000%). Raridade nova:
  `Lendário`.
- Tudo é validado no servidor; o cliente só pede e apresenta.

## Planetas no mundo

`Workspace.Planets` (Folder) → `<Id>` (Model) para os dez planetas de `Config.Planets`.
Origem `O = (Origin[1], 0, Origin[2])` de `Config.Planets` (Vulkar X=2400, Cryon
X=4800, Nebulon X=7200, Brainrot X=9600, Lanchônia X=12000, Banhônia
X=14400, Recreio X=16800, Pixelônia X=19200, Pijâmia X=21600, Festolândia X=24000; Z=0). Coordenadas abaixo são **relativas à origem**.
Chão caminhável com topo em **y = 0,5** (como Terra Nova); ilha de raio 160.

Desde 28/12/2026 cada planeta tem planta própria. As posições ficam em
`tools/planet_layout.py`, usado pelo mapa (`build_planets.py`) e pelo cenário
(`build_planet_art.py`), que não invade as áreas reservadas calculadas dali.

| Planeta | Mina | Pouso | Nave | Venda | Loja | Cratera |
| --- | --- | --- | --- | --- | --- | --- |
| Vulkar | três discos de raio 19 em (-46, -30), (46, -30) e (0, -62), um minério em cada | (0, 70) | (0, 92) | (0, -14) | (-46, 36) | (58, 36) |
| Cryon | lago congelado de raio 36 em (-32, -26), nove depósitos em anel | (70, 50) | (88, 63) | (24, -26) | (16, 58) | (-38, 60) |
| Nebulon | avenida de 134×31 em (0, -15), girada 42°, depósitos dos dois lados | (-76, 54) | (-94, 67) | (21, 8) | (-16, 64) | (74, 46) |
| Lanchônia | pizza vista de cima | (84, 4) | (106, 8) | (38, -40) | (48, 50) | (-26, 68) |
| Banhônia | pato de borracha visto de cima | (30, 80) | (38, 101) | (30, -20) | (-38, 54) | (80, 28) |
| Recreio | amarelinha de nove casas, uma por depósito | (-86, 14) | (-107, 21) | (22, 20) | (-40, 60) | (68, 46) |
| Pixelônia | controle de videogame: direcional em cruz e dois botões redondos | (-8, 82) | (-8, 104) | (-12, 16) | (-60, 42) | (58, 44) |
| Pijâmia | lua cheia de raio 40, com os depósitos formando uma meia-lua | (78, 44) | (96, 56) | (14, -28) | (12, 68) | (-66, 56) |
| Festolândia | três balões, um minério em cada | (38, 82) | (47, 103) | (8, 14) | (-46, 52) | (86, 14) |
| Brainrot | um 67 visto de cima: Bananita no 6, Auralita no topo e Sessentassetita na perna do 7 | (0, 84) | (0, 106) | (-32, 28) | (38, 50) | (92, 22) |

Filhos obrigatórios de cada planeta (nomes exatos, usados pelo servidor e cliente):

| Nome | Tipo | Uso |
| --- | --- | --- |
| `Ground` | Model, disco raio 160 | chão |
| `ArrivalPad` | Part 18×1,2×18 | chegada da viagem (teleporte para cima dela) |
| `ShipTerminal` | Part | prompt `OpenHangar` (abre o Hangar/mapa da galáxia) |
| `SaleStation` | Model com `Counter` (Part) | prompt `SellMinerals` |
| `ShopTerminal` | Part | prompt `OpenShop` |
| `FusionMachine` | Model com `Terminal` e `Chamber` (Part), ligado por `$path` a `fusao-<id>.project.json` | Máquina de Fusão (`tools/build_fusao.py`); prompt `FusePets` |
| `PetShopSmall`, `PetShop`, `PetShopBig` | Models com `Terminal` (Part), ligados por `$path` a `pets-<id>-pequeno`, `pets-<id>` e `pets-<id>-grande.project.json` | OVNIs pequeno, médio e grande; prompts `OpenPets` (abrir 1) e `OpenPetsMany` (abrir 3) (`tools/build_ovnis.py`; lugares em `tools/planet_layout.py`) |
| `MiningPlatform` | Part, topo y=0,9 | piso principal da mina (os outros ficam em `MineTrim`) |
| `OreDeposits` | Folder → `<OreId>` (Folder) → `Base0..2`, `Sample0..2` (Parts), `Name` | mesma convenção de `TerraNova.OreDeposits` |
| `MeteorSite` | Model com `Pad` (disco) e `Board` (placar) | cratera do meteoro |
| `Ranking` | Model com `BoardLifetime`, `BoardRebirths`, `BoardPlayTime` e `Terminal` | praça do Top 50; prompt `OpenRanking` |
| `Pit` | Model com `Lever`, `Return`, `Cage`, `Wheel` e `RecordBoard` | entrada do Buraco Sem Fundo; prompt `OpenPit` (`tools/build_pit.py`) |
| `Signs` | Model | placas legíveis |
| `Art` | Model (`$path` → `planet-<id>-art.project.json`) | cenário decorativo |

Além do raio 165 só há decoração sem colisão (horizonte).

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
