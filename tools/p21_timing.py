"""P21b. Wegzeiten der K04-Woche gegen beide Uhrtakte rechnen, ohne NPC-Simulation."""
import json
from math import ceil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def week(city,pace):
    duty = {(s["person"],day):s["post"] for s in city["shifts"] for day in s["days"]}
    metres = {frozenset((r["a"],r["b"])):r["m"] for r in city["edges"]}
    walks = late = absolute = longest = 0
    worst = ""
    for person in city["people"]:
        key = person["id"]
        for day in range(1,8):
            if "shift" in person:
                plan = duty.get((key,day),"frei")
            else:
                plan = person.get("exceptions",{}).get(str(day),"frei" if person["rest"]==day else "Werktag")
            for start,end,to,action,*extra in person["plans"][plan]:
                if action!="Weg":
                    continue
                route = extra[0]
                distance = sum(metres[frozenset((a,b))] for a,b in zip(route,route[1:]))
                load = 0.68 if key=="npc.porter.annet" and to=="B-229" else 1.0
                needed = ceil(distance/(66/16*load*pace))
                gap = needed+2-(end-start)
                walks += 1
                late += gap>0
                absolute += gap>2
                if gap>longest:
                    longest = gap
                    worst = f"{key} Tag {day} {route[0]} → {to}"
    return dict(pace=pace,legs=walks,missing_reserve=late,late_even_without_reserve=absolute,
                max_gap_min=longest,worst=worst)


def check():
    city = json.loads((ROOT/"data/k04/city.json").read_text("utf8"))
    results = [week(city,k) for k in (3,4)]
    if not results[0]["legs"] or results[0]["legs"]!=results[1]["legs"] or results[1]["missing_reserve"]:
        raise ValueError(f"Wegzeit {results}")
    for result in results:
        print("R02 Woche",result)


if __name__=="__main__":
    check()
