"""Besetzung und Solltermine. Zeiten in Spielminuten, Intervallende exklusiv."""
from collections import defaultdict, Counter
from k04_space import bid, minutes, routing

# Schlüssel bleiben erhalten, auch wenn ein Berufsprofil später wechselt.
FIRST = ("Ada Alwin Berta Conrad Dora Eberhard Frieda Gebhard Hedda Ivo Jutta Konrad Lene"
         " Marga Norbert Oda Pera Quirin Rike Sif Theda Ulrich Vera Waldemar Ysolde").split()
LAST = ("Acker Berg Dorn Eber Falk Gans Hain Ilg Joch Kern Linde Mauer Noll Ort Pforte Quell"
        " Rabe Stein Tann Ufer Voss Wacht Zorn").split()

# Name, persönliche Rolle, Wohnung, Arbeitsstätte
CAST = {
    "king.alrik": ("König Alrik","König",172,173),
    "mayor.hedwig": ("Hedwig Rabenau","Bürgermeisterin",138,158),
    "goldsmith.oswin": ("Oswin Glanz","Goldschmied",74,74),
    "fence.mira": ("Mira Voss","Altmetallhehlerin",18,19),
    "grocer.lenz": ("Lenz Faber","Krämer",51,51),
    "baker.ida": ("Ida Mertens","Bäckerin",50,50),
    "jailer.tomas": ("Tomas Wern","Haftmeister",167,163),
    "cook.sana": ("Sana Brecht","Hofköchin",186,184),
    "clerk.elin": ("Elin Ulme","Schreiberin",108,159),
    "smith.hanno": ("Hanno Schürer","Schmied",78,78),
    "host.grete": ("Grete Krug","Wirtin",54,54),
    "tap.tilo": ("Tilo Reif","Schankhilfe",3,54),
    "courier.rika": ("Rika Maas","Botin",55,52),
    "fence.fenna": ("Fenna Nacht","Tuchhehlerin",17,17),
    "buyer.otto": ("Otto Salz","Fernhändler",71,71),
    "miller.urs": ("Urs Kamm","Müller",229,229),
    "sister.luz": ("Luz Esche","Suppenausgabe",3,2),
    "porter.annet": ("Annet Ried","Trägerin",4,64),
    "chamberlain.sivo": ("Sivo Dorn","Kämmerer",179,176),
    "page.ivo": ("Ivo Kranz","Tafelpage",183,173),
    "steward.uta": ("Uta Neu","Hofmeisterin",186,185),
    "herald.diet": ("Diet Wimpel","Ratsbote",167,158),
}
TRADE={
 "arm":"Flickarbeit|Wäsche|Holzlesen|Trägerdienst|Kesselflicken|Wassertragen",
 "markt":"Standdienst|Gewichte prüfen|Einkauf|Auslage hüten|Kasse führen",
 "handel":"Verladen|Zollbuch führen|Lager zählen|Lieferungen prüfen|Sortieren",
 "handwerk":"Gesellenarbeit|Werkzeuge pflegen|Bestellungen ausgeben|Zuschnitt",
 "burger":"Haushaltsführung|Näharbeit|Hausunterricht|Pflege|Küchendienst",
 "reich":"Verwalten|Tafeldienst|Geschäfte führen|Empfang|Gartenpflege",
 "amt":"Akten tragen|Abgaben prüfen|Schreibdienst|Vorsprechen ordnen",
 "burg":"Kammerdienst|Hoflieferungen|Silberpflege|Aufwartung|Hofprotokoll"}
TASK={3:"Betten richten",5:"Lasten vergeben",21:"Armenhilfe",29:"Wiegen",30:"Stände vermieten",
      39:"Brot verkaufen",49:"Teig kneten",53:"Tuch zählen",56:"Zoll erheben",65:"Fisch ausnehmen",
      66:"Korn prüfen",81:"Holz spalten",90:"Kohle portionieren",110:"Messe lesen",111:"Kranke pflegen",
      112:"Almosen verteilen",113:"Unterrichten",114:"Ausschenken",115:"Heilkräuter binden",
      139:"Hauswache",160:"Urkunden hüten",161:"Meldungen annehmen",162:"Recht sprechen",
      164:"Habe versiegeln",165:"Rüstzeug pflegen",166:"Pritschen richten",168:"Wachessen richten",
      172:"Leibdienst",174:"Hofmesse lesen",175:"Erlasse schreiben",177:"Schatz bewachen",178:"Siegel prüfen",
      180:"Musterung",181:"Waffen warten",182:"Tor kontrollieren",183:"Pagen unterrichten",186:"Betten richten",
      187:"Hofbrot backen",188:"Pferde striegeln",189:"Wagen warten",190:"Hofwäsche",191:"Wundpflege",
      192:"Wein abfüllen",230:"Mehl wiegen",251:"Gesinde versorgen"}
NO_BED={1,2,5,21,29,30,39,52,53,56,64,65,66,81,90,110,111,113,139,158,159,160,161,162,
        163,164,165,173,174,175,176,177,178,181,182,184,185,187,188,189,190,191,192,230}
GUARDS={0:("guard.jost","Jost Kies"),3:("guard.mara","Mara Burg"),4:("guard.grete","Grete Falk"),
        6:("guard.veit","Veit Asch")}


def populate(c):
    buildings={b["id"]:b for b in c["buildings"]}
    by_zone=defaultdict(list)
    for i,b in enumerate(c["buildings"],1):
        if i in NO_BED:
            b["beds"]=0
        elif i in (3,55,166,168,180,186,251):
            b["beds"]=16
            b["capacity"]=25
        elif i in (17,51,108,172):
            b["beds"]=1
        if b["beds"]:
            by_zone[b["district"]].append(i)
    people=[]
    occupancy=Counter()
    def assign(key,name,role,home,work):
        index=len(people)
        site=buildings[bid(work)]
        zone=site["district"]
        if not home:
            options=[i for i in by_zone[zone] if occupancy[i]<buildings[bid(i)]["beds"]]
            home=min(options,key=lambda i:(occupancy[i],(i*41+index*17)%257))
        occupancy[home]+=1
        house=buildings[bid(home)]
        household="H-"+str(home).zfill(3)
        uid="npc."+key
        if household not in house["households"]:
            house["households"].append(household)

        funds={"arm":3,"markt":20,"handel":28,"handwerk":16,"burger":20,"reich":96,"amt":32,"burg":22}[zone]
        coin={"king.alrik":600,"mayor.hedwig":180,"fence.fenna":18,"fence.mira":26}.get(key,funds+index%7)
        people.append(dict(id=uid,name=name,role=role,means_cu=coin,household=household,home=house["id"],
                           bed=household+"."+str(occupancy[home]),work=site["id"],function=site["use"]+" · "+role,
                           relations=[],royal=zone=="burg" or house["district"]=="burg",
                           fallback=house["id"],rest=2+index%6 if key in CAST else 1+index%7,plans={}))
        for b in [house] if home==work else [house,site]:
            b["users"].append(uid)
    for key,args in CAST.items():
        assign(key,*args)
    old=defaultdict(list)
    for i in range(1,219):
        group=next(g for limit,g in [(43,"arbeiter"),(69,"haendler"),(105,"handwerk"),(134,"dienst"),
                                     (156,"wache"),(190,"buerger"),(202,"elite"),(218,"klerus")] if i<=limit)
        old[group].append((f"{group}.{i:03d}",FIRST[i%25]+" "+LAST[(i*7)%23]))
    new_ids=iter(range(219,575))
    def identity(group):
        if old[group]:
            return old[group].pop(0)
        i=next(new_ids)
        return f"stadt.{i-218:03d}",FIRST[i%25]+" "+LAST[(i*7)%23]
    # Vier Sechsstundenwachen. Je vier Posten haben eine eingewiesene Springerkraft.
    posts=[]
    for j,(label,authority,at,way) in enumerate(c.pop("posts")):
        patrol=way.split()
        nodes=[at]+patrol
        posts.append(dict(id=f"W{j+1:02d}",name=label,authority=authority,node=at,
                          route=nodes if len(patrol)>1 else [at],look=patrol[0],range_m=16 if j<9 else 22))
    c["posts"]=posts
    for shift in range(4):
        for j in range(15):
            key,name=GUARDS[j] if j in GUARDS and shift==(3 if j==6 else 1) else identity("wache")
            palace=j in (9,10,11,14)
            home=([180,251,183,186][shift] if palace else [166,168,3,55][shift])
            if j==8:
                home=140
            if occupancy[home]>=buildings[bid(home)]["beds"]:
                home=None
            assign(key,name,"Ablösung" if j>=12 else posts[j]["name"]+" · Wache",home,180 if palace else 161)
            p=people[-1]
            p.update(shift=shift,post=j,rest=j%4+1 if j<12 else 5,royal=palace)
    groups=dict(arm="arbeiter",markt="haendler",handel="haendler",handwerk="handwerk",
                burger="buerger",reich="elite",amt="dienst",burg="dienst")
    covered={p["work"] for p in people}
    jobs=[i for i in range(2,253) if bid(i) not in covered]
    extra=[i for i in range(2,253) if i not in (17,51,108,172) and i not in NO_BED]
    jobs+=extra[::2]+extra[1::2]
    for i in jobs[:420-len(people)]:
        zone=buildings[bid(i)]["district"]
        group=groups[zone]
        clerical=i in (2,3,21,110,111,112,113,115,174,191)
        if clerical:
            group="klerus"
        if sum(map(len,old.values())) and len(people)>=420-sum(map(len,old.values())):
            group=next(k for k in old if old[k])
        roles=TRADE[zone].split("|")
        job=TASK.get(i,roles[(len(people)+i)%len(roles)])
        if bid(i) in covered:
            job="Hilfe · "+job
        home=i if i not in NO_BED and occupancy[i]<buildings[bid(i)]["beds"] and i%3 else None
        assign(*identity(group),job,home,i)
        covered.add(bid(i))
    c["player"]=dict(id="npc.player",age=18,home=bid(1),bed="H-001.1",household="H-001",means_cu=0,
                     known=["npc.porter.annet","npc.sister.luz","npc.tap.tilo"])
    buildings[bid(1)].update(households=["H-001"],users=["npc.player"],beds=1)
    c["people"]=people
    households=defaultdict(list)
    for p in people+[c["player"]]:
        households[p["household"]].append(p["id"])
    c["households"]=[dict(id=k,home="B"+k[1:],members=v) for k,v in sorted(households.items())]
    for i,p in enumerate(people):
        peers=households[p["household"]]
        if len(peers)>1:
            p["relations"].append(["Wohngemeinschaft",peers[(peers.index(p["id"])+1)%len(peers)]])
        mates=[q for q in people if q!=p and q["work"]==p["work"]]
        if not mates:
            mates=[q for q in people if q!=p and buildings[q["work"]]["district"]==buildings[p["work"]]["district"]]
        p["relations"].append(["Dienstkontakt" if "shift" in p else "Berufskontakt",mates[i%len(mates)]["id"]])
    for a,r,b in [("king.alrik","überträgt Schatzaufsicht an","chamberlain.sivo"),
                  ("mayor.hedwig","erteilt Botenauftrag","herald.diet"),("courier.rika","liefert an","grocer.lenz"),
                  ("fence.fenna","lässt Metall prüfen bei","fence.mira"),("miller.urs","beliefert","baker.ida"),
                  ("porter.annet","trägt Korn für","miller.urs"),("cook.sana","übergibt an","page.ivo")]:
        next(p for p in people if p["id"]=="npc."+a)["relations"].append([r,"npc."+b])

def special():
    # Ankertermine (Beginn, Ort, Tätigkeit). Zwischen Ankern ist Gehzeit reserviert.
    return {
     "king.alrik":[(390,172,"Frühstück"),(470,174,"Messe"),(540,173,"Audienz"),(720,173,"Tafel"),
                   (810,175,"Rat"),(950,172,"Schriftstücke"),(1100,172,"Abendbrot"),(1280,172,"Schlaf")],
     "page.ivo":[(380,183,"Frühstück"),(455,174,"Kerzen"),(545,173,"Einlass"),(660,184,"Speisen holen"),
                 (710,173,"Tafel decken"),(785,184,"Mahlzeit"),(920,183,"Spiel"),(1100,183,"Essen"),(1250,183,"Schlaf")],
     "cook.sana":[(270,186,"Brot"),(330,184,"Feuer"),(515,185,"Vorrat holen"),(570,184,"Kochen"),
                  (710,184,"Mahlzeit"),(840,186,"Ruhe"),(1020,184,"Abendessen"),(1160,186,"Schlaf")],
     "steward.uta":[(310,186,"Brot"),(430,185,"Wareneingang"),(630,184,"Abrechnung"),(760,186,"Essen"),
                    (860,185,"Zählung"),(1050,186,"Freizeit und Essen"),(1230,186,"Schlaf")],
     "grocer.lenz":[(380,51,"Brot"),(430,52,"Annahme"),(480,51,"Verkauf"),(720,51,"Mittagstisch"),
                    (760,51,"Laden und Fensterprobe"),(1080,51,"Ladenschluss"),(1100,54,"Essen und Würfel"),
                    (1210,52,"Hofkontrolle"),(1250,51,"Abrechnung"),(1320,51,"Schlaf")],
     "host.grete":[(310,54,"Frühstück"),(360,54,"Ausschank"),(770,54,"Essen"),(835,54,"Übergabe"),
                   (860,54,"Ruhe oben"),(1080,54,"Schankraum"),(1170,54,"Essen"),(1230,54,"Schlaf")],
     "tap.tilo":[(535,3,"Frühstück"),(680,"26","Einkauf"),(740,3,"Mittag"),(830,54,"Ausschank"),
                 (1050,54,"Mahlzeit"),(1080,54,"Bedienung"),(1320,54,"Feierabend"),(1370,3,"Schlaf")],
     "courier.rika":[(365,55,"Brot"),(425,52,"Waren abholen"),(505,"43","Markt"),(610,159,"Post übergeben"),
                     (735,52,"Essen"),(815,52,"Packen"),(940,55,"Ruhe"),(1080,54,"Abendessen"),(1240,55,"Schlaf")],
     "mayor.hedwig":[(390,138,"Morgenwäsche"),(420,138,"Frühstück"),(520,158,"Siegel und Eingaben"),
                     (730,158,"Mittag"),(800,162,"Gericht"),(965,158,"Rat"),(1110,138,"Abendessen"),(1310,138,"Schlaf")],
     "herald.diet":[(390,167,"Brot"),(470,158,"Meldungen"),(610,74,"Aushang"),(740,167,"Mittag"),
                    (835,158,"Auskunft"),(1020,167,"Freizeit und Mahlzeit"),(1260,167,"Schlaf")],
     "porter.annet":[(295,4,"Frühstück"),(360,64,"Entladen"),(455,229,"Korn tragen"),(575,64,"Zweite Fuhre"),
                     (710,2,"Suppe"),(800,64,"Lastendienst"),(950,"16","Wasser und Gespräch"),
                     (1070,4,"Abendessen"),(1210,4,"Schlaf")],
     "fence.fenna":[(480,17,"Frühstück"),(585,"33","Stoffe prüfen"),(760,17,"Mittag"),
                    (840,19,"Kontakt"),(960,17,"Ankauf und Essen"),(1260,17,"Abrechnung"),(1340,17,"Schlaf")],
     "clerk.elin":[(360,108,"Brot"),(480,159,"Schreibpost"),(720,159,"Essen"),(770,159,"Akten"),
                   (995,"33","Einkauf"),(1110,108,"Abendbrot und Besuch"),(1270,108,"Schlaf")],
    }


VISITS={"dienst.116":[185,173],"king.alrik":[174,175],"page.ivo":[174,184],"cook.sana":[185],"steward.uta":[184],
        "grocer.lenz":[52,54],"courier.rika":[159,54],"mayor.hedwig":[162],"herald.diet":[74],
        "porter.annet":[229,2],"fence.fenna":[19]}


def calendar(c):
    path=routing(c)
    special_days=special()
    c["shifts"]=[]
    for i,p in enumerate(c["people"]):
        home,work=p["home"],p["work"]
        key=p["id"][4:]
        p["grants"]=[bid(i) for i in VISITS.get(key,[])]
        p["wait_at"]=next(e["b"] for e in c["edges"] if e["a"]==home)
        def plan(name,start,anchors,first="Schlaf"):
            seq=[]
            last=start
            here=home
            action=first
            for t,goal,verb in anchors+[(start+1440,home,"Ende")]:
                target=bid(goal) if type(goal)==int else goal
                length,way=path(here,target,p["royal"])
                duration=minutes(length,c,key=="porter.annet" and target==bid(229)) if target!=here else 0
                if t-duration<=last:
                    raise ValueError(f"{key} {name} {here}→{target} {last} bis {t} braucht {duration}")
                seq.append([last,t-duration,here,action])
                if duration:
                    seq.append([t-duration,t,target,"Weg",way])
                last,here,action=t,target,verb
            p["plans"][name]=seq
        if "shift" in p:
            t=p["shift"]*360
            j=p["post"]
            for post in ([j] if j<12 else range((j-12)*4,(j-11)*4)):
                duty=c["posts"][post]
                place=duty["node"]
                week=[d for d in range(1,8) if (d==post%4+1)==(j>=12)]
                plan(duty["id"],t-90,[(t-6,place,"Übernahme"),(t,place,"Dienst mit Wegzehrung"),
                      (t+360,place,"Ablösen"),(t+425,home,"Mahlzeit"),(t+520,home,"Besuch und Freizeit"),
                      (t+765,home,"Abendbrot"),(t+838,home,"Schlaf")],"Frühstück")
                c["shifts"].append(dict(id=duty["id"]+"-"+str(t)+"-"+str(j),post=duty["id"],
                    start=t,end=t+360,days=week,person=p["id"]))
            plan("frei",t-90,[(t+120,home,"Einkauf im Haus"),(t+310,home,"Essen und Gespräch"),
                              (t+700,home,"Abendbrot"),(t+838,home,"Schlaf")],"Ruhetag")
            continue
        off=5*(i%9)
        zone=next(b["district"] for b in c["buildings"] if b["id"]==work)
        shop=["33","43","35","25","45","56","26","15","63","46","55","34"][i%12] if not p["royal"] else "71"
        meet=["47","16","33","12","65","36","43","75","26","24","51","32"][i%12] if not p["royal"] else "81"
        if key in special_days:
            day=special_days[key]
        else:
            start=dict(arm=410,markt=430,handel=420,handwerk=415,burger=485,amt=470,reich=500,burg=405)[zone]+off
            if key in ("baker.ida","miller.urs","sister.luz","smith.hanno"):
                start={"baker.ida":265,"miller.urs":315,"sister.luz":340,"smith.hanno":360}[key]
            day=[(start-85,home,"Frühstück"),(start,work,p["role"]),(start+235,work,"Mittag"),
                 (start+275,work,"Zweite Schicht"),(start+565,shop,"Einkauf"),(start+670,meet,"Freizeit"),
                 (start+760,home,"Abendbrot"),(start+870,home,"Schlaf")]
        plan("Werktag",0,day)
        if key=="dienst.116":
            # Dienstwechsel am dritten Wochentag, solange die Vorratskammer offen ist.
            p["exceptions"]={"3":"Tafelvertretung"}
            plan("Tafelvertretung",0,[(335,home,"Frühstück"),(420,172,"Leibdienst"),(635,172,"Mittag"),
                 (680,185,"Kalte Speisen abholen"),(715,173,"Tafel decken"),(785,172,"Leibdienst"),
                 (985,"71","Einkauf"),(1090,"81","Freizeit"),(1180,home,"Abendbrot"),(1290,home,"Schlaf")])
        if key=="steward.uta":
            p["exceptions"]={"3":"Tafelvertretung"}
            plan("Tafelvertretung",0,[(310,home,"Brot"),(430,185,"Wareneingang"),(630,184,"Abrechnung"),
                 (670,185,"Vorrat ausgeben"),(760,home,"Essen"),(860,185,"Zählung"),
                 (1050,home,"Freizeit und Essen"),(1230,home,"Schlaf")])
        if key=="king.alrik":
            shop,meet=174,172
        plan("frei",0,[(480+off,home,"Frühstück"),(615+off,shop,"Messe" if key=="king.alrik" else "Markt"),
                       (770+off,home,"Essen"),(905+off,meet,"Besuch"),(1110+off,home,"Abendbrot"),
                       (1270+off,home,"Schlaf")])
