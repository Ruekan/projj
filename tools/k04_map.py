"""Ein SVG für Druck, Browser, Vorschau und Detail. Keine externe Bibliothek."""
from html import escape
from math import atan2, cos, sin, pi
import json
from k04_space import mix, bid

INK="#253746"
PAPER="#f6edd6"
BOX="-30 -46 790 535"
LABELS={"handwerk":(137,113),"amt":(253,53),"reich":(467,174),"burg":(464,56),
        "markt":(222,212),"handel":(433,310),"arm":(99,355),"burger":(325,412)}
PLACES=[(1,"Start · Schiefes Dach"),(17,"Fennas Wohnküche"),(50,"Backstube"),(54,"Zum Roten Tau"),
        (52,"Packhof"),(74,"Goldschmiede"),(138,"Haus Rabenau"),(158,"Rathaus"),(163,"Stadthaft"),
        (184,"Hofküche"),(173,"Palas"),(176,"Schatzkammer"),(229,"Wehrmühle"),(110,"Lindenkirche")]


def coords(poly):
    return " ".join(f"{x},{y}" for x,y in poly)


def svg(c):
    content=[]
    put=content.append
    points=c["nodes"]
    colors={d["id"]:"#"+d["color"] for d in c["districts"]}
    def poly(pts,fill,stroke="none",width=.6,attr=""):
        put(f'<polygon points="{coords(pts)}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" {attr}/>')
    def line(pts,color,w,extra=""):
        put(f'<polyline points="{coords(pts)}" fill="none" stroke="{color}" stroke-width="{w}" {extra}/>')
    def dot(p,r,fill,stroke=INK,w=.55):
        put(f'<circle cx="{p[0]}" cy="{p[1]}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{w}"/>')
    def word(x,y,v,size=6,fill=INK,attr=""):
        put(f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" {attr}>{escape(str(v))}</text>')
    def centered(x,y,v,size=6,fill=INK):
        word(x,y,v,size,fill,'text-anchor="middle" font-weight="bold"')
    def section(k):
        put(f'</g><g id="{k}">')
    put(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{BOX}" id="atlas" font-family="Georgia,serif" stroke-linejoin="round">')
    put('<title>Aschenfurt · Stadtbuch der acht Viertel</title><rect x="-500" y="-500" width="2000" height="2000" fill="#e1dfbd"/><g>')
    for i in range(10):
        line([[260+i*10,-46],[274+i*12,60],[288+i*13,110],[340+i*14,183],[560,206-i*4],[595,211-i*4]],"#c4bb96",.65)
    wall=c["wall"]
    poly(wall,"#ebe1c0")
    section("viertel")
    for row in c["blocks"]:
        poly(row["polygon"],colors[row["district"]],attr='opacity=".45"')
        poly(row["court"],"#d7c499")
    section("parzellen")
    for b in c["buildings"]:
        poly(b["parcel"],"#f6e8c7","#836846",.38,'fill-opacity=".44"')
    section("wege")
    for edge in c["edges"]:
        kind=edge["kind"]
        if kind=="Brücke":
            continue
        path=[points[edge["a"]],*edge["via"],points[edge["b"]]]
        if kind in ("Achse","Gasse"):
            w=6.6 if kind=="Achse" else 3.8
            line(path,"#ad9774",w+.8)
            line(path,"#fff4d9",w)
        else:
            line(path,"#fff5d8",1.3)
    section("fluss")
    river=[[-30,283],*c["river"],[605,247]]
    line(river,"#3e6872",23)
    line(river,"#78b3bb",21)
    for i in range(48):
        x,y=mix(river[1+i//6],river[2+i//6],i%6/6)
        line([[x,y+(i%5-2)*3],[x+5+i%4,y+(i%5-2)*3-.6]],"#c2e0d6",.65)
    for e in c["edges"]:
        if e["kind"]=="Brücke":
            p=[points[e["a"]],points[e["b"]]]
            line(p,INK,9)
            line(p,"#eccc91",7.5)
            line(p,"#866741",6,'stroke-dasharray=".65 2"')
    centered(245,259,"A S C H E   →",6,INK)
    for node in ("65","64","75"):
        x,y=points[node]
        dy=12 if node=="64" else -12
        for offset in (-11,-3,6):
            line([[x+offset,y],[x+offset,y+dy]],"#774b35",3.3)
    section("mauer")
    for boundary in (wall,c["castle"]):
        chain=boundary+[boundary[0]]
        for color,w in ((INK,5),("#746d65",3.6),("#efe0b3",1.3)):
            line(chain,color,w,'stroke-dasharray="2 2"' if w==1.3 else "")
        for p in boundary:
            dot(p,3.8,"#5a5960",INK,.8)
            dot(p,2.1,"#e6d3a6")
    for g,name in (("03","Westtor"),("93","Osttor"),("48","Südtor"),("61","Lieferpforte"),("72","Vorburg")):
        x,y=points[g]
        dx,dy={"03":(-9,0),"93":(9,0),"48":(0,8)}.get(g,(0,0))
        line([[x,y],[x+1.6*dx,y+1.6*dy]],PAPER,6)
        put(f'<rect x="{x+dx-4}" y="{y+dy-4}" width="8" height="8" fill="{PAPER}" stroke="{INK}" stroke-width="1.5"/>')

    section("haeuser")
    for i,b in enumerate(c["buildings"]):
        a,r,d,e=b["footprint"]
        deep=b["interior"]=="deep"
        col=("#984535" if deep else ("#9b795e","#987059","#89624d","#84644d","#b47b57")[i%5])
        if b["district"]=="burg":
            col="#465974"
        desc=b["id"]+" · "+b["use"]
        put(f'<g id="{b["id"]}" data-zone="{b["district"]}"><title>{escape(desc)}</title>')
        poly([[x+1.1,y+1.6] for x,y in b["footprint"]],"#5e503f",attr='opacity=".44"')
        poly(b["footprint"],col,INK,.63,'class="dach"')
        l,m=mix(a,e,.46),mix(r,d,.46)
        poly([a,r,m,l],"#fff3c6",attr='opacity=".28"')
        line([l,m],INK,.43)
        if i%3:
            line([a,mix(l,m,.21),e],INK,.31)
            line([r,mix(l,m,.79),d],INK,.31)
        if b["district"]=="burg" and deep:
            for t in (.11,.89):
                q=mix(l,m,t)
                dot(q,2.1,"#d1bc8e",INK,.48)
                dot(q,1.15,"#465974",INK,.35)
        if b["id"] in ("B-110","B-174","B-021"):
            x,y=mix(l,m,.78)
            line([[x,y-2.2],[x,y+2.2]],PAPER,.75)
            line([[x-1.6,y-.55],[x+1.6,y-.55]],PAPER,.75)
        if b["floors"]>=3:
            dot(mix(l,m,.34),.85,"#ead1a0",INK,.3)
        put('</g>')
    # Kleine, demontierbare Standreihen lassen die Platzmitte frei.
    a,b,d,e=next(q["polygon"] for q in c["blocks"] if q["id"]=="33")
    for t in (.19,.81):
        for u in (.22,.42,.62):
            def pos(i,j):
                return mix(mix(a,b,i),mix(e,d,i),j)
            poly([pos(u,t-.05),pos(u+.13,t-.05),pos(u+.13,t+.05),pos(u,t+.05)],"#bd7146",INK,.4)
            for k in (.03,.09):
                line([pos(u+k,t-.049),pos(u+k,t+.049)],PAPER,1.2)
    section("wasser")
    for key,node in c["anchors"].items():
        if key.startswith("well.") or key=="market.well":
            dot(points[node],3.1,"#257596",PAPER,1)
    section("sicherheit")
    for post in c["posts"]:
        x,y=points[post["node"]]
        u,v=points[post["look"]]
        angle=atan2(v-y,u-x)
        poly([[x,y]]+[[round(x+cos(angle+k*pi/16)*post["range_m"],2),
                        round(y+sin(angle+k*pi/16)*post["range_m"],2)] for k in range(-2,3)],
             "#cb4b36","#962a22",.5,'opacity=".57"')
        line([points[n] for n in post["route"]],"#8b201f",1.65,'stroke-dasharray="4 2"')
        dot([x,y],2,"#a32829",PAPER)
    section("zugang")
    for b in c["buildings"]:
        for en in b["entrances"]:
            if en["id"].endswith(".side"):
                dot(en["at"],2.25,"#f1bc32",INK,.65)
            elif en["id"].endswith(".back"):
                dot(en["at"],.95,INK,PAPER,.25)
    section("hoehe")
    for node,z in c["heights"].items():
        x,y=points[node]
        word(x+2,y-3,"+"+str(z),5.2,INK,'paint-order="stroke" stroke="#fff5df" stroke-width="1.4"')
    section("namen")
    for d in c["districts"]:
        x,y=LABELS[d["id"]]
        w=len(d["name"])*4.65+9
        put(f'<rect x="{x-w/2}" y="{y-7.3}" width="{w}" height="12" rx="1" fill="{INK}"/>')
        centered(x,y+1.55,d["name"],8,PAPER)
    section("orte")
    for j,(num,label) in enumerate(PLACES,1):
        a,_,d,_=c["buildings"][num-1]["footprint"]
        x,y=mix(a,d,.5)
        dot([x,y],5,"#f6c552" if j==1 else PAPER,INK,1)
        centered(x,y+2.1,j,6.1)
    for x,y,name in [(13,228,"Westtor"),(574,208,"Osttor"),(284,462,"Südtor"),
                     (348,65,"Lieferpforte"),(425,160,"Vorburg")]:
        word(x,y,name,6,INK,'text-anchor="middle" font-weight="bold" paint-order="stroke" stroke="#fcf1da" stroke-width="1.8"')
    section("rahmen")
    put('<rect x="598" y="-46" width="162" height="535" fill="#233849"/>')
    word(-15,-21,"ASCHENFURT",17,INK,'letter-spacing="2.5" font-weight="bold"')
    word(-14,-9,"LOWBORN    /    STADTPLAN     •     K04",6.4)
    line([[556,12],[562,-10],[568,12],[562,7],[556,12]],INK,1.4)
    centered(562,-16,"N",9)
    line([[-10,459],[90,459]],INK,2.6)
    line([[15,459],[40,459]],PAPER,1.7)
    line([[65,459],[90,459]],PAPER,1.7)
    for x,label in [(-10,"0"),(40,"50"),(90,"100 m")]:
        centered(x,472,label,6)
    word(614,-20,"STADTSCHLÜSSEL",9,"#f1c979",'letter-spacing="1"')
    word(614,-7,"Nr.",6,PAPER)
    word(629,-7,"Ort",6,PAPER)
    word(730,-7,"Haus",6,PAPER)
    for j,(num,label) in enumerate(PLACES,1):
        y=j*16
        dot([619,y-2],4.7,"#f6c552" if j==1 else PAPER)
        centered(619,y,j,5.8)
        word(629,y,label,7,PAPER)
        word(732,y,str(num).zfill(3),5.6,"#efcc86")
    word(614,251,"ZEICHEN",8,"#f1c979")
    for i,(color,label) in enumerate([("#c16247","Vertieftes Ziel"),("#b48b69","Wohn- und Gewerbehaus"),
            ("#667b9c","Burgbau"),("#78b3bb","Fluss / Brunnen"),("#fff4d9","Straße / Gasse"),
            ("#eccc91","Brücke / Kai"),("#c84836","Posten / Blick / Streife"),("#f1bc32","Fenster / Balkon / Keller")]):
        y=269+i*15
        line([[614,y-2],[624,y-2]],color,4)
        word(629,y,label,6.7,PAPER)
    word(614,395,"+ m    Höhe über Flusspegel",6.7,PAPER)
    word(614,410,"•         Nebenzugang im Hof",6.7,PAPER)
    line([[614,423],[744,423]],"#d8ba83",.65)
    word(614,440,"Entwurf zur Abnahme",8,PAPER)
    word(614,454,"Sichtsektoren vor Verdeckung",6.5,PAPER)
    word(614,467,"Mauer und Dächer schematisch",6.5,PAPER)
    put('</g></svg>')
    return "\n".join(content)+"\n"
