#!/usr/bin/env python3
"""Gera o layout jogável dos planetas Vulkar, Cryon e Nebulon.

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

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CONFIG = os.path.join(ROOT, "src", "shared", "MiningConfig.luau")
WORLD = os.path.join(ROOT, "src", "world")
PART_BUDGET = 250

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
        patch=None, platform=(0.25, 0.22, 0.21),
    ),
    "Cryon": dict(
        name="Cryon", code="CR", seed=48,
        ground=(0.72, 0.82, 0.89), ground_mat="Glacier",
        under=[(0.55, 0.68, 0.8), (0.42, 0.55, 0.7), (0.3, 0.42, 0.58)], under_mat="Ice",
        rim=(0.76, 0.86, 0.93), rim_mat="Ice",
        crack=((0.45, 0.6, 0.74), "Ice"), dust=(0.5, 0.56, 0.62),
        patch=((0.93, 0.95, 0.97), "Snow"), platform=(0.36, 0.39, 0.43),
    ),
    "Nebulon": dict(
        name="Nebulon", code="NB", seed=72,
        ground=(0.17, 0.14, 0.22), ground_mat="Slate",
        under=[(0.13, 0.1, 0.19), (0.19, 0.13, 0.27), (0.25, 0.15, 0.35)], under_mat="Slate",
        rim=(0.21, 0.17, 0.28), rim_mat="Slate",
        crack=((0.27, 0.19, 0.36), "Slate"), dust=(0.3, 0.26, 0.36),
        patch=None, platform=(0.23, 0.21, 0.27),
    ),
}

# ---------------------------------------------------------------- áreas reservadas (relativas)
PATHS = [((0, 70), (0, -36)), ((0, 70), (60, 40)), ((0, 70), (-60, 40))]


def seg_dist(p, a, b):
    ax, az = a; bx, bz = b; px, pz = p
    dx, dz = bx - ax, bz - az
    t = max(0, min(1, ((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz)))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz))


def reserved(x, z, margin=0.0):
    if -45 - margin <= x <= 45 + margin and -95 - margin <= z <= -25 + margin:
        return True
    if math.hypot(x, z - 80) < 26 + margin:
        return True
    if math.hypot(x - 60, z - 40) < 18 + margin or math.hypot(x + 60, z - 40) < 18 + margin:
        return True
    return any(seg_dist((x, z), a, b) < 6 + margin for a, b in PATHS)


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
    hint = label("clique para minerar", (0.36, 0.35, 0.32), udim2(1, -64, 0.32, 0), pos=udim2(0, 58, 0.6, 0),
                 font="GothamMedium", align="Left")
    for node in (nm, hint):
        node["$properties"]["ZIndex"] = 3
    plate["OreName"] = nm
    plate["Hint"] = hint
    corner = {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0, 4]}}}
    shadow["Corner"] = corner
    return {"$className": "BillboardGui",
            "$properties": {"Size": udim2(0, 250, 0, 56), "AlwaysOnTop": False, "MaxDistance": 110,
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


# ---------------------------------------------------------------- construção
def build(pid):
    th = THEMES[pid]
    code = th["code"]
    rnd = random.Random(th["seed"])
    pl = Planet(pid)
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
        if any(reserved(px, pz, 3) or math.hypot(px, pz) > 150 for px, pz in ((x, z), (x + dx, z + dz), (x - dx, z - dz))):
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
            if reserved(x, z, rad + 2) or math.hypot(x, z) + rad > 150:
                continue
            g[f"Snow{n}"] = pl.part(f"Ground/Snow{n}", (x, 0.55, z), (0.2, rad * 2, rad * 2 * rnd.uniform(0.7, 1)),
                                    th["patch"][0], th["patch"][1], orient=(0, rnd.uniform(0, 180), 90),
                                    shape="Cylinder", solid=False, deco=True)
            n += 1
    tree["Ground"] = g

    # ---- ArrivalPad 18×1,2×18 em (0, 0,6, 70): chapa grafite com pintura de pouso
    pad = pl.part("ArrivalPad", (0, 0.6, 70), (18, 1.2, 18), GRAPHITE, "DiamondPlate", wear=0.05)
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
    h = 8.3  # listras na borda interna da chapa (borda em 9)
    for i, (a, b) in enumerate([((-h, 70 - h), (h, 70 - h)), ((h, 70 - h), (h, 70 + h)),
                                ((h, 70 + h), (-h, 70 + h)), ((-h, 70 + h), (-h, 70 - h))]):
        side = {"$className": "Model"}
        hazard_band(pl, side, f"PadStripes/Side{i}", a, b, 1.23, 7)
        stripes[f"Side{i}"] = side
    for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]):
        stripes[f"Lamp{i}"] = pl.lamp(f"PadStripes/Lamp{i}", (sx * 8.55, 1.35, 70 + sz * 8.55))
    tree["PadStripes"] = stripes

    # ---- ShipTerminal (0, 3, 92), frente para a plataforma de chegada: armário laranja sobre pés
    yaw = facing(0, 92, 0, 70)
    term = pl.part("ShipTerminal", (0, 3, 92), (5, 4, 1.6), ORANGE, "Metal", orient=(0, yaw, 0), wear=0.05)
    term["ScreenLight"] = light(SODIUM, 0.6, 10)
    term["Panel"] = screen_gui("HANGAR", "Front")
    tree["ShipTerminal"] = term
    ts = {"$className": "Model"}
    for side in (-1, 1):
        ts[f"Foot{'L' if side < 0 else 'R'}"] = pl.part(f"ShipTerminalStructure/Foot{side}", (side * 2, 0.75, 92),
                                                       (0.7, 0.5, 1.4), GRAPHITE, "Metal", solid=False, deco=True)
    ts["Lamp"] = pl.lamp("ShipTerminalStructure/Lamp", (1.9, 5.18, 92.3), (0.4, 0.36, 0.4), MOSS)
    tree["ShipTerminalStructure"] = ts

    # ---- SaleStation e ShopTerminal: quiosque de metal pintado sob telhado, laje de concreto
    def station(model_name, key, cx, cz, size, y, code_n, title, body, roof_col, lamp_col):
        yaw = facing(cx, cz, 0, 70)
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
                        (0, yaw, 0), f"{code}-{code_n:02d}", title)
        return m, main, d, sgn, sgf

    sale_m, counter, sale_deco, sale_sign, sale_frame = station(
        "SaleStation", "Counter", 60, 40, (8, 4, 3), 2.5, 2, "Venda", GRAPHITE, ORANGE, MOSS)
    sale_m["Counter"] = counter
    sale_m["Structure"] = sale_deco
    tree["SaleStation"] = sale_m
    _, shop, shop_deco, shop_sign, shop_frame = station(
        "ShopStructure", "ShopTerminal", -60, 40, (5, 4, 1.6), 3, 3, "Loja", ORANGE, BONE, ORANGE)
    tree["ShopTerminal"] = shop
    tree["ShopStructure"] = {"$className": "Model", "Structure": shop_deco}

    # ---- Caminhos (12 studs): chapas metálicas gastas, tons variados, sem faixas de luz
    paths = {"$className": "Model"}
    for i, ((ax, az), (bx, bz)) in enumerate(PATHS):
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
    for i, (pi_, t, side) in enumerate([(0, 0.38, 1), (0, 0.72, -1), (1, 0.55, 1), (2, 0.55, -1)]):
        (ax, az), (bx, bz) = PATHS[pi_]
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

    # ---- Mina: piso de chapa, bordas pintadas, faixa de segurança na entrada, lâmpadas nos cantos
    tree["MiningPlatform"] = pl.part("MiningPlatform", (0, 0.7, -58), (80, 0.4, 44), th["platform"], "DiamondPlate",
                                     wear=0.04)
    mine_trim = {"$className": "Model"}
    for i, (x, z, sx, sz) in enumerate([(0, -36.4, 79.2, 0.35), (0, -79.6, 79.2, 0.35), (-39.6, -58, 0.35, 43.2), (39.6, -58, 0.35, 43.2)]):
        mine_trim[f"Edge{i}"] = pl.part(f"MineTrim/Edge{i}", (x, 0.92, z), (sx, 0.04, sz), MUSTARD, "SmoothPlastic",
                                        solid=False, deco=True, wear=0.12)
    entry = {"$className": "Model"}
    hazard_band(pl, entry, "MineTrim/Entry", (-7, -37.4), (7, -37.4), 0.93, 8, across=1.2)
    mine_trim["Entry"] = entry
    for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]):
        mine_trim[f"Lamp{i}"] = pl.lamp(f"MineTrim/Lamp{i}", (sx * 39.2, 1.05, -58 + sz * 21.2))
    tree["MineTrim"] = mine_trim

    deposits = {"$className": "Folder"}
    ores = zone_ores(pid)
    assert len(ores) == 3, ores
    for col, oid in enumerate(ores):
        name, color = ore_info(oid)
        x = (-24, 0, 24)[col]
        base_col = mix(color, th["ground"], 0.55)
        f = {"$className": "Folder"}
        for row, z in enumerate((-46, -58, -70)):
            f[f"Base{row}"] = pl.part(f"OreDeposits/{oid}/Base{row}", (x, 2.4, z), (7, 3, 6), base_col,
                                      th["rim_mat"], orient=(0, row * 25, 0))
            f[f"Sample{row}"] = pl.part(f"OreDeposits/{oid}/Sample{row}", (x, 5, z), (2.5, 5, 2.5), color,
                                        "SmoothPlastic", orient=(12, row * 30, 15))
        np_ = pl.part(f"OreDeposits/{oid}/Name", (x, 11, -58), (1, 1, 1), color, solid=False, query=False,
                      Transparency=1, CanTouch=False)
        np_["Label"] = ore_billboard(f"{code}-{'ABC'[col]}", name)
        f["Name"] = np_
        deposits[oid] = f
    tree["OreDeposits"] = deposits

    # ---- Placas (osso, etiqueta numerada laranja, texto tinta)
    signs = {"$className": "Model"}
    signs["NAVE"], signs["NAVEFrame"] = sign(pl, "Signs/NAVE", (0, 8.2, 93.6), (10, 3, 0.4), (0, 0, 0),
                                             f"{code}-01", "Nave")
    for side in (-1, 1):
        signs[f"NavePost{'L' if side < 0 else 'R'}"] = pl.part(f"Signs/NavePost{side}", (side * 5.4, 4.8, 93.6),
                                                              (0.6, 9.6, 0.6), GRAPHITE, "Metal", query=False,
                                                              CastShadow=False, wear=0.06)
    signs["VENDA"], signs["VENDAFrame"] = sale_sign, sale_frame
    signs["LOJA"], signs["LOJAFrame"] = shop_sign, shop_frame
    for side in (-1, 1):
        signs[f"MinePost{'L' if side < 0 else 'R'}"] = pl.part(f"Signs/MinePost{side}", (side * 8, 5, -22), (1, 10, 1),
                                                              GRAPHITE, "Metal", query=False, CastShadow=False,
                                                              wear=0.06)
    signs["MINA"], signs["MINAFrame"] = sign(pl, "Signs/MINA", (0, 11, -22), (18, 3, 0.5), (0, 0, 0),
                                             f"{code}-04", f"Mina de {th['name']}", faces=("Back", "Front"))
    signs["MineBeam"] = pl.part("Signs/MineBeam", (0, 9.25, -22), (17, 0.5, 0.6), ORANGE, "Metal",
                                solid=False, deco=True, wear=0.06)
    for side in (-1, 1):
        signs[f"MineLamp{'L' if side < 0 else 'R'}"] = pl.lamp(f"Signs/MineLamp{side}", (side * 6.5, 8.85, -22),
                                                               (0.5, 0.3, 0.5), glow=(0.8, 14) if side > 0 else None)
    tree["Signs"] = signs

    tree["Art"] = {"$path": f"planet-{pid.lower()}-art.project.json"}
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
                floor = 0.9 if (-40 <= rx <= 40 and -80 <= rz <= -36) else 0.5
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
               "Paths/", "Ground/Disc", "Signs/")
    out = []
    for p, pr in pl.parts:
        if pr.get("CanCollide", True) is False or p.startswith(allowed):
            continue
        x, z = pr["Position"][0] - pl.ox, pr["Position"][2] - pl.oz
        if reserved(x, z):
            out.append(p)
    return out


def count_parts(node):
    n = 1 if isinstance(node, dict) and node.get("$className") == "Part" else 0
    if isinstance(node, dict):
        n += sum(count_parts(v) for k, v in node.items() if not k.startswith("$"))
    return n


def main():
    ok = True
    for pid in ("Vulkar", "Cryon", "Nebulon"):
        pl, data = build(pid)
        path = os.path.join(WORLD, f"planet-{pid.lower()}.project.json")
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        n = count_parts(data["tree"])
        total, bad = check_sight(pl)
        res = check_reserved(pl)
        print(f"{pid}: origem X={pl.ox:g} Z={pl.oz:g}; {n} peças; visão {total - len(bad)}/{total} posições livres;"
              f" sólidos indevidos em áreas reservadas: {len(res)}")
        for b in bad[:10]:
            print("  bloqueio:", b)
        for r in res:
            print("  reservado:", r)
        if n > PART_BUDGET or bad or res:
            ok = False
    if not ok:
        print("FALHA nas checagens", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
