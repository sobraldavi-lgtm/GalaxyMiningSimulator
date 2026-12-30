"""Adapta o cenário ao relevo de src/server/TerrainShape.luau (pode rodar de novo).

Remove as montanhas feitas de blocos empilhados e acrescenta o que o Terrain não
faz: fumaça e brilho das crateras de Vulkar. Também refaz os pinheiros de Cryon.
Uso: python3 tools/build_terrain_scenery.py
"""
import json, math, os, random
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "world")

def abre(n): return json.load(open(os.path.join(W, n + ".project.json"), encoding="utf-8"))
def grava(n, d):
    with open(os.path.join(W, n + ".project.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=2); f.write("\n")
def cor(h): return [round(int(h[i:i + 2], 16) / 255, 3) for i in (1, 3, 5)]

def peca(size, pos, color, mat="SmoothPlastic", yaw=None, t=0, **filhos):
    p = {"Anchored": True, "CanCollide": False, "CanTouch": False, "CanQuery": False, "CastShadow": False,
         "Size": size, "Color": color, "Material": mat, "Transparency": t}
    if yaw is None: p["Position"] = pos
    else:
        c, s = math.cos(yaw), math.sin(yaw)
        p["CFrame"] = {"CFrame": {"position": pos, "orientation": [[round(c, 5), 0, round(s, 5)], [0, 1, 0], [round(-s, 5), 0, round(c, 5)]]}}
    return {"$className": "Part", "$properties": p, **filhos}

def fumaca(tamanho, ritmo):
    return {"$className": "ParticleEmitter", "$properties": {
        "Color": {"ColorSequence": {"keypoints": [{"time": 0, "color": cor("#7A3A22")}, {"time": 0.25, "color": cor("#4A3C3A")}, {"time": 1, "color": cor("#2A2526")}]}},
        "Size": {"NumberSequence": {"keypoints": [{"time": 0, "value": tamanho * 0.5, "envelope": 0}, {"time": 1, "value": tamanho * 2, "envelope": 1}]}},
        "Transparency": {"NumberSequence": {"keypoints": [{"time": 0, "value": 0.55, "envelope": 0}, {"time": 0.6, "value": 0.72, "envelope": 0}, {"time": 1, "value": 1, "envelope": 0}]}},
        "Texture": "rbxasset://textures/particles/smoke_main.dds",
        "Lifetime": {"NumberRange": [6, 9]}, "Rate": ritmo, "Speed": {"NumberRange": [7, 11]},
        "SpreadAngle": {"Vector2": [9, 9]}, "Acceleration": [1.2, 0.6, 0], "LightEmission": 0.05, "LightInfluence": 0.6}}

def tira(no, nomes=(), prefixos=()):
    for k in list(no):
        if k in nomes or any(k.startswith(p) for p in prefixos): del no[k]

def vulkar():
    d = abre("planet-vulkar-art"); t = d["tree"]
    tira(t, ("Volcano", "Horizon"))
    # Centros e alturas iguais aos cones de TerrainShape.
    v = {"$className": "Folder"}
    for i, (x, z, y, raio, brilho) in enumerate([(6, -178, 78, 11, 4), (168, -98, 40, 6, 2), (-176, -72, 47, 7, 2), (-128, 158, 30, 5, 1.5)]):
        v[f"Cratera{i}"] = peca([raio, 1, raio], [2400 + x, y, z], cor("#FF7A28"), t=1,
            Fumaca=fumaca(raio * 1.3, 5 if i == 0 else 2),
            Brilho={"$className": "PointLight", "$properties": {"Color": cor("#FF7A28"), "Range": 60, "Brightness": brilho, "Shadows": False}})
    t["Crateras"] = v
    grava("planet-vulkar-art", d)

def cryon():
    d = abre("planet-cryon-art"); t = d["tree"]
    tira(t, ("GlacialPeak", "Horizon", "SnowMounds"))
    tira(t, ("Aurora",))
    # Pinheiros: cinco andares que afinam, cada um com dois blocos girados 45 graus
    # e uma camada de neve por cima. O tronco original define lugar e tamanho.
    rng = random.Random(7); p = t["Pines"]; tira(p, prefixos=("Tier", "Snow", "Andar", "Neve", "Ponta"))
    for nome in [k for k in p if k.startswith("Trunk")]:
        x, _, z = p[nome]["$properties"]["Position"]; s = p[nome]["$properties"]["Size"][1] / 1.3
        n, giro, y = nome[5:], rng.uniform(0, 1.5), 3.2 * s
        verde = [round(c * rng.uniform(0.9, 1.15), 3) for c in (0.13, 0.36, 0.33)]
        for k in range(5):
            w = (8.6 - k * 1.6) * s; giro += 0.35
            for lado in (0, 1):
                p[f"Andar{n}_{k}{lado}"] = peca([round(w, 2), round(1.5 * s, 2), round(w * 0.72, 2)], [x, round(y, 2), z], [round(min(1, c * (1 + 0.09 * k)), 3) for c in verde], "Grass", yaw=giro + lado * math.pi / 2)
            p[f"Neve{n}_{k}"] = peca([round(w * 0.8, 2), round(0.45 * s, 2), round(w * 0.62, 2)], [x, round(y + 0.85 * s, 2), z], [0.93, 0.96, 0.99], "Snow", yaw=giro + 0.785)
            y += 2.0 * s
        p[f"Ponta{n}"] = peca([round(0.9 * s, 2), round(1.5 * s, 2), round(0.9 * s, 2)], [x, round(y - 0.3 * s, 2), z], [0.93, 0.96, 0.99], "Snow", yaw=giro)
    grava("planet-cryon-art", d)

def nebulon():
    d = abre("planet-nebulon-art"); t = d["tree"]
    tira(t.get("Horizon", {}), prefixos=("Rock", "Obelisk"))
    grava("planet-nebulon-art", d)

def discos():
    for n in ("planet-vulkar", "planet-cryon", "planet-nebulon", "planet-lanchonia", "planet-banhonia", "planet-recreio",
              "planet-pixelonia", "planet-pijamia", "planet-festolandia", "planet-brainrot"):
        d = abre(n); tira(d["tree"]["Ground"], prefixos=("Cliff",)); grava(n, d)
    d = abre("terra-nova-expansion"); tira(d["tree"], ("Rim",)); grava("terra-nova-expansion", d)
    d = abre("terra-nova-frontier"); tira(d["tree"], ("Borda",)); grava("terra-nova-frontier", d)

def clareia():
    """Rocha quase preta vira cinza-avermelhada (Vulkar) ou violeta (Nebulon) legível à noite."""
    tons = {"planet-vulkar": ("Basalt", (1, 0.84, 0.76)), "planet-nebulon": ("Slate", (1, 1, 1))}
    for base, (material, matiz) in tons.items():
        for n in (base, base + "-art"):
            d = abre(n)
            def anda(no):
                p = no.get("$properties", {})
                c = p.get("Color")
                if c and p.get("Material") == material and 0 < max(c) < 0.3:
                    k = (0.31 + max(c) / 2) / max(c)
                    p["Color"] = [round(v * k * m, 3) for v, m in zip(c, matiz)]
                for f, v in no.items():
                    if not f.startswith("$") and isinstance(v, dict): anda(v)
            anda(d["tree"]); grava(n, d)

vulkar(); cryon(); nebulon(); discos(); clareia()
