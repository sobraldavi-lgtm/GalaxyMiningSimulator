# Som e música

O jogo já toca sozinho, sem nenhum ID: cada mundo tem uma melodia própria, tocada nota por nota com três sons que vêm dentro do Roblox. O timbre é simples, de videogame antigo. Para ficar com cara de jogo pronto, troque por arquivos de áudio. Há dois caminhos.

## Caminho 1: subir as músicas prontas do jogo

`tools/gerar_musicas.py` grava as mesmas 14 melodias em arquivos `.ogg`, com um instrumento para cada mundo. São composições deste projeto, sem amostras de outras pessoas.

```bash
python3 tools/gerar_musicas.py musicas
```

(Precisa de `luau`, `numpy` e `ffmpeg`. Se você recebeu o pacote `musicas-galaxy.zip`, este passo já está feito.)

1. Abra o [Creator Dashboard](https://create.roblox.com/dashboard/creations), entre em **Development Items → Audio** e clique em **Upload Asset**. Suba com a mesma conta, ou grupo, que é dona do jogo.
2. Espere a moderação do Roblox aprovar.
3. Copie o ID de cada áudio para `src/shared/AudioConfig.luau`:

```lua
Vulkar = { Id = 0, Volume = 0.4 }, -- troque o 0 pelo ID
```

O envio é gratuito: 100 áudios a cada 30 dias, ou 2.000 com a identidade verificada. Aceita `.mp3`, `.ogg`, `.wav` e `.flac` de até 20 MB e 7 minutos ([regras do Roblox](https://create.roblox.com/docs/audio/assets)).

| Arquivo | Onde toca |
| --- | --- |
| `TerraNova`, `Vulkar`, `Cryon`, `Nebulon`, `Lanchonia`, `Banhonia`, `Recreio`, `Pixelonia`, `Pijamia`, `Festolandia`, `Brainrot` | No mundo de mesmo nome |
| `Pit` | Buraco Sem Fundo |
| `Grandma` | Buraco, andares 276 a 300 |
| `Boss` | Guardiões e Rochedos |

## Caminho 2: escolher na loja do Roblox

No Studio, abra **Toolbox → Creator Store → Audio**, ouça, clique com o botão direito e escolha **Copy Asset ID**. Cole o número no mesmo lugar. O áudio precisa ser público.

Os efeitos (`Effects`, no mesmo arquivo) funcionam igual: golpe, pedra quebrando, prêmio, telefone da Vó e outros.

## O que acontece se um ID der errado

A trilha própria continua tocando, e no Studio o Output diz qual faixa não carregou. Nenhum ID foi inventado: todos começam em 0.

## Volumes

- `MusicVolume` e `EffectsVolume`: volume geral de cada grupo.
- `Volume` de cada linha: ajuste fino de uma faixa.
- O jogador desliga música e efeitos separadamente em **Ajustes**.

## Para ouvir no Studio

Botão **TESTE → Ouvir as músicas**: cada toque passa para a próxima faixa.

## O que foi conferido e o que não foi

Conferido por programa: compassos do tamanho certo, melodia e acordes no mesmo tom (pelo menos 90% das batidas), nenhuma melodia repetida, volume sem distorção e começo e fim sem estalo. **Ninguém ouviu ainda.** Gosto, volume contra os efeitos e o timbre dentro do Roblox dependem do seu ouvido.
