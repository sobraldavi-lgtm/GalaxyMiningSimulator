# Página do jogo no Roblox

Tudo pronto para copiar. As imagens usam os mapas, pets e ferramentas do próprio jogo, desenhados pelo simulador: as cores podem variar um pouco no Roblox.

| Arquivo | Onde vai | Tamanho |
| --- | --- | --- |
| `icone.png` | Ícone do jogo | 512×512 |
| `1-mundos.jpg` | Primeira imagem da página | 1920×1080 |
| `2-fusao.jpg` | Segunda imagem | 1920×1080 |
| `3-buraco.jpg` | Terceira imagem | 1920×1080 |
| `4-vertical.jpg` | TikTok, Reels, Shorts e status (textos e roteiros em [DIVULGACAO.md](DIVULGACAO.md)) | 1080×1920 |

## Nome

```
Galaxy Mining Simulator
```

## Descrição

```
⛏️ Quebre minérios, junte pets e viaje de nave por 11 mundos! Você começa com uma ferramenta simples em Terra Nova e vai até Brainrot, o último e mais forte.

🪐 11 MUNDOS: lava, gelo, lanche, banho, recreio, pixel, pijama, festa e mais
🐾 50 PETS: cada mundo tem 3 OVNIs com pets que só existem ali
🧬 FUSÃO: 5 pets iguais viram 1 melhor: Ouro, Cristal e Galáxia
👑 11 GUARDIÕES gigantes: vença cada um para abrir o caminho
🕳️ BURACO SEM FUNDO: escolha cartas e tente chegar ao andar 300
📅 DESAFIO DO DIA: a mesma descida para todo mundo
🏆 TOP 50 GLOBAL em todos os mundos

🎮 Clique ou segure para minerar. Funciona no computador e no celular, e o seu progresso fica salvo.

🥚 Os ovos usam Créditos ganhos jogando, e as chances aparecem antes de abrir.

Cuidado com o Rochedo. Ele leva o trabalho de porteiro muito a sério.
```

## Abrir ao público (caminho lido na documentação do Roblox, por resumos de busca)

1. **Configurações de publicação > Detalhes do jogo:** nome, descrição e gênero preenchidos.
2. **Configurações de publicação > Classificação de conteúdo > Obter uma classificação.** Para abrir só para 16 anos ou mais, a primeira pergunta basta:
   "o jogo tem conteúdo restrito por idade?" Resposta: **Não**. A classificação vira "O conteúdo pode variar".
3. **Configurações de publicação > Gerenciar público > Gerenciar acesso:** desligar **Amigos** para qualquer pessoa de 16+ entrar.

O questionário inteiro, abaixo, só é preciso para chegar também a menores de 16 (Kids e Select).
Fontes: https://create.roblox.com/docs/pt-br/production/promotion/content-ratings e https://create.roblox.com/docs/pt-br/production/publishing/publish-games-and-places

## Questionário de conteúdo completo

São sugestões pelo que existe no jogo na versão 2026.12.31-5. Quem responde e confirma é o dono da conta; se o texto da tela for diferente, vale o da tela.

| Assunto | Resposta | Por quê |
| --- | --- | --- |
| Violência | Sim, leve e repetida; sem sangue | Guardiões de brinquedo gigantes levam golpes de picareta e deixam o jogador tonto |
| Sangue | Não | Não existe |
| Medo | Não | O Monstro da Cama e os chefes são engraçados, sem susto |
| Humor grosseiro | Não | Banhônia tem pato, sabonete e papel higiênico, sem pum, arroto ou xixi |
| Palavrão, romance, álcool, cigarro | Não | Não existe |
| Apostas | Não | Não existe |
| Itens aleatórios pagos | Não | Ovos só usam Créditos ganhos jogando; Robux não compra Créditos, ovos nem sorte |
| Troca de itens entre jogadores | Não | Não existe |
| Espaço só para conversar, criação livre ou envio de mídia | Não | Não existe; só o chat normal do Roblox |

**Atenção:** o Boost de Créditos dobra o que se ganha nas vendas. A equipe do Roblox respondeu no fórum que bônus fixo de moeda, sem sorte, não conta como item aleatório pago
(https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622). Se a regra mudar, `Id = 0` em `src/shared/Monetization.luau` tira o boost da loja.
Nunca venda Créditos, ovos ou sorte por Robux sem rever esta resposta.

## Refazer as imagens

```bash
rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
python3 tools/simulador/simular.py arte/pagina/cenas.luau quadros
python3 tools/simulador/simular.py arte/pagina/cena_buraco.luau quadros-buraco && cp quadros-buraco/buraco.json quadros/
THREE_DIR=<pasta do three> node arte/pagina/montar.cjs quadros <Oswald-700.woff2>
```
