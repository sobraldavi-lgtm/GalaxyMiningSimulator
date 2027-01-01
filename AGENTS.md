# Instruções de desenvolvimento

- Ler docs/GDD.md e ROADMAP.md antes de alterar o projeto.
- Trabalhar em português, em etapas pequenas, explicando decisões e validações.
- Fase atual: jogo público no Roblox para 16+ (versão 2026.12.31-5, aberto pelo usuário em 01/01/2027 UTC). Há progresso real de jogadores: mudança no salvamento precisa ler os dados antigos e ser testada antes; toda atualização vai por cima do mesmo jogo.
- Por decisão do usuário, depósitos renovam imediatamente após quebrar; manter intervalo de 0,2 s entre golpes do GDD.
- O cenário estático fica em src/world/terra-nova.project.json e sincroniza em Workspace/TerraNova.
- Editar o cenário gerenciado nos arquivos para preservar as alterações no Rojo. Mudar Position/Orientation e rodar `python3 tools/fechar_cenario.py` (grava o CFrame, sem o qual o arquivo pronto abre com o mapa empilhado); depois do build, `python3 tools/conferir_lugar.py`.
- Preservar mineração por cliques, viagens em naves e criaturas alienígenas colecionáveis.
- Escopo: Terra Nova com 3 áreas + 10 planetas (Vulkar, Cryon, Nebulon, Lanchônia, Banhônia, Recreio, Pixelônia, Pijâmia, Festolândia e, por último, Brainrot; docs/EXPANSAO-PLANETAS.md), 61 missões, onze guardiões (vencer o de um mundo abre a licença do seguinte), Buraco Sem Fundo (descidas com cartas; o andar também trava as licenças; o fim é o 300; não criar descida em grupo, por decisão do usuário), desafio do dia (sem prêmio na campanha), pedidos da Vó, constelações, expedições de pets, diário, rachadura, reforço de ferramenta, fusão de pets (cinco repetidos viram um nível: Ouro, Cristal, Galáxia; numa Máquina de Fusão em cada mundo, usada no próprio mapa e nunca num menu; `tools/build_fusao.py`, `FusionStand.client.luau`), eventos do servidor, veios dourados, meteoros, três OVNIs de pets por mundo, cada um com um ovo só de pets dali, aberto na própria nave e nunca num menu, por decisão do usuário (`tools/build_ovnis.py`, `EggStands.client.luau`) e Top 50 global em todos os mundos; monetização só com itens determinísticos (docs/MONETIZACAO.md).
- Cliente: entrada e apresentação; servidor: regras, recompensas, compras e dados.
- Nunca confiar no cliente para saldo, dano, inventário, bônus ou progresso.
- Não armazenar tokens, cookies Roblox, credenciais ou dados pessoais no Git.
- Scripts locais: *.client.luau; servidor: *.server.luau; módulos: *.luau.
- Tela limpa (pedido do usuário): o meio é do jogo; quatro teclas fixas, o resto no Menu; ver "Tela limpa" em docs/UI-GUIDE.md antes de pôr algo novo na HUD.
- Conteúdo em src/shared é replicado ao cliente; não colocar segredos nele.
- Não alterar o repositório Git pai em Documents. Executar Git na raiz deste projeto.
- Pedir confirmação antes de criar repositório remoto, publicar ou mudar sua visibilidade.
- Verificar JSON e caminhos; quando Rojo estiver instalado, executar rojo build.
- Validar alterações de comportamento no Studio e informar o que foi e não foi testado.
- Não implementar sistemas futuros ou mudar o balanceamento sem discutir o escopo.

