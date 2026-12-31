#!/usr/bin/env python3
"""Gera a Máquina de Fusão de cada mundo: cinco pets repetidos viram um melhor.

A máquina é a mesma em todos, para o jogador reconhecer de longe: câmara de vidro no
meio, trilho de luz em volta (onde o cliente põe os repetidos para girar) e balcão na
frente. A cor é a do mundo e cada um tem o seu enfeite: liquidificador em Lanchônia,
chuveiro em Banhônia, controle de videogame em Pixelônia...
O servidor põe o prompt FusePets em Terminal; os lugares estão em planet_layout (FUSION).
Saída: src/world/fusao-<mundo>.project.json, ligada em cada mundo como FusionMachine.
Uso (na raiz do projeto): python3 tools/build_fusao.py && python3 tools/fechar_cenario.py
"""
import json, math, os

from build_ovnis import BONE, GLASS, GOLD, INK, IRON, LOOK, WHITE, Ship, board, link
from build_planets import WORLD, light

GROUP = "FusionMachine"
GLOW = (0.72, 0.42, 1)  # luz da fusão, igual em todos os mundos
TOP = 8.2  # em cima da tampa


def machine(s, pid):
    deck, deck_mat, rim = LOOK[pid]
    s.disc("Rim", 0.62, 12.6, 0.3, rim, solid=True, CanQuery=False)
    s.disc("Deck", 0.72, 11.6, 0.36, deck, deck_mat, solid=True, CanQuery=False)
    s.disc("Track", 0.93, 9.2, 0.1, GLOW, "Neon")
    s.disc("TrackInside", 0.96, 8.2, 0.1, deck, deck_mat)
    # câmara: base, vidro e tampa, com três colunas atrás
    s.disc("Base", 1.6, 4.6, 1.4, IRON, "Metal", solid=True)
    s.disc("BaseTrim", 2.35, 5, 0.3, rim, "Metal")
    s.disc("Coil", 1.5, 4.8, 0.3, GLOW, "Neon")
    chamber = s.disc("Chamber", 4.7, 4, 4.5, GLASS, "Glass", solid=True, Transparency=0.72)
    chamber["Light"] = light(GLOW, 1.2, 18)
    s.disc("CapTrim", 7, 5, 0.3, rim, "Metal")
    s.disc("Cap", 7.6, 4.6, 1, IRON, "Metal")
    s.disc("CapCoil", 7.6, 4.75, 0.3, GLOW, "Neon")
    for _, u, v, _ in s.around(3, 2.35, 120):
        s.disc("Column", 4.7, 0.5, 4.7, IRON, "Metal", u=u, v=v)
    # balcão: é aqui que o servidor põe o prompt
    s.put("Terminal", 0, 1.8, 5.3, (3, 1.9, 1.2), IRON, "Metal", solid=True)
    s.put("TerminalTop", 0, 2.85, 5.4, (3.4, 0.25, 1.7), rim, pitch=-12)
    s.put("TerminalScreen", 0, 2.05, 5.95, (2.3, 0.8, 0.12), GLOW, "Neon")
    board(s, (-5, 5, 3.6), (5, 2.3), rim, "MÁQUINA DE FUSÃO", "5 repetidos viram 1 melhor")


# ---------- O enfeite de cada mundo, em cima da tampa ----------
def antenna(s):  # Terra Nova: antena da Orion
    s.disc("Mast", TOP + 1, 0.4, 2, IRON, "Metal")
    s.put("Dish", 0, TOP + 2.2, 0.1, (2.6, 0.8, 2.6), BONE, pitch=38, oval=True)
    s.ball("Signal", 0, TOP + 2.9, 0.9, 0.6, (1, 0.45, 0.15), "Neon")


def volcano(s):  # Vulkar: cratera com lava
    for i, d in enumerate((4.2, 3.2, 2.3)):
        s.disc("Crater", TOP + 0.2 + i * 0.6, d, 0.62, (0.22, 0.17, 0.16), "Basalt")
    s.disc("Lava", TOP + 1.78, 1.7, 0.14, (1, 0.45, 0.1), "Neon")
    for u, y, v in ((-1.2, 0.95, 1.2), (1.3, 0.7, 1.1), (0.2, 0.5, 1.9)):
        s.put("Drip", u, TOP + y, v, (0.4, 0.9, 0.3), (1, 0.5, 0.12), "Neon", oval=True)


def snowcap(s):  # Cryon: gorro de neve e pingentes de gelo
    s.oval("Snow", TOP + 0.1, 5, 1.9, WHITE, "Snow")
    s.ball("SnowTop", 0, TOP + 1.3, 0, 1.4, WHITE, "Snow")
    for i, u, v, _ in s.around(7, 2.35):
        s.put("Icicle", u, TOP - 0.9 - (i % 3) * 0.18, v, (0.35, 1.2 + (i % 3) * 0.35, 0.35), (0.72, 0.92, 1), "Glass", oval=True)


def orbit(s):  # Nebulon: planeta com anel e duas luas
    s.ball("Planet", 0, TOP + 1.5, 0, 2.2, (0.5, 0.3, 0.8))
    s.disc("Ring", TOP + 1.5, 4.2, 0.12, (0.95, 0.78, 0.5), "Neon")
    s.disc("RingInside", TOP + 1.5, 3.2, 0.14, (0.24, 0.19, 0.33))
    for u, y, v in ((2.6, 2.5, 0.4), (-2.3, 0.7, 1)):
        s.ball("Moon", u, TOP + y, v, 0.6, (0.98, 0.93, 0.82))


def blender(s):  # Lanchônia: a câmara é um liquidificador
    red = (0.86, 0.2, 0.16)
    s.disc("Lid", TOP + 0.2, 4.4, 0.5, red)
    s.disc("LidGrip", TOP + 0.75, 1.6, 0.7, INK)
    for y, size in ((3.2, (1.6, 0.6, 0.7)), (6.2, (1.6, 0.6, 0.7))):  # alça da jarra
        s.put("Handle", 2.6, y, 0, size, red)
    s.put("HandleGrip", 3.3, 4.7, 0, (0.6, 3.6, 0.7), red)
    for i, tone in enumerate(((0.4, 0.8, 0.35), (1, 0.8, 0.2), (0.95, 0.4, 0.2))):
        s.ball("Button", -0.9 + i * 0.9, 1.75, 2.35, 0.55, tone, "Neon")


def shower(s):  # Banhônia: chuveiro ligado e espuma na tampa
    metal, foam = (0.75, 0.82, 0.88), (0.96, 0.99, 1)
    s.disc("Pipe", TOP + 1.2, 0.45, 2.6, metal, "Metal", u=-1.4, v=-0.6)
    s.put("PipeArm", -0.1, TOP + 2.4, -0.1, (3, 0.45, 0.45), metal, "Metal", yaw=-20)
    s.disc("ShowerHead", TOP + 2, 2, 0.45, metal, "Metal", u=1.2, v=0.4)
    for u, y, v, d in ((-0.9, 0.3, 1.3, 1.5), (0.5, 0.35, 1.5, 1.7), (1.7, 0.2, 0.6, 1.3), (1.1, 0.3, -0.8, 1.6)):
        s.ball("Foam", u, TOP + y, v, d, foam)
    s.put("Duck", -0.1, TOP + 1.35, 1.5, (1, 0.75, 0.8), (1, 0.84, 0.2), oval=True)
    s.ball("DuckHead", -0.45, TOP + 1.85, 1.5, 0.6, (1, 0.84, 0.2))


def pencils(s):  # Recreio: porta-lápis e régua
    s.disc("Cup", TOP + 0.6, 2.8, 1.3, (0.2, 0.46, 0.86))
    for u, v, tone, tilt in ((-0.7, 0.3, (1, 0.8, 0.2), 12), (0.1, -0.4, (0.95, 0.3, 0.3), -4), (0.8, 0.3, (0.3, 0.72, 0.4), -14)):
        s.put("Pencil", u, TOP + 2, v, (0.45, 3, 0.45), tone, roll=tilt)
        s.put("Lead", u - math.sin(math.radians(tilt)) * 1.7, TOP + 2 + math.cos(math.radians(tilt)) * 1.7, v, (0.42, 0.6, 0.42), (0.95, 0.82, 0.62), roll=tilt, oval=True)
    s.put("Ruler", 1.9, TOP + 1.2, 1, (0.5, 3.4, 0.12), (1, 0.93, 0.6), roll=-22)


def joystick(s):  # Pixelônia: alavanca de fliperama
    s.put("Panel", 0, TOP + 0.3, 0, (4, 0.7, 3), (0.2, 0.22, 0.28))
    s.disc("Stick", TOP + 1.5, 0.45, 2, (0.85, 0.85, 0.9), "Metal", u=-0.9)
    s.ball("Knob", -0.9, TOP + 2.7, 0, 1.3, (0.95, 0.26, 0.3))
    for u, v, tone in ((0.6, 0.5, (0.35, 0.8, 1)), (1.4, 0.1, (1, 0.85, 0.3)), (0.7, -0.6, (0.36, 0.86, 0.34))):
        s.disc("ArcadeButton", TOP + 0.75, 0.7, 0.3, tone, "Neon", u=u, v=v)


def nightcap(s):  # Pijâmia: gorro de dormir
    cloth, soft = (0.36, 0.36, 0.8), (0.98, 0.97, 1)
    s.disc("CapBrim", TOP + 0.25, 4.6, 0.8, soft, "Fabric")
    for i, (u, y, d) in enumerate(((0, 1.1, 3.8), (0.35, 2, 2.9), (1.1, 2.7, 2), (2, 2.8, 1.3))):
        s.ball("Cloth", u, TOP + y, 0, d, cloth if i % 2 == 0 else (0.5, 0.48, 0.92), "Fabric")
    s.ball("Pompom", 2.9, TOP + 2.3, 0, 1.1, soft, "Fabric")
    s.put("Moon", -0.9, TOP + 1.3, 1.75, (0.7, 0.7, 0.2), (1, 0.87, 0.52), "Neon", roll=45)


def gift(s):  # Festolândia: laço de presente e bandeirinhas
    red = (0.94, 0.27, 0.36)
    for side in (-1, 1):
        s.put("Bow", side * 1.15, TOP + 0.9, 0, (2.2, 1.5, 0.9), red, roll=side * 24, oval=True)
        s.put("Tail", side * 0.9, TOP + 0.15, 1.5, (0.6, 0.2, 1.8), red, yaw=side * 22)
    s.ball("Knot", 0, TOP + 0.7, 0, 1.1, (1, 0.79, 0.24))
    for i, u, v, a in s.around(8, 2.5, 22):
        s.put("Pennant", u, TOP - 0.75, v, (0.8, 0.8, 0.14), ((0.21, 0.76, 0.69), (1, 0.79, 0.24), (0.31, 0.53, 0.94), red)[i % 4], yaw=a, roll=45)


def swag(s):  # Brainrot: óculos, bigode e corrente
    ink = (0.1, 0.09, 0.12)
    for side in (-1, 1):
        s.put("Lens", side * 1.1, TOP - 0.45, 2.45, (1.9, 1.1, 0.35), ink, roll=side * -4)
        s.put("Moustache", side * 0.75, TOP - 5.75, 2.55, (1.6, 0.6, 0.5), ink, roll=side * -14, oval=True)
    s.put("Bridge", 0, TOP - 0.25, 2.5, (0.8, 0.25, 0.3), ink)
    s.disc("Crown", TOP + 0.4, 3.4, 0.8, GOLD, "Metal")
    for i, u, v, a in s.around(6, 1.5):
        s.put("CrownTip", u, TOP + 1.3, v, (0.7, 1.2, 0.3), GOLD, "Metal", yaw=a)


CHARMS = {"TerraNova": antenna, "Vulkar": volcano, "Cryon": snowcap, "Nebulon": orbit, "Lanchonia": blender, "Banhonia": shower, "Recreio": pencils,
          "Pixelonia": joystick, "Pijamia": nightcap, "Festolandia": gift, "Brainrot": swag}


def main():
    for pid, charm in CHARMS.items():
        s = Ship(pid, GROUP)
        machine(s, pid)
        charm(s)
        slug = "terra-nova" if pid == "TerraNova" else pid.lower()
        tag = f"fusao-{slug}.project.json"
        with open(os.path.join(WORLD, tag), "w", encoding="utf-8") as fh:
            json.dump({"name": "fusao", "tree": s.model}, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        link("terra-nova.project.json" if pid == "TerraNova" else f"planet-{slug}.project.json", GROUP, tag)
        print(pid, s.at, len(s.model) - 1, "peças")


if __name__ == "__main__":
    main()
