# Direção de arte 8.0 — "Companhia de Mineração Orion"

Objetivo do pedido: o jogo parece "feito por IA". Os sintomas que causam isso hoje:

- Tudo brilha: neon ciano/violeta/rosa em bordas, textos, chão, minérios, céu.
- Vidro escuro translúcido + gradientes + cantoneiras de "holograma" em todo painel.
- Paleta genérica de ficção científica (azul-marinho + ciano + roxo + rosa).
- Excesso de símbolos decorativos (✦ ✔ ✖ → • ★ ◆) e textos longos e explicativos.
- Tudo simétrico, alinhado a 0°/90°, limpo demais, sem desgaste nem intenção.
- Fonte larga "futurista" (Michroma) e MAIÚSCULAS em todo lugar.

## A nova identidade

O jogador é um minerador contratado pela **Companhia de Mineração Orion**, uma
empresa espacial de trabalho pesado. A estética é de **equipamento industrial
retrô**: painéis pintados, chapas aparafusadas, faixas de segurança, etiquetas
numeradas, luz de sódio. Pense em caderneta de campo + painel de máquina, não em
holograma. O espaço continua presente no céu, nos planetas e nos minérios, mas a
interface e as construções parecem **construídas por pessoas**.

### Paleta (sólida, sem gradiente de enfeite)

| Papel | Nome | Hex |
| --- | --- | --- |
| Fundo de painel | Carvão | `#1F2326` |
| Painel elevado | Grafite | `#2C3236` |
| Superfície clara (cartões, etiquetas) | Osso | `#E9E1CF` |
| Texto sobre claro | Tinta | `#1A1C1E` |
| Texto sobre escuro | Giz | `#F2EDE3` |
| Texto secundário | Pó | `#A39E92` |
| Ação principal / marca | Laranja Orion | `#F26B1D` |
| Destaque / moeda (Créditos) | Mostarda | `#E8B42C` |
| Positivo | Musgo | `#6BA34A` |
| Informação / navegação | Petróleo | `#2F7F86` |
| Perigo / bloqueado | Tijolo | `#C2412D` |
| Raro / premium | Ameixa | `#7A4E9A` |
| Indisponível | Cinza chapa | `#5C6166` |

Regras: uma cor de ação por tela (laranja). Mostarda só para Créditos e
recompensas. Neon/brilho **só** em: minérios, efeitos de golpe/coleta, recompensa
rara, luzes reais do cenário. Nada de bordas brilhantes em painéis.

### Tipografia

- Títulos e rótulos: **Oswald** (condensada, industrial). Reserva: `GothamBold`.
- Números, preços e medidores: **RobotoMono** (leitura de instrumento). Reserva: `Code`.
- Texto corrido: **Nunito** ou `GothamMedium`.
- Caixa normal ("Loja Orion"), não tudo em maiúsculas. Maiúsculas só em etiquetas
  curtas (≤ 2 palavras) como "VENDA", "A-03".
- Escolher fontes via `Enum.Font` com reserva segura (pcall), como hoje.

### Formas e materiais da interface

- Painéis opacos, cantos pouco arredondados (4–6 px), contorno fino escuro (1 px
  `#121416`) e **sombra sólida deslocada** (2–4 px, sem desfoque) — sensação de
  peça física. Sem vidro translúcido, sem UIGradient decorativo, sem cantoneiras.
- Cabeçalho de janela = faixa sólida com etiqueta numerada (ex.: "LJ-01 Loja Orion")
  e, onde fizer sentido, uma faixa de segurança diagonal discreta (laranja/carvão).
- Botões: retângulos sólidos com "afundar" de 2 px ao pressionar (sombra some).
  Primário laranja com texto tinta; secundário grafite com texto giz; indisponível
  cinza chapa. Sem brilho pulsante.
- Medidores: barra segmentada tipo instrumento, com marcas e número em RobotoMono.
- Ícones: desenho plano de 2–3 cores com contorno tinta de 1–2 px, formas
  simples e levemente irregulares (como carimbo/adesivo), não esferas com brilho.

### Texto e voz

- Curto e com personalidade de empresa/mineiro: "Mochila cheia. Vá vender." em vez
  de "✦ Sua mochila está cheia! Visite a Estação de Venda para converter…".
- Remover símbolos decorativos. Permitidos: o ícone de Créditos e ícones desenhados.
  "✔/✖" viram ícones pequenos ou palavras ("ok", "falta").
- Moeda: escrever "Cr" ou usar o ícone, nunca "✦".

### Mundo 3D

- Construções: metal pintado (laranja Orion, osso, grafite), concreto, chapa
  DiamondPlate gasta, madeira em andaimes. Variar tons entre peças vizinhas
  (±4–8% de brilho) para parecer desgastado; pequenas rotações (1–4°) em caixas,
  placas e pedras; nem tudo centralizado.
- Luz: quente (sódio, `#FFB36B`) em instalações; céu espacial frio. Neon só em
  luzes de sinalização pequenas e nos minérios.
- Placas: fundo osso ou laranja com texto tinta em Oswald, numeração e setas
  pintadas — como sinalização de mina real.
- Planetas mantêm identidade (Vulkar quente, Cryon gelo, Nebulon violeta), mas com
  materiais naturais e brilho contido; neon apenas em lava, cristais e minérios.

### Objetos 3D (minérios, pets, ferramentas, mochilas)

- Minérios: rocha com veio e cristal; brilho só no cristal/veio. Menos partículas.
- Pets: criaturas com personalidade (formas assimétricas, cores chapadas, olhos
  simples), menos auras e halos; raridade mostrada por um detalhe físico (coleira,
  pedra no peito, anel na cauda) e só o Lendário tem um brilho leve.
- Ferramentas e mochilas: equipamento usado — cabo enrolado em fita, plaquetas,
  número de série, tinta laranja lascada (peça de cor diferente), menos neon.

## Direção 9.0: turno da noite na fronteira

Mesma identidade da Companhia, com o mundo refeito em volta dela:

- **Céu:** quase preto, com um só protagonista, o gigante gasoso Asterion e seus anéis;
  duas luas e cargueiros distantes. Sem nuvens nem galáxia de pontinhos.
- **Chão e luz:** regolito ocre, luz baixa e inclinada com sombra longa, sódio nas instalações.
- **Marcos:** torre do Poço 01, serra atrás da mina, tanques, guindaste, britadores e
  contêineres. De qualquer ponto há algo industrial no horizonte.
- **Minérios:** o centro do depósito é um feixe de cristais facetados (cristal, gemas, gelo)
  ou um bloco bruto rachado (metais), nunca uma caixa.
- **Área bloqueada:** cerca de obra com régua listrada e placa, não parede de luz.
- **Letreiros flutuantes:** medidos em studs, encolhem com a distância e não cobrem o HUD.
- **Vulkar e Nebulon:** basalto cor de ferrugem e ardósia violeta, claros o bastante à noite.

### Cena de entrada

Cinco planos, cerca de 26 s, em `src/client/Cutscene.client.luau`: órbita, sobrevoo, mina,
pouso e o minerador com o título. Os cortes são uma comporta que fecha e abre. Toca para
todos, sempre pode ser pulada (botão, Espaço, Enter ou B) e respeita "Movimento reduzido"
(planos parados). Não mostra HUD, prompts nem letreiros até devolver o controle.

## Direção 10.0: bichos, relevo e equipamento de verdade

- **Pets** (`PetModels.luau`): 15 bichos reconhecíveis por qualquer jogador de simulador,
  cabeça grande, olho grande com brilho, focinho, orelhas e pose própria. Espécies comuns
  ao gênero, modelos nossos: não copiar pet, nome ou arte de outro jogo.
- **Ferramentas e mochilas** (`GearModels.luau`): famílias com silhueta diferente (broca,
  picareta, martelo, lâmina, laser; lona, casco, jato e uma por planeta) que crescem com o preço.
- **Relevo** (`TerrainShape.luau` + `Terrain.server.luau`): Terrain do Roblox com colinas
  longe das construções e serra na borda. Vulkar tem vulcões, Cryon picos, Nebulon mesas, Brainrot balas de goma, Pixelônia degraus, Pijâmia travesseiros e Festolândia chapéus de festa.
- **Brainrot** (`BrainrotModels.luau`): rosa-chiclete com banana de acento. Um mesmo bicho aparece
  em pet, ferramenta, mochila e estátua. Mistura de duas coisas que não combinam (pombo + tênis,
  sapo + torradeira, polvo + macarrão, vaca + foguete) e nome italiano de mentira. Sempre original.
- **Mundos-piada:** Lanchônia amarelo-queijo com vermelho; Banhônia água com espuma branca e amarelo-pato;
  Recreio verde-lousa com papel e cores primárias. Pixelônia verde de degraus com preto de tela e amarelo-ficha;
  Pijâmia lilás com colchas de retalho; Festolândia rosa-bolo com vermelho e turquesa de bexiga. Uma cor manda, o resto é acento.
- **Pixels nossos:** em Pixelônia, nada de cano verde, bloco com interrogação, invasores ou bolinha comendo ponto,
  que são marcas de outros jogos. Os desenhos de tela usam o Miaupixel e a ficha.
- **Mundo que responde:** cada mundo novo tem algo para mexer (jogar, dançar, pular alto, estourar, assoprar), sem
  recompensa e sem atrapalhar a mina.
- **Rosto em tudo:** todo minério tem olhos e faz careta ao levar um golpe; ferramentas e mochilas dos mundos
  antigos levam o bicho do planeta. O rosto olha para a câmera e nunca some no veio dourado.
- **Guardiões gigantes** (`GuardianModels.luau`): os bichos do mundo em versão exagerada (a mãe do gato, a coxinha rei, a prova final), com
  andar pesado, braços que anunciam o golpe e falas curtas. Vermelho no chão é só perigo.
- **Buraco Sem Fundo:** a mesma torre torta nos onze mundos, porque uma pessoa só cavou tudo. As paredes contam por baixo de que planeta se está. Pedra tem
  cara: calma, assustada, chorando. Rochedo tem bigode de musgo e um capacete que não serve.
- **Coleção por mundo:** loja, minérios e pets agrupados em faixas com a cor e o ícone do planeta.
- **Retratos** (`Portrait.luau`): a interface mostra o modelo 3D do item, nunca ícone genérico.
- **Janelas:** cabeçalho na cor da janela; sem códigos decorativos ("LJ-01").
- **Topo da tela livre:** nível junto dos créditos; um cartão de comemoração por vez, nunca
  sobre janela ou revelação de pet. No celular, menus na gaveta e "Minerar" no polegar.

## Regras de convivência (iguais às da expansão)

- Não mudar regras de jogo, balanceamento, nomes de instâncias usados por scripts
  (depósitos, terminais, prompts, `OreDeposits`, `ArrivalPad`…), posições das áreas
  reservadas dos planetas nem a API pública do `VisualTheme` (nomes e assinaturas
  das funções `Theme.*` e as chaves de `Theme.Color` continuam existindo — mudam os
  valores e o desenho).
- Só `rbxasset://` e recursos nativos; nada de `rbxassetid` externo.
- Respeitar `GalaxyLowGraphics` e `GalaxyReduceMotion`.
- Cada agente edita só os arquivos dele (tabela abaixo). Ninguém faz commit.

| Agente | Arquivos |
| --- | --- |
| R1 Sistema visual | `src/client/VisualTheme.luau`, `src/first/Loading.client.luau`, `src/client/Sound.luau` |
| R2 HUD e menu principal | `src/client/Inventory.client.luau` |
| R3 Telas e sinalização na tela | `src/client/Shop.client.luau`, `Progression.client.luau`, `Guide.client.luau`, `Radar.client.luau`, `Prompts.client.luau`, `Leaderboards.client.luau`, `Zones.client.luau`, `Mining.client.luau` |
| R4 Terra Nova | `src/world/terra-nova*.json`, `orion-*.json`, `sale-station.project.json`, `tools/restyle_retro.py` (novo), seção `Lighting` do `default.project.json`, `src/client/MapDetails.client.luau`, `src/client/VisualWorld.client.luau` |
| R5 Planetas | `tools/build_planets.py`, `tools/build_planet_art.py`, `src/world/planet-*.json`, `src/client/PlanetAmbience.client.luau` |
| R6 Objetos 3D | `src/client/OreArt.client.luau`, `Pets.client.luau`, `Gear.client.luau`, `Backpacks.client.luau`, `src/server/VisualPolish.server.luau`, cores em `src/client/ArtStyle.luau` |
