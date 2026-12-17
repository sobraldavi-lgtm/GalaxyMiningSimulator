#!/usr/bin/env python3
"""Gera o layout jogável dos planetas Vulkar, Cryon e Nebulon.

Segue o contrato de docs/EXPANSAO-PLANETAS.md (nomes, coordenadas relativas e áreas
reservadas). Lê origens, minérios e cores de src/shared/MiningConfig.luau e escreve
src/world/planet-<id>.project.json (Model) em coordenadas ABSOLUTAS.

O cenário decorativo de cada ilha fica no filho "Art" (planet-<id>-art.project.json,
gerado por tools/build_planet_art.py, de outro responsável).

No final, checa (aproximação com caixas) se alguma peça sólida consultável deste
gerador bloqueia a linha de visão dos jogadores até os depósitos, e o orçamento de
peças (≤ 250 por planeta, sem contar o Art).

Uso (na raiz do projeto): python3 tools/build_planets.py
Determinístico (sementes fixas por planeta).
"""
import json, math, os, random, re, sys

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


# ---------------------------------------------------------------- temas
THEMES = {
    "Vulkar": dict(
        name="VULKAR", seed=24,
        ground=(0.15, 0.12, 0.12), ground_mat="Basalt",
        under=[(0.11, 0.08, 0.08), (0.2, 0.08, 0.05), (0.32, 0.1, 0.04)], under_mat="Basalt",
        rim=(0.12, 0.1, 0.1), rim_mat="Basalt",
        accent=(1.0, 0.42, 0.12), accent2=(1.0, 0.75, 0.2),
        line_colors=[(1.0, 0.42, 0.12), (1.0, 0.27, 0.08), (1.0, 0.6, 0.15)],
        metal=(0.14, 0.13, 0.15), panel=(0.09, 0.07, 0.08), text=(1.0, 0.72, 0.35),
        patch=None, platform=(0.2, 0.15, 0.14),
    ),
    "Cryon": dict(
        name="CRYON", seed=48,
        ground=(0.66, 0.82, 0.93), ground_mat="Glacier",
        under=[(0.5, 0.7, 0.86), (0.36, 0.55, 0.78), (0.24, 0.4, 0.66)], under_mat="Ice",
        rim=(0.72, 0.88, 0.98), rim_mat="Ice",
        accent=(0.31, 0.76, 1.0), accent2=(0.49, 1.0, 0.8),
        line_colors=[(0.31, 0.76, 1.0), (0.49, 1.0, 0.8), (0.62, 0.91, 1.0)],
        metal=(0.15, 0.2, 0.3), panel=(0.07, 0.11, 0.2), text=(0.62, 0.93, 1.0),
        patch=((0.93, 0.97, 1.0), "Snow"), platform=(0.2, 0.27, 0.38),
    ),
    "Nebulon": dict(
        name="NEBULON", seed=72,
        ground=(0.17, 0.12, 0.26), ground_mat="Slate",
        under=[(0.13, 0.09, 0.22), (0.2, 0.1, 0.32), (0.28, 0.12, 0.45)], under_mat="Slate",
        rim=(0.22, 0.15, 0.34), rim_mat="Slate",
        accent=(0.75, 0.29, 1.0), accent2=(1.0, 0.48, 0.95),
        line_colors=[(1.0, 0.48, 0.95), (0.42, 0.29, 1.0), (0.3, 0.9, 1.0)],
        metal=(0.15, 0.12, 0.24), panel=(0.08, 0.06, 0.15), text=(1.0, 0.7, 0.98),
        patch=None, platform=(0.18, 0.14, 0.28),
    ),
}
PATH_COLOR = (0.13, 0.14, 0.18)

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


# ---------------------------------------------------------------- helpers de instâncias
class Planet:
    def __init__(self, pid):
        self.pid = pid
        self.ox, self.oz = planet_origin(pid)
        self.parts = []  # (caminho, props) para checagens

    def P(self, x, y, z):
        return [round(self.ox + x, 3), round(y, 3), round(self.oz + z, 3)]

    def part(self, path, pos, size, color, material="SmoothPlastic", orient=None, shape=None,
             solid=True, query=None, deco=False, **extra):
        """Part ancorada. deco=True: sem colisão de toque/consulta/sombra.
        solid=False: atravessável. query=None usa o padrão (True, exceto deco)."""
        props = {"Anchored": True, "Size": [round(v, 3) for v in size], "Position": self.P(*pos),
                 "Color": [round(c, 3) for c in color], "Material": material,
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


def text_label(text, color, bg=None, font="GothamBlack"):
    props = {"Size": {"UDim2": [[1, 0], [1, 0]]}, "Text": text, "TextColor3": [round(c, 3) for c in color],
             "TextScaled": True, "TextWrapped": True, "Font": font}
    if bg:
        props.update({"BackgroundColor3": [round(c, 3) for c in bg], "BackgroundTransparency": 0.15})
    else:
        props["BackgroundTransparency"] = 1
    return {"$className": "TextLabel", "$properties": props}


def surface_gui(text, color, face, ppm=40):
    return {"$className": "SurfaceGui",
            "$properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": ppm,
                            "MaxDistance": 160, "LightInfluence": 0.1},
            "Text": text_label(text, color),
            "Padding": {"$className": "UIPadding", "$properties": {
                "PaddingLeft": {"UDim": [0.06, 0]}, "PaddingRight": {"UDim": [0.06, 0]},
                "PaddingTop": {"UDim": [0.12, 0]}, "PaddingBottom": {"UDim": [0.12, 0]}}}}


def billboard(text):
    return {"$className": "BillboardGui",
            "$properties": {"Size": {"UDim2": [[0, 290], [0, 66]]}, "AlwaysOnTop": False, "MaxDistance": 110},
            "Text": text_label(text, (0.84, 0.93, 1), bg=(0.08, 0.12, 0.18), font="GothamBold"),
            "Padding": {"$className": "UIPadding", "$properties": {
                "PaddingLeft": {"UDim": [0, 8]}, "PaddingRight": {"UDim": [0, 8]},
                "PaddingTop": {"UDim": [0, 6]}, "PaddingBottom": {"UDim": [0, 6]}}},
            "Corner": {"$className": "UICorner", "$properties": {"CornerRadius": {"UDim": [0, 8]}}}}


def light(color, brightness=1.2, rng=16):
    return {"$className": "PointLight", "$properties": {
        "Color": [round(c, 3) for c in color], "Brightness": brightness, "Range": rng, "Shadows": False}}


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def facing(x, z, tx, tz):
    """Orientação Y para a face Front (-Z local) apontar de (x,z) para (tx,tz)."""
    return math.degrees(math.atan2(-(tx - x), -(tz - z)))


# ---------------------------------------------------------------- construção
def build(pid):
    th = THEMES[pid]
    rnd = random.Random(th["seed"])
    pl = Planet(pid)
    tree = {"$className": "Model"}

    # ---- Ground: disco raio 160 (topo y=0,5), base em camadas, borda de penhascos, linhas de destaque
    g = {"$className": "Model"}
    g["Disc"] = pl.part("Ground/Disc", (0, -1.5, 0), (4, 320, 320), th["ground"], th["ground_mat"],
                        orient=(0, 0, 90), shape="Cylinder")
    for i, (r, t, y) in enumerate([(150, 10, -8.5), (118, 14, -20), (78, 18, -35), (36, 22, -54)]):
        g[f"Under{i}"] = pl.part(f"Ground/Under{i}", (0, y, 0), (t, r * 2, r * 2),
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
    # fendas / linhas finas Neon (sem colisão) fora das áreas reservadas
    n_lines = 0
    tries = 0
    while n_lines < 26 and tries < 2000:
        tries += 1
        r = math.sqrt(rnd.uniform(0.04, 1)) * 145
        a = rnd.uniform(0, 2 * math.pi)
        x, z = math.cos(a) * r, math.sin(a) * r
        length = rnd.uniform(8, 22)
        yaw = rnd.uniform(0, 180)
        dx, dz = math.sin(math.radians(yaw)) * length / 2, math.cos(math.radians(yaw)) * length / 2
        if any(reserved(px, pz, 3) or math.hypot(px, pz) > 150 for px, pz in ((x, z), (x + dx, z + dz), (x - dx, z - dz))):
            continue
        col = rnd.choice(th["line_colors"])
        g[f"Line{n_lines}"] = pl.part(f"Ground/Line{n_lines}", (x, 0.52, z), (rnd.uniform(0.25, 0.5), 0.06, length),
                                      col, "Neon", orient=(0, yaw, 0), solid=False, deco=True)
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
            g[f"Snow{n}"] = pl.part(f"Ground/Snow{n}", (x, 0.55, z), (0.2, rad * 2, rad * 2), th["patch"][0],
                                    th["patch"][1], orient=(0, 0, 90), shape="Cylinder", solid=False, deco=True)
            n += 1
    tree["Ground"] = g

    # ---- ArrivalPad 18×1,2×18 em (0, 0,6, 70) + anel neon
    pad = pl.part("ArrivalPad", (0, 0.6, 70), (18, 1.2, 18), (0.12, 0.13, 0.17), "DiamondPlate")
    pad["PadLight"] = light(th["accent"], 1.5, 22)
    tree["ArrivalPad"] = pad
    arr = {"$className": "Model"}
    for i, (x, z, sx, sz) in enumerate([(0, 61.3, 17.4, 0.3), (0, 78.7, 17.4, 0.3), (-8.7, 70, 0.3, 17.4), (8.7, 70, 0.3, 17.4)]):
        arr[f"Edge{i}"] = pl.part(f"ArrivalRing/Edge{i}", (x, 1.23, z), (sx, 0.06, sz), th["accent"], "Neon",
                                  solid=False, deco=True)
    arr["Core"] = pl.part("ArrivalRing/Core", (0, 1.22, 70), (0.06, 8, 8), th["accent2"], "Neon",
                          orient=(0, 0, 90), shape="Cylinder", solid=False, deco=True, Transparency=0.55)
    tree["ArrivalRing"] = arr

    # ---- ShipTerminal (0, 3, 92), frente para a plataforma de chegada
    yaw = facing(0, 92, 0, 70)
    tree["ShipTerminal"] = pl.part("ShipTerminal", (0, 3, 92), (5, 4, 1.6), th["metal"], "Metal", orient=(0, yaw, 0))
    tree["ShipTerminal"]["ScreenLight"] = light(th["accent"], 1, 12)

    # ---- SaleStation e ShopTerminal
    def station(model_name, key, cx, cz, size, y, label, accent):
        yaw = facing(cx, cz, 0, 70)
        fx, fz = -math.sin(math.radians(yaw)), -math.cos(math.radians(yaw))  # frente
        rx, rz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))  # lateral
        m = {"$className": "Model"}
        main = pl.part(f"{model_name}/{key}", (cx, y, cz), size, th["metal"], "Metal", orient=(0, yaw, 0))
        main["Glow"] = light(accent, 1, 14)
        deco = {"$className": "Model"}
        deco["Floor"] = pl.part(f"{model_name}/Base/Floor", (cx, 0.6, cz), (0.2, 22, 22), PATH_COLOR, "DiamondPlate",
                                orient=(0, 0, 90), shape="Cylinder", query=False, CastShadow=False)
        deco["FloorRing"] = pl.part(f"{model_name}/Base/FloorRing", (cx, 0.62, cz), (0.2, 23, 23), accent, "Neon",
                                    orient=(0, 0, 90), shape="Cylinder", solid=False, deco=True)
        sx, sz = cx + fx * (size[2] / 2 + 0.06), cz + fz * (size[2] / 2 + 0.06)
        deco["Screen"] = pl.part(f"{model_name}/Base/Screen", (sx, y + size[1] / 2 - 0.15, sz), (size[0] - 0.6, 0.12, 0.08),
                                 accent, "Neon", orient=(0, yaw, 0), solid=False, deco=True)
        bx, bz = cx - fx * 5, cz - fz * 5
        for side in (-1, 1):
            px, pz = bx + rx * side * 6, bz + rz * side * 6
            deco[f"Post{'L' if side < 0 else 'R'}"] = pl.part(f"{model_name}/Base/Post{side}", (px, 5.5, pz), (1, 10, 1),
                                                              th["metal"], "Metal", orient=(0, yaw, 0), query=False,
                                                              CastShadow=False)
        rfx, rfz = cx - fx * 2, cz - fz * 2
        deco["Roof"] = pl.part(f"{model_name}/Base/Roof", (rfx, 10.8, rfz), (14, 0.6, 8), th["panel"], "Metal",
                               orient=(0, yaw, 0), query=False, CastShadow=False)
        deco["RoofTrim"] = pl.part(f"{model_name}/Base/RoofTrim", (rfx + fx * 4.05, 10.8, rfz + fz * 4.05),
                                   (14, 0.25, 0.12), accent, "Neon", orient=(0, yaw, 0), solid=False, deco=True)
        # placa logo abaixo do teto, atrás do balcão
        sign = pl.part(f"Signs/{label}", (bx + fx * 0.6, 7.6, bz + fz * 0.6), (11, 3, 0.4), th["panel"], "Metal",
                       orient=(0, yaw, 0), solid=False, deco=True)
        sign["Lettering"] = surface_gui(label, th["text"], "Front")
        return m, main, deco, sign

    sale_m, counter, sale_deco, sale_sign = station("SaleStation", "Counter", 60, 40, (8, 4, 3), 2.5, "VENDA",
                                                    th["accent2"])
    sale_m["Counter"] = counter
    sale_m["Structure"] = sale_deco
    tree["SaleStation"] = sale_m
    _, shop, shop_deco, shop_sign = station("ShopStructure", "ShopTerminal", -60, 40, (5, 4, 1.6), 3, "LOJA",
                                            th["accent"])
    tree["ShopTerminal"] = shop
    shop_m = {"$className": "Model"}
    shop_m["Structure"] = shop_deco
    tree["ShopStructure"] = shop_m

    # ---- Caminhos (12 studs, DiamondPlate escuro, faixas Neon nas bordas)
    paths = {"$className": "Model"}
    for i, ((ax, az), (bx, bz)) in enumerate(PATHS):
        length = math.hypot(bx - ax, bz - az)
        yaw = math.degrees(math.atan2(bx - ax, bz - az))
        cx, cz = (ax + bx) / 2, (az + bz) / 2
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))  # lateral
        paths[f"Path{i}"] = pl.part(f"Paths/Path{i}", (cx, 0.55, cz), (12, 0.3, length), PATH_COLOR, "DiamondPlate",
                                    orient=(0, yaw, 0), query=False, CastShadow=False)
        for side in (-1, 1):
            paths[f"Guide{i}{'L' if side < 0 else 'R'}"] = pl.part(
                f"Paths/Guide{i}{side}", (cx + ux * side * 5.3, 0.72, cz + uz * side * 5.3),
                (0.25, 0.06, length - 2), th["accent"], "Neon", orient=(0, yaw, 0), solid=False, deco=True)
    tree["Paths"] = paths

    # ---- Mina
    tree["MiningPlatform"] = pl.part("MiningPlatform", (0, 0.7, -58), (80, 0.4, 44), th["platform"], "DiamondPlate")
    mine_trim = {"$className": "Model"}
    for i, (x, z, sx, sz) in enumerate([(0, -36.2, 79.6, 0.3), (0, -79.8, 79.6, 0.3), (-39.8, -58, 0.3, 43.6), (39.8, -58, 0.3, 43.6)]):
        mine_trim[f"Edge{i}"] = pl.part(f"MineTrim/Edge{i}", (x, 0.93, z), (sx, 0.06, sz), th["accent"], "Neon",
                                        solid=False, deco=True)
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
        np_["Label"] = billboard(f"{name}\nClique para minerar")
        f["Name"] = np_
        deposits[oid] = f
    tree["OreDeposits"] = deposits

    # ---- Placas
    signs = {"$className": "Model"}
    nave = pl.part("Signs/NAVE", (0, 8.2, 93.6), (10, 3, 0.4), th["panel"], "Metal", solid=False, deco=True)
    nave["Lettering"] = surface_gui("NAVE", th["text"], "Front")
    signs["NAVE"] = nave
    for side in (-1, 1):
        signs[f"NavePost{'L' if side < 0 else 'R'}"] = pl.part(f"Signs/NavePost{side}", (side * 5.4, 4.8, 93.6), (0.6, 9.6, 0.6),
                                                              th["metal"], "Metal", query=False, CastShadow=False)
    signs["VENDA"] = sale_sign
    signs["LOJA"] = shop_sign
    mine_text = f"MINA DE {th['name']}"
    for side in (-1, 1):
        signs[f"MinePost{'L' if side < 0 else 'R'}"] = pl.part(f"Signs/MinePost{side}", (side * 8, 5, -22), (1, 10, 1),
                                                              th["metal"], "Metal", query=False, CastShadow=False)
    mine = pl.part("Signs/MINA", (0, 11, -22), (18, 3, 0.5), th["panel"], "Metal", solid=False, deco=True)
    mine["Lettering"] = surface_gui(mine_text, th["text"], "Back")
    mine["LetteringBack"] = surface_gui(mine_text, th["text"], "Front")
    signs["MINA"] = mine
    signs["MineTrim"] = pl.part("Signs/MineTrim", (0, 9.4, -22), (17.6, 0.2, 0.6), th["accent"], "Neon",
                                solid=False, deco=True)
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
