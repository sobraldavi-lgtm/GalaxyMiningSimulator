# Teste rápido no Studio (20 minutos)

Nada deste jogo foi aberto no Roblox Studio até agora: tudo foi conferido em um simulador, que não mostra som, física nem o visual de verdade. Este roteiro cobre o que falta. A parte repetitiva um botão faz sozinho.

## 1. Abrir (2 min)

1. Abra `GalaxyMiningSimulator.rbxlx` no Roblox Studio.
2. Abra **View → Output**.
3. Aperte **Play**.

O Output precisa mostrar `[Galaxy] Versão …`. Se aparecer outra versão, ou nenhuma, é um arquivo antigo.

## 2. Passeio automático (3 min)

Quando a abertura terminar, clique em **TESTE**, no alto à direita. O botão só existe no Studio.

1. **Ir para o fim do jogo** empresta equipamento forte e abre os mundos. Seu progresso fica guardado e não muda.
2. **Passeio automático**: solte o mouse por uns 2 minutos. O jogo visita os 11 mundos, minera, abre os menus, desce no Buraco e volta.
3. No fim aparece um relatório. Clique nele, **Ctrl+A**, **Ctrl+C**, e cole na conversa.

Linhas com `FALHA` dizem o que não funcionou.

## 3. O que só uma pessoa percebe (12 min)

Anote sim ou não. Uma foto ajuda quando algo estiver estranho.

**Mineração**
- [ ] Clicar no minério funciona de primeira? Segurar o botão continua batendo?
- [ ] O personagem segura a ferramenta e a mochila do jeito certo?

**Mundos** (botão **Próximo mundo**)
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
