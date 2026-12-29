#!/usr/bin/env python3
"""Simulação simples da economia do Galaxy Mining Simulator.

Lê os números de src/shared/MiningConfig.luau (parse por expressões regulares,
sem executar Luau) e simula um jogador "eficiente":

- 1 golpe a cada HitInterval (0,2 s), golpes = ceil(resistência / poder total);
- poder total = ferramenta x (1 + pets, limitado a BonusCap); sem treino, perks,
  boosts, renascimento ou VIP (cenário conservador, sem Robux);
- minera sempre o minério liberado de maior Créditos/s, enche a mochila e anda
  até vender: Estação (WALK_SECONDS), posto da mina (POST_SECONDS, preço
  SalePost.Rate) ou terminal do planeta (distância da planta, planet_layout);
  a partir do nível de AutoSell pode usar a venda automática se render mais;
- antes de cada licença desce o Buraco Sem Fundo (DIVES) e acende estrelas do Céu;
- veios dourados entram pela média (chance + garantia); meteoros não entram;
- compra sempre o próximo item mais barato entre: próxima ferramenta, próxima
  mochila, próxima área (se nível e área anterior permitirem) e ovos da fase
  (quantidade fixa por ovo, bônus de pets "típico" da fase, ver PET_PLAN).

Imprime tempos de liberação de áreas, compras de ferramentas, golpes por
minério e verifica as metas de balanceamento. Sai com código 1 se uma meta
falhar. Uso: python3 tools/simulate_economy.py [--verbose]
"""
import math
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import planet_layout

ROOT = pathlib.Path(__file__).resolve().parent.parent
CONFIG = ROOT / "src" / "shared" / "MiningConfig.luau"

WALK_SECONDS = 20.0  # ida e volta mina <-> Estação de Venda, por mochila
POST_SECONDS = 7.0  # ida e volta mina <-> posto da mina
WALK_SPEED = 16.0  # studs/s
STOP_SECONDS = 3.0  # parar, usar o balcão e voltar a mirar
CRACK_SHARE = 0.6  # parte dos golpes dados no depósito com a rachadura acesa
GUARDIAN_MIN_BLOWS = 70  # Config.Guardian.MinBlows
FIGHT_UPTIME = 0.65  # parte da luta em que se consegue bater (o resto é desviar e quebrar o escudo)
FIGHT_SECONDS = 110.0  # ir à cratera, vencer o guardião e voltar
# Buraco Sem Fundo: descidas por mundo, duração e andares de cada uma, e quantas estrelas
# do Céu já estão acesas ao chegar a cada mundo (medianas dos bots, docs/RELATORIO-BOTS.md).
DIVES, DIVE_SECONDS, DIVE_FLOORS = 3, 220.0, 15
STARS_ON_ARRIVAL = (4, 7, 9, 10, 11, 12, 13, 14, 14, 15)


def planet_walk(planet):
    """Ida e volta média dos depósitos até o balcão do planeta, pela planta."""
    lay = planet_layout.LAYOUT[planet]
    spots = [p for ore in lay["deposits"] for p in ore]
    mean = sum(math.dist(p, lay["sale"]) for p in spots) / len(spots)
    return 2 * mean / WALK_SPEED + STOP_SECONDS


DT = 1.0  # passo da simulação (s)
PLANETS = ("Vulkar", "Cryon", "Nebulon", "Lanchonia", "Banhonia", "Recreio",
           "Pixelonia", "Pijamia", "Festolandia", "Brainrot")

# Pets "típicos": ao comprar o ovo (Count aberturas), o bônus equipado passa a
# ser Bonus (soma estimada dos melhores pets prováveis nos espaços do momento).
PET_PLAN = {
    "StarEgg": {"Count": 1, "Bonus": 0.10, "After": None},  # Lumini garantido
    "CometEgg": {"Count": 3, "Bonus": 0.35, "After": "East"},  # Nebbi + Rokko (2 espaços)
    "NovaEgg": {"Count": 3, "Bonus": 0.57, "After": "West"},  # Zapi + Glacio
    "MagmaEgg": {"Count": 3, "Bonus": 1.47, "After": "Vulkar"},  # Pyrra + Magmor + Glacio
    "FrostEgg": {"Count": 3, "Bonus": 2.05, "After": "Cryon"},  # Pinguix + Yetin + Magmor
    "PrismEgg": {"Count": 3, "Bonus": 2.95, "After": "Nebulon"},  # Prismo + Vazix + Yetin
    "LancheEgg": {"Count": 3, "Bonus": 4.8, "After": "Lanchonia"},  # Salsichau + Fritouriço + Astralis
    "BanhoEgg": {"Count": 3, "Bonus": 7.7, "After": "Banhonia"},  # Patonildo + Papelúcio + Sashimiau
    "RecreioEgg": {"Count": 3, "Bonus": 14, "After": "Recreio"},  # Lapirafa + Mochiluga + Desentupolvo
    "PixelEgg": {"Count": 3, "Bonus": 26, "After": "Pixelonia"},  # Joystinha + Controlagarto + Colacol
    "PijamaEgg": {"Count": 3, "Bonus": 48, "After": "Pijamia"},  # Pantufoca + Contovelha + Joystinha
    "FestaEgg": {"Count": 3, "Bonus": 91, "After": "Festolandia"},  # Cornetucano + Bexigau + Pantufoca
    "BrainrotEgg": {"Count": 3, "Bonus": 303, "After": "Brainrot"},  # Sapoleone + Pombolini + Cornetucano
}


# ---------------------------------------------------------------- parse
def section(text, name):
    match = re.search(r"^\t" + name + r" = table\.freeze\(\{\n(.*?)^\t\}\),", text, re.M | re.S)
    if not match:
        raise SystemExit(f"Seção {name} não encontrada em {CONFIG}")
    return match.group(1)


def fields(body):
    out = {}
    for key, value in re.findall(r"(\w+) = (\"[^\"]*\"|-?[\d.]+|true|false)", body):
        if key in out:
            continue
        out[key] = value.strip('"') if value.startswith('"') else (
            value == "true" if value in ("true", "false") else float(value))
    return out


def list_entries(body):
    chunks = re.split(r"^\t\ttable\.freeze\(\{ ", body, flags=re.M)
    entries = []
    for chunk in chunks[1:]:
        entry = fields(chunk)
        ores = re.search(r"Ores = table\.freeze\(\{([^}]*)\}", chunk)
        if ores:
            entry["Ores"] = re.findall(r"\"(\w+)\"", ores.group(1))
        odds = re.search(r"Odds = table\.freeze\(\{(.*?)\}\)", chunk, re.S)
        if odds:
            entry["Odds"] = [(pet, float(chance)) for pet, chance in
                             re.findall(r"\{ \"(\w+)\", ([\d.]+) \}", odds.group(1))]
        entries.append(entry)
    return entries


def map_entries(body):
    out = {}
    for key, inner in re.findall(r"^\t\t(\w+) = table\.freeze\(\{(.*)\}\),", body, re.M):
        out[key] = fields(inner)
    return out


def load():
    text = CONFIG.read_text(encoding="utf-8")
    config = {
        "Power": float(re.search(r"^\tPower = ([\d.]+)", text, re.M).group(1)),
        "HitInterval": float(re.search(r"^\tHitInterval = ([\d.]+)", text, re.M).group(1)),
        "RelicPower": float(re.search(r"\bRelicPower = ([\d.]+)", text).group(1)),
        "Guardians": {g["Id"]: g for g in list_entries(section(text, "Guardians"))},
        "CrackFactor": float(re.search(r"Crack = table\.freeze\(\{[^}]*?Factor = ([\d.]+)", text).group(1)),
        "GuardianDuration": float(re.search(r"Guardian = table\.freeze\(\{\s*Duration = ([\d.]+)", text).group(1)),
        "BonusCap": float(re.search(r"BonusCap = ([\d.]+)", text).group(1)),
        "LevelXp": [int(x) for x in re.search(r"LevelXp = table\.freeze\(\{([^}]*)\}", text).group(1).split(",")],
        "LevelStepAfter": int(re.search(r"LevelStepAfter = (\d+)", text).group(1)),
        "XpPerPlanetOre": int(re.search(r"XpPerPlanetOre = (\d+)", text).group(1)),
        "XpPerSale": int(re.search(r"XpPerSale = (\d+)", text).group(1)),
        "AutoSell": fields(re.search(r"AutoSell = table\.freeze\(\{([^}]*)\}", text).group(1)),
        "SalePost": fields(re.search(r"SalePost = table\.freeze\(\{([^}]*)\}", text).group(1)),
        "GoldVein": fields(re.search(r"GoldVein = table\.freeze\(\{([^}]*)\}", text).group(1)),
        "Pets": list_entries(section(text, "Pets")),
        "Eggs": list_entries(section(text, "Eggs")),
        "Zones": list_entries(section(text, "Zones")),
        "Backpacks": list_entries(section(text, "Backpacks")),
        "Upgrades": map_entries(section(text, "Upgrades")),
        "Ores": map_entries(section(text, "Ores")),
    }
    gold = config["GoldVein"]
    # Quebras médias até um veio, com sorteio p e garantia na quebra N: (1-(1-p)^N)/p.
    every = (1 - (1 - gold["Chance"]) ** gold["PityOres"]) / gold["Chance"]
    config["GoldBonus"] = gold["ValueFactor"] / every
    # Estrelas da mais barata para a mais cara: bônus acumulados de poder, venda e carga.
    stars = []
    for group in re.findall(r"Stars = table\.freeze\(\{(.*?)\n\t\t\}\), Complete = table\.freeze\(\{([^}]*)\}", section(text, "Sky"), re.S):
        inner = [fields(s) for s in re.findall(r"table\.freeze\(\{([^}]*)\}", group[0])]
        for key, value in fields(group[1]).items():
            if key != "Text":
                inner[-1][key] = inner[-1].get(key, 0) + value
        stars += inner
    config["Stars"] = sorted(stars, key=lambda star: star["Cost"])
    config["PitOres"] = float(re.search(r"\bOres = ([\d.]+), Xp", section(text, "Pit")).group(1))
    return config


def level_of(config, xp):
    levels = config["LevelXp"]
    level = 1
    for index, need in enumerate(levels, start=1):
        if xp >= need:
            level = index
    if level == len(levels):
        level += int((xp - levels[-1]) // config["LevelStepAfter"])
    return level


def hits(resistance, power):
    return max(1, math.ceil(resistance / max(power, 0.01) - 1e-9))


# ---------------------------------------------------------------- simulação
class Player:
    def __init__(self, config):
        self.c = config
        self.time = 0.0
        self.credits = 0.0
        self.xp = 0.0
        self.tool = None
        self.power = config["Power"]
        self.backpack = 0
        self.pet_bonus = 0.0
        self.zones = {"Starter"}
        self.eggs = set()
        self.log = []
        self.fights = []
        self.stars = 0
        self.relics = 0  # guardiões vencidos: um antes de cada licença de planeta

    def total_power(self):
        return self.power * (1 + min(self.pet_bonus, self.c["BonusCap"])) * (1 + self.relics * self.c["RelicPower"]) * (1 + self.sky("Power"))

    def sky(self, field):
        return sum(star.get(field, 0) for star in self.c["Stars"][:self.stars])

    def capacity(self):
        return self.c["Backpacks"][self.backpack]["Capacity"] * (1 + self.sky("Capacity"))

    def ore_rate(self, ore_id):
        """Créditos/s, minérios/s e XP/s minerando só este minério."""
        ore = self.c["Ores"][ore_id]
        per_bag = max(1, int(self.capacity() // ore["Weight"]))
        # Golpes médios: parte dos depósitos com a rachadura acesa, parte sem.
        blows = (CRACK_SHARE * hits(ore["Resistance"], self.total_power() * self.c["CrackFactor"])
                 + (1 - CRACK_SHARE) * hits(ore["Resistance"], self.total_power()))
        mine_time = per_bag * blows * self.c["HitInterval"]
        xp_bag = per_bag * (self.c["XpPerPlanetOre"] if ore.get("Planet") else 1) + min(self.c["XpPerSale"], per_bag)
        gold = self.c["GoldBonus"]  # pago na hora, sempre a 100%
        sale = 1 + self.sky("Sale")
        planet = ore.get("Planet")
        options = [(planet_walk(planet), 1.0)] if planet else [
            (WALK_SECONDS, 1.0), (POST_SECONDS, self.c["SalePost"]["Rate"])]
        auto = self.c["AutoSell"]
        if level_of(self.c, self.xp) >= auto["Level"]:
            options.append((0.0, auto["Rate"]))
        best = max((per_bag * ore["Value"] * sale * (rate + gold) / (mine_time + walk), per_bag / (mine_time + walk),
                    xp_bag / (mine_time + walk)) for walk, rate in options)
        return best

    def unlocked_ores(self):
        for zone in self.c["Zones"]:
            if zone["Id"] in self.zones:
                yield from zone["Ores"]

    def best_ore(self):
        return max(self.unlocked_ores(), key=lambda ore_id: self.ore_rate(ore_id)[0])

    def candidates(self):
        tools = sorted(self.c["Upgrades"].items(), key=lambda kv: kv[1]["Price"])
        nxt = [(u["Price"], "tool", key) for key, u in tools if u["Power"] > self.power][:1]
        if self.backpack + 1 < len(self.c["Backpacks"]):
            nxt.append((self.c["Backpacks"][self.backpack + 1]["Price"], "bag", self.backpack + 1))
        level = level_of(self.c, self.xp)
        for zone in self.c["Zones"]:
            if zone["Id"] in self.zones:
                continue
            if zone.get("Requires") in self.zones and level >= zone["Level"]:
                nxt.append((zone["Price"], "zone", zone["Id"]))
        for egg in self.c["Eggs"]:
            plan = PET_PLAN.get(egg["Id"])
            if plan and egg["Id"] not in self.eggs and (plan["After"] is None or plan["After"] in self.zones):
                if egg.get("Zone") is None or egg["Zone"] in self.zones:
                    nxt.append((egg["Price"] * plan["Count"], "egg", egg["Id"]))
        return nxt

    def buy(self, price, kind, ident):
        self.credits -= price
        if kind == "tool":
            self.tool, self.power = ident, self.c["Upgrades"][ident]["Power"]
        elif kind == "bag":
            self.backpack = ident
        elif kind == "zone":
            self.zones.add(ident)
            if ident in PLANETS:
                # O guardião do mundo anterior precisa cair antes: ida, luta e relíquia.
                self.fights.append((ident, self.total_power()))
                self.relics += 1
                self.time += FIGHT_SECONDS
                # E o Rochedo que segura a rota: descidas, Créditos do tesouro e estrelas novas.
                self.time += DIVES * DIVE_SECONDS
                self.credits += DIVES * DIVE_FLOORS * self.c["PitOres"] * self.c["Ores"][self.best_ore()]["Value"]
                self.stars = STARS_ON_ARRIVAL[PLANETS.index(ident)]
        elif kind == "egg":
            self.eggs.add(ident)
            self.pet_bonus = max(self.pet_bonus, PET_PLAN[ident]["Bonus"])
        self.log.append((self.time, kind, ident, price))

    def step(self):
        # Compra sempre o item disponível mais barato (empate: ordem da lista).
        bought = True
        while bought:
            bought = False
            options = self.candidates()
            target = min(options) if options else None
            if target and self.credits >= target[0]:
                self.buy(*target)
                bought = True
        rate, _, xp_rate = self.ore_rate(self.best_ore())
        self.credits += rate * DT
        self.xp += xp_rate * DT
        self.time += DT

    def finished(self):
        return not self.candidates()


def fmt_time(seconds):
    minutes = seconds / 60
    return f"{int(minutes // 60)}h{int(minutes % 60):02d}" if minutes >= 60 else f"{minutes:.1f} min"


def run(verbose=False):
    config = load()
    player = Player(config)
    failures = []
    ore_phase = {}  # minério -> (zona, tempo de liberação)
    unlock_time = {"Starter": 0.0}
    last_best = None
    best_history = []
    limit = 16 * 3600
    arrival, closing = {}, {}
    previous_zone = None

    def end_rates(zone_id):
        zone = next(z for z in config["Zones"] if z["Id"] == zone_id)
        return [player.ore_rate(o)[0] for o in zone["Ores"]]
    while not player.finished() and player.time < limit:
        before = set(player.zones)
        player.step()
        for zone in player.zones - before:
            unlock_time[zone] = player.time
            # Melhor Cr/s das áreas antigas x novas no momento da licença.
            old = max(player.ore_rate(o)[0] for z in config["Zones"] if z["Id"] in before for o in z["Ores"])
            new_zone = next(z for z in config["Zones"] if z["Id"] == zone)
            new = max(player.ore_rate(o)[0] for o in new_zone["Ores"])
            arrival[zone] = (player.total_power(), old, new)
            if previous_zone is not None:
                closing[previous_zone] = (player.total_power(), end_rates(previous_zone))
            previous_zone = zone
        best = player.best_ore()
        if best != last_best:
            best_history.append((player.time, best, player.ore_rate(best)[0], player.total_power()))
            last_best = best
    if not player.finished():
        failures.append("simulação não terminou em 16 h")
    if previous_zone is not None:
        closing[previous_zone] = (player.total_power(), end_rates(previous_zone))

    zone_by_ore = {ore: z["Id"] for z in config["Zones"] for ore in z["Ores"]}
    print("== Galaxy Mining Simulator: simulação da economia ==")
    print(f"Hipóteses: 1 golpe/{config['HitInterval']} s, {WALK_SECONDS:.0f} s até a Estação, "
          f"{POST_SECONDS:.0f} s até o posto, "
          + ", ".join(f"{p} {planet_walk(p):.0f} s" for p in PLANETS)
          + f", veios dourados +{config['GoldBonus'] * 100:.0f}% do valor minerado, "
          "sem treino/perks/boosts/renascimento/Robux; pets típicos por fase.\n")

    print("-- Áreas liberadas --")
    zones = config["Zones"]
    for index, zone in enumerate(zones):
        t = unlock_time.get(zone["Id"])
        prev = unlock_time.get(zones[index - 1]["Id"]) if index else None
        phase = f"(+{fmt_time(t - prev)} desde a anterior)" if t is not None and prev is not None else ""
        print(f"  {zone['Name']:<16} nível {int(zone['Level']):>2}  {int(zone['Price']):>11,} Cr  "
              f"{fmt_time(t) if t is not None else 'não liberada':>9} {phase}".replace(",", "."))

    print("\n-- Compras --")
    prev_tool_time = 0.0
    tool_gaps = []
    for t, kind, ident, price in player.log:
        name = {"tool": lambda: config["Upgrades"][ident]["Name"],
                "bag": lambda: config["Backpacks"][ident]["Name"],
                "zone": lambda: "Licença " + ident,
                "egg": lambda: f"{PET_PLAN[ident]['Count']}x {ident}"}[kind]()
        extra = ""
        # Intervalo desde a compra anterior (qualquer item): tempo para juntar o preço.
        gap = t - prev_tool_time
        prev_tool_time = t
        if kind == "tool":
            tool_gaps.append((ident, gap, t))
        extra = f"  (+{gap / 60:.1f} min)"
        if verbose or kind in ("tool", "zone", "egg"):
            print(f"  {fmt_time(t):>9}  {kind:<4} {name:<26} {int(price):>11,} Cr{extra}".replace(",", "."))

    print("\n-- Melhor minério ao longo do jogo (Créditos/s) --")
    for t, ore, rate, power in best_history:
        print(f"  {fmt_time(t):>9}  {config['Ores'][ore]['Name']:<22} {rate:>10,.0f} Cr/s  poder {power:,.0f}".replace(",", "."))

    print("\n-- Guardiões (poder ao comprar a licença seguinte) --")
    fights = list(player.fights) + [("fim", player.total_power())]
    for guardian, (_, power) in zip(config["Guardians"].values(), fights):
        blows = hits(guardian["Health"], min(power, guardian["Health"] / GUARDIAN_MIN_BLOWS))
        seconds = blows * config["HitInterval"] / FIGHT_UPTIME
        weak = hits(guardian["Health"], power / 3) * config["HitInterval"]
        print(f"  {guardian['Name']:<26} {blows:>3} golpes, ~{seconds:.0f} s de luta; com 1/3 do poder, {weak:.0f} s só batendo")
        if not 25 <= seconds <= config["GuardianDuration"] * 0.85:
            failures.append(f"guardião {guardian['Id']}: {seconds:.0f} s de luta (meta 25–{config['GuardianDuration'] * 0.85:.0f})")
        if guardian["Id"] != "Brainrot" and weak <= config["GuardianDuration"]:
            failures.append(f"guardião {guardian['Id']}: cai com um terço do poder esperado")

    print("\n-- Golpes por minério dos planetas --")
    # Poder real da simulação (ferramenta x pets) ao liberar o planeta e ao fim da fase.
    for planet in PLANETS:
        zone = next(z for z in zones if z["Id"] == planet)
        if planet not in arrival or planet not in closing:
            continue
        p_start, p_end = arrival[planet][0], closing[planet][0]
        for ore_id in zone["Ores"]:
            ore = config["Ores"][ore_id]
            print(f"  {planet:<8} {ore['Name']:<16} resist. {int(ore['Resistance']):>9,}: "
                  f"{hits(ore['Resistance'], p_start):>3} golpes ao chegar (poder {p_start:,.0f}), "
                  f"{hits(ore['Resistance'], p_end):>2} no fim da fase (poder {p_end:,.0f})".replace(",", "."))
        top = config["Ores"][zone["Ores"][-1]]
        if hits(top["Resistance"], p_start) <= 8:
            failures.append(f"{planet}: minério mais forte já viável ({hits(top['Resistance'], p_start)} golpes) "
                            "com o equipamento da fase anterior")
        for ore_id in zone["Ores"]:
            h = hits(config["Ores"][ore_id]["Resistance"], p_end)
            if not 1 <= h <= 8:
                failures.append(f"{ore_id}: {h} golpes no fim da fase (meta 1–8)")
        first = config["Ores"][zone["Ores"][0]]
        if hits(first["Resistance"], p_start) > 8:
            failures.append(f"{planet}: primeiro minério exige {hits(first['Resistance'], p_start)} golpes ao chegar")

    # ---- metas
    print("\n-- Metas --")
    # Duração de cada fase de planeta: da licença do planeta até a licença do
    # próximo (Brainrot: até a última compra). Terra Nova: até a licença de Vulkar.
    order = ["Starter"] + list(PLANETS)
    for index, planet in enumerate(PLANETS):
        start = unlock_time.get(planet)
        end = unlock_time.get(PLANETS[index + 1]) if index + 1 < len(PLANETS) else player.time
        if start is None or end is None:
            failures.append(f"{planet} não foi liberado")
            continue
        minutes = (end - start) / 60
        # Brainrot: só as compras; depois delas ainda faltam Don Sessentassete e cinquenta andares.
        shortest = 25 if planet == "Brainrot" else 30
        ok = shortest <= minutes <= 80
        print(f"  {'OK ' if ok else 'FALHA'} fase {planet}: {minutes:.1f} min (meta 30–80)")
        if not ok:
            failures.append(f"fase {planet}: {minutes:.1f} min (meta 30–80)")
    if unlock_time.get("Vulkar") is not None:
        print(f"  info Terra Nova até a licença de Vulkar: {fmt_time(unlock_time['Vulkar'])}")
    planet_tools = [(i, g, t) for i, g, t in tool_gaps if config["Upgrades"][i].get("Planet")]
    slow = [(i, g) for i, g, _ in planet_tools if not 60 <= g <= 12 * 60]
    print(f"  {'OK ' if not slow else 'FALHA'} ferramentas dos planetas em 1–12 min desde a compra anterior: "
          + ", ".join(f"{i} {g / 60:.1f}" for i, g, _ in planet_tools))
    for ident, gap in slow:
        failures.append(f"{ident}: {gap / 60:.1f} min desde a compra anterior (meta 1–12)")
    # Monotonicidade: ao liberar o planeta, seu minério rende mais Cr/s que o
    # melhor anterior; no fim da fase, o minério mais forte do planeta é o que mais rende.
    for planet in PLANETS:
        if planet not in arrival:
            continue
        _, old, new = arrival[planet]
        rates = closing[planet][1]
        ok = new > old and rates[-1] >= max(rates)
        print(f"  {'OK ' if ok else 'FALHA'} {planet}: melhor anterior {old:,.0f} Cr/s -> novo {new:,.0f} Cr/s; "
              f"fim da fase {' / '.join(f'{r:,.0f}' for r in rates)} Cr/s".replace(",", "."))
        if not ok:
            failures.append(f"{planet}: progressão de Cr/s dos minérios não é monotônica")
    print(f"\nTempo total até a última compra: {fmt_time(player.time)}")
    if failures:
        print("\nFALHAS:")
        for failure in failures:
            print("  - " + failure)
        return 1
    print("Todas as metas atendidas.")
    return 0


if __name__ == "__main__":
    sys.exit(run("--verbose" in sys.argv))
