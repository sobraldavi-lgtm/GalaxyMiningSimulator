#!/usr/bin/env python3
"""Gera a entrada do Buraco Sem Fundo nos onze mundos.

É a mesma torre torta de madeira em todos: alguém passou por cada mundo cavando.
Muda a pedra da boca e a tinta de cada lugar. O servidor põe o prompt em Lever e
devolve quem sobe em Return; o cliente (Pit.client.luau) escreve em RecordBoard,
balança a gaiola (Cage) e gira a roldana (Wheel).
Saída: src/world/pit-<mundo>.project.json, ligado em cada mundo como "Pit".
Uso (na raiz do projeto): python3 tools/build_pit.py
"""
import json, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import planet_layout
from build_planets import Planet, WORLD, facing, frame, label, udim2

TERRA_NOVA = (29, -28)  # do outro lado do caminho da mina, em frente à praça do Top 50; os outros mundos estão em planet_layout.PIT
# pedra da boca (cor, material) e tinta das placas
LOOK = {
    "TerraNova": ((0.45, 0.36, 0.3), "Rock", (0.95, 0.42, 0.11)), "Vulkar": ((0.24, 0.19, 0.19), "Basalt", (0.9, 0.36, 0.12)),
    "Cryon": ((0.72, 0.86, 0.95), "Ice", (0.24, 0.5, 0.74)), "Nebulon": ((0.36, 0.28, 0.47), "Slate", (0.66, 0.44, 0.92)),
    "Lanchonia": ((0.72, 0.46, 0.27), "Sandstone", (0.86, 0.2, 0.16)), "Banhonia": ((0.62, 0.84, 0.9), "Marble", (0.12, 0.5, 0.66)),
    "Recreio": ((0.62, 0.52, 0.42), "Cobblestone", (0.16, 0.42, 0.32)), "Pixelonia": ((0.42, 0.45, 0.52), "Cobblestone", (0.36, 0.66, 0.16)),
    "Pijamia": ((0.52, 0.47, 0.72), "Slate", (0.36, 0.32, 0.62)), "Festolandia": ((0.94, 0.56, 0.42), "Sandstone", (0.9, 0.24, 0.24)),
    "Brainrot": ((0.8, 0.44, 0.62), "Sandstone", (0.74, 0.24, 0.56)),
}
WOOD, WOOD_DARK, ROPE = (0.55, 0.37, 0.21), (0.36, 0.23, 0.13), (0.78, 0.66, 0.44)
IRON, BONE, INK, GLOW = (0.2, 0.2, 0.23), (0.93, 0.89, 0.79), (0.13, 0.1, 0.14), (0.62, 0.4, 1)
HOLE = 5.4  # raio da boca


def entrance(pl, at, face, pid):
    rock, rock_mat, paint = LOOK[pid]
    rnd = random.Random("pit" + pid)
    m = {"$className": "Model"}
    yaw0 = facing(at[0], at[1], *face)
    s0, c0 = math.sin(math.radians(yaw0)), math.cos(math.radians(yaw0))

    def spot(u, v):  # local → mapa (u = direita de quem olha, v = na direção de quem olha)
        return at[0] - c0 * u - s0 * v, at[1] + s0 * u - c0 * v

    def put(name, u, y, v, size, color, material="SmoothPlastic", yaw=0, pitch=0, roll=0, solid=False, shape=None, world_yaw=None, **extra):
        x, z = spot(u, v)
        i, key = 1, name
        while key in m:
            i += 1
            key = f"{name}{i}"
        deco = not solid
        if deco and min(size) >= 0.8:
            extra.setdefault("CastShadow", True)
        base = yaw0 + yaw if world_yaw is None else world_yaw
        m[key] = pl.part("Pit/" + key, (x, y, z), size, color, material, orient=(pitch, base, roll), shape=shape, solid=solid, deco=deco,
                         wear=0.05 if material in ("WoodPlanks", "Wood", rock_mat) else 0, **extra)
        if deco and extra.get("CastShadow"):
            m[key]["$properties"]["CastShadow"] = True
        return m[key]

    def beam(name, a, b, w, color, material="Wood", **k):  # viga de a até b, cada um (u, y, v)
        (ax, az), (bx, bz) = spot(a[0], a[2]), spot(b[0], b[2])
        dx, dy, dz = bx - ax, b[1] - a[1], bz - az
        length = math.sqrt(dx * dx + dy * dy + dz * dz)
        return put(name, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (w, length, w), color, material,
                   pitch=math.degrees(math.acos(dy / length)), world_yaw=math.degrees(math.atan2(dx, dz)), **k)

    def disc(name, u, y, v, d, h, color, material="SmoothPlastic", **k):
        return put(name, u, y, v, (h, d, d), color, material, roll=90, shape="Cylinder", **k)

    # ---- boca: disco preto, brilho roxo na borda e anel de pedras
    disc("Glow", 0, 0.66, 0, HOLE * 2 + 0.9, 0.24, GLOW, "Neon")
    disc("Hole", 0, 0.7, 0, HOLE * 2, 0.24, (0.02, 0.01, 0.04))
    for i in range(15):
        turn = i / 15 * 360
        a = math.radians(turn)
        w, h = rnd.uniform(2.2, 2.9), rnd.uniform(1.2, 2.1)
        # a frente fica baixa: é por ali que se entra na gaiola
        if abs((turn + 180) % 360 - 180) < 26:
            h = 0.7
        put("Stone", math.sin(a) * (HOLE + 1.1), 0.5 + h / 2, math.cos(a) * (HOLE + 1.1), (w, h, rnd.uniform(1.7, 2.3)), rock, rock_mat,
            yaw=turn + rnd.uniform(-9, 9), pitch=rnd.uniform(-7, 7), roll=rnd.uniform(-8, 8), solid=True, CanQuery=False)

    # ---- torre torta: quatro pernas, travessas e a casinha da roldana
    top = 16.5
    legs = [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    lean = 0.7  # a torre inteira pende para um lado
    for i, (a, b) in enumerate(legs):
        beam("Leg", (a * 6.4, 0.4, b * 6.4), (a * 1.9 + lean, top, b * 1.9), 0.95, WOOD, solid=True, CanQuery=False, CastShadow=True)
        disc("Foot", a * 6.4, 0.75, b * 6.4, 2.1, 0.7, rock, rock_mat)

    def on_leg(a, b, t):
        return (a * 6.4 + (a * 1.9 + lean - a * 6.4) * t, 0.4 + (top - 0.4) * t, b * 6.4 + (b * 1.9 - b * 6.4) * t)
    for side, sign in (("L", -1), ("R", 1)):
        beam("Brace" + side, on_leg(sign, -1, 0.34), on_leg(sign, 1, 0.56), 0.5, WOOD_DARK)
        beam("Rail" + side, on_leg(sign, -1, 0.7), on_leg(sign, 1, 0.7), 0.55, WOOD_DARK)
    beam("RailBack", on_leg(-1, -1, 0.36), on_leg(1, -1, 0.6), 0.5, WOOD_DARK)
    beam("RailFront", on_leg(-1, 1, 0.72), on_leg(1, 1, 0.68), 0.6, WOOD_DARK)
    put("Deck", lean, top + 0.2, 0, (6, 0.5, 6), WOOD, "WoodPlanks", yaw=4)
    for side in (-1, 1):
        put("Bearing", lean, top + 1.7, side * 1.1, (1, 2.6, 0.5), WOOD_DARK, "Wood")
        put("Roof", lean + side * 1.75, top + 4.6, 0, (4.4, 0.4, 6.4), paint, "WoodPlanks", roll=side * 32)
    put("Wheel", lean, top + 2.6, 0, (0.7, 4.2, 4.2), IRON, "Metal", yaw=90, shape="Cylinder")
    put("WheelRim", lean, top + 2.6, 0, (0.5, 4.7, 4.7), paint, "Metal", yaw=90, shape="Cylinder")
    put("Axle", lean, top + 2.6, 0, (3, 0.6, 0.6), ROPE, "Metal", yaw=90, shape="Cylinder")

    # ---- gaiola pendurada sobre o buraco
    beam("Rope", (0.2, 6.6, 0), (lean, top + 0.4, 0), 0.24, ROPE, "Fabric")
    disc("CageFloor", 0, 1.1, 0, 5.2, 0.4, WOOD, "WoodPlanks", solid=True, CanQuery=False)
    disc("CageRing", 0, 6.1, 0, 5.2, 0.35, IRON, "Metal")
    for i in range(7):
        a = math.radians(i / 8 * 360 + 45)
        put("CageBar", math.sin(a) * 2.4, 3.6, math.cos(a) * 2.4, (0.22, 4.8, 0.22), IRON, "Metal")
    lantern = put("Lantern", 0, 5.2, 0, (0.8, 1.1, 0.8), (1, 0.78, 0.36), "Neon")
    lantern["Light"] = {"$className": "PointLight", "$properties": {"Brightness": 1.4, "Range": 18, "Color": [0.78, 0.6, 1]}}

    # ---- alavanca: o servidor põe o prompt aqui
    put("LeverBase", 6.6, 1.3, 5.6, (2, 1.8, 2), IRON, "DiamondPlate", solid=True, CanQuery=False)
    put("Lever", 6.6, 3.1, 5.6, (0.4, 3, 0.4), BONE, "Metal", roll=-24, CanQuery=False)
    put("LeverKnob", 7.2, 4.5, 5.6, (1, 1, 1), paint, shape="Ball")

    # ---- placas tortas: nome e recorde (o cliente escreve no quadro)
    for side in (-1, 1):
        beam("SignPost", (side * 4.6 - 0.4, 0.4, 7.2 if side < 0 else 7.2), (side * 4.6 - 0.4, 10.4, 7.2), 0.6, WOOD_DARK)
    for i, (text, y, roll, w) in enumerate((("BURACO", 11.4, -3, 9.6), ("SEM FUNDO", 8.9, 2.5, 11.4))):
        plank = put("Plank", -0.4, y, 7.6, (w, 2.2, 0.4), BONE if i else paint, "WoodPlanks", roll=roll)
        ink = INK if i else BONE
        for f in ("Front", "Back"):
            plank["Lettering" + f] = {"$className": "SurfaceGui",
                                      "$properties": {"Face": f, "SizingMode": "PixelsPerStud", "PixelsPerStud": 34, "MaxDistance": 240, "LightInfluence": 0.3},
                                      "Title": label(text, ink, udim2(1, 0, 1, 0), pad=(0.05, 0.05, 0.08, 0.08))}
    put("RecordFrame", -8.6, 5.1, 6.4, (6.6, 7.4, 0.5), WOOD_DARK, "Wood", yaw=16, roll=-2, solid=True, CanQuery=False)
    put("RecordBoard", -8.52, 5.1, 6.66, (6, 6.8, 0.3), (0.12, 0.11, 0.14), "SmoothPlastic", yaw=16, roll=-2)
    for side in (-1, 1):
        put("RecordLeg", -8.6 + side * 2.4, 0.95, 6.5 - side * 0.7, (0.6, 1.4, 0.6), WOOD_DARK, "Wood", yaw=16)

    # ---- monte de terra, carrinho com Núcleos e o que ficou de quem cavou
    for i, (u, v, d) in enumerate(((-9.4, -4.4, 5), (-7.4, -7.2, 4), (-11.2, -6.8, 3.4))):
        put("Dirt", u, 0.5 + d * 0.22, v, (d, d * 0.62, d * 0.92), (0.36, 0.25, 0.19), "Ground", yaw=37 * i, pitch=9, roll=-8)
    put("CartBox", 9.4, 2.5, -3.2, (4.6, 2.2, 3.2), IRON, "CorrodedMetal", yaw=24, solid=True, CanQuery=False)
    put("CartLoad", 9.4, 3.6, -3.2, (4, 0.5, 2.6), (0.2, 0.15, 0.24), "Slate", yaw=24)
    for i, (u, v) in enumerate(((8.3, -3), (9.6, -2.6), (10.4, -3.8), (9.2, -4))):
        put("Core", u, 4.05, v, (0.95, 0.95, 0.95), GLOW, "Neon", yaw=31 * i, pitch=38, roll=41)
    for u, v in ((8.2, -4.4), (11.2, -3.8), (7.7, -2.6), (10.7, -2)):
        put("CartWheel", u, 1.2, v, (0.4, 1.5, 1.5), (0.1, 0.1, 0.11), "Metal", yaw=114, shape="Cylinder")
    put("Mug", 5.9, 2.45, 5, (0.55, 0.5, 0.5), BONE, roll=90, shape="Cylinder")  # o café da dona do buraco
    put("Coffee", 5.9, 2.72, 5, (0.05, 0.42, 0.42), (0.3, 0.17, 0.09), roll=90, shape="Cylinder")

    back = put("Return", 1.5, 0.8, 12.5, (3, 0.2, 3), GLOW, CanQuery=False)
    back["$properties"]["Transparency"] = 1
    return m


def link(file, tag):
    path = os.path.join(WORLD, file)
    with open(path, encoding="utf-8") as fh:
        world = json.load(fh)
    if world["tree"].get("Pit") == {"$path": tag}:
        return
    world["tree"]["Pit"] = {"$path": tag}
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(world, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


def main():
    for pid in LOOK:
        pl = Planet(pid)
        home = pid == "TerraNova"
        tree = entrance(pl, TERRA_NOVA if home else planet_layout.PIT[pid], (0, 0) if home else planet_layout.LAYOUT[pid]["pad"], pid)
        slug = "terra-nova" if pid == "TerraNova" else pid.lower()
        with open(os.path.join(WORLD, f"pit-{slug}.project.json"), "w", encoding="utf-8") as fh:
            json.dump({"name": "pit", "tree": tree}, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        link("terra-nova.project.json" if pid == "TerraNova" else f"planet-{slug}.project.json", f"pit-{slug}.project.json")
        print(pid, len(tree) - 1, "peças")


if __name__ == "__main__":
    main()
