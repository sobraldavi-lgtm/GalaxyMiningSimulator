#!/usr/bin/env python3
"""Gera os postos de venda das minas, a cratera do meteoro e a praça do Top 50 de Terra Nova.

Saída: src/world/terra-nova-outposts.project.json (SalePosts), terra-nova-meteor.project.json
(MeteorSite) e terra-nova-ranking.project.json (Ranking), montados em TerraNova.
Reaproveita as peças de build_planets.py.
Uso (na raiz do projeto): python3 tools/build_outposts.py
"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_planets import (Planet, WORLD, BONE, CHARCOAL, CONCRETE, GRAPHITE, INK, MOSS, MUSTARD, ORANGE, WOOD,
                           facing, light, meteor_site, screen_gui, sign, SODIUM)
import ranking_plaza

# (nome, posição, para onde olha): ao lado da mina central, na entrada das áreas laterais.
POSTS = [("PostEast", (44, -106), (20, -126)), ("PostWest", (-44, -106), (-20, -126))]
METEOR = (38, -62)
METEOR_FACE = (0, -30)  # placar virado para quem sai da praça
RANK = (-26.2, -26.2)  # entre o caminho da loja e o da mina, virada para a praça
RANK_CLEAR = "17"  # árvore do cenário que ficava neste ponto


def post(pl, name, at, face, code):
    """Caçamba com balança: chão, balcão, toldo e placa."""
    x, z = at
    yaw = facing(x, z, *face)
    fx, fz = -math.sin(math.radians(yaw)), -math.cos(math.radians(yaw))
    rx, rz = math.cos(math.radians(yaw)), -math.sin(math.radians(yaw))
    p = lambda u, y, v: (x + rx * u + fx * v, y, z + rz * u + fz * v)  # u = lado, v = frente
    m = {"$className": "Model"}
    k = "SalePosts/" + name
    m["Floor"] = pl.part(k + "/Floor", p(0, 0.62, 0), (13, 0.24, 11), CONCRETE, "Concrete", orient=(0, yaw, 0), query=False,
                         CastShadow=False, wear=0.06)
    counter = pl.part(k + "/Counter", p(0, 2.2, 0), (6, 3, 2.4), MUSTARD, "Metal", orient=(0, yaw, 0), wear=0.05)
    counter["Panel"] = screen_gui("PAGA 95%", "Front")
    m["Counter"] = counter
    m["CounterTop"] = pl.part(k + "/CounterTop", p(0, 3.8, 0), (6.6, 0.25, 3), GRAPHITE, "Metal", orient=(0, yaw, 0), query=False)
    # caçamba atrás do balcão, com minério dentro
    m["Bin"] = pl.part(k + "/Bin", p(0, 2.2, -3.6), (8, 3, 3.4), ORANGE, "CorrodedMetal", orient=(0, yaw, 0), query=False, wear=0.05)
    m["BinLoad"] = pl.part(k + "/BinLoad", p(0, 3.75, -3.6), (7.2, 0.5, 2.6), (0.24, 0.19, 0.17), "Slate", orient=(0, yaw, 0),
                           solid=False, deco=True)
    for i, (u, v, s, c) in enumerate([(-2.3, -3.4, 1.3, (0.56, 0.6, 0.68)), (0.2, -3.8, 1.6, (0.75, 0.42, 0.24)),
                                      (2.4, -3.3, 1.2, (0.24, 0.5, 0.86))]):
        m[f"Ore{i}"] = pl.part(f"{k}/Ore{i}", p(u, 4.2, v), (s, s, s), c, "Slate", orient=(25 * i, yaw + 40 * i, 18), solid=False,
                               deco=True)
    for side in (-1, 1):
        tag = "L" if side < 0 else "R"
        m["Pole" + tag] = pl.part(f"{k}/Pole{side}", p(side * 4.6, 4.6, -1.6), (0.5, 8, 0.5), GRAPHITE, "Metal", orient=(0, yaw, 0),
                                  query=False, CastShadow=False)
    # toldo listrado em cinco gomos
    for i in range(5):
        m[f"Awning{i}"] = pl.part(f"{k}/Awning{i}", p(-4.4 + 2.2 * i, 8.2, 0.2), (2.2, 0.25, 5), ORANGE if i % 2 == 0 else BONE,
                                  "Fabric", orient=(-12, yaw, 0), query=False, CastShadow=False, wear=0.05)
    m["Lamp"] = pl.lamp(k + "/Lamp", p(0, 7.8, 1.6), (2, 0.25, 0.5), orient=(0, yaw, 0), glow=(1.1, 20))
    m["Status"] = pl.lamp(k + "/Status", p(2.6, 4.1, 0.6), (0.4, 0.36, 0.4), color=MOSS)
    m["Sign"], m["SignFrame"] = sign(pl, k + "/Sign", p(0, 10.2, -1.6), (10, 2.8, 0.4), (0, yaw, 0), code, "Posto de venda",
                                     faces=("Front", "Back"))
    m["Crate"] = pl.part(k + "/Crate", p(-5.2, 1.9, 2), (2.4, 2.4, 2.4), WOOD, "WoodPlanks", orient=(0, yaw + 14, 0), query=False)
    return m


def main():
    pl = Planet("TerraNova")
    posts = {"$className": "Model"}
    for i, (name, at, face) in enumerate(POSTS):
        posts[name] = post(pl, name, at, face, f"TN-{21 + i}")
    crater = meteor_site(pl, *METEOR, (0.4, 0.318, 0.262), "Rock", "TN-23", METEOR_FACE)
    rank = ranking_plaza.plaza(pl, RANK, (0, 0), "TerraNova")
    for file, name, tree in (("terra-nova-ranking", "ranking", rank), ("terra-nova-outposts", "outposts", posts), ("terra-nova-meteor", "meteorSite", crater)):
        with open(os.path.join(WORLD, file + ".project.json"), "w", encoding="utf-8") as fh:
            json.dump({"name": name, "tree": tree}, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
    # liga os dois arquivos em TerraNova, sem mexer no resto
    path = os.path.join(WORLD, "terra-nova.project.json")
    with open(path, encoding="utf-8") as fh:
        world = json.load(fh)
    world["tree"]["SalePosts"] = {"$path": "terra-nova-outposts.project.json"}
    world["tree"]["Ranking"] = {"$path": "terra-nova-ranking.project.json"}
    world["tree"].pop("Leaderboards", None)  # os dois placares antigos (Top 10)
    world["tree"]["MeteorSite"] = {"$path": "terra-nova-meteor.project.json"}
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(world, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    path = os.path.join(WORLD, "terra-nova-expansion.project.json")
    with open(path, encoding="utf-8") as fh:
        expansion = json.load(fh)
    props = expansion["tree"]["Props"]
    gone = [k for k in props if k == "TreeTrunk" + RANK_CLEAR or k.startswith(f"TreeCap{RANK_CLEAR}_")]
    if gone:
        for k in gone:
            del props[k]
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(expansion, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
    print(f"Terra Nova: {len(pl.parts)} peças em {len(POSTS)} postos, uma cratera e a praça do Top 50")


if __name__ == "__main__":
    main()
