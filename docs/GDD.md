# Galaxy Mining Simulator

Game Design Document — Versão 2.0 · Planejamento consolidado

(Conceito definido)

O **Galaxy Mining Simulator** será um jogo de mineração, exploração e coleção de criaturas alienígenas no Roblox. O jogador começará em uma pequena estação espacial, minerará recursos por cliques, comprará equipamentos, descobrirá criaturas e viajará em naves para novos planetas.

A principal proposta é combinar três experiências: **a satisfação de evoluir em um Simulator, a descoberta de novos mundos e a criação de uma equipe de criaturas alienígenas**.



## 1. Identidade definitiva

| Elemento | Decisão |
|--------|--------|
| Nome | Galaxy Mining Simulator |
| Plataforma | Roblox |
| Gênero | Mining Simulator, coleção e exploração |
| Mineração | Cliques para extrair minerais |
| Viagens | Naves espaciais |
| Companheiros | Criaturas alienígenas colecionáveis |
| Multiplayer | Exploração individual em servidores compartilhados |
| Direção artística | Ficção científica cartunizada, low-poly |
| Progressão | Equipamentos, mochila, criaturas, missões e planetas |
| Monetização | Nenhuma compra necessária para progredir; sem monetização no MVP |

### Fantasia do jogador

O jogador começa como um minerador espacial desconhecido e evolui até se tornar um grande explorador galáctico, comandando uma equipe de criaturas e descobrindo minerais extraordinários.

O nome *Galaxy Mining Simulator* será provisório até verificarmos a disponibilidade e decidirmos a identidade visual definitiva.

## 2. História do universo

A galáxia de **Asterion** contém planetas ricos em minerais e criaturas que desenvolveram uma conexão natural com a energia desses recursos.

A organização **Orion Mining Corporation** contrata exploradores para estudar os planetas e coletar minerais. Durante as primeiras expedições, os jogadores descobrem que certas criaturas conseguem localizar, transformar e potencializar minerais.

O assistente robótico **ORBI** acompanha o jogador e apresenta as primeiras missões.

A narrativa será contada por diálogos curtos, descobertas e eventos ambientais, sem interromper frequentemente a mineração.

## 3. Loop principal de gameplay

O ciclo central será rápido, compreensível e ampliado pelas criaturas e pela exploração espacial.

Uma sessão de aproximadamente 5 a 10 minutos deverá oferecer oportunidades de avanço. Não exigiremos que o jogador permaneça conectado continuamente para preservar recompensas.

---

# 4. Sistema de mineração por cliques

O jogador se aproxima de um minério e clica ou toca para aplicar dano de mineração. Cada depósito possui resistência, e cada ferramenta possui poder de extração.

A regra inicial será:

\[
\text{Cliques necessários}=\left\lceil\frac{\text{Resistência}}{\text{Poder total}}\right\rceil
\]

O poder total considera a ferramenta e os bônus das criaturas equipadas.

### Exemplo

Um cristal com 60 pontos de resistência, minerado com uma ferramenta de poder 10, exige seis cliques sem bônus adicionais.

Simulador de balanceamento da mineração

Resistência do minério

> **Controle deslizante**
>
> Valor atual indisponível.
>
> **Intervalo:** 10 a 300
>
> **Incremento:** 10

Poder da ferramenta

> **Controle deslizante**
>
> Valor atual indisponível.
>
> **Intervalo:** 5 a 100
>
> **Incremento:** 5

Bônus das criaturas **%**

> **Controle deslizante**
>
> Valor atual indisponível.
>
> **Intervalo:** 0 a 100
>
> **Incremento:** 5

---

Poder total

Cliques necessários

Modelo de balanceamento do GDD. Os valores ainda poderão mudar após os testes de jogabilidade.

### Regras definidas

- Desde o início da sessão, cliques ou toques no cenário e golpes válidos por interação direta ou R2 contam para o treino. Cada gesto aceito conta uma vez, com intervalo compartilhado de 0,2 segundo. A cada 10 ações, o jogador ganha +1 de poder, até +3 por sessão. O ganho soma ao poder do equipamento após o bônus de Lumini e acompanha o jogador quando ele troca de ferramenta. Interações na interface, inclusive o botão móvel Minerar, não contam para o treino.

- Um clique válido aplica um golpe ao minério selecionado.
- **Segurar para minerar** (29/12/2026): manter o clique, o toque, o R2 ou o botão Minerar pressionado repete o golpe no ritmo permitido, no minério sob o cursor, o dedo ou a mira. Clicar continua valendo, e o servidor aplica as mesmas regras aos dois.
- Haverá um intervalo mínimo de 0,2 segundo entre golpes aceitos, para manter uma velocidade previsível e não recompensar ferramentas de clique automático.
- O servidor validará distância, ferramenta, intervalo e disponibilidade do depósito.
- A extração terá efeitos visuais e sonoros, além de uma barra de resistência.
- Quando a mochila estiver cheia, o jogador deverá vender ou armazenar os minerais antes de continuar coletando.
- Cada jogador terá progresso independente nos depósitos, evitando disputas pela mesma rocha.

A mineração deverá ser acessível por mouse, toque e controle, sem exigir cliques excessivamente rápidos.

## 5. Minérios e economia

Teremos duas moedas: **Créditos**, obtidos principalmente com vendas, e **Fragmentos Estelares**, recebidos por missões e descobertas especiais.

Os minerais também poderão ser utilizados diretamente para construir ou aprimorar equipamentos no futuro.

### Minérios do primeiro planeta

| Minério | Resistência | Venda | Peso |
|--------|--------|--------|--------|
| Ferro espacial | 10 | 5 créditos | 1 |
| Cobre lunar | 25 | 12 créditos | 2 |
| Cristal azul | 60 | 30 créditos | 3 |

A mochila utilizará capacidade por peso, e não apenas por quantidade de itens. Isso tornará relevante escolher quais minerais transportar.

### Equipamentos iniciais

| Ferramenta | Poder | Preço |
|--------|--------|--------|
| Extrator Básico | 5 | Gratuito |
| Broca de Titânio | 12 | 250 créditos |
| Laser Mk-I | 25 | 1.000 créditos |
| Laser Mk-II | 50 | 4.000 créditos |
| Perfurador de Plasma | 100 | 15.000 créditos |

| Mochila | Capacidade | Preço |
|--------|--------|--------|
| Mochila Inicial | 20 | Gratuita |
| Mochila Reforçada | 50 | 150 créditos |
| Mochila Espacial | 120 | 750 créditos |
| Cargueiro Compacto | 300 | 3.000 créditos |

O objetivo é que a primeira melhoria de mochila possa ser comprada após poucas viagens de mineração, enquanto ferramentas mais avançadas exigirão planejamento.

---

# 6. Criaturas alienígenas

Este será um dos principais diferenciais do jogo.

As criaturas não serão apenas acessórios visuais. Cada espécie possuirá uma característica que influencia a mineração ou a exploração.

Desde 28/12/2026 os pets são bichos que o público de simuladores reconhece (gato, corgi,
coelho, axolote, panda, unicórnio, dinossauro, cérbero, fênix, pinguim, urso-polar, raposa,
coruja, capivara e dragão), com modelos próprios deste jogo. Só nome e aparência mudaram:
os `Id` salvos (`Lumini`, `Rokko`…), bônus, chances e preços são os mesmos.



**Gato**

(Comum)

Gato laranja de capacete, primeiro bicho resgatado. Concede +10% de poder de mineração.



**Corgi**

(Incomum)

Corgi minerador que concede +15% de poder contra minérios metálicos.



**Coelho**

(Raro)

Coelho lunar que concede +10% de capacidade de mochila.



**Unicórnio**

(Épico)

Unicórnio solar que concede +25% de poder de mineração.

### Como obter criaturas?

No MVP, os jogadores poderão descobrir criaturas por meio de **missões, exploração e resgates garantidos no OVNI**, sem sorteios aleatórios. A primeira oferta de Terra Nova é Gato por 75 Créditos. Depois do resgate, o terminal permite equipar ou guardar Gato.

O sistema de incubação de ovos alienígenas ficará para uma expansão futura, com regras e probabilidades claramente apresentadas caso seja adotado.

### Regras dos companheiros

O jogador começará com um espaço para criatura equipada e poderá desbloquear até três espaços por meio da progressão.

Os bônus de poder serão somados e terão um limite de +100% no MVP. Bônus de capacidade serão calculados separadamente.

As criaturas acompanharão visualmente o jogador, mas não terão colisão física com ele ou com os demais participantes.

### Evolução de criaturas

A evolução por experiência será uma funcionalidade futura. Na primeira versão, as criaturas terão bônus fixos para facilitar os testes de balanceamento.

---

# 7. Naves espaciais e viagens


As naves serão o principal meio de transporte entre planetas e parte importante da identidade do Galaxy Mining Simulator.

### Funcionamento

O jogador irá até o hangar, selecionará um destino no mapa galáctico e embarcará em uma nave. Uma sequência curta de decolagem e viagem fará a transição para o planeta escolhido.

No MVP, a nave será um sistema de transporte com animação, não um veículo pilotável. Isso permitirá concentrar o desenvolvimento na mineração e nas criaturas.

| Nave | Função | Disponibilidade |
|--------|--------|--------|
| Orion Scout | Transporte inicial | MVP |
| Stellar Cargo | Maior capacidade logística | Expansão |
| Nova Explorer | Exploração avançada | Expansão |
| Eclipse Voyager | Nave de longa distância | Expansão |

Futuramente, poderemos adicionar personalização de naves, melhorias de velocidade e exploração de regiões espaciais.

## 8. Planetas e progressão galáctica



**Terra Nova — Planeta inicial**

(MVP)

Minerais básicos, hangar, loja, cavernas, missões e primeiras criaturas. Ambiente seguro para aprender as mecânicas.

---



**Vulkar — Planeta vulcânico**

Implementado (expansão dos planetas, 16/12/2026)

Basalto escuro e fendas de lava. Minérios: brasa vulcânica, magmita e pirônio. Pets do
Ovo de Magma: Dinossauro, Cérbero e Fênix (Lendário). Ferramentas e mochilas temáticas de fogo.

---



**Cryon — Planeta congelado**

Implementado (expansão dos planetas, 16/12/2026)

Gelo, neve e aurora. Minérios: gelita, criolita e aurório. Pets do Ovo Glacial:
Pinguim, Urso-polar e Raposa Boreal (Lendário). Ferramentas e mochilas temáticas de gelo.

---



**Nebulon — Planeta misterioso**

Implementado (expansão dos planetas, 16/12/2026)

Cristais prismáticos, vazio escuro e estrelas. Minérios: prismita, pedra do vazio e
asterita. Pets do Ovo Prismático: Coruja, Capivara e Dragão Galáctico (Lendário).

**Lanchônia, Banhônia e Recreio — Mundos-piada**

Implementados (28/12/2026, pedido do usuário: "mais mundos divertidos"), entre Nebulon e Brainrot.

- **Lanchônia:** deserto de queijo, hambúrgueres do tamanho de casas e uma pizza como mina.
  Minérios Queijita, Ketchupita e Bacônio. Pets do Ovo Lanche: Salsichau Quentini, Fritouriço
  Croc, Sashimiau Arrozini, Hipoburger Duplo e Rei Coxinha I (Secreto).
- **Banhônia:** azulejo cor de água, serra de espuma e a mina em forma de pato. Minérios
  Sabonita, Espumita e Patolita. Pets do Ovo de Espuma: Patonildo Quaquá, Papelúcio Faraó,
  Desentupolvo Glub, Banhossauro Rex e Dom Chuveirante (Secreto).
- **Recreio:** pátio de escola com lousa, lápis gigantes e a mina numa amarelinha. Minérios
  Borrachita, Gizita e Notadezita. Pets do Ovo de Caderno: Lapirafa Ponta Fina, Mochiluga
  Zíper, Colacol Grudento, Dicionáguia Verbete e Prova Surpresa (Secreto).

Cada bicho aparece em pet, ferramenta, mochila e estátua. As estátuas dão um pulo e contam uma
piada quando alguém chega perto; há pula-pulas espalhados. Nada disso dá recompensa. Todos os
personagens são criações nossas.

**Pixelônia, Pijâmia e Festolândia — Mundos com brinquedos**

Implementados (29/12/2026, pedido do usuário: "aumente a quantidade de mundos divertidos"), entre
Recreio e Brainrot. Seguem a regra dos mundos-piada e somam brinquedos para usar, sem recompensa.

- **Pixelônia:** morros verdes em degraus, um fliperama gigante e a mina em forma de controle. Minérios
  Moedita, Pixelita e Vidaextrita. Pets do Ovo de Pixel: Controlagarto Combo, Joystinha Turbo,
  Cartuchorro Sopra-Sopra, Miaupixel Oito-Bits e Chefão Final (Secreto). Brinquedos: o fliperama tem um
  jogo de verdade ("Pula, Miaupixel!") e a pista de dança acende onde se pisa.
- **Pijâmia:** colinas de travesseiro, uma cama enorme e a mina numa lua. Minérios Travesseirita,
  Cobertita e Sonhonita. Pets do Ovo de Travesseiro: Contovelha Cem, Pantufoca Quentinha, Abajuruja
  Boa-Noite, Bocejacaré Soneca e Monstro da Cama (Secreto). Brinquedo: metade da gravidade.
- **Festolândia:** bolo gigante, bexigas e a mina em três balões. Minérios Confetita, Balonita e
  Brigadeirita. Pets do Ovo de Festa: Bexigau Estica-Estica, Cornetucano Fiu-Fiu, Presentatu Laço,
  Pinhacórnio Doce e Bolossal Parabéns (Secreto). Brinquedos: bexigas que estouram e velas para
  assoprar, com fogos.

**Brainrot — Planeta-piada, o último do mapa**

Implementado (28/12/2026, pedido do usuário)

Colinas cor de chiclete, bananeiras, tênis gigantes, caixas de som e estátuas dos bichos. A
mina vista de cima forma um 67. Minérios: Bananita, Auralita e Sessentassetita. Pets do Ovo
Brainrot: Pombolini Tenisini, Sapoleone Torradini, Polvorino Espaguetini, Vacalini Foguetini
e Don Sessentassete (Secreto). As ferramentas e mochilas têm o bicho no próprio desenho; a
última é a Picareta 67. **Os personagens são criações nossas no estilo do meme:** não usar
nome, desenho ou som dos brainrots famosos, que têm autores e disputas de direitos.

### Desbloqueio de planetas

Decisão implementada: cada planeta é uma área liberada com **nível + Créditos + área
anterior** (Vulkar: nível 8, 2 mi e Abismo do Oeste; Cryon: nível 12, 25 mi e Vulkar;
Nebulon: nível 16, 120 mi e Cryon; Lanchônia: nível 20, 570 mi e Nebulon; Banhônia: nível 24, 4,1 bi e Lanchônia;
Recreio: nível 28, 34 bi e Banhônia; Pixelônia: nível 32, 300 bi e Recreio; Pijâmia: nível 36, 2,7 tri e
Pixelônia; Festolândia: nível 40, 25 tri e Pijâmia; Brainrot: nível 44, 400 tri e Festolândia). A licença é comprada no **Hangar** (terminal da
Orion Scout em Terra Nova ou terminal da nave em cada planeta), que também abre o mapa
galáctico para viajar. A viagem é validada no servidor (licença, personagem vivo e
intervalo de 3 s) e leva à plataforma de chegada do planeta. Cada planeta tem terminal
de venda, de loja e três OVNIs de pets (31/12/2026), cada um com um ovo só de pets dali; os
ovos de planeta exigem o planeta liberado. Missões de licença e "tecnologia de nave" continuam como ideia futura.
Números e tempos estimados: docs/BALANCEAMENTO.md.

---

# 9. Sistema de progressão

O jogador evoluirá em quatro dimensões:

| Sistema | Como evolui | O que desbloqueia |
|--------|--------|--------|
| Nível de explorador | Mineração e missões | Novas atividades |
| Ferramentas | Compra com créditos | Minerais mais resistentes |
| Criaturas | Descoberta e coleção | Bônus de mineração |
| Licença planetária | Missões e pesquisa | Novos planetas |

### Primeiros níveis

| Nível | XP total necessário | Recompensa |
|--------|--------|--------|
| 1 | 0 | Extrator Básico |
| 2 | 100 | Primeira missão de exploração |
| 3 | 250 | Acesso à caverna azul |
| 4 | 450 | Segundo espaço de criatura |
| 5 | 700 | Missão do transmissor |

Esses valores são metas iniciais de balanceamento, não valores definitivos.

## 10. Missões e narrativa

O robô ORBI será o guia inicial.



**ORBI — Assistente de exploração**

Ajuda o jogador a aprender mineração, inventário, criaturas e viagens espaciais.

---

**Campanha introdutória — Terra Nova**

1. **Primeiro contato:** minerar cinco unidades de ferro espacial.
2. **Primeira venda:** vender recursos na estação.
3. **Tecnologia aprimorada:** comprar a primeira melhoria.
4. **Amigo alienígena:** descobrir e equipar Gato.
5. **Veio dourado:** quebrar um depósito dourado (o próximo vem garantido).
6. **Mina nova:** liberar as Minas do Leste.
7. **Sinal desconhecido:** encontrar a caverna azul e reativar o transmissor.
8. **Pedra que cai:** ajudar a quebrar um meteoro.
9. **Abismo:** liberar o Abismo do Oeste.
10. **Rumo ao fogo, ao gelo e ao escuro (10 a 12):** comprar as licenças de Vulkar, Cryon e Nebulon.
11. **Fome de viagem, Lave as mãos e Bateu o sinal (13 a 15):** comprar as licenças de Lanchônia, Banhônia e Recreio.
12. **Insira uma ficha, Hora de dormir e Convite no espaço (16 a 18):** comprar as licenças de Pixelônia, Pijâmia e Festolândia.
13. **Fora do mapa (19) e Seis sete (20):** comprar a licença de Brainrot e minerar 67 Sessentassetitas.

Cada missão apresentará uma mecânica nova e oferecerá recompensas úteis.

---

# 11. Interface do jogador

A interface será projetada para computador, tablet, celular e controle.

1.250 créditos

3 fragmentos

Nível 4 · Explorador

Cristal Azul · 36/60

Mochila 18/50

Minerar

Criaturas

Itens

Wireframe conceitual da HUD. A disposição final será ajustada após testes em diferentes telas.

### Telas previstas

| Interface | Conteúdo |
|--------|--------|
| HUD | Créditos, XP, mochila e mineração |
| Loja | Ferramentas e mochilas |
| Inventário | Recursos e equipamentos |
| Criaturas | Coleção, bônus e equipe equipada |
| Missões | Objetivos e recompensas |
| Hangar | Seleção de nave e destinos |
| Configurações | Áudio, efeitos e controles |

---

# 12. Balanceamento da economia

A economia precisa permitir progresso frequente sem tornar todas as melhorias triviais.

### Metas iniciais de experiência

| Marco | Tempo estimado |
|--------|--------|
| Primeira mineração | Até 1 minuto |
| Primeira venda | 2–3 minutos |
| Primeira mochila nova | 4–6 minutos |
| Primeira ferramenta nova | 8–12 minutos |
| Primeira criatura | 10–15 minutos |
| Conclusão do tutorial | 15–25 minutos |

Esses tempos são hipóteses para testes com jogadores, não garantias.

### Regras econômicas

- As primeiras melhorias deverão produzir diferenças perceptíveis.
- Criaturas não substituirão completamente ferramentas.
- Não haverá penalidade por ficar offline.
- A mineração não exigirá velocidade extrema de cliques.
- Nenhum item essencial dependerá de Robux.
- Os preços serão ajustados com base em testes reais.

### Simulador de uma viagem de mineração

**Planejamento de carga**

---

Valor da carga

## créditos

Peso da carga

## /

---

# 13. Requisitos do MVP — Alpha 0.1

A primeira versão jogável será limitada ao planeta Terra Nova. Ela deverá demonstrar o ciclo completo de mineração, venda, melhoria e coleção.

---

**Progresso dos requisitos** /

### Critérios de aceitação

O MVP estará pronto quando um novo jogador conseguir entrar, completar o tutorial, minerar recursos, vendê-los, comprar equipamentos, descobrir e equipar uma criatura e retornar posteriormente com seus dados preservados.

A nave inicial deverá aparecer no hangar e apresentar o sistema de viagens, mas a exploração de outros planetas ficará para atualizações posteriores.

---

# 14. Arquitetura técnica planejada

Ainda não começaremos a programar. Esta é apenas a organização prevista para os sistemas.

Workspace
├── TerraNova
│   ├── MiningAreas
│   ├── OreDeposits
│   ├── Hangar
│   └── NPCs
└── WorldDecorations

ReplicatedStorage
├── Remotes
├── SharedModules
└── Assets

ServerScriptService
├── MiningService
├── EconomyService
├── InventoryService
├── CreatureService
├── QuestService
└── DataService

StarterGui
├── HUD
├── ShopUI
├── InventoryUI
├── CreaturesUI
└── QuestsUI

StarterPlayer
└── StarterPlayerScripts

O servidor controlará as recompensas, os saldos, as compras, os bônus das criaturas e o salvamento. O cliente ficará responsável por entrada, animações, efeitos e apresentação das interfaces.

---

# 15. Cronograma de produção

| Semana | Entrega |
|--------|--------|
| 1 | Cenário Terra Nova e estrutura do projeto |
| 2 | Mineração por cliques e depósitos |
| 3 | Mochilas, inventário e venda |
| 4 | Ferramentas e loja |
| 5 | Criaturas e seus bônus |
| 6 | Missões, ORBI e progressão |
| 7 | Interfaces, nave e salvamento |
| 8 | Testes, balanceamento e Alpha 0.1 |

Esse cronograma é uma meta inicial. Se algum sistema precisar de mais testes, ajustaremos o prazo em vez de comprometer a qualidade.

## 16. Expansões futuras

**Alpha 0.2 — Vulkar** (implementado junto com Cryon e Nebulon em 16/12/2026)

Segundo planeta, novos minerais, criaturas e viagem espacial funcional entre mundos.

---

**Alpha 0.3 — Cryon** (implementado em 16/12/2026; novas missões ainda não)

Planeta congelado, novas missões e equipamentos de exploração.

---

**Beta 0.5 — Evolução alienígena**

Experiência para criaturas, habilidades especiais e coleção ampliada.

---

**Versão 1.0 — Galáxia de Asterion**

Mais planetas, exploração cooperativa, personalização de naves e novas descobertas.

---

# 17. Decisões finais do projeto

**GDD v2.0 — Direção definida**

| Sistema | Decisão |
|--------|--------|
| Mineração | Cliques, com limite de frequência |
| Viagens | Naves espaciais |
| Companheiros | Criaturas alienígenas |
| Aquisição inicial | Exploração e missões |
| Moeda principal | Créditos |
| Moeda especial | Fragmentos Estelares |
| Primeiro planeta | Terra Nova |
| Primeira versão | Alpha 0.1 |
| Monetização no MVP | Nenhuma |
| Desenvolvimento | Roblox Studio e Luau |

**O Galaxy Mining Simulator agora possui uma direção de design consolidada.** Os números de economia, os tempos de progressão e os bônus das criaturas são parâmetros iniciais que deverão ser validados em testes.

O próximo passo será transformar este GDD em um **documento de produção**, com o mapa de Terra Nova, as telas do jogo, o catálogo de recursos e as tarefas de desenvolvimento organizadas por prioridade — ainda sem escrever código.



## Nota de migração para o repositório — 04/11/2026

Fonte: GDD v2.0 da conversa “Saudação informal amigável”.
Imagens de busca e controles interativos não são ativos do projeto.
Os trechos de simuladores e de progresso acima vieram sem controles funcionais;
nenhum sistema foi implementado.

Escopo operacional do MVP: Terra Nova; mineração por cliques; inventário por peso;
venda e loja; três criaturas (Gato, Corgi e Coelho); cinco missões de ORBI;
interfaces; progressão; salvamento; apresentação da Orion Scout no hangar.
Unicórnio permanece no catálogo para expansão. Não haverá outros planetas jogáveis no MVP.

Pendências para detalhar antes de implementar: distância definitiva de mineração,
arredondamento da capacidade com bônus,
recompensas e XP por ação/missão, desbloqueio do terceiro espaço de criatura
e fluxo exato de descoberta de Corgi e Coelho.
Não inventar esses valores durante a criação da estrutura.

## Decisões durante o protótipo

- Por solicitação do usuário, remover a recuperação de 10 segundos: depósitos
  renovam imediatamente após quebrar. O intervalo mínimo de 0,2 s entre golpes permanece.
- Alcance provisório da mineração: 18 studs; confirmar em testes no Studio.
- Primeiras compras implementadas: Broca de Titânio (250 Créditos, poder 12)
  e Mochila Reforçada (150 Créditos, capacidade 50), equipadas automaticamente.
- Inventário, Créditos e equipamento são mantidos apenas durante a sessão;
  salvamento e os demais equipamentos do catálogo continuam pendentes.

## Decisões de progressão — 08/11/2026

Escolhidas com o usuário como **hipóteses para testes** (centralizadas em
`src/shared/MiningConfig.luau`, ajustar após testes com jogadores):

- XP: 1 por minério extraído e até 10 por venda (limitado à quantidade de
  minérios vendidos, para que vender um por vez não renda XP extra). Níveis 1–5 seguem a
  tabela do GDD (0/100/250/450/700); depois do 5, +300 XP por nível.
- Missões de ORBI (§10) em sequência, com recompensas de 50, 75, 100, 150 e 250
  Créditos e 1 Fragmento Estelar cada. A missão 5 (transmissor da caverna azul)
  exige nível 3, que é o "acesso à caverna azul" da tabela de níveis.
- O "segundo espaço de criatura" do nível 4 continua pendente (um pet por vez).
- Renascimento (pedido do usuário, fora do GDD original): custa 50.000 × (n + 1)
  Créditos; reinicia Créditos, carga, ferramentas, mochilas e treino; mantém pets,
  nível, XP, missões e Fragmentos; cada renascimento dá +25% nas vendas.
- Placares: Top 10 de Créditos ganhos em vendas e de renascimentos (OrderedDataStore; trocados
  pelo Top 50 global em 28/12/2026, no fim deste arquivo), além de leaderstats (Créditos, Nível, Renasc.) na lista de jogadores.
- Salvamento com DataStore e trava de sessão; o treino de poder continua por sessão.
- Hangar: apresentação da Orion Scout e do mapa galáctico; viagens continuam fora do MVP.

## Decisão: pets por gacha de ovos — 08/11/2026

Por decisão do usuário, pets passam a ser obtidos **apenas em ovos** nos OVNIs (três por mundo
desde 31/12/2026, também por decisão do usuário; ver "Três OVNIs por mundo" abaixo),
substituindo o resgate direto. Isso altera a regra anterior "sem sorteios
aleatórios" do MVP. Regras mantidas para proteger o jogador:

- Ovos custam **Créditos** (sem Robux, sem monetização no MVP).
- As **chances de cada pet são sempre mostradas** no painel do ovo, dentro do OVNI.
- O sorteio acontece **só no servidor**; o cliente apenas anima o resultado.
- Quem ainda não tem pets e abre um ovo que contém Gato recebe **Gato**, para
  que a missão "Amigo alienígena" não dependa de sorte.
- Pet repetido devolve **50%** do preço do ovo; pet novo é equipado se for melhor.

Ovos iniciais (hipóteses para testes, em `MiningConfig.Eggs`):

| Ovo | Preço | Chances |
| --- | --- | --- |
| Ovo Estelar | 75 | Gato 70% · Corgi 25% · Coelho 5% |
| Ovo Cometa | 600 | Corgi 40% · Coelho 35% · Axolote 20% · Panda 5% |
| Ovo Supernova | 2.500 | Axolote 45% · Panda 35% · Unicórnio 20% |

Raridades: Gato Comum, Corgi Incomum, Coelho e Axolote Raros, Panda e Unicórnio Épicos.
Se ovos forem vendidos por Robux no futuro, as regras do Roblox exigem mostrar as
chances antes da compra (já atendido) e a decisão deve ser revisada à parte.

### Três OVNIs por mundo — 31/12/2026 (ideia do usuário)

Cada mundo tem três OVNIs, e cada OVNI vende um ovo só com pets daquele mundo. Para completar a
coleção, é preciso voltar aos mundos de nave.

| OVNI | O que vende |
| --- | --- |
| Pequeno | Ovo barato, com os pets mais comuns do mundo |
| Médio | O ovo que o mundo já tinha, com o mesmo preço e as mesmas chances |
| Grande | Ovo muito mais caro, com mais chance dos raros (Secreto 4% em vez de 1%) |

Em Terra Nova são os três ovos de sempre: Estelar, Cometa e Supernova. O ovo grande compra
**certeza, não desconto**: em média, um Lendário ou Secreto custa ali pelo menos o mesmo que no
médio (`tests/planets.spec.luau` confere).

**Sem menu, por decisão do usuário:** o ovo se abre na própria nave. Ele flutua no feixe de luz; ao
chegar perto aparecem ao lado os bichos, as chances e o preço, e as teclas **E** (abrir 1) e **F**
(abrir 3). A loja não vende ovos. O álbum diz em qual OVNI e mundo cada pet aparece e mostra o caminho.

### Fusão de pets — 31/12/2026 (ideia do usuário)

Pet repetido não ocupa vaga e não vira outro bicho: fica guardado junto do que você já tem. Com **cinco repetidos** do mesmo pet, a
**Máquina de Fusão** junta todos e o pet sobe um nível. Ela substitui as estrelas, para não haver dois sistemas iguais.

| Nível | Nome | Bônus do pet | Repetidos (somados) |
| --- | --- | --- | --- |
| 1 | de Ouro | +25% | 5 |
| 2 | de Cristal | +50% | 10 |
| 3 | da Galáxia | o dobro | 15 |

- O pet muda de verdade: a mesma escultura em ouro, cristal ou roxo galáctico, com uma, duas ou três faíscas girando. Todos os jogadores veem.
- Há uma Máquina de Fusão em cada mundo, perto dos OVNIs, com um enfeite próprio (liquidificador em Lanchônia, chuveiro em Banhônia…). É usada no
  próprio mapa, sem menu: os repetidos guardados giram em volta da câmara, o painel mostra antes, depois e quanto falta, e **E** funde.
- Fundir não custa nada e não tem sorteio: cinco viram um, sempre. A máquina escolhe o pet mais forte entre os que já dão.
- O repetido continua devolvendo metade do preço do ovo. No último nível ele só devolve Créditos.
- Renascer mantém repetidos e níveis. Num salvamento antigo, cada estrela vira um repetido.
- Nada disso é vendido por Robux.

### Gacha: abrir 3 e garantia de raro — 08/11/2026 (aprovado pelo usuário)

- **Abrir 3:** abre 3 ovos de uma vez pelo preço × 3 (sem desconto).
- **Garantia de raro:** cada ovo tem um contador salvo. Depois de 9 aberturas
  seguidas desse ovo sem pet Raro ou Épico, a 10ª é garantida Raro+, sorteada
  entre os Raro+ do próprio ovo pelas chances dele. Qualquer Raro+ zera o contador.
  O painel do ovo mostra "raro em N"; ovo que só tem Raro+ mostra "sempre raro+".

## Prêmio diário, venda automática e contratos — 08/11/2026 (aprovados pelo usuário)

Valores são **hipóteses para testes**, em `MiningConfig` (`DailyRewards`, `AutoSell`, `Contracts`).

- **Prêmio diário:** calendário de 7 dias contado por dia UTC no servidor. Entrar no
  dia seguinte mantém a sequência; pular um dia recomeça no dia 1; depois do dia 7
  o calendário volta ao 1, e a sequência total continua contando. Créditos: 100,
  200, 300, 500, 800, 1.200 e 2.000, multiplicados pelo bônus de venda (renascimentos).
  Fragmentos: +1 no dia 3 e +2 no dia 7.
- **Venda automática:** exceção à regra "com a mochila cheia, vender na estação".
  Liberada no **nível 5**, vende tudo ao encher, em qualquer lugar, por **80%** do
  valor (a Estação de Venda continua pagando 100%). Liga e desliga em Ajustes.
- **Contratos da Orion:** depois da campanha de ORBI, sempre 3 contratos ativos
  e diferentes entre si (mesmo tipo e alvo não se repetem), trocados ao concluir:
  - minerar 20 de um dos 3 melhores minérios que quebram em até 6 golpes com o
    poder atual (recompensa = valor de venda do lote + 1 Fragmento);
  - ganhar em vendas o valor de 2 mochilas cheias do melhor minério viável
    (recompensa = 25% da meta + 1 Fragmento);
  - abrir 2 ovos (2 Fragmentos).

## Loja de Fragmentos — 14/11/2026 (aprovada pelo usuário)

Uso dos Fragmentos Estelares: melhorias **permanentes**, compradas em qualquer lugar
pela aba Fragmentos da loja, **mantidas ao renascer** e salvas. Hipóteses para testes,
em `MiningConfig.Perks`:

| Melhoria | Efeito por nível | Níveis | Custo por nível (Fragmentos) |
| --- | --- | --- | --- |
| Bolsos Dimensionais | +10% de carga na mochila | 8 | 3, 5, 8, 12, 17, 24, 32, 42 |
| Contrato Premium | +5% de Créditos nas vendas | 8 | 3, 5, 8, 12, 17, 24, 32, 42 |
| Núcleo Estelar | +5% de poder de mineração | 8 | 3, 5, 8, 12, 17, 24, 32, 42 |

O bônus de vendas soma com o do renascimento; o de poder multiplica ferramenta e pet
(o treino continua somado depois); a carga arredonda para baixo.


## Versão publicável: áreas, vários pets e monetização — 15/12/2026 (pedido do usuário)

O usuário pediu uma versão publicável com monetização, substituindo a regra
"sem monetização no MVP". Decisões (valores em `MiningConfig` e `Monetization`):

- **Áreas desbloqueáveis:** Campo Inicial (livre), Minas do Leste (nível 2 + 1.000
  Créditos) e Abismo do Oeste (Leste + nível 3 + 18.000; era nível 5 e 15.000 até 29/12/2026). Mineração validada por área
  no servidor; barreiras físicas abertas só para quem liberou; quem entra sem permissão
  volta à entrada. Áreas não se perdem ao renascer.
- **Espaços de pet:** 1, 2 no nível 4 (GDD) e 3 no nível 8; bônus somados até +100%.
- **Monetização sem pagar para sortear:** nenhum ovo ou pet aleatório por Robux e
  nenhuma venda de Créditos (moeda dos ovos). Passes: VIP (+10% vendas), Espaços de Pet
  +2, Mochila Dimensional (+50% carga), Rastro Nebuloso (cosmético). Produtos: Pacote de
  Fragmentos (+5), Boost de Mineração e Boost de Créditos (×2 por 15 min, tempo corre
  só com o jogador online). Detalhes em `docs/MONETIZACAO.md`.

## Meteoros, veios dourados, postos e plantas dos planetas — 28/12/2026 (pedido do usuário)

O usuário pediu para continuar expandindo o jogo. Decisões tomadas a partir das queixas
do robô-jogador (docs/RELATORIO-JOGADOR.md); números em docs/BALANCEAMENTO.md:

- **Postos de venda** ao lado da mina central de Terra Nova, pagando 90%. A Estação
  continua com 100%, para a caminhada longa ter motivo.
- **Veio dourado:** ao quebrar um depósito, o próximo pode vir dourado para aquele jogador.
- **Meteoro cooperativo:** cai na cratera de cada mundo com jogadores. A vida é em golpes,
  dividida entre todos; o prêmio é individual e pede 8 golpes.
- **Campanha de 12 missões.** Quem já tinha terminado as cinco antigas continua na 8ª; as
  inseridas antes do transmissor não são cobradas dele.
- **Planta própria por planeta:** Vulkar com três frentes, Cryon com um lago em anel e
  Nebulon com uma avenida diagonal (`tools/planet_layout.py`).
- Nada disso é vendido por Robux.

## Top 50 global — 28/12/2026 (pedido do usuário)

Uma praça com três quadros em cada um dos onze mundos, perto do pouso, com a cara do mundo. O quarto, "Mais fundo", fica na placa ao
lado do elevador do Buraco, e o quinto, "Desafio do dia", só existe na janela (tecla T).

| Quadro | O que conta | Vence |
| --- | --- | --- |
| Mais ricos | Créditos ganhos em toda a vida (não o saldo) | o maior |
| Mais renascidos | número de renascimentos | o maior |
| Mais tempo de jogo | tempo com o jogador dentro do jogo | o maior |
| Mais fundo (29/12/2026) | andar mais fundo do Buraco Sem Fundo | o maior |
| Desafio do dia (30/12/2026) | melhor descida de hoje, com a mesma força para todos | o maior; recomeça todo dia |

- As medidas foram escolhidas para premiar jeitos diferentes de jogar: juntar, recomeçar e
  voltar sempre. São números que só o servidor calcula.
- **Mais tempo de jogo** (29/12/2026) entrou no lugar de "Mais rápidos", a pedido do usuário. Conta só o
  tempo online e é salvo com o progresso.
- Os quadros mostram pódio e lista que rola sozinha; o terminal (ou a tecla T) abre a lista completa,
  boa para celular, com a sua posição ou o que falta para entrar.
- Atualiza a cada 90 s. Quem está no servidor aparece com o valor do momento.
- O ranking não dá prêmio.

## Guardiões, rachadura, reforço e eventos — 29/12/2026 (pedido do usuário)

O usuário pediu para corrigir o que ainda atrapalhava os bots, deixar o jogo dinâmico e um pouco mais
difícil, e expandir. Decisões (números em `MiningConfig.luau` e em docs/BALANCEAMENTO.md):

- **Guardiões:** um chefão gigante por mundo, chamado no gongo da cratera. Vencer o de um mundo é exigido para
  comprar a licença do seguinte; o de Brainrot é o fim da campanha. A luta dura até 100 s. Ele bate de três jeitos,
  sempre avisados no chão antes: bolas que caem em círculos, onda no chão (pule) e varrida em leque. Levar um golpe
  derruba por 2 s; ninguém perde Créditos nem carga. Com 60% de vida ele ergue um escudo, que só cai quebrando três geradores.
- **Perder ensina:** cada derrota dá +25% de dano contra aquele guardião até vencer (no máximo seis vezes), para ninguém ficar preso.
- **Relíquia:** cada guardião vencido dá +5% de poder para sempre, ou +10% (dourada) vencendo sem levar golpe. Dá para repetir a
  luta em busca da dourada.
- **Em grupo:** quem estiver na arena entra na luta, a vida do guardião cresce por ajudante e cada um recebe o seu prêmio.
- **Rachadura:** em cada trio de depósitos do mesmo minério, um aparece rachado e recebe 1,5 vez o dano. Depois de três quebras ela pula
  para outro. Quem ignora minera como antes.
- **Reforço de ferramenta:** de +1 a +5, cada um com +4% de poder, pago em Créditos e feito em qualquer lugar pela Mochila. Abre com o Abismo do
  Oeste. Vale só para a ferramenta em uso e se perde ao trocar ou renascer. É a compra menor entre uma ferramenta e a próxima.
- **Pets repetidos:** eram estrelas; desde 31/12/2026 servem para a fusão (ver "Fusão de pets").
- **Eventos do servidor:** a cada 330 s, entre dois meteoros, um de cinco: Febre do Ouro, Chuva de Estrelas, Feira da Orion, Turbo Coletivo ou Hora do Estudo.
- **42 missões** (eram 20; hoje são 61): cada planeta tem abrir a licença, uma tarefa do mundo e o guardião.
- **Mais difícil:** ferramentas, mochilas, ovos e licenças de Vulkar em diante custam mais, e renascer triplica de preço a cada vez.
- Nada disso é vendido por Robux.

## Buraco Sem Fundo, Céu e expedições — 29/12/2026 (pedido do usuário)

O usuário pediu um jogo viciante, muito mais longo de zerar, maior e com surpresa. "Viciante" aqui é vontade de tentar só mais uma vez:
nada é vendido, nada pune quem some por uma semana e nenhuma carta sai por Robux. Números em `MiningConfig.luau`
(`Pit`, `Sky`, `Expeditions`) e em docs/BALANCEAMENTO.md.

- **Buraco Sem Fundo:** uma torre torta de madeira em cada um dos onze mundos, com um elevador para dentro do chão. Abre com as Minas do Leste. Cada
  descida é diferente: quebrar todas as pedras do andar antes do relógio acabar devolve segundos e o elevador desce mais um.
- **Seis tipos de andar:** Pedreira, Pedrinhas, Pedregulho (bata no ponto que brilha), Cofre (tesouro triplo), Desabamento (fuja da sombra) e, a cada
  25 andares, o **Rochedo**, um chefão de pedra com bigode e capacete.
- **Subir ou continuar?** A cada 5 andares o relógio para. O jogador escolhe uma de três cartas e segue, ou sobe com tudo. Se o tempo acabar, só metade do tesouro fica.
- **16 cartas** de três raridades, sorteadas na hora e válidas só naquela descida (Golpe em Eco, Amigo Imaginário, Tudo ou Nada, Golpe 67…). Às vezes a
  **Toupeira Toninha** propõe uma troca.
- **Sempre tem fim:** cada andar vencido na mesma descida endurece a pedra em 4%. A próxima começa 20 andares acima do recorde.
- **Perder ensina:** cada derrota para um Rochedo ainda não vencido dá +15% de força contra ele, até seis vezes.
- **Trava dos mundos:** além de nível, Créditos e guardião, a licença do planeta seguinte pede um andar (25 para Vulkar, 50 para Cryon, … 250 para Brainrot).
- **Núcleos:** a moeda do buraco. Só sai de lá e das expedições, e só serve para as constelações. Não é vendida.
- **Céu, constelações:** três desenhos de seis estrelas cada (Gato Maior: força; Toupeira do Norte: o buraco; Porquinho: riqueza). As estrelas valem para
  sempre, até depois de renascer, e fechar o desenho dá um bônus extra.
- **Céu, expedições:** pets fora de uso viajam por 15 minutos, 1, 4 ou 8 horas, também com o jogo fechado. O prêmio é combinado na saída e espera o tempo que for.
- **Céu, diário:** cada Rochedo guarda uma página do diário de quem cavou tudo aquilo. A última está no andar 300, onde a história do ORBI termina.
  Quem chega lá ganha +25% de poder e um cachecol que todos no servidor veem.
- **Fim da campanha:** passou de vencer o guardião de Brainrot para chegar ao andar 300. São **57 missões** (eram 42). Brainrot continua o último planeta,
  com os minérios mais fortes. Depois do 300 o buraco continua, valendo o quadro "Mais fundo".
- **Quarto quadro do Top 50:** "Mais fundo", na placa ao lado do elevador e na janela (tecla T).
- **Mais difícil:** licenças, ferramentas, mochilas, ovos e guardiões de Vulkar em diante ficaram mais caros ou mais fortes.
- Nada disso é vendido por Robux.

## O fim do Buraco, desafio do dia e som — 30/12/2026 (pedido do usuário)

O usuário pediu todas as melhorias sugeridas, **menos o Buraco em grupo**, que facilitaria demais a campanha. Regra desta entrega: nada
novo pode tornar a campanha mais fácil.

### Andares 251 a 300: a casa da Vó

O trecho final era o mais longo e o mais igual. Agora conta uma história e muda de regra três vezes, sem ficar mais leve:

- **Fila do Pão (a partir do 251):** quatro pedras com senha. Só quebra a da vez; bater fora da vez não tira nada.
- **Gelatina (a partir do 264):** cada uma, ao quebrar, vira duas menores.
- **Soneca (a partir do 278):** a pedra que ficar três segundos sem apanhar dorme e recupera vida. Pede foco em uma de cada vez.
- **Oito bilhetes na parede**, um a cada cinco andares, do 255 ao 295. Cada bilhete lido acrescenta um pedaço ao cachecol que todos veem.
- **O Rochedo do 300 é o porteiro** e conversa enquanto apanha.
- **Feijoada da Vó:** a partir do 250 ela telefona pedindo doze ingredientes, um por vez, de mundos já visitados. É um motivo para voltar a eles. Paga
  um punhado de Créditos; o prêmio de verdade é o chapéu Panela da Vó, no 12º.
- **"Mais força agora":** quando o tempo acaba, o resultado diz o que comprar para ficar mais forte: o que mais ajuda entre o que já cabe no bolso ou, se nada couber,
  a melhor compra por Crédito. Só informa.
- **61 missões** (eram 57): andar 260, três ingredientes, 275, 290, oito ingredientes, 300.

### Desafio do dia

- A mesma descida para todo mundo: mesmas pedras, mesmas cartas e a **mesma força**. Quem começou ontem compete com quem já zerou.
- Três tentativas por dia; vale a melhor. A regra muda a cada dia da semana: Dia da Fila, Dia do Eco, Relógio Nervoso, Dia da Gelatina, Chuva de Pedra, Dia 67
  e Carta Dobrada.
- **Não dá Núcleos, Créditos, recorde nem força.** Paga em Selos: um no andar 8, outro no 16 e outro no 26. Selos só servem para chapéus.
- **Sete chapéus**, à vista de todos: seis por Selos, somados ao longo dos dias, e a Panela da Vó. Selo não vence, e faltar um dia não tira nada.
- Quinto quadro do Top 50, que recomeça todo dia.

### Som, música e medição

- Cada mundo, o Buraco, a casa da Vó e as lutas têm uma melodia própria. A percussão entra quando o jogador minera, e a música acelera nos últimos dez segundos da descida.
- Música e efeitos se desligam separadamente em Ajustes. Troca por áudio de verdade em docs/AUDIO.md.
- O servidor conta onde as pessoas param e saem (docs/MEDICAO.md).

Nada disso é vendido por Robux.
