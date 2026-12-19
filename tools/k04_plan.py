"""Generate and validate reproducible K04 city planning data; never touches game data."""
from __future__ import annotations
import argparse, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC, OUT = ROOT / "data/k04/seed.json", ROOT / "data/k04/city.json"
FIRST = ("Ada Alwin Berta Conrad Dora Eberhard Frieda Gebhard Hedda Ivo Jutta Konrad Lene"
         " Marga Norbert Oda Pera Quirin Rike Sif Theda Ulrich Vera Waldemar Ysolde").split()
LAST = ("Acker Berg Dorn Eber Falk Gans Hain Ilg Joch Kern Linde Mauer Noll Ort Pforte Quell"
        " Rabe Stein Tann Ufer Voss Wacht Zorn").split()

def load():
    return json.loads(SRC.read_text(encoding="utf8"))

def buildings(seed):
    result=[]; n=1
    for did, name, box, purpose in seed["districts"]:
        count={"arm":28,"markt":22,"handel":27,"handwerk":30,"burger":30,"reich":20,"amt":14,"burg":21}[did]
        for index in range(count):
            bid=f"B-{n:03d}"; n+=1
            floors=1 if did=="arm" else 3 if did in ("burg","amt") else 2
            use = {"arm":"Wohnung/Herberge","markt":"Laden/Wohnung","handel":"Packhof/Lager","handwerk":"Werkstatt/Wohnung","burger":"Wohnung/Hof","reich":"Stadthaus/Hof","amt":"Amt/Wache","burg":"Hof/Burg"}[did]
            deep = bid in {"B-001","B-018","B-019","B-050","B-051","B-052","B-054","B-074","B-142","B-143","B-144","B-145","B-148","B-161","B-166"}
            x=box[0]+12+((index*23)%(box[2]-24)); y=box[1]+38+((index*31)%(box[3]-52))
            result.append({"id":bid,"district":did,"position_m":[x,y],"use":use,"floors":floors,"access":["street","yard"],"interior":"deep" if deep else "standard","users":[]})
    return result

def schedule(role, home, work):
    if role=="wache": return [[0,360,home,"sleep"],[360,840,work,"watch"],[840,960,"market.well","meal"],[960,1440,home,"rest"]]
    if role=="dienst": return [[0,330,home,"sleep"],[330,900,work,"service"],[900,1020,"market.well","meal"],[1020,1440,home,"rest"]]
    return [[0,390,home,"sleep"],[390,480,"market.well","meal"],[480,1020,work,"work"],[1020,1140,"tavern.common","social"],[1140,1440,home,"rest"]]

def people(seed, bs):
    by_d={};
    for b in bs: by_d.setdefault(b["district"],[]).append(b["id"])
    result=[]
    for row in seed["special_people"]:
        pid,name,role,district,home,work,task,tag,note=row
        result.append({"id":pid,"name":name,"role":role,"means":"low" if role in ("arbeiter","dienst") else "middle","home":home,"bed":home+".bed", "work":work,"relations":["house."+home,"work."+work],"task":task,"tag":tag,"note":note,"schedule":schedule(role,home,work)})
    i=0
    for role,label,district,count,home_use,work_d,task in seed["roles"]:
        needed=count-sum(1 for p in result if p["role"]==role)
        for _ in range(needed):
            i+=1; home=by_d[district][i%len(by_d[district])]; work=by_d[work_d][(i*3)%len(by_d[work_d])]
            name=FIRST[i%len(FIRST)]+" "+LAST[(i*7)%len(LAST)]
            result.append({"id":f"npc.{role}.{i:03d}","name":name,"role":role,"means":"low" if role in ("arbeiter","dienst") else "middle","home":home,"bed":home+".bed","work":work,"relations":[f"house.{home}"],"task":task,"tag":"resident","note":"deterministisch aus Berufsprofil und Individual-ID","schedule":schedule(role,home,work)})
    return result

def build(seed):
    bs=buildings(seed); ps=people(seed,bs)
    for p in ps:
        next(b for b in bs if b["id"]==p["home"])["users"].append(p["id"])
    return {"schema":1,"city":seed["city"],"districts":[{"id":a,"name":b,"bounds_m":c,"purpose":d} for a,b,c,d in seed["districts"]],"anchors":seed["anchors"],"buildings":bs,"people":ps,"scenarios":[{"id":a,"people":b,"buildings":c,"purpose":d} for a,b,c,d in seed["scenarios"]],"guard_posts":[["gate.west",0,720],["gate.east",0,720],["castle.outer_gate",0,1440],["market.scale",360,1320],["watch.house",720,1440]]}

def validate(city):
    errors=[]
    def unique(items,key,label):
        vals=[x[key] if isinstance(x,dict) else x[0] for x in items]
        if len(vals)!=len(set(vals)): errors.append("DOPPELTE_"+label)
    unique(city["buildings"],"id","GEBAEUDE"); unique(city["people"],"id","PERSONEN")
    b={x["id"] for x in city["buildings"]}; p={x["id"] for x in city["people"]}; a=set(city["anchors"])
    if len(city["people"])!=city["city"]["simulated_population"]: errors.append("PERSONENZAHL")
    for x in city["buildings"]:
        if not x["district"] or not x["access"] or x["floors"]<1: errors.append("GEBAEUDE_UNVOLLSTAENDIG:"+x["id"])
    for x in city["people"]:
        if not all(x.get(k) for k in ("name","role","means","home","bed","work","relations","task","schedule")): errors.append("PERSON_UNVOLLSTAENDIG:"+x["id"])
        if x["home"] not in b or x["work"] not in b: errors.append("ORT_FEHLT:"+x["id"])
        last=0
        for start,end,place,action in x["schedule"]:
            if start!=last or end<=start or end>1440 or (place not in b and place not in a): errors.append("ZEITPLAN:"+x["id"]); break
            last=end
        if last!=1440: errors.append("TAG_UNVOLLSTAENDIG:"+x["id"])
    for s in city["scenarios"]:
        if not set(s["people"])<=p or not set(s["buildings"])<=b: errors.append("SZENARIO_REF:"+s["id"])
    if not city["guard_posts"]: errors.append("WACHABDECKUNG")
    return errors

def svg(city):
    colors={"arm":"#76584b","markt":"#b4936c","handel":"#506b87","handwerk":"#75422e","burger":"#93a096","reich":"#e4c398","amt":"#a33636","burg":"#394e69"}
    out=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 800"><rect width="1000" height="800" fill="#e4d1a8"/><g stroke="#2f4051" stroke-width="10" fill="none"><rect x="25" y="25" width="950" height="750" rx="14"/></g><path d="M0 250 C220 220 520 260 1000 220" stroke="#506b87" stroke-width="28" fill="none"/><g font-family="serif" font-size="18" fill="#18232e">']
    for d in city["districts"]:
        x,y,w,h=d["bounds_m"]; out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{colors[d["id"]]}" fill-opacity=".72" stroke="#394e69" stroke-width="2"/><text x="{x+8}" y="{y+24}">{d["name"]}</text>')
    out.append('<text x="42" y="70" font-size="30">ASCHENFURT · Planungsstand K04</text><text x="42" y="745">N ↑ · 1 Kästchen ≈ 10 m · Mauern, Tore, Wasser und Viertel sind Planungsdaten, keine Spielwelt.</text></g></svg>')
    return ''.join(out)

def main():
    parser=argparse.ArgumentParser(); parser.add_argument("--check",action="store_true"); parser.add_argument("--write",action="store_true"); args=parser.parse_args()
    city=build(load()); errors=validate(city)
    if args.write: OUT.write_text(json.dumps(city,ensure_ascii=False,indent=2)+"\n",encoding="utf8"); (ROOT/"docs/K04-Stadtplan.svg").write_text(svg(city),encoding="utf8")
    print(f"K04 Planung: {len(city['buildings'])} Gebäude, {len(city['people'])} Personen, {len(city['scenarios'])} Fälle")
    if errors: print("\n".join(errors)); return 1
    print("K04 Fehler 0"); return 0
if __name__=="__main__": sys.exit(main())
