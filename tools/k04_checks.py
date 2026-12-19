"""Unabhängige Kontrollen der exportierten Wege und Wochenbelegung."""
from collections import Counter, defaultdict
from math import ceil, dist
from k04_space import area, bid, overlap
from k04_life import VISITS


def inside(p,poly):
    sides=[(u-x)*(p[1]-y)-(v-y)*(p[0]-x) for (x,y),(u,v) in zip(poly,poly[1:]+poly[:1])]
    return min(sides)>=-.5 or max(sides)<=.5


def validate(c,report=None):
    errors=[]
    def test(value,code,*where):
        if not value:
            errors.append(" ".join(map(str,(code,*where))))
    def index(field):
        table={x["id"]:x for x in c[field]}
        test(len(table)==len(c[field]),"ID_DOPPELT",field)
        return table
    places=index("buildings")
    blocks=index("blocks")
    people=index("people")
    player=c["player"]
    everyone={**people,player["id"]:player}
    houses=index("households")
    posts=index("posts")
    nodes=c["nodes"]
    test(set(places)=={bid(i) for i in range(1,253)},"BAUTEN")
    test(len(people)==c["city"]["simulated_population"]==420 and len(everyone)==421,"PERSONEN")
    test(len({p["name"] for p in people.values()})==420,"NAMEN")
    test(player["id"]=="npc.player" and player["home"]==bid(1) and player["age"]==18
         and not player["means_cu"] and set(player["known"])<=people.keys(),"START")
    test(len(index("districts"))==8 and {b["district"] for b in places.values()}==index("districts").keys(),"VIERTEL")
    test(len(blocks)==63 and {b["block"] for b in places.values()}==blocks.keys()-{"33"},"BLÖCKE")
    test(set(posts)=={f"W{i:02}" for i in range(1,13)},"WACHEN")
    for k,node in c["anchors"].items():
        test(node in nodes,"ANKER",k)
    test(c["anchors"]["mayor.house"]==bid(138) and c["anchors"]["castle.outer_gate"]=="72","ANKER_ZIEL")
    test(10<=100*area(c["castle"])/area(c["wall"])<=15,"BURGANTEIL")
    for uid,p in everyone.items():
        for key in ["home"]+([] if uid==player["id"] else ["work","fallback"]):
            test(p[key] in places,"ORT_FEHLT",uid,key)
    if errors:
        return errors

    graph=defaultdict(dict)
    for k,e in index("edges").items():
        a,b=e["a"],e["b"]
        test(a in nodes and b in nodes and a!=b and a not in graph[b],"KANTE",k)
        if a not in nodes or b not in nodes:
            continue
        chain=[nodes[a],*e["via"],nodes[b]]
        test(e["m"]==round(sum(dist(x,y) for x,y in zip(chain,chain[1:])),2)>0,"LÄNGE",k)
        graph[a][b]=graph[b][a]=e
    def reach(start,permit=False,blocked=None):
        queue=[start]
        seen={start}
        for a in queue:
            for b,e in graph[a].items():
                if b not in seen and (permit or e["right"]=="frei") and e["id"]!=blocked:
                    queue.append(b)
                    seen.add(b)
        return seen
    public=reach("33")
    test(reach("33",True)==nodes.keys(),"INSEL")
    test({"03","93","48","61","72","16","65"}<=public and "71" not in public,"GRENZE")
    bridges=[e for e in c["edges"] if e["kind"]=="Brücke"]
    test(len(bridges)==4 and all(reach("33",False,e["id"])==public for e in bridges),"BRÜCKE")
    test(all("71" in reach("33",True,k) for k in ["61.71","71.72"]),"ZWEITWEG")
    entries=set()
    for i,(k,b) in enumerate(places.items()):
        block=blocks[b["block"]]
        test(b["district"]==block["district"] and (k in public)==(b["district"]!="burg"),"VIERTEL_RECHT",k)
        test(b["use"] and b["access"] and 0<=b["beds"]<=b["capacity"] and b["floors"]>=1
             and b["interior"] in ("standard","deep"),"HAUS",k)
        test(all(inside(p,block["polygon"]) for p in b["parcel"]) and
             all(inside(p,b["parcel"]) for p in b["footprint"]) and area(b["footprint"])>20,"BAUFELD",k)
        for other in c["buildings"][:i]:
            if overlap(other["footprint"],b["footprint"]):
                errors.append("ÜBERBAUT "+k+" "+other["id"])
        test(b["position_m"]==nodes.get(k)==b["entrances"][0]["at"],"TÜR",k)
        for en in b["entrances"]:
            z=en["id"]
            test(z.startswith(k+".") and z not in entries and inside(en["at"],b["footprint"]),"EINGANG",z)
            if z.endswith(".back"):
                test(nodes.get(z)==en["at"] and z in public,"HINTERWEG",z)
            entries.add(z)
        expected=[uid for uid,p in everyone.items() if k in (p["home"],p.get("work"))]
        test(expected and sorted(b["users"])==sorted(expected),"NUTZER",k)
        test(sorted(b["households"])==sorted(h for h,row in houses.items() if row["home"]==k),"HAUSHALT",k)

    beds=set()
    occupants=Counter()
    for h,hh in houses.items():
        test(hh["members"] and sorted(hh["members"])==sorted(u for u,p in everyone.items()
             if p["household"]==h and p["home"]==hh["home"]),"ZUORDNUNG",h)
    for uid,p in everyone.items():
        home=p["home"]
        h=p["household"]
        occupants[home]+=1
        test(h in houses and p["bed"] not in beds and p["bed"] in
             {h+"."+str(n+1) for n in range(places[home]["beds"])},"BETT",uid)
        beds.add(p["bed"])
        test(occupants[home]<=places[home]["beds"],"SCHLAFPLATZ",home)

    def travel(route,permit,who):
        length=0
        for a,b in zip(route,route[1:]):
            edge=graph[a].get(b)
            if not edge or not (permit or edge["right"]=="frei"):
                errors.append(f"WEG {who} {a} {b}")
                return 0
            length+=edge["m"]
        return round(length,2)

    rounds={}
    for k,w in posts.items():
        route=w["route"]
        test(route[0]==route[-1]==w["node"] and w["look"] in graph[w["node"]]
             and w["range_m"]>0 and w["authority"],"STREIFE",k)
        rounds[k]=travel(route,w["authority"]=="Hof",k)
        test(ceil(rounds[k]/15)+2<=30,"RUNDE",k)
    assignments={}
    shifts=Counter()
    for a in index("shifts").values():
        uid,k,t=a["person"],a["post"],a["start"]
        p=people.get(uid,{})
        test(k in posts and "shift" in p and k in p.get("plans",{}),"DIENST",uid,k)
        if k not in posts or k not in p.get("plans",{}):
            continue
        node=posts[k]["node"]
        plan=p["plans"][k]
        test(t==p["shift"]*360 and a["end"]==t+360 and [t-6,t,node,"Übernahme"] in plan
             and [t,t+360,node,"Dienst mit Wegzehrung"] in plan
             and any(start==t+360 and target==node and action=="Ablösen" for start,_,target,action,*_ in plan),
             "ABLÖSUNG",uid,k)
        for day in a["days"]:
            test((uid,day) not in assignments,"DOPPELDIENST",uid,day)
            assignments[uid,day]=k
            shifts[k,t,day]+=1
    test(shifts==Counter((k,t,d) for k in posts for t in range(0,1440,360) for d in range(1,8)),"SCHICHTLÜCKE")

    usage=defaultdict(Counter)
    routes=0
    for uid,p in people.items():
        test(p["relations"] and all(r and q in people and uid!=q for r,q in p["relations"])
             and p["function"] and p["role"] and p["means_cu"]>=0 and 1<=p["rest"]<=7,"PROFIL",uid)
        test(p["fallback"]==p["home"] and p["wait_at"] in graph[p["home"]] and
             p["grants"]==[bid(i) for i in VISITS.get(uid[4:],[])],"AUSWEICHEN",uid)
        guard="shift" in p
        days=[assignments.get((uid,d),"frei") if guard else p.get("exceptions",{}).get(str(d),"frei" if p["rest"]==d else "Werktag")
              for d in range(1,8)]
        test(days[p["rest"]-1]=="frei" and set(days)==p["plans"].keys(),"WOCHENTAGE",uid)
        for name,plan in p["plans"].items():
            begin=p["shift"]*360-90 if guard else 0
            cursor=begin
            here=p["home"]
            for j,step in enumerate(plan):
                start,end,node,action=step[:4]
                test(cursor==start<end,"ZEIT",uid,name,j)
                test(node in nodes and (p["royal"] or node in public) and
                     (not node.startswith("B-") or node in [p["home"],p["work"],*p["grants"]]),"RECHT",uid,node)
                if action=="Weg":
                    routes+=1
                    route=step[4]
                    test(route[0]==here and route[-1]==node and not any(x.startswith("B-") for x in route[1:-1]),"WEGZIEL",uid)
                    speed=10 if uid=="npc.porter.annet" and node==bid(229) else 15
                    test(ceil(travel(route,p["royal"],uid)/speed)+2==end-start,"GEHZEIT",uid,j)
                else:
                    test(here==node and action,"SPRUNG",uid,j)
                    for day,duty in enumerate(days):
                        if duty==name:
                            usage[node][1440*day+start]+=1
                            usage[node][1440*day+end]-=1
                cursor,here=end,node
            test(cursor==begin+1440 and here==p["home"] and plan[-1][3]=="Schlaf","RÜCKKEHR",uid)
    def present(k,day,at,minute):
        p=people["npc."+k]
        name=p.get("exceptions",{}).get(str(day),"frei" if p["rest"]==day else "Werktag")
        return any(s<=minute<e and place==at and act!="Weg" for s,e,place,act,*_ in p["plans"][name])
    for key,day,at,minute in [("dienst.116",3,185,680),("steward.uta",3,185,680),("dienst.116",3,173,720),
                               ("king.alrik",3,173,720),("cook.sana",4,184,660),("page.ivo",4,184,660),
                               ("clerk.elin",1,108,1335),("grocer.lenz",1,54,1110),("tap.tilo",1,54,1110)]:
        test(present(key,day,bid(at),minute),"TERMIN",key,day,minute)
    peaks={}
    for node,events in usage.items():
        count=peak=0
        for t in sorted(events):
            count+=events[t]
            peak=max(count,peak)
        peaks[node]=peak
        test(peak<=places.get(node,{}).get("capacity",48),"KAPAZITÄT",node,peak)
    cases=index("scenarios")
    test(set(cases)==set("S01.window S02.ring S03.key S04.failure S05.light S06.city".split()),"FÄLLE")
    for k,s in cases.items():
        test(s["people"] and s["buildings"] and set(s["people"])<=everyone.keys() and
             set(s["buildings"])<=places.keys(),"FALL",k)
    if report is not None:
        report.update(peaks=peaks,rounds=rounds,assignments=assignments,routes=routes)
    return errors
