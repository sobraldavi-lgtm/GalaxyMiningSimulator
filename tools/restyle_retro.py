"""Reestiliza o cenário de Terra Nova para a direção de arte 8.0 (docs/DIRECAO-DE-ARTE.md):
"Companhia de Mineração Orion" — equipamento industrial retrô.

O que muda (só cor, material, transparência, fontes e pequenas rotações):
  • construções -> metal pintado (laranja Orion, osso, grafite), concreto e
    DiamondPlate gasta; cada peça recebe uma variação de brilho de 4–8 %
    (determinística pelo caminho), para parecer desgastada e não "gerada";
  • neon -> só em pequenas luzes de sinalização (lâmpadas, brasas, telas,
    sinaleiros) e nos cristais da caverna; o resto vira tinta sólida;
    faixas/feixes/hologramas translúcidos de neon ficam invisíveis;
  • chão -> regolito cinza-amarronzado (Slate/Rock), caminhos de concreto
    com faixa central pintada;
  • luzes (PointLight/SurfaceLight) -> sódio quente (#FFB36B); as que
    iluminavam cristais e estrelas decorativas são desligadas;
  • placas (BillboardGui/SurfaceGui) -> fundo osso ou laranja, texto tinta
    em Oswald (FontFace), contorno fino escuro, cantos de 4 px;
  • rotações de 1–4° só em peças soltas decorativas (pedras, caixotes e
    placas de direção), nunca em chão, caminho, depósito ou terminal;
  • seção Lighting do default.project.json -> luz mais natural (chave fria,
    preenchimento quente, pouco bloom, correção de cor quase neutra).

Nunca altera: nomes, hierarquia, tamanhos, posições de chão/caminhos, a pasta
OreDeposits inteira (Base/Sample/Name), terminais, balcões nem barreiras.

Uso, na raiz do projeto:
    python3 tools/restyle_retro.py
Idempotente: recusa rodar de novo se o estilo já foi aplicado (os brilhos do
chão da expansão deixam de ser neon na primeira execução).
"""
import colorsys
import hashlib
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, ".."))
WORLD = os.path.join(PROJECT, "src", "world")
FILES = [
    "terra-nova.project.json",
    "terra-nova-details.project.json",
    "terra-nova-expansion.project.json",
    "terra-nova-landform.project.json",
    "terra-nova-world-art.project.json",
    "orion-landscape.project.json",
    "orion-shop.project.json",
    "orion-wayfinding.project.json",
    "sale-station.project.json",
]
PART_CLASSES = {"Part", "WedgePart", "CornerWedgePart", "TrussPart"}


def hexc(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) / 255 for i in (0, 2, 4))


# Paleta da direção de arte + materiais de obra.
ORANGE = hexc("F26B1D")
BONE = hexc("E9E1CF")
GRAPHITE = hexc("2C3236")
CHARCOAL = hexc("1F2326")
INK = hexc("1A1C1E")
OUTLINE = hexc("121416")
MUSTARD = hexc("E8B42C")
MOSS = hexc("6BA34A")
PETROL = hexc("2F7F86")
BRICK = hexc("C2412D")
PLUM = hexc("7A4E9A")
PLATE = hexc("5C6166")
SODIUM = hexc("FFB36B")
LAMP_GLASS = hexc("F2D3A2")    # globo fosco de luminária (não é neon)
CONCRETE = hexc("8C8880")
CONCRETE_DARK = hexc("6E6A63")
STEEL = hexc("787D82")         # chapa DiamondPlate gasta
REGOLITH = hexc("6B6258")
REGOLITH_DARK = hexc("514A43")
ROCK = hexc("5C554E")
ROCK_DARK = hexc("443F3A")
WOOD = hexc("6E5039")
WOOD_DARK = hexc("4F3A2A")
CANVAS = hexc("B7A887")
BRASS = hexc("B48C3C")
FOLIAGE = (hexc("4F6B45"), hexc("5E7650"), hexc("3F625C"), hexc("6A6F3E"))
RUST_PLANET = hexc("9A5B3C")
DUST = hexc("8D8478")
SCREEN = hexc("4FB3B8")
SIGNAL_RED = hexc("E0493A")

# ---------------------------------------------------------------- utilidades


def unit(path, salt=""):
    """Número determinístico em [0, 1) a partir do caminho da peça."""
    digest = hashlib.md5((salt + path).encode("utf-8")).hexdigest()
    return int(digest[:8], 16) / 0xFFFFFFFF


def worn(rgb, path):
    """Variação de brilho de ±4–8 % entre peças vizinhas."""
    magnitude = 0.04 + unit(path, "mag") * 0.04
    sign = 1 if unit(path, "sign") < 0.5 else -1
    factor = 1 + sign * magnitude
    return tuple(min(1.0, max(0.0, c * factor)) for c in rgb)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def rgb_list(rgb):
    return [round(c, 3) for c in rgb]


def color_of(props, key="Color"):
    value = props.get(key)
    if isinstance(value, dict):
        inner = next(iter(value))
        value = value[inner]
        if inner == "Color3uint8":
            value = [v / 255 for v in value]
    if isinstance(value, list) and len(value) >= 3:
        return tuple(value[:3])
    return None


def nearest_accent(rgb):
    """Converte uma cor neon antiga no acento pintado mais próximo da paleta."""
    if rgb is None:
        return ORANGE
    h, l, s = colorsys.rgb_to_hls(*rgb)
    if s < 0.2:
        return BONE if l > 0.5 else PLATE
    hue = h * 360
    if hue < 20 or hue >= 330:
        return BRICK
    if hue < 40:
        return ORANGE
    if hue < 70:
        return MUSTARD
    if hue < 160:
        return MOSS
    if hue < 250:
        return PETROL
    return PLUM


# ----------------------------------------------------------------- regras

# Neon que continua neon: pequenas luzes reais (nome, cor nova).
KEEP_NEON = [
    (r"^Ember$", None),                       # brasa da fogueira (mantém a cor do fogo)
    (r"^Shard\d+$", None),                    # cristais da Caverna Azul (minério)
    (r"^TerminalScreen$", SCREEN),
    (r"^TransmitterBeacon$", SIGNAL_RED),
    (r"^Board\w+Cap[LR]$", SODIUM),
    (r"^(Lamp|TentTop|WorkLamp\d+|PadLight\d+|PadLightBack\d+|Window\d+|DrumCore)$", SODIUM),
    (r"^LampOrb(East|West)", SODIUM),
    (r"^RocketFlame\d+$", SODIUM),
]

# Neon e brilhos translúcidos grandes que somem (feixes, hologramas, faixas).
HIDE = re.compile(r"^(Beam|\w+Holo|CraterGlow\d+|Strip-?\d+|Hologram|Glow|Ring|RingInner)$")
HIDE_ONLY_IN = {"Beam": ("PlazaGlobe", "PetShop"), "Glow": ("PlazaGlobe",),
                "Ring": ("PlazaGlobe",), "RingInner": ("PlazaGlobe",)}

# Neon que vira tinta sólida: (regex do nome, regex opcional do caminho, cor, material).
NEON_TO_PAINT = [
    (r"^Sparkle[AB]\d+$", None, "pebble", "Slate"),
    (r"^Crystal\d+_\d+$", None, "crystal", "Glass"),
    (r"^StarTop[VHD]\d+$", None, MUSTARD, "Metal"),
    (r"^(Rim|BridgeGlowA|BridgeGlowB|ArchGlow|PillarGlow)East-?\d*$", None, MUSTARD, "SmoothPlastic"),
    (r"^(Rim|BridgeGlowA|BridgeGlowB|ArchGlow|PillarGlow)West-?\d*$", None, PLUM, "SmoothPlastic"),
    (r"^Mine(Front|Back|Side)Trim", None, MUSTARD, "SmoothPlastic"),
    (r"^MineFloorMark\d+$", None, BONE, "SmoothPlastic"),
    (r"^HangarBeamGlow$", None, ORANGE, "Metal"),
    (r"^HangarFloorStripe$", None, MUSTARD, "SmoothPlastic"),
    (r"^Edge-?\d+$", None, MUSTARD, "SmoothPlastic"),
    (r"^LandingRim$", None, MUSTARD, "SmoothPlastic"),
    (r"^SaucerTrim$", None, ORANGE, "Metal"),
    (r"^Trail\d+$", None, PLATE, "Metal"),
    (r"^Display-?\d+$", None, BONE, "SmoothPlastic"),
    (r"^Exhaust\d+$", None, GRAPHITE, "Metal"),
    (r"^(PortalGuide-?\d+|FasciaEdge)$", None, ORANGE, "SmoothPlastic"),
    (r"^CaseRail-?\d+$", None, GRAPHITE, "Metal"),
    (r"^Trim$", r"/Mine/", GRAPHITE, "Metal"),
    (r"^Trim$", None, ORANGE, "SmoothPlastic"),
    (r"^EntryBeacon$", None, ORANGE, "Metal"),
    (r"^CounterEdge$", None, MUSTARD, "SmoothPlastic"),
    (r"^RingInlay\d+$", None, MUSTARD, "SmoothPlastic"),
    (r"^OrbitCore\d+$", None, ORANGE, "Metal"),
    (r"^GatePylonLight-?\d+$", None, BONE, "SmoothPlastic"),
    (r"^Meridian$", None, BRASS, "Metal"),
    (r"^RocketWindow\d+$", None, hexc("2B3A40"), "Glass"),
]

# Peças comuns: (regex do nome, regex opcional do caminho, cor, material).
# A primeira regra que casa vence. "keep" mantém o material atual.
SOLID_RULES = [
    # Chão e terreno
    (r"^Surface$", r"/Ground/", REGOLITH, "Slate"),
    (r"^EdgeBand$", r"/Ground/", REGOLITH_DARK, "Slate"),
    (r"^(Cliff|Drop)\d+$", None, ROCK_DARK, "Slate"),
    (r"^CraterRim\d+$", None, mix(REGOLITH, BONE, 0.08), "Slate"),
    (r"^CraterFloor\d+$", None, REGOLITH_DARK, "Slate"),
    (r"^Stripe\d+$", None, mix(REGOLITH, CONCRETE, 0.25), "Slate"),
    (r"^StripeFill\d+$", None, REGOLITH, "Slate"),
    (r"^(Rock\d+|LeftRock|RightRock)$", None, ROCK, "Rock"),
    (r"^Island(Top|Mid|Low|Tip)\d+$", None, ROCK, "Rock"),
    (r"^BackWall$", r"/Cave/", ROCK_DARK, "Rock"),
    (r"^Arch$", r"/Cave/", WOOD, "WoodPlanks"),
    # Caminhos, pisos e plataformas (só cor/material)
    (r"^\w+Slab$", r"/Walkways/", CONCRETE, "Concrete"),
    (r"^\w+Dash\d+$", r"/Walkways/", mix(MUSTARD, CONCRETE, 0.15), "SmoothPlastic"),
    (r"^\w+Edge-?\d+$", r"/Walkways/", CONCRETE_DARK, "Concrete"),
    (r"^Platform(East|West)$", None, CONCRETE_DARK, "Concrete"),
    (r"^Bridge(East|West)$", None, STEEL, "DiamondPlate"),
    (r"^LandingPad$", r"/Hangar/", STEEL, "DiamondPlate"),
    (r"^LandingPad$", r"/Arrival/", CONCRETE, "Concrete"),
    (r"^MiningPlatform$", None, CONCRETE_DARK, "Concrete"),
    (r"^Floor$", r"/Shop/", CONCRETE, "Concrete"),
    (r"^Plaza$", r"/PetShop/", STEEL, "DiamondPlate"),
    (r"^LandingDeck$", None, CONCRETE, "Concrete"),
    (r"^(Foundation-?\d*|EntryDeck)$", None, CONCRETE, "Concrete"),
    (r"^SilverCollar$", None, STEEL, "DiamondPlate"),
    (r"^FlightDeck$", None, mix(CONCRETE, BONE, 0.12), "Concrete"),
    (r"^CenterInlay$", None, ORANGE, "SmoothPlastic"),
    (r"^(EntryInlay|AisleInlay)$", None, MUSTARD, "SmoothPlastic"),
    (r"^GateFoot-?\d+$", None, CONCRETE_DARK, "Concrete"),
    (r"^Foot$", None, CONCRETE_DARK, "Concrete"),
    # Balcões e terminais (só cor; nomes e tamanhos intactos)
    (r"^(Counter|PurchaseDesk)$", None, ORANGE, "Metal"),
    (r"^Terminal$", None, GRAPHITE, "Metal"),
    (r"^Transmitter$", None, PLATE, "Metal"),
    (r"^TransmitterMast$", None, GRAPHITE, "Metal"),
    (r"^TransmitterDish$", None, BONE, "Metal"),
    # Hangar e nave
    (r"^BackBeam$", None, ORANGE, "Metal"),
    (r"^Support\d+$", None, GRAPHITE, "Metal"),
    (r"^Hull$", None, BONE, "Metal"),
    (r"^(Nose|Wing\d+)$", r"/OrionScout/", ORANGE, "Metal"),
    (r"^Engine\d+$", None, GRAPHITE, "Metal"),
    (r"^LandingGear\d+$", None, PLATE, "Metal"),
    (r"^SaucerHull$", None, BONE, "Metal"),
    # Placares
    (r"^Board(Lifetime|Rebirths)$", None, GRAPHITE, "Metal"),
    (r"^Board\w+Post[LR]$", None, GRAPHITE, "Metal"),
    (r"^Board\w+Base$", None, CONCRETE_DARK, "Concrete"),
    # Expansão: postes, portais, mina profunda
    (r"^\w+Pole-?\d+_-?\d+$", r"/RouteLamps/", GRAPHITE, "Metal"),
    (r"^\w+Orb-?\d+_-?\d+$", r"/RouteLamps/", LAMP_GLASS, "SmoothPlastic"),
    (r"^\w+Post-?\d+$", r"/Gates/", GRAPHITE, "Metal"),
    (r"^\w+Cap-?\d+$", r"/Gates/", ORANGE, "Metal"),
    (r"^\w+Beam$", r"/Gates/", ORANGE, "Metal"),
    (r"^\w+Sign$", r"/Gates/", BONE, "keep"),
    (r"^Pylon\d+$", r"/Rim/", GRAPHITE, "Metal"),
    (r"^PylonOrb\d+$", r"/Rim/", LAMP_GLASS, "SmoothPlastic"),
    (r"^Arch(East|West)$", None, ORANGE, "Metal"),
    (r"^Pillar(East|West)-?\d+$", None, GRAPHITE, "Metal"),
    (r"^Lamp(East|West)", None, GRAPHITE, "Metal"),
    (r"^Sign(East|West)$", None, BONE, "keep"),
    (r"^Orb\d+$", r"/PlazaOrbs/", BONE, "Metal"),
    # Adereços
    (r"^TreeTrunk\d+$", None, WOOD_DARK, "Wood"),
    (r"^TreeCap\d+_\d+$", None, "foliage", "Grass"),
    (r"^RocketBody\d+$", None, BONE, "Metal"),
    (r"^RocketNose\d+$", None, ORANGE, "Metal"),
    (r"^RocketFin\d+_\d+$", None, BRICK, "Metal"),
    (r"^PlanetStand\d+$", None, GRAPHITE, "Metal"),
    (r"^PlanetBall\d+$", r"/Props/", "planetball", "SmoothPlastic"),
    (r"^PlanetRing\d+$", r"/Props/", BRASS, "Metal"),
    (r"^SolarPost\d+$", None, GRAPHITE, "Metal"),
    (r"^SolarFrame\d+$", None, PLATE, "Metal"),
    (r"^SolarPanel\d+$", None, hexc("26323C"), "Metal"),
    (r"^StarPole\d+$", None, GRAPHITE, "Metal"),
    (r"^Cloud\d+_\d+$", None, DUST, "SmoothPlastic"),
    (r"^Planet\d+$", r"/Backdrop/", RUST_PLANET, "SmoothPlastic"),
    (r"^PlanetSpot\d+$", r"/Backdrop/", mix(RUST_PLANET, INK, 0.25), "SmoothPlastic"),
    (r"^PlanetRing\d+$", r"/Backdrop/", mix(BONE, DUST, 0.5), "SmoothPlastic"),
    # Globo da praça: vira um globo pintado (núcleo, continentes e lua)
    (r"^Core$", r"/PlazaGlobe/", PETROL, "SmoothPlastic"),
    (r"^Land\d+$", r"/PlazaGlobe/", mix(MOSS, CONCRETE, 0.3), "SmoothPlastic"),
    (r"^Moon$", r"/PlazaGlobe/", PLATE, "Slate"),
    # Acampamentos e equipamento da mina
    (r"^Tent$", None, CANVAS, "Fabric"),
    (r"^TentBand$", None, ORANGE, "Fabric"),
    (r"^TentDoor$", None, GRAPHITE, "Fabric"),
    (r"^(Log|Seat)\d+$", None, WOOD, "Wood"),
    (r"^Crate\d*[A-C]?$", None, WOOD, "WoodPlanks"),
    (r"^Pole$", r"/Camps/", GRAPHITE, "Metal"),
    (r"^Flag$", None, ORANGE, "Fabric"),
    (r"^Cart\d+Rail[-\d]+$", None, PLATE, "Metal"),
    (r"^Cart\d+Tie\d+$", None, WOOD_DARK, "Wood"),
    (r"^Cart\d+Body$", None, ORANGE, "Metal"),
    (r"^Cart\d+(Trim|Wheel[-\d]+)$", None, GRAPHITE, "Metal"),
    (r"^WorkPole\d+$", None, WOOD, "Wood"),
    (r"^Barrel\d+_\d+$", None, BRICK, "Metal"),
    (r"^BarrelBand\d+_\d+$", None, GRAPHITE, "Metal"),
    # Loja Orion
    (r"^(RearSpine|PortalColumn-?\d+|Mullion-?\d+|DisplaySill-?\d+|SouthSill|ServiceBackboard|CaseTop-?\d+)$",
     None, GRAPHITE, "Metal"),
    (r"^(ServiceWall|VaultPanel-?\d+)$", None, BONE, "Metal"),
    (r"^(EndCap-?\d+|WindowCap-?\d+|FrontRib-?\d+|Fascia)$", None, ORANGE, "Metal"),
    (r"^(OrionName|Tool|Cargo)$", None, BONE, "SmoothPlastic"),
    (r"^DrillMotor$", None, ORANGE, "Metal"),
    (r"^(DrillHead|DrillGrip)$", None, GRAPHITE, "Metal"),
    (r"^PackShell$", None, PETROL, "Metal"),
    (r"^(PackLatch|PackTank-?\d+)$", None, PLATE, "Metal"),
    # Placas de direção
    (r"^Stem$", None, GRAPHITE, "Metal"),
    (r"^Face$", r"/Mine/", ORANGE, "SmoothPlastic"),
    (r"^Face$", None, BONE, "SmoothPlastic"),
    # Estação de Venda
    (r"^BackWall$", None, BONE, "Metal"),
    (r"^(MachineWall|IntakeCrown|ScreenRail|ConveyorBase|DrumSeal|BinLip\d+)$", None, GRAPHITE, "Metal"),
    (r"^(Pylon-?[\d.]+|Shoulder-?[\d.]+|Hood)$", None, ORANGE, "Metal"),
    (r"^(StationName|CounterName|InteriorLight)$", None, BONE, "SmoothPlastic"),
    (r"^(Roller\d+|ExtractorPipe|ExtractorRiser)$", None, PLATE, "Metal"),
    (r"^IntakeDrum$", None, MUSTARD, "Metal"),
    (r"^Bin-?\d+$", None, PETROL, "Metal"),
    # Astrolábio e horizonte
    (r"^Mast$", None, GRAPHITE, "Metal"),
    (r"^Core$", r"/OrionAstrolabe/", ORANGE, "Metal"),
    (r"^Orbit\d+$", None, BRASS, "Metal"),
    (r"^OrbitFrame\d+$", None, GRAPHITE, "Metal"),
    (r"^GatePylon-?\d+$", None, ORANGE, "Metal"),
    (r"^FarPlanet$", None, RUST_PLANET, "SmoothPlastic"),
    # Suportes invisíveis das placas (BillboardGui): só a cor.
    (r"^(\w*Sign|Welcome)$", None, BONE, "keep"),
    (r"^PlanetHalo$", None, DUST, "SmoothPlastic"),
]

# Rotação leve (1–4°) só em peças soltas e decorativas.
LOOSE = [
    (re.compile(r"^Rock\d+$"), "/Props/", True),            # pedras: giro + inclinação
    (re.compile(r"^Crate\d*[A-C]?$"), None, False),               # caixotes: só giro
]
SIGN_MODELS = {"Mine", "Commerce", "Pets", "East", "SaleFork"}  # placas de direção inteiras

TEXT_CASE = {
    "PRAÇA ORION\nTERRA NOVA": "Praça Orion\nTerra Nova",
    "ESTAÇÃO DE PETS\nOVNI DE RESGATE": "Estação de Pets\nOVNI de resgate",
    "ESTAÇÃO DE PETS": "Estação de Pets",
    "ESTAÇÃO DE VENDA": "Estação de Venda",
    "ENTREGA DE MINÉRIOS": "Entrega de minérios",
    "CAVERNA AZUL\nÁrea futura": "Caverna Azul\nÁrea futura",
    "MINERAÇÃO\nClique nos depósitos": "Mineração\nClique nos depósitos",
    "MINA PROFUNDA\nLESTE": "Mina Profunda\nLeste",
    "MINA PROFUNDA\nOESTE": "Mina Profunda\nOeste",
    "HANGAR ORION": "Hangar Orion",
    "LOJA ORION": "Loja Orion",
    "VENDA  /  HANGAR": "Venda / Hangar",
}
# Placas de fundo laranja (portais e mina); as demais são osso.
ORANGE_SIGNS = re.compile(r"/(Gates/\w+Sign|DeepMines/Sign(East|West)|MiningAreas/MiningSign)/")
OSWALD_BOLD = {"Font": {"family": "rbxasset://fonts/families/Oswald.json", "weight": "Bold", "style": "Normal"}}

# ----------------------------------------------------------------- execução

stats = {"parts": 0, "neon_before": 0, "neon_after": 0, "neon_painted": 0, "hidden": 0,
         "lights": 0, "lights_off": 0, "labels": 0, "rotated": 0, "unmatched": []}


def set_color(props, rgb):
    props["Color"] = rgb_list(rgb)


def rule_color(token, props, path):
    old = color_of(props)
    if token == "pebble":
        return mix(REGOLITH, BONE, 0.12 + unit(path, "peb") * 0.18)
    if token == "crystal":
        # Cristal sem brilho: tom original escurecido e dessaturado.
        h, l, s = colorsys.rgb_to_hls(*(old or PETROL))
        return colorsys.hls_to_rgb(h, 0.42, min(s, 0.45))
    if token == "foliage":
        return FOLIAGE[int(unit(path, "leaf") * len(FOLIAGE))]
    if token == "planetball":
        return (PETROL, MUSTARD, BRICK, MOSS)[int(unit(path, "pb") * 4)]
    return token


def restyle_part(props, name, path):
    material = props.get("Material", "Plastic")
    if material == "Neon":
        stats["neon_before"] += 1
    # 1) Luzes de sinalização: continuam neon, com cor de lâmpada real.
    if material == "Neon":
        for pattern, color in KEEP_NEON:
            if re.match(pattern, name):
                if color is not None:
                    set_color(props, worn(color, path))
                stats["neon_after"] += 1
                return True
    # 2) Feixes, hologramas e faixas translúcidas: somem.
    if HIDE.match(name):
        parents = HIDE_ONLY_IN.get(name)
        if parents is None or any("/" + p + "/" in path for p in parents):
            if material in ("Neon", "ForceField") or props.get("Transparency", 0) > 0:
                props["Material"] = "SmoothPlastic"
                props["Transparency"] = 1
                stats["hidden"] += 1
                if material == "Neon":
                    stats["neon_painted"] += 1
                return True
    # 3) Neon restante: vira tinta sólida.
    if material == "Neon":
        for pattern, where, color, new_material in NEON_TO_PAINT:
            if re.match(pattern, name) and (where is None or re.search(where, path)):
                set_color(props, worn(rule_color(color, props, path), path))
                props["Material"] = new_material
                if props.get("Transparency", 0) > 0 and new_material != "Glass":
                    props["Transparency"] = 0
                stats["neon_painted"] += 1
                return True
        set_color(props, worn(nearest_accent(color_of(props)), path))
        props["Material"] = "SmoothPlastic"
        props["Transparency"] = 0
        stats["neon_painted"] += 1
        stats["unmatched"].append(path + " (neon)")
        return True
    # 4) Vidro e minério à mostra nos carrinhos/acampamentos: intocados.
    if material in ("Glass", "ForceField", "Ice"):
        return False
    for pattern, where, color, new_material in SOLID_RULES:
        if re.match(pattern, name) and (where is None or re.search(where, path)):
            set_color(props, worn(rule_color(color, props, path), path))
            if new_material != "keep":
                props["Material"] = new_material
            if "/PlazaGlobe/" in path and props.get("Transparency", 0) < 1:
                props["Transparency"] = 0  # globo pintado, não holograma
            return True
    # Sem regra: osso ou grafite conforme a claridade original.
    old = color_of(props)
    if old is None:
        return False
    lightness = colorsys.rgb_to_hls(*old)[1]
    set_color(props, worn(BONE if lightness > 0.55 else GRAPHITE, path))
    if material in ("Plastic", "SmoothPlastic"):
        props["Material"] = "Metal"
    stats["unmatched"].append(path)
    return True


def restyle_light(node, path):
    props = node.setdefault("$properties", {})
    owner = path.rsplit("/", 2)[-2]
    if re.match(r"^(Crystal\d+_\d+|StarTop[VHD]\d+|CraterGlow\d+)$", owner):
        props["Enabled"] = False
        stats["lights_off"] += 1
        return
    if owner == "Ember":
        props["Color"] = rgb_list(hexc("FF9A4A"))
    elif owner == "TransmitterBeacon":
        props["Color"] = rgb_list(SIGNAL_RED)
    else:
        props["Color"] = rgb_list(SODIUM)
        if "Brightness" in props:
            props["Brightness"] = round(min(props["Brightness"], 1.0) * 0.9, 2)
    stats["lights"] += 1


def restyle_label(node, path, surface):
    props = node.setdefault("$properties", {})
    props.pop("Font", None)
    props["FontFace"] = OSWALD_BOLD
    props["TextColor3"] = rgb_list(INK)
    text = props.get("Text")
    if text in TEXT_CASE:
        props["Text"] = TEXT_CASE[text]
    if not surface:
        background = ORANGE if ORANGE_SIGNS.search(path + "/") else BONE
        props["BackgroundColor3"] = rgb_list(background)
        props["BackgroundTransparency"] = 0
    for child_name, child in node.items():
        if child_name.startswith("$") or not isinstance(child, dict):
            continue
        cls = child.get("$className")
        cprops = child.setdefault("$properties", {})
        if cls == "UIStroke":
            cprops["Color"] = rgb_list(OUTLINE)
            cprops["Thickness"] = 2
            cprops["ApplyStrokeMode"] = "Border"
        elif cls == "UICorner":
            cprops["CornerRadius"] = {"UDim": [0, 4]}
    stats["labels"] += 1


def walk(node, path, inside_ore=False):
    if not isinstance(node, dict):
        return
    name = path.rsplit("/", 1)[-1]
    cls = node.get("$className")
    inside_ore = inside_ore or name == "OreDeposits"
    if not inside_ore:
        if cls in PART_CLASSES and "$properties" in node:
            stats["parts"] += 1 if restyle_part(node["$properties"], name, path) else 0
        elif cls in ("PointLight", "SurfaceLight", "SpotLight"):
            restyle_light(node, path)
        elif cls == "TextLabel":
            surface = "/Type/" in path + "/" or "/Lettering/" in path + "/"
            restyle_label(node, path, surface)
        elif cls == "SurfaceGui":
            node.setdefault("$properties", {})["LightInfluence"] = 1
    elif cls in PART_CLASSES and node.get("$properties", {}).get("Material") == "Neon":
        stats["neon_before"] += 1
        stats["neon_after"] += 1
    for key, child in node.items():
        if not key.startswith("$"):
            walk(child, path + "/" + key, inside_ore)


def rotate_loose(node, path):
    """Pedras e caixotes soltos: giro de 1–4° (pedras também inclinam)."""
    if not isinstance(node, dict):
        return
    name = path.rsplit("/", 1)[-1]
    props = node.get("$properties")
    if node.get("$className") in PART_CLASSES and props and "/OreDeposits/" not in path:
        for pattern, where, tilt in LOOSE:
            if pattern.match(name) and (where is None or where in path):
                yaw = (1 + unit(path, "yaw") * 3) * (1 if unit(path, "ys") < 0.5 else -1)
                orientation = list(props.get("Orientation", [0, 0, 0]))
                orientation[1] = round(orientation[1] + yaw, 2)
                if tilt:
                    roll = (1 + unit(path, "roll") * 2) * (1 if unit(path, "rs") < 0.5 else -1)
                    orientation[2] = round(orientation[2] + roll, 2)
                props["Orientation"] = orientation
                stats["rotated"] += 1
                break
    for key, child in node.items():
        if not key.startswith("$"):
            rotate_loose(child, path + "/" + key)


def rotate_sign(model, path):
    """Gira a placa de direção inteira em torno do pé (1–3°)."""
    parts = {k: v for k, v in model.items() if not k.startswith("$") and v.get("$className") in PART_CLASSES}
    foot = parts.get("Foot")
    if not foot:
        return
    pivot = foot["$properties"]["Position"]
    yaw = (1 + unit(path, "sign") * 2) * (1 if unit(path, "ss") < 0.5 else -1)
    rad = math.radians(yaw)
    cos, sin = math.cos(rad), math.sin(rad)
    for part in parts.values():
        props = part["$properties"]
        x, y, z = props["Position"]
        dx, dz = x - pivot[0], z - pivot[2]
        # Rotação em torno do eixo Y do mundo (mesma convenção do Roblox).
        props["Position"] = [round(pivot[0] + dx * cos + dz * sin, 3), y, round(pivot[2] - dx * sin + dz * cos, 3)]
        orientation = list(props.get("Orientation", [0, 0, 0]))
        orientation[1] = round(orientation[1] + yaw, 2)
        props["Orientation"] = orientation
        stats["rotated"] += 1


LIGHTING = {
    "$properties": {
        "ClockTime": 0,
        "GeographicLatitude": 23,
        "Brightness": 2.2,
        "ExposureCompensation": 0.05,
        "Ambient": [0.27, 0.24, 0.21],
        "OutdoorAmbient": [0.45, 0.41, 0.37],
        "EnvironmentDiffuseScale": 0.35,
        "EnvironmentSpecularScale": 0.45,
        "ColorShift_Top": [0.8, 0.87, 0.98],
        "ColorShift_Bottom": [0.32, 0.24, 0.16],
    },
    "TerraNovaAtmosphere": {"Density": 0.22, "Haze": 0.6, "Offset": 0.1, "Glare": 0,
                            "Color": [0.24, 0.26, 0.3], "Decay": [0.42, 0.36, 0.3]},
    "TerraNovaBloom": {"Intensity": 0.22, "Size": 14, "Threshold": 2.4},
    "TerraNovaSunRays": {"Intensity": 0.015, "Spread": 0.5},
    "TerraNovaSky": {"StarCount": 3000},
    "TerraNovaColor": {"Contrast": 0.06, "Saturation": -0.04, "Brightness": 0.01,
                       "TintColor": [1.0, 0.985, 0.96]},
}


def restyle_lighting():
    path = os.path.join(PROJECT, "default.project.json")
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    lighting = data["tree"]["Lighting"]
    changes = []
    for key, value in LIGHTING["$properties"].items():
        before = lighting["$properties"].get(key)
        if before != value:
            changes.append(f"Lighting.{key}: {before} -> {value}")
            lighting["$properties"][key] = value
    for child, values in LIGHTING.items():
        if child.startswith("$"):
            continue
        props = lighting[child].setdefault("$properties", {})
        for key, value in values.items():
            before = props.get(key)
            if before != value:
                changes.append(f"{child}.{key}: {before} -> {value}")
                props[key] = value
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(data, handle, indent=2, ensure_ascii=False)
        handle.write("\n")
    return changes


def load(name):
    with open(os.path.join(WORLD, name), encoding="utf-8") as handle:
        return json.load(handle)


def already_applied():
    tree = load("terra-nova-expansion.project.json")["tree"]
    sparkle = tree.get("Ground", {}).get("SparkleA0", {}).get("$properties", {})
    return sparkle.get("Material") != "Neon"


def main():
    if already_applied():
        print("O estilo retrô Orion já foi aplicado (brilhos do chão não são mais neon). Nada a fazer.")
        return 0
    per_file = {}
    for name in FILES:
        data = load(name)
        tree = data.get("tree", data)
        before = stats["parts"]
        walk(tree, "")
        rotate_loose(tree, "")
        if name == "orion-wayfinding.project.json":
            for model_name in SIGN_MODELS:
                if model_name in tree:
                    rotate_sign(tree[model_name], "/" + model_name)
        per_file[name] = stats["parts"] - before
        with open(os.path.join(WORLD, name), "w", encoding="utf-8") as handle:
            json.dump(data, handle, indent=2, ensure_ascii=False)
            handle.write("\n")
    changes = restyle_lighting()

    print("Reestilização retrô (Companhia de Mineração Orion)")
    for name, count in per_file.items():
        print(f"  {name}: {count} peças")
    print(f"Peças alteradas: {stats['parts']}")
    print(f"Neon: {stats['neon_before']} -> {stats['neon_after']} "
          f"({stats['neon_painted']} viraram tinta/vidro/pedra, {stats['hidden']} feixes ocultos)")
    print(f"Luzes recoloridas: {stats['lights']}; desligadas: {stats['lights_off']}")
    print(f"Placas/rótulos: {stats['labels']}; peças giradas: {stats['rotated']}")
    if stats["unmatched"]:
        print(f"Sem regra específica ({len(stats['unmatched'])}), usado osso/grafite:")
        for path in stats["unmatched"]:
            print("   ", path)
    print("Lighting:")
    for change in changes:
        print("   ", change)
    return 0


if __name__ == "__main__":
    sys.exit(main())
