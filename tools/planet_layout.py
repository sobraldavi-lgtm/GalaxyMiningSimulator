"""Planta de cada planeta: onde ficam pouso, nave, venda, loja, cratera e depósitos.

Fonte única para build_planets.py (mapa jogável) e build_planet_art.py (cenário).
Coordenadas relativas ao centro do planeta, em studs (x, z).

- Vulkar: três frentes de lavra em leque no pé do vulcão, venda no meio.
- Cryon: um lago congelado com os nove depósitos em anel.
- Nebulon: uma avenida em diagonal, com os depósitos dos dois lados.
- Lanchônia: uma pizza; cada minério ocupa a sua fatia.
- Banhônia: um pato de borracha visto de cima (corpo, cabeça, bico e rabinho).
- Recreio: uma amarelinha de nove casas, um depósito por casa.
- Pixelônia: um controle de videogame; direcional e botões A e B, um minério em cada.
- Pijâmia: uma lua crescente abraçando um pedaço de noite, onde fica a venda.
- Festolândia: três balões de gás amarrados no balcão de venda.
- Brainrot: a mina tem a forma de um 67 visto de cima (6 = disco + faixa; 7 = duas faixas).

floors: ("disc", (x, z), raio) ou ("strip", (x, z), comprimento, largura, giro em graus).
deposits: três minérios (ordem de Config.Zones) × três posições.
gate: (x, z, giro) do portão com o nome da mina. face: ponto para onde o balcão olha.
"""
import math


def polar(center, radius, degrees):
    a = math.radians(degrees)
    return round(center[0] + radius * math.cos(a), 2), round(center[1] + radius * math.sin(a), 2)


def _vulkar():
    fronts = [((-46, -30), 213), ((46, -30), -33), ((0, -62), 270)]  # centro e lado oposto à entrada
    return dict(
        pad=(0, 70), ship=(0, 92), sale=(0, -14), sale_face=(0, -62), shop=(-46, 36), shop_face=(0, 60),
        meteor=(58, 36), floors=[("disc", c, 19) for c, _ in fronts], main_floor=2,
        deposits=[[polar(c, 11, back + turn) for turn in (0, 118, -118)] for c, back in fronts],
        gate=(0, 12, 0),
        paths=[((0, 70), (0, -4)), ((0, 62), (-46, 36)), ((-6, -16), (-34, -25)), ((6, -16), (34, -25)),
               ((0, -20), (0, -46))])


def _cryon():
    center = (-32, -26)
    way = 36.7  # lado da entrada, de frente para o pouso
    ring = [polar(center, 26, way + 30 + 37.5 * k) for k in range(9)]
    return dict(
        pad=(70, 50), ship=(87.9, 62.8), sale=(24, -26), sale_face=(-8, -14), shop=(16, 58), shop_face=(60, 50),
        meteor=(-38, 60), floors=[("disc", center, 36)], main_floor=0,
        deposits=[ring[0:3], ring[3:6], ring[6:9]],
        gate=(4, 1, 53.3),
        paths=[((70, 50), (-1, -3)), ((62, 52), (16, 58)), ((8, 0), (22, -18))])


def _nebulon():
    center, turn = (0, -15), 42.0
    dx, dz = math.cos(math.radians(turn)), -math.sin(math.radians(turn))  # sentido da avenida
    side = (-dz, dx)
    spots = [(round(center[0] + dx * s + side[0] * lado, 2), round(center[1] + dz * s + side[1] * lado, 2))
             for s, lado in ((-52 + 13 * k, 9.5 if k % 2 else -9.5) for k in range(9))]
    sale = (round(side[0] * 31, 2), round(-15 + side[1] * 31, 2))
    return dict(
        pad=(-76, 54), ship=(-94, 66.7), sale=sale, sale_face=center, shop=(-16, 64), shop_face=(-60, 52),
        meteor=(74, 46), floors=[("strip", center, 134, 31, turn)], main_floor=0,
        deposits=[spots[0:3], spots[3:6], spots[6:9]],
        gate=(-53, 32.7, turn + 90),
        paths=[((-76, 54), (-49, 29)), ((-68, 56), (-16, 64))])


def _lanchonia():
    center = (-14, -22)
    slices = [[polar(center, r, 12 + 120 * k + turn) for r, turn in ((12, 0), (27, -24), (27, 24))] for k in range(3)]
    return dict(
        pad=(84, 4), ship=(106, 8), sale=(38, -40), sale_face=center, shop=(48, 50), shop_face=(78, 16),
        meteor=(-26, 68), lift=0.02, floors=[("disc", center, 37)], main_floor=0, deposits=slices,
        gate=(44, -8, 78), paths=[((84, 4), (20, -14)), ((78, 14), (48, 50)), ((30, -14), (38, -40))])


def _banhonia():
    body, head = (-24, -26), (22, -64)
    return dict(
        pad=(30, 80), ship=(38, 101), sale=(30, -20), sale_face=body, shop=(-38, 54), shop_face=(16, 74),
        meteor=(80, 28), lift=0.02, main_floor=0,
        floors=[("disc", body, 31), ("disc", head, 21), ("strip", (45, -58), 16, 13, -14), ("strip", (-54, -50), 22, 15, -40)],
        deposits=[[polar(body, 20, a) for a in (150, 205, 260)], [polar(body, 20, a) for a in (-45, 25, 88)],
                  [polar(head, 12, a) for a in (30, 150, 270)]],
        gate=(4, 21, 24), paths=[((30, 80), (-10, -2)), ((22, 74), (-38, 54)), ((12, 16), (30, -20))])


def _recreio():
    # Amarelinha: 1 | 2 3 | 4 | 5 6 | 7 | 8 9, avançando para o fundo à direita.
    start, turn, step = (-38, -4), 20.0, 18.5
    ux, uz = math.cos(math.radians(turn)), -math.sin(math.radians(turn))
    floors, spots = [], []
    for row, double in enumerate((False, True, False, True, False, True)):
        for side in ((-9.4, 9.4) if double else (0,)):
            at = (round(start[0] + ux * row * step - uz * side, 2), round(start[1] + uz * row * step + ux * side, 2))
            floors.append(("strip", at, 17.6, 17.6, turn))
            spots.append(at)
    return dict(
        pad=(-86, 14), ship=(-107, 21), sale=(22, 20), sale_face=(5, -20), shop=(-40, 60), shop_face=(-78, 24),
        meteor=(68, 46), lift=0.02, floors=floors, main_floor=0, deposits=[spots[0:3], spots[3:6], spots[6:9]],
        gate=(-58, 4, 110), paths=[((-86, 14), (-40, -3)), ((-78, 22), (-40, 60)), ((-36, 6), (22, 20))])


def _gate(x, z, dx, dz):
    """Portão atravessado no caminho de direção (dx, dz)."""
    return x, z, round(math.degrees(math.atan2(-dx, -dz)), 1)


def _pixelonia():
    cross, a, b = (-46, -34), (20, -19), (52, -48)
    return dict(
        pad=(-8, 82), ship=(-8, 104), sale=(-12, 16), sale_face=(-12, -34), shop=(-60, 42), shop_face=(-14, 66),
        meteor=(58, 44), lift=0.02, main_floor=0,
        floors=[("strip", cross, 50, 17, 0), ("strip", cross, 50, 17, 90), ("disc", a, 18.5), ("disc", b, 18.5)],
        deposits=[[(-64, -34), (-46, -52), (-28, -34)], [polar(a, 10.5, t) for t in (170, 290, 50)],
                  [polar(b, 10.5, t) for t in (140, 260, 20)]],
        gate=(-10, 48, 0), paths=[((-8, 82), (-12, 28)), ((-18, 74), (-60, 42)), ((-2, 12), (20, -4)), ((-22, 10), (-46, -10))])


def _pijamia():
    moon = (-14, -28)
    groups = [[polar(moon, 32, turn - 17), polar(moon, 32, turn + 17), polar(moon, 18, turn)] for turn in (115, 180, 245)]
    return dict(
        pad=(78, 44), ship=(96, 56), sale=(14, -28), sale_face=(-40, -28), shop=(12, 68), shop_face=(62, 52),
        meteor=(-66, 56), lift=0.02, main_floor=0, floors=[("disc", moon, 40)], deposits=groups,
        gate=_gate(40, 22, -72, -42), paths=[((78, 44), (6, 2)), ((68, 52), (12, 68)), ((24, 8), (22, -14))])


def _festolandia():
    balloons = [((-48, -16), 20), ((-10, -58), 21), ((40, -42), 20)]
    return dict(
        pad=(38, 82), ship=(47, 103), sale=(8, 14), sale_face=(-8, -30), shop=(-46, 52), shop_face=(18, 76),
        meteor=(86, 14), main_floor=1, floors=[("disc", c, r) for c, r in balloons],
        deposits=[[polar(c, 11.5, t + turn) for turn in (0, 120, 240)] for (c, _), t in zip(balloons, (150, 270, 30))],
        gate=_gate(25, 52, -30, -68), paths=[((38, 82), (12, 22)), ((30, 78), (-46, 52)), ((0, 6), (-30, -6)), ((6, 4), (-4, -38)), ((14, 6), (30, -26))])


def _brainrot():
    def strip(a, b, width):
        length = math.dist(a, b)
        turn = math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))
        return ("strip", (round((a[0] + b[0]) / 2, 2), round((a[1] + b[1]) / 2, 2)), round(length, 2), width, round(turn, 2))

    def along(a, b, t):
        return round(a[0] + (b[0] - a[0]) * t, 2), round(a[1] + (b[1] - a[1]) * t, 2)
    loop = (-36, -28)
    top, corner, foot = (14, -78), (68, -78), (34, -8)  # traço do 7: barra e perna
    return dict(
        pad=(0, 84), ship=(0, 106), sale=(-32, 28), sale_face=(-10, -14), shop=(38, 50), shop_face=(4, 72),
        meteor=(92, 22), lift=0.02, main_floor=0,
        floors=[("disc", loop, 21), strip((-51, -36), (-26, -84), 15), strip(top, corner, 18), strip((64, -74), foot, 18)],
        deposits=[[polar(loop, 12, 90 + turn) for turn in (0, 120, -120)],
                  [along(top, corner, t) for t in (0.08, 0.42, 0.76)],
                  [along((64, -74), foot, t) for t in (0.3, 0.6, 0.9)]],
        gate=(0, 34, 0),
        paths=[((0, 84), (0, -24)), ((0, 40), (-30, 30)), ((2, 70), (38, 50))])


# Centro da praça do Top 50 (ranking_plaza.py), sempre virada para o pouso.
RANK = {"Vulkar": (-36.2, 89.3), "Cryon": (101.4, 23.6), "Nebulon": (-54.8, 85.5), "Lanchonia": (96.7, 43), "Banhonia": (-3.2, 104.1),
        "Recreio": (-84.8, -21), "Pixelonia": (19, 65), "Pijamia": (77, 13), "Festolandia": (57, 57), "Brainrot": (39.4, 95.3)}

# Entrada do Buraco Sem Fundo (build_pit.py), virada para o pouso.
PIT = {"Vulkar": (37, 79), "Cryon": (46, 77), "Nebulon": (-89, 25), "Lanchonia": (66, -20), "Banhonia": (62, 66), "Recreio": (-77, 49),
       "Pixelonia": (-44, 97), "Pijamia": (64, 79), "Festolandia": (6, 88), "Brainrot": (-19, 64)}

# OVNI de pets (build_ovnis.py), virado para o pouso.
PETS = {"Vulkar": (16, 49), "Cryon": (60, 24), "Nebulon": (-115, 43), "Lanchonia": (87, -29), "Banhonia": (41, 57), "Recreio": (-51, 26),
        "Pixelonia": (-41, 75), "Pijamia": (46, 43), "Festolandia": (15, 113), "Brainrot": (-35, 89)}

# Os outros dois OVNIs de cada mundo, à vista de quem pousa e sem um esconder o outro. Em Terra
# Nova os três formam um arco virado para a chegada (o médio está em terra-nova.project.json).
PETS_SMALL = {"TerraNova": (-60, 50), "Vulkar": (35, 59), "Cryon": (44, 44), "Nebulon": (-70, 8), "Lanchonia": (65, 14), "Banhonia": (5, 80),
              "Recreio": (-106, 47), "Pixelonia": (-25, 56), "Pijamia": (101, 23), "Festolandia": (71, 83), "Brainrot": (-28, 107)}
PETS_BIG = {"TerraNova": (-28, 74), "Vulkar": (-19, 35), "Cryon": (77, 5), "Nebulon": (-58, -7), "Lanchonia": (110, -52), "Banhonia": (68, 89),
            "Recreio": (-112, -13), "Pixelonia": (26, 95), "Pijamia": (41, 77), "Festolandia": (5, 53), "Brainrot": (-58, 74)}

# Máquina de Fusão (build_fusao.py), perto dos OVNIs e virada para o pouso.
FUSION = {"TerraNova": (-62, 26), "Vulkar": (-24, 62), "Cryon": (66, 86), "Nebulon": (-102, -14), "Lanchonia": (102, -24), "Banhonia": (2, 56),
          "Recreio": (-90, 82), "Pixelonia": (20, 112), "Pijamia": (44, 6), "Festolandia": (82, 70), "Brainrot": (-18, 118)}

LAYOUT = {"Vulkar": _vulkar(), "Cryon": _cryon(), "Nebulon": _nebulon(), "Lanchonia": _lanchonia(),
          "Banhonia": _banhonia(), "Recreio": _recreio(),
          "Pixelonia": _pixelonia(), "Pijamia": _pijamia(), "Festolandia": _festolandia(), "Brainrot": _brainrot()}
for _id, _at in RANK.items():
    LAYOUT[_id]["rank"] = _at
    LAYOUT[_id]["pit"] = PIT[_id]
    LAYOUT[_id]["pets"] = PETS[_id]
METEOR_RADIUS = 13


def seg_dist(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    length = dx * dx + dz * dz
    t = 0 if length == 0 else max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / length))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dz * t)


def reserved_shapes(pid):
    """Áreas em que o cenário não entra: (nome, [pontos], folga). Um ponto = círculo; dois = faixa."""
    lay = LAYOUT[pid]
    px, pz = lay["pad"]
    sx, sz = lay["ship"]
    out = [("pouso", [((px + sx) / 2, (pz + sz) / 2)], 26), ("venda", [lay["sale"]], 18), ("loja", [lay["shop"]], 18),
           ("cratera", [lay["meteor"]], METEOR_RADIUS + 7), ("buraco", [lay["pit"]], 13), ("ovni", [lay["pets"]], 9),
           ("ovni pequeno", [PETS_SMALL[pid]], 6), ("ovni grande", [PETS_BIG[pid]], 11),
           ("fusão", [FUSION[pid]], 7)]
    for i, floor in enumerate(lay["floors"]):
        if floor[0] == "disc":
            out.append((f"mina {i}", [floor[1]], floor[2] + 9))
        else:
            (x, z), length, width, turn = floor[1:]
            ux, uz = math.cos(math.radians(turn)) * length / 2, -math.sin(math.radians(turn)) * length / 2
            out.append((f"mina {i}", [(x - ux, z - uz), (x + ux, z + uz)], width / 2 + 9))
    return out + [(f"caminho {i}", [a, b], 6) for i, (a, b) in enumerate(lay["paths"])]


def clearance(pid, x, z):
    """Distância até a área reservada mais próxima (negativa = dentro)."""
    return min(seg_dist((x, z), pts[0], pts[-1]) - r for _, pts, r in reserved_shapes(pid))


def on_floor(pid, x, z):
    for floor in LAYOUT[pid]["floors"]:
        if floor[0] == "disc":
            if math.hypot(x - floor[1][0], z - floor[1][1]) <= floor[2]:
                return True
        else:
            (cx, cz), length, width, turn = floor[1:]
            a = math.radians(turn)
            u = (x - cx) * math.cos(a) - (z - cz) * math.sin(a)
            w = (x - cx) * math.sin(a) + (z - cz) * math.cos(a)
            if abs(u) <= length / 2 and abs(w) <= width / 2:
                return True
    return False
