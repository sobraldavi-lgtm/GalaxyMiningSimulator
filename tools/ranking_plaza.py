"""Praça do Top 50: três quadros, letreiro e terminal, com a fantasia de cada mundo.

Usada por build_planets.py (sete planetas) e build_outposts.py (Terra Nova). O servidor
põe o prompt em Terminal; o cliente (Leaderboards.client.luau) desenha em Board<Categoria>.
Medidas em studs. Sistema local: u = direita de quem olha, v = na direção de quem olha.
"""
import math

HALF_WIDTH, HALF_DEPTH = 20, 8  # área ocupada, para reservar o espaço
BOARD_W, BOARD_H = 11.4, 12
# Ordem da esquerda para a direita (Config.Ranking.Categories).
BOARDS = ("Lifetime", "Rebirths", "PlayTime")
WHITE, INK = (0.98, 0.98, 0.95), (0.1, 0.11, 0.12)

# floor/edge = piso; frame = moldura; head/ink = letreiro e sua tinta.
STYLE = {
    "TerraNova": dict(floor=(0.42, 0.41, 0.39), floor_mat="Concrete", edge=(0.95, 0.42, 0.11), frame=(0.17, 0.2, 0.21), frame_mat="Metal",
                      head=(0.95, 0.42, 0.11), ink=WHITE),
    "Vulkar": dict(floor=(0.2, 0.17, 0.17), floor_mat="Basalt", edge=(0.86, 0.3, 0.1), frame=(0.15, 0.12, 0.12), frame_mat="Basalt",
                   head=(0.86, 0.3, 0.1), ink=WHITE),
    "Cryon": dict(floor=(0.8, 0.9, 0.96), floor_mat="Ice", edge=(0.96, 0.98, 1), frame=(0.36, 0.56, 0.74), frame_mat="Ice",
                  head=(0.2, 0.42, 0.62), ink=WHITE),
    "Nebulon": dict(floor=(0.24, 0.2, 0.31), floor_mat="Slate", edge=(0.62, 0.4, 0.85), frame=(0.17, 0.13, 0.24), frame_mat="Slate",
                    head=(0.45, 0.28, 0.66), ink=WHITE),
    "Lanchonia": dict(floor=(1, 0.95, 0.84), floor_mat="SmoothPlastic", edge=(0.86, 0.2, 0.16), frame=(0.86, 0.2, 0.16), frame_mat="SmoothPlastic",
                      head=(1, 0.8, 0.24), ink=(0.45, 0.12, 0.08)),
    "Banhonia": dict(floor=(0.94, 0.99, 1), floor_mat="SmoothPlastic", edge=(0.2, 0.62, 0.78), frame=(0.2, 0.62, 0.78), frame_mat="SmoothPlastic",
                     head=(1, 0.83, 0.2), ink=(0.08, 0.3, 0.42)),
    "Recreio": dict(floor=(0.78, 0.56, 0.34), floor_mat="WoodPlanks", edge=(0.95, 0.42, 0.4), frame=(0.62, 0.4, 0.22), frame_mat="Wood",
                    head=(0.16, 0.36, 0.28), ink=WHITE),
    "Pixelonia": dict(floor=(0.24, 0.27, 0.34), floor_mat="SmoothPlastic", edge=(0.55, 0.88, 0.23), frame=(0.2, 0.22, 0.28), frame_mat="SmoothPlastic",
                      head=(0.9, 0.24, 0.24), ink=WHITE),
    "Pijamia": dict(floor=(0.9, 0.87, 0.98), floor_mat="Fabric", edge=(1, 0.87, 0.52), frame=(0.36, 0.32, 0.6), frame_mat="Fabric",
                    head=(1, 0.87, 0.52), ink=(0.24, 0.2, 0.44)),
    "Festolandia": dict(floor=(0.21, 0.72, 0.68), floor_mat="SmoothPlastic", edge=(1, 0.76, 0.2), frame=(0.94, 0.27, 0.24), frame_mat="SmoothPlastic",
                        head=(1, 0.95, 0.88), ink=(0.72, 0.14, 0.16)),
    "Brainrot": dict(floor=(0.99, 0.78, 0.86), floor_mat="SmoothPlastic", edge=(0.78, 0.3, 0.62), frame=(0.78, 0.3, 0.62), frame_mat="SmoothPlastic",
                     head=(0.98, 0.8, 0.22), ink=(0.4, 0.1, 0.32)),
}


def plaza(pl, at, face, pid):
    from build_planets import facing, frame, label, rgb, udim2
    st = STYLE[pid]
    m = {"$className": "Model"}
    yaw0 = facing(at[0], at[1], *face)

    def spot(origin, yaw, u, v):  # local → mapa
        s, c = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        return origin[0] - c * u - s * v, origin[1] + s * u - c * v

    def put(name, u, y, v, size, color, material="SmoothPlastic", yaw=0, pitch=0, roll=0, frame_at=None, solid=False, shape=None, **extra):
        origin, base = frame_at or (at, yaw0)
        x, z = spot(origin, base, u, v)
        i, key = 1, name
        while key in m:
            i += 1
            key = f"{name}{i}"
        deco = not solid
        if deco and min(size) >= 1.2:
            extra.setdefault("CastShadow", True)
        m[key] = pl.part("Ranking/" + key, (x, y, z), size, color, material, orient=(pitch, base + yaw, roll), shape=shape, solid=solid, deco=deco, **extra)
        if deco and extra.get("CastShadow"):
            m[key]["$properties"]["CastShadow"] = True
        return m[key]

    def disc(name, u, y, v, d, h, color, material="SmoothPlastic", solid=False, **k):  # cilindro em pé
        return put(name, u, y, v, (h, d, d), color, material, roll=90, shape="Cylinder", solid=solid, **k)

    def ball(name, u, y, v, d, color, material="SmoothPlastic", **k):
        return put(name, u, y, v, (d, d, d), color, material, shape="Ball", **k)

    def bar(name, a, b, v, w, depth, color, material="SmoothPlastic", **k):  # barra no plano do letreiro, de a até b (u, y)
        du, dy = b[0] - a[0], b[1] - a[1]
        return put(name, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, v, (math.hypot(du, dy) + w * 0.9, w, depth), color, material,
                   roll=-math.degrees(math.atan2(dy, du)), **k)

    # ---- piso com filete e faixa de fila
    put("Floor", 0, 0.6, 0, (38, 0.3, 14), st["floor"], st["floor_mat"], solid=True, CanQuery=False)
    for v in (-7, 7):
        put("FloorEdge", 0, 0.64, v, (38.8, 0.34, 0.7), st["edge"])
    for u in (-19.2, 19.2):
        put("FloorEdge", u, 0.64, 0, (0.7, 0.34, 14.6), st["edge"])

    # ---- três quadros em leque, virados para quem chega
    focus = spot(at, yaw0, 0, 34)
    corners = []
    for i, cid in enumerate(BOARDS):
        u, v = (i - 1) * 12.2, -4.2 if i == 1 else -2.4
        x, z = spot(at, yaw0, u, v)
        fr = ((x, z), facing(x, z, *focus))
        board = put("Board" + cid, 0, 7.6, 0, (BOARD_W, BOARD_H, 0.5), (0.12, 0.13, 0.14), solid=True, frame_at=fr, CanQuery=False)
        m["Board" + cid] = board
        put("Back", 0, 7.6, -0.45, (BOARD_W + 0.9, BOARD_H + 0.9, 0.5), st["frame"], st["frame_mat"], frame_at=fr, CastShadow=True)
        for side in (-1, 1):
            put("Leg", side * 3.6, 1.1, -0.4, (1, 1.2, 0.9), st["frame"], st["frame_mat"], frame_at=fr)
        corners.append(fr)

    # ---- letreiro sobre o quadro do meio
    head = put("Header", 0, 15.7, 0.1, (15, 2.6, 0.7), st["head"], frame_at=corners[1], CastShadow=True)
    for f in ("Front", "Back"):
        head["Lettering" + f] = {"$className": "SurfaceGui",
                                 "$properties": {"Face": f, "SizingMode": "PixelsPerStud", "PixelsPerStud": 34, "MaxDistance": 260, "LightInfluence": 0.3},
                                 "Title": label("TOP 50 GLOBAL", st["ink"], udim2(1, 0, 1, 0), pad=(0.05, 0.05, 0.08, 0.08))}
    put("HeaderBack", 0, 15.7, 0, (15.8, 3.3, 0.5), st["frame"], st["frame_mat"], frame_at=corners[1])
    for side in (-1, 1):
        put("HeaderLeg", side * 4.4, 14.1, -0.4, (0.7, 1.6, 0.4), st["frame"], st["frame_mat"], frame_at=corners[1])

    # ---- terminal: abre a lista completa (o servidor põe o prompt aqui)
    put("TerminalBase", 0, 0.95, 3.4, (3.6, 0.5, 2.6), st["edge"], solid=True, CanQuery=False)
    terminal = put("Terminal", 0, 2.4, 3.4, (2.6, 2.6, 1.5), st["frame"], st["frame_mat"], solid=True, CanQuery=False)
    screen = put("TerminalScreen", 0, 4.1, 3.5, (3, 1.7, 0.3), INK, "SmoothPlastic", pitch=-28)
    panel = frame((0.09, 0.11, 0.11), udim2(1, 0, 1, 0))
    panel["Text"] = label("VER OS 50", (1.0, 0.8, 0.4), udim2(0.9, 0, 0.8, 0), pos=udim2(0.05, 0, 0.1, 0))
    screen["Screen"] = {"$className": "SurfaceGui",
                        "$properties": {"Face": "Front", "SizingMode": "PixelsPerStud", "PixelsPerStud": 50, "MaxDistance": 90, "LightInfluence": 0},
                        "Panel": panel}
    assert terminal

    # ---- fantasia do mundo: colunas entre os quadros (4) e enfeite sobre o letreiro
    posts = [spot(at, yaw0, u, v) for u, v in ((-18.3, -0.6), (-6.2, -5.9), (6.2, -5.9), (18.3, -0.6))]
    TOP = 17.3  # base do enfeite
    crest = corners[1]

    def on(i):  # sistema local da coluna i
        return (posts[i], yaw0)

    if pid == "TerraNova":
        for i in range(4):
            put("Post", 0, 7.6, 0, (0.9, 14, 0.9), st["frame"], "Metal", frame_at=on(i), solid=True, CanQuery=False)
            put("PostCap", 0, 14.8, 0, (1.6, 0.4, 1.6), st["edge"], frame_at=on(i))
            put("PostLamp", 0, 15.3, 0, (0.8, 0.6, 0.8), (1, 0.75, 0.45), "Neon", frame_at=on(i))
        gold = (0.95, 0.72, 0.2)  # troféu
        disc("CupFoot", 0, TOP + 0.35, 0, 2.6, 0.7, (0.3, 0.2, 0.14), "Wood", frame_at=crest)
        disc("CupStem", 0, TOP + 1.2, 0, 0.7, 1.2, gold, "Metal", frame_at=crest)
        ball("CupBowl", 0, TOP + 2.7, 0, 2.8, gold, "Metal", frame_at=crest)
        disc("CupRim", 0, TOP + 3.4, 0, 3.1, 1.5, gold, "Metal", frame_at=crest)
        for side in (-1, 1):
            for a, b in (((1.5, 3.9), (2.5, 3.6)), ((2.5, 3.6), (2.3, 2.5)), ((2.3, 2.5), (1.2, 2.1))):
                bar("CupHandle", (side * a[0], TOP + a[1]), (side * b[0], TOP + b[1]), 0, 0.35, 0.35, gold, "Metal", frame_at=crest)
    elif pid == "Vulkar":
        for i in range(4):
            for k, (d, h, y) in enumerate(((2.6, 6, 3.6), (2.1, 5, 9), (1.5, 4, 13.4))):
                disc("Column", 0.15 * k, y, 0, d, h, (0.16 + 0.02 * k, 0.13, 0.13), "Basalt", frame_at=on(i), solid=k == 0, CanQuery=False)
            ball("Ember", 0.3, 15.9, 0, 1.5, (1, 0.45, 0.12), "Neon", frame_at=on(i))
        for k, (d, y) in enumerate(((7, 0.7), (5.4, 1.9), (3.8, 3.1))):
            disc("Volcano", 0, TOP + y, 0, d, 1.25, (0.2, 0.15, 0.14), "Basalt", frame_at=crest)
        disc("Lava", 0, TOP + 3.85, 0, 2.6, 0.3, (1, 0.45, 0.12), "Neon", frame_at=crest)
        for u, y, d in ((-1.5, 3.7, 1.1), (0.4, 3.5, 1.3), (1.6, 3.2, 0.9), (0.9, 2.2, 0.8)):  # lava escorrendo pela borda
            ball("LavaDrop", u, TOP + y, 1.2, d, (1, 0.4, 0.1), "Neon", frame_at=crest)
    elif pid == "Cryon":
        for i in range(4):
            put("IcePost", 0, 7, 0, (1.7, 13, 1.7), (0.66, 0.84, 0.94), "Ice", yaw=45, frame_at=on(i), solid=True, CanQuery=False)
            put("IceTip", 0, 14.4, 0, (1.3, 2.4, 1.3), (0.86, 0.95, 1), "Ice", yaw=20, roll=8, frame_at=on(i))
            ball("Snow", 0, 1, 0, 3, WHITE, "Snow", frame_at=on(i))
        for i, fr in enumerate(corners):
            put("SnowCap", 0, 14.25 if i != 1 else 17.4, 0, (12.8 if i != 1 else 16, 0.7, 1.5), WHITE, "Snow", frame_at=fr)
        for k in range(9):
            h = (0.8, 0.5, 0.75, 0.6)[k % 4]  # curtos: não cobrem o título do quadro
            put("Icicle", -6.6 + 1.65 * k, 14.3 - h / 2, 0.35, (0.4, h, 0.4), (0.8, 0.93, 1), "Ice", yaw=45, frame_at=crest)
        for k in range(3):  # floco de neve
            put("Flake", 0, TOP + 3.1, 0, (5.4, 0.6, 0.5), (0.88, 0.97, 1), frame_at=crest, roll=60 * k)
        for k in range(6):
            a = math.radians(60 * k)
            for turn in (-1, 1):
                put("FlakeArm", math.cos(a) * 2 + math.cos(a + turn) * 0.5, TOP + 3.1 + math.sin(a) * 2 + math.sin(a + turn) * 0.5, 0, (1.3, 0.4, 0.45),
                    (0.88, 0.97, 1), frame_at=crest, roll=-math.degrees(a + turn))
    elif pid == "Nebulon":
        tones = ((0.62, 0.4, 0.85), (0.42, 0.3, 0.72), (0.35, 0.72, 0.82))
        for i in range(4):
            put("Crystal", 0, 7, 0, (1.7, 13.4, 1.7), tones[i % 3], "Glass", yaw=45, roll=2, frame_at=on(i), solid=True, CanQuery=False)
            for k, (u, h, r) in enumerate(((-1.3, 5, 16), (1.3, 3.8, -20), (0.3, 7.4, -7))):
                put("Shard", u, h / 2 + 0.4, 0.5 - k * 0.5, (1.1, h, 1.1), tones[(i + k + 1) % 3], "Glass", yaw=30, roll=r, frame_at=on(i))
        ball("Star", 0, TOP + 2.2, 0, 3.4, (0.12, 0.08, 0.2), "SmoothPlastic", frame_at=crest)
        put("StarRing", 0, TOP + 2.2, 0, (0.2, 6.6, 6.6), (0.78, 0.55, 1), "Neon", frame_at=crest, roll=78, pitch=20, shape="Cylinder")
        put("StarRingDark", 0, TOP + 2.2, 0, (0.24, 5.2, 5.2), (0.2, 0.14, 0.32), "SmoothPlastic", frame_at=crest, roll=78, pitch=20, shape="Cylinder")
    elif pid == "Lanchonia":
        fry = (1.0, 0.82, 0.36)
        for i in range(4):  # colunas: caixinhas de batata
            put("FryBox", 0, 2.6, 0, (3, 4.2, 2.4), (0.86, 0.2, 0.16), frame_at=on(i), solid=True, CanQuery=False)
            put("FryBand", 0, 2.8, 0, (3.1, 1, 2.5), WHITE, frame_at=on(i))
            for k, (u, h, r) in enumerate(((-0.9, 11, 3), (0, 13.4, -1), (0.9, 11.8, -4), (-0.4, 9, 6), (0.5, 8, -7))):
                put("Fry", u, 2 + h / 2, -0.4 + 0.45 * (k % 3), (0.75, h, 0.75), (fry[0], fry[1] - 0.03 * (k % 3), fry[2]), frame_at=on(i), roll=r)
        layers = ((6.6, 1.1, (0.9, 0.62, 0.3)), (7, 0.5, (0.5, 0.78, 0.28)), (6.6, 0.9, (0.36, 0.2, 0.14)), (6.9, 0.35, (1.0, 0.76, 0.2)),
                  (6.4, 0.5, (0.88, 0.22, 0.17)), (6.6, 1.1, (0.9, 0.62, 0.3)), (5.2, 0.7, (0.92, 0.65, 0.33)))
        y = TOP
        for d, h, color in layers:
            disc("Burger", 0, y + h / 2, 0, d, h, color, frame_at=crest)
            y += h
        for u, w in ((-1.4, 0.6), (0.2, 1.2), (1.5, 0.3)):
            put("Seed", u, y + 0.04, w, (0.5, 0.15, 0.3), WHITE, frame_at=crest, yaw=u * 30)
    elif pid == "Banhonia":
        pipe = (0.85, 0.88, 0.92)
        for i in range(4):
            disc("Pipe", 0, 7.2, 0, 1.2, 13.4, pipe, "Metal", frame_at=on(i), solid=True, CanQuery=False)
            for y in (1.2, 7.2, 13.6):
                disc("PipeRing", 0, y, 0, 1.9, 0.6, (0.72, 0.76, 0.82), "Metal", frame_at=on(i))
            for k, (u, y, d) in enumerate(((0.2, 15.2, 2.2), (-1.1, 16.6, 1.4), (0.9, 17.4, 1))):
                ball("Bubble", u, y, 0.3 * k, d, (0.8, 0.95, 1), "Glass", frame_at=on(i), Transparency=0.35)
        for k in range(8):  # azulejos alternados
            for w in range(3):
                if (k + w) % 2 == 0:
                    put("Tile", -16.6 + 4.75 * k, 0.77, -4.6 + 4.6 * w, (4.7, 0.04, 4.5), (0.62, 0.86, 0.94))
        yellow = (1, 0.83, 0.2)
        ball("DuckBody", 0, TOP + 1.5, 0, 4.2, yellow, frame_at=crest)
        ball("DuckTail", 2, TOP + 2.3, 0, 1.6, yellow, frame_at=crest)
        ball("DuckHead", -1.2, TOP + 4.2, 0.3, 2.9, yellow, frame_at=crest)
        put("DuckBill", -2.7, TOP + 4, 0.6, (1.5, 0.5, 1.3), (1, 0.5, 0.14), frame_at=crest)
        for v in (1.55, -0.95):
            ball("DuckEye", -1.75, TOP + 4.7, v, 0.55, INK, frame_at=crest)
    elif pid == "Recreio":
        colors = ((0.95, 0.42, 0.4), (0.98, 0.76, 0.26), (0.42, 0.72, 0.94), (0.52, 0.8, 0.46))
        for i in range(4):  # colunas: lápis
            disc("Pencil", 0, 6.4, 0, 1.7, 11.6, colors[i], frame_at=on(i), solid=True, CanQuery=False)
            disc("PencilBand", 0, 1.2, 0, 1.85, 1, (0.78, 0.8, 0.82), "Metal", frame_at=on(i))
            for k, (d, h) in enumerate(((1.5, 0.7), (1.1, 0.7), (0.7, 0.7))):
                disc("PencilWood", 0, 12.55 + 0.7 * k, 0, d, h, (0.93, 0.76, 0.54), "Wood", frame_at=on(i))
            disc("PencilTip", 0, 14.6, 0, 0.36, 0.6, INK, frame_at=on(i))
        star = [(0, 2.9), (0.75, 0.95), (2.75, 0.85), (1.2, -0.4), (1.7, -2.4), (0, -1.25), (-1.7, -2.4), (-1.2, -0.4), (-2.75, 0.85), (-0.75, 0.95)]
        for a, b in zip(star, star[1:] + star[:1]):  # estrelinha de caderno
            bar("Star", (a[0], TOP + 2.9 + a[1]), (b[0], TOP + 2.9 + b[1]), 0, 0.55, 0.6, (1, 0.8, 0.24), frame_at=crest)
        disc("StarHeart", 0, 0, 0, 0.1, 0.1, INK, frame_at=crest)
        del m["StarHeart"]
        put("StarFill", 0, TOP + 2.8, -0.05, (2.4, 2.4, 0.5), (1, 0.8, 0.24), frame_at=crest, roll=45)
    elif pid == "Pixelonia":
        tones = ((0.9, 0.24, 0.24), (1, 0.78, 0.2), (0.22, 0.78, 0.91), (0.55, 0.88, 0.23))
        for i in range(4):  # colunas: torres de blocos com uma moeda em cima
            for k in range(5):
                put("Block", 0, 1.7 + 2.5 * k, 0, (2.5, 2.4, 2.5), tones[(i + k) % 4], frame_at=on(i), solid=k < 2, CanQuery=False)
                if k % 2 == 0:
                    put("BlockShine", -0.65, 2.3 + 2.5 * k, 1.27, (0.6, 0.6, 0.1), WHITE, frame_at=on(i))
            put("Coin", 0, 15.4, 0, (0.5, 2.6, 2.6), (1, 0.78, 0.2), frame_at=on(i), shape="Cylinder", yaw=90)
            put("CoinSlot", 0, 15.4, 0, (0.4, 1.4, 0.62), (0.86, 0.58, 0.12), frame_at=on(i))
        # A cara do Miaupixel sobre o letreiro (uma peça por sequência da mesma cor).
        pixels = ("O.......O", "OO.....OO", "OOBOBOBOO", "OWKOOOWKO", "OWKOOOWKO", "OOOOPOOOO", ".OOWWWOO.", "..OOOOO..")
        fur = {"O": (0.95, 0.63, 0.24), "B": (0.77, 0.43, 0.12), "W": WHITE, "K": (0.11, 0.1, 0.13), "P": (0.96, 0.49, 0.56)}
        for row, line in enumerate(pixels):
            start = 0
            for col in range(1, len(line) + 1):
                if col == len(line) or line[col] != line[start]:
                    if line[start] in fur:
                        put("Pixel", ((start + col) / 2 - len(line) / 2) * 0.68, TOP + 0.4 + (len(pixels) - 1 - row) * 0.68, 0,
                            ((col - start) * 0.68, 0.69, 0.9), fur[line[start]], frame_at=crest)
                    start = col
    elif pid == "Pijamia":
        cream, night, blush = (1, 0.96, 0.88), (0.36, 0.32, 0.6), (0.95, 0.61, 0.72)
        for i in range(4):  # colunas: abajures acesos
            disc("LampFoot", 0, 1, 0, 3, 0.7, night, frame_at=on(i))
            disc("LampPole", 0, 6.4, 0, 0.8, 11, (0.86, 0.68, 0.5), "Wood", frame_at=on(i), solid=True, CanQuery=False)
            for k, d in enumerate((4.4, 3.9, 3.4, 2.9)):
                disc("Shade", 0, 11.4 + k * 0.85, 0, d, 0.9, (1, 0.82, 0.48) if i % 2 else blush, frame_at=on(i))
            ball("Bulb", 0, 10.8, 0, 1.5, (1, 0.93, 0.7), "Neon", frame_at=on(i))
            ball("Knob", 0, 15, 0, 0.8, night, frame_at=on(i))
        for k, a in enumerate(range(-120, 121, 30)):  # lua dormindo no letreiro
            r = math.radians(a)
            fat = 2.5 - abs(a) / 70
            ball("Moon", -math.cos(r) * 2.2 + 0.6, TOP + 3.2 + math.sin(r) * 2.4, 0, fat, (1, 0.87, 0.52), frame_at=crest)
        for k, (u, y, s) in enumerate(((2.6, 2.4, 0.8), (3.9, 3.9, 1.1), (5.5, 5.8, 1.5))):  # z z z
            for a, b in (((-0.5, 0.5), (0.5, 0.5)), ((0.5, 0.5), (-0.5, -0.5)), ((-0.5, -0.5), (0.5, -0.5))):
                bar("Zzz", (u + a[0] * s, TOP + y + a[1] * s), (u + b[0] * s, TOP + y + b[1] * s), 0, 0.26 * s, 0.4, cream, frame_at=crest)
    elif pid == "Festolandia":
        party = ((0.94, 0.27, 0.24), (1, 0.76, 0.2), (0.21, 0.72, 0.68), (1, 0.5, 0.72))
        for i in range(4):  # colunas: chapéus de festa sobre presentes
            put("Gift", 0, 2.1, 0, (3.4, 2.8, 3.4), party[i], frame_at=on(i), solid=True, CanQuery=False)
            put("Ribbon", 0, 2.1, 0, (0.7, 2.9, 3.5), WHITE, frame_at=on(i))
            put("Ribbon", 0, 2.1, 0, (3.5, 2.9, 0.7), WHITE, frame_at=on(i))
            for k in range(5):
                disc("Hat", 0, 4.5 + 2.1 * k, 0, 3 - 0.56 * k, 2.1, party[(i + 1 + k % 2) % 4], frame_at=on(i))
            ball("Pompom", 0, 14.9, 0, 1.5, WHITE, frame_at=on(i))
        for k in range(12):  # bandeirinhas ligando os quadros
            t = (k + 0.5) / 12
            put("Flag", -18 + 36 * t, 14.6 - 1.4 * math.sin(math.pi * ((t * 3) % 1)), -0.4, (1.5, 1.5, 0.14), party[k % 4], roll=45)
        disc("CakeLow", 0, TOP + 1, 0, 6, 2, (0.95, 0.5, 0.6), frame_at=crest)
        disc("CakeCream", 0, TOP + 2.1, 0, 6.2, 0.5, WHITE, frame_at=crest)
        disc("CakeTop", 0, TOP + 3.1, 0, 4, 1.7, (1, 0.93, 0.8), frame_at=crest)
        disc("CakeCream", 0, TOP + 4.05, 0, 4.2, 0.45, WHITE, frame_at=crest)
        for k in range(3):
            disc("Candle", -1.2 + 1.2 * k, TOP + 5, 0, 0.4, 1.6, party[k], frame_at=crest)
            ball("Flame", -1.2 + 1.2 * k, TOP + 6.1, 0, 0.6, (1, 0.72, 0.25), "Neon", frame_at=crest)
    elif pid == "Brainrot":
        candy = ((0.98, 0.8, 0.22), (0.78, 0.3, 0.62))
        for i in range(4):  # colunas: pirulitos listrados
            for k in range(7):
                disc("Candy", 0, 1.6 + 1.9 * k, 0, 1.5, 1.9, candy[(i + k) % 2], frame_at=on(i), solid=k == 0, CanQuery=False)
            ball("CandyTop", 0, 15.2, 0, 2.4, candy[(i + 1) % 2], frame_at=on(i))
            for side in (-1, 1):  # olhos esbugalhados
                ball("CandyEye", side * 0.55, 15.5, 0.95, 0.95, WHITE, frame_at=on(i))
                ball("CandyPupil", side * 0.5, 15.4, 1.35, 0.42, INK, frame_at=on(i))
        six = [(1.1, 5.6), (-0.7, 3.6), (-1.1, 1.7), (-0.6, 0.6), (0.8, 0.5), (1.3, 1.6), (0.7, 2.8), (-0.8, 2.7)]
        seven = [(-1.4, 5.6), (1.4, 5.6), (-0.3, 0.4)]
        for name, points, at_u, color in (("Six", six, -2.1, candy[0]), ("Seven", seven, 2.1, candy[1])):
            for a, b in zip(points, points[1:]):
                bar(name, (at_u + a[0], TOP + 0.5 + a[1]), (at_u + b[0], TOP + 0.5 + b[1]), 0, 1.05, 1.1, color, frame_at=crest)
    return m
