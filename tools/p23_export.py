"""Abgeleiteter Wochenkalender. Kein Schreiben durch eine normale Prüfung."""
import argparse
import json
from pathlib import Path
import k04_plan

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "lowborn/rules/wochenplan.tres"


def build(city):
    errors = k04_plan.validate(city)
    if errors:
        raise ValueError(errors[:4])
    shifts = {(s["person"], d): s["post"] for s in city["shifts"] for d in s["days"]}
    rows = []
    beds = set()
    for person in sorted(city["people"], key=lambda p: p["id"]):
        days = []
        for d in range(1, 8):
            if "shift" in person:
                key = shifts.get((person["id"], d), "frei")
            else:
                default = "frei" if d == person["rest"] else "Werktag"
                key = person.get("exceptions", {}).get(str(d), default)
            if key not in person["plans"]:
                raise ValueError(f"{person['id']}.plans/{key}")
            days.append(key)
        if person["bed"] in beds:
            raise ValueError(person["bed"])
        beds.add(person["bed"])
        row = {key: person[key] for key in ("id", "name", "role", "bed", "home", "work",
               "wait_at", "fallback", "rest", "plans", "royal", "grants")}
        row["days"] = days
        rows.append(row)
    if len(rows) != city["city"]["simulated_population"] or len(rows) != 420:
        raise ValueError("Vollbestand")
    encode = lambda v: json.dumps(v, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    return ('[gd_resource type="Resource" load_steps=2 format=3]\n\n'
            '[ext_resource type="Script" path="res://rules/week_book.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\nversion = 1\n'
            'capacity = '+encode({b["id"]: b["capacity"] for b in city["buildings"]})+
            '\nsource = [\n'+",\n".join(map(encode, rows))+'\n]\n')


def check(write=False):
    data = json.loads((ROOT / "data/k04/city.json").read_text("utf8"), object_pairs_hook=k04_plan.unique)
    text = build(data)
    if write:
        OUT.write_text(text, "utf8", newline="\n")
    if OUT.read_text("utf8") != text:
        raise ValueError("Wochenplan weicht von K04 ab")
    print("P23 Kalender, Bewohner, Betten und Wege stimmen mit K04 überein")


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("--write", action="store_true")
    check(args.parse_args().write)
