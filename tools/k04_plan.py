"""K04 · Stadtbuch erzeugen oder ausschließlich gegen den abgelegten Stand prüfen."""
from k04_checks import validate
from k04_register import register
from pathlib import Path
import argparse
import json
from k04_space import bid, roads
from k04_life import calendar, populate
from k04_map import svg

ROOT = Path(__file__).resolve().parents[1]
SRC, OUT = ROOT/"data/k04/seed.json", ROOT/"data/k04/city.json"


def unique(pairs):
    result={}
    for key,v in pairs:
        if key in result:
            raise ValueError(f"Doppeltes Feld {key}")
        result[key]=v
    return result


def load():
    return json.loads(SRC.read_text("utf8"),object_pairs_hook=unique)


def build(seed):
    roads(seed)
    populate(seed)
    calendar(seed)
    seed["scenarios"]=[
        dict(id=key,people=["npc."+n for n in names.split()],buildings=[bid(i) for i in places])
        for key,names,places in [
            ("S01.window","player grocer.lenz courier.rika",[51,52]),
            ("S02.ring","player mayor.hedwig herald.diet goldsmith.oswin buyer.otto fence.mira",[138,158,74,71,19]),
            ("S03.key","player grocer.lenz host.grete tap.tilo",[51,52,54]),
            ("S04.failure","player jailer.tomas guard.mara sister.luz",[1,2,163,161]),
            ("S05.light","player clerk.elin guard.veit",[108,30]),
            ("S06.city","porter.annet miller.urs cook.sana king.alrik guard.jost page.ivo steward.uta dienst.116",[64,229,184,185,173])]]
    return seed


def products(c):
    d={}
    errors=validate(c,d)
    if errors:
        raise ValueError(errors[:8])
    picture=svg(c)
    rows={k:c[k] for k in ("districts","people","buildings","nodes","edges","shifts","posts")}
    dump=lambda v:json.dumps(v,ensure_ascii=False,separators=(",",":"))
    html=(ROOT/"tools/k04_atlas.html").read_text("utf8").replace("@@MAP@@",picture).replace(
        "@@DATA@@",dump(rows).replace("<",r"\u003c"))
    encoded="{\n"+",\n".join('  '+dump(k)+': '+("[\n    "+",\n    ".join(map(dump,v))+"\n  ]"
                         if isinstance(v,list) else dump(v)) for k,v in c.items())+"\n}\n"
    return {OUT:encoded,ROOT/"docs/K04-Register.md":register(c,d),
            ROOT/"docs/K04-Stadtplan.svg":picture,ROOT/"docs/K04-Stadtplan.html":html}


def audit_matrix(road):
    import re
    rows=[[col.strip() for col in line.split("|")[1:-1]] for line in road.splitlines() if line.startswith("|")]
    packages=[row[0].split()[0] for row in rows if len(row)==5 and re.match(r"[PM]\d",row[0])]
    expected=set("""P20 P21a P21b P22a P22b P23a P23b P24a P24b P25 P26 P27 P28 P29a P29b
        P30a P30b P31a P31b P32 P33 P34a P34b P35 P36 P37 P39a P39b P39c P39d P39e M40""".split())
    expected.update("P38."+k for k in "PMTHBARC")
    if set(packages)!=expected or len(packages)!=len(expected):
        raise ValueError("Paketfolge unvollständig")
    req=[row for row in rows if len(row)==4 and re.match("V[0-9]",row[0])]
    old=[row for row in rows if len(row)==3 and row[0].startswith(("P0","P1","Jede Format"))]
    if [r[0].split()[0] for r in req]!=[f"V{i:02}" for i in range(1,26)]:
        raise ValueError("Anforderungsfolge")
    if [r[0] for r in old]!=["P04.4"]+[f"P{i:02}" for i in range(5,18)]+["Jede Formatänderung"]:
        raise ValueError("Altauftrag fehlt")
    if {t for r in old for t in re.findall(r"T\d+",r[2])}!={f"T{i:02}" for i in range(1,17)}:
        raise ValueError("Altprobe fehlt")
    valid={f"{kind}{i:02}" for kind,n in [("S",6),("T",16),("R",17)] for i in range(1,n+1)}
    for row in req+old:
        if not all(row) or not set(row[1].split())<=expected or (len(row)==4 and not set(row[2].split())<=valid):
            raise ValueError("Zuordnung "+row[0])
    if {x for r in req for x in r[2].split()}!=valid:
        raise ValueError("Prüfmatrix unvollständig")
    for row in rows:
        if len(row)==5 and row[0].split()[0] in expected:
            if not all(row) or "A " not in row[3] or "M " not in row[3] or not re.match(r"\d+–\d+",row[4]):
                raise ValueError("Paketvertrag "+row[0])


def check():
    import re
    import hashlib
    import xml.etree.ElementTree as ET
    stored=json.loads(OUT.read_text("utf8"),object_pairs_hook=unique)
    errors=validate(stored)
    if errors:
        raise ValueError(errors[:8])
    docs=ROOT/"docs"
    for path,body in products(build(load())).items():
        if path.read_text("utf8")!=body:
            raise ValueError("Erzeugnis veraltet "+path.name)
    picture=ET.parse(docs/"K04-Stadtplan.svg")
    zones={e.get("id"):e.get("data-zone") for e in picture.iter() if e.get("data-zone")}
    if zones!={b["id"]:b["district"] for b in stored["buildings"]}:
        raise ValueError("Kartenzuordnung")
    preview=json.loads((SRC.parent/"preview.json").read_text("utf8"))
    for name in ("K04-Burg.png","K04-Stadtplan.png","K04-Stadtplan.svg"):
        f=docs/name
        data=f.read_bytes() if name.endswith(".png") else f.read_text("utf8").encode()
        if hashlib.sha256(data).hexdigest()!=preview[name]:
            raise ValueError("Vorschau veraltet "+name)
    doc=lambda name:(docs/(name+".md")).read_text("utf8")
    road=doc("K04-Roadmap")
    audit_matrix(road)
    if f'Alle {len(zones)} Häuser und {len(stored["people"])} NPC' not in road:
        raise ValueError("Mengen V07")
    if sorted(re.findall(r"^### (S\d+\.\w+)",doc("K04-Spiel"),re.M))!=sorted(x["id"] for x in stored["scenarios"]):
        raise ValueError("Papierszenarien")
    assets=json.loads((ROOT/"assets/k04_plan.json").read_text("utf8"))
    catalog=json.loads((ROOT/"assets/catalog.json").read_text("utf8"))
    groups={g["id"] for g in catalog["groups"]}
    rows=assets["districts"]
    if sorted(x["code"] for x in rows)!=sorted(d["code"] for d in stored["districts"]):
        raise ValueError("Grafikbedarf")
    for row in rows:
        if (row["package"]!="P38."+row["code"] or not all(row.values()) or
                not set(row["inspect"])<=groups or "| "+row["package"]+" ·" not in road):
            raise ValueError("Viertelbedarf "+row["code"])
    for f in [*docs.glob("K*.md"),*docs.glob("P04*.md"),
              *(docs/(n+".md") for n in ("ARCHITECTURE","STATE","ART_DIRECTION","QUALITY","ROADMAP","DESIGN"))]:
        body=f.read_text("utf8")
        for link in re.findall(r"\]\(([^ )]+)\)",body):
            if ":" not in link and not (docs/link.split("#")[0]).exists():
                raise ValueError(f"{f.name} verweist ins Leere {link}")
        if f.name.startswith("K04") and re.search(r"192 (?:Baukörper|Gebäude)|228 (?:Personen|NPC)",body):
            raise ValueError("Altes Mengenziel "+f.name)
    for f in (ROOT/"tools/codex/skills").glob("lowborn-*/SKILL.md"):
        body=f.read_text("utf8")
        for path in re.findall(r"(?:docs|assets|data)/[\w/.-]+\.(?:md|json)",body):
            if not (ROOT/path).is_file():
                raise ValueError(f"{f.parent.name} verweist ins Leere {path}")
        if "192/228" in body or "V01–V07" in body:
            raise ValueError("Alte Planung "+f.parent.name)
    return stored


def main():
    parser=argparse.ArgumentParser()
    group=parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--check",action="store_true")
    group.add_argument("--write",action="store_true")
    args=parser.parse_args()
    if args.write:
        c=build(load())
        for path,body in products(c).items():
            path.write_text(body,encoding="utf8",newline="\n")
    else:
        c=check()
    print(c["city"])


if __name__=="__main__":
    main()
