"""Meterplan. Nachbarblöcke teilen Kanten und Straßenknoten."""
from math import dist, ceil
from heapq import heappop, heappush
from functools import lru_cache
from collections import defaultdict


def bid(i):
    return f"B-{i:03d}"


def mix(a, b, t):
    return [round(x + (y-x)*t, 2) for x, y in zip(a, b)]


def area(p):
    return round(abs(sum(x*v-y*u for (x,y),(u,v) in zip(p,p[1:]+p[:1])))/2, 2)


def overlap(a, b):
    for poly in (a, b):
        for (x,y),(u,v) in zip(poly,poly[1:]+poly[:1]):
            def project(q):
                return [(u-x)*j-(v-y)*i for i,j in q]
            r, s = project(a), project(b)
            if max(r) <= min(s) or max(s) <= min(r):
                return False
    return True


def roads(c):
    points, edges, blocks, sites = {}, [], [], []
    grid = c.pop("grid")
    districts = c.pop("district_rows")
    lots = c.pop("blocks")
    uses = c.pop("special")
    kinds = c.pop("districts")
    c["districts"] = [dict(code=k, id=v[0], name=v[1], color=v[2]) for k,v in kinds.items()]
    private = {f"{x}{y}" for x in range(7,10) for y in range(2)}
    gates = {("61","71"), ("71","72")}
    def link(a,b,kind,via=None,rights="frei"):
        route = [points[a], *(via or []), points[b]]
        length = sum(dist(i,j) for i,j in zip(route,route[1:]))
        edges.append(dict(id=a+"."+b, a=a, b=b, kind=kind, via=via or [],
                          m=round(length,2), right=rights))
    for y,row in enumerate(grid):
        for x,p in enumerate(row):
            a = f"{x}{y}"
            points[a] = p
            for z in ([f"{x-1}{y}"] if x else []) + ([f"{x}{y-1}"] if y else []):
                if y==5 and a[0]==z[0] and x not in c["bridges"]:
                    continue
                if (a in private) != (z in private) and (z,a) not in gates:
                    continue
                major = (z[1]==a[1]=="3" or z[0]==a[0]=="3" or z[0]==a[0]=="5"
                         or z[1]==a[1]=="6" or z[0]==a[0]=="7" and y<=3)
                kind = "Brücke" if y==5 and z[1]=="4" else "Achse" if major else "Gasse"
                link(z,a,kind,rights="Hof" if a in private or z in private else "frei")
    deep = {1,2,3,17,19,21,29,30,39,50,51,52,53,54,56,64,66,74,78,80,108,109,
            110,111,138,139,140,158,159,161,162,163,164,172,173,174,175,176,180,184,185,188,229}
    for block, numbers in lots.items():
        x,y = map(int,block)
        code = districts[y][x]
        district, _, _, types = kinds[code]
        corners = [block,f"{x+1}{y}",f"{x+1}{y+1}",f"{x}{y+1}"]
        turns = (x*5+y*3+x*y)%4 if code!="C" else 0
        if block in ("03","13","53","63","73","83"):
            turns=2
        corners = corners[turns:]+corners[:turns]
        a,b,d,e = [points[k] for k in corners]
        def xy(u,v):
            return mix(mix(a,b,u),mix(e,d,u),v)
        def quad(l,t,r,h):
            return [xy(l,t),xy(r,t),xy(r,h),xy(l,h)]
        blocks.append(dict(id=block,district=district,polygon=[a,b,d,e],court=quad(.1,.46,.9,.54)))
        if not numbers:
            continue
        pivot = (len(numbers)+1)//2
        for side, ids in enumerate([numbers[:pivot],numbers[pivot:]]):
            for i,number in enumerate(ids):
                key = bid(number)
                alley = code=="C"
                def boundary(j):
                    shift=(numbers[0]*j%7-3)*.016 if 0<j<len(ids) else 0
                    return .105+j*.79/len(ids)+shift
                lo, hi=boundary(i),boundary(i+1)
                if len(ids)==1:
                    lo,hi=.17,.83
                left, right = lo+.013, hi-.012-(number%5)*.009
                front = .12+.012*(number%4)
                rear = .42-(number*7%5)*.018
                if alley:
                    rear = .37 if block!="71" else .28
                t,h = (1-rear,1-front) if side else (front,rear)
                u=(left+right)/2
                door = xy(u,1-front if side else front)
                back = xy(u,t if side else h)
                if alley:
                    # Hofeingänge ausschließlich vom inneren Burghof.
                    node = f"{max(x,7)}1"
                    if x==8:
                        node="81"
                    if y==0 and x>=7:
                        node=f"{x}0"
                    door,back=back,door
                    bend = xy(1 if x==6 else 0,.5)
                else:
                    node = corners[(3 if u<.5 else 2) if side else (0 if u<.5 else 1)]
                points[key]=door
                if alley:
                    link(key,node,"Hofweg",[xy(u,.5),bend],"Hof")
                else:
                    link(key,node,"Tür",[xy(u,side)])
                name = uses.get(str(number),types.split("|")[(number*11+x+y)%len(types.split("|"))])
                access = "Hofdienst" if alley else "privat" if code in "RBP" else "Kunden 08–18"
                if number in (2,3,54,110,111,161):
                    access="Vorraum ganztags"
                if number in (19,74,78,158,159,162):
                    access="Kunden 08–18"
                if number in (1,17,18,138,160,163,164):
                    access="privat"
                entrances=[dict(id=key+".front",kind="Hoftür" if alley else "Haustür",at=door)]
                if not alley and number!=17 and (number in deep or number%3==0):
                    entrances.append(dict(id=key+".back",kind="Hoftür",at=back))
                    rear_key=key+".back"
                    points[rear_key]=back
                    other=corners[(2 if u<.5 else 3) if side else (1 if u<.5 else 0)]
                    link(rear_key,other,"Hinterweg",[xy(u,.5),xy(1 if u<.5 else 0,.5)])
                if number in (51,52,54,78,108,138,158,173,184):
                    kind={54:"Keller",138:"Balkon",173:"Balkon",158:"Keller"}.get(number,"Fenster")
                    entrances.append(dict(id=key+".side",kind=kind,at=xy(left,(t+h)/2)))
                floor = 1+(number%2) if code=="P" else 2+(number%2)
                if number in (172,173,176,178,158):
                    floor=4
                sites.append(dict(id=key,block=block,district=district,use=name,access=access,
                                  parcel=quad(lo,.5 if side else .09,hi,.91 if side else .5),
                                  footprint=quad(left,t,right,h),position_m=door,entrances=entrances,
                                  floors=floor,cellar=number in (54,78,138,158,176,192) or number%7==0,
                                  interior="deep" if number in deep else "standard",
                                  beds=5 if code!="P" else 6,capacity=18 if number in deep else 10,
                                  users=[],households=[]))
    # Außenring mit Versatz zur umlaufenden Straße, Fluss quer hindurch.
    def ring(x0,x1,y0,y1):
        return [grid[y0][x] for x in range(x0,x1)]+[grid[y][x1] for y in range(y0,y1)]+[
            grid[y1][x] for x in range(x1,x0,-1)]+[grid[y][x0] for y in range(y1,y0,-1)]
    wall=[[x+(-9 if x<95 else 9 if x>482 else 0),y+(-8 if y<56 else 8 if y>390 else 0)]
          for x,y in ring(0,9,0,8)]
    castle=ring(6,9,0,2)
    c.update(nodes=points,edges=edges,blocks=blocks,buildings=sorted(sites,key=lambda b:b["id"]),
             wall=wall,castle=castle,river=[mix(a,b,.5) for a,b in zip(grid[4],grid[5])],
             heights={"03":6,"11":10,"33":7,"34":3,"65":2,"16":4,"47":9,"52":13,"72":20,"81":26,"70":31})
    c["city"].update(walled_area_ha=round(area(wall)/10000,2),castle_share_percent=round(100*area(castle)/area(wall),2),
                     bounds_m=[max(v)-min(v) for v in zip(*wall)])
    c["anchors"]={k:bid(v) if type(v)==int else v for k,v in c.pop("landmarks").items()}


def routing(c):
    graph=defaultdict(list)
    for edge in c["edges"]:
        for a,b in [(edge["a"],edge["b"]),(edge["b"],edge["a"])]:
            graph[a].append((b,edge["m"],edge["right"]))
    @lru_cache(None)
    def path(a,b,royal=False):
        queue=[(0,a,[a])]
        closed=set()
        while queue:
            cost,n,way=heappop(queue)
            if n==b:
                return round(cost,2),way
            if n in closed:
                continue
            closed.add(n)
            for dest,m,grant in graph[n]:
                if dest not in closed and (royal or grant=="frei") and (dest==b or not dest.startswith("B-")):
                    heappush(queue,(cost+m,dest,way+[dest]))
        raise ValueError(f"Weg fehlt {a} → {b}")
    return path


def minutes(m,c,loaded=False):
    return ceil(m/(10 if loaded else c['city']['walk_m_per_min']))+2
