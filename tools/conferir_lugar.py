#!/usr/bin/env python3
"""Confere se o Studio consegue ler tudo o que o arquivo do `rojo build` grava.

O Rojo aceita propriedades que o Roblox ignora ao abrir um lugar; o valor some sem aviso.
Compara cada propriedade do .rbxlx com a lista oficial da API (Serialization.CanLoad) e
confere o CFrame de cada peça com Position e Orientation, que são a fonte no projeto.
A lista da API vem do Roblox-Client-Tracker e fica guardada na pasta temporária.

Uso (na raiz do projeto): rojo build … e depois  python3 tools/conferir_lugar.py [arquivo.rbxlx]
"""
import collections, json, os, sys, tempfile, urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fechar_cenario import cframe

API = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json"
EIXOS = "X Y Z R00 R01 R02 R10 R11 R12 R20 R21 R22".split()


def classes():
    cache = Path(os.environ.get("TMPDIR", tempfile.gettempdir())) / "roblox-api-dump.json"
    if not cache.exists():
        with urllib.request.urlopen(API, timeout=90) as r:
            cache.write_bytes(r.read())
    out = {}
    for c in json.loads(cache.read_text(encoding="utf-8"))["Classes"]:
        out[c["Name"]] = (c["Superclass"], {m["Name"]: m["Serialization"]["CanLoad"] for m in c["Members"] if m["MemberType"] == "Property"})
    return out


def carrega(api, classe, nome):
    while classe in api:
        if nome in api[classe][1]:
            return api[classe][1][nome]
        classe = api[classe][0]
    return True  # nome interno do arquivo (size, shape…), escrito pelo próprio Rojo


def main():
    arquivo = sys.argv[1] if len(sys.argv) > 1 else "build/GalaxyMiningSimulator.rbxlx"
    api, perdidas, tortas, pecas, lugares = classes(), collections.Counter(), [], 0, set()
    for item in ET.parse(arquivo).getroot().iter("Item"):
        props = {p.get("name"): p for p in item.find("Properties")}
        quadro, posicao = props.get("CFrame"), props.get("Position")
        for nome in props:
            if not carrega(api, item.get("class"), nome) and not (nome in ("Position", "Orientation") and quadro is not None):
                perdidas[f"{item.get('class')}.{nome}"] += 1
        if quadro is None or posicao is None:
            continue
        pecas += 1
        ler = lambda e, nomes: [float(e.find(n).text) for n in nomes]
        giro = ler(props["Orientation"], "XYZ") if "Orientation" in props else (0, 0, 0)
        real = ler(quadro, EIXOS)
        lugares.add(tuple(real[:3]))
        if max(abs(a - b) for a, b in zip(real, cframe(ler(posicao, "XYZ"), giro))) > 0.001:
            tortas.append(props["Name"].text)
    for nome, n in perdidas.most_common():
        print(f"O Studio ignora {nome} em {n} objetos")
    if tortas:
        print(f"{len(tortas)} peças com CFrame diferente de Position/Orientation (ex.: {', '.join(tortas[:3])})")
    if perdidas or tortas or not pecas:
        sys.exit("O lugar abriria errado no Studio. Rode: python3 tools/fechar_cenario.py")
    print(f"Lugar legível pelo Studio: {pecas} peças em {len(lugares)} posições: OK")


if __name__ == "__main__":
    main()
