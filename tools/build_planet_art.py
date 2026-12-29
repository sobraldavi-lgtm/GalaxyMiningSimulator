#!/usr/bin/env python3
"""Gera o cenário decorativo dos sete planetas.

Saída: src/world/planet-<id>-art.project.json (um Model por planeta, montado pelo
agente de mundo como filho "Art" de Workspace.Planets.<Id>).

- Coordenadas ABSOLUTAS: origem do planeta (Config.Planets) + posição
  relativa. Chão com topo em y = 0,5, ilha de raio 160 (docs/EXPANSAO-PLANETAS.md).
- Determinístico: cada planeta usa um random.Random com semente fixa.
- Checagem automática: o script falha (código 1) se alguma peça ocupar as áreas
  reservadas do contrato, se uma peça com colisão passar do raio 165, se o
  orçamento de 350 peças por planeta for estourado ou se algum nome se repetir.
- Opcional: --preview <pasta> grava uma vista de cima (PNG, requer Pillow).

Estilo (docs/DIRECAO-DE-ARTE.md): materiais naturais e brilho contido — Neon só em
lava, cristais e poucas luzes; formas irregulares (escalas e giros determinísticos);
sinais da Companhia de Mineração Orion (contêineres, andaimes, sondas, cabos) fora
das áreas reservadas.

Uso (na raiz do projeto): python3 tools/build_planet_art.py [--preview /tmp/pasta]
Só cores e materiais nativos; nenhum asset externo.
"""
import argparse, json, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import planet_layout as layout

CURRENT = "Vulkar"  # planeta em construção

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
WORLD = os.path.join(ROOT, "src", "world")
GROUND_Y = 0.5
ISLAND_R = 160
HORIZON_R = 165
PART_BUDGET = 350

# ------------------------------------------------------------ áreas reservadas (planet_layout)
def clearance(x, z):
    """Distância até a área reservada mais próxima do planeta em construção (<0 = dentro)."""
    return layout.clearance(CURRENT, x, z)


seg_point_dist = layout.seg_dist


def rot_matrix(o):
    """CFrame.fromOrientation(x, y, z) = Ry * Rx * Rz (graus)."""
    rx, ry, rz = (math.radians(v) for v in o)
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    Rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def mul(A, B):
        return [[sum(A[i][k] * B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    return mul(mul(Ry, Rx), Rz)


def hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def footprint(pos, size, orient, shape=None):
    """Polígono convexo (x, z) da projeção da peça no chão (conservador).
    Bolas e cilindros em pé viram um polígono de 16 lados circunscrito ao círculo."""
    o = orient or (0, 0, 0)
    vertical_cyl = shape == "Cylinder" and abs(o[0]) < 1e-6 and abs(abs(o[2]) - 90) < 1e-6
    if shape == "Ball" or vertical_cyl:
        r = (min(size) if shape == "Ball" else min(size[1], size[2])) / 2 / math.cos(math.pi / 16)
        return [(round(pos[0] + r * math.cos(k * math.pi / 8), 4), round(pos[2] + r * math.sin(k * math.pi / 8), 4))
                for k in range(16)]
    R = rot_matrix(orient)
    pts = []
    for sx in (-0.5, 0.5):
        for sy in (-0.5, 0.5):
            for sz in (-0.5, 0.5):
                v = (sx * size[0], sy * size[1], sz * size[2])
                wx = R[0][0] * v[0] + R[0][1] * v[1] + R[0][2] * v[2]
                wz = R[2][0] * v[0] + R[2][1] * v[1] + R[2][2] * v[2]
                pts.append((round(pos[0] + wx, 4), round(pos[2] + wz, 4)))
    return hull(pts)


def point_in_poly(p, poly):
    if len(poly) < 3:
        return False
    sign = 0
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        c = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        if c != 0:
            if sign == 0:
                sign = 1 if c > 0 else -1
            elif (c > 0) != (sign > 0):
                return False
    return True


def seg_seg_dist(a, b, c, d):
    def orient(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])

    o1, o2, o3, o4 = orient(a, b, c), orient(a, b, d), orient(c, d, a), orient(c, d, b)
    if (o1 > 0) != (o2 > 0) and (o3 > 0) != (o4 > 0) and o1 * o2 < 0 and o3 * o4 < 0:
        return 0.0
    return min(seg_point_dist(a, c, d), seg_point_dist(b, c, d), seg_point_dist(c, a, b), seg_point_dist(d, a, b))


def poly_dist(P, Q):
    """Distância entre dois polígonos convexos (ou segmentos/pontos); 0 se sobrepõem."""
    if any(point_in_poly(p, Q) for p in P) or any(point_in_poly(q, P) for q in Q):
        return 0.0
    ep = [(P[i], P[(i + 1) % len(P)]) for i in range(len(P))] if len(P) > 1 else [(P[0], P[0])]
    eq = [(Q[i], Q[(i + 1) % len(Q)]) for i in range(len(Q))] if len(Q) > 1 else [(Q[0], Q[0])]
    return min(seg_seg_dist(a, b, c, d) for a, b in ep for c, d in eq)


# ------------------------------------------------------------ peças do D2 (planet-<id>.project.json)
def d2_obstacles(pid, origin_x):
    """Footprints (nome, polígono relativo) das peças do mundo do planeta que têm volume:
    ignora o Art (este arquivo), o disco/camadas do chão e as linhas planas no chão."""
    path = os.path.join(WORLD, f"planet-{pid.lower()}.project.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as fh:
        tree = json.load(fh)["tree"]
    out = []

    def walk(node, trail):
        if not isinstance(node, dict) or "$path" in node:
            return
        pr = node.get("$properties", {})
        if node.get("$className") == "Part" and "Position" in pr:
            name = "/".join(trail)
            size, pos = pr["Size"], pr["Position"]
            flat = min(size) <= 0.4 and pos[1] < 1.2  # linhas, placas de neve
            if not (flat or name.startswith(("Ground/Disc", "Ground/Under"))):
                rel = (pos[0] - origin_x, pos[1], pos[2])
                half = 0.5 * math.sqrt(sum(v * v for v in size))
                out.append((name, footprint(rel, size, pr.get("Orientation") or (0, 0, 0), pr.get("Shape")),
                            (pos[1] - half, pos[1] + half)))
        for k, v in node.items():
            if not k.startswith("$"):
                walk(v, trail + [k])

    walk(tree, [])
    return out


# ------------------------------------------------------------ construtor
class Planet:
    def __init__(self, pid, origin_x, seed):
        global CURRENT
        CURRENT = pid
        self.pid, self.ox = pid, origin_x
        self.rng = random.Random(seed)
        self.tree = {"$className": "Model"}
        self.records = []  # (nome, pos_rel, size, orient, solid, color)
        self.spots = []  # (x, z, r) já usados por grupos
        self.lights = 0
        self.obstacles = d2_obstacles(pid, origin_x)

    def folder(self, name, parent=None):
        parent = self.tree if parent is None else parent
        assert name not in parent, name
        parent[name] = {"$className": "Folder"}
        return parent[name]

    def part(self, folder, name, pos, size, color, material="SmoothPlastic", shape=None, orient=None,
             solid=False, transparency=None, light=None, reflect=None):
        base, i = name, 1
        while name in folder:
            i += 1
            name = f"{base}{i}"
        orient = orient or (0, 0, 0)
        props = {"Anchored": True,
                 "Size": [round(max(v, 0.05), 3) for v in size],
                 "Position": [round(pos[0] + self.ox, 3), round(pos[1], 3), round(pos[2], 3)],
                 "Color": [round(min(max(c, 0), 1), 3) for c in color],
                 "Material": material, "TopSurface": "Smooth", "BottomSurface": "Smooth"}
        if solid:
            props["CanCollide"] = True
        else:
            props.update({"CanCollide": False, "CanTouch": False, "CanQuery": False, "CastShadow": False})
        if shape:
            props["Shape"] = shape
        if any(orient):
            props["Orientation"] = [round(v, 3) for v in orient]
        if transparency:
            props["Transparency"] = round(transparency, 3)
        if reflect:
            props["Reflectance"] = reflect
        node = {"$className": "Part", "$properties": props}
        if light:
            col, rng, bright = light
            node["Light"] = {"$className": "PointLight",
                             "$properties": {"Color": [round(c, 3) for c in col], "Range": rng,
                                             "Brightness": bright, "Shadows": False}}
            self.lights += 1
        folder[name] = node
        self.records.append((f"{name}", tuple(pos), tuple(props["Size"]), tuple(orient), solid, props["Color"], shape))
        return node

    # --- amostragem de posições livres
    def spot(self, radius, rmin=20, rmax=148, margin=3, angles=None, tries=4000, spacing=True):
        rng = self.rng
        for _ in range(tries):
            if angles:
                a = math.radians(rng.uniform(*angles))
            else:
                a = rng.uniform(0, 2 * math.pi)
            r = math.sqrt(rng.uniform(rmin * rmin, rmax * rmax))
            x, z = r * math.cos(a), r * math.sin(a)
            if math.hypot(x, z) + radius > ISLAND_R - 4 and rmax <= ISLAND_R:
                continue
            if clearance(x, z) < radius + margin:
                continue
            if spacing and any(math.hypot(x - sx, z - sz) < radius + sr + 2 for sx, sz, sr in self.spots):
                continue
            if any(poly_dist([(x, z)], poly) < radius + 2 for _, poly, _ in self.obstacles):
                continue
            self.spots.append((x, z, radius))
            return x, z
        raise RuntimeError(f"{self.pid}: sem espaço livre para raio {radius}")

    def horizon_spot(self, rmin, rmax, angles=None):
        rng = self.rng
        a = math.radians(rng.uniform(*angles)) if angles else rng.uniform(0, 2 * math.pi)
        r = rng.uniform(rmin, rmax)
        return r * math.cos(a), r * math.sin(a)

    # --- formas compostas
    def segment(self, folder, name, a, b, y, width, height, color, material, solid=False, transparency=None):
        """Bloco plano de a até b (x, z) em altura y."""
        dx, dz = b[0] - a[0], b[1] - a[1]
        length = math.hypot(dx, dz)
        yaw = math.degrees(math.atan2(-dz, dx))
        mid = ((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2)
        return self.part(folder, name, mid, (length + width * 0.2, height, width), color, material,
                         orient=(0, yaw, 0), solid=solid, transparency=transparency)

    def arc(self, folder, name, center, radius, yaw, thick, depth, color, material, start=0, stop=180,
            count=8, skip=(), transparency=None, solid_below=None):
        """Arco/anel de blocos num plano vertical girado por yaw (graus) em torno de Y."""
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        step = (stop - start) / count
        seg_len = 2 * radius * math.sin(math.radians(step) / 2) + thick * 0.6
        for k in range(count):
            if k in skip:
                continue
            th = math.radians(start + step * (k + 0.5))
            px = center[0] + radius * math.cos(th) * ux
            pz = center[2] + radius * math.cos(th) * uz
            py = center[1] + radius * math.sin(th)
            roll = math.degrees(th) + 90
            solid = solid_below is not None and py < solid_below
            self.part(folder, name, (px, py, pz), (seg_len, thick, depth), color, material,
                      orient=(0, yaw, roll), solid=solid, transparency=transparency)

    def boulder(self, folder, name, x, z, s, color, material, solid=True):
        rng = self.rng
        self.part(folder, name, (x, GROUND_Y + s * 0.25, z), (s, s * rng.uniform(0.6, 0.9), s * rng.uniform(0.7, 1.1)),
                  color, material, orient=(rng.uniform(-12, 12), rng.uniform(0, 90), rng.uniform(-12, 12)),
                  solid=solid)

    # --- saída e validação
    def validate(self):
        errors = []
        names = set()
        for name, pos, size, orient, solid, _, shape in self.records:
            poly = footprint(pos, size, orient, shape)
            far = min(math.hypot(px, pz) for px, pz in poly)
            outer = max(math.hypot(px, pz) for px, pz in poly)
            if solid and outer > HORIZON_R:
                errors.append(f"{name}: peça com colisão além do raio {HORIZON_R} ({outer:.1f})")
            if far > HORIZON_R and not solid:
                continue  # horizonte sem colisão: liberado
            if min(size) > 0.4 or pos[1] > 1.2:  # peças com volume não podem cobrir as do D2
                half = 0.5 * math.sqrt(sum(v * v for v in size))
                for oname, opoly, (oy0, oy1) in self.obstacles:
                    if pos[1] - half < oy1 and pos[1] + half > oy0 and poly_dist(poly, opoly) < 1e-6:
                        errors.append(f"{name} sobrepõe a peça do mundo {oname}")
            for label, shape, r in layout.reserved_shapes(self.pid):
                d = poly_dist(poly, shape)
                if d < r - 1e-6:
                    errors.append(f"{name} em {tuple(round(v, 1) for v in pos)} invade {label} (folga {d - r:.2f})")
        if len(self.records) > PART_BUDGET:
            errors.append(f"{len(self.records)} peças > orçamento {PART_BUDGET}")
        return errors

    def write(self):
        path = os.path.join(WORLD, f"planet-{self.pid.lower()}-art.project.json")
        data = {"name": f"{self.pid.lower()}Art", "tree": self.tree}
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        return path


def shade(c, k):
    return tuple(min(max(v * k, 0), 1) for v in c)


def mixc(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def to_world(x, z, yaw, u, v):
    """Ponto local (u, v) de um objeto em (x, z) girado yaw graus (Ry do Roblox) -> mundo (x, z)."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return x + u * c + v * s, z - u * s + v * c


# ============================================================ Companhia de Mineração Orion
# Sinais de presença humana (docs/DIRECAO-DE-ARTE.md): metal pintado, madeira de andaime,
# cabos no chão, lâmpadas de sódio. Neon só nas lâmpadas pequenas.
ORANGE = (0.949, 0.42, 0.114)
BONE = (0.914, 0.882, 0.812)
GRAPHITE = (0.173, 0.196, 0.212)
INK = (0.102, 0.11, 0.118)
SODIUM = (1.0, 0.702, 0.42)
STEEL = (0.36, 0.38, 0.4)
WOOD = (0.52, 0.4, 0.27)
CABLE = (0.07, 0.07, 0.08)


def stencil(text, face):
    """Letreiro pintado com estêncil na lateral de um contêiner."""
    return {"$className": "SurfaceGui",
            "$properties": {"Face": face, "SizingMode": "PixelsPerStud", "PixelsPerStud": 20,
                            "MaxDistance": 140, "LightInfluence": 1},
            "Text": {"$className": "TextLabel", "$properties": {
                "Size": {"UDim2": [[0.7, 0], [0.22, 0]]}, "Position": {"UDim2": [[0.15, 0], [0.38, 0]]},
                "BackgroundTransparency": 1, "Text": text, "TextScaled": True, "Font": "Oswald",
                "TextColor3": [round(c, 3) for c in INK], "TextTransparency": 0.15}}}


def container(P, f, name, x, z, yaw, color, y0=GROUND_Y, serial="ORION"):
    """Contêiner de carga 5,2×5,6×12 sobre dois calços. Colide."""
    rng = P.rng
    body = P.part(f, name, (x, y0 + 0.3 + 2.8, z), (5.2, 5.6, 12), shade(color, rng.uniform(0.9, 1.06)),
                  "CorrodedMetal" if rng.random() < 0.45 else "Metal", orient=(0, yaw, 0), solid=True)
    body["Stencil"] = stencil(serial, "Right")
    body["StencilL"] = stencil(serial, "Left")
    for v in (-4.6, 4.6):
        px, pz = to_world(x, z, yaw, 0, v)
        P.part(f, name + "Skid", (px, y0 + 0.15, pz), (5.6, 0.3, 0.9), GRAPHITE, "Metal", orient=(0, yaw, 0))


def drums(P, f, name, x, z, n=3):
    rng = P.rng
    for k in range(n):
        a = k * 2.2 + rng.uniform(-0.3, 0.3)
        px, pz = x + math.cos(a) * 1.0, z + math.sin(a) * 1.0
        col = ORANGE if k % 2 == 0 else GRAPHITE
        tilt = rng.uniform(-3, 3)
        P.part(f, name, (px, GROUND_Y + 1.3, pz), (2.6, 1.7, 1.7), shade(col, rng.uniform(0.88, 1.05)), "Metal",
               shape="Cylinder", orient=(tilt, rng.uniform(0, 180), 90), solid=True)


def work_lamp(P, f, name, x, z, yaw, h=8, glow=True):
    """Poste de trabalho com refletor de sódio."""
    rng = P.rng
    P.part(f, name + "Pole", (x, GROUND_Y + h / 2, z), (0.45, h, 0.45), GRAPHITE, "Metal",
           orient=(rng.uniform(-2, 2), 0, rng.uniform(-2, 2)), solid=True)
    hx, hz = to_world(x, z, yaw, 0, -0.7)
    P.part(f, name + "Lamp", (hx, GROUND_Y + h - 0.2, hz), (1.1, 0.5, 0.35), SODIUM, "Neon",
           orient=(-25, yaw, 0), light=(SODIUM, 26, 1.2) if glow else None)


def cable(P, f, name, pts, y=GROUND_Y + 0.15):
    """Cabo grosso solto no chão (sem colisão). Trechos que encostam em área reservada são omitidos."""
    for a, b in zip(pts, pts[1:]):
        if min(clearance(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in (0, 0.25, 0.5, 0.75, 1)) < 1.5:
            continue
        dx, dz = b[0] - a[0], b[1] - a[1]
        P.part(f, name, ((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2), (math.hypot(dx, dz) + 0.3, 0.3, 0.3), CABLE,
               "Rubber", shape="Cylinder", orient=(0, math.degrees(math.atan2(-dz, dx)), 0))


def scaffold(P, f, name, x, z, yaw, w, d, h, levels, y0=GROUND_Y):
    """Andaime: 4 tubos, pisos de tábua e duas diagonais."""
    rng = P.rng
    for su in (-1, 1):
        for sv in (-1, 1):
            px, pz = to_world(x, z, yaw, su * w / 2, sv * d / 2)
            P.part(f, name + "Leg", (px, y0 + h / 2, pz), (0.35, h, 0.35), shade(STEEL, rng.uniform(0.9, 1.1)),
                   "Metal", orient=(0, yaw, 0), solid=True)
    for lv in range(levels):
        yy = y0 + h * (lv + 1) / levels - 0.2
        P.part(f, name + "Deck", (x, yy, z), (w + 0.5, 0.3, d + 0.4), shade(WOOD, rng.uniform(0.85, 1.1)),
               "WoodPlanks", orient=(0, yaw + rng.uniform(-1.5, 1.5), 0), solid=True)
    seg = h / levels
    diag = math.hypot(w, seg)
    for k, sv in enumerate((-1, 1)):
        px, pz = to_world(x, z, yaw, 0, sv * d / 2)
        ang = math.degrees(math.atan2(seg, w)) * (1 if k == 0 else -1)
        P.part(f, name + "Brace", (px, y0 + seg / 2 + (seg if k else 0) * (levels > 1), pz), (diag, 0.2, 0.2),
               STEEL, "Metal", orient=(0, yaw, ang))


def probe(P, f, name, x, z, lamp=True):
    """Sonda de levantamento: tripé, caixa de instrumentos laranja e mastro com lâmpada."""
    rng = P.rng
    base_yaw = rng.uniform(0, 120)
    for k in range(3):
        a = base_yaw + k * 120
        dx, dz = math.sin(math.radians(a)), math.cos(math.radians(a))
        P.part(f, name + "Leg", (x + dx * 0.75, GROUND_Y + 2.2, z + dz * 0.75), (0.22, 4.6, 0.22), STEEL, "Metal",
               orient=(-17, a, 0))
    P.part(f, name + "Box", (x, GROUND_Y + 4.5, z), (1.3, 0.9, 0.9), shade(ORANGE, rng.uniform(0.85, 1.0)), "Metal",
           orient=(rng.uniform(-3, 3), base_yaw, rng.uniform(-3, 3)), solid=True)
    P.part(f, name + "Mast", (x + 0.3, GROUND_Y + 6.6, z), (0.18, 3.4, 0.18), GRAPHITE, "Metal",
           orient=(0, 0, rng.uniform(-3, 3)))
    if lamp:
        P.part(f, name + "Lamp", (x + 0.3, GROUND_Y + 8.4, z), (0.32, 0.32, 0.32), SODIUM, "Neon")


def camp(P, f, name, x, z, yaw, colors=(ORANGE, GRAPHITE), stack=False, serial="ORION 07"):
    """Depósito de campo: dois contêineres em L, tambores, poste de luz e cabo."""
    rng = P.rng
    ax, az = to_world(x, z, yaw, -5, 0)
    container(P, f, name + "BoxA", ax, az, yaw + rng.uniform(-3, 3), colors[0], serial=serial + "-1")
    if stack:
        container(P, f, name + "BoxTop", ax + rng.uniform(-0.3, 0.3), az + rng.uniform(-0.3, 0.3),
                  yaw + rng.uniform(-4, 4), BONE, y0=GROUND_Y + 6.2, serial=serial + "-3")
    bx, bz = to_world(x, z, yaw, 4.5, -3.5)
    container(P, f, name + "BoxB", bx, bz, yaw + 90 + rng.uniform(-4, 4), colors[1], serial=serial + "-2")
    dx, dz = to_world(x, z, yaw, -0.5, 4.5)
    drums(P, f, name + "Drum", dx, dz)
    lx, lz = to_world(x, z, yaw, -9.5, 6.5)
    work_lamp(P, f, name, lx, lz, yaw + 200)
    cable(P, f, name + "Cable", [(lx, lz), to_world(x, z, yaw, -8.6, 2.5), to_world(x, z, yaw, -7.4, -1)])


def drill_rig(P, f, name, x, z, yaw, h=11):
    """Torre de perfuração: andaime 5×5, tubo que entra no chão, motor laranja no piso de cima."""
    rng = P.rng
    scaffold(P, f, name, x, z, yaw, 5, 5, h, 2)
    P.part(f, name + "Pipe", (x, GROUND_Y + h / 2 + 0.5, z), (h + 3, 0.8, 0.8), STEEL, "Metal", shape="Cylinder",
           orient=(0, yaw, 90), solid=True)
    P.part(f, name + "Motor", (x, GROUND_Y + h + 0.75, z), (2.4, 1.6, 1.8), shade(ORANGE, rng.uniform(0.85, 1)),
           "Metal", orient=(0, yaw + 4, 0), solid=True)
    P.part(f, name + "Lamp", (x + 1.0, GROUND_Y + h + 1.75, z), (0.32, 0.32, 0.32), SODIUM, "Neon")


def place(P, radius, rmin=40, rmax=140, angles=None):
    return P.spot(radius, rmin, rmax, margin=3, angles=angles)


# ============================================================ VULKAR
def build_vulkar():
    P = Planet("Vulkar", 2400, 2401)
    rng = P.rng
    BASALT = (0.13, 0.11, 0.12)
    BASALT2 = (0.19, 0.15, 0.15)
    LAVA = (1.0, 0.42, 0.08)
    CRUST = (0.36, 0.13, 0.07)
    EMBER = [(1.0, 0.38, 0.1), (1.0, 0.5, 0.14), (0.9, 0.24, 0.1)]

    # --- marco: vulcão no fundo (camadas fora de eixo, um só escorrido de lava)
    v = P.folder("Volcano")
    cx, cz = 0, -124
    P.spots.append((cx, cz, 27))
    layers = [(54, 10), (44, 12), (34, 12), (26, 10), (20, 4)]
    y = GROUND_Y
    ox = oz = 0.0
    for i, (d, h) in enumerate(layers):
        if i:
            ox += rng.uniform(-1.8, 1.8)
            oz += rng.uniform(-2.0, 0.6)  # deriva para o fundo: nunca avança sobre a mina
            d *= rng.uniform(0.94, 1.04)
        h *= rng.uniform(0.9, 1.1)
        col = shade(BASALT if i % 2 == 0 else BASALT2, rng.uniform(0.9, 1.1))
        P.part(v, f"Layer{i}", (cx + ox, y + h / 2, cz + oz), (h, d, d), col, "Basalt", shape="Cylinder",
               orient=(0, rng.uniform(0, 180), 90), solid=True)
        layers[i] = (d, h, y, cx + ox, cz + oz)
        y += h
    rim_top = y
    tx, tz = layers[-1][3], layers[-1][4]
    P.part(v, "CraterLava", (tx, rim_top + 0.05, tz), (0.6, 14, 14), LAVA, "Neon", shape="Cylinder",
           orient=(0, 0, 90), light=(LAVA, 40, 1.6))
    ang = -76
    a = math.radians(ang)
    ux, uz = -math.cos(a), -math.sin(a)
    yaw = math.degrees(math.atan2(-uz, ux))
    for i, (d, h, y0, lx, lz) in enumerate(layers[:-1]):
        r = d / 2
        nd = layers[i + 1][0]
        w = rng.uniform(1.2, 2.0)
        P.part(v, "LavaDrip", (lx + ux * (r - 0.3), y0 + h / 2, lz + uz * (r - 0.3)), (1.0, h, w), LAVA, "Neon",
               orient=(0, yaw + rng.uniform(-6, 6), 0))
        mid = (r + nd / 2) / 2
        P.part(v, "LavaStep", (lx + ux * mid, y0 + h + 0.05, lz + uz * mid), (r - nd / 2 + 0.6, 0.25, w), LAVA, "Neon",
               orient=(0, yaw + rng.uniform(-6, 6), 0))
        P.part(v, "Crust", (lx + ux * mid, y0 + h + 0.02, lz + uz * mid), (r - nd / 2 + 1.2, 0.2, w + 1.6), CRUST,
               "CrackedLava", orient=(0, yaw + rng.uniform(-8, 8), 0))
    # fumaça translúcida subindo da cratera
    sy, sx, sz = rim_top + 6, tx, tz
    for i in range(7):
        s = 10 + i * 4 * rng.uniform(0.8, 1.2)
        P.part(v, "Smoke", (sx, sy, sz), (s, s * rng.uniform(0.8, 1), s), (0.24, 0.21, 0.21), "SmoothPlastic",
               shape="Ball", transparency=0.6 + i * 0.05)
        sy += s * 0.55
        sx += rng.uniform(-2, 4)
        sz += rng.uniform(-6, -2)

    # --- rios de lava (planos, sem colisão): núcleo fino incandescente, crosta larga
    rivers = P.folder("LavaRivers")
    paths = [
        [(148, -42), (122, -30), (104, -8), (96, 16), (101, 42), (112, 66), (108, 92), (120, 112)],
        [(-150, 12), (-124, -4), (-100, -22), (-82, -46), (-72, -76), (-86, -104)],
        [(-30, -118), (-56, -110), (-80, -122), (-104, -112), (-128, -92)],
        [(-24, 150), (-44, 128), (-78, 118), (-104, 126), (-122, 104)],
    ]
    for pi_, pts in enumerate(paths):
        pts = [(x + rng.uniform(-3, 3), z + rng.uniform(-3, 3)) for x, z in pts]
        for a_, b_ in zip(pts, pts[1:]):
            w = rng.uniform(4.0, 7.0)
            P.segment(rivers, f"Crust{pi_}_", a_, b_, GROUND_Y + 0.05, w, 0.12, shade(CRUST, rng.uniform(0.85, 1.1)),
                      "CrackedLava")
            P.segment(rivers, f"Lava{pi_}_", a_, b_, GROUND_Y + 0.1, w * rng.uniform(0.25, 0.4), 0.12, LAVA, "Neon")
        for j, p in enumerate(pts[1:-1:2]):
            s = rng.uniform(5.5, 8)
            P.part(rivers, f"Pool{pi_}_", (p[0], GROUND_Y + 0.08, p[1]), (0.14, s, s), CRUST, "CrackedLava",
                   shape="Cylinder", orient=(0, 0, 90))
        P.spots.extend((x, z, 4) for x, z in pts)

    # --- rochas pontiagudas (colidem)
    rocks = P.folder("SpikeRocks")
    for i in range(14):
        x, z = P.spot(6, 35, 148)
        n = rng.randint(2, 4)
        for k in range(n):
            h = rng.uniform(7, 18) if k == 0 else rng.uniform(4, 10)
            w = rng.uniform(2.5, 4.5)
            ox_, oz_ = rng.uniform(-3, 3), rng.uniform(-3, 3)
            P.part(rocks, f"Spike{i}_", (x + ox_, GROUND_Y + h / 2 - 1, z + oz_), (w, h, w * rng.uniform(0.6, 1.1)),
                   shade(BASALT2, rng.uniform(0.75, 1.25)), "Basalt",
                   orient=(rng.uniform(-16, 16), rng.uniform(0, 90), rng.uniform(-16, 16)), solid=True)

    # --- gêiseres de vapor (boca de crosta, sem Neon)
    gey = P.folder("Geysers")
    for i in range(5):
        x, z = P.spot(5, 30, 145)
        P.part(gey, f"Cone{i}", (x, GROUND_Y + 0.6, z), (1.2, 7 * rng.uniform(0.8, 1.1), 7), BASALT2, "Basalt",
               shape="Cylinder", orient=(0, rng.uniform(0, 180), 90), solid=True)
        P.part(gey, f"Vent{i}", (x, GROUND_Y + 1.25, z), (0.15, 3.2, 3.2), (0.55, 0.2, 0.08), "CrackedLava",
               shape="Cylinder", orient=(0, 0, 90))
        hy = GROUND_Y + 4
        for k in range(4):
            s = 2.6 + k * 1.6
            P.part(gey, f"Steam{i}_", (x + rng.uniform(-0.8, 0.8), hy, z + rng.uniform(-0.8, 0.8)), (s, s, s),
                   (0.8, 0.78, 0.78), "SmoothPlastic", shape="Ball", transparency=0.66 + k * 0.08)
            hy += s * 0.9

    # --- cristais de brasa (só alguns com núcleo incandescente)
    cry = P.folder("EmberCrystals")
    for i in range(7):
        x, z = P.spot(4, 30, 146)
        P.part(cry, f"Base{i}", (x, GROUND_Y + 0.4, z), (5 * rng.uniform(0.8, 1.2), 1.6, 4.5), BASALT, "Basalt",
               orient=(rng.uniform(-4, 4), rng.uniform(0, 90), rng.uniform(-4, 4)), solid=True)
        for k in range(rng.randint(2, 4)):
            h = rng.uniform(3, 7.5)
            col = rng.choice(EMBER)
            glow = k == 0 and i % 2 == 0
            P.part(cry, f"Shard{i}_", (x + rng.uniform(-1.4, 1.4), GROUND_Y + h / 2, z + rng.uniform(-1.4, 1.4)),
                   (0.9 * rng.uniform(0.8, 1.3), h, 0.9), col if glow else shade(col, 0.6), "Neon" if glow else "Glass",
                   orient=(rng.uniform(-28, 28), rng.uniform(0, 90), rng.uniform(-28, 28)),
                   transparency=None if glow else 0.2)
        if i < 2:
            P.part(cry, f"Glow{i}", (x, GROUND_Y + 3, z), (0.2, 0.2, 0.2), LAVA, "SmoothPlastic",
                   transparency=1, light=(LAVA, 14, 1.0))

    # --- Companhia Orion: posto de sondagem térmica
    co = P.folder("OrionOutpost")
    x, z = place(P, 14, 50, 135, angles=(100, 170))
    camp(P, co, "Camp", x, z, rng.uniform(0, 360), stack=True, serial="ORION VK-07")
    x, z = place(P, 6, 45, 140)
    drill_rig(P, co, "Drill", x, z, rng.uniform(0, 90))
    x2, z2 = place(P, 9, 45, 140, angles=(-30, 60))
    container(P, co, "Depot", x2, z2, rng.uniform(0, 180), GRAPHITE, serial="ORION VK-12")
    drums(P, co, "DepotDrum", *to_world(x2, z2, 0, 4.5, 6.5))
    for i in range(3):
        px, pz = place(P, 2.5, 40, 145)
        probe(P, co, f"Probe{i}", px, pz, lamp=i != 1)

    # --- horizonte (sem colisão): vulcões distantes e rochedos
    hor = P.folder("Horizon")
    for i in range(9):
        x, z = P.horizon_spot(240, 330, (190, 350))
        base = rng.uniform(50, 80)
        y = -6
        ox = oz = 0.0
        for k, fct in enumerate((1.0, 0.66 * rng.uniform(0.9, 1.1), 0.4 * rng.uniform(0.8, 1.2))):
            h = base * 0.45 * rng.uniform(0.85, 1.15)
            P.part(hor, f"Volcano{i}_", (x + ox, y + h / 2, z + oz), (h, base * fct, base * fct),
                   shade(BASALT, 1 + k * 0.15), "Basalt", shape="Cylinder", orient=(0, 0, 90))
            y += h
            ox += rng.uniform(-4, 4)
            oz += rng.uniform(-4, 4)
        P.part(hor, f"Crater{i}", (x + ox, y + 0.2, z + oz), (0.5, base * 0.25, base * 0.25),
               LAVA if i % 3 == 0 else CRUST, "Neon" if i % 3 == 0 else "CrackedLava", shape="Cylinder",
               orient=(0, 0, 90))
        if i % 3 == 0:
            P.part(hor, f"Plume{i}", (x + ox, y + 14, z + oz), (24, 20, 24), (0.22, 0.19, 0.19), "SmoothPlastic",
                   shape="Ball", transparency=0.72)
    for i in range(16):
        x, z = P.horizon_spot(185, 260)
        h = rng.uniform(18, 46)
        P.part(hor, f"Crag{i}", (x, h / 2 - 4, z), (rng.uniform(8, 16), h, rng.uniform(8, 16)),
               shade(BASALT2, rng.uniform(0.7, 1.1)), "Basalt",
               orient=(rng.uniform(-12, 12), rng.uniform(0, 90), rng.uniform(-12, 12)))
    return P


# ============================================================ CRYON
def build_cryon():
    P = Planet("Cryon", 4800, 4801)
    rng = P.rng
    GLACIER = (0.66, 0.79, 0.88)
    ICE = (0.55, 0.74, 0.9)
    DEEP_ICE = (0.22, 0.38, 0.55)
    SNOW = (0.93, 0.95, 0.97)
    PINE = [(0.1, 0.24, 0.27), (0.12, 0.21, 0.26), (0.14, 0.26, 0.28)]
    TRUNK = (0.24, 0.19, 0.17)
    AURORA = [(0.42, 0.85, 0.72), (0.46, 0.8, 0.82)]

    def peak(folder, name, x, z, base, tiers, tier_h, solid, y0=GROUND_Y, snow_from=None, col=GLACIER):
        """Pico em degraus, cada degrau fora de eixo e girado ao acaso (sem simetria)."""
        y = y0
        ox = oz = 0.0
        yaw = rng.uniform(0, 90)
        for k in range(tiers):
            fct = (1 - k / tiers) * rng.uniform(0.92, 1.06)
            s = base * fct
            th = tier_h * rng.uniform(0.85, 1.15)
            mat = "Snow" if snow_from is not None and k >= snow_from else "Glacier"
            c = SNOW if mat == "Snow" else shade(col, 0.85 + 0.05 * k + rng.uniform(-0.04, 0.04))
            yaw += rng.uniform(12, 40)
            P.part(folder, name, (x + ox, y + th / 2, z + oz), (s, th, s * rng.uniform(0.8, 1.0)), c, mat,
                   orient=(rng.uniform(-2, 2), yaw, rng.uniform(-2, 2)), solid=solid)
            y += th
            if k < tiers - 1:
                ox += rng.uniform(-1, 1) * base * 0.04
                oz += rng.uniform(-1, 0.3) * base * 0.04
        P.part(folder, name + "Tip", (x + ox, y + tier_h * 0.4, z + oz),
               (base / tiers * 0.7, tier_h * 1.2, base / tiers * 0.55), SNOW, "Snow",
               orient=(rng.uniform(-6, 6), yaw + 30, rng.uniform(-6, 6)), solid=False)
        return y, x + ox, z + oz

    # --- marco: Pico Glacial ao fundo, com baliza da Companhia no topo
    gl = P.folder("GlacialPeak")
    P.spots.append((0, -128, 31))
    top, px, pz = peak(gl, "Tier", 0, -128, 43, 7, 8, True, snow_from=5)
    P.part(gl, "BeaconMast", (px, top + 5, pz), (0.5, 9, 0.5), GRAPHITE, "Metal", orient=(0, 0, 3))
    P.part(gl, "Beacon", (px + 0.25, top + 9.8, pz), (0.9, 0.9, 0.9), SODIUM, "Neon", light=(SODIUM, 30, 1.3))
    for side, (x, z, b) in enumerate([(-58, -118, 26), (60, -116, 22)]):
        P.spots.append((x, z, b * 0.72))
        peak(gl, f"Side{side}_", x, z, b, 5 - side, 6.5, True, snow_from=3)
    for k, (x, z) in enumerate([(-20, -104), (24, -107)]):
        P.part(gl, "IceFall", (x, GROUND_Y + 3, z), (10 * rng.uniform(0.8, 1.2), 0.6, 18), ICE, "Ice",
               orient=(-20, rng.uniform(-18, 18), rng.uniform(-4, 4)), transparency=0.25)

    # --- lago congelado (rachaduras escuras, sem Neon)
    lake = P.folder("FrozenLake")
    lx, lz = 112, -32
    P.spots.append((lx, lz, 28))
    P.part(lake, "Ice", (lx, GROUND_Y + 0.12, lz), (0.2, 48, 48), ICE, "Ice", shape="Cylinder", orient=(0, 0, 90),
           transparency=0.3, reflect=0.15)
    P.part(lake, "Depth", (lx, GROUND_Y + 0.04, lz), (0.12, 40, 40), DEEP_ICE, "Glass", shape="Cylinder",
           orient=(0, 0, 90))
    for k in range(5):
        r = rng.uniform(4, 14)
        P.part(lake, "Crack", (lx + rng.uniform(-8, 8), GROUND_Y + 0.25, lz + rng.uniform(-8, 8)), (r, 0.06, 0.3),
               shade(DEEP_ICE, 0.8), "Ice", orient=(0, rng.uniform(0, 180), 0))
    for k in range(12):
        a = math.radians(k * 30 + rng.uniform(-10, 10))
        s = rng.uniform(4.5, 10)
        rr = 25 + rng.uniform(-1.5, 1.5)
        P.part(lake, "Bank", (lx + rr * math.cos(a), GROUND_Y - s * 0.32, lz + rr * math.sin(a)),
               (s, s * rng.uniform(0.8, 1), s), SNOW, "Snow", shape="Ball")
    # furo de pesca de amostras da Companhia na margem
    hx, hz = lx - 9, lz + 7
    P.part(lake, "Borehole", (hx, GROUND_Y + 0.2, hz), (0.1, 2.4, 2.4), (0.05, 0.08, 0.12), "Glass", shape="Cylinder",
           orient=(0, 0, 90))

    # --- arcos de gelo
    arches = P.folder("IceArches")
    for i, (x, z, yaw, r) in enumerate([(-108, -40, 70, 11), (100, 90, 20, 9), (-96, 112, -35, 10)]):
        P.spots.append((x, z, r + 2))
        P.arc(arches, f"Arch{i}_", (x, GROUND_Y - 1, z), r, yaw, 2.6, 3.2, shade(GLACIER, rng.uniform(0.9, 1.05)),
              "Glacier", count=9, transparency=0.1, solid_below=6)
        P.part(arches, f"Frost{i}", (x, GROUND_Y + r - 0.2, z), (5, 0.8, 3.6), SNOW, "Snow",
               orient=(rng.uniform(-4, 4), yaw, rng.uniform(-4, 4)))

    # --- pinheiros alienígenas (inclinados, camadas irregulares, sem bolas de luz)
    pines = P.folder("Pines")
    for i in range(16):
        x, z = P.spot(5, 30, 146)
        s = rng.uniform(0.75, 1.35)
        th = 5 * s
        lean = (rng.uniform(-4, 4), 0, rng.uniform(-4, 4))
        P.part(pines, f"Trunk{i}", (x, GROUND_Y + th / 2, z), (th, 1.3 * s, 1.3 * s), TRUNK, "Wood",
               shape="Cylinder", orient=(lean[0], rng.uniform(0, 180), 90), solid=True)
        col = rng.choice(PINE)
        y = GROUND_Y + th * 0.6
        yaw = rng.uniform(0, 90)
        dx = dz = 0.0
        for k, fct in enumerate((1.0, 0.7, 0.44)):
            w = 9 * s * fct * rng.uniform(0.85, 1.12)
            yaw += rng.uniform(20, 70)
            o = (lean[0] + rng.uniform(-3, 3), yaw, lean[2] + rng.uniform(-3, 3))
            P.part(pines, f"Tier{i}_", (x + dx, y + 1.5 * s, z + dz), (w, 3 * s, w * rng.uniform(0.8, 1)),
                   shade(col, 1 + 0.1 * k), "Grass", orient=o)
            if rng.random() < 0.7:
                P.part(pines, f"Snow{i}_", (x + dx, y + 3 * s + 0.1, z + dz), (w * 0.75, 0.4, w * 0.6), SNOW, "Snow",
                       orient=o)
            y += 2.6 * s
            dx += lean[2] * -0.04 * s
            dz += lean[0] * 0.04 * s

    # --- montes de neve
    mounds = P.folder("SnowMounds")
    for i in range(18):
        x, z = P.spot(5, 20, 150, margin=1, spacing=False)
        s = rng.uniform(6, 12)
        P.part(mounds, f"Mound{i}", (x, GROUND_Y - s * 0.34, z), (s, s * rng.uniform(0.75, 1), s * rng.uniform(0.8, 1.1)),
               SNOW, "Snow", shape="Ball")

    # --- estilhaços de gelo
    shards = P.folder("IceShards")
    for i in range(9):
        x, z = P.spot(4, 30, 146)
        for k in range(rng.randint(2, 3)):
            h = rng.uniform(5, 12) if k == 0 else rng.uniform(3, 6)
            P.part(shards, f"Shard{i}_", (x + rng.uniform(-1.5, 1.5), GROUND_Y + h / 2 - 0.6, z + rng.uniform(-1.5, 1.5)),
                   (rng.uniform(1.6, 2.8), h, rng.uniform(1.4, 2.4)), shade(ICE, rng.uniform(0.9, 1.05)), "Ice",
                   orient=(rng.uniform(-22, 22), rng.uniform(0, 90), rng.uniform(-22, 22)),
                   transparency=0.2, solid=(k == 0))

    # --- Companhia Orion: estação meteorológica e depósito meio enterrado
    co = P.folder("OrionOutpost")
    x, z = place(P, 14, 55, 135, angles=(120, 200))
    cyaw = rng.uniform(0, 360)
    camp(P, co, "Camp", x, z, cyaw, colors=(ORANGE, BONE), serial="ORION CR-03")
    dx_, dz_ = to_world(x, z, cyaw, -5, 0.8)
    P.part(co, "CampDrift", (dx_, GROUND_Y + 6.5, dz_), (4.8, 0.7, 8.5), SNOW, "Snow",
           orient=(rng.uniform(-3, 3), cyaw + rng.uniform(-6, 6), rng.uniform(-3, 3)))
    x, z = place(P, 6, 50, 140, angles=(-60, 40))
    scaffold(P, co, "Mast", x, z, rng.uniform(0, 90), 3, 3, 14, 3)
    P.part(co, "MastVane", (x, GROUND_Y + 15.2, z), (2.6, 0.2, 0.2), ORANGE, "Metal", orient=(0, rng.uniform(0, 180), 0))
    P.part(co, "MastLamp", (x, GROUND_Y + 14.6, z + 0.6), (0.32, 0.32, 0.32), SODIUM, "Neon")
    x, z = place(P, 6, 45, 140)
    drill_rig(P, co, "Drill", x, z, rng.uniform(0, 90), h=9)
    for i in range(3):
        px, pz = place(P, 2.5, 40, 145)
        probe(P, co, f"Probe{i}", px, pz, lamp=i == 0)

    # --- horizonte: picos de gelo e véus de aurora discretos
    hor = P.folder("Horizon")
    for i in range(10):
        x, z = P.horizon_spot(215, 320)
        peak(hor, f"Peak{i}_", x, z, rng.uniform(40, 70), 3, rng.uniform(14, 22), False, y0=-6, snow_from=2,
             col=shade(GLACIER, 0.8))
    for i in range(7):
        x, z = P.horizon_spot(260, 340, (150, 390))
        h = rng.uniform(80, 130)
        a = math.degrees(math.atan2(-z, x))
        P.part(hor, f"Aurora{i}", (x, 30 + h / 2, z), (2, h, rng.uniform(12, 22)), rng.choice(AURORA), "Neon",
               orient=(rng.uniform(-6, 6), a, 0), transparency=rng.uniform(0.8, 0.88))
    for i in range(10):
        x, z = P.horizon_spot(185, 240)
        P.boulder(hor, f"Floe{i}", x, z, rng.uniform(8, 16), shade(GLACIER, 0.85), "Glacier", solid=False)
    return P


# ============================================================ NEBULON
def build_nebulon():
    P = Planet("Nebulon", 7200, 7201)
    rng = P.rng
    SLATE = (0.13, 0.11, 0.16)
    SLATE2 = (0.19, 0.17, 0.23)
    CARVED = (0.09, 0.08, 0.11)
    PRISMS = [(0.62, 0.42, 0.88), (0.7, 0.52, 0.92), (0.54, 0.38, 0.78)]  # violeta dominante
    GLOW = (0.72, 0.46, 1.0)
    VOID = (0.04, 0.03, 0.07)

    # --- marco: portal em ruína ao fundo, com andaime de escavação da Companhia
    pt = P.folder("RuinedPortal")
    cx, cz, cy = 0, -130, 19.5
    P.spots.append((cx, cz, 26))
    P.part(pt, "Dais", (cx, GROUND_Y + 0.8, cz), (46, 1.6, 18), SLATE, "Slate", orient=(0, 1.5, 0), solid=True)
    P.part(pt, "DaisTop", (cx + 1, GROUND_Y + 2.2, cz - 0.5), (36, 1.2, 12), SLATE2, "Slate", orient=(0, -2, 0.6),
           solid=True)
    P.part(pt, "Step", (cx - 2, GROUND_Y + 0.5, cz + 10.5), (24, 1, 4), SLATE2, "Slate", orient=(0, 3, 0), solid=True)
    for side, h in ((-1, 36), (1, 24)):
        x = cx + side * 17
        P.part(pt, "Pillar", (x, 2.8 + h / 2, cz), (5.5, h, 5.5), SLATE, "Slate",
               orient=(0, rng.uniform(-4, 4), side * 1.5), solid=True)
        P.part(pt, "Capital", (x, 2.8 + h + 0.8, cz), (7, 1.6, 7), SLATE2, "Slate",
               orient=(rng.uniform(-3, 3), rng.uniform(5, 15), rng.uniform(-3, 3)), solid=True)
        for g in range(2):
            P.part(pt, "Glyph", (x, 7 + g * 7, cz + 2.8), (2.2 if g % 2 else 1.4, 0.5, 0.15), CARVED, "Slate")
    P.part(pt, "Lintel", (cx - 7, 2.8 + 36 + 2.4, cz), (24, 3.2, 6), SLATE2, "Slate", orient=(0, 2, -4))
    P.part(pt, "FallenLintel", (cx + 22, GROUND_Y + 2, cz + 6), (12, 3.2, 6), SLATE2, "Slate",
           orient=(0, 32, 12), solid=True)
    P.part(pt, "Rubble", (cx + 14, GROUND_Y + 1, cz + 12), (3, 2.2, 2.6), SLATE, "Slate", orient=(10, 25, 8), solid=True)
    # anel de cristal (sem Neon) e moldura de pedra quebrada, no plano do portal (de frente para a ilha)
    P.arc(pt, "Ring", (cx, cy, cz), 12.5, 0, 1.6, 2, PRISMS[0], "Glass", start=0, stop=360, count=18,
          skip=(3, 4, 11), transparency=0.25)
    P.arc(pt, "Frame", (cx, cy, cz), 14.2, 0, 1.4, 2.6, SLATE2, "Slate", start=0, stop=360, count=14,
          skip=(2, 9, 10))
    P.part(pt, "Void", (cx, cy, cz), (0.4, 23, 23), VOID, "Glass", shape="Cylinder", orient=(0, 90, 0),
           transparency=0.15, reflect=0.2)
    P.part(pt, "Rift", (cx, cy, cz), (0.6, 8, 8), GLOW, "Neon", shape="Cylinder", orient=(0, 90, 0),
           transparency=0.45, light=(GLOW, 32, 1.4))
    co = P.folder("OrionOutpost")
    scaffold(P, co, "Dig", -17, -124.6, 0, 6, 3, 24, 4, y0=GROUND_Y + 2.8)
    work_lamp(P, co, "DigLamp", 30, -106, 235)
    P.spots.append((30, -106, 2))
    cable(P, co, "DigCable", [(30, -106), (24, -112), (-6, -117), (-14, -122)])

    # --- monólitos com glifos entalhados (só alguns ainda acesos)
    mono = P.folder("Monoliths")
    for i in range(9):
        x, z = P.spot(4, 40, 146)
        h = rng.uniform(12, 22)
        yaw = math.degrees(math.atan2(-(0 - z), 0 - x)) + 90 + rng.uniform(-25, 25)
        tilt = rng.uniform(-8, 8)
        w = rng.uniform(3.6, 5.2)
        P.part(mono, f"Stone{i}", (x, GROUND_Y + h / 2 - 1, z), (w, h, 2.2), shade(SLATE, rng.uniform(0.9, 1.15)),
               "Slate", orient=(tilt, yaw, rng.uniform(-3, 3)), solid=True)
        R = rot_matrix((tilt, yaw, 0))
        for g, (gy, gw) in enumerate([(0.25, 2.4), (-0.1, 1.4)]):
            lit = g == 0 and i % 4 == 0
            off = (0, gy * h, 1.15)
            wx = sum(R[0][k] * off[k] for k in range(3))
            wy = sum(R[1][k] * off[k] for k in range(3))
            wz = sum(R[2][k] * off[k] for k in range(3))
            P.part(mono, f"Glyph{i}_", (x + wx, GROUND_Y + h / 2 - 1 + wy, z + wz), (gw, 0.45, 0.12),
                   GLOW if lit else CARVED, "Neon" if lit else "Slate", orient=(tilt, yaw, 0))

    # --- ruínas antigas
    ruins = P.folder("Ruins")
    for i in range(6):
        x, z = P.spot(9, 35, 144)
        yaw = rng.uniform(0, 180)
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        for k in range(3):
            h = rng.uniform(4, 13)
            px, pz = x + ux * (k - 1) * 6 + rng.uniform(-0.6, 0.6), z + uz * (k - 1) * 6 + rng.uniform(-0.6, 0.6)
            P.part(ruins, f"Column{i}_", (px, GROUND_Y + h / 2, pz), (h, 3.2, 3.2), shade(SLATE2, rng.uniform(0.9, 1.1)),
                   "Slate", shape="Cylinder", orient=(0, rng.uniform(0, 180), 90), solid=True)
            if h > 9:
                P.part(ruins, f"Cap{i}_", (px, GROUND_Y + h + 0.5, pz), (4.4, 1, 4.4), SLATE, "Slate",
                       orient=(rng.uniform(-4, 4), rng.uniform(0, 90), rng.uniform(-4, 4)), solid=True)
        P.part(ruins, f"Fallen{i}", (x - uz * 5, GROUND_Y + 1.5, z + ux * 5), (9, 3, 3), SLATE2, "Slate",
               shape="Cylinder", orient=(0, yaw + rng.uniform(-30, 30), 0), solid=True)
        P.part(ruins, f"Floor{i}", (x, GROUND_Y + 0.1, z), (16, 0.2, 9), SLATE, "Slate", orient=(0, yaw, 0))
        P.part(ruins, f"Rune{i}", (x, GROUND_Y + 0.22, z), (10, 0.06, 0.4), CARVED, "Slate", orient=(0, yaw, 0))

    # --- cristais prismáticos gigantes (núcleo aceso só em alguns)
    cry = P.folder("Prisms")
    for i in range(7):
        x, z = P.spot(7, 35, 146)
        main = rng.choice(PRISMS)
        for k in range(rng.randint(3, 5)):
            h = rng.uniform(16, 30) if k == 0 else rng.uniform(6, 14)
            w = rng.uniform(3.5, 5.5) if k == 0 else rng.uniform(1.8, 3)
            col = main if k < 2 else rng.choice(PRISMS)
            P.part(cry, f"Crystal{i}_", (x + rng.uniform(-2.5, 2.5), GROUND_Y + h / 2 - 1, z + rng.uniform(-2.5, 2.5)),
                   (w, h, w * rng.uniform(0.7, 1)), col, "Glass",
                   orient=(rng.uniform(-20, 20), rng.uniform(0, 90), rng.uniform(-20, 20)),
                   transparency=0.2, reflect=0.1, solid=(k == 0))
        if i < 4:
            P.part(cry, f"Core{i}", (x, GROUND_Y + 5, z), (1.2, 7, 1.2), GLOW, "Neon", orient=(0, 45, rng.uniform(-6, 6)),
                   light=(GLOW, 18, 1.0) if i < 2 else None)

    # --- ilhas flutuantes (sem colisão)
    isl = P.folder("FloatingIslands")
    for i in range(7):
        x, z = P.spot(8, 60, 145, margin=2)
        y = rng.uniform(24, 42)
        s = rng.uniform(9, 14)
        P.part(isl, f"Top{i}", (x, y, z), (2, s, s), SLATE2, "Slate", shape="Cylinder",
               orient=(rng.uniform(-5, 5), 0, 90 + rng.uniform(-5, 5)))
        P.part(isl, f"Under{i}", (x, y - s * 0.3, z), (s * 0.8, s * rng.uniform(0.6, 0.9), s * 0.8), SLATE, "Slate",
               shape="Ball")
        P.part(isl, f"Crystal{i}", (x + 1, y + 3, z), (1.4, 5, 1.4), rng.choice(PRISMS), "Glass",
               orient=(0, rng.uniform(0, 90), rng.uniform(5, 20)), transparency=0.15)
        P.part(isl, f"Drip{i}", (x, y - s * 0.75, z), (0.5, 2.5, 0.5), shade(rng.choice(PRISMS), 0.7), "Glass",
               orient=(rng.uniform(-8, 8), 0, rng.uniform(-8, 8)))

    # --- anéis de pedra flutuantes (quebrados)
    rings = P.folder("FloatingRings")
    for i, (x, z, y, r, yaw) in enumerate([(-104, -14, 22, 9, 60), (104, 6, 26, 8, -40)]):
        P.spots.append((x, z, r))
        P.arc(rings, f"Ring{i}_", (x, y, z), r, yaw, 1.1, 1.4, SLATE2, "Slate", start=0, stop=360, count=10,
              skip=(2 + i, 7))

    # --- Companhia Orion: depósito de campo e sondas
    x, z = place(P, 14, 55, 135, angles=(60, 160))
    camp(P, co, "Camp", x, z, rng.uniform(0, 360), colors=(ORANGE, GRAPHITE), stack=True, serial="ORION NB-21")
    for i in range(3):
        px, pz = place(P, 2.5, 40, 145)
        probe(P, co, f"Probe{i}", px, pz, lamp=i != 2)

    # --- horizonte: espigões de cristal, rochas flutuantes, monólitos gigantes
    hor = P.folder("Horizon")
    for i in range(12):
        x, z = P.horizon_spot(220, 330)
        h = rng.uniform(60, 120)
        P.part(hor, f"Spire{i}", (x, h / 2 - 10, z), (rng.uniform(8, 14), h, rng.uniform(8, 14)),
               shade(rng.choice(PRISMS), 0.8), "Glass",
               orient=(rng.uniform(-12, 12), rng.uniform(0, 90), rng.uniform(-12, 12)), transparency=0.35)
    for i in range(12):
        x, z = P.horizon_spot(190, 300)
        s = rng.uniform(8, 22)
        P.part(hor, f"Rock{i}", (x, rng.uniform(30, 90), z), (s, s * 0.6, s * rng.uniform(0.7, 1.1)), SLATE,
               "Slate", orient=(rng.uniform(-30, 30), rng.uniform(0, 90), rng.uniform(-30, 30)))
    for i in range(5):
        x, z = P.horizon_spot(230, 300, (200, 340))
        h = rng.uniform(50, 80)
        o = (rng.uniform(-4, 4), math.degrees(math.atan2(z, -x)) + 90, rng.uniform(-4, 4))
        P.part(hor, f"Obelisk{i}", (x, h / 2 - 4, z), (10, h, 5), SLATE, "Slate", orient=o)
        if i < 2:
            P.part(hor, f"ObeliskGlyph{i}", (x, h * 0.65, z), (11, 1.2, 1.2), GLOW, "Neon", orient=o)
    return P


# ============================================================ BRAINROT
def build_brainrot():
    """Planeta-piada: bananeiras, tênis gigantes, caixas de som e poças de macarrão.
    Os bichos das estátuas são montados no cliente (BrainrotStatues) sobre os pedestais."""
    P = Planet("Brainrot", 9600, 9667)
    rng = P.rng
    BANANA, INKY = (1.0, 0.83, 0.24), (0.11, 0.1, 0.13)
    CREAM, CHOCO = (0.965, 0.925, 0.84), (0.42, 0.26, 0.2)
    PINK, SAUCE, PASTA = (1.0, 0.49, 0.71), (0.85, 0.25, 0.17), (0.96, 0.81, 0.42)
    LEAF, WHITE = [(0.36, 0.66, 0.3), (0.3, 0.58, 0.28), (0.44, 0.72, 0.34)], (1, 0.99, 0.97)
    SHOES = [(0.89, 0.27, 0.24), (0.25, 0.44, 0.88), (0.42, 0.76, 0.29)]

    # --- pedestais: nome = Id do pet; a frente (-Z do bloco) olha para quem chega
    st = P.folder("Statues")
    for pid, x, z, w, h, col, body in (("SixSeven", 0, -126, 40, 5, CHOCO, (44, 46, 9)),
                                       ("Pombolini", -112, -34, 15, 3.2, CREAM, (10, 17, 10)),
                                       ("Sapoleone", 116, -44, 15, 3.2, CREAM, (10, 14, 10)),
                                       ("Polvorino", -96, 66, 15, 3.2, CREAM, (10, 14, 10)),
                                       ("Vacalini", 82, 92, 15, 3.2, CREAM, (8, 12, 14))):
        P.spots.append((x, z, w * 0.72))
        look = (0, 60) if pid != "SixSeven" else (0, 0)
        yaw = math.degrees(math.atan2(-(look[0] - x), -(look[1] - z)))
        P.part(st, pid, (x, GROUND_Y + h / 2, z), (w, h, 15 if pid != "SixSeven" else 17), col, "Concrete", orient=(0, yaw, 0), solid=True)
        P.part(st, pid + "Filete", (x, GROUND_Y + h - 0.5, z), (w + 0.8, 0.6, (15 if pid != "SixSeven" else 17) + 0.8), BANANA,
               "SmoothPlastic", orient=(0, yaw, 0))
        node = P.part(st, pid + "Colisor", (x, GROUND_Y + h + body[1] / 2, z), body, WHITE, orient=(0, yaw, 0), solid=True,
                      transparency=1)
        node["$properties"]["CanQuery"] = False
        node["$properties"]["CastShadow"] = False

    # --- bananeiras: tronco curvo em gomos, coroa de folhas e cacho
    trees = P.folder("BananaTrees")
    for i in range(11):
        x, z = P.spot(8, 34, 140)
        s, yaw = rng.uniform(0.9, 1.35), rng.uniform(0, 360)
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        px, py, pz = x, GROUND_Y - 0.4, z
        for k, tilt in enumerate((4, 13, 24)):
            seg = 3.9 * s
            dx, dy = math.sin(math.radians(tilt)) * seg, math.cos(math.radians(tilt)) * seg
            P.part(trees, f"Trunk{i}_", (px + ux * dx / 2, py + dy / 2, pz + uz * dx / 2), (seg + 0.3, (1.7 - k * 0.3) * s, (1.7 - k * 0.3) * s),
                   mixc(CHOCO, PASTA, 0.35 + 0.12 * k), "Wood", shape="Cylinder", orient=(0, yaw, 90 - tilt), solid=(k == 0))
            px, py, pz = px + ux * dx, py + dy, pz + uz * dx
        for k in range(5):
            a = yaw + k * 72 + rng.uniform(-9, 9)
            lx, lz = math.cos(math.radians(a)), -math.sin(math.radians(a))
            col = LEAF[k % 3]
            P.part(trees, f"Leaf{i}_", (px + lx * 1.9 * s, py + 0.55 * s, pz + lz * 1.9 * s), (4.0 * s, 0.22, 1.5 * s), col, "Grass", orient=(0, a, 16))
            P.part(trees, f"Leaf{i}_", (px + lx * 4.6 * s, py + 0.1 * s, pz + lz * 4.6 * s), (2.6 * s, 0.2, 1.1 * s), shade(col, 1.12), "Grass", orient=(0, a, -40))
        for k in range(2):
            P.part(trees, f"Banana{i}_", (px + math.cos(k * 2.1) * 0.75 * s, py - 1.1 * s, pz + math.sin(k * 2.1) * 0.75 * s), (0.55 * s, 1.9 * s, 0.55 * s),
                   BANANA, orient=(rng.uniform(-14, 14), k * 120, rng.uniform(8, 20)))

    # --- tênis gigantes perdidos (o outro pé ninguém achou)
    shoes = P.folder("GiantSneakers")
    for i in range(4):
        x, z = P.spot(8, 45, 140)
        yaw, s, col = rng.uniform(0, 360), rng.uniform(1.0, 1.3), SHOES[i % 3]
        for name, u, y, v, size, c in (("Sole", 0, 0.7, 0, (5, 1.4, 11), WHITE), ("Upper", 0, 2.7, 1.2, (4.4, 3, 7), col),
                                       ("Toe", 0, 2.0, -3.7, (4.2, 1.7, 3.2), WHITE), ("Ankle", 0, 5.2, 2.9, (4.2, 2.6, 3.8), col),
                                       ("Tongue", 0, 4.7, -0.3, (2.4, 0.5, 3.2), WHITE), ("Stripe", 0, 2.8, 0.8, (4.6, 0.9, 4.6), BANANA)):
            wx, wz = to_world(x, z, yaw, u * s, v * s)
            tilt = -28 if name == "Tongue" else 16 if name == "Stripe" else 0
            P.part(shoes, f"{name}{i}", (wx, GROUND_Y + y * s, wz), tuple(k * s for k in size), c, "SmoothPlastic" if name != "Sole" else "Rubber",
                   orient=(tilt, yaw, 0), solid=name in ("Sole", "Upper", "Toe", "Ankle"))

    # --- caixas de som empilhadas
    amps = P.folder("Speakers")
    for i in range(4):
        x, z = P.spot(5, 40, 138)
        yaw = math.degrees(math.atan2(x, z)) + rng.uniform(-20, 20)
        for k in range(2):
            h, y, turn = 5.2 - k * 1.2, GROUND_Y + (2.6 if k == 0 else 7.2), yaw + k * rng.uniform(-14, 14)
            P.part(amps, f"Box{i}_", (x, y, z), (5 - k, h, 3.6), (0.2, 0.15, 0.29), "SmoothPlastic", orient=(0, turn, 0), solid=True)
            for v, w in ((-0.55, 3.0 - k * 0.6), (1.45 - k * 0.2, 1.5)):
                fx, fz = to_world(x, z, turn, 0, -1.85)
                P.part(amps, f"Cone{i}_", (fx, y + v, fz), (0.3, w, w), BANANA if v > 0 else PINK, shape="Cylinder", orient=(0, turn + 90, 0))
                fx, fz = to_world(x, z, turn, 0, -1.95)
                P.part(amps, f"Core{i}_", (fx, y + v, fz), (0.3, w * 0.55, w * 0.55), INKY, shape="Cylinder", orient=(0, turn + 90, 0))

    # --- poças de macarrão com almôndegas
    pasta = P.folder("SpaghettiPools")
    for i in range(3):
        x, z = P.spot(10, 45, 138)
        P.part(pasta, f"Plate{i}", (x, GROUND_Y + 0.15, z), (0.3, 19, 19), WHITE, shape="Cylinder", orient=(0, 0, 90))
        P.part(pasta, f"Sauce{i}", (x, GROUND_Y + 0.34, z), (0.2, 15, 15), SAUCE, shape="Cylinder", orient=(0, 0, 90))
        for k in range(8):
            r = rng.uniform(1, 5.5)
            a = rng.uniform(0, 6.28)
            P.part(pasta, f"Noodle{i}_", (x + math.cos(a) * r, GROUND_Y + 0.75 + k % 3 * 0.35, z + math.sin(a) * r), (rng.uniform(4, 7), 0.7, 0.7), shade(PASTA, rng.uniform(0.94, 1.08)),
                   shape="Cylinder", orient=(0, rng.uniform(0, 180), rng.uniform(-6, 6)))
        for k in range(3):
            P.part(pasta, f"Meatball{i}_", (x + math.cos(k * 2.1 + i) * 3, GROUND_Y + 1.9, z + math.sin(k * 2.1 + i) * 3), (3.2, 3.2, 3.2), CHOCO, "Slate", shape="Ball", solid=True)

    # --- a Companhia Orion chegou antes, e se arrependeu
    co = P.folder("OrionOutpost")
    x, z = place(P, 14, 55, 135)
    camp(P, co, "Camp", x, z, rng.uniform(0, 360), colors=(ORANGE, BONE), serial="ORION ???")

    # --- horizonte: 67 flutuantes e bananas do tamanho de prédios
    hor = P.folder("Horizon")

    def stroke(name, cx, cy, cz, yaw, h, points, color):
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        for a, b in zip(points, points[1:]):
            mx, my = (a[0] + b[0]) / 2 * h, (a[1] + b[1]) / 2 * h
            P.part(hor, name, (cx + ux * mx, cy + my, cz + uz * mx), (math.dist(a, b) * h + h * 0.07, h * 0.19, h * 0.24), color,
                   orient=(0, yaw, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))))
    six = [(0.2, 0.86), (0, 0.9), (-0.18, 0.76), (-0.27, 0.54)] + [
        (math.cos(math.radians(180 + k * 45)) * 0.24, 0.32 + math.sin(math.radians(180 + k * 45)) * 0.23) for k in range(9)]
    seven = [(-0.27, 0.88), (0.27, 0.88), (0.12, 0.5), (-0.04, 0.1)]
    for i, (deg, r, y, h) in enumerate(((215, 270, 70, 60), (318, 290, 95, 52))):
        cx, cz = r * math.cos(math.radians(deg)), r * math.sin(math.radians(deg))
        yaw = math.degrees(math.atan2(-cx, -cz))
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        for pts, off, col in ((six, -0.42, BANANA), (seven, 0.42, PINK)):
            stroke(f"Far{i}_", cx + ux * off * h, y, cz + uz * off * h, yaw, h, pts, col)
    for i in range(5):
        a = math.radians(rng.uniform(0, 360))
        x, z, y, yaw, s = math.cos(a) * 280, math.sin(a) * 280, rng.uniform(60, 120), rng.uniform(0, 360), rng.uniform(16, 26)
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        for k, roll in enumerate((-38, -14, 14, 38)):
            u = (k - 1.5) * s * 0.9
            P.part(hor, f"Banana{i}_", (x + ux * u, y + abs(k - 1.5) ** 2 * s * 0.22, z + uz * u), (s, s * (0.5 if k in (1, 2) else 0.36), s * 0.45), BANANA, orient=(0, yaw, roll))
    return P


# ============================================================ mundos divertidos
def rod(P, f, name, x, y, z, h, d, color, material="SmoothPlastic", **kw):
    """Cilindro em pé: centro em y, altura h, diâmetro d."""
    return P.part(f, name, (x, y, z), (h, d, d), color, material, shape="Cylinder", orient=(0, 0, 90), **kw)


def ball(P, f, name, x, y, z, d, color, material="SmoothPlastic", **kw):
    return P.part(f, name, (x, y, z), (d, d, d), color, material, shape="Ball", **kw)


def group(P, f, x, z, yaw, s, y0=GROUND_Y):
    """Peças em coordenadas do objeto (u, y, v), giradas e ampliadas juntas."""
    def put(name, u, y, v, size, color, material="SmoothPlastic", orient=(0, 0, 0), **kw):
        wx, wz = to_world(x, z, yaw, u * s, v * s)
        P.part(f, name, (wx, y0 + y * s, wz), tuple(k * s for k in size), color, material,
               orient=(orient[0], yaw + orient[1], orient[2]), **kw)
    return put


def statues(P, big, small, tone, trim, behind):
    """Pedestais (nome = Id do pet). O secreto fica atrás da mina, no eixo de quem chega."""
    st = P.folder("Statues")
    pad = layout.LAYOUT[P.pid]["pad"]
    for pid in [big] + small:
        grande = pid == big
        w, h, body = (24, 5, (22, 28, 16)) if grande else (15, 3.2, (10, 13, 10))
        x, z = P.spot(w * 0.72, 92 if grande else 60, 128, angles=behind if grande else None)
        yaw = math.degrees(math.atan2(-(pad[0] * 0.5 - x), -(pad[1] * 0.5 - z)))
        P.part(st, pid, (x, GROUND_Y + h / 2, z), (w, h, w), tone, "Concrete", orient=(0, yaw, 0), solid=True)
        P.part(st, pid + "Filete", (x, GROUND_Y + h - 0.5, z), (w + 0.8, 0.6, w + 0.8), trim, orient=(0, yaw, 0))
        node = P.part(st, pid + "Colisor", (x, GROUND_Y + h + body[1] / 2, z), body, trim, orient=(0, yaw, 0), solid=True, transparency=1)
        node["$properties"]["CanQuery"] = node["$properties"]["CastShadow"] = False


def pads(P, count, size, color, top, material, transparency=None):
    """Pula-pulas: o cliente (FunWorlds) lança quem pisa na peça chamada Pad<n>."""
    f = P.folder("BouncePads")
    for i in range(count):
        x, z = P.spot(size * 0.75, 34, 125)
        yaw = P.rng.uniform(0, 90)
        P.part(f, f"Pad{i}", (x, GROUND_Y + 1.1, z), (size, 2.2, size), color, material, orient=(0, yaw, 0), solid=True, transparency=transparency)
        P.part(f, f"Top{i}", (x, GROUND_Y + 2.24, z), (size * 0.62, 0.1, size * 0.62), top, "SmoothPlastic", orient=(0, yaw + 45, 0))


def outpost(P, serial):
    x, z = place(P, 14, 50, 135)
    camp(P, P.folder("OrionOutpost"), "Camp", x, z, P.rng.uniform(0, 360), colors=(ORANGE, BONE), serial=serial)


def build_lanchonia():
    """Planeta-lanche: hambúrgueres-mesa, floresta de brócolis, batatas gigantes e lagos de ketchup."""
    P = Planet("Lanchonia", 12000, 12012)
    rng = P.rng
    BUN, CRUMB, MEAT, CHEESE = (0.9, 0.62, 0.3), (0.98, 0.9, 0.7), (0.36, 0.2, 0.14), (1.0, 0.76, 0.2)
    LETTUCE, TOMATO, WHITE, MUST = (0.5, 0.78, 0.28), (0.88, 0.22, 0.17), (1, 0.98, 0.93), (1.0, 0.82, 0.16)
    SAUSAGE, PINK, FRY = (0.78, 0.32, 0.22), (1.0, 0.56, 0.72), (1.0, 0.84, 0.38)
    statues(P, "ReiCoxinha", ["Salsichau", "Fritourico", "Sashimiau", "Hipoburger"], WHITE, TOMATO, (150, 235))

    def burger(f, n, x, y, z, s, solid=True):
        rod(P, f, f"Bun{n}_", x, y + 1.6 * s, z, 3.2 * s, 17 * s, BUN, solid=solid)
        rod(P, f, f"Lettuce{n}_", x, y + 3.6 * s, z, 0.9 * s, 19 * s, LETTUCE, "Grass")
        rod(P, f, f"Patty{n}_", x, y + 5.2 * s, z, 2.6 * s, 17.6 * s, MEAT, "Slate", solid=solid)
        P.part(f, f"Cheese{n}_", (x, y + 6.8 * s, z), (14.6 * s, 0.7 * s, 14.6 * s), CHEESE, orient=(0, rng.uniform(0, 90), 0))
        rod(P, f, f"Tomato{n}_", x, y + 7.6 * s, z, 1.0 * s, 16.4 * s, TOMATO)
        for k, (d, h) in enumerate(((17.4, 2.4), (15.6, 1.6), (12, 1.4), (7, 0.9))):
            rod(P, f, f"Top{n}_", x, y + (9.3 + (0, 1.9, 3.3, 4.3)[k]) * s, z, h * s, d * s, shade(BUN, 1 + 0.04 * k), solid=solid and k < 3)
        for k in range(5):
            a = k * 1.26 + n
            P.part(f, f"Seed{n}_", (x + math.cos(a) * 4.7 * s, y + 13.4 * s, z + math.sin(a) * 4.7 * s), (1.3 * s, 0.3 * s, 0.7 * s), CRUMB, orient=(0, k * 50, 0))
    f = P.folder("BurgerMesas")
    for i in range(3):
        x, z = P.spot(12, 60, 140)
        burger(f, i, x, GROUND_Y, z, rng.uniform(0.9, 1.2))

    f = P.folder("BroccoliTrees")
    for i in range(10):
        x, z = P.spot(6, 34, 142)
        s = rng.uniform(0.9, 1.4)
        rod(P, f, f"Stem{i}", x, GROUND_Y + 3.2 * s, z, 7 * s, 2.6 * s, (0.66, 0.82, 0.42), solid=True)
        for k, (u, y, v, d) in enumerate(((0, 9.4, 0, 6.4), (2.9, 7.4, 0.8, 4.8), (-2.4, 7.6, 1.8, 4.6), (-0.4, 7.3, -2.8, 4.9))):
            ball(P, f, f"Floret{i}_", x + u * s, GROUND_Y + y * s, z + v * s, d * s, shade((0.3, 0.6, 0.24), 0.92 + 0.1 * k), "Grass")

    f = P.folder("GiantFries")
    for i in range(4):
        x, z = P.spot(8, 44, 140)
        put = group(P, f, x, z, rng.uniform(0, 360), rng.uniform(0.95, 1.25))
        put(f"Box{i}", 0, 3.6, 0, (8, 7.2, 4.6), TOMATO, solid=True)
        for u in (-2.6, 0, 2.6):
            put(f"Stripe{i}_", u, 3.6, 0, (1.2, 7.24, 4.66), WHITE)
        for k in range(7):
            put(f"Fry{i}_", (k - 3) * 1.12, 8.6 + rng.uniform(-1, 1.6), (k % 3 - 1) * 1.1, (1.1, 7, 1.1), shade(FRY, rng.uniform(0.92, 1.06)),
                orient=(rng.uniform(-8, 8), 0, (3 - k) * 4))

    f = P.folder("HotDogs")
    for i in range(3):
        x, z = P.spot(10, 50, 138)
        put = group(P, f, x, z, rng.uniform(0, 360), 1.0)
        for v in (-1.9, 1.9):
            put(f"Bread{i}_", 0, 1.7, v, (15, 3.6, 3.6), BUN, shape="Cylinder", solid=True)
        put(f"Sausage{i}", 0, 3.3, 0, (17.5, 3.0, 3.0), SAUSAGE, shape="Cylinder", solid=True)
        for k in range(6):
            put(f"Mustard{i}_", (k - 2.5) * 2.4, 4.8, 0, (3.0, 0.5, 0.6), MUST, orient=(0, 40 if k % 2 else -40, 0))

    f = P.folder("SodaCups")
    for i in range(3):
        x, z = P.spot(5, 40, 140)
        tone, s = ((0.25, 0.55, 0.85), TOMATO, LETTUCE)[i], rng.uniform(1, 1.3)
        rod(P, f, f"Cup{i}", x, GROUND_Y + 4 * s, z, 8 * s, 5.6 * s, tone, solid=True)
        rod(P, f, f"Band{i}", x, GROUND_Y + 4 * s, z, 2.4 * s, 5.8 * s, WHITE)
        rod(P, f, f"Lid{i}", x, GROUND_Y + 8.4 * s, z, 0.9 * s, 6.4 * s, WHITE)
        P.part(f, f"Straw{i}", (x + 0.9 * s, GROUND_Y + 11 * s, z), (0.8 * s, 6 * s, 0.8 * s), TOMATO, orient=(0, i * 50, -10))
        P.part(f, f"StrawTip{i}", (x + 2.6 * s, GROUND_Y + 14 * s, z), (3 * s, 0.8 * s, 0.8 * s), TOMATO, orient=(0, 0, 12))

    f = P.folder("SauceLakes")
    for i in range(4):
        x, z = P.spot(9, 40, 138)
        tone = TOMATO if i % 2 == 0 else MUST
        for k, (u, v, d) in enumerate(((0, 0, 13), (5, 2.5, 8), (-4.4, 3.6, 7))):
            rod(P, f, f"Sauce{i}_", x + u, GROUND_Y + 0.12 + k * 0.03, z + v, 0.24, d, tone)
        for k in range(2):
            P.part(f, f"Nacho{i}_", (x - 2 + k * 4.4, GROUND_Y + 1.7, z - 1 + k * 2), (4.6, 4.6, 0.5), FRY, "Sandstone", orient=(rng.uniform(-14, 14), rng.uniform(0, 180), 45))

    def donut(f, n, x, y, z, yaw, r, tone, count=12):
        P.arc(f, f"Dough{n}_", (x, y, z), r, yaw, r * 0.55, r * 0.5, BUN, "SmoothPlastic", start=0, stop=360, count=count)
        P.arc(f, f"Icing{n}_", (x, y, z), r * 1.03, yaw, r * 0.5, r * 0.56, tone, "SmoothPlastic", start=0, stop=360, count=count)
    f = P.folder("DonutArches")
    x, z = P.spot(9, 70, 138)
    donut(f, 0, x, GROUND_Y + 7.4, z, 30, 6.4, PINK)

    pads(P, 4, 7, (0.45, 0.85, 0.4), (0.8, 1.0, 0.7), "Glass", 0.25)
    outpost(P, "ORION FOME")

    hor = P.folder("Horizon")
    burger(hor, 90, -190, 88, -190, 3.6, solid=False)
    donut(hor, 91, 250, 96, -120, -64, 34, PINK)
    donut(hor, 92, -120, 120, 250, 26, 26, (0.5, 0.3, 0.2))
    return P


def build_banhonia():
    """Planeta-banheiro: banheiras com pés de leão, chuveiros ligados, torres de papel e patos gigantes."""
    P = Planet("Banhonia", 14400, 14414)
    rng = P.rng
    WHITE, CHINA, GOLD, WATER = (0.98, 1, 1), (0.93, 0.97, 0.98), (0.96, 0.76, 0.28), (0.4, 0.82, 0.93)
    DUCK, BILL, PINK, NAVY, KRAFT = (1.0, 0.83, 0.18), (1.0, 0.52, 0.16), (1.0, 0.58, 0.74), (0.16, 0.36, 0.62), (0.68, 0.5, 0.34)
    CHROME = (0.78, 0.83, 0.87)
    statues(P, "Chuveirante", ["Patonildo", "Papelucio", "Desentupolvo", "Banhossauro"], CHINA, NAVY, (195, 280))

    f = P.folder("Bathtubs")
    for i in range(3):
        x, z = P.spot(11, 55, 138)
        put = group(P, f, x, z, rng.uniform(0, 360), 1.15)
        for v in (-3.6, 3.6):
            put(f"Side{i}_", 0, 3.6, v, (14, 5, 1), WHITE, solid=True)
            for u in (-5.6, 5.6):
                put(f"Foot{i}_", u, 0.6, v * 0.8, (1.4, 1.6, 1.4), GOLD, "Metal")
        for u in (-6.6, 6.6):
            put(f"End{i}_", u, 3.6, 0, (1, 5, 7), WHITE, solid=True)
        put(f"Bottom{i}", 0, 1.6, 0, (13.4, 1, 7), CHINA, solid=True)
        put(f"Rim{i}", 0, 6.2, -3.7, (15.2, 0.6, 1.5), CHINA)
        put(f"RimFront{i}", 0, 6.2, 3.7, (15.2, 0.6, 1.5), CHINA)
        put(f"Water{i}", 0, 5.2, 0, (12.4, 0.4, 6.4), WATER, "Glass", transparency=0.2)
        put(f"Tap{i}", -7, 7.6, 0, (0.8, 3.4, 0.8), GOLD, "Metal")
        put(f"Spout{i}", -5.9, 9.1, 0, (3, 0.8, 0.8), GOLD, "Metal")
        for k in range(5):
            put(f"Foam{i}_", -1 + k * 1.7, 5.9 + (k % 2) * 0.5, (k % 3 - 1) * 1.6, (2.6, 2.6, 2.6), WHITE, shape="Ball")

    def duck(f, n, x, y, z, yaw, s, solid):
        put = group(P, f, x, z, yaw, s, y)
        put(f"Body{n}_", 0, 3.2, 1.2, (7.6, 7.6, 7.6), DUCK, shape="Ball", solid=solid)
        put(f"Chest{n}_", 0, 2.9, -1.4, (6, 6, 6), DUCK, shape="Ball")
        put(f"Tail{n}_", 0, 5.4, 5, (2.6, 2.6, 1.2), shade(DUCK, 0.93), orient=(-35, 0, 45))
        put(f"Head{n}_", 0, 8.2, -1.8, (5.4, 5.4, 5.4), DUCK, shape="Ball", solid=solid)
        put(f"Bill{n}_", 0, 7.7, -4.9, (3, 0.7, 2.2), BILL, orient=(6, 0, 0))
        put(f"Bill{n}_", 0, 7.1, -4.6, (2.4, 0.6, 1.6), shade(BILL, 0.85), orient=(-6, 0, 0))
        for side in (-1, 1):
            put(f"Wing{n}_", side * 3.7, 3.6, 1.6, (1, 3, 4.4), shade(DUCK, 0.92), orient=(-14, side * -8, 0))
            put(f"Eye{n}_", side * 1.4, 9.1, -3.9, (1.2, 1.2, 1.2), (0.1, 0.1, 0.12), shape="Ball")
    f = P.folder("RubberDucks")
    for i in range(4):
        x, z = P.spot(7, 42, 138)
        duck(f, i, x, GROUND_Y, z, rng.uniform(0, 360), rng.uniform(0.8, 1.35), True)

    f = P.folder("Showers")
    for i in range(4):
        x, z = P.spot(6, 40, 140)
        put = group(P, f, x, z, rng.uniform(0, 360), rng.uniform(1.0, 1.25))
        put(f"Pole{i}", 0, 8, 3, (0.8, 16, 0.8), CHROME, "Metal", solid=True)
        put(f"Arm{i}", 0, 15.8, 1.2, (0.8, 0.8, 4.4), CHROME, "Metal")
        put(f"Head{i}", 0, 15, -1, (0.9, 5, 5), CHROME, "Metal", shape="Cylinder", orient=(0, 0, 90))
        put(f"Knob{i}_", 0.9, 6.4, 2.7, (0.8, 1.4, 1.4), (0.88, 0.26, 0.24), shape="Cylinder", orient=(0, 90, 0))
        put(f"Knob{i}_", -0.9, 6.4, 2.7, (0.8, 1.4, 1.4), (0.2, 0.5, 0.9), shape="Cylinder", orient=(0, 90, 0))
        put(f"Puddle{i}", 0, 0.12, -1, (0.24, 8, 8), WATER, shape="Cylinder", orient=(0, 0, 90))
        for u, v in ((-1.3, -1), (0, -2.2), (1.3, -1), (0, 0.2)):
            put(f"Jet{i}_", u, 7.4, v, (0.28, 14.4, 0.28), (0.75, 0.95, 1), "Glass", transparency=0.4)

    f = P.folder("PaperTowers")
    for i in range(4):
        x, z = P.spot(5, 40, 140)
        n = 2 + i % 2
        for k in range(n):
            dx, dz = rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6)
            rod(P, f, f"Roll{i}_", x + dx, GROUND_Y + 2.3 + k * 4.6, z + dz, 4.5, 6.2, shade(WHITE, 0.99 - 0.03 * (k % 2)), "Fabric", solid=True)
            rod(P, f, f"Core{i}_", x + dx, GROUND_Y + 2.32 + k * 4.6, z + dz, 4.56, 2.2, KRAFT, "Cardboard")
        P.part(f, f"Strip{i}_", (x + 3.2, GROUND_Y + n * 4.6 - 3.4, z), (0.2, 6, 3.8), WHITE, "Fabric", orient=(0, 0, 4))
        P.part(f, f"Strip{i}_", (x + 5.6, GROUND_Y + 0.16, z), (6, 0.2, 3.8), WHITE, "Fabric", orient=(0, rng.uniform(-14, 14), 0))

    f = P.folder("ToothbrushTrees")
    for i in range(7):
        x, z = P.spot(4, 34, 142)
        tone = (PINK, NAVY, (0.4, 0.8, 0.5), BILL)[i % 4]
        put = group(P, f, x, z, rng.uniform(0, 360), rng.uniform(1.0, 1.5))
        put(f"Handle{i}", 0, 5, 0, (1.7, 11, 1.2), tone, solid=True)
        put(f"Neck{i}", 0, 11.6, 0, (0.9, 3, 0.8), WHITE)
        put(f"Head{i}", 0, 14.8, 0, (2.1, 4.6, 0.9), tone)
        put(f"Bristle{i}", 0, 14.8, -1.1, (1.7, 4.2, 1.6), WHITE, "Fabric")
        put(f"Paste{i}_", 0, 14.4, -2.2, (1.2, 3.2, 1.0), (0.5, 0.86, 0.9))
        put(f"Paste{i}_", 0, 16.4, -2.2, (0.9, 0.9, 0.9), (0.98, 0.5, 0.56), shape="Ball")

    f = P.folder("FoamHills")
    for i in range(7):
        x, z = P.spot(8, 36, 142)
        for k in range(5):
            a, r, d = k * 1.6 + i, (0 if k == 0 else 3.8), (7.5 if k == 0 else rng.uniform(3.6, 5.6))
            ball(P, f, f"Foam{i}_", x + math.cos(a) * r, GROUND_Y + d * 0.24, z + math.sin(a) * r, d, WHITE if k % 2 == 0 else (0.86, 0.96, 1))
    # azulejos soltos no chão, em xadrez
    f = P.folder("Tiles")
    for i in range(5):
        x, z = P.spot(8, 34, 138)
        put = group(P, f, x, z, rng.uniform(0, 90), 1.0)
        for u, v in ((-4, -4), (4, -4), (0, 0), (-4, 4), (4, 4)):
            put(f"Tile{i}_", u, 0.1, v, (3.9, 0.24, 3.9), WATER if i % 2 == 0 else PINK, "CeramicTiles")
    f = P.folder("Bubbles")
    for i in range(16):
        x, z = P.spot(4, 50, 150, spacing=False)
        ball(P, f, f"Bubble{i}", x, rng.uniform(18, 44), z, rng.uniform(3, 7.6), (0.76, 0.95, 1), "Glass", transparency=0.55, reflect=0.2)

    pads(P, 4, 7.5, (1.0, 0.84, 0.3), PINK, "Fabric")
    outpost(P, "ORION RALO")
    hor = P.folder("Horizon")
    duck(hor, 90, -205, 70, -170, 220, 8, False)
    duck(hor, 91, 230, 96, 120, 60, 5.5, False)
    for i in range(6):
        a = i * 1.05 + 0.4
        ball(P, hor, f"BigBubble{i}", math.cos(a) * 270, 80 + (i % 3) * 42, math.sin(a) * 270, 26 + (i % 2) * 18, (0.76, 0.95, 1), "Glass", transparency=0.6, reflect=0.2)
    return P


def build_recreio():
    """Planeta-escola: lápis no lugar das árvores, carteiras, livros-montanha e a lousa que erra a conta."""
    P = Planet("Recreio", 16800, 16810)
    rng = P.rng
    PENCILS = [(0.98, 0.76, 0.18), (0.9, 0.28, 0.26), (0.28, 0.54, 0.92), (0.34, 0.7, 0.4), (0.95, 0.5, 0.2)]
    WOODY, LEAD, PINK, PAPER = (0.93, 0.76, 0.54), (0.16, 0.15, 0.18), (1.0, 0.58, 0.68), (0.99, 0.97, 0.9)
    STEEL, BOARD, DESK = (0.72, 0.75, 0.78), (0.16, 0.36, 0.29), (0.78, 0.56, 0.34)
    statues(P, "ProvaSurpresa", ["Lapirafa", "Mochiluga", "Colacol", "Dicionaguia"], PAPER, (0.28, 0.54, 0.92), (-70, 20))

    f = P.folder("PencilTrees")
    for i in range(11):
        x, z = P.spot(4, 32, 142)
        s, tone, tilt = rng.uniform(0.9, 1.5), PENCILS[i % 5], rng.uniform(-7, 7)
        ux, uy = -math.sin(math.radians(tilt)), math.cos(math.radians(tilt))
        for name, y, h, d, col, mat in (("Body", 6.4, 12.8, 3.0, tone, "SmoothPlastic"), ("Ring", 1.4, 1.2, 3.1, shade(tone, 0.78), "SmoothPlastic"),
                                        ("Wood", 13.7, 1.8, 2.4, WOODY, "Wood"), ("Wood", 15.3, 1.5, 1.6, WOODY, "Wood"), ("Lead", 16.8, 1.7, 0.8, LEAD, "SmoothPlastic")):
            P.part(f, f"{name}{i}_", (x + ux * y * s, GROUND_Y + (uy * y - 0.3) * s, z), (h * s, d * s, d * s), col, mat, shape="Cylinder",
                   orient=(0, 0, 90 + tilt), solid=name == "Body")

    f = P.folder("BookStacks")
    for i in range(4):
        x, z = P.spot(9, 46, 138)
        y = GROUND_Y
        for k in range(3 + i % 2):
            h, w, yaw, tone = rng.uniform(2, 3), 12 - k * 1.6, rng.uniform(-18, 18) + i * 40, PENCILS[(i + k * 2) % 5]
            P.part(f, f"Cover{i}_", (x, y + h / 2, z), (w, h, w * 0.76), tone, solid=True, orient=(0, yaw, 0))
            wx, wz = to_world(x, z, yaw, 0.5, 0)
            P.part(f, f"Pages{i}_", (wx, y + h / 2, wz), (w - 0.4, h * 0.7, w * 0.76 + 0.3), PAPER, orient=(0, yaw, 0))
            y += h
    f = P.folder("SchoolDesks")
    for i in range(5):
        x, z = P.spot(7, 40, 140)
        put = group(P, f, x, z, rng.uniform(0, 360), 1.25)
        put(f"Top{i}", 0, 5, -2, (7, 0.6, 4.6), DESK, "Wood", orient=(5, 0, 0), solid=True)
        put(f"Seat{i}", 0, 3, 3.4, (3.6, 0.5, 3.4), DESK, "Wood", solid=True)
        put(f"Back{i}", 0, 5.6, 5, (3.6, 2.4, 0.5), DESK, "Wood", orient=(8, 0, 0))
        for u in (-3, 3):
            put(f"Leg{i}_", u, 2.5, -2, (0.4, 5, 3.6), STEEL, "Metal")
        put(f"Leg{i}_", 0, 1.5, 3.4, (2.8, 3, 0.4), STEEL, "Metal")
        put(f"Sheet{i}", -1, 5.5, -2, (2.6, 0.1, 3.2), PAPER, orient=(5, 12, 0))
        put(f"Pencil{i}", 2, 5.6, -2, (3, 0.36, 0.36), PENCILS[i], shape="Cylinder", orient=(0, 60, 0))

    # --- a lousa: 2 + 2 = 5, e ninguém corrigiu
    f = P.folder("Chalkboard")
    x, z = P.spot(17, 80, 132, angles=(90, 200))
    pad = layout.LAYOUT["Recreio"]["pad"]
    yaw = math.degrees(math.atan2(-(pad[0] * 0.3 - x), -(pad[1] * 0.3 - z)))
    put = group(P, f, x, z, yaw, 1.0)
    put("Board", 0, 12, 0, (28, 14, 0.8), BOARD, solid=True)
    for y in (4.8, 19.2):
        put("Frame", 0, y, 0, (29.6, 1, 1.4), DESK, "Wood")
    for u in (-14.4, 14.4):
        put("Post", u, 10, 0, (1.2, 20, 1.4), DESK, "Wood", solid=True)
    put("Tray", 0, 4.4, -1.4, (26, 0.4, 2), DESK, "Wood")
    put("Eraser", 6, 5, -1.4, (3, 1, 1.4), PENCILS[2])
    two = [(-1, 2.2), (0, 3), (1, 2.2), (1, 1), (-1, -2), (1.2, -2)]
    five = [(1.1, 3), (-1, 3), (-1, 0.6), (0.6, 0.6), (1.1, -0.6), (0.6, -2), (-1, -2)]
    lines = [(-10, two), (-6, [(-1, 0.4), (1, 0.4)]), (-6, [(0, 1.4), (0, -0.6)]), (-2, two), (2.4, [(-1, 1), (1, 1)]), (2.4, [(-1, -0.4), (1, -0.4)]), (7.4, five)]
    for at, points in lines:  # -u porque a face visível é -Z
        for a, b in zip(points, points[1:]):
            put("Chalk", -(at + (a[0] + b[0]) / 2), 12 + (a[1] + b[1]) / 2, -0.5, (math.dist(a, b) + 0.4, 0.5, 0.2), PAPER,
                orient=(0, 0, -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))))

    f = P.folder("Playground")
    x, z = P.spot(11, 48, 138)
    put = group(P, f, x, z, rng.uniform(0, 360), 1.2)  # escorregador-régua
    put("Slide", 0, 5, -3, (4, 0.6, 16), PENCILS[0], orient=(36, 0, 0), solid=True)
    for k in range(6):
        put("Tick", -1.4, 5.36 + (k - 2.5) * 1.46, -3 + (k - 2.5) * 2.0, (1.2 if k % 2 else 2, 0.1, 0.3), LEAD, orient=(36, 0, 0))
    put("Deck", 0, 9.6, 5.2, (4.4, 0.6, 4), PENCILS[2], solid=True)
    for u in (-2, 2):
        put("Leg", u, 6, 7, (0.6, 12, 0.6), PENCILS[1], solid=True)
        put("Leg", u, 4.8, 3.6, (0.6, 9.6, 0.6), PENCILS[1])
    for k in range(5):
        put("Rung", 0, 1.6 + k * 1.8, 7.2, (4, 0.4, 0.5), STEEL, "Metal")
    x, z = P.spot(10, 48, 138)
    put = group(P, f, x, z, rng.uniform(0, 360), 1.2)  # balanço de borrachas
    put("Bar", 0, 12, 0, (15, 0.9, 0.9), PENCILS[1], shape="Cylinder")
    for u in (-7, 7):
        for v in (-1, 1):
            put("Stand", u, 6, v * 2.2, (0.8, 12.6, 0.8), PENCILS[3], orient=(v * -20, 0, 0), solid=v > 0)
    for u, lean in ((-3, 12), (3, -16)):
        for side in (-1.2, 1.2):
            put("Rope", u + side, 7.6, math.sin(math.radians(lean)) * -4.4, (0.2, 9, 0.2), PAPER, orient=(lean, 0, 0))
        put("Seat", u, 3.2, math.sin(math.radians(lean)) * -8.8, (3.4, 0.9, 1.8), PINK, orient=(lean, 0, 0))
    x, z = P.spot(8, 48, 138)
    put = group(P, f, x, z, rng.uniform(0, 360), 1.3)  # globo
    put("Base", 0, 0.8, 0, (1.6, 7, 7), DESK, "Wood", shape="Cylinder", orient=(0, 0, 90), solid=True)
    put("Stem", 0, 2.4, 0, (2.4, 1.4, 1.4), (0.96, 0.76, 0.28), "Metal", shape="Cylinder", orient=(0, 0, 90))
    put("Globe", 0, 8, 0, (9, 9, 9), (0.3, 0.6, 0.92), shape="Ball", solid=True)
    for u, y, v, d in ((2.4, 9.6, -2.2, 4), (-2.6, 7.2, -1.8, 4.4), (0.8, 6, -3, 3.2), (-0.6, 10.8, 1.6, 4)):
        put("Land", u, y, v, (d, d, d), (0.42, 0.76, 0.4), "Grass", shape="Ball")

    f = P.folder("PaperBalls")
    for i in range(9):
        x, z = P.spot(3, 30, 142)
        d = rng.uniform(2.4, 4)
        P.part(f, f"Ball{i}", (x, GROUND_Y + d * 0.36, z), (d, d, d), PAPER, orient=(rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 90)))
        P.part(f, f"Fold{i}", (x, GROUND_Y + d * 0.36, z), (d, d, d), shade(PAPER, 0.94), orient=(rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 90)))

    pads(P, 4, 7.5, PINK, (0.28, 0.54, 0.92), "SmoothPlastic")
    outpost(P, "ORION 5a B")
    hor = P.folder("Horizon")
    for i in range(7):  # aviõezinhos de papel
        a = i * 0.9 + 0.2
        x, z, y, yaw, s = math.cos(a) * 262, math.sin(a) * 262, 70 + (i % 4) * 26, rng.uniform(0, 360), 13 + (i % 3) * 5
        put = group(P, hor, x, z, yaw, s, y)
        for side in (-1, 1):
            put(f"Wing{i}_", side * 0.5, 0.16, 0.1, (1.1, 0.05, 2.0), PAPER, orient=(0, side * 14, side * 16))
            put(f"Keel{i}_", side * 0.1, -0.3, 0.1, (0.05, 0.8, 2.1), shade(PAPER, 0.88), orient=(0, side * 3, side * -10))
    for i, (deg, y, tone) in enumerate(((200, 60, 0), (330, 74, 2), (80, 66, 1))):  # lápis-foguete
        cx, cz = 275 * math.cos(math.radians(deg)), 275 * math.sin(math.radians(deg))
        for name, u, h, d, col in (("Body", 0, 60, 14, PENCILS[tone]), ("Wood", 34, 9, 11, WOODY), ("Wood", 41, 7, 7, WOODY), ("Lead", 47, 7, 3.4, LEAD), ("Metal", -33, 6, 14.6, STEEL), ("Rubber", -40, 9, 13, PINK)):
            c, sn = math.cos(math.radians(58)), math.sin(math.radians(58))
            P.part(hor, f"Far{name}{i}_", (cx + u * c, y + 40 + u * sn, cz), (h, d, d), col, shape="Cylinder", orient=(0, 0, 58))
    return P


# ============================================================ pré-visualização
def preview(P, folder):
    from PIL import Image, ImageDraw
    W, SCALE = 900, 900 / 700
    img = Image.new("RGB", (W, W), (8, 8, 18))
    d = ImageDraw.Draw(img)

    def tp(x, z):  # vista de cima: +X à direita, -Z (fundo) para cima
        return (W / 2 + x * SCALE, W / 2 + z * SCALE)

    def circ(cx, cz, r, **kw):
        a, b = tp(cx - r, cz - r), tp(cx + r, cz + r)
        d.ellipse([a, b], **kw)

    circ(0, 0, ISLAND_R, fill=(40, 40, 52))
    circ(0, 0, HORIZON_R, outline=(90, 90, 110))
    for _, pts, r in layout.reserved_shapes(P.pid):
        for x, z in pts:
            circ(x, z, r, fill=(60, 70, 60))
        if len(pts) == 2:
            d.line([tp(*pts[0]), tp(*pts[1])], fill=(60, 70, 60), width=int(2 * r * SCALE))
    for name, pos, size, orient, solid, color, shape in sorted(P.records, key=lambda r: r[1][1] + r[2][1] / 2):
        poly = [tp(x, z) for x, z in footprint(pos, size, orient, shape)]
        col = tuple(int(c * 255) for c in color)
        if len(poly) >= 3:
            d.polygon(poly, fill=col, outline=(255, 255, 255) if solid else None)
    d.text((10, 10), f"{P.pid}: {len(P.records)} peças (contorno branco = colisão; verde = áreas reservadas)",
           fill=(230, 230, 230))
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, f"planet-{P.pid.lower()}-top.png")
    img.save(path)
    return path


def aim(P, x, z, share=0.4):
    """Giro para a frente (-Z local) olhar para quem vem do pouso."""
    pad = layout.LAYOUT[P.pid]["pad"]
    return math.degrees(math.atan2(-(pad[0] * share - x), -(pad[1] * share - z)))


def sprite(put, name, rows, cell, y0, v, depth, colors, material="SmoothPlastic", u0=0):
    """Desenho de pixels em pé: uma peça por sequência da mesma cor."""
    for r, line in enumerate(rows):
        start = 0
        for c in range(1, len(line) + 1):
            if c == len(line) or line[c] != line[start]:
                if line[start] in colors:
                    put(name, u0 - ((start + c) / 2 - len(line) / 2) * cell, y0 + (len(rows) - r - 0.5) * cell, v,
                        ((c - start) * cell, cell * 1.02, depth), colors[line[start]], material)
                start = c


def build_pixelonia():
    """Planeta-fliperama: árvores de cubo, gabinetes gigantes, fichas, piso de dança e uma máquina que funciona."""
    P = Planet("Pixelonia", 19200, 19212)
    rng = P.rng
    SHELL, LIME, RED, GOLD, CYAN = (0.2, 0.22, 0.28), (0.55, 0.88, 0.23), (0.9, 0.24, 0.24), (1, 0.78, 0.2), (0.22, 0.78, 0.91)
    WHITE, BARK, DARK, PURPLE = (0.98, 0.97, 0.93), (0.5, 0.32, 0.2), (0.1, 0.11, 0.15), (0.48, 0.31, 0.88)
    TONES = [RED, GOLD, CYAN, PURPLE, LIME]
    statues(P, "ChefaoFinal", ["Controlagarto", "Joystinha", "Cartuchorro", "Miaupixel"], SHELL, LIME, (222, 318))

    # --- a máquina de verdade: o cliente (FunWorlds) põe o jogo na peça Screen
    f = P.folder("ArcadeMachine")
    x, z = P.spot(8, 40, 112, angles=(20, 160))
    yaw = aim(P, x, z, 0.9)
    put = group(P, f, x, z, yaw, 1.35)
    put("Base", 0, 0.4, 0.4, (6.6, 0.8, 6), SHELL, solid=True)
    put("Body", 0, 5.4, 1, (5.6, 9.4, 3.6), RED, solid=True)
    for u in (-3, 3):
        put("Side", u, 6, 0.6, (0.5, 11, 5), GOLD, solid=True)
    screen = P.part(f, "Screen", (0, 0, 0), (1, 1, 1), DARK)
    wx, wz = to_world(x, z, yaw, 0, -1.05 * 1.35)
    screen["$properties"].update({"Position": [round(wx + P.ox, 3), round(GROUND_Y + 7.3 * 1.35, 3), round(wz, 3)], "Size": [6.6, 5, 0.3], "Orientation": [0, round(yaw, 3), 0]})
    P.records[-1] = ("Screen", (wx, GROUND_Y + 7.3 * 1.35, wz), (6.6, 5, 0.3), (0, yaw, 0), False, DARK, None)
    put("Bezel", 0, 7.3, -0.9, (5.4, 4.4, 0.2), DARK)
    put("Marquee", 0, 10.9, -0.6, (5.6, 1.7, 2.2), LIME)
    put("Desk", 0, 4.2, -1.9, (5.6, 0.7, 2.8), SHELL, orient=(-10, 0, 0), solid=True)
    put("Stick", 1.5, 4.7, -2.3, (0.3, 0.9, 0.3), WHITE, "Metal")
    put("Knob", 1.5, 5.2, -2.3, (0.9, 0.9, 0.9), RED, shape="Ball")
    for k, tone in enumerate((CYAN, GOLD, LIME)):
        put("Button", 0.1 - k * 0.9, 4.75, -2 + (k % 2) * 0.4, (0.3, 0.7, 0.7), tone, orient=(0, 0, 90), shape="Cylinder")
    put("CoinDoor", 0, 2, -0.9, (2.2, 1.8, 0.2), DARK, "Metal")
    put("CoinSlot", 0, 2.3, -1.05, (0.16, 0.7, 0.1), GOLD, "Neon")

    # --- gabinetes gigantes com cenas de pixel
    f = P.folder("GiantCabinets")
    scenes = [("........", "..YY....", "..YY..R.", "........", "GGGG.GGG"), ("..C..C..", "..CCCC..", "..WCCW..", "C.CCCC..", ".CCCCC.."),
              ("RR.....R", "RR..Y..R", "....Y...", "R.......", "R..WWW..")]
    keys = {"Y": GOLD, "R": RED, "G": LIME, "C": CYAN, "W": WHITE}
    for i in range(3):
        x, z = P.spot(13, 62, 138)
        put = group(P, f, x, z, aim(P, x, z), 2.2 + 0.25 * i)
        tone = TONES[(i * 2 + 2) % 5]
        put(f"Body{i}", 0, 5.4, 1, (5.6, 10.8, 3.6), tone, solid=True)
        for u in (-3, 3):
            put(f"Side{i}_", u, 6, 0.6, (0.5, 12, 5), SHELL)
        put(f"Glass{i}", 0, 7.5, -0.86, (5.2, 4.2, 0.1), DARK)
        sprite(put, f"Pixel{i}_", scenes[i], 0.6, 6, -0.98, 0.16, keys, "Neon")
        put(f"Marquee{i}", 0, 11, -0.7, (5.6, 1.4, 1.8), GOLD if i != 1 else LIME)
        put(f"Desk{i}", 0, 4.2, -1.7, (5.6, 0.6, 2.4), SHELL, orient=(-10, 0, 0))
        put(f"Knob{i}", 1.4, 5.4, -1.8, (0.9, 0.9, 0.9), RED, shape="Ball")
        put(f"Door{i}", 0, 1.9, -0.86, (2, 1.8, 0.1), DARK)

    f = P.folder("PixelTrees")
    for i in range(12):
        x, z = P.spot(5, 34, 142)
        s, tone = rng.uniform(0.85, 1.35), shade(LIME, rng.uniform(0.62, 0.86))
        put = group(P, f, x, z, rng.choice((0, 90)), s)
        put(f"Trunk{i}", 0, 3, 0, (2, 6, 2), BARK, "Wood", solid=True)
        put(f"Leaf{i}_", 0, 7.5, 0, (8, 3, 8), tone)
        put(f"Leaf{i}_", 0, 10.5, 0, (6, 3, 6), shade(tone, 1.1))
        put(f"Leaf{i}_", 0, 13, 0, (3, 2, 3), shade(tone, 1.2))
        if i % 2 == 0:
            for u, v in ((3.6, 4), (-3, -4.1)):
                put(f"Fruit{i}_", u, 7.4, v, (1.2, 1.2, 1.2), RED if i % 4 else GOLD)

    f = P.folder("DanceFloor")  # o cliente acende o ladrilho pisado
    x, z = P.spot(16, 44, 132)
    yaw = aim(P, x, z)
    put = group(P, f, x, z, yaw, 1)
    put("Frame", 0, 0.2, 0, (23, 0.36, 23), DARK, solid=True)
    for i in range(5):
        for j in range(5):
            put(f"Tile{i}{j}", (i - 2) * 4.4, 0.42, (j - 2) * 4.4, (4.1, 0.24, 4.1), shade(TONES[(i + j * 2) % 5], 0.55))

    f = P.folder("ArcadeJunk")
    for i in range(3):  # joysticks gigantes
        x, z = P.spot(8, 44, 140)
        put = group(P, f, x, z, rng.uniform(0, 360), rng.uniform(1.1, 1.5))
        tilt = rng.uniform(-16, 16)
        put(f"JoyBase{i}", 0, 1.4, 0, (8, 2.8, 8), SHELL, solid=True)
        put(f"JoyBoot{i}", 0, 3, 0, (1, 4, 4), DARK, "Rubber", orient=(0, 0, 90), shape="Cylinder")
        put(f"JoyStick{i}", -math.sin(math.radians(tilt)) * 4, 6.4, 0, (1, 7, 1), WHITE, "Metal", orient=(0, 0, tilt))
        put(f"JoyBall{i}", -math.sin(math.radians(tilt)) * 7.8, 10.6, 0, (3.8, 3.8, 3.8), TONES[i], shape="Ball", solid=True)
        put(f"JoyButton{i}", 2.6, 2.9, -2.6, (0.6, 1.8, 1.8), TONES[i + 1], orient=(0, 0, 90), shape="Cylinder")
    for i in range(4):  # cartuchos fincados no chão
        x, z = P.spot(7, 44, 142)
        tone = TONES[(i + 1) % 5]
        put = group(P, f, x, z, aim(P, x, z) + rng.uniform(-30, 30), rng.uniform(1.2, 1.6))
        lean = rng.uniform(-8, 8)
        put(f"Cart{i}", 0, 4.4, 0, (8, 9, 1.8), shade(tone, 0.8), orient=(0, 0, lean), solid=True)
        put(f"CartLabel{i}", 0, 5, -0.95, (6, 5, 0.1), WHITE, orient=(0, 0, lean))
        put(f"CartArt{i}", 0, 5, -1.03, (2.6, 2.6, 0.1), tone, orient=(0, 0, lean + 45))
        put(f"CartGrip{i}", 0, 8.2, -0.95, (6, 0.4, 0.2), DARK, orient=(0, 0, lean))
    for i in range(7):  # fichas do tamanho de mesas
        x, z = P.spot(4, 32, 140)
        d, flat = rng.uniform(4, 6), i % 3 == 0
        orient = (0, rng.uniform(0, 90), 90) if flat else (0, rng.uniform(0, 180), 0)
        y = GROUND_Y + (0.35 if flat else d * 0.44)
        P.part(f, f"Token{i}", (x, y, z), (0.7, d, d), GOLD, "Metal", shape="Cylinder", orient=orient, solid=True)
        P.part(f, f"TokenRing{i}", (x, y, z), (0.78, d * 0.72, d * 0.72), shade(GOLD, 0.8), "Metal", shape="Cylinder", orient=orient)
        P.part(f, f"TokenCore{i}", (x, y, z), (0.84, d * 0.3, d * 0.3), GOLD, "Metal", orient=orient)

    pads(P, 4, 7.5, CYAN, WHITE, "SmoothPlastic")
    outpost(P, "ORION 1UP")
    hor = P.folder("Horizon")
    heart = (".RR.RR.", "RWRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R...")
    # O Miaupixel e uma ficha: desenhos próprios, sem bichos de outros jogos.
    cat = ("O.......O", "OO.....OO", "OOBOBOBOO", "OWKOOOWKO", "OWKOOOWKO", "OOOOPOOOO", ".OOWWWOO.", "..OOOOO..")
    token = ("..YYY..", ".YOOOY.", "YOYYOOY", "YOYOOOY", "YOYYOOY", ".YOOOY.", "..YYY..")
    for i, (deg, y, cell, art, colors) in enumerate(((250, 74, 9, heart, {"R": RED, "W": WHITE}), (320, 92, 7, cat, {"O": (0.95, 0.63, 0.24), "B": (0.77, 0.43, 0.12), "W": WHITE, "K": DARK, "P": (0.96, 0.49, 0.56)}),
                                                     (190, 96, 7, token, {"Y": GOLD, "O": (0.91, 0.6, 0.11)}))):
        x, z = 268 * math.cos(math.radians(deg)), 268 * math.sin(math.radians(deg))
        put = group(P, hor, x, z, math.degrees(math.atan2(x, z)), 1, y)
        sprite(put, f"Sprite{i}_", art, cell, 0, 0, cell, colors)
    for i in range(6):  # nuvens de bloco
        a = math.radians(i * 60 + rng.uniform(-14, 14))
        x, z, y, s = math.cos(a) * 270, math.sin(a) * 270, rng.uniform(64, 120), rng.uniform(9, 13)
        put = group(P, hor, x, z, math.degrees(math.atan2(x, z)), s, y)
        put(f"Cloud{i}_", 0, 0, 0, (5, 1, 1.4), WHITE)
        put(f"Cloud{i}_", 0.5, 1, 0, (3, 1, 1.4), WHITE)
    return P


def build_pijamia():
    """Planeta-pijama: camas que pulam, pilhas de travesseiro, abajures-poste e um móbile de berço."""
    P = Planet("Pijamia", 21600, 21618)
    rng = P.rng
    CREAM, NIGHT, BLUSH, LILAC, MOON = (0.99, 0.96, 0.9), (0.36, 0.32, 0.6), (0.95, 0.61, 0.72), (0.78, 0.74, 0.96), (1, 0.87, 0.52)
    MINT, SKY, WOODY, BROWN = (0.62, 0.86, 0.76), (0.56, 0.7, 0.96), (0.78, 0.58, 0.4), (0.62, 0.42, 0.3)
    SOFT = [BLUSH, SKY, MINT, MOON, LILAC]
    statues(P, "MonstroCama", ["Contovelha", "Pantufoca", "Abajuruja", "Bocejacare"], CREAM, NIGHT, (165, 255))

    pads_folder = P.folder("BouncePads")  # os colchões são pula-pulas
    f = P.folder("Beds")
    for i in range(4):
        x, z = P.spot(12, 44, 134)
        yaw, s = rng.uniform(0, 360), 1.5
        put, spring = group(P, f, x, z, yaw, s), group(P, pads_folder, x, z, yaw, s)
        tone = SOFT[i]
        spring(f"Pad{i}", 0, 1.9, 0, (8, 1.6, 12), CREAM, "Fabric", solid=True)
        put(f"Frame{i}", 0, 0.8, 0, (8.6, 0.8, 12.6), WOODY, "Wood")
        put(f"Quilt{i}", 0, 2.76, -1.8, (8.4, 0.2, 8.6), tone, "Fabric")
        put(f"Fold{i}", 0, 2.9, 2.5, (8.4, 0.24, 1.4), CREAM, "Fabric")
        for k in range(3):  # remendos da colcha
            put(f"Patch{i}_", (-2.5, 0.4, 2.4)[k], 2.88, (-4, -1.2, -3.4)[k], (2, 0.08, 2), SOFT[(i + k + 1) % 5], "Fabric", orient=(0, 45 * (k == 1), 0))
        for u in (-2, 2):
            put(f"Pillow{i}_", u, 3.2, 4.6, (3.2, 0.9, 2), CREAM if u > 0 else tone, "Fabric", orient=(14, u * 3, 0))
        put(f"Head{i}", 0, 3.6, 6.3, (9, 5.4, 0.7), WOODY, "Wood", solid=True)
        for u in (-4.5, 4.5):
            put(f"Post{i}_", u, 3.4, 6.3, (0.9, 6.8, 0.9), shade(WOODY, 0.86), "Wood")
            put(f"Foot{i}_", u, 1.6, -6.3, (0.9, 3.2, 0.9), shade(WOODY, 0.86), "Wood")

    f = P.folder("PillowPiles")
    for i in range(6):
        x, z = P.spot(7, 40, 140)
        y = GROUND_Y
        for k in range(3 + i % 2):
            h, w = 2.4 - k * 0.2, 9 - k * 1.1
            yaw = i * 50 + k * 31 + rng.uniform(-10, 10)
            P.part(f, f"Pillow{i}_", (x, y + h / 2, z), (w, h, w * 0.7), SOFT[(i + k * 2) % 5], "Fabric", solid=k < 2, orient=(rng.uniform(-4, 4), yaw, rng.uniform(-4, 4)))
            P.part(f, f"Seam{i}_", (x, y + h / 2, z), (w + 0.7, 0.4, w * 0.7 + 0.7), CREAM, "Fabric", orient=(0, yaw, 0))
            y += h * 0.94

    f = P.folder("BedLamps")
    for i in range(6):
        x, z = P.spot(5, 38, 140)
        put, tone = group(P, f, x, z, rng.uniform(0, 360), rng.uniform(1.2, 1.6)), SOFT[(i * 2) % 5]
        put(f"Foot{i}", 0, 0.4, 0, (0.8, 4.4, 4.4), NIGHT, orient=(0, 0, 90), shape="Cylinder", solid=True)
        put(f"Pole{i}", 0, 5, 0, (9, 0.7, 0.7), WOODY, "Wood", orient=(0, 0, 90), shape="Cylinder", solid=True)
        for k, d in enumerate((7, 6, 5, 4)):
            put(f"Shade{i}_", 0, 9.4 + k * 1.1, 0, (1.15, d, d), shade(tone, 1 - k * 0.03), "Fabric", orient=(0, 0, 90), shape="Cylinder")
        put(f"Bulb{i}", 0, 8.7, 0, (2, 2, 2), (1, 0.92, 0.68), "Neon", shape="Ball", light=(MOON, 26, 0.9) if i < 4 else None)
        put(f"Chain{i}", 2, 7.2, 0, (0.14, 3, 0.14), CREAM)
        put(f"Bead{i}", 2, 5.6, 0, (0.6, 0.6, 0.6), CREAM, shape="Ball")

    # --- móbile de berço do tamanho de uma torre
    f = P.folder("CribMobile")
    x, z = P.spot(17, 66, 130)
    put = group(P, f, x, z, aim(P, x, z), 1.5)
    put("Pole", 0, 13, 5, (1, 26, 1), CREAM, "Wood", solid=True)
    put("Foot", 0, 0.5, 5, (5, 1, 5), WOODY, "Wood", solid=True)
    put("Arm", 0, 25.4, 1.4, (0.9, 0.9, 8), CREAM, "Wood")
    for turn in (0, 60, 120):
        put("Bar", 0, 23.6, -2, (18, 0.5, 0.5), WOODY, "Wood", orient=(0, turn, 0))
    put("Hub", 0, 24.4, -2, (1.8, 1.8, 1.8), BLUSH, shape="Ball")
    for k in range(6):
        a = math.radians(60 * k)
        u, v, drop = math.cos(a) * 8.6, -2 + math.sin(a) * 8.6, 5 + (k % 3) * 1.8
        put("Thread", u, 23.6 - drop / 2, v, (0.12, drop, 0.12), CREAM)
        if k % 3 == 0:  # estrela
            for turn in (0, 45):
                put("Star", u, 23 - drop, v, (2.4, 2.4, 0.7), MOON, orient=(0, 0, turn))
        elif k % 3 == 1:  # nuvem
            for du, d in ((-1.1, 1.9), (0, 2.5), (1.1, 1.9)):
                put("Cloud", u + du, 23 - drop, v, (d, d, d), CREAM, shape="Ball")
        else:  # planetinha
            put("Orb", u, 23 - drop, v, (2.8, 2.8, 2.8), SOFT[k % 5], shape="Ball")
            put("Ring", u, 23 - drop, v, (0.2, 4.4, 4.4), MOON, orient=(0, 20, 70), shape="Cylinder")

    f = P.folder("Nursery")
    for i in range(2):  # despertador: sempre faltam cinco minutos
        x, z = P.spot(9, 50, 138)
        put, tone = group(P, f, x, z, aim(P, x, z), 1.5), (BLUSH, SKY)[i]
        put(f"Clock{i}", 0, 6, 0, (3, 9, 9), tone, orient=(0, 90, 0), shape="Cylinder", solid=True)
        put(f"Face{i}", 0, 6, 0, (3.2, 7.4, 7.4), CREAM, orient=(0, 90, 0), shape="Cylinder")
        for a, h in ((60, 2.2), (-30, 3)):
            r = math.radians(a)
            put(f"Hand{i}_", math.sin(r) * h / 2, 6 + math.cos(r) * h / 2, -1.7, (0.4, h, 0.2), NIGHT, orient=(0, 0, -a))
        for u in (-2.8, 2.8):
            put(f"Bell{i}_", u, 11, 0, (3, 3, 3), MOON, "Metal", shape="Ball")
            put(f"Leg{i}_", u, 1.2, 0, (0.8, 3.2, 0.8), NIGHT, orient=(0, 0, u * 7))
    for i in range(4):  # pantufas perdidas
        x, z = P.spot(6, 38, 142)
        put, tone = group(P, f, x, z, rng.uniform(0, 360), 1.3), SOFT[i]
        put(f"Sole{i}", 0, 0.5, 0, (4, 1, 9), CREAM, "Fabric", solid=True)
        put(f"Upper{i}", 0, 1.9, -2.2, (4.2, 2.4, 4.8), tone, "Fabric", solid=True)
        put(f"Fluff{i}", 0, 2.9, 0.3, (4.6, 1, 1.2), CREAM, "Fabric")
        put(f"Pom{i}", 0, 3.6, -2.4, (1.8, 1.8, 1.8), CREAM, "Fabric", shape="Ball")
    strokes = {"Z": [((-1, 1.2), (1, 1.2)), ((1, 1.2), (-1, -1.2)), ((-1, -1.2), (1, -1.2))]}
    for i in range(5):  # cubos de letrinha: Z Z Z Z Z
        x, z = P.spot(4.5, 36, 142)
        s = rng.uniform(1, 1.35)
        put = group(P, f, x, z, rng.uniform(0, 360), s)
        put(f"Cube{i}", 0, 2.5, 0, (5, 5, 5), CREAM, "Wood", solid=True)
        put(f"CubePanel{i}", 0, 2.5, 0, (4, 4, 5.1), SOFT[i], "Wood")
        put(f"CubePanel{i}", 0, 2.5, 0, (5.1, 4, 4), SOFT[(i + 1) % 5], "Wood")
        for side in (-1, 1):
            for a, b in strokes["Z"]:
                put(f"Letter{i}_", (a[0] + b[0]) / 2, 2.5 + (a[1] + b[1]) / 2, side * 2.58, (math.dist(a, b) + 0.4, 0.5, 0.1), CREAM,
                    orient=(0, 0, -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) * (1 if side < 0 else 1)))
    x, z = P.spot(9, 50, 138)  # leite com biscoito
    put = group(P, f, x, z, rng.uniform(0, 360), 1.5)
    put("Plate", 0, 0.3, 0, (0.5, 10, 10), SKY, orient=(0, 0, 90), shape="Cylinder", solid=True)
    put("Glass", -2.2, 3.4, 0, (5.8, 4, 4), CREAM, "Glass", orient=(0, 0, 90), shape="Cylinder", solid=True, transparency=0.35)
    put("Milk", -2.2, 2.9, 0, (4.8, 3.7, 3.7), (1, 1, 1), orient=(0, 0, 90), shape="Cylinder")
    put("Cookie", 2.4, 1.1, 0.6, (1, 4.6, 4.6), (0.82, 0.6, 0.36), "Sandstone", orient=(0, 0, 90), shape="Cylinder", solid=True)
    put("Cookie", 2.9, 1.9, -0.4, (1, 4.4, 4.4), (0.78, 0.56, 0.33), "Sandstone", orient=(0, 0, 80), shape="Cylinder")
    for u, v in ((1.8, -1.2), (3.6, 0.4), (2.6, 1.0), (3.4, -1.6)):
        put("Chip", u, 2.5 + (3 - u) * 0.12, v, (0.7, 0.5, 0.7), BROWN, "Slate")

    outpost(P, "ORION ZZZ")
    hor = P.folder("Horizon")
    for i, (deg, y, d, tone) in enumerate(((225, 92, 56, MOON), (300, 74, 38, BLUSH), (120, 84, 44, SKY))):  # luas de touca, dormindo
        r = math.radians(deg)
        x, z = math.cos(r) * 276, math.sin(r) * 276
        put = group(P, hor, x, z, math.degrees(math.atan2(x, z)), d, y)
        put(f"Sleeper{i}", 0, 0, 0, (1, 1, 1), tone, shape="Ball")
        for u in (-0.2, 0.2):  # olhos fechados
            for a in (-40, 0, 40):
                put(f"Lid{i}_", u + 0.075 * math.sin(math.radians(a)), 0.06 - 0.05 * math.cos(math.radians(a)), -0.47, (0.07, 0.03, 0.05), NIGHT, orient=(0, 0, a))
        for k in range(4):
            put(f"Cap{i}_", 0.05 * k * k * 0.5, 0.42 + 0.14 * k, 0, (0.15, 0.72 - 0.17 * k, 0.72 - 0.17 * k), NIGHT if i != 0 else BLUSH, "Fabric", orient=(0, 0, 90 - 9 * k), shape="Cylinder")
        put(f"CapPom{i}", 0.36, 0.92, 0, (0.18, 0.18, 0.18), CREAM, shape="Ball")
    for i in range(6):
        a = math.radians(i * 60 + 20 + rng.uniform(-12, 12))
        x, z, y, s = math.cos(a) * 272, math.sin(a) * 272, rng.uniform(56, 118), rng.uniform(16, 24)
        put = group(P, hor, x, z, math.degrees(math.atan2(x, z)), s, y)
        for u, d in ((-1.1, 1.2), (0, 1.8), (1.2, 1.3)):
            put(f"Cloud{i}_", u, d * 0.12, 0, (d, d, d), CREAM, shape="Ball")
    return P


def build_festolandia():
    """Planeta-festa: bolo gigante de assoprar, balões que estouram, presentes, chapéus e bandeirinhas."""
    P = Planet("Festolandia", 24000, 24026)
    rng = P.rng
    RED, GOLD, TEAL, PINK, WHITE = (0.94, 0.27, 0.24), (1, 0.76, 0.2), (0.21, 0.72, 0.68), (1, 0.5, 0.72), (0.99, 0.97, 0.93)
    CHOCO, SPONGE, BLUE = (0.42, 0.24, 0.16), (0.98, 0.84, 0.62), (0.32, 0.52, 0.94)
    PARTY = [RED, GOLD, TEAL, PINK, BLUE]
    statues(P, "Bolossal", ["Bexigau", "Cornetucano", "Presentatu", "Pinhacornio"], WHITE, RED, (205, 295))
    cyl = dict(orient=(0, 0, 90), shape="Cylinder")

    # --- o bolo: o cliente (FunWorlds) apaga as chamas Flame<n> e solta fogos
    f = P.folder("BirthdayCake")
    x, z = P.spot(20, 50, 126)
    put = group(P, f, x, z, aim(P, x, z), 1.5)
    put("Dish", 0, 0.4, 0, (0.8, 25, 25), WHITE, solid=True, **cyl)
    y = 0.8
    for k, (d, h, tone) in enumerate(((21, 6, PINK), (15, 5, SPONGE), (9.4, 4.4, TEAL))):
        put(f"Tier{k}", 0, y + h / 2, 0, (h, d, d), tone, solid=True, **cyl)
        put(f"Cream{k}", 0, y + h, 0, (1, d + 0.7, d + 0.7), WHITE, **cyl)
        put(f"Filling{k}", 0, y + h * 0.42, 0, (0.7, d + 0.2, d + 0.2), CHOCO, **cyl)
        for i in range(12 - k * 2):  # chantili na borda de baixo e cobertura escorrendo
            a = 2 * math.pi * i / (12 - k * 2)
            put(f"Whip{k}_", math.cos(a) * d / 2, y + 0.6, math.sin(a) * d / 2, (1.9, 1.9, 1.9), WHITE, shape="Ball")
            if i % 2 == 0:
                drop = 1.2 + (i * 7 % 5) * 0.35
                put(f"Drip{k}_", math.cos(a + 0.2) * (d / 2 + 0.05), y + h - drop / 2, math.sin(a + 0.2) * (d / 2 + 0.05), (1.3, drop, 1.3), WHITE)
        y += h
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        u, v = math.cos(a) * 2.9, math.sin(a) * 2.9
        put(f"Candle{k}", u, y + 2, v, (3.4, 0.8, 0.8), PARTY[k], **cyl)
        put(f"CandleBand{k}", u, y + 2.2, v, (0.5, 0.86, 0.86), WHITE, **cyl)
        put(f"Flame{k}", u, y + 4.4, v, (1, 1.5, 1), (1, 0.72, 0.25), "Neon", orient=(0, 45, 0), light=(GOLD, 24, 0.8) if k == 0 else None)
    put("Plaque", 0, 2.4, -13.6, (7, 3.4, 0.6), CHOCO, orient=(-14, 0, 0), solid=True)
    for k in range(3):
        put("PlaqueLine", 0, 3.2 - k * 0.8, -13.98 - (k - 1) * -0.2, (5.4 - k * 1.2, 0.32, 0.12), WHITE, orient=(-14, 0, 0))

    f = P.folder("PopBalloons")  # o cliente estoura o balão encostado
    for i in range(14):
        x, z = P.spot(3, 26, 140, margin=1)
        d, y = rng.uniform(3.6, 4.8), GROUND_Y + rng.uniform(4.4, 5.4)
        P.part(f, f"Balloon{i}", (x, y, z), (d, d, d), PARTY[i % 5], shape="Ball")
        P.part(f, f"String{i}", (x, (y - d / 2 + GROUND_Y) / 2, z), (0.14, y - d / 2 - GROUND_Y, 0.14), WHITE)

    f = P.folder("Gifts")
    for i in range(7):
        x, z = P.spot(6.5, 38, 140)
        s, tone, tie = rng.uniform(0.9, 1.5), PARTY[i % 5], PARTY[(i + 2) % 5] if i % 2 else WHITE
        put = group(P, f, x, z, rng.uniform(0, 360), s)
        put(f"Box{i}", 0, 3, 0, (7, 6, 7), tone, solid=True)
        put(f"Lid{i}", 0, 6.4, 0, (7.6, 1.2, 7.6), shade(tone, 0.9), solid=True)
        put(f"Tie{i}_", 0, 3.6, 0, (1.2, 7, 7.7), tie)
        put(f"Tie{i}_", 0, 3.6, 0, (7.7, 7, 1.2), tie)
        for side in (-1, 1):
            put(f"Bow{i}_", side * 1.3, 7.8, 0, (2.4, 1.3, 1.1), tie, orient=(0, 0, side * 24))

    f = P.folder("PartyHats")
    for i in range(6):
        x, z = P.spot(5, 36, 142)
        put, a, b = group(P, f, x, z, 0, rng.uniform(1, 1.6)), PARTY[i % 5], WHITE if i % 2 else PARTY[(i + 1) % 5]
        for k in range(5):
            d = 6.4 - k * 1.25
            put(f"Hat{i}_", 0, 1 + k * 2, 0, (2.05, d, d), (a, b)[k % 2], solid=k < 2, **cyl)
        put(f"Pompom{i}", 0, 10.8, 0, (2, 2, 2), WHITE, "Fabric", shape="Ball")

    f = P.folder("Bunting")  # varais de bandeirinha
    for i in range(3):
        x, z = P.spot(15, 46, 136)
        put = group(P, f, x, z, rng.uniform(0, 360), 1.2)
        for u in (-11, 11):
            put(f"Pole{i}_", u, 6.5, 0, (0.8, 13, 0.8), WHITE, solid=True)
            put(f"PoleTop{i}_", u, 13.4, 0, (1.6, 1.6, 1.6), PARTY[i], shape="Ball")
        for k in range(8):
            t = (k + 0.5) / 8
            put(f"Flag{i}_", -11 + 22 * t, 12 - 3 * math.sin(math.pi * t), 0, (1.9, 1.9, 0.16), PARTY[(i + k) % 5], orient=(0, 0, 45))

    f = P.folder("SweetTable")
    for i in range(2):
        x, z = P.spot(9, 44, 138)
        put = group(P, f, x, z, rng.uniform(0, 360), 1.3)
        put(f"Table{i}", 0, 2.4, 0, (12, 4.8, 7), PARTY[2 * i], "Fabric", solid=True)
        put(f"Cloth{i}", 0, 4.9, 0, (12.6, 0.3, 7.6), WHITE, "Fabric")
        for k in range(6):  # brigadeiros na forminha
            u, v = (k % 3 - 1) * 3.4, (k // 3 - 0.5) * 3
            put(f"Cup{i}_", u, 5.4, v, (0.9, 2.4, 2.4), PARTY[(k + i) % 5], **cyl)
            put(f"Truffle{i}_", u, 6.4, v, (2.2, 2.2, 2.2), CHOCO, "Slate", shape="Ball")

    f = P.folder("Confetti")
    for i in range(34):
        x, z = P.spot(1, 24, 148, margin=0.5, spacing=False)
        P.part(f, f"Bit{i}", (x, GROUND_Y + 0.06, z), (1.8, 0.05, 0.8), PARTY[i % 5], orient=(0, rng.uniform(0, 180), 0))

    pads(P, 4, 7.5, GOLD, RED, "SmoothPlastic")
    outpost(P, "ORION FESTA")
    hor = P.folder("Horizon")
    for i in range(9):  # balões que escaparam
        a = math.radians(i * 40 + rng.uniform(-10, 10))
        x, z, y, d = math.cos(a) * 270, math.sin(a) * 270, rng.uniform(60, 128), rng.uniform(26, 40)
        P.part(hor, f"Loose{i}", (x, y, z), (d, d, d), PARTY[i % 5], shape="Ball")
        P.part(hor, f"LooseKnot{i}", (x, y - d * 0.52, z), (d * 0.14, d * 0.12, d * 0.14), shade(PARTY[i % 5], 0.8), orient=(0, 45, 0))
        P.part(hor, f"LooseString{i}", (x, y - d * 1.1, z), (d * 0.02, d * 1.1, d * 0.02), WHITE, orient=(4, 0, 5))
    return P


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="pasta para gravar vistas de cima (PNG)")
    args = ap.parse_args()
    failed = False
    for build in (build_vulkar, build_cryon, build_nebulon, build_lanchonia, build_banhonia, build_recreio,
                  build_pixelonia, build_pijamia, build_festolandia, build_brainrot):
        P = build()
        errors = P.validate()
        solid = sum(1 for r in P.records if r[4])
        print(f"{P.pid}: {len(P.records)} peças ({solid} com colisão, {P.lights} luzes)", end="")
        if errors:
            failed = True
            print(" — FALHOU:")
            for e in errors:
                print("   ", e)
            continue
        print(" — áreas reservadas livres")
        print("   ", os.path.relpath(P.write(), ROOT))
        if args.preview:
            print("   ", preview(P, args.preview))
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
