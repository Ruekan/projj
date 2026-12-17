"""LOWBORN A05. Validate the delivered series independently of its drawing code."""
import json
import re

from assets_qa import ROOT, local, png, require


def provenance(group, record, default):
    origin = record.get("origin", group.get("origin", ""))
    license_name = record.get("license", default)
    for field in (origin, license_name):
        require(isinstance(field, str) and field.strip()
                and not re.search(r"offen|unbekannt|tbd|unklar", field, re.I),
                "Ungeklärte Herkunft oder Lizenz " + group["id"])
    require("LOWBORN" in origin and license_name == "LOWBORN Eigenproduktion, alle Rechte vorbehalten",
            "Abweichende Herkunft gesondert prüfen " + group["id"])
    if group["category"] == "Audio":
        require("art/a04/audio.py" in origin and "ohne Fremdsamples" in origin,
                "Fehlende Audioquelle")


def check_border(closed, opened, material, actual, connected, label):
    require(opened != closed and opened == closed[:3] + material[3:13] + closed[13:],
            "Randmaterial " + label)
    require(actual == (opened if connected else closed), "Nachbarmaske " + label)


def check_edges(pixels):
    sides = {1: lambda im: im[0], 2: lambda im: [r[-1] for r in im],
             4: lambda im: im[-1], 8: lambda im: [r[0] for r in im]}
    for i, material in enumerate((2, 6, 5, 7, 10, 9, 3, 5), 1):
        key = f"edges_{i:02d}"
        tiles = [pixels(key + (f"~{v}" if v else "")) for v in range(16)]
        ground = pixels(f"terrain_{material:02d}")
        for bit, side in sides.items():
            for mask, img in enumerate(tiles):
                check_border(side(tiles[0]), side(tiles[bit]), side(ground), side(img),
                             mask & bit, f"{key} / {mask} / {bit}")


def check_pose(name, rows, poses, animation):
    require([len(row) for row in poses] == animation["counts"], "Posen " + name)
    for d, row in enumerate(poses):
        for f, pose in enumerate(row):
            require(pose["foot"] == [16, 36] == animation["anchor"], "Stand " + name)
            for x, y in [pose["head"], *pose["feet"], *pose["hands"]]:
                require(0 <= x < 32 and 0 <= y < 40 and any(
                    rows[d*40+j][f*32+i][3]
                    for j in range(max(y-1, 0), min(y+2, 40))
                    for i in range(max(x-1, 0), min(x+2, 32))), f"Anker {name} {d} {f}")
            if d == 3:
                east = poses[1][f]
                for part in ("feet", "hands", "shoulders"):
                    require(pose[part] == [[31-x,y] for x,y in east[part]], "West " + name)
                for y in range(40):
                    cell = slice(f*32, f*32+32)
                    require(rows[120+y][cell] == rows[40+y][cell][::-1], "Spiegelung " + name)


def check_import(path, uids):
    info = local(path + ".import").read_text("utf8")
    uid = re.search(r'^uid="uid://([a-z0-9]+)"$', info, re.M)
    require(uid and uid[1] not in uids and f'source_file="{path}"' in info,
            "Import-ID/Pfad " + path)
    uids.add(uid[1])
    options = (['importer="texture"', "compress/mode=0", "mipmaps/generate=false"]
               if path.endswith(".png") else ['importer="oggvorbisstr"', "loop_offset=0"])
    require(all(line in info.splitlines() for line in options), "Importoption " + path)


def check(catalog, records):
    def pixels(key):
        entry = records[key]
        return png(local(entry["export"]), entry["size"])[0]

    game = ROOT / "lowborn"
    require("textures/canvas_textures/default_texture_filter=0" in (game/"project.godot").read_text("utf8"),
            "Nearest fehlt")
    anchors = json.loads(local("res://data/motion_anchors.json").read_text("utf8"))
    gallery = {t["path"]:t for group in json.loads(local("res://data/gallery.json").read_text("utf8"))
               for t in group}
    sources, exports, uids = set(), set(), set()
    for group in catalog["groups"]:
        for item in group["items"]:
            for v in range(group["variantsPerSource"] + 1):
                key = item["id"] + (f"~{v}" if v else "")
                entry = records[key]
                provenance(group, entry, catalog["production"]["license"])
                path = entry["export"]
                require(path == group["path"].replace("{id}", item["id"] + (f"_v{v}" if v else "")),
                        "Katalogpfad " + key)
                exports.add(local(path))
                if "source" in entry:
                    sources.add(local(entry["source"]))
                if not path.endswith(".tres"):
                    check_import(path, uids)
                info = gallery[path]
                require(info["name"] == item["name"] + (f" V{v}" if v else ""), "Beschriftung " + key)
                if group["id"] != "buildings":
                    require(item["frames"] == info["frames"], "Bildzahl " + key)
                if "animation" in entry:
                    anim = entry["animation"]
                    require(anim["counts"] == [info["frames"]]*info["dirs"] and info["ms"] == anim["ms"],
                            "Bildzeit " + key)
                if group["id"] == "motion":
                    check_pose(key, pixels(key), anchors[key], entry["animation"])
                if v and group["id"] in ("doors","wear"):
                    width = 24 if group["id"] == "doors" else 16
                    for a,b in zip(pixels(item["id"]),pixels(key),strict=True):
                        require(all(a[x:x+width] == b[x:x+width][::-1] for x in range(0,len(a),width)),
                                "Anschlag " + key)
    on_disk = {p for p in (game/"assets").glob("*/*.png") if p.parent.name not in ("a01","a02","a03")}
    on_disk.update((game/"data").glob("*/*.tres"))
    on_disk.update((game/"audio").glob("*.ogg"))
    require(on_disk == exports and len(exports) == 1120, "Verwaiste oder fehlende Serienexporte")
    require(sources == set((ROOT/"art/a04").rglob("*.openpixel")) and len(sources) == 428,
            "Quellenbestand")
    require(len(uids) == 1015, "Importanzahl")
    check_edges(pixels)
    print("A05 OK 1120 Herkunftsangaben, 428 Modelle, 1015 Importe, 512 Maskenränder, 165 Posen")
