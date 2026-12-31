# Roadmap

## Etapa atual — Estrutura e ferramentas

- [x] Verificar o ambiente local.
- [x] Criar estrutura client/server/shared e configuração Rojo.
- [x] Registrar GDD e instruções de desenvolvimento.
- [x] Instalar e registrar a versão do Rojo CLI: 7.7.1.
- [x] Instalar o plugin Rojo correspondente no Studio via CLI.
- [x] Validar build com Rojo 7.7.1.
- [x] Validar sincronização com o Studio (confirmado pelo usuário).
- [x] Fazer teste mínimo de sincronização e execução, sem gameplay (mensagens cliente/servidor confirmadas).
- [ ] Confirmar conta, nome e visibilidade do GitHub com o usuário.
- [ ] Criar repositório remoto e enviar primeiro commit.

## Próximas etapas — Uma por vez, após definir cada entrega

1. Cenário Terra Nova: mapa ampliado (raio 250) com estilo cartunesco cósmico (cores vivas, ilhas, planetas, árvores de algodão-doce), instalações afastadas, caminhos de poeira estelar, portais, minas profundas e cenário gerado por tools/build_space_map.py (parte do commit af17020). Validação visual pendente no Studio.
2. Mineração por cliques e depósitos independentes por jogador: protótipo implementado; testes no Studio pendentes (docs/MINING-TEST.md).
3. Inventário por peso, venda e Créditos: implementados em memória; teste integrado no Studio pendente.
4. Ferramentas, mochilas e loja: 20 ferramentas, 20 Mochilas de Poeira Cósmica, 9 minérios e 6 pets em menu de loja; Minas Profundas no mapa (gerador em tools/build_space_map.py); teste no Studio pendente.
5. Estação de pets com OVNI em Terra Nova: 6 pets com bônus obtidos por gacha de ovos
   (chances visíveis, sorteio no servidor, primeiro pet garantido, abrir 3 e garantia
   de raro a cada 10); pets visíveis para todos.
   Fluxo de descoberta de Corgi e Coelho e segundo espaço de criatura pendentes.
6. Doze missões de ORBI, XP e níveis, Fragmentos Estelares, renascimento, placares,
   salvamento com DataStore e apresentação da Orion Scout no hangar: implementados
   (decisões no GDD, 08/11/2026); testes de regra em tests/progression.spec.luau;
   prêmio diário, venda automática (nível 5), contratos repetíveis, loja de Fragmentos,
   guia de objetivo, preferências salvas, modo de desempenho e analytics (funil
   e economia); validação no Studio pendente.
7. Interfaces: Design System 6.0 "Elegância Cósmica" (docs/UI-GUIDE.md): mundo noturno com
   céu galáctico, arte 3D própria para os 9 minérios, pets visíveis para todos,
   ferramentas na mão por família, interface escura com neon só como acento, botões 3D,
   tela de carregamento, HUD com cartão de próxima meta, prompts holográficos, placas
   de minério com golpes necessários, sons, mundo decorativo animado, Loja e menus
   refeitos; validação visual no Studio pendente. 
8. Versão publicável (15/12/2026): áreas desbloqueáveis com barreiras validadas no servidor,
   vários pets equipados, loja premium (passes e produtos com ProcessReceipt idempotente),
   boosts, tutorial curto, simulações de DataStore e recibos, `.rbxlx` gerado no CI.
   Pendências do usuário: IDs de passes/produtos, publicação e testes no Studio
   (roteiro em docs/RELATORIO-TESTES.md).
9. Expansão dos planetas (16/12/2026, docs/EXPANSAO-PLANETAS.md): Vulkar, Cryon e Nebulon
   como áreas liberadas no Hangar (nível + Créditos + área anterior), viagem validada no
   servidor, 9 minérios, 9 ferramentas, 9 mochilas, 9 pets e 3 ovos novos; teto de bônus
   de pets +500%. Balanceamento simulado em tools/simulate_economy.py (≈ 20–26 min por
   planeta, ≈ 1h40 até a última compra) e verificado em tests/balance.spec.luau.
   Testes no Studio pendentes.
10. Meteoros cooperativos, veios dourados, postos de venda nas minas, campanha de 12 missões
   e planta própria por planeta (28/12/2026): implementados e verificados no simulador
   (cenario_eventos, cenario_meteoro_perdido); testes no Studio pendentes.
11. Planeta Brainrot (28/12/2026), o último do mapa: 3 minérios, 4 ferramentas, 4 mochilas, 5 pets
   originais (1 Secreto), missões 13 e 14 e teto de bônus de +1.300%. Verificado no simulador;
   testes no Studio pendentes.
12. Lanchônia, Banhônia e Recreio (28/12/2026), entre Nebulon e Brainrot: 9 minérios, 12 ferramentas,
   12 mochilas, 15 pets originais (3 Secretos), 3 ovos e missões 13 a 15. Minérios com rosto, bichos nas
   ferramentas e mochilas antigas, estátuas que falam, pula-pulas e coleção por mundo na loja e na
   mochila. Brainrot continua o último; preços e poder dele subiram ≈ 1.000 vezes e o teto de bônus
   foi a +15.000%. Verificado no simulador; testes no Studio pendentes.
13. Top 50 global (28/12/2026): praça com três quadros em todos os mundos (mais ricos, mais renascidos e,
   desde 29/12, mais tempo de jogo) e janela com a lista completa. Campanha jogada por 100 bots no
   simulador (docs/RELATORIO-BOTS.md). Testes no Studio pendentes.
14. Mudanças sugeridas pelos bots (29/12/2026): segurar para minerar, minério de planeta com XP em dobro
   e Abismo do Oeste no nível 4. Testes no Studio pendentes.
15. Pixelônia, Pijâmia e Festolândia (29/12/2026), entre Recreio e Brainrot: 9 minérios, 12 ferramentas,
   12 mochilas, 15 pets originais (3 Secretos), 3 ovos, missões 16 a 18 e brinquedos sem recompensa
   (fliperama, pista de dança, gravidade baixa, bexigas e velas). Brainrot continua o último; preços e
   poder dele subiram e o teto de bônus dos pets foi a +125.000%. Verificado no simulador; testes no
   Studio pendentes.
16. Guardiões da galáxia (29/12/2026): onze chefões com relíquias, rachadura, reforço de ferramenta, estrelas de pet,
   cinco eventos do servidor, 42 missões e campanha mais longa. Verificado no simulador (cenario_guardiao, cenario_chuva,
   cenario_reforco) e com 100 bots; testes no Studio pendentes.
17. Buraco Sem Fundo (29/12/2026): descidas com cartas, Rochedos e recorde nos onze mundos, constelações, expedições de pets, diário da
   Vó Órbita, quadro "Mais fundo", 57 missões e campanha bem mais longa. Verificado no simulador (cenario_buraco) e com 100 bots;
   testes no Studio pendentes.
18. O fim do Buraco, desafio do dia, som e medição (30/12/2026): três andares novos do 251 ao 300, bilhetes, feijoada da Vó, 61 missões, descida diária
   igual para todos com chapéus e ranking próprio, trilha própria com vagas para IDs, contagens no painel do Roblox e botão TESTE no Studio. Buraco em grupo
   **recusado pelo usuário** (facilitaria a campanha). Verificado no simulador (cenario_fundo, cenario_desafio, cenario_conferencia) e com 100 bots;
   testes no Studio pendentes (docs/TESTE-RAPIDO-STUDIO.md).
19. OVNI de pets em cada mundo e tela limpa (31/12/2026), a pedido do usuário depois de 32 minutos de jogo no Studio (passeio automático 25 de 25 na
   versão anterior; ritmo aprovado). Mesmos ovos, preços e chances. Verificado no simulador (cenario_ovnis) e com 20 bots antes e depois.
20. Três OVNIs por mundo (31/12/2026), ideia do usuário: 33 OVNIs, 33 ovos (20 novos), cada um só com pets do mundo dele, abertos na própria nave,
   sem menu; linha que leva ao OVNI certo. Mesmos pets. Verificado no simulador (cenario_ovnis e cenario_ovnis_mundos) e com 20 bots antes e depois;
   testes no Studio pendentes.
21. Fusão de pets (31/12/2026), ideia do usuário: cinco repetidos viram um nível (Ouro, Cristal, Galáxia) na Máquina de Fusão de cada mundo; substitui
   as estrelas. Avisos, painéis e linha do guia passam a sobreviver à morte do personagem. Verificado no simulador (cenario_fusao e cenario_renascer) e
   com 40 bots antes e 40 depois; testes no Studio pendentes.
22. Renascer no mesmo mundo (31/12/2026), depois do teste do usuário no Studio (fusão aprovada). Verificado no simulador (cenario_renascer).
23. Testes em celular e multiplayer no Studio, balanceamento e Alpha 0.1.

## Fora do MVP

Planetas além de Terra Nova, os dez planetas atuais, pilotagem livre, evolução de criaturas, incubação
e sistemas avançados. Unicórnio permanece no catálogo futuro.
Os números do GDD são hipóteses para testes, não compromissos definitivos.

