#!/usr/bin/env python3
"""Fecha os arquivos de src/world para o mapa funcionar no Studio. Rodar depois de editar
o cenário ou de qualquer gerador. A fonte continua sendo Position e Orientation.

1. CFrame de cada peça, calculado de Position e Orientation. O Roblox não lê Position nem
   Orientation ao ABRIR um lugar (na API: CanLoad = false). Sem o CFrame, o arquivo do
   `rojo build` abre com o mapa inteiro empilhado no ponto zero; pelo Rojo ao vivo funciona,
   e por isso o erro passou despercebido até 30/12/2026.
2. "$ignoreUnknownInstances": false em todo o cenário. Por padrão, o Rojo guarda o que
   encontra a mais num lugar já salvo, e peças de versões antigas ficam misturadas às novas
   (uma nave antiga travou a cena de entrada). Assim, conectar o Rojo remove as sobras. Vale
   só para Workspace/TerraNova e Workspace/Planets; o resto do lugar continua preservado.
3. ZIndexBehavior "Sibling" nas placas com texto. Sem isso o Roblox usa "Global", em que o
   fundo com ZIndex maior cobre o desenho que está dentro dele.

Uso (na raiz do projeto):
  python3 tools/fechar_cenario.py             escreve o que faltar
  python3 tools/fechar_cenario.py --conferir  só confere (sai com 1 se faltar)
"""
import json, math, re, sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
CHAVE = "$ignoreUnknownInstances"
LISTA = re.compile(r"\[\s*((?:-?\d[\d.eE+-]*,\s*)*-?\d[\d.eE+-]*)\s*\]")


def cframe(posicao, orientacao):
    """12 números do Rojo (posição e matriz por linhas). Orientation do Roblox = Ry · Rx · Rz."""
    (sx, cx), (sy, cy), (sz, cz) = ((math.sin(math.radians(a)), math.cos(math.radians(a))) for a in orientacao)
    giro = [cy * cz + sy * sx * sz, sy * sx * cz - cy * sz, sy * cx,
            cx * sz, cx * cz, -sx,
            cy * sx * sz - sy * cz, sy * sz + cy * sx * cz, cy * cx]
    limpo = [round(v, 6) + 0.0 for v in giro]
    return list(posicao) + [int(v) if v == int(v) else v for v in limpo]


def fechar(no):
    """Devolve o nó completo e quantos objetos precisaram mudar."""
    novo, mudou = {}, 0
    for k, v in no.items():
        if k == CHAVE:
            continue
        if k == "$properties" and isinstance(v.get("Position"), list) and len(v["Position"]) == 3:
            v = {p: x for p, x in v.items() if p != "CFrame"}
            v["CFrame"] = cframe(v["Position"], v.get("Orientation") or (0, 0, 0))
        elif k == "$properties" and no.get("$className") in ("SurfaceGui", "BillboardGui"):
            v = {**v, "ZIndexBehavior": "Sibling"}
        elif not k.startswith("$") and isinstance(v, dict):
            v, n = fechar(v)
            mudou += n
        novo[k] = v
        # Nó só com $path herda a marca da raiz do arquivo apontado.
        if k == "$className":
            novo[CHAVE] = False
    proprio = lambda o: {k: v for k, v in o.items() if k.startswith("$")}
    return novo, mudou + (proprio(novo) != proprio(no))


def main():
    conferir, total = "--conferir" in sys.argv, 0
    for arquivo in sorted((RAIZ / "src/world").glob("*.project.json")):
        antes = arquivo.read_text(encoding="utf-8")
        dados = json.loads(antes)
        dados["tree"], mudou = fechar(dados["tree"])
        total += mudou
        if conferir:
            if mudou:
                print(f"{arquivo.name}: {mudou} objetos por fechar")
            continue
        # Listas de números numa linha só: o arquivo fica menor e legível.
        texto = LISTA.sub(lambda m: "[" + re.sub(r"\s+", " ", m.group(1)) + "]", json.dumps(dados, indent=2, ensure_ascii=False)) + "\n"
        assert json.loads(texto) == dados, arquivo.name
        if texto != antes:
            arquivo.write_text(texto, encoding="utf-8")
    if conferir and total:
        sys.exit("Rode: python3 tools/fechar_cenario.py")
    print("Cenário fechado: OK" if conferir else f"{total} objetos atualizados")


if __name__ == "__main__":
    main()
