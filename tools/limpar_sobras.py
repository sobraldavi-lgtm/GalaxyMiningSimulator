#!/usr/bin/env python3
"""Manda o Rojo apagar do cenário o que sobrou de versões antigas.

Por padrão, o Rojo guarda tudo o que encontra a mais dentro de um objeto descrito em
arquivo de projeto. Num lugar salvo no Studio e sincronizado por várias versões, as
peças antigas ficam misturadas às novas: já existiu uma nave "OrionScout" que era
Folder, a nova é Model, e a cena de entrada pegava a antiga e parava.
Com "$ignoreUnknownInstances": false, conectar o Rojo remove essas sobras. Vale só para
Workspace/TerraNova e Workspace/Planets; o resto do lugar continua preservado.

Uso (na raiz do projeto), depois de qualquer gerador de src/world:
  python3 tools/limpar_sobras.py             escreve o que faltar
  python3 tools/limpar_sobras.py --conferir  só confere (sai com 1 se faltar)
"""
import json, sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
CHAVE = "$ignoreUnknownInstances"


def marcar(no):
    """Devolve o nó com a marca logo depois da classe e quantas marcas faltavam."""
    faltavam, novo = 0, {}
    if "$className" in no and no.get(CHAVE) is not False:
        faltavam = 1
    for k, v in no.items():
        if k == CHAVE:
            continue
        if not k.startswith("$") and isinstance(v, dict):
            v, n = marcar(v)
            faltavam += n
        novo[k] = v
        # Nó só com $path herda a marca da raiz do arquivo apontado.
        if k == "$className":
            novo[CHAVE] = False
    return novo, faltavam


def main():
    conferir, total = "--conferir" in sys.argv, 0
    for arquivo in sorted((RAIZ / "src/world").glob("*.project.json")):
        dados = json.loads(arquivo.read_text(encoding="utf-8"))
        dados["tree"], faltavam = marcar(dados["tree"])
        total += faltavam
        if faltavam and conferir:
            print(f"{arquivo.name}: {faltavam} objetos guardariam sobras")
        elif faltavam:
            arquivo.write_text(json.dumps(dados, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    if conferir and total:
        sys.exit("Rode: python3 tools/limpar_sobras.py")
    print("Cenário sem sobras: OK" if conferir else f"{total} objetos marcados")


if __name__ == "__main__":
    main()
