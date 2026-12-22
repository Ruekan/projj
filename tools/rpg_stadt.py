"""P39.0/P47. Inventar und Gegenprobe gegen das letzte Spiel vor dem Konzept."""
import argparse
import collections
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BASE = "45f22d7"


def check(ok, note):
    if not ok:
        raise ValueError(note)


def source(pattern):
    return subprocess.check_output(
        ["git", "-c", f"safe.directory={ROOT.as_posix()}", "show", f"{BASE}:{pattern}"],
        cwd=ROOT, encoding="utf-8"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", action="store_true", help="nur P39.0")
    parser.add_argument("--rows", action="store_true", help="Hausbefund je Block")
    parser.add_argument("--belege", action="store_true", help="Haus, Tätigkeit, Ort, Störung und beide Betroffenen")
    args = parser.parse_args()
    plan = json.loads((ROOT / "data/k04/city.json").read_text(encoding="utf-8"))
    register = json.loads((ROOT / "lowborn/rules/viertel.json").read_text(encoding="utf-8"))
    houses = {row["id"]: row for row in plan["buildings"]}
    people = {row["id"]: row for row in plan["people"]}
    rows = register["houses"]
    check(houses.keys() == rows.keys() and len(rows) == 252, "Hausbestand")
    check(people.keys() == register["ties"].keys() and len(people) == 420, "Bewohner")
    check(len(register["beds"]) == 421, "Bettenbelegung")
    check(len(register["blocks"]) == 63, "Blockzahl")
    check(sorted(h for block in register["blocks"].values() for h in block) == sorted(houses), "Losbestand")
    for key, person in people.items():
        check(register["beds"][person["bed"]] == [person["home"], key], key+" Bett")
        check(person["work"] in houses and person["home"] in houses, key+" Dienst")
        check(register["ties"][key] and register["ties"][key] == person["relations"], key+" Bindung")
        for reason, partner in register["ties"][key]:
            check(reason and partner in people and partner != key, key+" Gegenüber")
    for hid, house in houses.items():
        row = rows[hid]
        check(hid in register["blocks"][house["block"]], hid+" Los")
        check(row["keeper"] in row["users"] and set(row["users"]) == set(house["users"]), hid+" Nutzer")
        check(row["entrances"] == [x["id"] for x in house["entrances"]], hid+" Zugänge")
        check(row["deep"] == (house["interior"] == "deep"), hid+" Tiefe")
    old = json.loads(source("lowborn/rules/viertel.json"))
    for field in ("houses", "beds", "blocks", "ties"):
        check(old[field] == register[field], "K04 gegenüber P38 geändert: "+field)
    old_rules = "\n".join(source("lowborn/game/"+file+".gd") for file in (
        "freies_leben", "umfeld", "alltag/alltag", "alltag/stock", "alltag/access",
        "alltag/trade", "alltag/supply", "wache/wache", "wache/dienst", "wache/gericht", "wache/akten"))
    mentions = set(re.findall(r"B-\d{3}", old_rules)) & houses.keys()
    check("deposit[id]" in source("lowborn/rules/viertel.gd") and "_inventory_check" in old_rules, "P38-Fundmodell")
    deep = {hid for hid, row in rows.items() if row["deep"]}
    check(len(deep) == 43, "43 vertiefte Häuser")
    print(f"P38 {BASE}  Lose 63  Innenausbau {len(deep)} + {len(houses)-len(deep)}"
          f"  konkrete Haus-ID in Alltag/Wache/Umfeld {len(mentions)}, ohne {len(rows)-len(mentions)}")
    print("P38 Hausnennung ist nur ein Suchhinweis. Fund und Verlustreaktion belegen keinen Einzelkonflikt.")
    if not args.baseline:
        src = (ROOT / "lowborn/game/stadttag_faelle.gd").read_text(encoding="utf-8")
        cases = re.findall(r'^\s*"(B-\d{3})":\s*"([^"]+)"', src, re.M)
        check(collections.Counter(k for k, _ in cases) == collections.Counter(houses.keys()), "Fall je Haus")
        split = {hid: row.split("|") for hid, row in cases}
        for hid, case in split.items():
            check(len(case) == 4 and all(case) and case[0] in "WSFTKPUV", hid+" Fallaufbau")
        for i in [1, 2, 3]:
            counts = collections.Counter(v[i] for v in split.values())
            check(len(counts) == 252, f"Doppelung Spalte {i}: {counts.most_common(3)}")
        print("P47  252 verschiedene Störungen, Handlungen und Folgespuren  420 Kontakte  421 Liegeplätze")
    names = {x["id"]: x["code"] for x in plan["districts"]}
    districts = {x["id"]: names[x["district"]] for x in plan["blocks"]}
    if args.rows:
        for block, ids in sorted(register["blocks"].items(), key=lambda p: (districts[p[0]], p[0])):
            entries = " ".join(hid[2:]+("t" if hid in deep else "")+("+" if hid in mentions else "") for hid in ids)
            print(f"| {districts[block]}{block} | {entries or 'Platz, Stände und Brunnen'} |")
    if args.belege and not args.baseline:
        print("| Los | Haus und Zugang | Zuständig und Gegenüber | Aufgabe | Entscheidung | Nach der Hilfe |")
        print("|---|---|---|---|---|---|")
        for hid, row in sorted(rows.items()):
            block = row["block"]
            holder = row["keeper"]
            partner = "npc.sister.luz"
            if holder in people:
                ties = register["ties"][holder]
                partner = next((p for _, p in ties if rows[people[p]["work"]]["block"] != block), ties[-1][1])
            actor = people.get(holder, {"name": "Spielfigur", "role": "Haushalt"})
            _, request, action, result = split[hid]
            print(f"| {districts[block]}{block} | {hid} {houses[hid]['use']} · {houses[hid]['access']} | "
                  f"{actor['name']} ({actor['role']}) und {people[partner]['name']} | "
                  f"{request} | {action} oder morgen nachholen | {result} |")


if __name__ == "__main__":
    main()
