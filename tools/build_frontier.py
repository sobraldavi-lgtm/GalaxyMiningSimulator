#!/usr/bin/env python3
"""Direção de arte 9 de Terra Nova: "turno da noite na fronteira".

Uso (na raiz do projeto): python3 tools/build_frontier.py
Pode rodar quantas vezes quiser: o resultado é sempre o mesmo.
- Escreve src/world/terra-nova-frontier.project.json: serra atrás da mina, torre de
  poço, tanques, contêineres, guindaste, antena, silos e mastros de holofote.
- Ajusta os mapas existentes: chão de regolito quente, postes com luminária no
  lugar das bolas, árvores de copa chata; retira brinquedos (foguetinhos,
  planetas em pedestal, estrelas) e enfeites flutuantes.
- Refaz a nave Orion Scout do Hangar (a cutscene de entrada clona esse modelo).
Só visual: depósitos, terminais, prompts, plataformas, caminhos e placas não mudam.
"""
import json, math, random, re, zlib
from pathlib import Path

W = Path(__file__).resolve().parents[1] / "src/world"
ORANGE, BONE, GRAPH, CHAR = "#E8641A", "#E2D8C3", "#2C3236", "#1B1E21"
MUSTARD, BRICK, TEAL, STEEL = "#D9A62A", "#A83A28", "#2F7F86", "#6B7176"
ROCK, ROCK_D, ROCK_L, SODIUM = "#6A5040", "#4A392F", "#8A6A54", "#FFB36B"
rng = random.Random(909)


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def shade(h, k):
    c = rgb(h) if isinstance(h, str) else h
    return [round(max(0, min(1, v * (1 + k))), 3) for v in c]


def vary(name, h, amount=0.06):
    """Variação fixa por nome: a mesma peça sai sempre com o mesmo tom."""
    return shade(h, (zlib.crc32(name.encode()) % 1000 / 1000 - 0.5) * 2 * amount)


def part(size, pos, color, mat="Metal", rot=None, shape=None, solid=False, cls="Part", t=0, shadow=True, **filhos):
    p = {"Anchored": True, "Size": [round(max(v, 0.05), 3) for v in size], "Position": [round(v, 3) for v in pos],
         "Color": color if isinstance(color, list) else [round(v, 3) for v in rgb(color)], "Material": mat,
         "CanCollide": solid, "CanTouch": False, "CanQuery": False, "CastShadow": shadow}
    if cls == "Part":
        p["TopSurface"] = p["BottomSurface"] = "Smooth"
    if rot and any(rot):
        p["Orientation"] = [round(v, 3) for v in rot]
    if shape:
        p["Shape"] = shape
    if t:
        p["Transparency"] = t
    return {"$className": cls, "$properties": p, **filhos}


def lamp(color=SODIUM, alcance=26, brilho=1.1):
    return {"$className": "PointLight", "$properties": {"Color": [round(v, 3) for v in rgb(color)], "Range": alcance,
                                                        "Brightness": brilho, "Shadows": False}}


def painel(face, texto, cor=BONE, fundo=None, ppi=24):
    rotulo = {"$className": "TextLabel", "$properties": {
        "Size": {"UDim2": [[1, 0], [1, 0]]}, "BackgroundTransparency": 0 if fundo else 1,
        "BackgroundColor3": [round(v, 3) for v in rgb(fundo or CHAR)], "BorderSizePixel": 0, "Text": texto,
        "TextColor3": [round(v, 3) for v in rgb(cor)], "TextScaled": True,
        "FontFace": {"Font": {"family": "rbxasset://fonts/families/Oswald.json", "weight": "Bold", "style": "Normal"}}}}
    return {"$className": "SurfaceGui", "$properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": ppi,
            "LightInfluence": 1, "MaxDistance": 260}, "Texto": rotulo}


def girado(x, z, yaw):
    a = math.radians(yaw)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


class Grupo(dict):
    """Pasta com peças em coordenadas locais (origem + giro em Y)."""

    def __init__(self, x=0, z=0, yaw=0, y=0.5):
        super().__init__({"$className": "Folder"})
        self.o, self.yaw, self.n = (x, y, z), yaw, 0

    def add(self, nome, size, pos, color, mat="Metal", rot=(0, 0, 0), **k):
        gx, gz = girado(pos[0], pos[2], self.yaw)
        # Orientation = Ry·Rx·Rz: somar o giro do grupo ao Y é exato.
        r = [rot[0], rot[1] + self.yaw, rot[2]]
        self.n += 1
        chave = f"{nome}{self.n}"
        self[chave] = part(size, (self.o[0] + gx, self.o[1] + pos[1], self.o[2] + gz),
                           vary(chave, color) if isinstance(color, str) and k.pop("tom", True) else color, mat, r, **k)
        return self[chave]

    def barra(self, nome, a, b, grossura, color, mat="Metal", **k):
        """Barra reta entre dois pontos locais (eixo Y da peça)."""
        d = [b[i] - a[i] for i in range(3)]
        L = math.sqrt(sum(v * v for v in d))
        # Orientação que leva +Y para d: Ry(yaw)·Rx(pitch).
        pitch = math.degrees(math.acos(max(-1, min(1, d[1] / L))))
        yaw = math.degrees(math.atan2(d[0], d[2])) if abs(d[0]) + abs(d[2]) > 1e-6 else 0
        return self.add(nome, (grossura, L, grossura), [(a[i] + b[i]) / 2 for i in range(3)], color, mat, (pitch, yaw, 0), **k)

    def cil(self, nome, alt, diam, pos, color, mat="Metal", **k):
        return self.add(nome, (alt, diam, diam), pos, color, mat, (0, 0, 90), shape="Cylinder", **k)


# ---------- Marcos ----------
def torre_de_poco(x, z, yaw):
    g = Grupo(x, z, yaw)
    H = 40
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.barra("Perna", (sx * 7, 0, sz * 7), (sx * 2.6, H, sz * 2.6), 1.3, ORANGE)
            g.add("Sapata", (3.4, 1.6, 3.4), (sx * 7, 0.6, sz * 7), "#7D7870", "Concrete")
    for i in range(4):
        y0, y1 = i * H / 4, (i + 1) * H / 4
        r0, r1 = 7 - 4.4 * i / 4, 7 - 4.4 * (i + 1) / 4
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            g.barra("Cinta", (a[0] * r1, y1, a[1] * r1), (b[0] * r1, y1, b[1] * r1), 0.7, GRAPH)
            g.barra("Diagonal", (a[0] * r0, y0, a[1] * r0), (b[0] * r1, y1, b[1] * r1), 0.45, GRAPH)
    g.add("Plataforma", (10, 0.6, 10), (0, H + 0.3, 0), GRAPH, "DiamondPlate")
    for s in (-1, 1):
        # Roldanas gêmeas: aro, miolo e cubo.
        for diam, larg, cor in ((8.4, 0.7, MUSTARD), (7, 0.9, CHAR), (1.6, 1.4, BONE)):
            g.add("Roldana", (larg, diam, diam), (s * 2.2, H + 5, 0), cor, shape="Cylinder")
        g.barra("Mancal", (s * 2.2, H + 0.6, -3.4), (s * 2.2, H + 5, 0), 0.6, ORANGE)
        g.barra("Mancal", (s * 2.2, H + 0.6, 3.4), (s * 2.2, H + 5, 0), 0.6, ORANGE)
        g.barra("Cabo", (s * 2.2, 2, 0), (s * 2.2, H + 5, 4), 0.14, CHAR)
        g.barra("Estai", (s * 2.2, H + 5, -4), (s * 3, 6, -21), 0.18, CHAR)
    g.add("CasaDoGuincho", (11, 7, 8), (0, 3.5, -22), BONE, solid=True)
    g.add("Telhado", (12, 0.6, 9.4), (0, 7.4, -22), ORANGE, rot=(0, 0, 3))
    g.add("Porta", (3, 4.6, 0.2), (-2, 2.3, -17.9), CHAR)
    g.add("Janela", (3, 1.6, 0.2), (2.6, 4.2, -17.9), SODIUM, "Neon", shadow=False)
    g.add("Placa", (7.5, 3, 0.3), (0, 27, 4.6), BONE, Rotulo=painel("Back", "POÇO 01", "#1A1C1E", BONE))
    g.add("Farol", (1, 1, 1), (0, H + 10.2, 0), BRICK, "Neon", shape="Ball", shadow=False, Light=lamp("#FF5A3C", 30, 1.5))
    g.barra("Antena", (0, H + 0.6, 0), (0, H + 9.8, 0), 0.3, CHAR)
    for s in (-1, 1):
        g.add("Refletor", (1.6, 1, 1), (s * 4, 20, 5), SODIUM, "Neon", rot=(-30, 0, 0), shadow=False, Light=lamp(alcance=44, brilho=1.6))
    return g


def tanque(g, x, z, r, h, cor, numero):
    g.cil("Base", 0.8, r * 2 + 1.4, (x, 0.4, z), "#7D7870", "Concrete")
    g.cil("Corpo", h, r * 2, (x, 0.8 + h / 2, z), cor, solid=True)
    g.cil("Faixa", 1.4, r * 2 + 0.12, (x, 0.8 + h * 0.72, z), ORANGE)
    for f in (0.25, 0.5):
        g.cil("Aro", 0.3, r * 2 + 0.3, (x, 0.8 + h * f, z), GRAPH)
    g.cil("Tampa", 0.6, r * 1.7, (x, h + 1.1, z), GRAPH)
    g.cil("Respiro", 1.6, 1, (x + r * 0.4, h + 2, z), STEEL)
    for s in (-0.55, 0.55):
        g.add("Escada", (0.18, h, 0.18), (x + s, 0.8 + h / 2, z + r + 0.35), MUSTARD)
    for i in range(int(h // 1.6)):
        g.add("Degrau", (1.1, 0.12, 0.12), (x, 1.6 + i * 1.6, z + r + 0.35), MUSTARD, shadow=False)
    g.add("Numero", (2.6, 2.2, 0.15), (x - r * 0.5, 0.8 + h * 0.45, z + r * 0.9), BONE, rot=(0, -28, 0),
          Rotulo=painel("Back", numero, "#1A1C1E", BONE))


def tancagem(x, z, yaw):
    g = Grupo(x, z, yaw)
    tanque(g, -8, 0, 5, 12, BONE, "T-01")
    tanque(g, 4, -3, 5, 15, STEEL, "T-02")
    tanque(g, 14, 2, 3.6, 9, BONE, "T-03")
    g.add("Tubo", (24, 1, 1), (2, 2.4, 7), ORANGE, shape="Cylinder")
    g.add("Tubo", (24, 0.7, 0.7), (2, 3.7, 7.6), STEEL, shape="Cylinder")
    for px in (-9, -1, 7, 13):
        g.add("Apoio", (0.5, 4, 1.8), (px, 1.8, 7.2), GRAPH)
        g.add("Flange", (0.4, 1.5, 1.5), (px + 1, 2.4, 7), CHAR, shape="Cylinder")
    for px, pz in ((-8, 5), (4, 2)):
        g.barra("Ramal", (px, 2.4, 7), (px, 2.4, pz), 0.8, ORANGE)
    return g


def conteiner(g, x, y, z, yaw, cor, codigo):
    a = Grupo(g.o[0] + girado(x, z, g.yaw)[0], g.o[2] + girado(x, z, g.yaw)[1], g.yaw + yaw, g.o[1] + y)
    a.add("Caixa", (13, 5.2, 5.4), (0, 2.8, 0), cor, solid=True)
    for i in range(9):
        for s in (-1, 1):
            a.add("Nervura", (0.5, 4.5, 0.25), (-5.6 + i * 1.4, 2.8, s * 2.75), shade(cor, -0.14), shadow=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a.add("Quina", (0.6, 5.6, 0.6), (sx * 6.4, 2.8, sz * 2.6), GRAPH, shadow=False)
    a.add("Etiqueta", (4, 1.6, 0.1), (2.6, 3.7, 2.95), BONE, shadow=False, Rotulo=painel("Back", codigo, "#1A1C1E", BONE))
    a.add("Trava", (0.2, 4.4, 0.2), (6.6, 2.8, 0.6), STEEL, shadow=False)
    a.add("Trava", (0.2, 4.4, 0.2), (6.6, 2.8, -0.6), STEEL, shadow=False)
    return a


def patio(x, z, yaw):
    g = Grupo(x, z, yaw)
    itens = [(0, 0, 0, 2, ORANGE, "ORI 114"), (0, 0, 7, -3, TEAL, "ORI 207"), (1, 5.5, 3, 5, BONE, "ORI 031"),
             (15.5, 0, 2, 84, BRICK, "ORI 455")]
    for i, (cx, cy, cz, yw, cor, cod) in enumerate(itens):
        g[f"Conteiner{i}"] = conteiner(g, cx, cy, cz, yw, cor, cod)
    return g


def guindaste(x, z, yaw):
    g = Grupo(x, z, yaw)
    for s in (-1, 1):
        for d in (-1, 1):
            g.barra("Perna", (s * 13, 0, d * 5), (s * 12, 22, d * 1.4), 1.1, MUSTARD)
        g.add("Trilho", (2, 0.5, 15), (s * 13, 0.2, 0), GRAPH)
        g.barra("Trava", (s * 12.6, 9, -3.4), (s * 12.6, 9, 3.4), 0.6, GRAPH)
    g.add("Viga", (36, 1.6, 1.4), (3, 22.6, -1.2), MUSTARD)
    g.add("Viga", (36, 1.6, 1.4), (3, 22.6, 1.2), MUSTARD)
    for i in range(8):
        g.add("Listra", (1, 1.65, 0.06), (-12 + i * 4, 22.6, 1.94), CHAR, rot=(0, 0, 28), shadow=False)
    g.add("Carro", (4, 1.6, 4), (5, 24, 0), GRAPH)
    g.add("Cabine", (3, 3, 3), (-9, 20, 0), BONE)
    g.add("Vidro", (2.4, 1.4, 0.1), (-9, 20.2, 1.55), SODIUM, "Neon", shadow=False)
    for s in (-0.7, 0.7):
        g.barra("Cabo", (5 + s, 23, 0), (5 + s, 10, 0), 0.12, CHAR)
    g.add("Moitao", (2.2, 1.4, 1.2), (5, 9.6, 0), MUSTARD)
    g.add("Carga", (4.4, 3, 3.2), (5, 6.6, 0), "#6E5039", "WoodPlanks", rot=(0, 17, 0))
    g.add("Placa", (6, 2, 0.2), (12.5, 22.6, 2), BONE, Rotulo=painel("Back", "10 T", "#1A1C1E", BONE))
    g.add("Farol", (0.8, 0.8, 0.8), (20, 24, 0), BRICK, "Neon", shape="Ball", shadow=False)
    return g


def antena(x, z, yaw, escala=1.0):
    g = Grupo(x, z, yaw)
    e = escala
    g.cil("Base", 1.2, 7 * e, (0, 0.6, 0), "#7D7870", "Concrete")
    g.cil("Torre", 6 * e, 2.4 * e, (0, 1.2 + 3 * e, 0), BONE)
    g.add("Berco", (3.4 * e, 2.6 * e, 2.4 * e), (0, 7.6 * e, 0), GRAPH)
    # Prato: discos em degraus, inclinado para o céu.
    t = math.radians(38)
    eixo = (0, math.sin(t), math.cos(t))
    for i, (d, esp) in enumerate(((3, 0.7), (6, 0.6), (9, 0.55), (11.4, 0.5), (13.4, 0.45))):
        k = (1.6 + i * i * 0.13 + i * 0.12) * e
        g.add("Prato", (esp * e, d * e, d * e), (0, 9 * e + eixo[1] * k, eixo[2] * k), shade(BONE, -0.02 * (4 - i)),
              "Metal", rot=(0, 90, -38), shape="Cylinder")
    topo = (0, 9 * e + eixo[1] * 7.4 * e, eixo[2] * 7.4 * e)
    for a in (0, 120, 240):
        u = (math.cos(math.radians(a)) * 5.6 * e, math.sin(math.radians(a)) * 5.6 * e)
        p = (u[0], 9 * e + eixo[1] * 4 * e + u[1] * math.cos(t), eixo[2] * 4 * e - u[1] * math.sin(t))
        g.barra("Haste", p, topo, 0.22 * e, GRAPH)
    g.add("Receptor", (1.1 * e, 1.1 * e, 1.1 * e), topo, ORANGE, shape="Ball")
    g.add("Armario", (2.6, 3, 1.8), (4.6 * e, 1.5, 1), GRAPH, solid=True)
    g.add("Led", (0.3, 0.3, 0.1), (4.6 * e, 2.4, 1.95), SODIUM, "Neon", shadow=False)
    return g


def silo(x, z, yaw):
    """Britador com funil e correia: ocupa o lugar dos antigos foguetinhos."""
    g = Grupo(x, z, yaw)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.barra("Pe", (sx * 2.6, 0, sz * 2.6), (sx * 2, 6, sz * 2), 0.6, GRAPH)
    g.add("Corpo", (5.4, 5, 5.4), (0, 8.4, 0), ORANGE)
    g.add("Aba", (6.4, 1, 6.4), (0, 11.2, 0), MUSTARD)
    g.add("Bica", (2.4, 2, 2.4), (0, 5, 0), GRAPH)
    g.barra("Correia", (0, 11, 2), (0, 1.2, 13), 1.6, CHAR)
    g.barra("Longarina", (1.1, 10.7, 2), (1.1, 0.8, 13), 0.35, MUSTARD)
    g.barra("Longarina", (-1.1, 10.7, 2), (-1.1, 0.8, 13), 0.35, MUSTARD)
    for i in range(5):
        k = i / 5 + 0.08
        g.add("Pedra", (1.3, 1, 1.1), (0.2 - (i % 2) * 0.4, 12.2 - 9.8 * k, 2 + 11 * k), ROCK_L, "Rock", rot=(i * 37, i * 61, 12))
    for i, (px, pz, s) in enumerate(((0, 0, 3.4), (1.6, 1, 2.2), (-1.5, 0.6, 2.4), (0.3, -1.7, 2))):
        g.add("Monte", (s * 1.4, s, s * 1.2), (px, s * 0.3, pz), ROCK_D, "Rock", rot=(14 * i, 47 * i, 9 * i))
    g.add("Placa", (2.8, 1.6, 0.1), (0, 8.6, -2.78), BONE, shadow=False, Rotulo=painel("Front", "BR-0%d" % (g.o[0] % 7 + 1), "#1A1C1E", BONE))
    return g


def perfuratriz(x, z, yaw):
    """Perfuratriz de sondagem sobre esteiras: no lugar dos planetas em pedestal."""
    g = Grupo(x, z, yaw)
    for s in (-1, 1):
        g.add("Esteira", (1.3, 1.6, 6.4), (s * 2, 0.8, 0), CHAR, "Rubber")
        for i in range(3):
            g.add("Roda", (0.3, 1.1, 1.1), (s * 2.7, 0.8, -2 + i * 2), STEEL, shape="Cylinder")
    g.add("Chassi", (4.4, 1.2, 5.4), (0, 2, 0), GRAPH)
    g.add("Motor", (3.8, 2.4, 2.6), (0, 3.7, 1.4), ORANGE)
    g.add("Grade", (3, 1.4, 0.1), (0, 3.7, 2.75), CHAR, shadow=False)
    g.add("Cabine", (1.9, 2.8, 2.2), (-1, 4, -1.2), BONE)
    g.add("Vidro", (1.5, 1.2, 0.1), (-1, 4.5, -2.33), "#24323A", "Glass", shadow=False)
    g.barra("Mastro", (1, 2.6, -2.8), (1, 13, -3.6), 0.9, MUSTARD)
    g.barra("Broca", (1, 0.2, -3.5), (1, 12, -4.4), 0.45, STEEL)
    g.add("Cabecote", (1.6, 1.4, 1.4), (1, 9.4, -4), ORANGE)
    g.add("Coroa", (0.8, 1.2, 1.2), (1, 0.4, -3.5), CHAR, rot=(0, 0, 90), shape="Cylinder")
    g.add("Giroflex", (0.6, 0.5, 0.6), (-1, 5.7, -1), MUSTARD, "Neon", shadow=False)
    for i in range(3):
        a = i * 2.1
        g.add("Entulho", (1.4, 0.8, 1.1), (1 + math.cos(a) * 1.8, 0.2, -3.6 + math.sin(a) * 1.4), ROCK_D, "Rock", rot=(i * 20, i * 70, 0))
    return g


def holofote(x, z, yaw, acesa):
    """Mastro de obra com quatro refletores: no lugar das estrelas em poste."""
    g = Grupo(x, z, yaw)
    g.add("Sapata", (2.2, 0.8, 2.2), (0, 0.3, 0), "#7D7870", "Concrete")
    g.add("Mastro", (0.6, 13, 0.6), (0, 7, 0), GRAPH)
    g.add("Braco", (5, 0.4, 0.4), (0, 13.3, 0), GRAPH)
    for i, px in enumerate((-2, -0.7, 0.7, 2)):
        g.add("Caixa", (1.1, 0.9, 0.7), (px, 13.4, -0.4), ORANGE if i % 2 else GRAPH, rot=(-28, 0, 0), shadow=False)
        g.add("Lente", (0.85, 0.65, 0.12), (px, 13.22, -0.76), SODIUM, "Neon", rot=(-28, 0, 0), shadow=False)
    if acesa:
        g.add("Foco", (0.4, 0.4, 0.4), (0, 11.5, -4), SODIUM, t=1, shadow=False, Light=lamp(alcance=38, brilho=1.3))
    g.barra("Escora", (0, 4, 0), (1.8, 0.4, 0), 0.25, GRAPH)
    return g


def rocha(g, nome, pos, tam, seed, cor=None):
    r = random.Random(seed)
    rot = (r.uniform(-24, 24), r.uniform(0, 180), r.uniform(-24, 24))
    c = cor or [ROCK, ROCK_D, ROCK][seed % 3]
    g.add(nome, tam, pos, c, "Rock", rot)


def serra():
    """Maciço atrás da caverna: a mina passa a ficar ao pé de uma montanha."""
    g = Grupo(0, 0, 0)
    r = random.Random(77)
    for i in range(46):
        a = r.uniform(-1, 1)
        x = a * 62
        fundo = r.uniform(0, 1)
        z = -171 - fundo * 26 - abs(a) * 5
        alt = (1 - abs(a) ** 1.7) * 34 * (0.55 + 0.5 * fundo) + 7
        base = r.uniform(12, 21)
        if abs(x) < 24 and z > -178:
            z -= 9
        rocha(g, "Pedra", (x, alt * 0.26, z), (base, alt, base * r.uniform(0.75, 1.15)), i)
    # Ombros da entrada: escondem os cubos do pórtico sem tampar a passagem (|x| < 8).
    for i, (x, y, z, s) in enumerate(((-24, 6, -160, 15), (24, 6, -160, 15), (-21, 17, -160, 13), (22, 18, -161, 12),
                                      (-9, 25, -162, 12), (6, 26, -163, 13), (-32, 4, -160, 12), (33, 5, -161, 13))):
        rocha(g, "Ombro", (x, y, z), (s, s * 0.95, s * 0.7), 200 + i)
    # Pedras encostadas na frente e no topo do pórtico: a boca deixa de ser uma caixa.
    r = random.Random(5)
    for i in range(26):
        s = -1 if i % 2 else 1
        x = s * r.uniform(10.5, 21)
        y = r.uniform(0.5, 19)
        t = r.uniform(4.5, 8)
        rocha(g, "Face", (x, y, -150.5 + r.uniform(-1.4, 0.4)), (t, t * r.uniform(0.7, 1.2), t * 0.55), 400 + i)
    for i in range(13):
        t = r.uniform(5, 8.5)
        rocha(g, "Verga", (-18 + i * 3, 21 + r.uniform(-0.6, 3.4), -151 + r.uniform(-1.5, 0.5)), (t, t * 0.7, t * 0.6), 500 + i)
    # Escoramento de madeira da entrada.
    for s in (-1, 1):
        g.add("Escora", (1.3, 15.4, 1.3), (s * 7.9, 7.6, -148.6), "#7A5A3E", "Wood", rot=(0, 0, s * 2))
    g.add("Travessa", (19, 1.5, 1.6), (0, 15.6, -148.6), "#7A5A3E", "Wood", rot=(0, 0, 1))
    for s in (-1, 1):
        g.add("LampadaGaleria", (0.7, 0.5, 0.7), (s * 5, 14.5, -148.4), SODIUM, "Neon", shadow=False, Light=lamp(alcance=24, brilho=1.6))
    return g


def borda():
    """Cristas baixas na beira do platô: fecham o horizonte sem cercar tudo."""
    g = Grupo(0, 0, 0)
    r = random.Random(31)
    for arco, (ini, fim) in enumerate(((20, 66), (104, 150), (168, 214), (300, 338))):
        passos = int((fim - ini) / 3.4)
        for i in range(passos):
            k = i / max(1, passos - 1)
            a = math.radians(ini + (fim - ini) * k + r.uniform(-1, 1))
            raio = 238 + r.uniform(-5, 5)
            h = 7 + math.sin(k * math.pi) * r.uniform(9, 20)
            b = r.uniform(9, 16)
            rocha(g, "Crista", (math.cos(a) * raio, h * 0.22, math.sin(a) * raio), (b, h, b * 0.8), arco * 40 + i)
    return g


# ---------- Orion Scout ----------
def scout():
    g = Grupo(150, 9, 0, 0)
    g["$className"] = "Model"
    A = g.add
    A("Casco", (7, 4.2, 14), (0, 6.6, 1), BONE, solid=True)
    A("Dorso", (5.4, 1.2, 12), (0, 9.2, 2), shade(BONE, -0.08))
    A("Quilha", (5.4, 1.4, 15), (0, 4, 1), GRAPH)
    A("FaixaLado", (7.12, 0.8, 11), (0, 6.2, 2), ORANGE)
    A("Proa", (7, 2.8, 5.4), (0, 5.9, -8.7), BONE, cls="WedgePart")
    A("ProaBaixa", (7, 1.4, 5.4), (0, 3.8, -8.7), GRAPH, rot=(0, 0, 180), cls="WedgePart")
    A("Focinho", (5.6, 0.9, 1.2), (0, 4.5, -10.9), ORANGE)
    A("ParaBrisa", (5, 1.9, 3.4), (0, 8.2, -7.6), "#1F3F4A", "Glass", cls="WedgePart")
    A("Cabine", (5, 1.9, 3.6), (0, 8.2, -4.1), "#1F3F4A", "Glass")
    A("Teto", (5.3, 0.5, 4), (0, 9.4, -4), ORANGE)
    for s in (-1, 1):
        A("Coluna", (0.35, 1.9, 0.4), (s * 2.45, 8.2, -5.9), BONE)
        A("Asa", (8, 0.7, 6.4), (s * 7, 5.8, 4.4), BONE, rot=(0, 0, s * 5))
        A("AsaFrente", (6.4, 0.7, 4), (s * 6.4, 5.76, -0.8), ORANGE, rot=(0, 0, s * 5), cls="WedgePart")
        A("PontaAsa", (0.8, 2.6, 7), (s * 11.2, 6.4, 4.8), ORANGE)
        A("LuzAsa", (0.5, 0.5, 0.5), (s * 11.4, 7.9, 1.6), BRICK if s < 0 else "#7FD08A", "Neon", shape="Ball", shadow=False, tom=False)
        A("Motor", (9, 3.6, 3.6), (s * 5.4, 4.5, 6.4), GRAPH, rot=(0, 90, 0), shape="Cylinder")
        A("Entrada", (0.6, 3.9, 3.9), (s * 5.4, 4.5, 1.9), ORANGE, rot=(0, 90, 0), shape="Cylinder")
        A("Boca", (0.3, 2.8, 2.8), (s * 5.4, 4.5, 1.55), CHAR, rot=(0, 90, 0), shape="Cylinder")
        A("Bocal", (1.6, 2.9, 2.9), (s * 5.4, 4.5, 11.4), STEEL, rot=(0, 90, 0), shape="Cylinder")
        A("Exaustor", (0.3, 2.2, 2.2), (s * 5.4, 4.5, 12.2), "#5A2F1C", "SmoothPlastic", rot=(0, 90, 0), shape="Cylinder", shadow=False)
        A("Leme", (0.5, 4, 4.4), (s * 2.6, 11, 7.2), BONE, rot=(0, 0, -s * 12), cls="WedgePart")
        A("LemePonta", (0.6, 0.9, 1.6), (s * 3.05, 12.7, 8.7), ORANGE, rot=(0, 0, -s * 12))
        A("Trem", (0.7, 3, 0.7), (s * 2.6, 2.4, 6), STEEL)
        A("Pe", (1.8, 0.5, 2.6), (s * 2.6, 1.25, 6), CHAR)
        A("Painel", (0.1, 1.5, 3), (s * 3.55, 7.6, 5), shade(BONE, -0.12), shadow=False)
    A("TremProa", (0.7, 2.6, 0.7), (0, 2.4, -6), STEEL)
    A("PeProa", (1.8, 0.5, 2.2), (0, 1.25, -6), CHAR)
    A("Rampa", (4.4, 0.4, 5), (0, 2.9, 10.2), GRAPH, "DiamondPlate", rot=(28, 0, 0))
    A("Popa", (6.2, 4, 0.5), (0, 6.6, 8.2), GRAPH)
    A("PortaPopa", (3.8, 3.2, 0.2), (0, 6.4, 8.5), CHAR)
    A("Antena", (0.2, 3, 0.2), (1.2, 11.2, 1), CHAR)
    A("Codigo", (3.4, 1.3, 0.1), (0, 9.9, 4.6), BONE, rot=(90, 0, 0), shadow=False, Rotulo=painel("Front", "OS-07", "#1A1C1E", BONE))
    for s, face in ((-1, "Left"), (1, "Right")):
        A("Nome", (0.1, 1.2, 5), (s * 3.56, 7.9, -1.5), BONE, shadow=False, Rotulo=painel(face, "ORION SCOUT", "#1A1C1E", BONE))
    return g


# ---------- Ajustes nos mapas existentes ----------
CHAO = {"Surface": ("#8E6F57", "Ground"), "EdgeBand": ("#5E493B", "Rock"), "Cliff": ("#513F34", "Rock"),
        "Drop": ("#4A3A30", "Rock"), "Stripe": ("#866852", "Ground"), "StripeFill": ("#927259", "Ground"),
        "CraterRim": ("#A08069", "Ground"), "CraterFloor": ("#644D3E", "Ground"),
        "SparkleA": ("#A58A74", "Ground"), "SparkleB": ("#7C614E", "Ground")}


def pecas(no, trilha=""):
    for k, v in list(no.items()):
        if not k.startswith("$") and isinstance(v, dict):
            yield no, k, v
            yield from pecas(v)


def ajusta_expansao(t):
    for g in ("PlazaOrbs",):
        t.pop(g, None)
    for no, k, v in list(pecas(t)):
        p = v.get("$properties", {})
        nome = re.sub(r"-?\d+", "", k).strip("_")
        if re.match(r"(CraterGlow|Rocket|PlanetStand|PlanetBall|StarPole|StarTop|Cloud|PylonGlow)", k) or \
                re.match(r"\w+Holo$", k) or (k.startswith("PlanetRing") and no is t["Props"]):
            del no[k]
            continue
        if no is t["Ground"] and nome in CHAO:
            cor, mat = CHAO[nome]
            p["Color"], p["Material"] = vary(k, cor, 0.03), mat
        elif k.startswith("Rock") and no is t["Props"]:
            p["Color"] = vary(k, ROCK, 0.14)
        elif k.startswith("PylonOrb"):
            p.update(Size=[0.9, 0.9, 0.9], Color=vary(k, "#FF7A45", 0.02), Material="Neon")
            p["Position"][1] = 7.9
        elif re.match(r"(Shop|Hangar|Sale|Pets|Mine)Orb", k):
            # Bola vira luminária de chapa com lente quente por baixo.
            p.update(Size=[2.6, 0.45, 2.6], Color=vary(k, ORANGE), Material="Metal")
            p.pop("Shape", None)
            p["Position"][1] = 7.1
            if "Light" in v:
                v["Light"]["$properties"].update(Range=30, Brightness=1.3)
            x, _, z = p["Position"]
            no[k.replace("Orb", "Lente")] = part((1.9, 0.18, 1.9), (x, 6.8, z), SODIUM, "Neon", shadow=False)
        elif re.match(r"\w+Cap-?\d", k) and no is t["Gates"]:
            p.update(Size=[3.4, 0.7, 3.4], Color=vary(k, GRAPH), Material="Metal")
            p.pop("Shape", None)
            p["Position"][1] = 13.9
        elif re.match(r"(Shop|Hangar|Sale|Pets|Mine)Pole", k):
            p["Size"] = [0.45, 6.4, 0.45]
        elif re.match(r"(Shop|Hangar|Sale|Pets|Mine)Post-?1$", k):
            p["Size"] = [1.5, p["Size"][1], 1.5]
            p["Color"] = vary(k, "#59605F", 0.05)
        elif k.startswith("Tree") and re.match(r"Tree(Trunk|Cap)3(_|$)", k) and p["Position"][2] < 60:
            p["Position"][2] = round(p["Position"][2] + 34, 3)  # abre a área de pouso da cena de entrada
        elif k.startswith("TreeTrunk"):
            p["Color"] = vary(k, "#7A6250", 0.1)
            p["Size"][0] = p["Size"][2] = 0.9
        elif k.startswith("TreeCap"):
            # Copa em discos chatos e desencontrados, verde-azulada (contraste com o chão quente).
            s = p.setdefault("Size", [8, 6, 8])
            i = zlib.crc32(k.encode())
            nivel = int(re.search(r"_(-?\d+)$", k).group(1)) if re.search(r"_(-?\d+)$", k) else 0
            tronco = no.get(re.sub(r"TreeCap(\d+)_.*", r"TreeTrunk\1", k), {}).get("$properties")
            if tronco:
                x, y, z = tronco["Position"]
                topo = y + tronco["Size"][1] / 2
                d = [9.5, 6.4, 4][nivel % 3] + (i % 10) / 8
                off = [(0, 0), (1.6, -1.2), (-1.9, 1.1)][nivel % 3]
                p.update(Size=[1.3 - 0.2 * (nivel % 3), round(d, 2), round(d, 2)], Shape="Cylinder", Material="LeafyGrass",
                         Position=[round(x + off[0], 3), round(topo + [0.1, 1.7, 3][nivel % 3], 3), round(z + off[1], 3)],
                         Orientation=[0, i % 360, 90 + (i // 7) % 9 - 4], Color=vary(k, ["#3F6E68", "#4E8077", "#35605E"][i % 3], 0.1))
        elif k.startswith("Island"):
            p["Color"] = vary(k, "#7A5E4B" if "Top" in k else ROCK_D, 0.08)
        elif re.match(r"Planet\d", k):
            p["Color"] = vary(k, ["#7C8FA6", "#B98A5C", "#A65F45", "#6F8F8C", "#8F7AA0"][int(k[6]) % 5], 0.03)


def main():
    def le(n):
        return json.loads((W / n).read_text())

    def grava(n, d):
        (W / n).write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n")

    exp = le("terra-nova-expansion.project.json")
    # Posições dos adereços antigos, guardadas fixas para o script poder rodar de novo.
    silos = [(143.036, 50.786), (-169.298, 44.171), (-142.03, -178.54), (206.527, -72.238), (3.295, 141.595), (-131.459, 134.206)]
    sondas = [(22.993, 146.984), (194.318, 60.383), (156.22, -76.755), (-106.592, -32.32), (126.927, 186.955), (-111.235, 107.758), (-131.577, -66.285)]
    focos = [(-177.461, -90.391), (-88.773, 53.436), (19.192, 162.783), (-192.314, -0.75), (-45.639, 133.996), (144.066, -105.526),
             (176.786, 147.051), (131.813, -170.514), (-146.134, 170.707), (-63.594, -150.062), (194.6, 99.708)]
    ajusta_expansao(exp["tree"])
    grava("terra-nova-expansion.project.json", exp)

    fr = {"$className": "Folder", "Serra": serra(), "Borda": borda(), "PocoOrion": torre_de_poco(52, -172, -14),
          "Tancagem": tancagem(116, 86, -30), "Patio": patio(196, 22, 80), "Guindaste": guindaste(152, -34, 0),
          "Antena": antena(-184, 18, 120), "AntenaPequena": antena(-150, -34, 60, 0.6)}
    for i, (x, z) in enumerate(silos):
        fr[f"Britador{i}"] = silo(x, z, math.degrees(math.atan2(-x, -z)) + 40 * (-1) ** i)
    for i, (x, z) in enumerate(sondas):
        fr[f"Perfuratriz{i}"] = perfuratriz(x, z, (i * 83) % 360)
    for i, (x, z) in enumerate(focos):
        # A lente aponta para -Z local: gira para o centro do mapa.
        fr[f"Holofote{i}"] = holofote(x, z, math.degrees(math.atan2(x, z)), i % 2 == 0)
    grava("terra-nova-frontier.project.json", {"name": "Frontier", "tree": fr})

    tn = le("terra-nova.project.json")
    t = tn["tree"]
    t["Hangar"]["OrionScout"] = scout()
    for i, k in enumerate(k for k in t["Decorations"]["CaveCrystals"] if k.startswith("Shard")):
        p = t["Decorations"]["CaveCrystals"][k]["$properties"]
        p.update(Size=[0.9, 4.2 - i % 2, 0.9], Material="Glass", Color=vary(k, "#3E8E9C", 0.1), Transparency=0.1)
    t["Frontier"] = {"$path": "terra-nova-frontier.project.json"}
    for k in list(t["Arrival"]):
        if k.startswith("Strip"):
            t["Arrival"][k]["$properties"]["Color"] = rgb(BONE)
    grava("terra-nova.project.json", tn)

    det = le("terra-nova-details.project.json")
    det["tree"].pop("PlazaGlobe", None)
    grava("terra-nova-details.project.json", det)
    arte = le("terra-nova-world-art.project.json")
    arte["tree"].pop("OrionAstrolabe", None)
    arte["tree"].pop("Skyline", None)
    grava("terra-nova-world-art.project.json", arte)

    # Conferência: peça sólida nova não pode invadir caminhos, plataformas e balcões.
    livres = [("Caminhos/plataformas", -0, 0)]
    alvos = []

    def coleta(no, nome=""):
        for k, v in no.items():
            if k.startswith("$") or not isinstance(v, dict):
                continue
            p = v.get("$properties", {})
            if re.search(r"Slab|Platform|Bridge|LandingPad|^Floor$|Counter|PurchaseDesk|^Plaza$|FlightDeck", k) and "Size" in p:
                alvos.append((k, p))
            coleta(v)
    for n in ("terra-nova.project.json", "terra-nova-expansion.project.json", "orion-landscape.project.json", "sale-station.project.json"):
        coleta(le(n)["tree"])
    ruins = []
    for no, k, v in pecas(fr):
        p = v.get("$properties", {})
        if re.match(r"Face|Verga|Escora|Travessa|LampadaGaleria", k):
            continue  # ficam de propósito na beirada de trás da mina, sem colisão
        if "Position" not in p or p["Position"][1] - max(p["Size"]) / 2 > 14:
            continue
        x, _, z = p["Position"]
        r = sorted(p["Size"])[1] / 2
        for nome, a in alvos:
            ax, _, az = a["Position"]
            yaw = math.radians((a.get("Orientation") or [0, 0, 0])[1])
            dx, dz = x - ax, z - az
            lx, lz = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
            s = a["Size"]
            if a.get("Shape") == "Cylinder":
                hit = math.hypot(dx, dz) < s[1] / 2 + r
            else:
                hit = abs(lx) < s[0] / 2 + r and abs(lz) < s[2] / 2 + r
            if hit:
                ruins.append((k, nome, [round(x), round(z)]))
    total = sum(1 for _, _, v in pecas(fr) if "Size" in v.get("$properties", {}) and v["$className"] != "TextLabel")
    print("Frontier:", total, "peças;", len(ruins), "invasões", ruins[:12])
    if ruins:
        raise SystemExit(1)
    letreiros_e_planetas()


# Letreiros flutuantes: tamanho em studs (encolhem com a distância, como placas de
# verdade) em vez de pixels fixos, que cobriam a tela. Planetas: rocha clara o
# bastante para aparecer à noite. Pode rodar de novo: já convertido = sem mudança.
def letreiros_e_planetas():
    def anda(no, nome, planeta):
        for k, v in no.items():
            if k.startswith("$") or not isinstance(v, dict):
                continue
            p = v.get("$properties", {})
            if v.get("$className") == "BillboardGui":
                tam = p["Size"]["UDim2"]
                if tam[0][0] == 0:
                    larg = 7.5 if planeta else 10
                    p["Size"] = {"UDim2": [[larg, 0], [round(larg * tam[1][1] / tam[0][1], 2), 0]]}
                for f in v.values():  # o texto acompanha o tamanho da placa
                    if isinstance(f, dict) and f.get("$className") == "TextLabel":
                        f["$properties"]["TextScaled"] = True
                if planeta:
                    p["MaxDistance"] = min(p.get("MaxDistance", 70), 70)
                if nome == "Welcome":
                    p["Enabled"] = False  # a chegada já é anunciada pela faixa de zona do HUD
            cor = p.get("Color")
            if planeta in ("vulkar", "nebulon") and p.get("Material") in ("Basalt", "Slate") and isinstance(cor, list):
                m = max(cor)
                if m < 0.31:
                    alvo = 0.31 + 0.5 * m
                    tom = [c / m for c in cor]
                    if planeta == "vulkar":  # basalto quente, puxado para a ferrugem
                        tom = [tom[0], tom[1] * 0.84, tom[2] * 0.76]
                    p["Color"] = [round(c * alvo, 3) for c in tom]
            anda(v, k, planeta)
    for arq in sorted(W.glob("*.project.json")):
        achou = re.match(r"planet-(\w+?)(-art)?\.project", arq.name)
        doc = json.loads(arq.read_text())
        antes = json.dumps(doc)
        anda(doc["tree"], "", achou and achou.group(1))
        if json.dumps(doc) != antes:
            arq.write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n")


main()
