"""Catalog and lossless pixel checks. No external dependencies or writes."""
from collections import Counter, defaultdict
from pathlib import Path
import base64
import json
import re
import struct
import zlib

from check_a01 import validate as validate_a00, require

ROOT = Path(__file__).resolve().parents[1]
STYLES = ("schiefer", "apfelhof", "abendwacht", "schieferlicht")


def local(path):
    path = path.replace("res://", "lowborn/")
    file = (ROOT / path).resolve()
    require(file.is_relative_to(ROOT) and file.is_file(), f"Datei fehlt oder extern: {path}")
    return file


def unique(pairs):
    data = dict(pairs)
    require(len(data)==len(pairs), "Doppelter JSON-Schlüssel im Katalog oder Produktionsstand")
    return data


def png(path, size, alpha=None):
    """Validate CRCs, dimensions, data length and unfilter 8-bit RGB(A) rows."""
    data = path.read_bytes()
    require(data.startswith(b"\x89PNG\r\n\x1a\n"), path)
    pos, stream, header = 8, bytearray(), None
    while pos < len(data):
        n, kind = struct.unpack_from(">I4s", data, pos)
        end = pos + 8 + n
        chunk = data[pos+8:end]
        require(zlib.crc32(data[pos+4:end]) == struct.unpack_from(">I", data, end)[0],
                f"CRC {path.name}")
        pos = end + 4
        if kind == b"IHDR":
            require(header is None and pos == 33, path)
            header = struct.unpack(">IIBBBBB", chunk)
        if kind == b"IDAT":
            stream.extend(chunk)
        if kind == b"IEND":
            require(n == 0 and pos == len(data), path)
            break
    else:
        raise ValueError(f"IEND fehlt: {path.name}")
    w,h,depth,mode,comp,filt,interlace = header
    require((w,h) == tuple(size) and 0 < w*h <= 16777216 and depth == 8
            and mode in (2,6) and not (comp or filt or interlace), f"PNG Format/Maße {path.name}")
    bpp = 4 if mode == 6 else 3
    stride = bpp*w
    reader = zlib.decompressobj()
    raw = reader.decompress(stream, (stride+1)*h+1)
    require(reader.eof and not reader.unused_data and len(raw) == (stride+1)*h, path)
    prev, rows, colors = bytearray(stride), [], set()
    for pos in range(0,len(raw),stride+1):
        method = raw[pos]
        require(method <= 4, path)
        row = bytearray(raw[pos+1:pos+stride+1])
        if method:
            for i in range(stride):
                a = row[i-bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i-bpp] if i >= bpp else 0
                if method == 4:
                    pa,pb,pc = abs(b-c),abs(a-c),abs(a+b-2*c)
                    v = a if pa <= pb and pa <= pc else b if pb <= pc else c
                else:
                    v = a if method == 1 else b if method == 2 else (a+b)//2
                row[i] = (row[i]+v) & 255
        prev = row
        pixels = [bytes(row[i:i+bpp]) + (b'\xff' if bpp == 3 else b'') for i in range(0,stride,bpp)]
        colors.update(pixels)
        rows.append(pixels)
    require(any(c[3] for c in colors), f"Leeres Bild {path.name}")
    if alpha is not None:
        require(any(c[3] == 0 for c in colors) == alpha, f"Transparenz {path.name}")
    return rows, colors


def original(path, rows, duration=None):
    """OpenPixel 2.1: compare visible layers with a horizontal 2D frame strip."""
    model = json.loads(path.read_text("utf8"))
    w,h,depth = model["size"]
    frames = model["frames"]
    require(depth == 1 and len(rows[0]) == w*len(frames) and len(rows) == h,
            f"Quellgröße {path.name}")
    require(all(f["duration"]>0 and (duration is None or f["duration"]==duration)
                for f in frames), f"Bildzeit {path.name}")
    palette = [bytes(4)] + [bytes.fromhex(c.lstrip("#")) + b'\xff' for c in model["palette"][1:]]
    canvas = [[bytes(4)] * (w*h) for _ in frames]
    for cel in sorted(model["cels"],key=lambda x:x["layer"]):
        require(0 <= cel["frame"] < len(frames) and cel["encoding"] == "zlib-base64", path)
        if not model["layers"][cel["layer"]]["visible"]:
            continue
        buf = zlib.decompress(base64.b64decode(cel["data"],validate=True),-15)
        require(len(buf) == w*h, path)
        for i,k in enumerate(buf):
            if k:
                canvas[cel["frame"]][i] = palette[k]
    require(all((pixel if pixel[3] else bytes(4)) == canvas[x//w][y*w+x%w]
                for y,row in enumerate(reversed(rows)) for x,pixel in enumerate(row)),
            f"Export weicht vom Original ab: {path.name}")


def animation(rows, spec, label):
    w,h = spec["cell"]
    x,y = spec["anchor"]
    require(0 <= x < w and 0 <= y < h and spec["ms"] > 0, f"Anker/Zeit {label}")
    require(len(rows) == h*len(spec["counts"]) and len(rows[0]) == w*max(spec["counts"]), label)
    for j,count in enumerate(spec["counts"]):
        seen = set()
        for i in range(count):
            rect = [r[i*w:i*w+w] for r in rows[j*h:j*h+h]]
            used = [(u,v) for v,row in enumerate(rect) for u,c in enumerate(row) if c[3]]
            key = (j,i)
            require(used, f"Leeres Bild {label} {key}")
            if not spec.get("edgeAllowed"):
                require(all(0<u<w-1 and 0<v<h-1 for u,v in used), f"Rand {label} {key}")
            require(abs(max(v for u,v in used)-y) <= spec.get("footTolerance",3)
                    and min(u for u,v in used) <= x <= max(u for u,v in used),
                    f"Fußanker {label} {key}")
            signature = b''.join(b''.join(r) for r in rect)
            require(signature not in seen or list(key) in spec.get("repeatAllowed",[]),
                    f"Doppelbild {label} {key}")
            seen.add(signature)


def studies():
    for style in STYLES:
        for subject,size in (("hof",(248,168)),("figuren",(192,200))):
            stem = f"{style}_{subject}"
            rows,_ = png(local(f"res://assets/a02/{stem}.png"),size,subject=="figuren")
            original(local(f"art/a02/{stem}.openpixel"),rows)
            if subject == "figuren":
                animation(rows,dict(cell=[32,40],anchor=[16,36],ms=100,counts=[2,6,6,6,6]),stem)
    for stem,size in (("markt",(256,256)),("pflaster",(200,136)),("schmiede",(248,168))):
        rows,_ = png(local(f"res://assets/a03/{stem}.png"),size,stem=="markt")
        original(local(f"art/a03/{stem}.openpixel"),rows)
    for scene in ("a01","a02","a03"):
        for path in re.findall(r'res://assets/[^"\n]+\.png',local(f"res://scenes/{scene}.tscn").read_text("utf8")
                               + (local(f"res://scenes/{scene}.gd").read_text("utf8") if scene!="a01" else "")):
            local(path)
    courtyard,_ = png(local("res://assets/a01/courtyard_test.png"),[248,168])
    original(local("art/a01/courtyard_test.openpixel"),courtyard)


def report(catalog, progress, detailed=False, check_pixels=False, output=True):
    """Sparse production records, independent from tests and studies."""
    slots = {}
    for g in catalog["groups"]:
        for item in g["items"]:
            name = item["id"]
            slots[name] = (g,None)
            for i in range(g["variantsPerSource"]):
                slots[f"{name}~{i+1}"] = (g,name)
    require(len(slots)==catalog["counts"]["all"] and set(progress)<=slots.keys(), "Unbekannte Produktions-ID")
    from graphlib import TopologicalSorter
    topology = TopologicalSorter()
    result = defaultdict(Counter)
    paths = set()
    for name,(group,parent) in slots.items():
        state = progress.get(name,{})
        require(set(state) <= {"status","export","source","size","origin","license","technical",
                "visual","accepted","issues","depends","animation","alpha","palette"},name)
        status = state.get("status", "geplant")
        require(status in ("geplant","in_arbeit","erstellt"),name)
        problems = state.get("issues",[])
        require(isinstance(problems,list) and all(isinstance(s,str) and s.strip() for s in problems),name)
        tech,visual,accepted = [state.get(k,False) for k in ("technical","visual","accepted")]
        require(all(type(v) is bool for v in (tech,visual,accepted)),name)
        done = status=="erstellt"
        require(not (tech or visual or accepted) or done, f"Prüfung ohne Asset {name}")
        require(not accepted or (tech and visual and not problems),f"Unzulässige Abnahme {name}")
        deps = list(state.get("depends",[])) + ([parent] if parent else [])
        require(set(deps) <= slots.keys() and name not in deps,name)
        topology.add(name,*deps)
        if done:
            target = local(state["export"])
            require(target.is_relative_to(ROOT/"lowborn") and target not in paths
                    and not any(p in {"a01","a02","a03","local-backup",".godot"}
                    for p in target.relative_to(ROOT).parts), f"Studie/Doppelzählung {name}")
            paths.add(target)
            require(state.get("origin",group.get("origin")) and state.get("license",catalog["production"]["license"]),name)
            require(all(progress.get(k,{}).get("status")=="erstellt" for k in deps),f"Abhängigkeit {name}")
            if group["category"] not in ("Audio","Montage") and not parent:
                source = local(state["source"])
                require(source.is_relative_to(ROOT/"art") and source.suffix==".openpixel"
                        and not {"a01","a02","a03"}.intersection(source.relative_to(ROOT).parts),name)
            if group["category"] not in ("Audio","Montage"):
                require(target.suffix.lower()==".png" and len(state["size"])==2 and
                        all(type(d) is int and d>0 for d in state["size"]),name)
            if target.suffix.lower()==".png" and check_pixels:
                rows,colors = png(target,state["size"],state.get("alpha"))
                if "animation" in state:
                    animation(rows,state["animation"],name)
                if not parent and group["category"] not in ("Audio","Montage"):
                    timing = state.get("animation",{}).get("ms")
                    original(source,rows,timing if timing and len(state["animation"]["counts"])==1 else None)
                if "palette" in state:
                    extra = {"#"+v[:3].hex() for v in colors if v[3]}-set(state["palette"])
                    if extra:
                        print("HINWEIS Palette",name,len(extra))
                if not re.fullmatch(r"[a-z0-9_]+\.png",target.name):
                    print("HINWEIS Dateiname",target.name)
        for label in (group["category"],"Gesamt"):
            result[label].update(Bedarf=1,geplant=status=="geplant",laufend=status=="in_arbeit",
                                 erstellt=done,technisch=tech,visuell=visual,abgenommen=accepted,
                                 fehlerhaft=bool(problems),fehlend=not done)
    topology.prepare()
    if output:
        print("Kategorie | "+" | ".join(result["Gesamt"]))
        for label in sorted(result,key=lambda k:k=="Gesamt"):
            row = result[label]
            if detailed or label=="Gesamt":
                print(label,"|"," | ".join(str(v) for v in row.values()))
    return result


def check_series(progress):
    """Compare every A04 variant with its deterministic raster and verify its exact path."""
    import subprocess
    script = ROOT / "art/a04/draw.cjs"
    run = subprocess.run(["node",script,"1","2","3","4","5","6"],cwd=ROOT,
                         timeout=30,capture_output=True,check=True)
    lines = run.stdout.splitlines()
    palette = {key:bytes.fromhex(value[1:]+"ff") for key,value in json.loads(lines[0]).items()}
    palette["."] = bytes(4)
    seen = set()
    checked = set()
    for data in lines[1:]:
        desc = json.loads(data)
        name = desc["id"] + ("~"+str(desc["v"]) if desc["v"] else "")
        state = progress[name]
        require(state["export"] == desc["path"] and name not in checked, name)
        checked.add(name)
        raster = tuple(b"".join(palette[c] for c in row) for row in desc["rows"])
        require(raster not in seen, "Gleiches Motiv "+name)
        seen.add(raster)
        rows,_ = png(local(state["export"]),state["size"])
        require(tuple(b"".join(row) for row in rows) == raster, "Rezeptpixel "+name)
    require(len(checked)==985, "Unvollständige Bildserie")
    gallery = json.loads(local("res://data/gallery.json").read_text("utf8"))
    paths = [entry["path"] for group in gallery for entry in group]
    require(len(paths)==len(progress)==1120 and set(paths)=={i["export"] for i in progress.values()},
            "Galerie stimmt nicht mit Produktionsstand überein")
    for name,state in progress.items():
        if state["export"].endswith(".tres"):
            refs = re.findall(r'path="(res://assets/.+?\.png)"',local(state["export"]).read_text("utf8"))
            require(refs==[progress[key]["export"] for key in state["depends"]], "Rezept "+name)
    print("A04 OK 985 Pixeldaten und 1120 Galeriepfade")


def check(pixels=False, detailed=False):
    catalog = json.loads(local("assets/catalog.json").read_text("utf8"),object_pairs_hook=unique)
    validate_a00(catalog)
    progress = json.loads(local(catalog["production"]["records"]).read_text("utf8"),object_pairs_hook=unique)
    report(catalog,progress,detailed,pixels)
    if pixels:
        for entry in catalog["test"]:
            rows,_ = png(local(entry["path"]),[entry["width"]*entry["frames"],entry["height"]],True)
            original(local(entry["source"]),rows,140 if entry["id"]=="a01_walk" else None)
        studies()
        check_series(progress)
        import assets_a05
        assets_a05.check(catalog,progress)
        print("A01 / A02 / A03 Studien separat geprüft")
