"""Reestiliza o cenário de Terra Nova para a direção visual "espacial".

Antes: plástico liso em tons pastel claros (aspecto de doce/desenho).
Depois:
  • chão, penhascos e terreno -> rocha de planeta (Slate) em azul-violeta escuro;
  • construções e móveis -> metal escuro e frio, mantendo o tom de cada instalação
    (loja dourada, pets rosa) para continuar reconhecível;
  • Neon e vidro ficam iguais: viram os destaques sobre o fundo escuro;
  • depósitos de minério não são alterados (a arte deles é feita em OreArt).

Executar uma única vez, na raiz do projeto:
    python3 tools/restyle_space.py
O script recusa rodar de novo (detecta o chão já escuro), para não escurecer em dobro.
"""
import colorsys
import json
import os
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "src", "world")
PART_CLASSES = {"Part", "WedgePart", "CornerWedgePart", "TrussPart"}
GROUND_WORDS = ("Ground", "Landform", "Cliff", "Drop", "Stripe", "EdgeBand", "Terrain", "Hill",
                "Crater", "Dune", "Mound", "Rock", "Boulder", "Spire")
KEEP_MATERIALS = {"Neon", "Glass", "ForceField", "Ice"}
# Caminhos e pontes: piso de metal azul-aço (as faixas neon de guia continuam).
PATH_WORDS = ("Walkway", "Bridge", "Path", "Road", "Route", "Slab", "LandingPad", "Plaza")
NAVY = (0.105, 0.12, 0.29)  # #1B1F4A


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def color_of(props):
    color = props.get("Color")
    if isinstance(color, dict):  # {"Color3": [...]} ou {"Color3uint8": [...]}
        key = next(iter(color))
        value = color[key]
        if key == "Color3uint8":
            value = [v / 255 for v in value]
        return value, key
    return color, None


def set_color(props, rgb, key):
    if key == "Color3uint8":
        props["Color"] = {key: [round(v * 255) for v in rgb]}
        return
    value = [round(v, 3) for v in rgb]
    props["Color"] = {key: value} if key == "Color3" else value


def is_ground(path):
    return any(word in path for word in GROUND_WORDS)


def restyle(props, path):
    if props.get("Material", "Plastic") in KEEP_MATERIALS:
        return False
    rgb, key = color_of(props)
    if not rgb or len(rgb) < 3:
        return False
    h, l, s = colorsys.rgb_to_hls(*rgb[:3])
    if any(word in path for word in PATH_WORDS):
        new = colorsys.hls_to_rgb(0.63, 0.2 + l * 0.08, 0.22)
        props["Material"] = "DiamondPlate"
    elif is_ground(path):
        # Regolito: azul-violeta escuro, com a variação de claridade do original.
        new = colorsys.hls_to_rgb(0.69 + (h - 0.69) * 0.15, 0.17 + l * 0.14, 0.32 + s * 0.12)
        new = mix(new, NAVY, 0.2)
        props["Material"] = "Slate"
    else:
        # Construções: mesmo tom, mais escuro e menos saturado, puxado para o azul.
        new = colorsys.hls_to_rgb(h, 0.14 + l * 0.30, min(s, 0.75) * 0.7)
        new = mix(new, NAVY, 0.22)
        if props.get("Material", "Plastic") in ("SmoothPlastic", "Plastic"):
            props["Material"] = "Metal"
    set_color(props, new, key)
    return True


def walk(node, path, counter):
    if not isinstance(node, dict):
        return
    if node.get("$className") in PART_CLASSES and "/OreDeposits/" not in path:
        props = node.get("$properties")
        if props and restyle(props, path):
            counter[0] += 1
    for name, child in node.items():
        if not name.startswith("$"):
            walk(child, path + "/" + name, counter)


def already_applied():
    with open(os.path.join(ROOT, "terra-nova-expansion.project.json"), encoding="utf-8") as handle:
        data = json.load(handle)
    tree = data.get("tree", data)
    surface = tree.get("Ground", {}).get("Surface", {}).get("$properties", {})
    rgb, _ = color_of(surface)
    return rgb is not None and colorsys.rgb_to_hls(*rgb[:3])[1] < 0.4


def main():
    if already_applied():
        print("O estilo espacial já foi aplicado (chão escuro). Nada a fazer.")
        return 0
    total = 0
    for name in sorted(os.listdir(ROOT)):
        if not name.endswith(".json"):
            continue
        path = os.path.join(ROOT, name)
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle)
        counter = [0]
        walk(data.get("tree", data), "", counter)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(data, handle, indent=2, ensure_ascii=False)
            handle.write("\n")
        print(f"{name}: {counter[0]} peças")
        total += counter[0]
    print(f"Total: {total} peças reestilizadas.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
