"""Assemble the offline review from the same sheets and timings as the Godot gallery."""
from base64 import b64encode
import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[1]
GROUPS = dict(pair.split("=", 1) for pair in """
buildings=Gebäude interiors=Innenräume town=Stadt people=Figuren actions=Handlungen views=Ansichten
audio=Ton terrain=Böden edges=Übergänge flora=Pflanzen wood=Bäume fence=Zäune wall=Mauern
facade=Fassaden roof=Dächer doors=Türen windows=Fenster wear=Abnutzung landmark=Wahrzeichen
sign=Schilder street=Straße room=Raumteile furniture=Möbel storage=Behälter decor=Dekoration
forge=Schmiede bake=Bäckerei trade=Handwerk body=Körper hair=Frisuren clothes=Kleidung
uniform=Berufskleidung held=Handobjekte motion=Bewegung food=Lebensmittel raw=Rohstoffe
tools=Werkzeuge goods=Waren status=Zustand skill=Fertigkeiten widgets=Bedienelemente
screen=Bildschirm fx=Effekte light=Licht
""".split())


def uri(data, mime="image/png"):
    return f"data:{mime};base64," + b64encode(data).decode("ascii")


def build(out):
    game = ROOT / "lowborn"
    gallery = json.loads((game/"data/gallery.json").read_text("utf8"))
    records = json.loads((ROOT/"assets/production.json").read_text("utf8"))
    ids = {v["export"]: k for k, v in records.items()}
    items = []
    for group in gallery:
        for entry in group:
            code = ids[entry["path"]]
            path = game / entry["path"].removeprefix("res://")
            frames, dirs = entry["frames"], entry.get("dirs", 1)
            item = dict(id=code, group=GROUPS[code.split("_")[0]], name=entry["name"],
                        frames=frames, dirs=dirs, ms=entry.get("ms", 0))
            if path.suffix == ".ogg":
                item["loop"] = "loop=true" in path.with_suffix(".ogg.import").read_text("utf8").splitlines()
                item["src"] = uri(path.read_bytes(), "audio/ogg")
            else:
                sheet = out/"montages"/(path.stem + ".png") if path.suffix == ".tres" else path
                data = sheet.read_bytes()
                width, height = struct.unpack(">II", data[16:24])
                if width % frames or height % dirs or (frames > 1 and not item["ms"]):
                    raise ValueError(f"Ungültiger Bogen {code}")
                item.update(w=width//frames, h=height//dirs, src=uri(data))
            items.append(item)
    if len(items) != len(records) or {i["id"] for i in items} != set(records):
        raise ValueError("Galerie unvollständig")
    template = Path(__file__).with_suffix(".html").read_text("utf8")
    page = template.replace("@MARKT@", uri((out/"A05.png").read_bytes()))
    page = page.replace("@WEGE@", uri((out/"A05-Wege.png").read_bytes()))
    payload = json.dumps(items, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    (out/"LOWBORN_A05.html").write_text(page.replace("@DATA@", payload), "utf8")
    print(f"VISUAL A05 OK {len(items)} Einträge in LOWBORN_A05.html", flush=True)


if __name__ == "__main__":
    build(ROOT/"local-backup/qa/visual")
