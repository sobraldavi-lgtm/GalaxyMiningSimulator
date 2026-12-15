"""Simula a checagem de linha de visão do servidor (Mining.server.luau) sobre o mapa.

De posições ao redor de cada depósito (5 a 17 studs), traça o raio da cabeça até
o centro, o topo da base e a amostra, ignorando os outros depósitos, e conta quantas
posições seriam recusadas. Aproximação: peças como caixas; o chão-disco é ignorado.
Uso: python3 tools/check_mining_sight.py
"""
import json, os, math, sys
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "world")
parts = []
def load(path):
    d = json.load(open(path)); return d.get("tree", d)
def walk(node, name, base, trail):
    if not isinstance(node, dict): return
    if "$path" in node:
        node = load(os.path.join(base, node["$path"]))
    cls = node.get("$className"); props = node.get("$properties", {})
    if cls in ("Part","WedgePart","CornerWedgePart","MeshPart","TrussPart","SpawnLocation","Seat") :
        pos = props.get("Position"); size = props.get("Size", [4,1,2]); rot=None
        cf = props.get("CFrame")
        if isinstance(cf, dict) and "CFrame" in cf: cf = cf["CFrame"]
        if cf and isinstance(cf, dict):
            pos = cf.get("position"); rot = cf.get("orientation")
        if pos:
            parts.append(dict(name="/".join(trail+[name]), pos=pos, size=size, rot=rot,
                query=props.get("CanQuery", True), shape=props.get("Shape")))
    for k, v in node.items():
        if not k.startswith("$"): walk(v, k, base, trail+[name])
walk(load(os.path.join(root,"terra-nova.project.json")), "TerraNova", root, [])
print("partes:", len(parts), file=sys.stderr)
def box_hit(o, d, p):
    # caixa orientada: transforma o raio para o espaço local
    c = p["pos"]; h = [s/2 for s in p["size"]]
    if p["shape"] == "Ball": h=[min(p["size"])/2]*3
    R = p["rot"]
    if R:
        rel=[o[i]-c[i] for i in range(3)]
        lo=[sum(R[j][i]*rel[j] for j in range(3)) for i in range(3)]
        ld=[sum(R[j][i]*d[j] for j in range(3)) for i in range(3)]
    else:
        lo=[o[i]-c[i] for i in range(3)]; ld=d
    t0, t1 = 0.0, 1.0
    for i in range(3):
        if abs(ld[i]) < 1e-9:
            if abs(lo[i]) > h[i]: return None
        else:
            a=(-h[i]-lo[i])/ld[i]; b=(h[i]-lo[i])/ld[i]
            if a>b: a,b=b,a
            t0=max(t0,a); t1=min(t1,b)
            if t0>t1: return None
    return t0
deps = [p for p in parts if "/OreDeposits/" in p["name"] and p["name"].split("/")[-1].startswith("Base")]
blockers = {}
fails = {}
for dep in deps:
    grp = dep["name"].rsplit("/",1)[0]; idx = dep["name"][-1]
    tgt = dep["pos"]; tot=0; bad=0
    for dist in (5, 8, 11, 14, 17):
        for k in range(16):
            a = 2*math.pi*k/16
            foot = [tgt[0]+math.cos(a)*dist, None, tgt[2]+math.sin(a)*dist]
            # chão: maior topo de peça sob o ponto (aprox AABB sem rotação)
            ground = None
            for p in parts:
                if p["query"] is False: continue
                c=p["pos"]; s=p["size"]
                if p["rot"]: continue
                if abs(foot[0]-c[0])<=s[0]/2 and abs(foot[2]-c[2])<=s[2]/2:
                    top=c[1]+s[1]/2
                    if top < 12 and (ground is None or top>ground): ground=top
            if ground is None: continue
            head=[foot[0], ground+4.5, foot[2]]
            # jogador não pode estar dentro de peça sólida
            tot+=1
            sample=[p for p in parts if p["name"]==grp+"/Sample"+idx][0]
            okany=False; first=None
            for point in (tgt, [tgt[0],tgt[1]+dep["size"][1]/2-0.2,tgt[2]], sample["pos"]):
                d=[point[i]-head[i] for i in range(3)]
                first=None
                for p in parts:
                    if p["query"] is False or p["name"].endswith("Ground/Surface"): continue
                    if "/OreDeposits/" in p["name"] and not (p["name"].startswith(grp+"/Base"+idx) or p["name"].startswith(grp+"/Sample"+idx)): continue
                    t=box_hit(head,d,p)
                    if t is not None and (first is None or t<first[0]): first=(t,p["name"])
                if first is None or first[1].startswith(grp+"/Base"+idx) or first[1].startswith(grp+"/Sample"+idx):
                    okany=True; break
            if not okany:
                bad+=1; blockers[first[1] if first else "nada"]=blockers.get(first[1] if first else "nada",0)+1
    fails[dep["name"]]=(bad,tot)
for k,v in sorted(fails.items()): print(k.replace("TerraNova/OreDeposits/",""), "bloqueado %d/%d"%v)
print("--- principais bloqueadores")
for k,v in sorted(blockers.items(), key=lambda x:-x[1])[:25]: print(v,k)
