"""Auszug und Produktionslose aus denselben geprüften Raum- und Termindaten."""
from math import ceil
from k04_space import routing, minutes, bid


def clock(t):
    return f"{t//60%24:02}:{t%60:02}"


def register(c,d):
    pp={p["id"][4:]:p for p in c["people"]}
    rows=["# Aschenfurt · Ortsbuch und Wochenprobe","",
          "Erzeugt aus [city.json](../data/k04/city.json). Änderungen über Seed und Generator. "
          "Die [Karte](K04-Stadtplan.html) zeigt auch die Personen und ihre einzelnen Wege.",
          "", "## Ausbau nach P38","","Jede Zeile ist ein einzeln prüfbares Los nach dem "
          "[P38-Vertrag](K04-Roadmap.md). Buchstabe und zweistelliges Feld bezeichnen Viertel und Block. "
          "Zahlen sind B-Nummern, ★ kennzeichnet vertiefte Ziele. Schlafplätze enthalten die Spielfigur, "
          "Wohn- und Arbeitszahlen nur Dauerfiguren, Wachen am Stammsitz. Tagesgäste sind keine zusätzlichen Bewohner.",
          "", "| Los | Häuser | NPC wohnen / arbeiten | Haushalte | Betten belegt / da |",
          "|---|---|---|---|---|"]
    for zone in c["districts"]:
        for block in sorted(c["blocks"],key=lambda x:x["id"]):
            if block["district"]!=zone["id"]:
                continue
            houses=[b for b in c["buildings"] if b["block"]==block["id"]]
            keys={b["id"] for b in houses}
            lots=", ".join(b["id"][2:]+("★" if b["interior"]=="deep" else "") for b in houses)
            residents=sum(p["home"] in keys for p in pp.values())
            workers=sum(p["work"] in keys for p in pp.values())
            count=sum(len(b["households"]) for b in houses)
            rows.append(f'| P38.{zone["code"]}{block["id"]} | {lots or "Freifläche, Marktstände und Brunnen"} | '
                        f'{residents} / {workers} | {count} | {residents+int(bid(1) in keys)} / {sum(b["beds"] for b in houses)} |')
    rows+=["","## Wochenbilanz","","| Viertel | Bauten / tief | Wohnende / Arbeitszuordnung | höchste Hausbelegung zur selben Zeit |",
           "|---|---|---|---|"]
    for z in c["districts"]:
        items={b["id"]:b for b in c["buildings"] if b["district"]==z["id"]}
        peak,k=max((d["peaks"].get(k,0),k) for k in items)
        rows.append(f'| {z["name"]} | {len(items)} / {sum(b["interior"]=="deep" for b in items.values())} | '
                    f'{sum(p["home"] in items for p in pp.values())} / {sum(p["work"] in items for p in pp.values())} | '
                    f'{k} mit {peak} von {items[k]["capacity"]} |')
    peak,k=max((v,k) for k,v in d["peaks"].items() if len(k)==2)
    rows+=["",f'{len(c["buildings"])} Bauten, davon {sum(b["interior"]=="deep" for b in c["buildings"])} '
           f'vertieft. {len(pp)} NPC und eine Spielfigur in {len(c["households"])} Schlafgemeinschaften. '
           f'{len(c["edges"])} beidseitige Verbindungen. {d["routes"]} Wege in allen Planvarianten. '
           f'Größte geplante stationäre Gruppe im Freien an {k} mit {peak} von 48. '
           'Passanten, Besuch durch die Spielfigur, Störungen und Türstaus kommen im Lasttest dazu.',
           "", "## Wegeprobe", "", "Kürzeste zulässige Wege ab Tür oder Kreuzung. Meter ohne Steigungszuschlag, "
           "Minuten inklusive zwei Minuten Reserve je Auftrag.","",
           "| Start und Ziel | Strecke | m | min |","|---|---|---|---|"]
    path=routing(c)
    for a,b in [("B-001","B-002"),("B-001","B-003"),("B-001","33"),("B-001","72"),("03","93"),
                ("B-163","B-001"),("B-138","B-074"),("B-158","B-074"),("B-074","B-071"),
                ("B-054","B-052.back"),("B-064","B-229"),("B-064","61"),("61","B-184"),("B-184","B-173")]:
        length,way=path(a,b,a in ("61","B-184"))
        rows.append(f'| {a} → {b} | {" → ".join(way)} | {length:.1f} | {minutes(length,c)} |')
    rows+=["","## Wachdienst","","Die vier Namen gelten für Tag 1 ab 00, 06, 12 und 18 Uhr. "
           "Ein Springer ersetzt den Stammdienst am angegebenen Ruhetag in jeder Schicht. "
           "Blick ist die erste Richtung ab Ausgangspunkt. Rundenzeit enthält zwei Minuten Halt.",
           "","| ID und Sitz | Blick / m | Runde / min | Ruhetag | Dienstfolge |","|---|---|---|---|---|"]
    for j,w in enumerate(c["posts"]):
        k=w["id"]
        names=[next(p["name"] for p in pp.values() if p.get("shift")==s and
                    d["assignments"].get((p["id"],1))==k) for s in range(4)]
        way=" → ".join(w["route"])
        m=d["rounds"][k]
        rows.append(f'| {k} {w["name"]} | {w["look"]} / {w["range_m"]} | {way} / {ceil(m/15)+2 if m else "fest"} | '
                    f'{1+j%4} | {", ".join(names)} |')
    rows+=["","## Tag 1 von Mitternacht bis Mitternacht","","Jeder Eintrag reicht bis zum nächsten. "
           "Weg nennt das Ziel. Die genauen Kanten und Ruhetage stehen im Stadtbuch."]
    for key in ("porter.annet","sister.luz","grocer.lenz","courier.rika","clerk.elin","mayor.hedwig",
                "herald.diet","cook.sana","page.ivo","king.alrik"):
        p=pp[key]
        rows+=["","**"+p["name"]+"** · "+" → ".join(clock(t)+" "+verb+" "+k
               for t,_,k,verb,*_ in p["plans"]["Werktag"])]
    rows+=["","## Nachgewiesene Überschneidungen an Tag 1","","Gleicher Ort und gleiche Zeit ermöglichen "
           "Kontakt. Sicht, Ansprache und Wissen brauchen eigene Ereignisse.","","| Personen | Ort | von – bis |","|---|---|---|"]
    for a,b in [("porter.annet","miller.urs"),("porter.annet","sister.luz"),("grocer.lenz","courier.rika"),
                ("grocer.lenz","tap.tilo"),("clerk.elin","courier.rika"),("mayor.hedwig","herald.diet"),
                ("herald.diet","goldsmith.oswin"),("cook.sana","page.ivo"),("page.ivo","king.alrik")]:
        def intervals(key):
            return [(s,e,n) for s,e,n,v,*_ in pp[key]["plans"]["Werktag"] if v!="Weg" and pp[key]["rest"]!=1]
        hits=[(max(s,t),min(e,f),n) for s,e,n in intervals(a) for t,f,m in intervals(b) if n==m and max(s,t)<min(e,f)]
        if not hits:
            raise ValueError(f"Kontakt fehlt {a} {b}")
        for t,f,n in hits:
            rows.append(f'| {pp[a]["name"]} und {pp[b]["name"]} | {n} | {clock(t)} – {clock(f)} |')
    return "\n".join(rows)+"\n"
