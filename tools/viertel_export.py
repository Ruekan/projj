"""Statische Haus-, Bett- und Kontaktzuordnung aus dem abgenommenen Baubuch."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "lowborn/rules/viertel.json"


def motifs():
    def read(name):
        return json.loads((ROOT / "assets" / (name + ".json")).read_text("utf8"))
    groups = {r["id"] for r in read("catalog")["groups"]}
    production = read("production")
    docs = read("k04_plan")["districts"]
    result = {}
    for district, spec in zip(("arm", "markt", "handel", "handwerk", "burger", "reich", "amt", "burg"), docs, strict=True):
        result[district] = []
        for key in spec["inspect"]:
            item = production[key + "_01"]
            if key not in groups or not item["technical"] or not item["visual"]:
                raise ValueError(key)
            if not (ROOT / item["source"]).is_file() or not (ROOT / "lowborn" / item["export"][6:]).is_file():
                raise FileNotFoundError(key)
            result[district].append(item["export"])
    return result


def compile_city():
    city = json.loads((ROOT / "data/k04/city.json").read_text("utf8"))
    houses = {}
    blocks = {b["id"]: [] for b in city["blocks"]}
    people = {p["id"]: p for p in [city["player"], *city["people"]]}
    for b in city["buildings"]:
        blocks[b["block"]].append(b["id"])
        keeper = min(b["users"], key=lambda uid: (
            people[uid].get("work") != b["id"], people[uid]["home"] != b["id"], uid))
        houses[b["id"]] = dict(keeper=keeper, deep=b["interior"] == "deep", beds=b["beds"],
                               block=b["block"], households=b["households"], users=b["users"],
                               entrances=[v["id"] for v in b["entrances"]])
    beds, ties = {}, {}
    for p in [city["player"], *city["people"]]:
        if p["bed"] in beds or p["household"] not in houses[p["home"]]["households"]:
            raise ValueError(p["id"])
        beds[p["bed"]] = [p["home"], p["id"]]
        if "relations" in p:
            ties[p["id"]] = p["relations"]
    if (len(blocks), len(houses), len(beds), len(ties)) != (63, 252, 421, 420):
        raise ValueError("Unvollständiges Baubuch")
    return dict(blocks=blocks, houses=houses, beds=beds, ties=ties, motifs=motifs())


def encode():
    return "{\n" + ",\n".join(
        f'  "{key}": {{\n' + ",\n".join(
            f'    "{name}": ' + json.dumps(row, ensure_ascii=False)
            for name, row in sorted(table.items())) + "\n  }"
        for key, table in compile_city().items()) + "\n}\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    output = encode()
    if args.write:
        OUT.write_text(output, "utf8", newline="\n")
    if OUT.read_text("utf8") != output:
        raise SystemExit("Viertelbestand weicht ab")
    print("R12 | Baubuch 63 Lose, 252 Häuser, 421 Schlafstellen und 420 Bindungslisten")
