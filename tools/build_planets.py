#!/usr/bin/env python3
"""Gera o layout jogável dos planetas Vulkar, Cryon, Nebulon e Brainrot.

Segue o contrato de docs/EXPANSAO-PLANETAS.md (nomes, coordenadas relativas e áreas
reservadas). Lê origens, minérios e cores de src/shared/MiningConfig.luau e escreve
src/world/planet-<id>.project.json (Model) em coordenadas ABSOLUTAS.

Estilo (docs/DIRECAO-DE-ARTE.md): posto avançado da Companhia de Mineração Orion —
metal pintado laranja/osso/grafite, chapas gastas com variação de tom determinística,
placas pintadas numeradas (VK-02 Venda), faixas de segurança e luz de sódio. Neon só
em lâmpadas pequenas.

O cenário decorativo de cada ilha fica no filho "Art" (planet-<id>-art.project.json,
gerado por tools/build_planet_art.py, de outro responsável).

No final, checa (aproximação com caixas) se alguma peça sólida consultável deste
gerador bloqueia a linha de visão dos jogadores até os depósitos, e o orçamento de
peças (≤ 250 por planeta, sem contar o Art).

Uso (na raiz do projeto): python3 tools/build_planets.py
Determinístico (sementes fixas por planeta).
"""
import json, math, os, random, re, sys, zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import planet_layout as layout
import ranking_plaza

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CONFIG = os.path.join(ROOT, "src", "shared", "MiningConfig.luau")
WORLD = os.path.join(ROOT, "src", "world")
PART_BUDGET = 290  # por planeta, antes de o relevo substituir os 30 penhascos
PLAZA_BUDGET = 110  # praça do Top 50, à parte

# ---------------------------------------------------------------- configuração
config_text = open(CONFIG, encoding="utf-8").read()


def planet_origin(pid):
    m = re.search(r'Id = "%s",.*?Origin = table\.freeze\(\{ *(-?[\d.]+), *(-?[\d.]+) *\}\)' % pid,
                  config_text[config_text.index("Planets = table.freeze"):], re.S)
    return float(m.group(1)), float(m.group(2))


def zone_ores(pid):
    m = re.search(r'Id = "%s",[^\n]*\n.*?Ores = table\.freeze\(\{([^}]*)\}\)' % pid,
                  config_text[config_text.index("Zones = table.freeze"):], re.S)
    return re.findall(r'"(\w+)"', m.group(1))


def ore_info(oid):
    m = re.search(r'\b%s = table\.freeze\(\{ *Name = "([^"]+)".*?Color = "#([0-9A-Fa-f]{6})"' % oid, config_text)
    hexc = m.group(2)
    return m.group(1), tuple(int(hexc[i:i + 2], 16) / 255 for i in (0, 2, 4))


# ---------------------------------------------------------------- paleta (docs/DIRECAO-DE-ARTE.md)
def hexc(h):
    return tuple(round(int(h[i:i + 2], 16) / 255, 3) for i in (1, 3, 5))


ORANGE = hexc("#F26B1D")   # laranja Orion (tinta das instalações)
BONE = hexc("#E9E1CF")     # osso (placas)
GRAPHITE = hexc("#2C3236")
CHARCOAL = hexc("#1F2326")
INK = hexc("#1A1C1E")      # tinta (texto sobre claro)
DUSTY = hexc("#A39E92")    # pó (texto secundário)
MUSTARD = hexc("#E8B42C")  # faixas pintadas no chão
MOSS = hexc("#6BA34A")     # lâmpada "ok"
SODIUM = hexc("#FFB36B")   # luz de sódio
OUTLINE = hexc("#121416")
CONCRETE = (0.5, 0.48, 0.45)
PLATE = (0.34, 0.34, 0.33)  # chapa de caminho
WOOD = (0.52, 0.4, 0.27)

# ---------------------------------------------------------------- temas
# Cada planeta: chão natural (identidade) + instalações iguais da Companhia Orion.
THEMES = {
    "Vulkar": dict(
        name="Vulkar", code="VK", seed=24,
        ground=(0.15, 0.12, 0.12), ground_mat="Basalt",
        under=[(0.11, 0.08, 0.08), (0.18, 0.09, 0.06), (0.27, 0.1, 0.05)], under_mat="Basalt",
        rim=(0.12, 0.1, 0.1), rim_mat="Basalt",
        crack=((0.3, 0.11, 0.06), "CrackedLava"), dust=(0.36, 0.24, 0.18),
        patch=None, platform=(0.25, 0.22, 0.21), floor_mat="DiamondPlate",
    ),
    "Cryon": dict(
        name="Cryon", code="CR", seed=48,
        ground=(0.72, 0.82, 0.89), ground_mat="Glacier",
        under=[(0.55, 0.68, 0.8), (0.42, 0.55, 0.7), (0.3, 0.42, 0.58)], under_mat="Ice",
        rim=(0.76, 0.86, 0.93), rim_mat="Ice",
        crack=((0.45, 0.6, 0.74), "Ice"), dust=(0.5, 0.56, 0.62),
        patch=((0.93, 0.95, 0.97), "Snow"), platform=(0.47, 0.66, 0.8), floor_mat="Ice",
    ),
    "Nebulon": dict(
        name="Nebulon", code="NB", seed=72,
        ground=(0.17, 0.14, 0.22), ground_mat="Slate",
        under=[(0.13, 0.1, 0.19), (0.19, 0.13, 0.27), (0.25, 0.15, 0.35)], under_mat="Slate",
        rim=(0.21, 0.17, 0.28), rim_mat="Slate",
        crack=((0.27, 0.19, 0.36), "Slate"), dust=(0.3, 0.26, 0.36),
        patch=None, platform=(0.23, 0.21, 0.27), floor_mat="DiamondPlate",
    ),
    "Lanchonia": dict(
        name="Lanchônia", of="da", code="LA", seed=120,
        ground=(0.98, 0.78, 0.36), ground_mat="Sand",
        under=[(0.8, 0.52, 0.27), (0.7, 0.42, 0.2), (0.58, 0.33, 0.16)], under_mat="Sandstone",
        rim=(0.8, 0.52, 0.27), rim_mat="Sandstone",
        crack=((0.92, 0.62, 0.2), "Sand"), dust=(0.8, 0.6, 0.4),
        patch=None, platform=(0.93, 0.46, 0.24), floor_mat="SmoothPlastic",
    ),
    "Banhonia": dict(
        name="Banhônia", of="da", code="BH", seed=144,
        ground=(0.5, 0.82, 0.87), ground_mat="Concrete",
        under=[(0.42, 0.76, 0.82), (0.34, 0.64, 0.74), (0.26, 0.5, 0.62)], under_mat="Concrete",
        rim=(0.42, 0.76, 0.82), rim_mat="Concrete",
        crack=((0.98, 1, 1), "SmoothPlastic"), dust=(0.6, 0.78, 0.82),
        patch=((0.99, 1, 1), "SmoothPlastic"), platform=(1.0, 0.83, 0.2), floor_mat="SmoothPlastic",
        floor_colors=[(1.0, 0.83, 0.2), (1.0, 0.86, 0.3), (1.0, 0.55, 0.18), (0.96, 0.74, 0.14)],
    ),
    "Recreio": dict(
        name="Recreio", of="do", code="RC", seed=168,
        ground=(0.27, 0.5, 0.4), ground_mat="Grass",
        under=[(0.72, 0.5, 0.3), (0.62, 0.42, 0.25), (0.5, 0.33, 0.2)], under_mat="WoodPlanks",
        rim=(0.72, 0.5, 0.3), rim_mat="WoodPlanks",
        crack=((0.8, 0.9, 0.84), "SmoothPlastic"), dust=(0.5, 0.56, 0.5),
        patch=None, platform=(0.96, 0.74, 0.2), floor_mat="Concrete",
        floor_colors=[(0.95, 0.42, 0.4), (0.98, 0.76, 0.26), (0.42, 0.72, 0.94), (0.52, 0.8, 0.46), (0.96, 0.58, 0.3),
                      (0.76, 0.56, 0.92), (0.98, 0.76, 0.26), (0.42, 0.72, 0.94), (0.95, 0.42, 0.4)],
    ),
    "Pixelonia": dict(
        name="Pixelônia", code="PX", seed=192,
        ground=(0.46, 0.74, 0.27), ground_mat="Grass",
        under=[(0.8, 0.45, 0.24), (0.66, 0.35, 0.19), (0.5, 0.26, 0.15)], under_mat="Brick",
        rim=(0.8, 0.45, 0.24), rim_mat="Brick",
        crack=((0.62, 0.86, 0.36), "SmoothPlastic"), dust=(0.5, 0.54, 0.5),
        patch=None, platform=(0.2, 0.22, 0.28), floor_mat="SmoothPlastic",
        floor_colors=[(0.2, 0.22, 0.28), (0.2, 0.22, 0.28), (0.9, 0.24, 0.24), (1.0, 0.78, 0.2)],
    ),
    "Pijamia": dict(
        name="Pijâmia", code="PJ", seed=216,
        ground=(0.6, 0.56, 0.86), ground_mat="Fabric",
        under=[(0.5, 0.45, 0.76), (0.4, 0.36, 0.64), (0.31, 0.28, 0.52)], under_mat="Fabric",
        rim=(0.88, 0.85, 0.97), rim_mat="Fabric",
        crack=((0.78, 0.74, 0.95), "Fabric"), dust=(0.55, 0.52, 0.66),
        patch=None, platform=(1.0, 0.87, 0.52), floor_mat="SmoothPlastic",
    ),
    "Festolandia": dict(
        name="Festolândia", code="FT", seed=240,
        ground=(0.98, 0.93, 0.86), ground_mat="SmoothPlastic",
        under=[(0.94, 0.42, 0.5), (0.98, 0.86, 0.66), (0.5, 0.29, 0.19)], under_mat="SmoothPlastic",
        rim=(0.94, 0.42, 0.5), rim_mat="SmoothPlastic",
        crack=((0.94, 0.42, 0.5), "SmoothPlastic"), dust=(0.8, 0.66, 0.62),
        patch=None, platform=(0.94, 0.27, 0.24), floor_mat="SmoothPlastic",
        floor_colors=[(0.21, 0.72, 0.68), (0.94, 0.27, 0.24), (1.0, 0.76, 0.2)],
    ),
    "Brainrot": dict(
        name="Brainrot", code="BR", seed=67,
        ground=(0.89, 0.5, 0.66), ground_mat="Grass",
        under=[(0.45, 0.28, 0.22), (0.38, 0.23, 0.18), (0.3, 0.18, 0.15)], under_mat="Slate",
        rim=(0.95, 0.86, 0.72), rim_mat="Sandstone",
        crack=((0.96, 0.66, 0.78), "Grass"), dust=(0.72, 0.6, 0.62),
        patch=None, platform=(0.96, 0.74, 0.2), floor_mat="Concrete",
        # o 6 amarelo e o 7 magenta, para o número ser lido de cima
        floor_colors=[(0.96, 0.74, 0.2), (0.96, 0.74, 0.2), (0.78, 0.3, 0.62), (0.78, 0.3, 0.62)],
    ),
}

# ---------------------------------------------------------------- pintura dos pisos divertidos
DIGITS = {  # traços em uma caixa de 2 x 4 (u para a direita, w para baixo)
    1: [(-0.6, -1.2), (0.2, -2), (0.2, 2)], 2: [(-1, -2), (1, -2), (1, 0), (-1, 0), (-1, 2), (1, 2)],
    3: [(-1, -2), (1, -2), (0, -0.3), (1, 0.7), (0.4, 2), (-1, 2)], 4: [(0.5, 2), (0.5, -2), (-1, 0.8), (1.2, 0.8)],
    5: [(1, -2), (-1, -2), (-1, -0.2), (0.6, -0.2), (1, 0.9), (0.4, 2), (-1, 2)], 6: [(0.8, -2), (-1, 0.2), (-1, 2), (1, 2), (1, 0.2), (-1, 0.2)],
    7: [(-1, -2), (1, -2), (-0.2, 2)], 8: [(-1, -2), (1, -2), (-1, 2), (1, 2), (-1, -2)],
    9: [(1, 0), (-1, 0), (-1, -2), (1, -2), (1, 2)]}


def floor_tones(pid):
    return THEMES[pid].get("floor_colors") or [THEMES[pid]["platform"]] * 9


def floor_art(pl, pid, lay, out):
    """Desenhos chapados sobre o piso da mina: pizza, pato, amarelinha, controle, lua e balões."""
    def flat(name, x, z, size, color, yaw=0, y=0.93, disc=False):
        out[name] = pl.part(f"MineTrim/{name}", (x, y, z), (0.04, size[0], size[1]) if disc else (size[0], 0.04, size[1]), color, "SmoothPlastic",
                            orient=(0, yaw, 90 if disc else 0), shape="Cylinder" if disc else None, solid=False, deco=True)
    if pid == "Lanchonia":
        c, radius = lay["floors"][0][1:]
        out["Crust"] = pl.part("MineTrim/Crust", (c[0], 0.66, c[1]), (0.36, radius * 2 + 7, radius * 2 + 7), (0.84, 0.55, 0.26), "Sandstone",
                               orient=(0, 0, 90), shape="Cylinder", solid=False, deco=True)
        flat("Cheese", c[0], c[1], (radius * 2 - 4, radius * 2 - 4), (1.0, 0.82, 0.38), y=0.905, disc=True)
        for k in range(6):  # cortes das fatias
            x, z = layout.polar(c, radius / 2, 42 + 60 * k)
            flat(f"Cut{k}", x, z, (radius, 0.45), (0.8, 0.5, 0.22), yaw=-(42 + 60 * k))
        n = 0
        for k in range(22):  # calabresa e azeitona fora dos depósitos
            x, z = layout.polar(c, 7 + 27 * ((k * 0.618) % 1), k * 137.5)
            if min(math.dist((x, z), d) for g in lay["deposits"] for d in g) < 6.4:
                continue
            flat(f"Topping{k}", x, z, (4.6, 4.6) if n % 3 else (2.6, 2.6), (0.78, 0.2, 0.15) if n % 3 else (0.3, 0.42, 0.2), y=0.935, disc=True)
            if n % 3 == 0:
                flat(f"Hole{k}", x, z, (1.1, 1.1), (1.0, 0.82, 0.38), y=0.95, disc=True)
            n += 1
    elif pid == "Banhonia":
        head = lay["floors"][1][1]
        body = lay["floors"][0][1]
        flat("EyeWhite", head[0] + 4, head[1] - 3, (9, 9), (1, 1, 1), y=0.96, disc=True)
        flat("EyeBlack", head[0] + 5, head[1] - 3.4, (5.4, 5.4), (0.1, 0.1, 0.13), y=0.98, disc=True)
        flat("EyeShine", head[0] + 6, head[1] - 4.6, (1.8, 1.8), (1, 1, 1), y=1.0, disc=True)
        flat("Cheek", head[0] + 9, head[1] + 7, (5, 5), (1.0, 0.62, 0.5), y=0.96, disc=True)
        for k in range(7):  # asa
            a = 20 + k * 26
            x, z = layout.polar((body[0] - 3, body[1] + 1), 10, a)
            flat(f"Wing{k}", x, z, (1.0, 5.2), (0.9, 0.62, 0.08), yaw=-a)
    elif pid == "Recreio":
        for i, floor in enumerate(lay["floors"]):
            (x, z), length, width, turn = floor[1:]
            c, sn = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            local = lambda u, w: (x + u * c + w * sn, z - u * sn + w * c)
            y = 0.93 + lay.get("lift", 0) * i
            for k, (u, w, su, sw) in enumerate(((0, 8.5, 17.4, 0.5), (0, -8.5, 17.4, 0.5), (8.5, 0, 0.5, 17.4), (-8.5, 0, 0.5, 17.4))):
                px, pz = local(u, w)
                flat(f"Line{i}_{k}", px, pz, (su, sw), (0.98, 0.98, 0.94), yaw=turn, y=y)
            points = DIGITS[i + 1]
            for k, (a, b) in enumerate(zip(points, points[1:])):  # lido por quem vem do pouso
                q = lambda p_: (-5.6 - p_[1] * 0.95, -5.4 + p_[0] * 0.95)
                (au, aw), (bu, bw) = q(a), q(b)
                px, pz = local((au + bu) / 2, (aw + bw) / 2)
                flat(f"Digit{i}_{k}", px, pz, (math.dist((au, aw), (bu, bw)) + 0.5, 0.6), (0.98, 0.98, 0.94),
                     yaw=turn + math.degrees(math.atan2(-(bw - aw), bu - au)), y=y + 0.01)
    elif pid == "Pixelonia":  # corpo do controle embaixo dos botões
        cross, a, b = lay["floors"][0][1], lay["floors"][2][1], lay["floors"][3][1]
        shell, ink = (0.93, 0.92, 0.88), (0.2, 0.22, 0.28)
        flat("Shell", 1, -34, (96, 60), shell, y=0.6)
        for k, (x, z) in enumerate((cross, ((a[0] + b[0]) / 2 + 9, -34))):
            flat(f"Grip{k}", x, z, (72, 72), shell, y=0.602 + k * 0.002, disc=True)
        for k, (dx, dz) in enumerate(((0, 20), (0, -20), (20, 0), (-20, 0))):  # setas do direcional
            turn = math.degrees(math.atan2(dx, dz))
            for step, wide in enumerate((5.2, 3.4, 1.6)):
                s = 0.8 + step * 0.9
                flat(f"Arrow{k}_{step}", cross[0] + math.copysign(s, dx) * (dx != 0) + dx, cross[1] + math.copysign(s, dz) * (dz != 0) + dz,
                     (wide, 0.95), (0.62, 0.66, 0.72), yaw=turn, y=0.96)
        letters = {"A": [((-2.4, -3), (0, 3)), ((2.4, -3), (0, 3)), ((-1.3, -0.8), (1.3, -0.8))],
                   "B": [((-1.6, -3), (-1.6, 3)), ((-1.6, 3), (1, 3)), ((1.4, 2.5), (1.4, 0.6)), ((-1.6, 0.1), (1, 0.1)), ((1.8, -0.4), (1.8, -2.5)), ((-1.6, -3), (1.2, -3))]}
        for name, at in (("A", a), ("B", b)):
            for k, (p, q) in enumerate(letters[name]):  # lido por quem vem do pouso (+Z)
                (px, py), (qx, qy) = p, q
                flat(f"Letter{name}{k}", at[0] + (px + qx) / 2, at[1] - (py + qy) / 2, (math.dist(p, q) + 0.8, 0.95), (1, 0.98, 0.93),
                     yaw=math.degrees(math.atan2(qy - py, qx - px)), y=0.935)
            flat(f"Bezel{name}", at[0], at[1], (42, 42), ink, y=0.66, disc=True)
        for k in range(2):  # Start e Select
            flat(f"Start{k}", -6 - k * 9, -51 - k * 3, (7, 2.6), (0.62, 0.66, 0.72), yaw=20, y=0.66)
    elif pid == "Pijamia":  # a noite que morde a lua, e estrelas
        moon = lay["floors"][0][1]
        cx, cz = moon[0] + 24, moon[1]
        flat("Night", cx, cz, (58, 58), (0.27, 0.24, 0.5), y=0.905, disc=True)
        for k, (ax, az, d) in enumerate(((-13, 13, 5), (-17, -12, 3.6), (4, 22, 3.6), (2, -23, 5), (20, 14, 3.2), (-7, 24, 2.6), (18, -17, 4))):
            for turn in (0, 45):
                flat(f"Star{k}_{turn}", cx + ax, cz + az, (d, d) if turn else (d, d), (1, 0.93, 0.66), yaw=turn + k * 11, y=0.93 + turn * 0.0002)
        for k, (turn, r, d) in enumerate(((95, 34, 5), (150, 25, 4), (212, 26, 5), (265, 33, 4))):  # crateras
            x, z = layout.polar(moon, r, turn)
            flat(f"Crater{k}", x, z, (d, d), (0.93, 0.76, 0.4), y=0.925, disc=True)
        x, z = layout.polar(moon, 26, 180)  # olho fechado
        for k in range(5):
            t = math.radians(-60 + 30 * k)
            flat(f"Lid{k}", x - 1 + 3 * math.sin(t), z + 2 + 0, (1.7, 0.6), (0.42, 0.32, 0.4), yaw=-math.degrees(t) * 0.9, y=0.94)
    elif pid == "Festolandia":  # brilho, nó e barbante de cada balão
        sale = lay["sale"]
        for i, floor in enumerate(lay["floors"]):
            (x, z), radius = floor[1:]
            dx, dz = sale[0] - x, sale[1] - z
            far = math.hypot(dx, dz)
            ux, uz = dx / far, dz / far
            turn = math.degrees(math.atan2(ux, uz))
            tone = floor_tones(pid)[i]
            for k, wide in enumerate((8.4, 6.2, 4.2, 2.4)):  # bico do balão
                flat(f"Neck{i}_{k}", x + ux * (radius + 0.4 + k * 1.3), z + uz * (radius + 0.4 + k * 1.3), (wide, 1.8), tone, yaw=turn, y=0.72 + k * 0.004)
            flat(f"Knot{i}", x + ux * (radius + 5.6), z + uz * (radius + 5.6), (4.4, 1.8), tuple(c * 0.8 for c in tone), yaw=turn, y=0.74)
            length = far - radius - 15
            flat(f"String{i}", x + ux * (radius + 6 + length / 2), z + uz * (radius + 6 + length / 2), (0.7, length), (0.98, 0.97, 0.94), yaw=turn, y=0.78)
            hx, hz = layout.polar((x, z), radius * 0.66, 118)
            flat(f"Shine{i}", hx, hz, (9, 3.2), tuple(1 - (1 - c) * 0.35 for c in tone), yaw=-28, y=0.93)
            hx, hz = layout.polar((x, z), radius * 0.8, 155)
            flat(f"Spark{i}", hx, hz, (3, 3), tuple(1 - (1 - c) * 0.35 for c in tone), y=0.93, disc=True)


# ---------------------------------------------------------------- variação determinística
def _hash01(key):
    """Número em [-1, 1] estável por chave (não depende da ordem de geração)."""
    return (zlib.crc32(key.encode("utf-8")) % 20001) / 10000 - 1


def vary(color, key, amt=0.06):
    """Tom ±amt (brilho) por peça: vizinhas ficam diferentes, como tinta gasta."""
    f = 1 + _hash01(key) * amt
    return tuple(min(max(c * f, 0), 1) for c in color)


def jitter(key, amt):
    return _hash01("j/" + key) * amt


def rgb(c):
    return [round(v, 3) for v in c]


# ---------------------------------------------------------------- helpers de instâncias
class Planet:
    def __init__(self, pid):
        self.pid = pid
        self.ox, self.oz = planet_origin(pid)
        self.parts = []  # (caminho, props) para checagens

    def P(self, x, y, z):
        return [round(self.ox + x, 3), round(y, 3), round(self.oz + z, 3)]

    def part(self, path, pos, size, color, material="SmoothPlastic", orient=None, shape=None,
             solid=True, query=None, deco=False, wear=0.0, **extra):
        """Part ancorada. deco=True: sem colisão de toque/consulta/sombra.
        solid=False: atravessável. query=None usa o padrão (True, exceto deco).
        wear: variação de tom determinística pelo caminho da peça."""
        if wear:
            color = vary(color, f"{self.pid}/{path}", wear)
        props = {"Anchored": True, "Size": [round(v, 3) for v in size], "Position": self.P(*pos),
                 "Color": rgb(color), "Material": material,
                 "TopSurface": "Smooth", "BottomSurface": "Smooth"}
        if orient:
            props["Orientation"] = [round(v, 3) for v in orient]
        if shape:
            props["Shape"] = shape
        if not solid:
            props["CanCollide"] = False
        if deco:
            props.update({"CanQuery": False, "CanTouch": False, "CastShadow": False})
        if query is not None:
            props["CanQuery"] = query
        props.update(extra)
        self.parts.append((path, props))
        return {"$className": "Part", "$properties": props}

    def lamp(self, path, pos, size=(0.45, 0.3, 0.45), color=SODIUM, orient=None, glow=None):
        """Lâmpada pequena: único uso de Neon nas instalações. glow=(brilho, alcance) põe PointLight."""
        node = self.part(path, pos, size, color, "Neon", orient=orient, solid=False, deco=True)
        if glow:
            node["Light"] = light(SODIUM, *glow)
        return node


def udim2(xs, xo, ys, yo):
    return {"UDim2": [[xs, xo], [ys, yo]]}


def padding(l, r, t, b):
    return {"$className": "UIPadding", "$properties": {
        "PaddingLeft": {"UDim": [l, 0]}, "PaddingRight": {"UDim": [r, 0]},
        "PaddingTop": {"UDim": [t, 0]}, "PaddingBottom": {"UDim": [b, 0]}}}


def label(text, color, size, pos=None, font="Oswald", align=None, pad=None):
    props = {"Size": size, "Text": text, "TextColor3": rgb(color), "TextScaled": True, "TextWrapped": True,
             "Font": font, "BackgroundTransparency": 1}
    if pos:
        props["Position"] = pos
    if align:
        props["TextXAlignment"] = align
    node = {"$className": "TextLabel", "$properties": props}
    if pad:
        node["Padding"] = padding(*pad)
    return node


def frame(color, size, pos=None, z=None):
    props = {"Size": size, "BackgroundColor3": rgb(color), "BorderSizePixel": 0}
    if pos:
        props["Position"] = pos
    if z:
        props["ZIndex"] = z
    return {"$className": "Frame", "$properties": props}


def sign_gui(code, title, face, ppm=40, tag=ORANGE):
    """Placa pintada de mina: etiqueta numerada à esquerda e título em tinta. O fundo osso é a própria peça."""
    t = frame(tag, udim2(0.3, 0, 1, 0))
    t["Code"] = label(code, INK, udim2(1, 0, 1, 0), pad=(0.08, 0.08, 0.2, 0.2))
    return {"$className": "SurfaceGui",
            "$properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": ppm,
                            "MaxDistance": 160, "LightInfluence": 0.4},
            "Tag": t,
            "Title": label(title, INK, udim2(0.68, 0, 1, 0), pos=udim2(0.32, 0, 0, 0), align="Left",
                           pad=(0.03, 0.03, 0.16, 0.16))}


def screen_gui(text, face, ppm=40):
    """Visor escuro com texto de instrumento (RobotoMono, cor de sódio)."""
    s = frame((0.09, 0.11, 0.11), udim2(0.84, 0, 0.42, 0), pos=udim2(0.08, 0, 0.1, 0))
    s["Text"] = label(text, SODIUM, udim2(1, 0, 1, 0), font="RobotoMono", pad=(0.06, 0.06, 0.16, 0.16))
    return {"$className": "SurfaceGui",
            "$properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": ppm,
                            "MaxDistance": 90, "LightInfluence": 0.2},
            "Screen": s}


def ore_billboard(code, name):
    """Plaqueta de depósito: osso com contorno fino, sombra sólida e etiqueta laranja."""
    shadow = frame(INK, udim2(1, -3, 1, -3), pos=udim2(0, 3, 0, 3), z=1)
    plate = frame(BONE, udim2(1, -3, 1, -3), z=2)
    plate["Corner"] = {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0, 4]}}}
    plate["Stroke"] = {"$className": "UIStroke", "$properties": {"Color": rgb(OUTLINE), "Thickness": 1}}
    tag = frame(ORANGE, udim2(0, 50, 1, 0), z=3)
    tag["Corner"] = {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0, 4]}}}
    tag["Code"] = label(code, INK, udim2(1, 0, 1, 0), pad=(0.1, 0.1, 0.22, 0.22))
    tag["Code"]["$properties"]["ZIndex"] = 3
    plate["Tag"] = tag
    nm = label(name, INK, udim2(1, -64, 0.6, 0), pos=udim2(0, 58, 0, 3), align="Left")
    hint = label("segure para minerar", (0.36, 0.35, 0.32), udim2(1, -64, 0.32, 0), pos=udim2(0, 58, 0.6, 0),
                 font="GothamMedium", align="Left")
    for node in (nm, hint):
        node["$properties"]["ZIndex"] = 3
    plate["OreName"] = nm
    plate["Hint"] = hint
    corner = {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0, 4]}}}
    shadow["Corner"] = corner
    return {"$className": "BillboardGui",
            "$properties": {"Size": udim2(7.5, 0, 1.68, 0), "AlwaysOnTop": False, "MaxDistance": 70,
                            "LightInfluence": 0},
            "Shadow": shadow, "Plate": plate}


def light(color, brightness=1.0, rng=16):
    return {"$className": "PointLight", "$properties": {
        "Color": rgb(color), "Brightness": brightness, "Range": rng, "Shadows": False}}


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def facing(x, z, tx, tz):
    """Orientação Y para a face Front (-Z local) apontar de (x,z) para (tx,tz)."""
    return math.degrees(math.atan2(-(tx - x), -(tz - z)))


def hazard_band(pl, model, prefix, a, b, y, n, across=1.1, path=None):
    """Faixa de segurança pintada: n listras laranja diagonais de a até b (x, z), planas."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dz)
    yaw = math.degrees(math.atan2(dx, dz))
    for k in range(n):
        t = (k + 0.5) / n
        key = f"{path or prefix}/Stripe{k}"
        model[f"Stripe{k}"] = pl.part(key, (a[0] + dx * t, y, a[1] + dz * t), (0.5, 0.06, across * 1.35),
                                      ORANGE, "SmoothPlastic", orient=(0, yaw + 45, 0), solid=False, deco=True,
                                      wear=0.08)
    return length


def sign(pl, path, pos, size, orient, code, title, faces=("Front",)):
    """Placa osso (peça) com moldura grafite atrás e texto pintado. Leve torção de montagem."""
    roll = jitter(path, 1.6)
    o = (orient[0], orient[1], orient[2] + roll)
    node = pl.part(path, pos, size, BONE, "SmoothPlastic", orient=o, solid=False, deco=True, wear=0.05)
    for face in faces:
        node[f"Lettering{face}"] = sign_gui(code, title, face)
    frame_part = pl.part(path + "Frame", pos, (size[0] + 0.5, size[1] + 0.5, size[2] * 0.6), GRAPHITE, "Metal",
                         orient=o, solid=False, deco=True, wear=0.05)
    return node, frame_part


# ---------------------------------------------------------------- cratera do meteoro
def meteor_site(pl, x, z, rock, material, code, face):
    """Cratera onde cai o meteoro cooperativo. O servidor usa Pad; o cliente escreve em Board."""
    m = {"$className": "Model"}
    R = layout.METEOR_RADIUS
    m["Pad"] = pl.part("MeteorSite/Pad", (x, 0.62, z), (0.24, R * 2, R * 2), mix(rock, (0.12, 0.1, 0.1), 0.35), "Slate",
                       orient=(0, 0, 90), shape="Cylinder", query=False, CastShadow=False)
    m["Scorch"] = pl.part("MeteorSite/Scorch", (x + 0.8, 0.76, z - 0.6), (0.06, R * 1.1, R * 1.1), mix(rock, (0.12, 0.1, 0.1), 0.6), "Slate",
                          orient=(0, 0, 90), shape="Cylinder", solid=False, deco=True)
    n = 13
    for k in range(n):  # borda de pedras, com passagens
        key = f"MeteorSite/Rim{k}"
        if k % 4 == 3:
            continue
        a = 360 / n * k + jitter(key, 6)
        size = 3.2 + jitter(key + "s", 1.3)
        px, pz = layout.polar((x, z), R + jitter(key + "r", 0.9), a)
        m[f"Rim{k}"] = pl.part(key, (px, 0.5 + size * 0.18, pz), (size * 1.4, size * 0.8, size), vary(rock, key, 0.12), material,
                               orient=(jitter(key + "x", 14), a + jitter(key + "y", 40), jitter(key + "z", 14)), query=False)
    yaw = facing(x, z, *face)
    fx, fz = -math.sin(math.radians(yaw)), -math.cos(math.radians(yaw))
    rx, rz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
    bx, bz = x - fx * (R + 3), z - fz * (R + 3)  # placar atrás da cratera, virado para quem chega
    board = pl.part("MeteorSite/Board", (bx, 8, bz), (13, 5, 0.5), CHARCOAL, "Metal", orient=(0, yaw, 0), solid=False, deco=True)
    for side in ("Front", "Back"):
        title = label("CRATERA " + code, SODIUM, udim2(0.92, 0, 0.3, 0), pos=udim2(0.04, 0, 0.06, 0))
        clock = label("--:--", BONE, udim2(0.92, 0, 0.52, 0), pos=udim2(0.04, 0, 0.4, 0), font="RobotoMono")
        board["Screen" + side] = {"$className": "SurfaceGui",
                                  "$properties": {"Face": side, "SizingMode": "PixelsPerStud", "PixelsPerStud": 30,
                                                  "MaxDistance": 220, "LightInfluence": 0},
                                  "Title": title, "Clock": clock}
    m["Board"] = board
    for side in (-1, 1):
        px, pz = bx + rx * side * 5.4, bz + rz * side * 5.4
        m[f"BoardPost{'L' if side < 0 else 'R'}"] = pl.part(f"MeteorSite/BoardPost{side}", (px, 3, pz), (0.7, 5.4, 0.7), GRAPHITE,
                                                            "Metal", orient=(0, yaw, 0), query=False, CastShadow=False)
        m[f"BoardLamp{side}"] = pl.lamp(f"MeteorSite/BoardLamp{side}", (px, 10.8, pz), (0.6, 0.5, 0.6), color=ORANGE)
    # Gongo na entrada da cratera: é por ele que se chama o guardião do mundo.
    gx, gz = x + fx * (R + 4), z + fz * (R + 4)
    m["Gong"] = pl.part("MeteorSite/Gong", (gx, 4.1, gz), (0.4, 4.6, 4.6), (0.86, 0.63, 0.2), "Metal", orient=(0, yaw + 90, 0),
                        shape="Cylinder", query=False, CastShadow=False)
    m["GongBoss"] = pl.part("MeteorSite/GongBoss", (gx, 4.1, gz), (0.8, 1.5, 1.5), (0.95, 0.78, 0.36), "Metal", orient=(0, yaw + 90, 0),
                            shape="Cylinder", solid=False, deco=True)
    m["GongBeam"] = pl.part("MeteorSite/GongBeam", (gx, 7.2, gz), (7.4, 0.6, 0.7), (0.45, 0.17, 0.13), "Wood", orient=(0, yaw, 0), query=False, CastShadow=False)
    for side in (-1, 1):
        px, pz = gx + rx * side * 3.1, gz + rz * side * 3.1
        m[f"GongPost{'L' if side < 0 else 'R'}"] = pl.part(f"MeteorSite/GongPost{side}", (px, 3.7, pz), (0.6, 6.6, 0.6), (0.45, 0.17, 0.13),
                                                           "Wood", orient=(0, yaw, 0), query=False, CastShadow=False)
        rope = f"MeteorSite/GongRope{side}"
        m[f"GongRope{'L' if side < 0 else 'R'}"] = pl.part(rope, (gx + rx * side, 6.6, gz + rz * side), (0.16, 1.1, 0.16), BONE, "Fabric",
                                                           orient=(0, yaw, 0), solid=False, deco=True)
    return m


# ---------------------------------------------------------------- construção
def build(pid):
    th = THEMES[pid]
    code = th["code"]
    rnd = random.Random(th["seed"])
    pl = Planet(pid)
    lay = layout.LAYOUT[pid]
    (PX, PZ), (HX, HZ) = lay["pad"], lay["ship"]
    pad_yaw = facing(PX, PZ, HX, HZ) + 180  # a chapa olha para longe da nave
    tree = {"$className": "Model"}

    # ---- Ground: disco raio 160 (topo y=0,5), base em camadas, borda de penhascos, fendas naturais
    g = {"$className": "Model"}
    g["Disc"] = pl.part("Ground/Disc", (0, -1.5, 0), (4, 320, 320), th["ground"], th["ground_mat"],
                        orient=(0, 0, 90), shape="Cylinder")
    for i, (r, t, y) in enumerate([(150, 10, -8.5), (118, 14, -20), (78, 18, -35), (36, 22, -54)]):
        g[f"Under{i}"] = pl.part(f"Ground/Under{i}", (rnd.uniform(-3, 3), y, rnd.uniform(-3, 3)), (t, r * 2, r * 2),
                                 th["under"][min(i, 2)], th["under_mat"], orient=(0, 0, 90),
                                 shape="Cylinder", solid=False, deco=True)
    n_rim = 30
    for i in range(n_rim):
        a = 2 * math.pi * (i + rnd.uniform(-0.2, 0.2)) / n_rim
        r = rnd.uniform(155, 160)
        x, z = math.cos(a) * r, math.sin(a) * r
        h = rnd.uniform(3, 10)
        w = rnd.uniform(12, 19)
        col = mix(th["rim"], th["ground"], rnd.uniform(0, 0.5))
        g[f"Cliff{i}"] = pl.part(f"Ground/Cliff{i}", (x, 0.5 + h / 2 - 1, z), (w, h, rnd.uniform(6, 10)),
                                 col, th["rim_mat"],
                                 orient=(rnd.uniform(-6, 6), -math.degrees(a) + 90, rnd.uniform(-8, 8)),
                                 query=False, CastShadow=False)
    # fendas naturais escuras (sem Neon, sem colisão) fora das áreas reservadas
    n_lines = 0
    tries = 0
    while n_lines < 16 and tries < 2000:
        tries += 1
        r = math.sqrt(rnd.uniform(0.04, 1)) * 145
        a = rnd.uniform(0, 2 * math.pi)
        x, z = math.cos(a) * r, math.sin(a) * r
        length = rnd.uniform(6, 18)
        yaw = rnd.uniform(0, 180)
        dx, dz = math.sin(math.radians(yaw)) * length / 2, math.cos(math.radians(yaw)) * length / 2
        if any(layout.clearance(pid, px, pz) < 3 or math.hypot(px, pz) > 150 for px, pz in ((x, z), (x + dx, z + dz), (x - dx, z - dz))):
            continue
        g[f"Crack{n_lines}"] = pl.part(f"Ground/Crack{n_lines}", (x, 0.52, z), (rnd.uniform(0.3, 0.8), 0.06, length),
                                       th["crack"][0], th["crack"][1], orient=(0, yaw, 0), solid=False, deco=True,
                                       wear=0.1)
        n_lines += 1
    if th["patch"]:  # Cryon: placas de neve sem colisão
        n = 0
        while n < 10 and tries < 4000:
            tries += 1
            r = math.sqrt(rnd.uniform(0.05, 1)) * 140
            a = rnd.uniform(0, 2 * math.pi)
            x, z = math.cos(a) * r, math.sin(a) * r
            rad = rnd.uniform(6, 14)
            if layout.clearance(pid, x, z) < rad + 2 or math.hypot(x, z) + rad > 150:
                continue
            g[f"Snow{n}"] = pl.part(f"Ground/Snow{n}", (x, 0.55, z), (0.2, rad * 2, rad * 2 * rnd.uniform(0.7, 1)),
                                    th["patch"][0], th["patch"][1], orient=(0, rnd.uniform(0, 180), 90),
                                    shape="Cylinder", solid=False, deco=True)
            n += 1
    tree["Ground"] = g

    # ---- ArrivalPad 18×1,2×18: chapa grafite com pintura de pouso
    pad = pl.part("ArrivalPad", (PX, 0.6, PZ), (18, 1.2, 18), GRAPHITE, "DiamondPlate", orient=(0, pad_yaw, 0), wear=0.05)
    pad["PadLight"] = light(SODIUM, 1.0, 20)
    ring = frame(BONE, udim2(0.6, 0, 0.6, 0), pos=udim2(0.2, 0, 0.2, 0))
    ring["$properties"]["BackgroundTransparency"] = 1
    ring["Corner"] = {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0.5, 0]}}}
    ring["Stroke"] = {"$className": "UIStroke", "$properties": {"Color": rgb(BONE), "Thickness": 9,
                                                                 "Transparency": 0.2}}
    pad["Marking"] = {"$className": "SurfaceGui",
                      "$properties": {"Face": "Top", "SizingMode": "PixelsPerStud", "PixelsPerStud": 16,
                                      "MaxDistance": 200, "LightInfluence": 1},
                      "Ring": ring,
                      "Code": label(f"{code}-01", BONE, udim2(0.4, 0, 0.16, 0), pos=udim2(0.3, 0, 0.36, 0)),
                      "Word": label("POUSO", BONE, udim2(0.3, 0, 0.1, 0), pos=udim2(0.35, 0, 0.53, 0))}
    tree["ArrivalPad"] = pad
    stripes = {"$className": "Model"}
    def turned(x, z):  # canto da chapa girada → posição no planeta
        a = math.radians(pad_yaw)
        return PX + x * math.cos(a) + z * math.sin(a), PZ - x * math.sin(a) + z * math.cos(a)

    h = 8.3  # listras na borda interna da chapa (borda em 9)
    for i, (a, b) in enumerate([((-h, -h), (h, -h)), ((h, -h), (h, h)), ((h, h), (-h, h)), ((-h, h), (-h, -h))]):
        side = {"$className": "Model"}
        hazard_band(pl, side, f"PadStripes/Side{i}", turned(*a), turned(*b), 1.23, 7)
        stripes[f"Side{i}"] = side
    for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]):
        lx, lz = turned(sx * 8.55, sz * 8.55)
        stripes[f"Lamp{i}"] = pl.lamp(f"PadStripes/Lamp{i}", (lx, 1.35, lz))
    tree["PadStripes"] = stripes

    # ---- ShipTerminal, frente para a plataforma de chegada: armário laranja sobre pés
    yaw = facing(HX, HZ, PX, PZ)
    sx_, sz_ = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))  # lateral da nave
    bx_, bz_ = -math.sin(math.radians(yaw)), -math.cos(math.radians(yaw))  # frente
    yaw_ship = yaw
    term = pl.part("ShipTerminal", (HX, 3, HZ), (5, 4, 1.6), ORANGE, "Metal", orient=(0, yaw, 0), wear=0.05)
    term["ScreenLight"] = light(SODIUM, 0.6, 10)
    term["Panel"] = screen_gui("HANGAR", "Front")
    tree["ShipTerminal"] = term
    ts = {"$className": "Model"}
    for side in (-1, 1):
        ts[f"Foot{'L' if side < 0 else 'R'}"] = pl.part(f"ShipTerminalStructure/Foot{side}", (HX + sx_ * side * 2, 0.75, HZ + sz_ * side * 2),
                                                       (0.7, 0.5, 1.4), GRAPHITE, "Metal", orient=(0, yaw, 0), solid=False, deco=True)
    ts["Lamp"] = pl.lamp("ShipTerminalStructure/Lamp", (HX + sx_ * 1.9 - bx_ * 0.3, 5.18, HZ + sz_ * 1.9 - bz_ * 0.3), (0.4, 0.36, 0.4), MOSS)
    tree["ShipTerminalStructure"] = ts

    # ---- SaleStation e ShopTerminal: quiosque de metal pintado sob telhado, laje de concreto
    def station(model_name, key, at, face, size, y, code_n, title, body, roof_col, lamp_col):
        cx, cz = at
        yaw = facing(cx, cz, *face)
        fx, fz = -math.sin(math.radians(yaw)), -math.cos(math.radians(yaw))  # frente
        rx, rz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))  # lateral
        m = {"$className": "Model"}
        main = pl.part(f"{model_name}/{key}", (cx, y, cz), size, body, "Metal", orient=(0, yaw, 0), wear=0.05)
        main["Panel"] = screen_gui(title.upper(), "Front")
        d = {"$className": "Model"}
        base = f"{model_name}/Base"
        d["Floor"] = pl.part(f"{base}/Floor", (cx, 0.62, cz), (19, 0.24, 19), CONCRETE, "Concrete",
                             orient=(0, yaw + jitter(base, 4), 0), query=False, CastShadow=False, wear=0.06)
        # caixa pintada no chão diante do balcão (onde o jogador para)
        ox, oz = cx + fx * 4.2, cz + fz * 4.2
        for i, (u, v, sl, sw) in enumerate([(0, 1.6, 7, 0.25), (0, -1.6, 7, 0.25), (3.4, 0, 0.25, 3.4), (-3.4, 0, 0.25, 3.4)]):
            d[f"Paint{i}"] = pl.part(f"{base}/Paint{i}", (ox + rx * u + fx * v, 0.76, oz + rz * u + fz * v),
                                     (sl, 0.04, sw), MUSTARD, "SmoothPlastic", orient=(0, yaw, 0), solid=False,
                                     deco=True, wear=0.1)
        d["StatusLamp"] = pl.lamp(f"{base}/StatusLamp",
                                  (cx + rx * (size[0] / 2 - 0.5), y + size[1] / 2 + 0.18, cz + rz * (size[0] / 2 - 0.5)),
                                  (0.4, 0.36, 0.4), lamp_col, orient=(0, yaw, 0))
        bx, bz = cx - fx * 5, cz - fz * 5
        for side in (-1, 1):
            px, pz = bx + rx * side * 6, bz + rz * side * 6
            tag = "L" if side < 0 else "R"
            d[f"Post{tag}"] = pl.part(f"{base}/Post{side}", (px, 5.5, pz), (0.9, 10, 0.9), GRAPHITE, "Metal",
                                      orient=(0, yaw, 0), query=False, CastShadow=False, wear=0.06)
            d[f"Foot{tag}"] = pl.part(f"{base}/Foot{side}", (px, 0.9, pz), (1.8, 0.3, 1.8), GRAPHITE, "DiamondPlate",
                                      orient=(0, yaw, 0), solid=False, deco=True, wear=0.06)
        rfx, rfz = cx - fx * 2, cz - fz * 2
        d["Roof"] = pl.part(f"{base}/Roof", (rfx, 10.9, rfz), (14.4, 0.5, 8.6), roof_col, "CorrodedMetal",
                            orient=(-4, yaw, jitter(base + "roof", 1.5)), query=False, CastShadow=False, wear=0.05)
        d["RoofLamp"] = pl.lamp(f"{base}/RoofLamp", (rfx + fx * 3.2, 10.35, rfz + fz * 3.2), (2.4, 0.22, 0.5),
                                orient=(0, yaw, 0), glow=(1.1, 18))
        # caixotes ao lado do balcão (fora da caixa pintada)
        for i, (side, s, lift) in enumerate([(-1, 3.0, 0), (1, 2.6, 0), (1, 2.0, 2.6)]):
            px, pz = cx + rx * side * 6.6 - fx * 1.5, cz + rz * side * 6.6 - fz * 1.5
            k = f"{base}/Crate{i}"
            d[f"Crate{i}"] = pl.part(k, (px, 0.74 + lift + s / 2, pz), (s, s, s * 0.9), WOOD, "WoodPlanks",
                                     orient=(0, yaw + 2 + jitter(k, 5), 0), query=False, wear=0.08)
        sgn, sgf = sign(pl, f"Signs/{title.upper()}", (bx + fx * 0.6, 7.6, bz + fz * 0.6), (11, 3, 0.4),
                        (0, yaw, 0), f"{code}-{code_n:02d}", title, faces=("Front", "Back"))
        return m, main, d, sgn, sgf

    sale_m, counter, sale_deco, sale_sign, sale_frame = station(
        "SaleStation", "Counter", lay["sale"], lay["sale_face"], (8, 4, 3), 2.5, 2, "Venda", GRAPHITE, ORANGE, MOSS)
    sale_m["Counter"] = counter
    sale_m["Structure"] = sale_deco
    tree["SaleStation"] = sale_m
    _, shop, shop_deco, shop_sign, shop_frame = station(
        "ShopStructure", "ShopTerminal", lay["shop"], lay["shop_face"], (5, 4, 1.6), 3, 3, "Loja", ORANGE, BONE, ORANGE)
    tree["ShopTerminal"] = shop
    tree["ShopStructure"] = {"$className": "Model", "Structure": shop_deco}

    # ---- Caminhos (12 studs): chapas metálicas gastas, tons variados, sem faixas de luz
    paths = {"$className": "Model"}
    for i, ((ax, az), (bx, bz)) in enumerate(lay["paths"]):
        length = math.hypot(bx - ax, bz - az)
        yaw = math.degrees(math.atan2(bx - ax, bz - az))
        n = max(3, round(length / 9.5))
        seg = length / n
        for k in range(n):
            t = (k + 0.5) / n
            key = f"Paths/Plate{i}_{k}"
            mat = "CorrodedMetal" if zlib.crc32(key.encode()) % 4 == 0 else "DiamondPlate"
            paths[f"Plate{i}_{k}"] = pl.part(
                key, (ax + (bx - ax) * t, 0.55 + (k % 2) * 0.02, az + (bz - az) * t), (11.6, 0.3, seg + 0.35),
                mix(PLATE, th["dust"], 0.3), mat, orient=(0, yaw + jitter(key, 1.2), 0), query=False,
                CastShadow=False, wear=0.08)
    # postes de luz de sódio ao lado dos caminhos (fora da faixa reservada)
    posts = {"$className": "Model"}

    def lamp_spots():
        """Até 5 pontos ao lado dos caminhos, livres de áreas reservadas e longe uns dos outros."""
        chosen, taken = [], []
        for t in (0.4, 0.7, 0.55, 0.85, 0.25):
            for side in (1, -1):
                for pi_, ((ax, az), (bx, bz)) in enumerate(lay["paths"]):
                    L = math.hypot(bx - ax, bz - az)
                    x = ax + (bx - ax) * t + (bz - az) / L * side * 7.6
                    z = az + (bz - az) * t - (bx - ax) / L * side * 7.6
                    if layout.clearance(pid, x, z) > 0.6 and all(math.hypot(x - u, z - v) > 24 for u, v in taken):
                        chosen.append((pi_, t, side)), taken.append((x, z))
        return chosen[:5]
    for i, (pi_, t, side) in enumerate(lamp_spots()):
        (ax, az), (bx, bz) = lay["paths"][pi_]
        L = math.hypot(bx - ax, bz - az)
        ux, uz = (bx - ax) / L, (bz - az) / L
        nx, nz = uz * side, -ux * side  # normal ao caminho
        px, pz = ax + (bx - ax) * t + nx * 7.6, az + (bz - az) * t + nz * 7.6
        yaw = math.degrees(math.atan2(-nx, -nz))  # braço aponta para o caminho
        key = f"LampPosts/Post{i}"
        posts[f"Pole{i}"] = pl.part(key, (px, 3.9, pz), (0.45, 7, 0.45), GRAPHITE, "Metal",
                                    orient=(jitter(key, 1.5), 0, jitter(key + "z", 1.5)), query=False, wear=0.06)
        posts[f"Arm{i}"] = pl.part(key + "Arm", (px - nx * 0.9, 7.3, pz - nz * 0.9), (0.25, 0.25, 2.2), GRAPHITE,
                                   "Metal", orient=(0, yaw, 0), solid=False, deco=True)
        posts[f"Lamp{i}"] = pl.lamp(key + "Lamp", (px - nx * 1.8, 7.05, pz - nz * 1.8), (0.7, 0.25, 0.5),
                                    orient=(0, yaw, 0), glow=(0.9, 16) if i % 2 == 0 else None)
    tree["Paths"] = paths
    tree["LampPosts"] = posts

    # ---- Mina: um ou mais pisos (planet_layout), borda pintada e lâmpadas
    mine_trim = {"$className": "Model"}
    for i, floor in enumerate(lay["floors"]):
        main = i == lay["main_floor"]
        path = "MiningPlatform" if main else f"MineTrim/Floor{i}"
        tone = th.get("floor_colors", [th["platform"]] * 9)[i]
        rise = lay.get("lift", 0) * i  # pisos que se cruzam: alturas diferentes, sem piscar
        if floor[0] == "disc":
            (fx_, fz_), radius = floor[1:]
            part = pl.part(path, (fx_, 0.7, fz_), (0.4, radius * 2, radius * 2), tone, th["floor_mat"],
                           orient=(0, 0, 90), shape="Cylinder", wear=0.04)
            n = 20 if lay.get("lift") else 8 if radius < 25 else 24
            for k in range(n):  # aro pintado em pedaços, com falhas de tinta gasta
                if zlib.crc32(f"{pid}/{i}/{k}".encode()) % 6 == 0:
                    continue
                a = 360 / n * (k + 0.5)
                x, z = layout.polar((fx_, fz_), radius - 0.5, a)
                mine_trim[f"Edge{i}_{k}"] = pl.part(f"MineTrim/Edge{i}_{k}", (x, 0.92, z),
                                                    (0.35, 0.04, 2 * math.pi * radius / n * 0.9), MUSTARD, "SmoothPlastic",
                                                    orient=(0, -a, 0), solid=False, deco=True, wear=0.12)
            for k in range(4):
                x, z = layout.polar((fx_, fz_), radius - 0.8, 45 + 90 * k)
                mine_trim[f"Lamp{i}_{k}"] = pl.lamp(f"MineTrim/Lamp{i}_{k}", (x, 1.05, z))
        else:
            (fx_, fz_), length, width, turn = floor[1:]
            part = pl.part(path, (fx_, 0.7 + rise, fz_), (length, 0.4, width), tone, th["floor_mat"],
                           orient=(0, turn, 0), wear=0.04)
            c, sn = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            local = lambda u, w: (fx_ + u * c + w * sn, fz_ - u * sn + w * c)
            for side in (-1, 1) if not lay.get("lift") else ():
                x, z = local(0, side * (width / 2 - 0.4))
                mine_trim[f"Edge{i}_{side}"] = pl.part(f"MineTrim/Edge{i}_{side}", (x, 0.92, z), (length - 0.8, 0.04, 0.35),
                                                       MUSTARD, "SmoothPlastic", orient=(0, turn, 0), solid=False,
                                                       deco=True, wear=0.12)
                for k in range(5):
                    x, z = local(length * (k / 4 - 0.5) * 0.97, side * (width / 2 - 0.8))
                    mine_trim[f"Lamp{i}_{side}_{k}"] = pl.lamp(f"MineTrim/Lamp{i}_{side}_{k}", (x, 1.05, z))
            for k in range(8) if not lay.get("lift") else ():  # tracejado no eixo da avenida
                x, z = local(-length / 2 + length / 8 * (k + 0.5), 0)
                mine_trim[f"Dash{k}"] = pl.part(f"MineTrim/Dash{k}", (x, 0.92, z), (6, 0.04, 0.4), BONE, "SmoothPlastic",
                                                orient=(0, turn, 0), solid=False, deco=True, wear=0.12)
        if main:
            tree["MiningPlatform"] = part
        else:
            mine_trim[f"Floor{i}"] = part
    floor_art(pl, pid, lay, mine_trim)
    tree["MineTrim"] = mine_trim
    tree["MeteorSite"] = meteor_site(pl, *lay["meteor"], th["rim"], th["rim_mat"], f"{code}-05", lay["pad"])
    tree["Ranking"] = ranking_plaza.plaza(pl, lay["rank"], lay["pad"], pid)

    deposits = {"$className": "Folder"}
    ores = zone_ores(pid)
    assert len(ores) == 3, ores
    for col, oid in enumerate(ores):
        name, color = ore_info(oid)
        base_col = mix(color, th["ground"], 0.55)
        f = {"$className": "Folder"}
        for row, (x, z) in enumerate(lay["deposits"][col]):
            f[f"Base{row}"] = pl.part(f"OreDeposits/{oid}/Base{row}", (x, 2.4, z), (7, 3, 6), base_col,
                                      th["rim_mat"], orient=(0, row * 25, 0))
            f[f"Sample{row}"] = pl.part(f"OreDeposits/{oid}/Sample{row}", (x, 5, z), (2.5, 5, 2.5), color,
                                        "SmoothPlastic", orient=(12, row * 30, 15))
        nx_, nz_ = (sum(p[k] for p in lay["deposits"][col]) / 3 for k in (0, 1))
        np_ = pl.part(f"OreDeposits/{oid}/Name", (nx_, 11, nz_), (1, 1, 1), color, solid=False, query=False,
                      Transparency=1, CanTouch=False)
        np_["Label"] = ore_billboard(f"{code}-{'ABC'[col]}", name)
        f["Name"] = np_
        deposits[oid] = f
    tree["OreDeposits"] = deposits

    # ---- Placas (osso, etiqueta numerada laranja, texto tinta)
    signs = {"$className": "Model"}
    signs["NAVE"], signs["NAVEFrame"] = sign(pl, "Signs/NAVE", (HX - bx_ * 1.6, 8.2, HZ - bz_ * 1.6), (10, 3, 0.4), (0, yaw_ship, 0),
                                             f"{code}-01", "Nave")
    for side in (-1, 1):
        signs[f"NavePost{'L' if side < 0 else 'R'}"] = pl.part(f"Signs/NavePost{side}", (HX + sx_ * side * 5.4 - bx_ * 1.6, 4.8, HZ + sz_ * side * 5.4 - bz_ * 1.6),
                                                              (0.6, 9.6, 0.6), GRAPHITE, "Metal", query=False,
                                                              CastShadow=False, wear=0.06)
    signs["VENDA"], signs["VENDAFrame"] = sale_sign, sale_frame
    signs["LOJA"], signs["LOJAFrame"] = shop_sign, shop_frame
    gx, gz, gyaw = lay["gate"]
    ux, uz = math.cos(math.radians(gyaw)), -math.sin(math.radians(gyaw))
    for side in (-1, 1):
        tag = "L" if side < 0 else "R"
        signs[f"MinePost{tag}"] = pl.part(f"Signs/MinePost{side}", (gx + ux * side * 8, 5, gz + uz * side * 8), (1, 10, 1),
                                          GRAPHITE, "Metal", orient=(0, gyaw, 0), query=False, CastShadow=False, wear=0.06)
        signs[f"MineLamp{tag}"] = pl.lamp(f"Signs/MineLamp{side}", (gx + ux * side * 6.5, 8.85, gz + uz * side * 6.5),
                                          (0.5, 0.3, 0.5), glow=(0.8, 14) if side > 0 else None)
    signs["MINA"], signs["MINAFrame"] = sign(pl, "Signs/MINA", (gx, 11, gz), (18, 3, 0.5), (0, gyaw, 0),
                                             f"{code}-04", f"Mina {th.get('of', 'de')} {th['name']}", faces=("Back", "Front"))
    signs["MineBeam"] = pl.part("Signs/MineBeam", (gx, 9.25, gz), (17, 0.5, 0.6), ORANGE, "Metal", orient=(0, gyaw, 0),
                                solid=False, deco=True, wear=0.06)
    tree["Signs"] = signs

    tree["Art"] = {"$path": f"planet-{pid.lower()}-art.project.json"}
    tree["Pit"] = {"$path": f"pit-{pid.lower()}.project.json"}  # entrada do Buraco: tools/build_pit.py
    return pl, {"name": f"planet{pid}", "tree": tree}

# ---------------------------------------------------------------- checagens
def rot_matrix(o):
    """Roblox: Orientation aplicada como Y, depois X, depois Z (R = Ry·Rx·Rz)."""
    if not o:
        return None
    x, y, z = (math.radians(v) for v in o)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    Rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    mm = lambda A, B: [[sum(A[i][k] * B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return mm(mm(Ry, Rx), Rz)


def seg_box(o, d, c, size, R):
    h = [s / 2 for s in size]
    rel = [o[i] - c[i] for i in range(3)]
    if R:
        lo = [sum(R[j][i] * rel[j] for j in range(3)) for i in range(3)]
        ld = [sum(R[j][i] * d[j] for j in range(3)) for i in range(3)]
    else:
        lo, ld = rel, d
    t0, t1 = 0.0, 1.0
    for i in range(3):
        if abs(ld[i]) < 1e-9:
            if abs(lo[i]) > h[i]:
                return False
        else:
            a, b = (-h[i] - lo[i]) / ld[i], (h[i] - lo[i]) / ld[i]
            if a > b:
                a, b = b, a
            t0, t1 = max(t0, a), min(t1, b)
            if t0 > t1:
                return False
    return True


def check_sight(pl):
    # O raio do servidor só enxerga peças consultáveis; depósitos não bloqueiam uns aos outros.
    blockers = [(p, pr) for p, pr in pl.parts if pr.get("CanQuery", True) and not p.startswith("OreDeposits/")]
    bad = []
    total = 0
    for p, pr in pl.parts:
        if not (p.startswith("OreDeposits/") and p.split("/")[-1].startswith("Base")):
            continue
        tgt = pr["Position"]
        sample = dict(pl.parts)[p.replace("Base", "Sample")]["Position"]
        for dist in (5, 8, 11, 14, 17):
            for k in range(16):
                a = 2 * math.pi * k / 16
                fx, fz = tgt[0] + math.cos(a) * dist, tgt[2] + math.sin(a) * dist
                rx, rz = fx - pl.ox, fz - pl.oz
                floor = 0.9 if layout.on_floor(pl.pid, rx, rz) else 0.5
                head = [fx, floor + 4.5, fz]
                total += 1
                ok = False
                for point in (tgt, [tgt[0], tgt[1] + 1.3, tgt[2]], sample):
                    d = [point[i] - head[i] for i in range(3)]
                    hit = [bp for bp, bpr in blockers
                           if bp != "Ground/Disc" and seg_box(head, d, bpr["Position"], bpr["Size"], rot_matrix(bpr.get("Orientation")))]
                    if not hit:
                        ok = True
                        break
                if not ok:
                    bad.append((p, round(rx, 1), round(rz, 1), hit))
    return total, bad


def check_reserved(pl):
    """Peças sólidas deste gerador dentro das áreas reservadas que não fazem parte do layout jogável."""
    allowed = ("ArrivalPad", "ShipTerminal", "SaleStation/", "ShopStructure/", "MiningPlatform", "OreDeposits/",
               "Paths/", "Ground/Disc", "Signs/", "MineTrim/Floor", "MeteorSite/")
    out = []
    for p, pr in pl.parts:
        if pr.get("CanCollide", True) is False or p.startswith(allowed):
            continue
        x, z = pr["Position"][0] - pl.ox, pr["Position"][2] - pl.oz
        if layout.clearance(pl.pid, x, z) < 0:
            out.append(p)
    return out


def count_parts(node):
    n = 1 if isinstance(node, dict) and node.get("$className") == "Part" else 0
    if isinstance(node, dict):
        n += sum(count_parts(v) for k, v in node.items() if not k.startswith("$"))
    return n


def main():
    ok = True
    for pid in THEMES:
        pl, data = build(pid)
        path = os.path.join(WORLD, f"planet-{pid.lower()}.project.json")
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        plaza = count_parts(data["tree"]["Ranking"])
        n = count_parts(data["tree"]) - plaza
        total, bad = check_sight(pl)
        res = check_reserved(pl)
        print(f"{pid}: origem X={pl.ox:g} Z={pl.oz:g}; {n} peças + {plaza} da praça do Top 50; visão {total - len(bad)}/{total} posições livres;"
              f" sólidos indevidos em áreas reservadas: {len(res)}")
        for b in bad[:10]:
            print("  bloqueio:", b)
        for r in res:
            print("  reservado:", r)
        if n > PART_BUDGET or plaza > PLAZA_BUDGET or bad or res:
            ok = False
    if not ok:
        print("FALHA nas checagens", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
