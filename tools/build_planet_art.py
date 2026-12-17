#!/usr/bin/env python3
"""Gera o cenário decorativo dos planetas Vulkar, Cryon e Nebulon.

Saída: src/world/planet-<id>-art.project.json (um Model por planeta, montado pelo
agente de mundo como filho "Art" de Workspace.Planets.<Id>).

- Coordenadas ABSOLUTAS: origem do planeta (X = 2400, 4800, 7200; Z = 0) + posição
  relativa. Chão com topo em y = 0,5, ilha de raio 160 (docs/EXPANSAO-PLANETAS.md).
- Determinístico: cada planeta usa um random.Random com semente fixa.
- Checagem automática: o script falha (código 1) se alguma peça ocupar as áreas
  reservadas do contrato, se uma peça com colisão passar do raio 165, se o
  orçamento de 350 peças por planeta for estourado ou se algum nome se repetir.
- Opcional: --preview <pasta> grava uma vista de cima (PNG, requer Pillow).

Uso (na raiz do projeto): python3 tools/build_planet_art.py [--preview /tmp/pasta]
Só cores e materiais nativos; nenhum asset externo.
"""
import argparse, json, math, os, random, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
WORLD = os.path.join(ROOT, "src", "world")
GROUND_Y = 0.5
ISLAND_R = 160
HORIZON_R = 165
PART_BUDGET = 350
PATH_HALF = 6  # caminhos de 12 studs

# ------------------------------------------------------------ áreas reservadas (relativas)
RES_RECT = (-45, 45, -95, -25)  # mina: x, z
RES_CIRCLES = [((0, 80), 26), ((60, 40), 18), ((-60, 40), 18)]
RES_PATHS = [((0, 70), (0, -25)), ((0, 70), (60, 40)), ((0, 70), (-60, 40))]


def seg_point_dist(p, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    L = dx * dx + dz * dz
    t = 0 if L == 0 else max(0, min(1, ((p[0] - ax) * dx + (p[1] - az) * dz) / L))
    return math.hypot(p[0] - (ax + t * dx), p[1] - (az + t * dz))


def clearance(x, z):
    """Distância de um ponto (relativo) até a área reservada mais próxima (<0 = dentro)."""
    x0, x1, z0, z1 = RES_RECT
    dx, dz = max(x0 - x, 0, x - x1), max(z0 - z, 0, z - z1)
    if dx == 0 and dz == 0:
        d = -min(x - x0, x1 - x, z - z0, z1 - z)
    else:
        d = math.hypot(dx, dz)
    for (cx, cz), r in RES_CIRCLES:
        d = min(d, math.hypot(x - cx, z - cz) - r)
    for a, b in RES_PATHS:
        d = min(d, seg_point_dist((x, z), a, b) - PATH_HALF)
    return d


# ------------------------------------------------------------ geometria do footprint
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


RES_SHAPES = (
    [("mina", [(RES_RECT[0], RES_RECT[2]), (RES_RECT[1], RES_RECT[2]), (RES_RECT[1], RES_RECT[3]), (RES_RECT[0], RES_RECT[3])], 0)]
    + [(f"círculo {c}", [c], r) for c, r in RES_CIRCLES]
    + [(f"caminho {a}->{b}", [a, b], PATH_HALF) for a, b in RES_PATHS]
)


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
            for label, shape, r in RES_SHAPES:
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


# ============================================================ VULKAR
def build_vulkar():
    P = Planet("Vulkar", 2400, 2401)
    rng = P.rng
    BASALT = (0.13, 0.11, 0.12)
    BASALT2 = (0.19, 0.15, 0.15)
    LAVA = (1.0, 0.42, 0.08)
    LAVA_HOT = (1.0, 0.72, 0.2)
    CRUST = (0.42, 0.13, 0.06)
    EMBER = [(1.0, 0.35, 0.1), (1.0, 0.55, 0.12), (0.95, 0.18, 0.12)]

    # --- marco: vulcão no fundo
    v = P.folder("Volcano")
    cx, cz = 0, -124
    P.spots.append((cx, cz, 27))
    layers = [(54, 10), (44, 12), (34, 12), (26, 10), (20, 4)]
    y = GROUND_Y
    for i, (d, h) in enumerate(layers):
        col = BASALT if i % 2 == 0 else BASALT2
        P.part(v, f"Layer{i}", (cx, y + h / 2, cz), (h, d, d), col, "Basalt", shape="Cylinder", orient=(0, 0, 90), solid=True)
        layers[i] = (d, h, y)
        y += h
    rim_top = y
    P.part(v, "CraterLava", (cx, rim_top + 0.05, cz), (0.6, 16, 16), LAVA, "Neon", shape="Cylinder",
           orient=(0, 0, 90), light=(LAVA, 40, 2))
    P.part(v, "CraterGlow", (cx, rim_top + 1.5, cz), (12, 12, 12), LAVA_HOT, "Neon", shape="Ball", transparency=0.55)
    # escorridos de lava nas paredes e nos degraus (de frente para a ilha)
    for ang in (-62, -90 + 18, -118):
        a = math.radians(ang)
        for i, (d, h, y0) in enumerate(layers[:-1]):
            r = d / 2
            nd, _, _ = layers[i + 1]
            ux, uz = math.cos(-a), math.sin(-a)  # direção para fora (z positivo = frente)
            ux, uz = math.cos(math.radians(ang + 180)), -math.sin(math.radians(ang + 180))
            ux, uz = -math.cos(a), -math.sin(a)
            # parede vertical
            P.part(v, "LavaDrip", (cx + ux * (r - 0.3), y0 + h / 2, cz + uz * (r - 0.3)), (1.0, h, 1.6), LAVA, "Neon",
                   orient=(0, math.degrees(math.atan2(-uz, ux)), 0))
            # faixa no topo do degrau
            inner = nd / 2
            mid = (r + inner) / 2
            P.part(v, "LavaStep", (cx + ux * mid, y0 + h + 0.05, cz + uz * mid), (r - inner + 0.6, 0.25, 1.6), LAVA, "Neon",
                   orient=(0, math.degrees(math.atan2(-uz, ux)), 0))
    # fumaça translúcida subindo da cratera
    sy, sx, sz = rim_top + 6, cx, cz
    for i in range(7):
        s = 10 + i * 4
        P.part(v, "Smoke", (sx, sy, sz), (s, s, s), (0.24, 0.2, 0.22), "SmoothPlastic", shape="Ball",
               transparency=0.55 + i * 0.05)
        sy += s * 0.55
        sx += rng.uniform(-2, 4)
        sz += rng.uniform(-6, -2)

    # --- rios e fendas de lava (planos, sem colisão)
    rivers = P.folder("LavaRivers")
    paths = [
        [(148, -42), (122, -30), (104, -8), (96, 16), (101, 42), (112, 66), (108, 92), (120, 112)],
        [(-150, 12), (-124, -4), (-100, -22), (-82, -46), (-72, -76), (-86, -104)],
        [(-30, -118), (-56, -110), (-80, -122), (-104, -112), (-128, -92)],
        [(30, -120), (58, -108), (80, -128), (102, -122)],
        [(-24, 150), (-44, 128), (-78, 118), (-104, 126), (-122, 104)],
        [(34, 148), (50, 124), (82, 118)],
    ]
    for pi_, pts in enumerate(paths):
        pts = [(x + rng.uniform(-2, 2), z + rng.uniform(-2, 2)) for x, z in pts]
        for a, b in zip(pts, pts[1:]):
            w = rng.uniform(4.5, 6.5)
            P.segment(rivers, f"Crust{pi_}_", a, b, GROUND_Y + 0.05, w, 0.12, CRUST, "CrackedLava")
            P.segment(rivers, f"Lava{pi_}_", a, b, GROUND_Y + 0.1, w * 0.45, 0.12, LAVA, "Neon")
        for j, p in enumerate(pts[1:-1]):
            P.part(rivers, f"Pool{pi_}_", (p[0], GROUND_Y + 0.08, p[1]), (0.14, 6.5, 6.5), CRUST, "CrackedLava",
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
            ox, oz = rng.uniform(-3, 3), rng.uniform(-3, 3)
            P.part(rocks, f"Spike{i}_", (x + ox, GROUND_Y + h / 2 - 1, z + oz), (w, h, w * rng.uniform(0.7, 1.1)),
                   shade(BASALT2, rng.uniform(0.8, 1.3)), "Basalt",
                   orient=(rng.uniform(-14, 14), rng.uniform(0, 90), rng.uniform(-14, 14)), solid=True)
        if i % 3 == 0:
            P.part(rocks, f"Vein{i}", (x, GROUND_Y + 1.2, z), (0.4, 3.0, 0.4), LAVA, "Neon",
                   orient=(rng.uniform(-20, 20), rng.uniform(0, 90), 0))

    # --- gêiseres de vapor
    gey = P.folder("Geysers")
    for i in range(6):
        x, z = P.spot(5, 30, 145)
        P.part(gey, f"Cone{i}", (x, GROUND_Y + 0.6, z), (1.2, 7, 7), BASALT2, "Basalt", shape="Cylinder",
               orient=(0, 0, 90), solid=True)
        P.part(gey, f"Vent{i}", (x, GROUND_Y + 1.25, z), (0.15, 3.2, 3.2), LAVA_HOT, "Neon", shape="Cylinder",
               orient=(0, 0, 90))
        hy = GROUND_Y + 4
        for k in range(4):
            s = 2.6 + k * 1.6
            P.part(gey, f"Steam{i}_", (x + rng.uniform(-0.6, 0.6), hy, z + rng.uniform(-0.6, 0.6)), (s, s, s),
                   (0.86, 0.84, 0.86), "SmoothPlastic", shape="Ball", transparency=0.62 + k * 0.08)
            hy += s * 0.9

    # --- cristais de brasa
    cry = P.folder("EmberCrystals")
    for i in range(7):
        x, z = P.spot(4, 30, 146)
        P.part(cry, f"Base{i}", (x, GROUND_Y + 0.4, z), (5, 1.6, 4.5), BASALT, "Basalt",
               orient=(0, rng.uniform(0, 90), 0), solid=True)
        for k in range(rng.randint(3, 4)):
            h = rng.uniform(3, 7.5)
            col = rng.choice(EMBER)
            P.part(cry, f"Shard{i}_", (x + rng.uniform(-1.4, 1.4), GROUND_Y + h / 2, z + rng.uniform(-1.4, 1.4)),
                   (0.9, h, 0.9), col, "Neon" if k == 0 else "Glass",
                   orient=(rng.uniform(-25, 25), rng.uniform(0, 90), rng.uniform(-25, 25)),
                   transparency=None if k == 0 else 0.15)
        if i < 3:
            P.part(cry, f"Glow{i}", (x, GROUND_Y + 3, z), (0.2, 0.2, 0.2), LAVA, "SmoothPlastic",
                   transparency=1, light=(LAVA, 14, 1.2))

    # --- horizonte (sem colisão): vulcões distantes e rochedos
    hor = P.folder("Horizon")
    for i in range(9):
        x, z = P.horizon_spot(240, 330, (190, 350))
        base = rng.uniform(50, 80)
        y = -6
        for k, f in enumerate((1.0, 0.68, 0.42)):
            h = base * 0.45
            P.part(hor, f"Volcano{i}_", (x, y + h / 2, z), (h, base * f, base * f), shade(BASALT, 1 + k * 0.15),
                   "Basalt", shape="Cylinder", orient=(0, 0, 90))
            y += h
        P.part(hor, f"Crater{i}", (x, y + 0.2, z), (0.5, base * 0.3, base * 0.3), LAVA, "Neon", shape="Cylinder",
               orient=(0, 0, 90))
        if i % 3 == 0:
            P.part(hor, f"Plume{i}", (x, y + 14, z), (24, 24, 24), (0.22, 0.18, 0.2), "SmoothPlastic",
                   shape="Ball", transparency=0.7)
    for i in range(16):
        x, z = P.horizon_spot(185, 260)
        h = rng.uniform(18, 46)
        P.part(hor, f"Crag{i}", (x, h / 2 - 4, z), (rng.uniform(8, 16), h, rng.uniform(8, 16)),
               shade(BASALT2, rng.uniform(0.7, 1.1)), "Basalt",
               orient=(rng.uniform(-10, 10), rng.uniform(0, 90), rng.uniform(-10, 10)))
    return P


# ============================================================ CRYON
def build_cryon():
    P = Planet("Cryon", 4800, 4801)
    rng = P.rng
    GLACIER = (0.62, 0.82, 0.95)
    ICE = (0.5, 0.78, 1.0)
    DEEP_ICE = (0.2, 0.42, 0.66)
    SNOW = (0.93, 0.96, 1.0)
    PINE = [(0.07, 0.27, 0.32), (0.1, 0.22, 0.36), (0.12, 0.3, 0.38)]
    TRUNK = (0.2, 0.16, 0.22)
    AURORA = [(0.3, 1.0, 0.62), (0.3, 0.9, 1.0), (0.45, 1.0, 0.8)]
    CYAN = (0.4, 0.95, 1.0)

    def peak(folder, name, x, z, base, tiers, tier_h, solid, y0=GROUND_Y, snow_from=None, col=GLACIER):
        y = y0
        for k in range(tiers):
            f = 1 - k / tiers
            s = base * f
            mat = "Snow" if snow_from is not None and k >= snow_from else "Glacier"
            c = SNOW if mat == "Snow" else shade(col, 0.85 + 0.06 * k)
            P.part(folder, name, (x, y + tier_h / 2, z), (s, tier_h, s), c, mat,
                   orient=(0, 45 + k * 9, 0), solid=solid)
            y += tier_h
        P.part(folder, name + "Tip", (x, y + tier_h * 0.4, z), (base / tiers * 0.7, tier_h * 1.2, base / tiers * 0.7),
               SNOW, "Snow", orient=(0, 45 + tiers * 9, 0), solid=False)
        return y

    # --- marco: Pico Glacial ao fundo
    gl = P.folder("GlacialPeak")
    P.spots.append((0, -128, 31))
    top = peak(gl, "Tier", 0, -128, 43, 7, 8, True, snow_from=5)
    P.part(gl, "Beacon", (0, top + 6, -128), (2.5, 2.5, 2.5), CYAN, "Neon", shape="Ball", light=(CYAN, 30, 1.5))
    for side, (x, z, b) in enumerate([(-58, -118, 26), (60, -116, 24)]):
        P.spots.append((x, z, b * 0.72))
        peak(gl, f"Side{side}_", x, z, b, 5, 6.5, True, snow_from=4)
    # geleira descendo à frente do pico (rampa translúcida, sem colisão)
    for k, (x, z) in enumerate([(-20, -104), (22, -106)]):
        P.part(gl, "IceFall", (x, GROUND_Y + 3, z), (10, 0.6, 18), ICE, "Ice", orient=(-20, rng.uniform(-15, 15), 0),
               transparency=0.25)

    # --- lago congelado
    lake = P.folder("FrozenLake")
    lx, lz = 112, -32
    P.spots.append((lx, lz, 28))
    P.part(lake, "Ice", (lx, GROUND_Y + 0.12, lz), (0.2, 48, 48), ICE, "Ice", shape="Cylinder", orient=(0, 0, 90),
           transparency=0.3, reflect=0.2)
    P.part(lake, "Depth", (lx, GROUND_Y + 0.04, lz), (0.12, 40, 40), DEEP_ICE, "Glass", shape="Cylinder",
           orient=(0, 0, 90))
    for k in range(5):
        a = rng.uniform(0, 180)
        r = rng.uniform(4, 14)
        P.part(lake, "Crack", (lx + rng.uniform(-8, 8), GROUND_Y + 0.25, lz + rng.uniform(-8, 8)), (r, 0.06, 0.3),
               CYAN, "Neon", orient=(0, a, 0), transparency=0.3)
    for k in range(12):
        a = math.radians(k * 30 + rng.uniform(-8, 8))
        s = rng.uniform(5, 9)
        P.part(lake, "Bank", (lx + 25 * math.cos(a), GROUND_Y - s * 0.32, lz + 25 * math.sin(a)), (s, s, s), SNOW, "Snow",
               shape="Ball")

    # --- arcos de gelo
    arches = P.folder("IceArches")
    for i, (x, z, yaw, r) in enumerate([(-108, -40, 70, 11), (100, 90, 20, 9), (-96, 112, -35, 10)]):
        P.spots.append((x, z, r + 2))
        P.arc(arches, f"Arch{i}_", (x, GROUND_Y - 1, z), r, yaw, 2.6, 3.2, GLACIER, "Glacier", count=9,
              transparency=0.1, solid_below=6)
        P.part(arches, f"Frost{i}", (x, GROUND_Y + r - 0.2, z), (5, 0.8, 3.6), SNOW, "Snow", orient=(0, yaw, 0))

    # --- pinheiros alienígenas
    pines = P.folder("Pines")
    for i in range(16):
        x, z = P.spot(5, 30, 146)
        s = rng.uniform(0.8, 1.3)
        th = 5 * s
        P.part(pines, f"Trunk{i}", (x, GROUND_Y + th / 2, z), (th, 1.3 * s, 1.3 * s), TRUNK, "Wood",
               shape="Cylinder", orient=(0, 0, 90), solid=True)
        col = rng.choice(PINE)
        y = GROUND_Y + th * 0.6
        yaw = rng.uniform(0, 90)
        for k, f in enumerate((1.0, 0.72, 0.46)):
            w = 9 * s * f
            P.part(pines, f"Tier{i}_", (x, y + 1.5 * s, z), (w, 3 * s, w), shade(col, 1 + 0.12 * k), "Grass",
                   orient=(0, yaw + 45 * k, 0))
            P.part(pines, f"Snow{i}_", (x, y + 3 * s + 0.1, z), (w * 0.8, 0.4, w * 0.8), SNOW, "Snow",
                   orient=(0, yaw + 45 * k, 0))
            y += 2.6 * s
        P.part(pines, f"Glow{i}", (x, y + 0.9 * s, z), (1.1 * s, 1.1 * s, 1.1 * s), CYAN, "Neon", shape="Ball")

    # --- montes de neve
    mounds = P.folder("SnowMounds")
    for i in range(22):
        x, z = P.spot(5, 20, 150, margin=1, spacing=False)
        s = rng.uniform(6, 12)
        P.part(mounds, f"Mound{i}", (x, GROUND_Y - s * 0.34, z), (s, s, s), SNOW, "Snow", shape="Ball")

    # --- estilhaços de gelo
    shards = P.folder("IceShards")
    for i in range(9):
        x, z = P.spot(4, 30, 146)
        for k in range(rng.randint(2, 3)):
            h = rng.uniform(5, 12) if k == 0 else rng.uniform(3, 6)
            P.part(shards, f"Shard{i}_", (x + rng.uniform(-1.5, 1.5), GROUND_Y + h / 2 - 0.6, z + rng.uniform(-1.5, 1.5)),
                   (rng.uniform(1.6, 2.8), h, rng.uniform(1.4, 2.4)), ICE, "Ice",
                   orient=(rng.uniform(-18, 18), rng.uniform(0, 90), rng.uniform(-18, 18)),
                   transparency=0.2, solid=(k == 0))

    # --- horizonte: picos de gelo e pilares de aurora
    hor = P.folder("Horizon")
    for i in range(10):
        x, z = P.horizon_spot(215, 320)
        peak(hor, f"Peak{i}_", x, z, rng.uniform(40, 70), 3, rng.uniform(14, 22), False, y0=-6, snow_from=2,
             col=shade(GLACIER, 0.8))
    for i in range(14):
        x, z = P.horizon_spot(260, 340, (150, 390))
        h = rng.uniform(80, 130)
        a = math.degrees(math.atan2(-z, x))
        P.part(hor, f"Aurora{i}", (x, 30 + h / 2, z), (2, h, rng.uniform(12, 22)), rng.choice(AURORA), "Neon",
               orient=(0, a, 0), transparency=rng.uniform(0.62, 0.78))
    for i in range(10):
        x, z = P.horizon_spot(185, 240)
        P.boulder(hor, f"Floe{i}", x, z, rng.uniform(8, 16), shade(GLACIER, 0.85), "Glacier", solid=False)
    return P


# ============================================================ NEBULON
def build_nebulon():
    P = Planet("Nebulon", 7200, 7201)
    rng = P.rng
    SLATE = (0.12, 0.1, 0.17)
    SLATE2 = (0.18, 0.15, 0.25)
    PRISMS = [(1.0, 0.36, 0.76), (0.62, 0.36, 1.0), (0.3, 0.9, 1.0)]
    GLYPH = [(0.75, 0.45, 1.0), (0.3, 0.9, 1.0), (1.0, 0.4, 0.8)]
    VOID = (0.04, 0.02, 0.09)

    # --- marco: portal em ruína ao fundo
    pt = P.folder("RuinedPortal")
    cx, cz, cy = 0, -130, 19.5
    P.spots.append((cx, cz, 26))
    P.part(pt, "Dais", (cx, GROUND_Y + 0.8, cz), (46, 1.6, 18), SLATE, "Slate", solid=True)
    P.part(pt, "DaisTop", (cx, GROUND_Y + 2.2, cz), (36, 1.2, 12), SLATE2, "Slate", solid=True)
    P.part(pt, "Step", (cx, GROUND_Y + 0.5, cz + 10.5), (26, 1, 4), SLATE2, "Slate", solid=True)
    for side, h in ((-1, 36), (1, 24)):
        x = cx + side * 17
        P.part(pt, "Pillar", (x, 2.8 + h / 2, cz), (5.5, h, 5.5), SLATE, "Slate", solid=True)
        P.part(pt, "Capital", (x, 2.8 + h + 0.8, cz), (7, 1.6, 7), SLATE2, "Slate", solid=True)
        for g in range(4):
            P.part(pt, "Glyph", (x, 6 + g * 5, cz + 2.8), (2.2 if g % 2 else 1.2, 0.5, 0.15), rng.choice(GLYPH), "Neon")
    P.part(pt, "Lintel", (cx - 7, 2.8 + 36 + 2.4, cz), (24, 3.2, 6), SLATE2, "Slate", orient=(0, 0, -4))
    P.part(pt, "FallenLintel", (cx + 22, GROUND_Y + 2, cz + 6), (12, 3.2, 6), SLATE2, "Slate",
           orient=(0, 32, 12), solid=True)
    P.part(pt, "Rubble", (cx + 14, GROUND_Y + 1, cz + 12), (3, 2.2, 2.6), SLATE, "Slate", orient=(10, 25, 8), solid=True)
    P.arc(pt, "Ring", (cx, cy, cz), 12.5, 90, 1.6, 2, GLYPH[0], "Neon", start=0, stop=360, count=18, skip=(3, 4, 11))
    P.arc(pt, "Frame", (cx, cy, cz), 14.2, 90, 1.4, 2.6, SLATE2, "Slate", start=0, stop=360, count=14, skip=(2, 9, 10))
    P.part(pt, "Void", (cx, cy, cz), (0.4, 23, 23), VOID, "Glass", shape="Cylinder", orient=(0, 90, 0),
           transparency=0.15, reflect=0.3)
    P.part(pt, "Rift", (cx, cy, cz), (0.6, 9, 9), PRISMS[1], "Neon", shape="Cylinder", orient=(0, 90, 0),
           transparency=0.35, light=(PRISMS[1], 36, 2))

    # --- monólitos com glifos
    mono = P.folder("Monoliths")
    for i in range(9):
        x, z = P.spot(4, 40, 146)
        h = rng.uniform(12, 22)
        yaw = math.degrees(math.atan2(-(0 - z), 0 - x)) + 90 + rng.uniform(-20, 20)  # vira para o centro
        tilt = rng.uniform(-6, 6)
        P.part(mono, f"Stone{i}", (x, GROUND_Y + h / 2 - 1, z), (4.5, h, 2.2), SLATE, "Slate",
               orient=(tilt, yaw, 0), solid=True)
        col = rng.choice(GLYPH)
        R = rot_matrix((tilt, yaw, 0))
        for g, (gy, gw) in enumerate([(0.25, 2.6), (0.05, 1.2), (-0.15, 2.0)]):
            off = (0, gy * h, 1.15)
            wx = sum(R[0][k] * off[k] for k in range(3))
            wy = sum(R[1][k] * off[k] for k in range(3))
            wz = sum(R[2][k] * off[k] for k in range(3))
            P.part(mono, f"Glyph{i}_", (x + wx, GROUND_Y + h / 2 - 1 + wy, z + wz), (gw, 0.45, 0.12), col, "Neon",
                   orient=(tilt, yaw, 0))

    # --- ruínas antigas
    ruins = P.folder("Ruins")
    for i in range(6):
        x, z = P.spot(9, 35, 144)
        yaw = rng.uniform(0, 180)
        ux, uz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
        for k in range(3):
            h = rng.uniform(4, 13)
            px, pz = x + ux * (k - 1) * 6, z + uz * (k - 1) * 6
            P.part(ruins, f"Column{i}_", (px, GROUND_Y + h / 2, pz), (h, 3.2, 3.2), SLATE2, "Slate", shape="Cylinder",
                   orient=(0, 0, 90), solid=True)
            if h > 9:
                P.part(ruins, f"Cap{i}_", (px, GROUND_Y + h + 0.5, pz), (4.4, 1, 4.4), SLATE, "Slate", solid=True)
        P.part(ruins, f"Fallen{i}", (x - uz * 5, GROUND_Y + 1.5, z + ux * 5), (9, 3, 3), SLATE2, "Slate",
               shape="Cylinder", orient=(0, yaw + rng.uniform(-30, 30), 0), solid=True)
        P.part(ruins, f"Floor{i}", (x, GROUND_Y + 0.1, z), (16, 0.2, 9), SLATE, "Slate", orient=(0, yaw, 0))
        P.part(ruins, f"Rune{i}", (x, GROUND_Y + 0.22, z), (10, 0.06, 0.4), rng.choice(GLYPH), "Neon",
               orient=(0, yaw, 0), transparency=0.2)

    # --- cristais prismáticos gigantes
    cry = P.folder("Prisms")
    for i in range(7):
        x, z = P.spot(7, 35, 146)
        main = rng.choice(PRISMS)
        for k in range(rng.randint(3, 5)):
            h = rng.uniform(16, 30) if k == 0 else rng.uniform(6, 14)
            w = rng.uniform(3.5, 5.5) if k == 0 else rng.uniform(1.8, 3)
            col = main if k < 2 else rng.choice(PRISMS)
            P.part(cry, f"Crystal{i}_", (x + rng.uniform(-2.5, 2.5), GROUND_Y + h / 2 - 1, z + rng.uniform(-2.5, 2.5)),
                   (w, h, w), col, "Glass", orient=(rng.uniform(-16, 16), rng.uniform(0, 90), rng.uniform(-16, 16)),
                   transparency=0.2, reflect=0.15, solid=(k == 0))
        P.part(cry, f"Core{i}", (x, GROUND_Y + 5, z), (1.2, 7, 1.2), main, "Neon", orient=(0, 45, 0),
               light=(main, 18, 1.2) if i < 3 else None)

    # --- ilhas flutuantes (sem colisão)
    isl = P.folder("FloatingIslands")
    for i in range(7):
        x, z = P.spot(8, 60, 145, margin=2)
        y = rng.uniform(24, 42)
        s = rng.uniform(9, 14)
        P.part(isl, f"Top{i}", (x, y, z), (2, s, s), SLATE2, "Slate", shape="Cylinder", orient=(0, 0, 90))
        P.part(isl, f"Under{i}", (x, y - s * 0.3, z), (s * 0.8, s * 0.8, s * 0.8), SLATE, "Slate", shape="Ball")
        P.part(isl, f"Crystal{i}", (x + 1, y + 3, z), (1.4, 5, 1.4), rng.choice(PRISMS), "Glass",
               orient=(0, 30, 12), transparency=0.15)
        P.part(isl, f"Drip{i}", (x, y - s * 0.75, z), (0.5, 2.5, 0.5), rng.choice(GLYPH), "Neon")

    # --- anéis/arcos flutuantes
    rings = P.folder("FloatingRings")
    for i, (x, z, y, r, yaw) in enumerate([(-104, -14, 22, 9, 60), (104, 6, 26, 8, -40), (-70, 128, 30, 7, 10)]):
        P.spots.append((x, z, r))
        P.arc(rings, f"Ring{i}_", (x, y, z), r, yaw, 0.9, 1.2, PRISMS[i], "Neon", start=0, stop=360, count=12,
              transparency=0.1)

    # --- horizonte: espigões de cristal, rochas flutuantes, monólitos gigantes
    hor = P.folder("Horizon")
    for i in range(12):
        x, z = P.horizon_spot(220, 330)
        h = rng.uniform(60, 120)
        P.part(hor, f"Spire{i}", (x, h / 2 - 10, z), (rng.uniform(8, 14), h, rng.uniform(8, 14)), rng.choice(PRISMS),
               "Glass", orient=(rng.uniform(-10, 10), rng.uniform(0, 90), rng.uniform(-10, 10)), transparency=0.3)
    for i in range(12):
        x, z = P.horizon_spot(190, 300)
        s = rng.uniform(8, 22)
        P.part(hor, f"Rock{i}", (x, rng.uniform(30, 90), z), (s, s * 0.6, s), SLATE,
               "Slate", orient=(rng.uniform(-30, 30), rng.uniform(0, 90), rng.uniform(-30, 30)))
    for i in range(5):
        x, z = P.horizon_spot(230, 300, (200, 340))
        h = rng.uniform(50, 80)
        P.part(hor, f"Obelisk{i}", (x, h / 2 - 4, z), (10, h, 5), SLATE, "Slate",
               orient=(0, math.degrees(math.atan2(z, -x)) + 90, 0))
        P.part(hor, f"ObeliskGlyph{i}", (x, h * 0.65, z), (11, 1.2, 1.2), rng.choice(GLYPH), "Neon",
               orient=(0, math.degrees(math.atan2(z, -x)) + 90, 0))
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
    x0, x1, z0, z1 = RES_RECT
    d.rectangle([tp(x0, z0), tp(x1, z1)], fill=(60, 70, 60))
    for (cx, cz), r in RES_CIRCLES:
        circ(cx, cz, r, fill=(60, 70, 60))
    for a, b in RES_PATHS:
        d.line([tp(*a), tp(*b)], fill=(60, 70, 60), width=int(12 * SCALE))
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="pasta para gravar vistas de cima (PNG)")
    args = ap.parse_args()
    failed = False
    for build in (build_vulkar, build_cryon, build_nebulon):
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
