#!/usr/bin/env python3
"""Coloca bots para jogar a campanha inteira e conta quem zera primeiro.

Uso (na raiz do projeto, depois do rojo build):
  python3 tools/simular_bots.py [--bots 100] [--servidores 5] [--horas 24] [--saida build/bots.json]
      [--troca "texto antigo=>texto novo"]... [--clicar] [--perfil Renascedor] [--renascer 999]
      [--venda-automatica sim|nao]

Cada servidor é um processo com os scripts reais de src/server e o mapa do .rbxlx
(tools/simulador). --troca altera um script só nesta execução, para medir o efeito
de uma mudança. Os bots seguram o botão para minerar (4,8 golpes/s); --clicar volta ao
clique a clique, no ritmo e no cansaço de cada perfil. Não substitui o Studio nem jogadores de verdade: o ritmo de
clique, os menus e o gosto de cada perfil são suposições, listadas em PERFIS.
"""
import argparse, json, os, random, statistics, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "simulador"))
import simular

# Dez jeitos de jogar × dez bots. Números: cliques/s (só com --clicar), segundos por menu, desvio ao
# andar, erro ao julgar o minério, quanto guarda para a próxima licença, tentativas
# por ovo, ganho mínimo para ir à loja, chance de passear entre viagens.
PERFIS = {
    "Otimizador": dict(cps=(3.6, 4.8), menu=(1.8, 3.0), detour=(1.10, 1.20), error=0.03, saver=0.5, eggs=6, gain=1.15, wander=0.00, rebirths=0),
    "Apressado": dict(cps=(3.8, 4.8), menu=(1.5, 2.6), detour=(1.10, 1.20), error=0.08, saver=0.8, eggs=3, gain=1.4, wander=0.00, rebirths=0),
    "Econômico": dict(cps=(2.8, 3.8), menu=(2.5, 4.0), detour=(1.15, 1.30), error=0.10, saver=0.3, eggs=3, gain=1.1, wander=0.02, rebirths=0),
    "Ferramenteiro": dict(cps=(3.0, 4.2), menu=(2.0, 3.5), detour=(1.15, 1.30), error=0.10, saver=0.3, eggs=3, gain=1.2, wander=0.02, rebirths=0),
    "Mochileiro": dict(cps=(2.8, 3.8), menu=(2.5, 4.0), detour=(1.15, 1.35), error=0.12, saver=0.3, eggs=3, gain=1.2, wander=0.03, rebirths=0),
    "Colecionador": dict(cps=(2.8, 3.8), menu=(2.5, 4.0), detour=(1.15, 1.35), error=0.12, saver=0.2, eggs=30, gain=1.2, wander=0.04, rebirths=0),
    "Renascedor": dict(cps=(3.0, 4.2), menu=(2.0, 3.5), detour=(1.15, 1.30), error=0.10, saver=0.3, eggs=3, gain=1.2, wander=0.02, rebirths=(1, 6)),
    "Guiado": dict(cps=(2.4, 3.4), menu=(3.0, 5.0), detour=(1.20, 1.45), error=0.15, saver=0.4, eggs=3, gain=1.15, wander=0.04, rebirths=0),
    "Celular": dict(cps=(2.0, 3.0), menu=(3.0, 5.5), detour=(1.25, 1.50), error=0.15, saver=0.3, eggs=3, gain=1.2, wander=0.04, rebirths=0),
    "Distraído": dict(cps=(1.8, 2.8), menu=(4.0, 7.0), detour=(1.35, 1.70), error=0.35, saver=0.1, eggs=6, gain=1.1, wander=0.12, rebirths=(0, 1)),
}
# Chance de reagir a tempo ao golpe do guardião e de acompanhar a rachadura ao minerar.
REFLEXO = {
    "Otimizador": (0.92, 0.95), "Apressado": (0.82, 0.7), "Econômico": (0.75, 0.6), "Ferramenteiro": (0.8, 0.7), "Mochileiro": (0.75, 0.6),
    "Colecionador": (0.75, 0.6), "Renascedor": (0.8, 0.7), "Guiado": (0.7, 0.6), "Celular": (0.6, 0.4), "Distraído": (0.5, 0.25),
}
APELIDOS = ("Pedro Lia Caio Bia Davi Nina Theo Duda Igor Malu Enzo Lara Hugo Cora Ravi Gabi Ciro Yara Otto Flor "
            "Noah Mel Luca Iris Beto Tina Alex Jade Rui Vera Zeca Nico Lolo Kika Dino Pipa Toni Zoe Max Lua "
            "Bento Lis Edu Mia Raul Cleo Teo Nara Gil Eva").split()
FINAIS = ["Mina", "Broca", "Pedrada", "Cometa", "Coxinha", "Pato", "Lunar", "Turbo", "Pixel", "67"]


def perfis(total, semente, clicar=False, perfil=None, renascer=None, auto=None):
    rnd = random.Random(semente)
    nomes = [a + b for a in APELIDOS for b in FINAIS]
    rnd.shuffle(nomes)
    out = []
    for i in range(total):
        tipo = perfil or list(PERFIS)[i % len(PERFIS)]
        d = PERFIS[tipo]
        rebirths = d["rebirths"] if isinstance(d["rebirths"], int) else rnd.randint(*d["rebirths"])
        ordem = ["Capacity", "Sale", "Power"]
        rnd.shuffle(ordem)
        out.append(dict(
            id=5000 + i, seed=semente * 1000 + i, name=nomes[i], kind=tipo, cps=round(rnd.uniform(*d["cps"]), 2),
            menu=round(rnd.uniform(*d["menu"]), 2), detour=round(rnd.uniform(*d["detour"]), 2), error=d["error"],
            saver=d["saver"], eggTries=d["eggs"], minGain=d["gain"], wander=d["wander"], rebirths=rebirths,
            stamina=round(rnd.uniform(25, 70), 1), rest=round(rnd.uniform(2, 7) * (2 if tipo == "Distraído" else 1), 1),
            errand=round(rnd.uniform(60, 150)), patience=round(rnd.uniform(60, 160)), auto=tipo in ("Otimizador", "Apressado") or rnd.random() < 0.55,
            shortcut=tipo in ("Otimizador", "Apressado") or rnd.random() < 0.6, tidy=tipo != "Distraído" and rnd.random() < 0.8,
            meteors=rnd.random() < (0.3 if tipo == "Apressado" else 0.6), attention=1 if tipo == "Guiado" else round(rnd.uniform(0.4, 1), 2),
            intro=round(rnd.uniform(6, 40)), perks=ordem))
        out[-1].update(dodge=REFLEXO[tipo][0], crack=REFLEXO[tipo][1], brave=round(rnd.uniform(0.75, 1.1), 2))
        # Buraco: de quanto em quanto tempo desce por gosto, por onde começa o Céu e a expedição preferida.
        ceu = ["Cat", "Mole", "Pig"]
        gosto = random.Random(semente * 7919 + i)  # sorteio à parte: não muda o resto do perfil
        gosto.shuffle(ceu)
        out[-1].update(pitEvery=round(gosto.uniform(240, 900)), sky=ceu, trip=gosto.choice(["Walk", "Walk", "Trip"]))
        if not clicar:
            out[-1].update(cps=4.8, stamina=out[-1]["stamina"] * 4)
        if renascer is not None:
            out[-1]["rebirths"] = renascer
        if auto is not None:
            out[-1]["auto"] = auto
    return out


def luau(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, (list, tuple)):
        return "{" + ",".join(map(luau, v)) + "}"
    if isinstance(v, dict):
        return "{" + ",".join(f"{k}={luau(x)}" for k, x in v.items()) + "}"
    return repr(v)


def rodar(total=100, servidores=5, horas=24, semente=67, trocas=(), **extras):
    base = simular.montar("@@CENARIO@@", trocas)
    cenario = (Path(__file__).resolve().parent / "simulador/cenario_bots.luau").read_text()
    todos = perfis(total, semente, **extras)
    grupos = [todos[i::servidores] for i in range(servidores)]

    def um(grupo):
        cabeca = f"local LIMITE = {horas * 3600}\nlocal BOTS = {luau(grupo)}\n"
        r = simular.executar(base.replace("@@CENARIO@@", cabeca + cenario), ("-O2",))
        bots, erros, fim = [], [], None
        ranks = {}
        for linha in r.stdout.splitlines():
            if linha.startswith("LOG\tBOT\t"):
                bots.append(json.loads(linha[8:]))
            elif linha.startswith("LOG\tRANK\t"):
                x = json.loads(linha[9:])
                ranks[x["store"]] = x["values"] or {}
            elif linha.startswith(("ERRO\t", "AVISO\t")):
                erros.append(linha)
            elif linha.startswith("FIM\t"):
                fim = int(linha[4:])
        if r.returncode or fim is None:
            raise SystemExit("Servidor de bots parou: " + r.stdout[-1500:] + r.stderr[-3000:])
        return bots, ranks, erros

    with ThreadPoolExecutor(os.cpu_count()) as pool:
        partes = list(pool.map(um, grupos))
    bots, ranks, erros = [], {}, []
    for i, (b, r, e) in enumerate(partes):
        for x in b:
            x["server"] = i + 1
        bots += b
        erros += e
        for k, v in r.items():
            ranks.setdefault(k, {}).update(v)
    perfil = {p["name"]: p for p in todos}
    for b in bots:
        b["profile"] = perfil[b["name"]]
    return dict(bots=bots, ranks=ranks, errors=erros)


def hm(s):
    return f"{int(s // 3600)}h{int(s % 3600 // 60):02d}" if s else "não zerou"


def resumo(dados):
    bots = dados["bots"]
    fim = sorted((b for b in bots if b["finish"]), key=lambda b: b["finish"])
    print(f"{len(fim)} de {len(bots)} zeraram; avisos/erros do servidor: {len(dados['errors'])}")
    for e in dados["errors"][:5]:
        print("  ", e[:300])
    if not fim:
        return
    print("Primeiro:", fim[0]["name"], fim[0]["kind"], hm(fim[0]["finish"]), "| mediana", hm(statistics.median(b["finish"] for b in fim)),
          "| último", fim[-1]["name"], hm(fim[-1]["finish"]))
    for tipo in PERFIS:
        g = [b["finish"] for b in fim if b["kind"] == tipo]
        n = sum(b["kind"] == tipo for b in bots)
        if n:
            print(f"  {tipo:<14} {len(g)}/{n}  melhor {hm(min(g)) if g else '-':>6}  mediana {hm(statistics.median(g)) if g else '-':>6}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bots", type=int, default=100)
    ap.add_argument("--servidores", type=int, default=5)
    ap.add_argument("--horas", type=float, default=24)
    ap.add_argument("--semente", type=int, default=67)
    ap.add_argument("--saida", default="build/bots.json")
    ap.add_argument("--troca", action="append", default=[])
    ap.add_argument("--clicar", action="store_true")
    ap.add_argument("--perfil", choices=list(PERFIS))
    ap.add_argument("--renascer", type=int)
    ap.add_argument("--venda-automatica", choices=("sim", "nao"))
    a = ap.parse_args()
    dados = rodar(a.bots, a.servidores, a.horas, a.semente, [tuple(t.split("=>", 1)) for t in a.troca],
                  clicar=a.clicar, perfil=a.perfil, renascer=a.renascer,
                  auto=None if a.venda_automatica is None else a.venda_automatica == "sim")
    Path(a.saida).write_text(json.dumps(dados, ensure_ascii=False))
    resumo(dados)
    if any(e.startswith("ERRO") for e in dados["errors"]):
        sys.exit(1)


if __name__ == "__main__":
    main()
