#!/usr/bin/env python3
"""Gera o OVNI de pets dos dez planetas (Terra Nova tem o dela em terra-nova.project.json).

A base é a mesma em todos, para o jogador reconhecer de longe: plataforma redonda,
ovo flutuando num facho de luz, disco voador em cima e balcão na frente. A nave é
de cada mundo: hambúrguer, bolo, travesseiro, "67"... O servidor põe o prompt
OpenPets em Terminal; o lugar de cada uma está em planet_layout.PETS.
Saída: src/world/pets-<mundo>.project.json, ligado em cada mundo como "PetShop".
Uso (na raiz do projeto): python3 tools/build_ovnis.py && python3 tools/fechar_cenario.py
"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import planet_layout
from build_planets import Planet, WORLD, facing, hexc, label, light, mix, udim2

IRON, BONE, INK = (0.2, 0.2, 0.23), (0.93, 0.89, 0.79), (0.13, 0.1, 0.14)
WHITE, GLASS = (0.98, 0.98, 0.97), (0.62, 0.86, 0.95)
HULL = 8.2  # altura do meio do casco
# ovo do mundo (cor de Config.Eggs), plataforma, borda e facho
LOOK = {
    "Vulkar": ("Ovo de Magma", "#FF6A2A", (0.2, 0.17, 0.17), "Basalt", (0.95, 0.4, 0.12)),
    "Cryon": ("Ovo Glacial", "#9FE8FF", (0.78, 0.88, 0.95), "Ice", (0.3, 0.6, 0.85)),
    "Nebulon": ("Ovo Prismático", "#FF7BF2", (0.24, 0.19, 0.33), "Slate", (0.7, 0.45, 0.95)),
    "Lanchonia": ("Ovo Lanche", "#FFB52E", (0.95, 0.92, 0.85), "SmoothPlastic", (0.86, 0.2, 0.16)),
    "Banhonia": ("Ovo de Espuma", "#7FD8E8", (0.96, 0.99, 1), "Marble", (0.2, 0.62, 0.78)),
    "Recreio": ("Ovo de Caderno", "#6FA8E8", (0.86, 0.72, 0.5), "WoodPlanks", (0.2, 0.46, 0.86)),
    "Pixelonia": ("Ovo de Pixel", "#37C8E8", (0.2, 0.22, 0.28), "SmoothPlastic", (0.36, 0.76, 0.24)),
    "Pijamia": ("Ovo de Travesseiro", "#A79BFF", (0.86, 0.83, 0.96), "Fabric", (0.45, 0.4, 0.78)),
    "Festolandia": ("Ovo de Festa", "#FF6FA8", (0.99, 0.95, 0.88), "SmoothPlastic", (0.94, 0.27, 0.36)),
    "Brainrot": ("Ovo Brainrot", "#FF7EB6", (0.96, 0.86, 0.72), "Sandstone", (0.78, 0.3, 0.62)),
}


class Ship:
    """Peças em coordenadas locais: u = direita de quem olha, v = na direção de quem olha."""

    def __init__(self, pid):
        self.pl, self.at = Planet(pid), planet_layout.PETS[pid]
        self.yaw = facing(self.at[0], self.at[1], *planet_layout.LAYOUT[pid]["pad"])
        self.model = {"$className": "Model"}

    def put(self, name, u, y, v, size, color, material="SmoothPlastic", yaw=0, pitch=0, roll=0, solid=False, shape=None, oval=False, **extra):
        s, c = math.sin(math.radians(self.yaw)), math.cos(math.radians(self.yaw))
        x, z = self.at[0] - c * u - s * v, self.at[1] + s * u - c * v
        i, key = 1, name
        while key in self.model:
            i += 1
            key = f"{name}{i}"
        node = self.pl.part("PetShop/" + key, (x, y, z), size, color, material, orient=(pitch, self.yaw + yaw, roll),
                            shape=shape, solid=solid, deco=not solid, **extra)
        if oval:  # esfera achatada: Shape = Ball sairia com o diâmetro do menor lado
            node["Oval"] = {"$className": "SpecialMesh", "$properties": {"MeshType": "Sphere"}}
        if solid or min(size) >= 1.2 and "Transparency" not in extra:
            node["$properties"]["CastShadow"] = True
        self.model[key] = node
        return node

    def disc(self, name, y, d, h, color, material="SmoothPlastic", u=0, v=0, **k):
        return self.put(name, u, y, v, (h, d, d), color, material, roll=90, shape="Cylinder", **k)

    def oval(self, name, y, d, h, color, material="SmoothPlastic", u=0, v=0, **k):
        return self.put(name, u, y, v, (d, h, d), color, material, oval=True, **k)

    def ball(self, name, u, y, v, d, color, material="SmoothPlastic", **k):
        return self.put(name, u, y, v, (d, d, d), color, material, shape="Ball", **k)

    def around(self, count, radius, start=0):
        for i in range(count):
            a = math.radians(start + 360 * i / count)
            yield i, math.sin(a) * radius, math.cos(a) * radius, math.degrees(a)

    def lamps(self, count, radius, y, colors, d=0.8):
        for i, u, v, _ in self.around(count, radius):
            self.ball("Lamp", u, y, v, d, colors[i % len(colors)], "Neon")


def euler(tilt, turn):
    """Orientação (Y, X, Z) de girar a peça em turn no chão e depois inclinar tudo de lado."""
    ca, sa, sb, cb = tilt
    c, s = math.cos(turn), math.sin(turn)
    # Rz * Ry
    m = [[ca * c, sa, ca * s], [sb * c, cb, sb * s], [-s, 0, c]]
    return math.degrees(math.atan2(m[0][2], m[2][2])), math.degrees(math.asin(-m[1][2])), math.degrees(math.atan2(m[1][0], m[1][1]))


def base(ship, pid):
    egg, tint, deck, deck_mat, rim = LOOK[pid]
    tint = hexc(tint)
    ship.disc("Rim", 0.62, 15.6, 0.3, rim, solid=True, CanQuery=False)
    ship.disc("Deck", 0.72, 14.4, 0.36, deck, deck_mat, solid=True, CanQuery=False)
    ship.disc("Ring", 0.93, 6.6, 0.1, tint, "Neon")
    ship.disc("RingInside", 0.96, 5.8, 0.1, deck, deck_mat)
    # facho e o ovo do mundo, com duas pintas
    ship.disc("Beam", 3.9, 4.6, 5.6, tint, Transparency=0.82)
    shell = ship.put("Egg", 0, 3.4, 0, (2.3, 3, 2.3), mix(tint, WHITE, 0.12), oval=True)
    shell["Light"] = light(tint, 1.3, 18)
    ship.put("EggBand", 0, 3.3, 0, (2.42, 0.7, 2.42), mix(tint, WHITE, 0.62), oval=True)
    # balcão: é aqui que o servidor põe o prompt
    ship.put("Terminal", 0, 1.9, 5.6, (3.4, 2.1, 1.4), IRON, "Metal", solid=True)
    ship.put("TerminalTop", 0, 3.05, 5.7, (3.8, 0.25, 1.9), rim, pitch=-12)
    ship.put("TerminalScreen", 0, 2.2, 6.34, (2.7, 0.9, 0.12), tint, "Neon")
    # placa de duas faces, presa num poste ao lado
    ship.put("SignPost", -6, 3.2, 4.4, (0.5, 5.6, 0.5), IRON, "Metal", solid=True, CanQuery=False)
    board = ship.put("SignBoard", -6, 6, 4.75, (5.4, 2.5, 0.3), BONE, roll=-3)
    for f in ("Front", "Back"):
        gui = {"$className": "SurfaceGui", "$properties": {"Face": f, "SizingMode": "PixelsPerStud", "PixelsPerStud": 40, "MaxDistance": 150, "LightInfluence": 0.3}}
        gui["Title"] = label("OVNI DE PETS", INK, udim2(1, 0, 0.56, 0), pad=(0.05, 0.05, 0.1, 0.02))
        gui["Egg"] = label(egg, mix(rim, INK, 0.25), udim2(1, 0, 0.42, 0), pos=udim2(0, 0, 0.54, 0), pad=(0.05, 0.05, 0.04, 0.14))
        board["Lettering" + f] = gui


def saucer(ship, hull, material, trim, dome=GLASS, lamps=((1, 0.75, 0.45),)):
    ship.oval("Hull", HULL, 12.4, 3, hull, material)
    ship.disc("Trim", HULL, 12.9, 0.4, trim, "Metal")
    ship.disc("Belly", HULL - 1.35, 4.8, 0.5, trim, "Metal")
    if dome:
        ship.oval("Dome", HULL + 1.2, 5.6, 4, dome, "Glass", Transparency=0.3)
    ship.lamps(8, 5.3, HULL - 0.85, lamps)


def vulkar(s):
    lava = (1, 0.45, 0.1)
    saucer(s, (0.24, 0.2, 0.2), "Basalt", lava, dome=None, lamps=(lava, (1, 0.75, 0.2)))
    s.model["Trim"]["$properties"]["Material"] = "CrackedLava"
    for i, (d, h) in enumerate(((7.4, 1.3), (5.8, 1.3), (4.3, 1.3))):  # vulcãozinho no lugar da cabine
        s.disc("Cone", HULL + 1.5 + i * 1.1, d, h, (0.24 - i * 0.02, 0.18, 0.18), "Basalt")
    s.disc("Crater", HULL + 4.4, 3.2, 0.3, lava, "Neon")
    for i, (u, v, h) in enumerate(((1.9, 1.2, 2.6), (-1.4, 1.9, 3.2), (-2.1, -1, 2.2))):
        s.put("Drip", u * 1.15, HULL + 3.1, v * 1.15, (0.7, h, 0.5), lava, "Neon", yaw=math.degrees(math.atan2(u, v)), pitch=24)
    for u, y, d in ((0.3, 5.6, 1.5), (-0.5, 6.9, 1.9), (0.5, 8.3, 1.3)):
        s.ball("Smoke", u, HULL + y, 0, d, (0.42, 0.38, 0.38), Transparency=0.35)


def cryon(s):
    ice = (0.66, 0.88, 0.98)
    saucer(s, ice, "Ice", (0.3, 0.55, 0.78), lamps=((0.75, 0.95, 1), WHITE))
    s.oval("Snow", HULL + 1.05, 9.4, 1.7, WHITE, "Snow")
    for i, u, v, a in s.around(12, 5.9, 15):
        h = (1.9, 1.1, 2.6)[i % 3]
        s.put("Icicle", u, HULL - 0.2 - h / 2, v, (0.6, h, 0.6), ice, "Ice", yaw=a + 45)
        s.put("IcicleTip", u, HULL - 0.2 - h - 0.3, v, (0.3, 0.7, 0.3), WHITE, "Ice", yaw=a + 45)
    s.disc("Pole", HULL + 4, 0.35, 2.4, (0.85, 0.25, 0.25), "Metal")
    s.ball("PoleBall", 0, HULL + 5.4, 0, 1.1, (0.9, 0.24, 0.24))


def nebulon(s):
    violet = (0.42, 0.3, 0.66)
    saucer(s, violet, "Slate", (0.86, 0.6, 1), dome=(0.85, 0.55, 1), lamps=((1, 0.5, 0.95), (0.5, 0.85, 1)))
    for i, u, v, a in s.around(6, 5.2, 30):
        h = 2.8 if i % 2 else 1.9
        tone = ((1, 0.48, 0.95), (0.5, 0.85, 1), (0.75, 0.5, 1))[i % 3]
        s.put("Crystal", u, HULL + 1.1 + h / 3, v, (0.9, h, 0.9), tone, "Glass", yaw=a, pitch=-28, Transparency=0.1)
    s.put("Prism", 0, HULL + 1.9, 0, (1.7, 1.7, 1.7), (1, 0.72, 0.98), "Neon", yaw=45, pitch=35, roll=45)
    tilt = math.radians(-13)  # anel de planeta: o círculo inteiro gira em torno do eixo de quem olha
    for i, u, v, a in s.around(24, 7.7):
        t = math.radians(a)
        yaw, pitch, roll = euler((math.cos(tilt), -math.sin(tilt), math.sin(tilt), math.cos(tilt)), t)
        s.put("Halo", u * math.cos(tilt), HULL + 0.3 - u * math.sin(tilt), v, (2.1, 0.16, 0.8), (0.95, 0.85, 0.5), yaw=yaw, pitch=pitch, roll=roll)


def lanchonia(s):
    bun = (0.87, 0.58, 0.28)
    s.oval("Hull", HULL - 0.9, 11.4, 2.6, bun)
    s.disc("Patty", HULL + 0.1, 11.6, 0.9, (0.36, 0.2, 0.13), "Ground")
    s.put("Cheese", 0, HULL + 0.72, 0, (9.7, 0.3, 9.7), (1, 0.77, 0.2), yaw=22)
    for i, u, v, a in s.around(10, 5.7):
        s.put("Lettuce", u, HULL + 0.95 + (0.12 if i % 2 else -0.1), v, (4, 0.3, 1.9), (0.46, 0.75, 0.25), yaw=a, pitch=14 if i % 2 else -9)
    s.disc("Tomato", HULL + 1.35, 10.4, 0.5, (0.87, 0.2, 0.16))
    s.oval("BunTop", HULL + 1.7, 11.6, 5.8, mix(bun, WHITE, 0.08))
    for i, u, v, a in list(s.around(5, 1.7, 20)) + list(s.around(8, 3.7)):
        r = math.hypot(u, v)
        s.put("Seed", u, HULL + 1.7 + 2.9 * math.sqrt(1 - (r / 5.8) ** 2), v, (0.36, 0.24, 0.62), (1, 0.94, 0.76), yaw=a + 40, pitch=r * 7, oval=True)
    s.disc("Toothpick", HULL + 5.6, 0.24, 3, (0.85, 0.7, 0.45), "Wood")
    s.ball("Olive", 0, HULL + 6.6, 0, 1.3, (0.48, 0.6, 0.2))
    s.ball("OliveHole", 0, HULL + 6.6, 0.5, 0.55, (0.85, 0.2, 0.15))
    s.lamps(8, 4.6, HULL - 1.7, ((1, 0.8, 0.4),))


def banhonia(s):
    saucer(s, WHITE, "SmoothPlastic", (0.35, 0.75, 0.86), dome=None, lamps=((0.6, 0.93, 1), (1, 0.85, 0.3)))
    s.disc("Water", HULL + 1.3, 8.4, 0.5, (0.4, 0.8, 0.92), "Glass", Transparency=0.1)
    for i, u, v, _ in s.around(13, 4.6):
        s.ball("Foam", u, HULL + 1.5 + (i % 3) * 0.2, v, (1.9, 1.4, 1.6)[i % 3], WHITE)
    duck = (1, 0.82, 0.18)  # patinho de borracha pilotando
    s.put("Duck", 0, HULL + 2.5, -0.2, (3, 2.3, 3.7), duck, oval=True)
    s.ball("DuckHead", 0, HULL + 4.3, 0.9, 2.2, duck)
    s.put("DuckBeak", 0, HULL + 4.1, 2.15, (1.1, 0.45, 0.9), (0.97, 0.5, 0.14), oval=True)
    s.put("DuckTail", 0, HULL + 3.1, -2, (1, 0.9, 1.1), duck, pitch=40)
    for side in (-1, 1):
        s.ball("DuckEye", side * 0.6, HULL + 4.7, 1.75, 0.42, INK)
    for u, y, v, d in ((-3.4, 3.4, 1, 1.1), (3.2, 4.4, -0.6, 0.8), (2.4, 5.9, 0.8, 0.6), (-2.2, 5.4, -1.6, 0.9)):
        s.ball("Bubble", u, HULL + y, v, d, (0.8, 0.95, 1), "Glass", Transparency=0.45)


def recreio(s):
    saucer(s, (0.9, 0.24, 0.24), "SmoothPlastic", (1, 0.83, 0.25), lamps=((1, 0.95, 0.7),))
    s.model["Trim"]["$properties"]["Material"] = "SmoothPlastic"
    for i, u, v, a in s.around(20, 6.46):  # a borda é uma régua
        s.put("Tick", u, HULL + 0.2, v, (0.12, 0.05, 0.9 if i % 5 else 1.4), INK, yaw=a)
    for i, u, v, a in s.around(3, 4.7, 60):  # três lápis de pernas
        lean = dict(yaw=a, pitch=10)
        s.put("Pencil", u, 4.3, v, (0.85, 5.4, 0.85), ((1, 0.77, 0.2), (0.3, 0.66, 0.95), (0.4, 0.78, 0.4))[i], **lean)
        s.put("PencilWood", u * 1.1, 1.5, v * 1.1, (0.6, 0.6, 0.6), (0.93, 0.78, 0.56), **lean)
    s.disc("Leaf", HULL + 3.6, 0.35, 1.5, (0.4, 0.27, 0.16), "Wood")  # e o casco é uma maçã
    s.put("LeafBlade", 0.9, HULL + 4.2, 0, (1.9, 0.3, 0.95), (0.4, 0.75, 0.3), roll=24, oval=True)
    s.put("Book", 0, HULL + 1.5, 0, (2.2, 0.5, 1.7), (0.2, 0.46, 0.86), yaw=18)
    s.put("BookPages", 0, HULL + 1.9, 0, (2, 0.35, 1.55), WHITE, yaw=18)


def pixelonia(s):
    green, dark = (0.42, 0.85, 0.3), (0.2, 0.5, 0.2)
    rows = ["..#.....#..", "...#...#...", "..#######..", ".##.###.##.", "###########", "#.#######.#", "#.#.....#.#"]  # invasor visto de frente
    cell = 1.15
    for r, row in enumerate(rows):
        c = 0
        while c < len(row):
            if row[c] == "#":
                end = c
                while end + 1 < len(row) and row[end + 1] == "#":
                    end += 1
                w = end - c + 1
                s.put("Pixel", ((c + end) / 2 - 5) * cell, HULL + 4.4 - r * cell, 0, (w * cell, cell, 3.4 if 1 < r < 5 else 1.6), green)
                c = end
            c += 1
    for side in (-1, 1):
        s.put("Eye", side * 2 * cell, HULL + 0.95, 1.4, (cell, cell, 0.5), (1, 0.95, 0.4), "Neon")
    s.put("Slab", 0, HULL - 0.4, 0, (9.2, 0.6, 9.2), dark)
    s.put("SlabWide", 0, HULL - 0.9, 0, (11.4, 0.6, 7), green)
    s.put("SlabDeep", 0, HULL - 0.95, 0, (7, 0.6, 11.4), green)
    for u, v in ((4.6, 2.4), (-4.6, 2.4), (4.6, -2.4), (-4.6, -2.4), (2.4, 4.6), (-2.4, 4.6), (2.4, -4.6), (-2.4, -4.6)):
        s.put("Lamp", u, HULL - 1.4, v, (0.7, 0.5, 0.7), (1, 0.45, 0.4) if u * v > 0 else (0.35, 0.8, 1), "Neon")


def pijamia(s):
    pillow = (0.7, 0.64, 0.95)
    s.put("Hull", 0, HULL, 0, (12.4, 3.6, 12.4), pillow, "Fabric", oval=True)
    s.disc("Trim", HULL, 12.6, 0.35, WHITE, "Fabric")
    for i, u, v, a in s.around(4, 6.6, 45):  # borlas do travesseiro
        s.ball("Tassel", u, HULL - 0.1, v, 1.2, (1, 0.87, 0.52), "Fabric")
        s.put("TasselTail", u * 1.04, HULL - 1.2, v * 1.04, (0.7, 1.5, 0.7), (1, 0.87, 0.52), "Fabric", yaw=a)
    s.oval("Moon", HULL + 1.6, 5.4, 4.2, (1, 0.93, 0.68), "SmoothPlastic")
    for side in (-1, 1):  # cochilando
        s.put("Lid", side * 1, HULL + 2.4, 2.35, (0.85, 0.16, 0.2), INK, pitch=-18, roll=side * 10)
    for i, (d, u) in enumerate(((4.2, 0), (3.3, 0.15), (2.4, 0.5), (1.5, 1.05), (0.9, 1.7))):  # gorro que cai para o lado
        s.disc("Cap", HULL + 3.5 + i * 0.85, d, 0.95, ((0.4, 0.5, 0.88), WHITE)[i % 2], "Fabric", u=u)
    s.ball("Pompom", 2.6, HULL + 6.8, 0, 1.2, WHITE, "Fabric")
    s.lamps(8, 4.9, HULL - 1.25, ((1, 0.88, 0.5), (0.75, 0.7, 1)))


def festolandia(s):
    pink, cream = (1, 0.55, 0.7), (1, 0.95, 0.85)
    s.oval("Hull", HULL - 0.9, 12.4, 2.2, (0.95, 0.75, 0.25), "Metal")  # o prato do bolo
    s.disc("Cake", HULL + 0.6, 9.6, 2.2, pink)
    s.disc("Icing", HULL + 1.8, 9.9, 0.5, cream)
    for i, u, v, a in s.around(14, 4.75):
        s.put("Drop", u, HULL + 1.25 - (i % 3) * 0.2, v, (0.95, 1.2 + (i % 3) * 0.4, 0.5), cream, yaw=a, oval=True)
    s.disc("CakeTop", HULL + 2.9, 6, 1.9, (0.6, 0.85, 0.92))
    s.disc("IcingTop", HULL + 3.95, 6.3, 0.4, cream)
    for i, u, v, _ in s.around(5, 2):
        s.disc("Candle", HULL + 4.9, 0.4, 1.7, ((0.94, 0.27, 0.36), (0.2, 0.7, 0.7), (1, 0.76, 0.2))[i % 3], u=u, v=v)
        s.put("Flame", u, HULL + 6.1, v, (0.45, 0.85, 0.45), (1, 0.8, 0.3), "Neon", oval=True)
    s.ball("Cherry", 0, HULL + 4.7, 0, 1.3, (0.85, 0.12, 0.18))
    s.lamps(10, 5.2, HULL - 1.5, ((1, 0.3, 0.4), (0.3, 0.85, 0.85), (1, 0.8, 0.3)))


def brainrot(s):
    pink, gold, magenta = (1, 0.56, 0.74), (0.98, 0.76, 0.2), (0.78, 0.3, 0.62)
    saucer(s, pink, "SmoothPlastic", gold, dome=None, lamps=(gold, (0.4, 0.9, 1), magenta))
    s.oval("Top", HULL + 0.9, 8, 2.2, mix(pink, WHITE, 0.3))
    w, t = 2.1, 0.8  # o 67 de pé, em cima do casco
    y = HULL + 1.9
    six = [(-1, 0, "v2"), (0, 0, "h"), (0, 1, "h"), (0, 2, "h"), (1, 0, "v")]
    for u, row, kind in six:
        if kind == "h":
            s.put("Six", -2, y + row * w, 0, (w + t, t, 1.4), gold)
        else:
            h = w * 2 if kind == "v2" else w
            s.put("Six", -2 + u * w / 2, y + h / 2, 0, (t, h, 1.4), gold)
    s.put("Seven", 2, y + 2 * w, 0, (w + t, t, 1.4), magenta)
    s.put("Seven", 1.95, y + w - 0.1, 0, (t, w * 2.1, 1.4), magenta, roll=22)
    for side in (-1, 1):  # olhos no casco e as mãos do gesto
        s.ball("Eye", side * 1.7, HULL + 0.55, 5.1, 1.5, WHITE)
        s.ball("Pupil", side * 1.6, HULL + 0.55, 5.72, 0.7, INK)
        s.put("Arm", side * 6.9, HULL + (0.9 if side > 0 else 0.1), 1, (2, 0.6, 0.6), mix(pink, WHITE, 0.2), roll=side * 20)
        s.put("Hand", side * 8, HULL + (1.4 if side > 0 else 0.5), 1, (1.3, 0.5, 1.5), WHITE, oval=True)


SHIPS = {"Vulkar": vulkar, "Cryon": cryon, "Nebulon": nebulon, "Lanchonia": lanchonia, "Banhonia": banhonia, "Recreio": recreio,
         "Pixelonia": pixelonia, "Pijamia": pijamia, "Festolandia": festolandia, "Brainrot": brainrot}


def link(file, tag):
    path = os.path.join(WORLD, file)
    with open(path, encoding="utf-8") as fh:
        world = json.load(fh)
    if world["tree"].get("PetShop") == {"$path": tag}:
        return
    world["tree"]["PetShop"] = {"$path": tag}
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(world, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


def main():
    for pid, build in SHIPS.items():
        ship = Ship(pid)
        base(ship, pid)
        build(ship)
        tag = f"pets-{pid.lower()}.project.json"
        with open(os.path.join(WORLD, tag), "w", encoding="utf-8") as fh:
            json.dump({"name": "pets", "tree": ship.model}, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        link(f"planet-{pid.lower()}.project.json", tag)
        print(pid, ship.at, len(ship.model) - 1, "peças")


if __name__ == "__main__":
    main()
