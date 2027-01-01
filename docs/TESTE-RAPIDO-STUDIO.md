# Teste rápido no Studio (20 minutos)

O jogo foi aberto no Roblox Studio duas vezes, em 30/12/2026: a cena de entrada travou e, depois, o arquivo pronto abriu com o mapa empilhado (os dois já corrigidos). O resto só foi conferido em um simulador, que não mostra som, física nem o visual de verdade. Este roteiro cobre o que falta. A parte repetitiva um botão faz sozinho.

## 1. Abrir (2 min)

Escolha um dos dois jeitos:

- **Arquivo pronto (mais simples):** abra `GalaxyMiningSimulator.rbxlx` no Roblox Studio e não conecte o Rojo.
- **Seu lugar, com o Rojo:** atualize a pasta do projeto, reinicie `rojo serve`, clique em **Connect** e aceite as mudanças. Na primeira vez a lista traz muitas remoções dentro de TerraNova e Planets: são peças de versões antigas.

Depois abra a **Saída** (Output) e aperte **Play**. A primeira linha do jogo precisa ser `[Galaxy] Versão 2026.12.31-5`. Se aparecer outra versão, ou nenhuma, é um arquivo antigo.

## 2. Passeio automático (3 min)

Quando a abertura terminar, clique em **TESTE**, no alto à direita. O botão só existe no Studio.

1. **Ir para o fim do jogo** empresta equipamento forte e abre os mundos. Seu progresso fica guardado e não muda.
2. **Passeio automático**: solte o mouse por uns 2 minutos e **não troque de janela**. Em segundo plano o Studio fica a 15 quadros por segundo. O jogo visita os 11 mundos, minera, abre os menus, desce no Buraco e volta.
3. No fim aparece um relatório. Clique nele, **Ctrl+A**, **Ctrl+C**, e cole na conversa.

Linhas com `FALHA` dizem o que não funcionou.

## 3. O que só uma pessoa percebe (12 min)

Anote sim ou não. Uma foto ajuda quando algo estiver estranho.

**Mineração**
- [ ] Clicar no minério funciona de primeira? Segurar o botão continua batendo?
- [ ] O personagem segura a ferramenta e a mochila do jeito certo?

**Tela** (novidade desta versão)
- [ ] Dá para ver o jogo no meio da tela, sem nada em cima do boneco e do minério?
- [ ] O chat fica embaixo à direita, longe dos Créditos? A tecla **Tab** abre a lista de jogadores?
- [ ] A tecla **N** abre e fecha o Menu com as outras teclas?
- [ ] Sentiu falta de alguma informação que sumiu?

**Mundos** (botão **Próximo mundo**)
- [ ] Dá para achar os três OVNIs de pets a partir do pouso? Ao chegar perto, o painel aparece ao lado do ovo, sem tampar o ovo nem o seu personagem?
- [ ] **E** abre 1 ovo e **F** abre 3? Sem Créditos, as teclas ficam cinza?
- [ ] Em **Mochila > Pets**, tocar num pet que falta mostra a linha laranja até o OVNI certo? E se for de outro mundo, até a nave e depois até o OVNI?
- [ ] **Máquina de Fusão** (toque antes em **Ir para o fim do jogo**: o perfil emprestado já vem com repetidos): em **Mochila > Pets**, "Ir à Máquina de Fusão" mostra o
      caminho? Os repetidos giram em volta da câmara e **E** funde? Dá para ver o pet novo nascer, sem o painel tampar? Ele aparece dourado ao seu lado?
- [ ] **Morrer e voltar:** em outro mundo, aperte **Esc > Redefinir personagem**. Você volta nesse mesmo mundo? Depois, os avisos de vender, da loja e dos OVNIs ainda aparecem? A linha laranja ainda mostra o caminho?
- [ ] O jogo ficou mais lento com as naves e a máquina? (o relatório do passeio mostra o fps de cada mundo; em 30/12/2026, Terra Nova fez 31 e os outros de 35 a 48)
- [ ] Algum mundo está escuro, claro demais ou com peça flutuando?
- [ ] Alguma parede deixa atravessar ou cair do mapa?

**Buraco** (botão **Ir para o Buraco**, com o perfil do fim do jogo)
- [ ] O elevador desce sem tremer?
- [ ] Fila do Pão: dá para ler os números e saber qual é a vez?
- [ ] Gelatina: dá para entender que uma vira duas?
- [ ] Soneca: dá para perceber que a pedra esquecida dormiu?
- [ ] O tempo aperta sem parecer injusto?

**Desafio do dia** (botão azul na entrada do Buraco)
- [ ] A regra de hoje ficou clara?
- [ ] O chapéu aparece direito na cabeça?

**Som** (botão **Ouvir as músicas**)
- [ ] Alguma música incomoda? Qual?
- [ ] A música cobre os efeitos, ou o contrário?

**Celular** (Test → Device, escolha um telefone; teste em pé e deitado)
- [ ] Dá para apertar tudo com o dedão?
- [ ] Algum texto está cortado?

## 4. Fechar (1 min)

Clique em **TESTE → Voltar ao meu progresso** e pare o Play. Envie o relatório e as respostas.

## Antes de publicar

- Salvamento: ative **Game Settings → Security → Enable Studio Access to API Services** para testar no Studio. O Studio usa um armazenamento separado do jogo real.
- Dois jogadores: **Test → Local Server → 2 players**, e confira se um vê o chapéu, o cachecol e o recorde do outro.
- A lista completa está em `docs/RELATORIO-TESTES.md`.
