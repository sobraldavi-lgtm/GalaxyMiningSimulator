"""Gera em OGG as 14 faixas próprias do jogo, prontas para subir na sua conta do Roblox.

As partituras são as mesmas de src/client/MusicScore.luau (composição própria, sem amostras
de terceiros); aqui cada mundo ganha um instrumento sintetizado. Precisa de luau, numpy e
ffmpeg. Como usar os arquivos: docs/AUDIO.md.

    python3 tools/gerar_musicas.py pasta_de_saida [Faixa ...]
"""
import os, subprocess, sys, tempfile
from multiprocessing import Pool
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parents[1]
TAXA = 44100
DO = 523.25  # tom de referência da melodia (velocidade 1 = uma oitava acima)
# Instrumento da melodia, instrumento do acompanhamento e brilho do baixo.
TIMBRES = {
    "TerraNova": ("flauta", "dedilhado", 0.3), "Vulkar": ("serra", "dedilhado", 0.7), "Cryon": ("sino", "caixinha", 0.1),
    "Nebulon": ("flauta", "sino", 0.2), "Lanchonia": ("marimba", "dedilhado", 0.4), "Banhonia": ("bolha", "marimba", 0.2),
    "Recreio": ("xilofone", "dedilhado", 0.4), "Pixelonia": ("quadrada", "quadrada", 0.9), "Pijamia": ("caixinha", "flauta", 0.1),
    "Festolandia": ("metais", "marimba", 0.5), "Brainrot": ("quadrada", "marimba", 0.8), "Pit": ("sino", "dedilhado", 0.5),
    "Grandma": ("sanfona", "caixinha", 0.2), "Boss": ("metais", "serra", 1.0),
}
LUAU = """
local M = require("%s")
for name, track in pairs(M.Tracks) do
	local line = { name, tostring(M.stepSeconds(track)), tostring(M.stepsPerLoop(track)), tostring(track.Root) }
	for step = 0, M.stepsPerLoop(track) - 1 do
		for _, note in ipairs(M.at(track, step, true)) do
			table.insert(line, step .. ":" .. note.Layer .. ":" .. note.Speed .. ":" .. note.Volume)
		end
	end
	print(table.concat(line, "|"))
end
"""


def partituras():
    with tempfile.NamedTemporaryFile("w", suffix=".luau", dir=RAIZ / "tests", delete=False) as f:
        f.write(LUAU % "../src/client/MusicScore")
    try:
        saida = subprocess.run(["luau", f.name], capture_output=True, text=True, check=True).stdout
    finally:
        Path(f.name).unlink()
    for linha in saida.splitlines():
        nome, passo, total, tom, *notas = linha.split("|")
        yield nome, float(passo), int(total), int(tom), [(int(a), b, float(c), float(d)) for a, b, c, d in (n.split(":") for n in notas)]


def harmonicos(f, t, pesos):
    return sum(p * np.sin(2 * np.pi * f * k * t) for k, p in pesos if f * k < TAXA * 0.42)


def nota(tipo, f, dura):
    """Uma nota: onda × envelope. dura = segundos até o próximo som da mesma voz."""
    cauda = {"flauta": 0.25, "sanfona": 0.18, "serra": 0.15, "metais": 0.16, "quadrada": 0.08}.get(tipo)
    fim = dura + cauda if cauda else {"sino": 2.6, "caixinha": 1.6, "marimba": 0.7, "xilofone": 0.6, "bolha": 0.5, "dedilhado": 0.8}[tipo]
    t = np.arange(int(fim * TAXA)) / TAXA
    vibra = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.18) * 5, 0, 1)
    if tipo == "flauta":
        onda = harmonicos(f, t * vibra, [(1, 1), (2, 0.28), (3, 0.1), (4, 0.03)])
    elif tipo == "sanfona":
        onda = 0.5 * (harmonicos(f, t, [(k, 1 / k) for k in range(1, 9)]) + harmonicos(f * 1.006, t, [(k, 1 / k) for k in range(1, 9)]))
    elif tipo in ("serra", "metais"):
        brilho = 7 if tipo == "serra" else 10
        onda = 0.62 * sum(np.exp(-k * t * 1.1 / (dura + 0.2)) * np.sin(2 * np.pi * f * k * t * (vibra if tipo == "metais" else 1)) / k for k in range(1, brilho) if f * k < TAXA * 0.42)
    elif tipo == "quadrada":
        onda = 0.6 * harmonicos(f, t, [(k, 1 / k) for k in range(1, 16, 2)])
    elif tipo == "bolha":
        onda = np.sin(2 * np.pi * f * (t - 0.05 * np.exp(-t * 30)))
    else:
        parciais = {"sino": [(1, 1, 1.2), (2.76, 0.4, 2.6), (5.4, 0.18, 5)], "caixinha": [(1, 1, 2.4), (3.0, 0.3, 5), (6.2, 0.12, 11)],
                    "marimba": [(1, 1, 6), (3.93, 0.25, 16), (9.2, 0.07, 30)], "xilofone": [(1, 1, 8), (3, 0.4, 14), (6.1, 0.15, 26)],
                    "dedilhado": [(k, 1 / k ** 1.3, 3.2 + 1.8 * k) for k in range(1, 8)]}[tipo]
        onda = sum(p * np.exp(-q * t) * np.sin(2 * np.pi * f * k * t) for k, p, q in parciais if f * k < TAXA * 0.42)
    envelope = np.minimum(t / 0.006, 1)
    if cauda:
        envelope *= np.clip((fim - t) / cauda, 0, 1) * (0.7 + 0.3 * np.exp(-t * 4))
    elif tipo == "bolha":
        envelope *= np.exp(-t * 9)
    envelope *= np.clip((fim - t) / 0.02, 0, 1)
    return onda * envelope


def baixo(f, dura, brilho):
    fim = min(dura, 0.9) + 0.08
    t = np.arange(int(fim * TAXA)) / TAXA
    onda = np.sin(2 * np.pi * f * t) + brilho * 0.5 * harmonicos(f, t, [(2, 0.6), (3, 0.4), (4, 0.2), (5, 0.12)])
    return onda * np.minimum(t / 0.008, 1) * np.exp(-t * 2) * np.clip((fim - t) / 0.06, 0, 1)


def percussao(tipo, sorte):
    t = np.arange(int(0.32 * TAXA)) / TAXA
    ruido = sorte.uniform(-1, 1, len(t))
    agudo = np.diff(ruido, prepend=0)
    if tipo == "Kick":
        return np.sin(2 * np.pi * (48 * t + 3.2 * (1 - np.exp(-t * 32)))) * np.exp(-t * 13)
    if tipo == "Snare":
        return 0.5 * agudo * np.exp(-t * 20) + 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 26)
    return 0.55 * np.diff(agudo, prepend=0) * np.exp(-t * 60)


def compor(nome, passo, total, tom, notas):
    lider, apoio, brilho = TIMBRES[nome]
    melodia = DO if tom >= 5 else DO * 2  # nos tons altos a melodia desce uma oitava para não ficar estridente
    volta = int(round(total * passo * TAXA))
    mesa = np.zeros((volta + 4 * TAXA, 2))
    sorte = np.random.default_rng(67)
    for camada, ganho, lado in (("Melody", 1.0, 0.0), ("Arp", 1.5, 0.45), ("Bass", 0.85, 0.0), ("Kick", 0.7, 0.0), ("Snare", 1.0, -0.12), ("Hat", 1.4, 0.25)):
        fila = [n for n in notas if n[1] == camada]
        for i, (onde, _, velocidade, volume) in enumerate(fila):
            proxima = fila[(i + 1) % len(fila)][0]
            dura = min(((proxima - onde) % total or total) * passo, 1.4) * 0.92
            if camada == "Melody":
                som = nota(lider, melodia * velocidade, dura)
            elif camada == "Arp":
                som = nota(apoio, DO * 2 * velocidade, min(dura, 0.5))
            elif camada == "Bass":
                som = baixo(DO * velocidade, dura, brilho)
            else:
                som = percussao(camada, sorte)
            inicio = int(round(onde * passo * TAXA))
            pan = lado * (1 if i % 2 else -1) if camada == "Arp" else lado
            som = som * volume * ganho
            mesa[inicio:inicio + len(som), 0] += som * (1 - max(pan, 0))
            mesa[inicio:inicio + len(som), 1] += som * (1 + min(pan, 0))
    # Eco em dois tempos e sala curta; as caudas que passam do fim voltam para o começo (laço sem emenda).
    def laco(x):
        y = x[:volta].copy()
        resto = x[volta:]
        y[:len(resto)] += resto
        return y
    seco = laco(mesa)
    molhado = np.zeros_like(seco)
    for k, (batidas, forca) in enumerate(((3, 0.26), (6, 0.14), (9, 0.07))):
        molhado += forca * np.roll(seco, int(batidas * passo * TAXA), axis=0)[:, ::(-1 if k % 2 else 1)]
    impulso = sorte.normal(size=(int(1.1 * TAXA), 2)) * np.exp(-np.arange(int(1.1 * TAXA)) / TAXA * 5.5)[:, None]
    n = len(seco)
    sala = np.fft.irfft(np.fft.rfft(seco, axis=0) * np.fft.rfft(impulso, n, axis=0), n, axis=0)
    sala *= 0.16 * np.sqrt((seco ** 2).mean() / max((sala ** 2).mean(), 1e-12))
    som = seco + molhado * 0.6 + sala
    som = np.tanh(som / np.percentile(np.abs(som), 99.7) * 0.75)
    return som


def gravar(pedido):
    pasta, (nome, passo, total, tom, notas) = pedido
    som = compor(nome, passo, total, tom, notas)
    destino = pasta / f"GalaxyMining_{nome}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(TAXA), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                    "-metadata", f"title=Galaxy Mining - {nome}", str(destino)], input=(som * 0.8).astype(np.float32).tobytes(), check=True)
    rms = 20 * np.log10(np.sqrt((som ** 2).mean()) * 0.8)
    return f"{destino.name}: {len(som) / TAXA:.1f} s, volume médio {rms:.1f} dB"


def main():
    pasta = Path(sys.argv[1] if len(sys.argv) > 1 else "musicas")
    pasta.mkdir(parents=True, exist_ok=True)
    quais = set(sys.argv[2:])
    pedidos = [(pasta, faixa) for faixa in sorted(partituras()) if not quais or faixa[0] in quais]
    with Pool(max(1, (os.cpu_count() or 2) // 2)) as grupo:
        for linha in grupo.imap(gravar, pedidos):
            print(linha)


if __name__ == "__main__":
    main()
