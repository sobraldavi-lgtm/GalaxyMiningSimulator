# Medição: onde as pessoas desistem

O servidor manda contagens para o painel do próprio Roblox. Não vai nome, texto nem nada para fora dele. O código está em `src/server/Telemetry.luau`.

**Só funciona no jogo publicado.** O Roblox não aceita esses eventos vindos do Studio, e os gráficos levam até 24 horas para aparecer.

## Onde olhar

[Creator Hub](https://create.roblox.com/dashboard/creations) → seu jogo → **Analytics**:

- **Funnel** mostra os dois funis do Buraco.
- **Explore** mostra os eventos personalizados. Escolha o evento, depois a conta (quantidade, média) e, em *Breakdown*, o campo.

## As perguntas e onde está a resposta

| Pergunta | Onde | Como ler |
| --- | --- | --- |
| Em que missão as pessoas saem? | Evento **Saída**, dividido pelo campo 1 | A missão com mais saídas é onde o jogo cansa. O valor é quantos minutos a visita durou |
| Saem de dentro do Buraco? | **Saída**, campo 3 | "No Buraco" ou "Na superfície" |
| Qual Rochedo derruba mais? | **Rochedo**, *média* do valor, campo 1 | 1 é vitória e 0 é derrota: média 0,30 quer dizer que 30% venceram. Só conta quem ainda não tinha vencido |
| Até onde vai uma descida? | Funil **Descida no Buraco** | Cada passo são mais 5 andares vencidos |
| Onde a campanha empaca? | Funil **Recorde no Buraco** | Andares 5, 25, 50 … 300. A maior queda entre dois passos é o problema |
| Como as descidas acabam? | **Fim da descida**, campo 1 | Subiu por escolha, tempo esgotado, desistiu no meio ou saiu do jogo |
| O desafio do dia pegou? | **Desafio do dia**, *usuários únicos* | Campo 1: regra do dia. Campo 2: qual tentativa |
| Gostam dos pedidos da Vó? | **Pedido da Vó**, campo 1 | Quantos entregam cada ingrediente |

O funil do tutorial e a economia de Créditos, que já existiam, continuam nas páginas **Funnel** e **Economy**.

## Quando agir

Espere uns 100 jogadores antes de mudar o equilíbrio. Com menos gente, um ou dois que saíram para jantar já mudam o gráfico.

- **Um Rochedo com média abaixo de 0,2:** está duro demais; baixe a força pedida naquele trecho (`Pit.Power`, em `MiningConfig.luau`).
- **Uma missão com mais que o dobro das saídas das vizinhas:** é longa ou confusa.
- **Muita gente saindo antes de 5 minutos:** o problema é o começo, não o fim.

## Limites

O Roblox aceita 120 eventos por minuto, mais 20 por jogador no servidor. O jogo usa no máximo metade disso; o que passar é descartado, sem afetar a partida.
