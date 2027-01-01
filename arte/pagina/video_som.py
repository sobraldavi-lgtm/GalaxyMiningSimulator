"""Trilha e efeitos do vídeo, feitos só com contas, e a montagem final.

A música usa as partituras do próprio jogo (Recreio e Brainrot, em src/client/MusicScore.luau),
por isso não tem direito autoral de terceiros. Uso: python3 arte/pagina/video_som.py <quadros> <saida.mp4>
"""
import pathlib, re, subprocess, sys, wave
import numpy as np

SR, STEP, TOTAL = 44100, 0.125, 18.0  # 120 batidas por minuto, quatro passos por batida
MAJOR = [0, 2, 4, 5, 7, 9, 11]
rng = np.random.default_rng(67)
mix = np.zeros((int(SR * (TOTAL + 0.5)), 2))
source = (pathlib.Path(__file__).parents[2] / "src/client/MusicScore.luau").read_text()


def track(name):
    text = source[source.index("\t" + name + " = {"):]
    bars = [re.findall(r'"([1-7a-g.]{16})"', text[text.index(part + " = {"):].split("} }")[0]) for part in "AB"]
    return bars[0], bars[1]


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


def degree(mark):
    return MAJOR["abcdefg".index(mark)] + 12 if mark.isalpha() else MAJOR[int(mark) - 1]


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


recreio, brain = track("Recreio"), track("Brainrot")
# Um compasso = 2 s. O quinto é o tema do 6-7, na hora em que o Brainrot aparece.
bars = [(recreio[0][0], 1), (recreio[0][2], 4), (recreio[0][3], 5), (recreio[0][1], 1), (brain[0][0], 4), (recreio[1][0], 1), (recreio[1][1], 4), (recreio[1][2], 5), (recreio[1][3], 1)]
for b, (melody, chord) in enumerate(bars):
    start, last = b * 2.0, b == len(bars) - 1
    root = MAJOR[chord - 1]
    third = MAJOR[(chord + 1) % 7] + (12 if chord + 1 >= 7 else 0)
    fifth = MAJOR[(chord + 3) % 7] + (12 if chord + 3 >= 7 else 0)
    for i, mark in enumerate(melody):
        if mark != ".":
            hold = 1.6 if last and i >= 8 else 0.34
            put(start + i * STEP, tone(degree(mark) + 12, hold, "square", fall=3 if hold > 1 else 7), 0.17, 0.15)
            put(start + i * STEP + 0.19, tone(degree(mark) + 12, 0.3, "bell", fall=9), 0.05, -0.5)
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

for cut in (2, 3.5, 5, 6.5, 8, 10, 13, 15):  # troca de cena
    put(cut - 0.16, whoosh(), 0.1)
for i in range(12):  # os gatos giram: notas subindo até a fusão
    put(10.5 + i / 12, tone([0, 4, 7, 12][i % 4] + 12 * (i // 4), 0.14, "bell", fall=14), 0.05 + i * 0.006, (-1) ** i * 0.4)
for i, n in enumerate((12, 16, 19, 24, 28, 31, 36)):  # o de Ouro aparece
    put(11.5 + i * 0.045, tone(n, 0.9, "bell", fall=4.5), 0.12, (-1) ** i * 0.3)
put(11.5, noise(0.5, 8, 6), 0.1)
for at in (13.0, 13.5):  # passos do Rochedo
    put(at, kick(), 0.5)
    put(at, noise(0.3, 14, 40), 0.3)

mix = np.tanh(mix * 1.25)
mix[int(SR * (TOTAL - 0.35)):] *= np.linspace(1, 0, len(mix) - int(SR * (TOTAL - 0.35)))[:, None] ** 1.5
mix = mix[: int(SR * TOTAL)] / np.abs(mix).max() * 0.84
frames, out = pathlib.Path(sys.argv[1]), sys.argv[2]
with wave.open(str(frames / "trilha.wav"), "wb") as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
    f.writeframes((mix * 32767).astype("<i2").tobytes())
if "--so-som" not in sys.argv:
    count = len(list(frames.glob("[0-9]*.jpg")))
    assert count == int(TOTAL * 30), f"faltam quadros: {count} de {int(TOTAL * 30)}"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-framerate", "30", "-i", str(frames / "%04d.jpg"), "-i", str(frames / "trilha.wav"),
        "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", out], check=True)
