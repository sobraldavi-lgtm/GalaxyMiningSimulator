#!/usr/bin/env python3
"""Executa o jogo inteiro (servidor + cliente) no Luau CLI com um Roblox simulado.

Uso (na raiz do projeto):
  rojo build default.project.json -o build/GalaxyMiningSimulator.rbxlx
  python3 tools/simulador/simular.py tools/simulador/cenario_entrada.luau [pasta-dos-quadros]

O cenário (arquivo Luau) controla o relógio com Sim.start/Sim.run e pode salvar
quadros com Sim.shot(nome). Os quadros viram imagens com tools/simulador/desenhar.mjs.
A API do Roblox (classes, propriedades e enums) vem de globalTypes.d.luau, do
projeto luau-lsp; propriedade inexistente gera erro. Não substitui o Studio.
A variável LUGAR troca o .rbxlx (por exemplo, um lugar com sobras de versões antigas).
PARTE=2/3 roda só a segunda de três partes, nos cenários que se dividem (PARTE e PARTES no Luau).
"""
import os, re, subprocess, sys, tempfile, urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
AQUI = Path(__file__).resolve().parent
TIPOS = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau"
TMP = Path(os.environ.get("TMPDIR", tempfile.gettempdir()))


def tipos():
    cache = TMP / "globalTypes.d.luau"
    if not cache.exists():
        with urllib.request.urlopen(TIPOS, timeout=60) as r:
            cache.write_bytes(r.read())
    return cache.read_text()


def classes(texto):
    out, atual = {}, None
    for linha in texto.splitlines():
        m = re.match(r"declare extern type (\w+)(?: extends (\w+))? with", linha)
        if m:
            atual = m.group(1)
            out[atual] = {"s": m.group(2), "p": {}}
            continue
        if linha.startswith("end"):
            atual = None
        if not atual:
            continue
        m = re.match(r"\s+function (\w+)", linha)
        if m:
            out[atual]["p"].setdefault(m.group(1), "method")
            continue
        m = re.match(r"\s+(\w+): (.+?)\s*$", linha)
        if m:
            t = m.group(2)
            if t.startswith("RBXScriptSignal"):
                t = "signal"
            elif "->" in t:
                t = "callback"
            else:
                t = t.rstrip("?")
            out[atual]["p"][m.group(1)] = t
    return out


# Valores numéricos dos enums usados no .rbxlx (o arquivo de tipos só traz nomes).
VALORES = {
    "Material": dict(Plastic=256, SmoothPlastic=272, Neon=288, Wood=512, WoodPlanks=528, Marble=784, Basalt=788,
                     Slate=800, CrackedLava=804, Concrete=816, Limestone=820, Granite=832, Pavement=836, Brick=848,
                     Pebble=864, Cobblestone=880, Rock=896, Sandstone=912, CorrodedMetal=1040, DiamondPlate=1056,
                     Foil=1072, Metal=1088, Grass=1280, LeafyGrass=1284, Sand=1296, Fabric=1312, Snow=1328, Mud=1344,
                     Ground=1360, Asphalt=1376, Salt=1392, Ice=1536, Glacier=1552, Glass=1568, ForceField=1584,
                     Leather=2307, Cardboard=2304, Carpet=2305, CeramicTiles=2306, ClayRoofTiles=2308, Plaster=2309,
                     RoofShingles=2310, Rubber=2311, Air=1792, Water=2048),
    "PartType": dict(Ball=0, Block=1, Cylinder=2, Wedge=3, CornerWedge=4),
    "NormalId": dict(Right=0, Top=1, Back=2, Left=3, Bottom=4, Front=5),
    "TextXAlignment": dict(Left=0, Right=1, Center=2), "TextYAlignment": dict(Top=0, Center=1, Bottom=2),
    "SurfaceGuiSizingMode": dict(FixedSize=0, PixelsPerStud=1), "FillDirection": dict(Horizontal=0, Vertical=1),
    "MeshType": dict(Head=0, Torso=1, Wedge=2, Sphere=3, Cylinder=4, FileMesh=5, Brick=6),
    "SortOrder": dict(Name=0, Custom=1, LayoutOrder=2), "ApplyStrokeMode": dict(Contextual=0, Border=1),
    "HorizontalAlignment": dict(Center=0, Left=1, Right=2), "VerticalAlignment": dict(Center=0, Top=1, Bottom=2),
}


def num(e, n):
    x = e.find(n)
    return x.text if x is not None else "0"


def lua(s):
    n = 0
    while "]" + "=" * n + "]" in s or s.endswith("]" + "=" * n):
        n += 1
    return "[" + "=" * n + "[\n" + s + "]" + "=" * n + "]"


def cena(fontes):
    raiz = ET.parse(os.environ.get("LUGAR") or RAIZ / "build/GalaxyMiningSimulator.rbxlx").getroot()
    linhas = []
    cont = [0]

    def visita(item, pai):
        cont[0] += 1
        eu = str(cont[0])
        classe = item.get("class")
        props = item.find("Properties")
        nome, campos = classe, []
        for p in props if props is not None else []:
            k, t = p.get("name"), p.tag
            if t == "Vector3" and k in ("Position", "Orientation"):
                continue  # o Roblox não lê estes dois ao abrir um lugar: vale o CFrame
            if k == "Name":
                nome = p.text or classe
            elif k == "Source":
                chave = f"{nome}#{eu}"
                fontes[chave] = p.text or ""
                campos.append(f"$source:s:{chave}")
            elif t in ("Vector3",):
                v = f"{num(p,'X')},{num(p,'Y')},{num(p,'Z')}"
                campos.append(f"{'Size' if k == 'size' else k}:v:{v}")
            elif t == "CoordinateFrame":
                campos.append("CFrame:f:" + ",".join(num(p, c) for c in "X Y Z R00 R01 R02 R10 R11 R12 R20 R21 R22".split()))
            elif t == "Color3uint8":
                n = int(p.text)
                campos.append(f"Color:c:{(n>>16&255)/255:.4f},{(n>>8&255)/255:.4f},{(n&255)/255:.4f}")
            elif t == "Color3":
                campos.append(f"{k}:c:{num(p,'R')},{num(p,'G')},{num(p,'B')}")
            elif t == "UDim2":
                campos.append(f"{k}:u:{num(p,'XS')},{num(p,'XO')},{num(p,'YS')},{num(p,'YO')}")
            elif t == "UDim":
                campos.append(f"{k}:d:{num(p,'S')},{num(p,'O')}")
            elif t == "Vector2":
                campos.append(f"{k}:w:{num(p,'X')},{num(p,'Y')}")
            elif t in ("NumberSequence", "ColorSequence", "NumberRange"):
                campos.append(f"{k}:{dict(NumberSequence='N', ColorSequence='C', NumberRange='R')[t]}:" + ",".join(p.text.split()))
            elif t == "Font":
                campos.append(f"{k}:F:{p.find('Family')[0].text}|")
            elif t == "token":
                campos.append(f"{'Shape' if k == 'shape' else k}:e:{p.text}")
            elif t == "bool":
                campos.append(f"{k}:b:{1 if p.text == 'true' else 0}")
            elif t in ("float", "int", "double", "int64"):
                campos.append(f"{k}:n:{p.text}")
            elif t == "string":
                campos.append(f"{k}:s:" + (p.text or "").replace("\t", "\\t").replace("\n", "\\n"))
            elif t == "BinaryString" and k == "AttributesSerialize" and p.text:
                campos.extend(atributos(p.text))
        linhas.append("\t".join([eu, pai, classe, nome] + campos))
        for f in item.findall("Item"):
            visita(f, eu)

    for item in raiz.findall("Item"):
        visita(item, "0")
    return "\n".join(linhas) + "\n"


def atributos(b64):
    import base64, struct
    b = base64.b64decode(b64)
    n = struct.unpack_from("<I", b)[0]
    i, out = 4, []

    def texto():
        nonlocal i
        t = struct.unpack_from("<I", b, i)[0]
        i += 4 + t
        return b[i - t:i].decode()

    for _ in range(n):
        k = texto()
        tipo = b[i]
        i += 1
        if tipo == 2:
            out.append(f"@{k}:s:{texto()}")
        elif tipo == 3:
            out.append(f"@{k}:b:{b[i]}")
            i += 1
        elif tipo == 6:
            out.append(f"@{k}:n:{struct.unpack_from('<d', b, i)[0]}")
            i += 8
        else:
            raise SystemExit(f"atributo {k}: tipo {tipo} sem suporte no simulador")
    return out


def montar(cenario_txt, trocas=()):
    """Programa Luau completo: API, cena do .rbxlx, simulador e cenário.

    trocas: (texto antigo, texto novo) aplicadas ao único script de src/ que tiver o
    texto, só nesta execução, para medir uma mudança sem editar o jogo.
    """
    api = classes(tipos())
    fontes = {}
    mundo = cena(fontes)
    for antigo, novo in trocas:
        alvo = [k for k in fontes if antigo in fontes[k]]
        if len(alvo) != 1 or fontes[alvo[0]].count(antigo) != 1:
            raise SystemExit(f"troca não encontrada (ou repetida): {antigo}")
        fontes[alvo[0]] = fontes[alvo[0]].replace(antigo, novo)
    partes = ["CLASSES = {"]
    enums = {}
    for nome, c in api.items():
        if nome.endswith("_INTERNAL"):
            e = nome[4:-9]
            enums[e] = [k for k, t in c["p"].items() if t == "Enum" + e]
            continue
        if nome.startswith("Enum") and nome != "Enum":
            continue
        ps = ",".join(f'["{k}"]="{t if len(t) < 40 and chr(34) not in t else "any"}"' for k, t in c["p"].items())
        partes.append(f'["{nome}"]={{s={chr(34)+c["s"]+chr(34) if c["s"] else "nil"},p={{{ps}}}}},')
    partes.append("}\nENUMS = {")
    for e, itens in enums.items():
        v = VALORES.get(e, {})
        partes.append(f'["{e}"]={{' + ",".join(f'["{k}"]={v.get(k, 10000 + i)}' for i, k in enumerate(itens)) + "},")
    partes.append("}")
    # Classe pai fora da lista (ex.: tipos base) vira raiz.
    partes.append("for _, c in pairs(CLASSES) do if c.s and not CLASSES[c.s] then c.s = nil end end")
    partes.append("SCENE = " + lua(mundo))
    partes.append("SOURCES = {}")
    partes += [f"SOURCES[ {lua(k)} ] = " + lua(v) for k, v in fontes.items()]
    # Um arquivo só: dados, simulador e cenário (cada um em seu escopo).
    return "do " + "\n".join(partes) + "\n end\ndo " + (AQUI / "roblox.luau").read_text() \
        + "\nend\nlocal certo, motivo = xpcall(function()\n" + cenario_txt \
        + "\nend, function(e) return tostring(e) .. '\\n' .. debug.traceback() end)\nSim.finish()\nif not certo then error(motivo, 0) end\n"


def executar(programa, opcoes=()):
    TMP.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=TMP) as d:
        arquivo = Path(d) / "tudo.luau"
        arquivo.write_text(programa)
        return subprocess.run(["luau", *opcoes, str(arquivo)], capture_output=True, text=True)


def main():
    cenario = Path(sys.argv[1])
    pasta = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    parte, partes = os.environ.get("PARTE", "1/1").split("/")
    r = executar(montar(f"local PARTE, PARTES = {int(parte)}, {int(partes)} " + cenario.read_text()))
    erros = None
    for linha in r.stdout.splitlines():
        if linha.startswith("QUADRO\t"):
            _, nome, js = linha.split("\t", 2)
            if pasta:
                pasta.mkdir(parents=True, exist_ok=True)
                (pasta / f"{nome}.json").write_text(js)
        elif linha.startswith("FIM\t"):
            erros = int(linha[4:])
        else:
            print(linha)
    if r.returncode or erros is None:
        print(r.stderr[-3000:])
        raise SystemExit("Simulação interrompida")
    if erros:
        raise SystemExit(f"{erros} erro(s) de execução")
    print("Simulação OK: nenhum erro de execução")


if __name__ == "__main__":
    main()
