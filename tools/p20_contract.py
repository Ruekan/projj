"""Übergabedaten prüfen. Ein Hausziel allein erlaubt keine Übertragung."""
from hashlib import sha256
import json
from pathlib import Path
from k04_plan import unique
from p20_history import SOURCES

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data/p20"
ROUTE = "d5ee4dce719fb26f918bfcf70e1e00d45f620e4b61b93bc9f13afca06a01f893"


def require(condition, name):
    if not condition:
        raise ValueError("P20 "+name)


def load(name):
    return json.loads((DATA/name).read_text("utf8"),object_pairs_hook=unique)


def check_history(rows):
    require(len(rows)==4, "Archivumfang")
    for v,row in enumerate(rows,1):
        require(row["version"]==v and row["serializer"]==SOURCES[v-1], "Quellstand")
        magic,digest,body=row["envelope"].split("\n",2)
        require(magic=="LOWBORN" and digest==sha256(body.encode()).hexdigest(),"Archivdatei")
        d=json.loads(body,object_pairs_hook=unique)
        require(d["version"]==v and d["serial"]==40+v,"Archivformat")
        for field,start in [("view",2),("city",3),("elevated",4)]:
            require((field in d)==(v>=start),f"v{v} {field}")
        require(d["iron"]==["own","stolen","stock","stock"][v-1],"Altbarren")
        if v==1:
            require(d["day"]["stashed"],"v1 Strohlager")
        if v==2:
            require(len(d["path"])>1 and d["watch"]["in_sight"] and not d["watch"]["recognized"],"v2 Suche")
        if v==3:
            require(d["travel"]["room"]=="street.trade" and d["day"]["now"]==719,"v3 Packhof")
        if v==4:
            require(d["elevated"] and d["travel"]["foot"]==[-752,376],"v4 Höhe")


def validate(c,old,city):
    require(c["schema"]==1 and c["policy"]=="legacy_only" and c["source"]=="lowborn.p04.3","Altmodus")
    require(c["save_version"]==4 and c["max_bytes"]==131072,"Formatgrenze")
    require(c["candidate"]==city["city"]["id"] and c["units_per_m"]==city["city"]["units_per_meter"]
            and c["footprint_m"]==city["city"]["bounds_m"],"Maßstab")
    sites={b["id"]:b for b in city["buildings"]}
    require(c["buildings"]==len(sites) and c["blocks"]==len(city["blocks"]) and
            c["permanent"]==len(city["people"]) and
            c["castle_buildings"]==sum(b["district"]=="burg" for b in sites.values()),"Stadtumfang")
    people={p["id"]:p for p in city["people"]}
    require(c["hero"]==city["player"]["id"] and c["hero"] not in people,"Spieler")
    require(c["civic"]==["npc.guard.mara","npc.guard.jost","npc.clerk.elin"]
            and c["smith"]=="npc.smith.hanno" and set(c["civic"]+[c["smith"]])<=people.keys(),"Rollen")
    require(c["roles"]==["Stadtwache","Torwache","Schreiber"],"Dienstfolge")
    require(c["iron_states"]==["stock","own","loan","stolen","delivered"]
            and c["storable"]==["own","stolen"] and c["iron"]=="p04.iron.1","Einzelstück")
    for gate,at in [("west",[-47,23.5]),("east",[82,23.5])]:
        g=c["gate_layers"][gate]
        require(g["xz_m"]==at and g["candidate"]=="gate."+gate and
                city["anchors"][g["candidate"]] in city["nodes"],"Tor "+gate)
    require(c["height_m"]=={"ground":0,"deck":3.6},"Torebene")

    edges,rooms,points=old["edges"],old["rooms"],old["points"]
    streets={k for k,r in rooms.items() if r[0]=="street"}
    require(streets==c["districts"].keys() and len(streets)==11 and len(rooms)-len(streets)==107,"Räume")
    require(set(c["districts"].values())<={d["id"] for d in city["districts"]}|{None}
            and c["districts"]["street.land"] is None and c["districts"]["street.wall"] is None,"Straßen")
    require(len(edges)==129 and len(old["retired"])==16 and
            all(k.startswith("road.") and k not in edges and set(pair)<=streets
                for k,pair in old["retired"].items()),"Übergänge")
    for k,e in edges.items():
        require(e[0]!=e[1] and all(side in rooms and side+"/"+k in points for side in e[:2]),"Schwelle "+k)
    stations={p for p in points if p.split("/")[1] not in edges}
    require(len(points)==268 and stations==c["station_candidates"].keys(),"Tätigkeiten")
    require(c["station_candidates"]["05.market/bed"] is None and
            c["station_candidates"]["19.eg.1/19.bed"]=="B-003" and
            c["station_candidates"]["05.market/bread"]=="B-039" and
            c["station_candidates"]["06.eg.0/bread"]=="B-050","Bett oder Brot vertauscht")
    for station,target in c["station_candidates"].items():
        require(target in sites or target in city["anchors"] or (station=="05.market/bed" and target is None),
                "Ziel "+station)
    aliases={r["id"]:r["to"] for r in c["houses"]}
    require(len(c["houses"])==len(aliases)==len(set(aliases.values()))==25 and
            aliases.keys()==old["houses"].keys(),"Hausliste")
    approved=[158,54,51,30,78,50,79,80,53,108,109,116,117,118,119,4,17,18,3,110,161,163,120,229,121]
    require(aliases=={f"{n:02}":f"B-{b:03}" for n,b in enumerate(approved,1)},"Hauszuordnung")
    require(c["room_exceptions"]=={"03.eg.1":"B-052","03.eg.2":"B-052"}
            and c["room_exceptions"].keys()<=rooms.keys(),"Packhof")
    for room in rooms.keys()-streets:
        to=c["room_exceptions"].get(room,aliases[room[:2]])
        require(to in sites,"Raumziel "+room)
    entrances={e["id"] for b in sites.values() for e in b["entrances"]}
    outside={k for k,e in edges.items() if e[0] in streets or e[1] in streets}
    pending=set()
    for r in c["houses"]:
        k=r["id"]
        require(r["title"]==old["houses"][k] and r["to"]+".front" in entrances,"Haupteingang "+k)
        require(k+".front" in outside,"Außentür "+k)
        outside.remove(k+".front")
        if "second" in r:
            second=k+"."+r["second"]
            require(second in outside,"Nebentür "+k)
            outside.remove(second)
            if r.get("hold"):
                pending.add(second)
                require("second_to" not in r,"gesperrter Import "+k)
            else:
                expected="B-052.back" if k=="03" else r["to"]+".back"
                require(r.get("second_to")==expected and expected in entrances,"Ziel Nebentür "+k)
    require(not outside and pending=={"07.back","08.back","12.back","14.back","15.back","25.back"},
            "ungeklärte Nebenzugänge")
    return len(pending)


def check_series(data):
    require(data["route_sha256"]==ROUTE and data["schema"]==1, "T01 Route")
    profile=data["profile"]
    require(profile["window"]==[1920,1080] and profile["internal"]==[992,672] and
            profile["release"] and profile["vsync"]==0 and profile["driver"]=="opengl3", "T01 Profil")
    rows=data["runs"]
    require([r["process"] for r in rows]==[1,2,3,4,5] and
            all(r["start_ms"]>0 and r["peak_rss_MiB"]>0 for r in rows), "T01 Prozesse")
    for row in rows[2:]:
        require(row["laps"]==2 and len(row["gates"])==8 and
                600<=row["duration_s"]<=600+row["max_ms"]/1000, "T01 Lauf")
        require(len(row["sectors"])==44 and
                [s[0] for s in row["sectors"]]==[s[0] for s in rows[2]["sectors"]], "T01 Sektoren")
        require(sum(s[2] for s in row["sectors"])==row["n"] and
                sum(s[-1] for s in row["sectors"])==row["over_100"] and
                max(s[-2] for s in row["sectors"])==row["max_ms"], "T01 Spitzen")
        require(row["outside_gate_frames"]["over_100"]+sum(g[-1]>100 for g in row["gates"])==row["over_100"],
                "T01 Torzeiten")


def check():
    city=load("../k04/city.json")
    check_history(load("history.json"))
    check_series(load("baseline.json"))
    pending=validate(load("contract.json"),load("legacy.json"),city)
    print(f"P20 Altformate 1–4, 25 Hausziele, 129 Schwellen, {pending} Nebenzugänge für Übertragung gesperrt")


if __name__=="__main__":
    check()
