#!/usr/bin/env python3
"""Gera os três OVNIs de pets de cada mundo: pequeno, médio e grande.

A base é a mesma em todos, para o jogador reconhecer de longe: plataforma redonda,
ovo flutuando num facho de luz, nave em cima e balcão na frente. A nave é de cada
mundo: ovo frito, hambúrguer e banquete em Lanchônia; almofada, nuvem e cama em
Pijâmia... Cada uma vende um ovo (Ship, em Config.Eggs), de onde saem nome e cor.
O servidor põe o prompt OpenPets em Terminal; os lugares estão em planet_layout
(PETS, PETS_SMALL e PETS_BIG). O médio de Terra Nova está em terra-nova.project.json.
Saída: src/world/pets-<mundo>[-pequeno|-grande].project.json, ligados em cada mundo
como PetShop, PetShopSmall e PetShopBig.
Uso (na raiz do projeto): python3 tools/build_ovnis.py && python3 tools/fechar_cenario.py
"""
import json, math, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import planet_layout
from build_planets import Planet, WORLD, facing, hexc, label, light, mix, udim2

IRON, BONE, INK = (0.2, 0.2, 0.23), (0.93, 0.89, 0.79), (0.13, 0.1, 0.14)
WHITE, GLASS = (0.98, 0.98, 0.97), (0.62, 0.86, 0.95)
HULL = 8.2  # altura do meio do casco (médio)
LOW, HIGH = 6.2, 12  # e dos outros dois
GOLD, WOOD = (0.98, 0.76, 0.2), (0.55, 0.38, 0.22)
# plataforma, material e borda de cada mundo
LOOK = {
    "TerraNova": ((0.51, 0.49, 0.46), "Concrete", (0.9, 0.4, 0.11)),
    "Vulkar": ((0.2, 0.17, 0.17), "Basalt", (0.95, 0.4, 0.12)),
    "Cryon": ((0.78, 0.88, 0.95), "Ice", (0.3, 0.6, 0.85)),
    "Nebulon": ((0.24, 0.19, 0.33), "Slate", (0.7, 0.45, 0.95)),
    "Lanchonia": ((0.95, 0.92, 0.85), "SmoothPlastic", (0.86, 0.2, 0.16)),
    "Banhonia": ((0.96, 0.99, 1), "Marble", (0.2, 0.62, 0.78)),
    "Recreio": ((0.86, 0.72, 0.5), "WoodPlanks", (0.2, 0.46, 0.86)),
    "Pixelonia": ((0.2, 0.22, 0.28), "SmoothPlastic", (0.36, 0.76, 0.24)),
    "Pijamia": ((0.86, 0.83, 0.96), "Fabric", (0.45, 0.4, 0.78)),
    "Festolandia": ((0.99, 0.95, 0.88), "SmoothPlastic", (0.94, 0.27, 0.36)),
    "Brainrot": ((0.96, 0.86, 0.72), "Sandstone", (0.78, 0.3, 0.62)),
}


def catalogue():
    """(mundo, OVNI) -> (nome, cor) do ovo, lido de Config.Eggs."""
    path = os.path.join(os.path.dirname(WORLD), "shared", "MiningConfig.luau")
    with open(path, encoding="utf-8") as fh:
        rows = re.findall(r'Name = "([^"]+)", Price = \d+, Color = "(#\w+)",(?: Zone = "(\w+)",)? Ship = "(\w+)"', fh.read())
    return {(zone or "TerraNova", ship): (name, color) for name, color, zone, ship in rows}


EGGS = catalogue()


def look(pid, group):
    """Ovo, cor, plataforma, material e borda. Cor quase branca puxa para a da borda: em Neon ela estoura."""
    (egg, tint), (deck, deck_mat, rim) = EGGS[pid, group], LOOK[pid]
    tint = hexc(tint)
    return egg, mix(tint, rim, 0.45) if min(tint) > 0.65 else tint, deck, deck_mat, rim


class Ship:
    """Peças em coordenadas locais: u = direita de quem olha, v = na direção de quem olha."""

    def __init__(self, pid, group="PetShop"):
        spots = {"PetShop": planet_layout.PETS, "PetShopSmall": planet_layout.PETS_SMALL, "PetShopBig": planet_layout.PETS_BIG,
                 "FusionMachine": planet_layout.FUSION}[group]
        self.pl, self.at, self.group = Planet(pid), spots[pid], group
        pad = (0, 0) if pid == "TerraNova" else planet_layout.LAYOUT[pid]["pad"]
        self.yaw = facing(self.at[0], self.at[1], *pad)
        self.model = {"$className": "Model"}

    def put(self, name, u, y, v, size, color, material="SmoothPlastic", yaw=0, pitch=0, roll=0, solid=False, shape=None, oval=False, **extra):
        s, c = math.sin(math.radians(self.yaw)), math.cos(math.radians(self.yaw))
        x, z = self.at[0] - c * u - s * v, self.at[1] + s * u - c * v
        i, key = 1, name
        while key in self.model:
            i += 1
            key = f"{name}{i}"
        node = self.pl.part(self.group + "/" + key, (x, y, z), size, color, material, orient=(pitch, self.yaw + yaw, roll),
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


def board(ship, at, size, rim, title, egg):
    """Placa de duas faces, presa num poste ao lado: o que é (egg = segunda linha, menor)."""
    u, y, v = at
    ship.put("SignPost", u, y / 2 + 0.3, v - 0.35, (0.5, y, 0.5), IRON, "Metal", solid=True, CanQuery=False)
    plate = ship.put("SignBoard", u, y, v, (size[0], size[1], 0.3), BONE, roll=-3)
    for f in ("Front", "Back"):
        gui = {"$className": "SurfaceGui", "$properties": {"Face": f, "SizingMode": "PixelsPerStud", "PixelsPerStud": 40, "MaxDistance": 150, "LightInfluence": 0.3}}
        gui["Title"] = label(title, INK, udim2(1, 0, 0.56, 0), pad=(0.05, 0.05, 0.1, 0.02))
        gui["Egg"] = label(egg, mix(rim, INK, 0.25), udim2(1, 0, 0.42, 0), pos=udim2(0, 0, 0.54, 0), pad=(0.05, 0.05, 0.04, 0.14))
        plate["Lettering" + f] = gui


def small_base(ship, pid):
    egg, tint, deck, deck_mat, rim = look(pid, ship.group)
    ship.disc("Deck", 0.68, 8.8, 0.4, deck, deck_mat, solid=True, CanQuery=False)
    ship.disc("Ring", 0.9, 4.4, 0.1, tint, "Neon")
    ship.disc("RingInside", 0.93, 3.8, 0.1, deck, deck_mat)
    ship.disc("Beam", 2.9, 3, 4, tint, Transparency=0.82)
    ship.put("Egg", 0, 2.7, 0, (1.6, 2.1, 1.6), mix(tint, WHITE, 0.12), oval=True)["Light"] = light(tint, 1, 12)
    ship.put("EggBand", 0, 2.6, 0, (1.7, 0.5, 1.7), mix(tint, WHITE, 0.62), oval=True)
    ship.put("Terminal", 0, 1.7, 3.6, (2.4, 1.8, 1.1), IRON, "Metal", solid=True)
    ship.put("TerminalScreen", 0, 1.95, 4.18, (1.9, 0.8, 0.12), tint, "Neon")
    board(ship, (-3.9, 3.9, 2.8), (3.7, 1.8), rim, "OVNI PEQUENO", egg)


def big_base(ship, pid):
    egg, tint, deck, deck_mat, rim = look(pid, ship.group)
    ship.disc("Rim", 0.62, 19.6, 0.3, rim, solid=True, CanQuery=False)
    ship.disc("Deck", 0.74, 18.2, 0.4, deck, deck_mat, solid=True, CanQuery=False)
    ship.disc("Ring", 0.97, 9.4, 0.1, tint, "Neon")
    ship.disc("RingInside", 1, 8.4, 0.1, deck, deck_mat)
    ship.disc("Beam", 5.6, 6.4, 9, tint, Transparency=0.82)
    ship.put("Egg", 0, 4.6, 0, (3.4, 4.5, 3.4), mix(tint, WHITE, 0.12), oval=True)["Light"] = light(tint, 1.6, 24)
    ship.put("EggBand", 0, 4.4, 0, (3.56, 1, 3.56), mix(tint, WHITE, 0.62), oval=True)
    ship.put("Terminal", 0, 1.95, 7.6, (4.2, 2.1, 1.5), IRON, "Metal", solid=True)
    ship.put("TerminalTop", 0, 3.1, 7.7, (4.6, 0.25, 2), rim, pitch=-12)
    ship.put("TerminalScreen", 0, 2.25, 8.4, (3.4, 0.9, 0.12), tint, "Neon")
    board(ship, (-8, 6.8, 5.6), (6.6, 3), rim, "OVNI GRANDE", egg)


def base(ship, pid):
    egg, tint, deck, deck_mat, rim = look(pid, ship.group)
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
    board(ship, (-6, 6, 4.75), (5.4, 2.5), rim, "OVNI MÉDIO", egg)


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


# ---------- Pequenos ----------
def pet_terranova(s):
    blue = (0.33, 0.71, 1)  # disco com orelhas de gato: é dele que sai o primeiro pet
    s.oval("Hull", LOW, 6.8, 2.4, blue)
    s.disc("Trim", LOW, 7.1, 0.35, (0.9, 0.4, 0.11), "Metal")
    s.oval("Dome", LOW + 0.9, 3.4, 2.8, GLASS, "Glass", Transparency=0.3)
    for side in (-1, 1):
        s.put("Ear", side * 2.1, LOW + 0.95, 0.4, (1.7, 1.7, 0.7), blue, roll=45)
        s.put("EarInside", side * 2.1, LOW + 1.05, 0.78, (0.9, 0.9, 0.2), (1, 0.66, 0.74), roll=45)
        s.ball("Eye", side * 1.1, LOW + 0.35, 3, 0.75, (1, 0.93, 0.55), "Neon")
        s.put("Whisker", side * 2.7, LOW - 0.35, 2.3, (1.8, 0.1, 0.1), WHITE, roll=side * 8, yaw=side * 20)
    s.ball("Nose", 0, LOW - 0.05, 3.4, 0.45, (1, 0.55, 0.65))
    s.put("Tail", 1.2, LOW + 1.4, -2.9, (0.6, 2.8, 0.6), blue, roll=-24, pitch=-14)


def ember(s):
    lava = (1, 0.45, 0.1)
    s.oval("Hull", LOW, 6.6, 3, (0.22, 0.18, 0.18), "Basalt")
    s.disc("Crack", LOW, 6.75, 0.4, lava, "CrackedLava")
    s.oval("Coals", LOW + 1.1, 4.6, 1.6, (0.95, 0.32, 0.1), "Neon")
    for u, v, h, lean in ((0, 0, 3.6, 0), (-1.3, 0.4, 2.3, 14), (1.3, 0.2, 2.6, -14)):  # brasa acesa
        s.put("Flame", u, LOW + 1.5 + h / 2, v, (1.7 if u == 0 else 1.1, h, 1.4), lava, "Neon", roll=lean, oval=True)
    s.put("FlameCore", 0, LOW + 2.7, 0.55, (0.95, 2, 0.95), (1, 0.85, 0.3), "Neon", oval=True)
    s.lamps(4, 2.7, LOW - 0.9, ((1, 0.75, 0.2),), 0.7)


def snowman(s):
    s.oval("Hull", LOW - 0.2, 6.8, 2.2, (0.66, 0.88, 0.98), "Ice")
    s.ball("Body", 0, LOW + 1.7, 0, 3.6, WHITE, "Snow")
    s.disc("Scarf", LOW + 3.25, 2.5, 0.5, (0.86, 0.2, 0.22), "Fabric")
    s.put("ScarfTail", 0.8, LOW + 2.4, 1.6, (0.6, 1.7, 0.25), (0.86, 0.2, 0.22), "Fabric", roll=-8)
    s.ball("Head", 0, LOW + 4.3, 0, 2.5, WHITE, "Snow")
    s.put("Carrot", 0, LOW + 4.3, 1.7, (0.45, 0.45, 1.5), (1, 0.52, 0.12), oval=True)
    for side in (-1, 1):
        s.ball("Eye", side * 0.5, LOW + 4.8, 1.05, 0.35, INK)
    s.disc("HatBrim", LOW + 5.4, 2.6, 0.25, INK, "Fabric")
    s.disc("Hat", LOW + 6.2, 1.7, 1.5, INK, "Fabric")
    s.lamps(4, 2.8, LOW - 0.9, ((0.75, 0.95, 1),), 0.7)


def ringed(s):
    s.ball("Hull", 0, LOW + 0.8, 0, 4.8, (0.5, 0.38, 0.78), "Slate")
    s.put("Band", 0, LOW + 0.9, 0, (4.95, 1, 4.95), (0.86, 0.6, 1), roll=-16, oval=True)
    s.put("Halo", 0, LOW + 0.8, 0, (0.16, 8.4, 8.4), (0.95, 0.85, 0.5), "Glass", roll=74, shape="Cylinder", Transparency=0.25)
    s.ball("Moon", 3.2, LOW + 3, 0.8, 1.1, (0.86, 0.85, 0.9), "Slate")
    s.ball("Moon", -3, LOW - 0.6, 1.8, 0.8, (1, 0.55, 0.9), "Neon")
    for u, y in ((-0.9, 1.9), (0.9, 0.1)):
        s.put("Crater", u, LOW + y, 2.05, (0.9, 0.9, 0.4), (0.4, 0.28, 0.62), oval=True)


def fried_egg(s):
    iron = (0.17, 0.17, 0.19)
    s.disc("Pan", LOW - 0.1, 7.2, 1, iron, "Metal")
    s.disc("PanInside", LOW + 0.42, 6.5, 0.1, (0.28, 0.28, 0.3), "Metal")
    s.put("Handle", 5.3, LOW + 0.15, 0, (4, 0.5, 1), WOOD, "Wood", roll=6)
    s.put("White", -0.3, LOW + 0.6, 0, (5, 0.7, 4.6), WHITE, oval=True)
    s.put("WhiteDrop", 1.6, LOW + 0.58, 1.2, (2.8, 0.55, 2.5), WHITE, oval=True)
    s.put("Yolk", -0.4, LOW + 0.95, 0, (2.4, 1.7, 2.4), (1, 0.74, 0.12), oval=True)
    s.put("YolkShine", -0.8, LOW + 1.6, 0.5, (0.6, 0.3, 0.5), (1, 0.95, 0.7), oval=True)
    for u, v in ((1.4, -0.9), (0.9, 1.9), (-2.1, 1)):
        s.put("Pepper", u, LOW + 0.95, v, (0.22, 0.1, 0.22), INK)
    s.lamps(4, 2.5, LOW - 0.8, ((1, 0.45, 0.2),), 0.7)


def soap(s):
    pink = (0.98, 0.66, 0.78)
    s.oval("Dish", LOW - 0.3, 7.4, 1.5, (0.35, 0.75, 0.86))
    s.put("Soap", 0, LOW + 1, 0, (3.2, 1.7, 3.4), pink)
    for side in (-1, 1):
        s.disc("SoapEnd", LOW + 1, 3.4, 1.7, pink, u=side * 1.6)
    s.put("Stamp", 0, LOW + 1.86, 0, (3.4, 0.16, 1.8), mix(pink, WHITE, 0.55), oval=True)
    for u, y, v, d in ((-2.2, 2.1, 0.9, 1.4), (-1.1, 2.3, 1.4, 0.9), (2.4, 1.9, 0.6, 1.2), (1.9, 3.2, 0, 0.8), (-2.7, 3.6, 0.2, 0.7)):
        s.ball("Bubble", u, LOW + y, v, d, (0.84, 0.96, 1), "Glass", Transparency=0.35)
    s.lamps(4, 2.6, LOW - 1, ((0.6, 0.93, 1),), 0.7)


def eraser(s):
    c, t = math.cos(math.radians(9)), math.sin(math.radians(9))
    for name, u, size, tone in (("Pink", 2, (2.6, 2.3, 3), (0.95, 0.56, 0.65)), ("Sleeve", 0, (2.2, 2.5, 3.2), WHITE), ("Blue", -2, (2.6, 2.3, 3), (0.28, 0.5, 0.86))):
        s.put(name, u * c, LOW + 0.5 + u * t, 0, size, tone, roll=9)
    s.put("Stripe", 0, LOW + 0.5, 0, (0.7, 2.56, 3.26), (0.2, 0.46, 0.86), roll=9)
    for side in (-1, 1):  # lápis no lugar dos esquis
        s.put("Pencil", 0, LOW - 1.35, side * 1.3, (6.4, 0.55, 0.55), (1, 0.77, 0.2))
        s.put("PencilTip", 3.5, LOW - 1.35, side * 1.3, (0.6, 0.35, 0.35), (0.93, 0.78, 0.56))
    for u, y, v in ((3.6, 2.6, 0.6), (2.8, 3.2, -0.4), (3.9, 1.6, -0.6)):
        s.put("Crumb", u, LOW + y, v, (0.35, 0.3, 0.3), (0.95, 0.56, 0.65), yaw=30, roll=20)


def pixels(s, rows, cell, top, depth, tones):
    for r, row in enumerate(rows):
        c = 0
        while c < len(row):
            end = c
            while end + 1 < len(row) and row[end + 1] == row[c]:
                end += 1
            if row[c] != ".":
                s.put("Pixel", ((c + end) / 2 - (len(row) - 1) / 2) * cell, top - r * cell, 0, ((end - c + 1) * cell, cell, depth), tones[row[c]])
            c = end + 1


def heart(s):
    red = (0.95, 0.26, 0.34)  # a vida que sobrou do jogo
    pixels(s, [".##.##.", "#o#####", "#######", ".#####.", "..###..", "...#..."], 0.95, LOW + 3.6, 1.8, {"#": red, "o": WHITE})
    s.put("Slab", 0, LOW - 1.6, 0, (5.6, 0.5, 3.6), (0.2, 0.5, 0.2))
    s.put("SlabDeep", 0, LOW - 1.65, 0, (3.6, 0.5, 5.6), (0.42, 0.85, 0.3))
    for u, v in ((2.2, 1.2), (-2.2, 1.2)):
        s.put("Lamp", u, LOW - 2, v, (0.6, 0.4, 0.6), (1, 0.95, 0.4), "Neon")


def cloud(s):
    puff = (0.97, 0.95, 1)
    for u, y, v, w, h in ((0, 0.2, 0, 5.2, 3.6), (-2.5, -0.1, 0.2, 3.4, 2.5), (2.5, -0.1, 0.1, 3.4, 2.6), (-0.9, 1.4, -0.2, 3.2, 2.8), (1.2, 1.1, -0.4, 2.8, 2.4)):
        s.put("Hull", u, LOW + y, v, (w, h, w * 0.95), puff, "Fabric", oval=True)
    for side in (-1, 1):
        s.put("Lid", side * 0.95, LOW + 0.5, 2.42, (0.8, 0.16, 0.2), INK, roll=side * 10)
        s.put("Cheek", side * 1.5, LOW, 2.2, (0.7, 0.42, 0.3), (1, 0.66, 0.76), oval=True)
    lilac = (0.55, 0.47, 0.95)  # o "Z" do cochilo
    s.put("Snore", 2.9, LOW + 4.5, 0, (1.7, 0.4, 0.4), lilac)
    s.put("Snore", 2.9, LOW + 3.75, 0, (0.4, 1.9, 0.4), lilac, roll=-42)
    s.put("Snore", 2.9, LOW + 3, 0, (1.7, 0.4, 0.4), lilac)


def party_hat(s):
    tones = ((0.94, 0.27, 0.36), (1, 0.79, 0.24))
    s.oval("Hull", LOW - 0.1, 6.8, 2.2, (0.21, 0.76, 0.69))
    s.disc("Brim", LOW + 0.9, 5.2, 0.5, (1, 0.95, 0.85))
    for i in range(5):  # chapéu de papel
        s.disc("Hat", LOW + 1.6 + i * 1.05, 4.6 - i * 0.92, 1.08, tones[i % 2])
    s.ball("Pompom", 0, LOW + 6.9, 0, 1.4, WHITE, "Fabric")
    for i, u, v, a in s.around(7, 3.9, 20):
        s.put("Confetti", u, LOW + 1.4 + (i * 1.7) % 3.4, v, (0.55, 0.35, 0.1), ((1, 0.48, 0.72), (0.31, 0.53, 0.94), (1, 0.79, 0.24))[i % 3], yaw=a, roll=i * 50)
    s.lamps(4, 2.7, LOW - 0.9, ((1, 0.8, 0.3),), 0.7)


def sneaker(s):
    pink, magenta = (1, 0.56, 0.74), (0.78, 0.3, 0.62)  # tênis alado, visto de lado
    s.put("Sole", 0, LOW - 0.9, 0, (7.4, 0.8, 2.8), WHITE)
    s.put("SoleStripe", 0, LOW - 0.85, 0, (7.45, 0.25, 2.85), magenta)
    s.put("Toe", 2.3, LOW, 0, (3, 2.4, 2.7), WHITE, oval=True)
    s.put("Body", -0.4, LOW + 0.5, 0, (4.4, 2, 2.4), pink, roll=-12)
    s.put("Ankle", -2.3, LOW + 1.4, 0, (2.6, 3.4, 2.4), pink)
    s.put("Collar", -2.3, LOW + 3.1, 0, (2.8, 0.5, 2.6), magenta)
    for i in range(3):
        s.put("Lace", 0.1 + i * 0.75, LOW + 1.55 - i * 0.22, 0, (0.3, 0.25, 2.1), WHITE, roll=-12)
    for side in (-1, 1):
        s.put("Wing", -3.2, LOW + 1.9, side * 2, (3, 0.35, 1.5), (0.99, 0.97, 0.9), roll=-28, yaw=side * 24, oval=True)
        s.put("WingTip", -4.1, LOW + 2.7, side * 2.5, (2.2, 0.3, 1.1), (0.99, 0.97, 0.9), roll=-40, yaw=side * 24, oval=True)
    s.put("Logo", -0.7, LOW + 0.6, 1.24, (1.9, 0.4, 0.12), GOLD, roll=14)


# ---------- Grandes ----------
def mothership(s, hull, material, trim, lamps, trim_mat="Metal"):
    s.oval("Hull", HIGH, 17, 3.8, hull, material)
    s.disc("Trim", HIGH, 17.6, 0.5, trim, trim_mat)
    s.disc("Belly", HIGH - 1.75, 7, 0.6, trim, trim_mat)
    s.lamps(8, 7.3, HIGH - 1.05, lamps, 1.1)


def supernova(s):
    orange, flame = (0.9, 0.4, 0.11), (1, 0.6, 0.18)
    mothership(s, (0.87, 0.84, 0.78), "Metal", orange, ((1, 0.75, 0.45),))
    s.disc("Halo", HIGH + 0.5, 20, 0.25, (0.13, 0.62, 0.7), "Metal")
    s.disc("Collar", HIGH + 2, 8, 1.4, (0.2, 0.22, 0.25), "Metal")
    s.ball("Core", 0, HIGH + 6.2, 0, 4.6, flame, "Neon")  # a estrela explodindo
    s.ball("CoreHeart", 0, HIGH + 6.2, 0.5, 4.1, (1, 0.86, 0.45), "Neon")
    for i in range(10):
        a = math.radians(i * 36)
        long = 3 if i % 2 == 0 else 1.8
        r = 2.7 + long / 2
        s.put("Ray", math.sin(a) * r, HIGH + 6.2 + math.cos(a) * r, 0, (0.75, long, 0.75), flame if i % 2 == 0 else (1, 0.86, 0.45), roll=-i * 36)
    for _, u, v, a in s.around(3, 6.4, 60):
        s.put("Fin", u, HIGH + 2, v, (0.5, 3.2, 3), orange, "Metal", yaw=a, pitch=-18)


def eruption(s):
    lava, rock = (1, 0.45, 0.1), (0.22, 0.18, 0.18)
    mothership(s, rock, "Basalt", lava, (lava, (1, 0.75, 0.2)), "CrackedLava")
    s.disc("Cone", HIGH + 2, 8.4, 2, rock, "Basalt")
    s.disc("ConeTop", HIGH + 3.8, 6.2, 1.8, (0.18, 0.15, 0.15), "Basalt")
    s.disc("Jet", HIGH + 6.2, 2.6, 3.4, lava, "Neon")
    s.oval("JetTop", HIGH + 8, 2.2, 3.4, (1, 0.85, 0.3), "Neon")
    for i, u, v, a in s.around(6, 1, 30):  # chafariz de lava: sobe, abre e cai
        s.put("Spout", u * 1.5, HIGH + 8.1, v * 1.5, (0.9, 2.6, 0.7), lava if i % 2 else (1, 0.62, 0.16), "Neon", yaw=a, pitch=34)
        s.put("SpoutFall", u * 3.1, HIGH + 8.2, v * 3.1, (0.8, 2.2, 0.6), lava, "Neon", yaw=a, pitch=-28)
    for i, u, v, a in s.around(8, 6.9, 22):  # coroa de pedra, com a ponta acesa
        h = 4.2 if i % 2 else 3
        s.put("Spike", u, HIGH + 0.9 + h / 3, v, (1.2, h, 1.2), rock if i % 2 else lava, "Basalt" if i % 2 else "CrackedLava", yaw=a, pitch=-24)
    for u, y, v, d in ((3.4, 8.2, 1, 1.1), (-3.6, 7.6, 0.6, 0.9), (-2.6, 10.6, 0, 0.8), (2.9, 11.2, -0.4, 0.7)):
        s.ball("Bomb", u, HIGH + y, v, d, rock, "Basalt")


def snowglobe(s):
    ice = (0.66, 0.88, 0.98)
    mothership(s, ice, "Ice", (0.3, 0.55, 0.78), ((0.75, 0.95, 1), WHITE))
    s.disc("Stand", HIGH + 2, 10.4, 1.5, WOOD, "Wood")
    s.disc("StandTrim", HIGH + 2.9, 9.8, 0.4, GOLD, "Metal")
    s.oval("Snow", HIGH + 3.3, 9, 2.4, WHITE, "Snow")
    s.put("Cabin", -1.3, HIGH + 5.1, 0.6, (2.6, 1.9, 2.4), (0.62, 0.3, 0.2), "Wood")
    s.put("Roof", -1.3, HIGH + 6, 0.6, (2.2, 2.2, 2.8), WHITE, "Snow", roll=45)
    s.put("Window", -1.3, HIGH + 5, 1.85, (0.8, 0.8, 0.1), (1, 0.8, 0.35), "Neon")
    for i, d in enumerate((2.8, 2.1, 1.3)):  # pinheirinho
        s.disc("Pine", HIGH + 4.9 + i * 1.05, d, 1.1, (0.2, 0.52, 0.34), "Fabric", u=2, v=-0.4)
    s.ball("Globe", 0, HIGH + 6.6, 0, 10.2, (0.85, 0.95, 1), "Glass", Transparency=0.78)
    for u, y, v in ((-2.6, 8.8, 1), (0.6, 9.8, 0.6), (2.9, 8.2, 1.4), (-0.6, 7.9, 2.4), (1.4, 6.7, 2.6)):
        s.ball("Flake", u, HIGH + y, v, 0.42, WHITE)


def eclipse(s):
    gold = (1, 0.72, 0.28)
    mothership(s, (0.3, 0.22, 0.48), "Slate", (0.86, 0.6, 1), ((1, 0.5, 0.95), (0.5, 0.85, 1)))
    up = HIGH + 7
    s.put("Corona", 0, up, -0.8, (0.4, 11, 11), gold, "Neon", yaw=90, shape="Cylinder", Transparency=0.45)
    s.put("CoronaIn", 0, up, -0.5, (0.4, 9.8, 9.8), (1, 0.9, 0.62), "Neon", yaw=90, shape="Cylinder")
    s.ball("DarkMoon", 0, up, 0, 8.6, (0.09, 0.07, 0.13), "Slate")
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        s.put("Ray", math.sin(a) * 6.6, up + math.cos(a) * 6.6, -0.8, (0.6, 2.4 if i % 2 else 1.5, 0.4), gold, "Neon", roll=-(i * 45 + 22.5))
    for i, u, v, a in s.around(4, 6.8, 45):
        s.put("Crystal", u, HIGH + 2, v, (1.2, 3.4, 1.2), ((1, 0.48, 0.95), (0.5, 0.85, 1))[i % 2], "Glass", yaw=a, pitch=-26, Transparency=0.1)


def banquet(s):
    silver, crust = (0.83, 0.85, 0.88), (0.89, 0.6, 0.24)
    mothership(s, (0.86, 0.2, 0.16), "SmoothPlastic", silver, ((1, 0.8, 0.4),))
    s.disc("Tray", HIGH + 1.1, 15.6, 0.5, silver, "Metal")
    s.oval("Cloche", HIGH + 2.8, 9.8, 8, silver, "Metal")  # a tampa do prato do dia
    s.disc("ClocheRim", HIGH + 1.7, 10.2, 0.6, GOLD, "Metal")
    s.ball("Knob", 0, HIGH + 7.2, 0, 1.4, GOLD, "Metal")
    for i, u, v, _ in s.around(4, 6.4, 48):
        s.put("Coxinha", u, HIGH + 2, v, (1.9, 1.7, 1.9), crust, oval=True)
        s.put("CoxinhaTip", u, HIGH + 2.8, v, (0.8, 1.7, 0.8), crust, oval=True)
    s.put("FryBox", 0, HIGH + 2.1, 6.3, (2, 1.6, 1.2), (0.86, 0.2, 0.16))
    for i in range(4):
        s.put("Fry", -0.7 + i * 0.46, HIGH + 3.3 + (i % 2) * 0.3, 6.3, (0.34, 1.9, 0.34), (1, 0.79, 0.26), roll=(i - 1.5) * -6)
    s.put("Knife", 9.8, HIGH + 1.2, 0, (0.8, 0.25, 6.4), silver, "Metal", roll=8)
    s.put("Fork", -9.8, HIGH + 1.2, -0.8, (0.6, 0.25, 4.8), silver, "Metal", roll=-8)
    s.put("ForkHead", -9.8, HIGH + 1.2, 2.4, (1.8, 0.25, 1.8), silver, "Metal", roll=-8)


def bathtub(s):
    foam = (0.98, 1, 1)
    s.put("Hull", 0, HIGH + 0.6, 0, (17, 7, 11.6), WHITE, oval=True)
    s.put("Lip", 0, HIGH + 2, 0, (17.2, 1.2, 11.8), (0.35, 0.75, 0.86), oval=True)
    s.put("Water", 0, HIGH + 2.45, 0, (15.4, 0.9, 10.2), (0.4, 0.8, 0.92), "Glass", oval=True, Transparency=0.1)
    for u in (-1, 1):
        for v in (-1, 1):
            s.put("Foot", u * 5.4, HIGH - 2.4, v * 2.6, (1.5, 2, 1.5), GOLD, "Metal", oval=True)
    for u, v, d in ((-4.8, 1.6, 2.4), (-3, 2.8, 1.9), (-5.6, -0.4, 2), (-2.6, 0.4, 2.6), (0.6, 2.9, 1.6), (4.6, 2.2, 1.8), (5.8, 0.4, 1.4)):
        s.ball("Foam", u, HIGH + 3, v, d, foam)
    s.disc("ShowerPole", HIGH + 6, 0.55, 8, GOLD, "Metal", u=7.4, v=-1)
    s.put("ShowerArm", 5.4, HIGH + 9.8, -1, (4.4, 0.5, 0.5), GOLD, "Metal")
    s.disc("ShowerHead", HIGH + 9.2, 2.8, 0.6, GOLD, "Metal", u=3.4, v=-1)
    for u, y in ((2.6, 7.6), (3.5, 6.4), (4.2, 7.9), (3, 5)):
        s.put("Drop", u, HIGH + y, -1, (0.35, 0.8, 0.35), (0.6, 0.9, 1), "Glass", oval=True)
    s.lamps(6, 4.4, HIGH - 2.6, ((0.6, 0.93, 1),), 1)


def book_stack(s):
    paper = (0.98, 0.96, 0.88)
    y = HIGH - 1.6
    for tone, w, d, h, yaw in (((0.2, 0.46, 0.86), 16, 11.6, 2.2, 5), ((0.9, 0.24, 0.24), 14, 10.4, 2, -7), ((0.27, 0.62, 0.36), 11.6, 9, 1.8, 10)):
        s.put("Cover", 0, y, 0, (w, 0.4, d), tone, yaw=yaw)
        s.put("Pages", 0.1, y + h / 2, 0, (w - 0.7, h - 0.5, d - 0.7), paper, yaw=yaw)
        s.put("CoverTop", 0, y + h, 0, (w, 0.4, d), tone, yaw=yaw)
        y += h + 0.4
    s.disc("Cap", y + 0.9, 5.4, 1.8, (0.17, 0.18, 0.24), "Fabric")  # e um capelo de formatura
    s.put("CapBoard", 0, y + 2, 0, (7.6, 0.4, 7.6), (0.17, 0.18, 0.24), "Fabric", yaw=45)
    s.ball("CapButton", 0, y + 2.4, 0, 0.8, GOLD)
    s.put("Cord", 1.9, y + 2.28, 1.9, (5.2, 0.16, 0.24), GOLD, yaw=45 + 180)
    s.put("Tassel", 3.9, y + 1.1, 3.9, (0.6, 2.4, 0.6), GOLD, "Fabric")
    s.put("Medal", 5, HIGH + 0.2, 6.2, (0.5, 3, 3), GOLD, "Metal", yaw=95, shape="Cylinder")
    s.lamps(8, 5, HIGH - 2, ((1, 0.95, 0.7),), 1)


def pixel_castle(s):
    wall, dark, glow = (0.54, 0.36, 0.86), (0.33, 0.2, 0.56), (1, 0.93, 0.4)
    for size, y, tone in (((12, 1, 12), 0, dark), ((16.4, 1, 9), -0.8, wall), ((9, 1, 16.4), -0.85, wall)):
        s.put("Slab", 0, HIGH + y, 0, size, tone)
    for u, w, h in ((0, 5, 7.4), (-4.4, 3.4, 5), (4.4, 3.4, 5)):
        s.put("Tower", u, HIGH + 0.5 + h / 2, 0, (w, h, w), wall)
        for a in (-1, 1):  # ameias: uma barra por lado e a outra cruzada
            s.put("Battlement", u + a * (w / 2 - 0.4), HIGH + 1 + h, 0, (0.9, 1, w), dark)
            s.put("Battlement", u, HIGH + 1 + h, a * (w / 2 - 0.4), (w / 3.4, 1, 0.9), dark)
        s.put("Window", u, HIGH + h - 0.6, w / 2 + 0.05, (0.9, 1.4, 0.2), glow, "Neon")
    s.put("Gate", 0, HIGH + 1.7, 2.6, (2, 2.6, 0.3), (0.12, 0.08, 0.2))
    s.put("Pole", 0, HIGH + 10.4, 0, (0.4, 4, 0.4), (0.85, 0.85, 0.9))
    s.put("Flag", 1.2, HIGH + 11.7, 0, (2, 1.3, 0.3), (0.95, 0.26, 0.34))
    for u, v in ((7, 3), (-7, 3), (3, 7), (-3, 7), (7, -3), (-7, -3)):
        s.put("Lamp", u, HIGH - 1.6, v, (1, 0.6, 1), (0.35, 0.8, 1) if u * v > 0 else glow, "Neon")


def flying_bed(s):
    sheet, quilt, night = (0.98, 0.97, 1), (0.36, 0.36, 0.8), (0.24, 0.22, 0.5)
    s.put("Belly", 0, HIGH - 1.2, 0, (15, 3.4, 10.6), night, "Fabric", oval=True)
    s.put("Frame", 0, HIGH, 0, (16.4, 1, 10.8), WOOD, "Wood")
    s.put("Mattress", 0, HIGH + 1.2, 0, (15.6, 1.6, 10.2), sheet, "Fabric")
    s.put("Quilt", 2.6, HIGH + 1.5, 0, (10.6, 1.7, 10.9), quilt, "Fabric")
    s.put("QuiltFold", -2.9, HIGH + 1.75, 0, (1.6, 1.4, 10.9), (0.72, 0.66, 1), "Fabric")
    s.put("Sleeper", 2.2, HIGH + 2.3, 0, (8.4, 3.6, 5.4), quilt, "Fabric", oval=True)
    for side in (-1, 1):
        s.put("Pillow", -5.6, HIGH + 2.5, side * 2.6, (3, 1.5, 4.6), WHITE, "Fabric", roll=14, oval=True)
    s.put("Headboard", -8.2, HIGH + 2.6, 0, (0.8, 6.4, 11), WOOD, "Wood")
    s.put("Footboard", 8.2, HIGH + 1.4, 0, (0.8, 3.8, 11), WOOD, "Wood")
    for u, y in ((-8.2, 6.3), (8.2, 3.8)):
        for v in (-5, 5):
            s.ball("Knob", u, HIGH + y, v, 1.3, GOLD, "Metal")
    s.ball("Moon", 1.5, HIGH + 9, 0, 4, (1, 0.93, 0.68))  # lua com cara de sono
    for side in (-1, 1):
        s.put("Lid", 1.5 + side * 0.8, HIGH + 9.2, 1.85, (0.8, 0.16, 0.2), INK, roll=side * 10)
    for u, y, v in ((-3.6, 8.4, 0), (5.6, 7.6, 0.5), (-1.6, 11, -0.4)):
        s.put("Star", u, HIGH + y, v, (0.9, 0.9, 0.3), (1, 0.87, 0.52), "Neon", roll=45)
    s.lamps(6, 4.3, HIGH - 2.4, ((1, 0.88, 0.5), (0.75, 0.7, 1)), 1)


def carousel(s):
    red, cream = (0.94, 0.27, 0.36), (1, 0.95, 0.85)
    s.oval("Hull", HIGH - 0.6, 15.4, 3.4, GOLD, "Metal")
    s.disc("Floor", HIGH + 0.4, 17, 1.2, (1, 0.55, 0.7))
    s.disc("Column", HIGH + 3.6, 3, 5.4, cream)
    for i, u, v, a in s.around(6, 7.2, 30):
        s.disc("Post", HIGH + 3.6, 0.45, 5.4, GOLD, "Metal", u=u, v=v)
    for i, u, v, a in s.around(3, 5, 0):  # foguetes de festa no lugar dos cavalinhos
        s.disc("Rocket", HIGH + 3.2, 1.3, 2.6, ((0.21, 0.76, 0.69), (0.31, 0.53, 0.94), red)[i], u=u, v=v)
        s.put("RocketTip", u, HIGH + 4.6, v, (1.25, 1.6, 1.25), (1, 0.79, 0.24), oval=True)
    for i, d in enumerate((18, 14.4, 10.6, 6.8, 3)):  # lona listrada
        s.disc("Roof", HIGH + 6.8 + i * 1.05, d, 1.08, red if i % 2 == 0 else cream)
    s.ball("Top", 0, HIGH + 12.2, 0, 1.8, GOLD, "Metal")
    s.lamps(10, 8.9, HIGH + 6.8, ((1, 0.8, 0.3), (0.3, 0.85, 0.85)), 0.9)
    for u, y, tone in ((-5, 12, (0.3, 0.85, 1)), (5.4, 11.2, (1, 0.5, 0.8)), (3.2, 14, (1, 0.85, 0.35))):  # fogos
        for a in (0, 60, 120):
            s.put("Spark", u, HIGH + y, 0, (0.2, 3, 0.2), tone, "Neon", roll=a)


def the_don(s):
    skin, ink = (1, 0.82, 0.13), (0.1, 0.09, 0.12)
    mothership(s, GOLD, "Metal", (0.78, 0.3, 0.62), ((0.4, 0.9, 1), (1, 0.56, 0.74)))
    s.oval("Head", HIGH + 2.4, 10, 8, skin)
    for side in (-1, 1):  # óculos, bigode e corrente de chefe
        s.put("Lens", side * 1.9, HIGH + 3.6, 4.5, (3, 1.7, 0.6), ink, roll=side * -4)
        s.put("LensShine", side * 1.9 - 0.7, HIGH + 3.9, 4.84, (0.8, 0.3, 0.06), WHITE, roll=30)
        s.put("Moustache", side * 1.05, HIGH + 1.9, 5, (2.2, 0.8, 0.7), ink, roll=side * -14, oval=True)
    s.put("Bridge", 0, HIGH + 4, 4.7, (1.2, 0.35, 0.5), ink)
    s.disc("Crown", HIGH + 6, 6.6, 1.3, GOLD, "Metal")
    for i, u, v, a in s.around(7, 2.9):
        s.put("CrownTip", u, HIGH + 7.3, v, (1.2, 1.9, 0.5), GOLD, "Metal", yaw=a)
        if i < 3 or i > 4:
            s.ball("Gem", u * 1.12, HIGH + 6.1, v * 1.12, 0.7, ((0.95, 0.26, 0.34), (0.3, 0.8, 1))[i % 2], "Neon")
    plate = s.put("Pendant", 0, HIGH - 1, 9, (3, 2.4, 0.4), GOLD, "Metal")
    for f in ("Front", "Back"):
        plate["Lettering" + f] = {"$className": "SurfaceGui", "$properties": {"Face": f, "SizingMode": "PixelsPerStud", "PixelsPerStud": 40, "MaxDistance": 150, "LightInfluence": 0.3},
                                  "Text": label("67", INK, udim2(1, 0, 1, 0))}
    for side in (-1, 1):
        for i in (1, 2, 3):
            a = math.radians(side * (i * 14 + 4))
            s.ball("Chain", math.sin(a) * 9, HIGH - 0.6 + i * 0.35, math.cos(a) * 9, 1, GOLD, "Metal")


SHIPS = {"Vulkar": vulkar, "Cryon": cryon, "Nebulon": nebulon, "Lanchonia": lanchonia, "Banhonia": banhonia, "Recreio": recreio,
         "Pixelonia": pixelonia, "Pijamia": pijamia, "Festolandia": festolandia, "Brainrot": brainrot}
SMALL = {"TerraNova": pet_terranova, "Vulkar": ember, "Cryon": snowman, "Nebulon": ringed, "Lanchonia": fried_egg, "Banhonia": soap, "Recreio": eraser,
         "Pixelonia": heart, "Pijamia": cloud, "Festolandia": party_hat, "Brainrot": sneaker}
BIG = {"TerraNova": supernova, "Vulkar": eruption, "Cryon": snowglobe, "Nebulon": eclipse, "Lanchonia": banquet, "Banhonia": bathtub, "Recreio": book_stack,
       "Pixelonia": pixel_castle, "Pijamia": flying_bed, "Festolandia": carousel, "Brainrot": the_don}


def link(file, group, tag):
    path = os.path.join(WORLD, file)
    with open(path, encoding="utf-8") as fh:
        world = json.load(fh)
    if world["tree"].get(group) == {"$path": tag}:
        return
    world["tree"][group] = {"$path": tag}
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(world, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


def main():
    for group, suffix, floor, ships in (("PetShopSmall", "-pequeno", small_base, SMALL), ("PetShop", "", base, SHIPS), ("PetShopBig", "-grande", big_base, BIG)):
        for pid, build in ships.items():
            ship = Ship(pid, group)
            floor(ship, pid)
            build(ship)
            slug = "terra-nova" if pid == "TerraNova" else pid.lower()
            tag = f"pets-{slug}{suffix}.project.json"
            with open(os.path.join(WORLD, tag), "w", encoding="utf-8") as fh:
                json.dump({"name": "pets", "tree": ship.model}, fh, indent=2, ensure_ascii=False)
                fh.write("\n")
            link("terra-nova.project.json" if pid == "TerraNova" else f"planet-{slug}.project.json", group, tag)
            print(group, pid, ship.at, len(ship.model) - 1, "peças")


if __name__ == "__main__":
    main()
