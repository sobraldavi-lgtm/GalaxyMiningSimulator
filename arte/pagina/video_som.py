"""Trilha e efeitos dos vídeos, feitos só com contas, e a montagem final.

A música usa as partituras do próprio jogo (src/client/MusicScore.luau); a ordem dos compassos e os
efeitos ficam em roteiros.json. Uso: python3 arte/pagina/video_som.py <quadros> <roteiro> [--so-som]
"""
import json, pathlib, re, subprocess, sys, wave
import numpy as np

here = pathlib.Path(__file__).parent
plan = json.loads((here / "roteiros.json").read_text())[sys.argv[2]]
SR, STEP, TOTAL = 44100, 0.125, float(plan["total"])  # 120 batidas por minuto, quatro passos por batida
rng = np.random.default_rng(67)
mix = np.zeros((int(SR * (TOTAL + 0.5)), 2))
source = (here.parents[1] / "src/client/MusicScore.luau").read_text()
scales = {}  # "local MAJOR, MINOR = { 0, 2, ... }, { 0, 2, ... }"
for names, lists in re.findall(r"^local ([A-Z]+(?:, [A-Z]+)*) = (\{ [\d, ]+ \}.*)$", source, re.M):
    scales.update(zip(names.split(", "), ([int(n) for n in re.findall(r"\d+", part)] for part in re.findall(r"\{([^}]*)\}", lists))))


def bar(mark):
    """Compasso de dois segundos. "Mundo:A1" = primeiro compasso da parte A; "Mundo:=notas:acorde" = compasso escrito aqui."""
    name, part, *own = mark.split(":")
    text = source[source.index("\t" + name + " = {"):]
    scale = scales[re.search(r"Scale = (\w+)", text)[1]]
    if part[0] == "=":
        return part[1:], int(own[0]), scale
    line = re.search(part[0] + r" = \{ Chords = \{([\d, ]+)\}, Melody = \{([^}]*)\}", text)
    return re.findall(r'"([^"]+)"', line[2])[int(part[1]) - 1], int(line[1].split(",")[int(part[1]) - 1]), scale


def put(at, sound, gain=1.0, pan=0.0):
    i = int(at * SR)
    sound = sound[: max(0, len(mix) - i)]
    mix[i:i + len(sound), 0] += sound * gain * (1 - max(0, pan))
    mix[i:i + len(sound), 1] += sound * gain * (1 + min(0, pan))


def tone(note, length, shape="square", attack=0.004, fall=6.0):
    t = np.arange(int(SR * length)) / SR
    f = 261.63 * 2 ** (note / 12)
    if shape == "square":  # quadrada suave: poucos harmônicos, sem chiado
        s = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 3, 5, 7)) * 0.8
    elif shape == "bell":
        s = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-9 * t) + 0.25 * np.sin(2 * np.pi * f * 4 * t)
    else:
        s = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t)
    end = np.clip((length - t) / 0.02, 0, 1)
    return s * np.minimum(1, t / attack) * np.exp(-fall * t) * end


def degree(mark, scale):
    return scale["abcdefg".index(mark)] + 12 if mark.isalpha() else scale[int(mark) - 1]


def kick():
    t = np.arange(int(SR * 0.22)) / SR
    return np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-28 * t)))) * np.exp(-15 * t)


def noise(length, fall, smooth=1):
    n = rng.standard_normal(int(SR * length))
    if smooth > 1:
        n = np.convolve(n, np.ones(smooth) / smooth, "same") * smooth ** 0.5
    else:
        n = np.diff(n, prepend=0) * 0.7
    return n * np.exp(-fall * np.arange(len(n)) / SR)


def whoosh(length=0.3):
    t = np.linspace(0, 1, int(SR * length))
    return noise(length, 0, 14) * np.sin(np.pi * t) ** 2


marks = plan["som"]["compassos"]
assert len(marks) * 2 == TOTAL, "cada compasso dura 2 segundos"
for b, (melody, chord, scale) in enumerate(map(bar, marks)):
    assert len(melody) == 16, marks[b]
    start, last = b * 2.0, b == len(marks) - 1
    root, third, fifth = (scale[(chord + n) % 7] + 12 * ((chord + n) // 7) for n in (-1, 1, 3))
    for i, mark in enumerate(melody):
        if mark != ".":
            hold = 1.6 if last and i >= 8 else 0.34
            put(start + i * STEP, tone(degree(mark, scale) + 12, hold, "square", fall=3 if hold > 1 else 7), 0.17, 0.15)
            put(start + i * STEP + 0.19, tone(degree(mark, scale) + 12, 0.3, "bell", fall=9), 0.05, -0.5)
    for i in range(16):
        at = start + i * STEP
        if last and i > 8:
            break
        if i % 4 == 0:
            put(at, kick(), 0.62)
            put(at, tone(root - 24, 0.3, "sine", fall=5), 0.34)
        if i % 8 == 4:
            put(at, noise(0.16, 24, 3), 0.15)
        if i % 4 == 2:
            put(at, noise(0.05, 80), 0.07, 0.3)
            for n in (root, third, fifth):
                put(at, tone(n, 0.16, "square", fall=13), 0.045, -0.25)
            put(at, tone(root - 12, 0.2, "sine", fall=8), 0.2)

for cut in [scene["from"] for scene in plan["cenas"][1:]] + [plan["fim"]]:  # troca de cena
    put(cut - 0.16, whoosh(), 0.1)
for kind, at, *more in plan["som"]["efeitos"]:
    if kind == "fusao":  # notas subindo enquanto os gatos giram, e o de Ouro aparece
        for i in range(12):
            put(at - 1 + i / 12, tone([0, 4, 7, 12][i % 4] + 12 * (i // 4), 0.14, "bell", fall=14), 0.05 + i * 0.006, (-1) ** i * 0.4)
        put(at, noise(0.5, 8, 6), 0.1)
    if kind in ("fusao", "brilho"):
        for i, n in enumerate((12, 16, 19, 24, 28, 31, 36)):
            put(at + i * 0.045, tone(n, 0.9, "bell", fall=4.5), 0.12 if kind == "fusao" else 0.07, (-1) ** i * 0.3)
    if kind == "sino":  # aparece um pet ou um mundo
        for i, n in enumerate((24, 31)):
            put(at + i * 0.07, tone(n, 0.6, "bell", fall=7), 0.09, 0.3 - i * 0.6)
    if kind == "passos":  # passos do Rochedo
        for step in (at, at + 0.5):
            put(step, kick(), 0.5)
            put(step, noise(0.3, 14, 40), 0.3)
    if kind == "vento":  # o elevador caindo
        t = np.linspace(0, 1, int(SR * (more[0] - at)))
        put(at, noise(more[0] - at, 0, 30)[: len(t)] * np.minimum(1, np.minimum(t * 12, (1 - t) * 30)) * (0.75 + 0.25 * np.sin(t * 40)), 0.055)

mix = np.tanh(mix * 1.25)
mix[int(SR * (TOTAL - 0.35)):] *= np.linspace(1, 0, len(mix) - int(SR * (TOTAL - 0.35)))[:, None] ** 1.5
mix = mix[: int(SR * TOTAL)] / np.abs(mix).max() * 0.84
frames, out = pathlib.Path(sys.argv[1]), str(here / plan["arquivo"])
with wave.open(str(frames / "trilha.wav"), "wb") as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
    f.writeframes((mix * 32767).astype("<i2").tobytes())
if "--so-som" not in sys.argv:
    count = len(list(frames.glob("[0-9]*.jpg")))
    assert count == int(TOTAL * 30), f"faltam quadros: {count} de {int(TOTAL * 30)}"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-framerate", "30", "-i", str(frames / "%04d.jpg"), "-i", str(frames / "trilha.wav"),
        "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", out], check=True)
