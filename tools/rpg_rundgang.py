"""R02 im Windows-Paket. Die Spiel- und Profildateien bleiben unverändert."""
import argparse
import json
from pathlib import Path
import time
import shutil

from p20_measure import execute, write
from p21_measure import warm
from p23_measure import report
from rpg_qa import ENGINE, OUT, ROOT, digest, isolated


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--probe", type=int)
    mode.add_argument("--warm", action="store_true")
    mode.add_argument("--last", action="store_true")
    mode.add_argument("--starts", action="store_true")
    args = parser.parse_args()
    pack = args.pack.resolve(strict=True)
    binary = pack.with_suffix(".exe")
    out = OUT / time.strftime("runden-%Y%m%d-%H%M%S")
    out.mkdir(exist_ok=False, parents=True)
    print(out, digest(pack), flush=True)
    with isolated(ENGINE) as (_, game, env):
        if args.last:
            # Dasselbe R04-Messverfahren am lokalen Windows-Stand.
            base = (ROOT / "tools/p23_load.gd").read_text("utf8").split("func run() -> void:")[0]
            free = (ROOT / "tools/frei_last.gd").read_text("utf8").split("\n", 1)[1]
            entry = "var play := scene as Free"
            assert free.count(entry)==1
            source = base+free.replace(entry, entry+'\n\tplay._book_action("sys.new",0)')
        else:
            # Exakt die P21-Strecke verwenden. Die Vorlage enthält keine Tests.
            course = (ROOT / "lowborn/tests/circuit.gd").read_text("utf8").splitlines()
            assert course.pop(0) == "extends RefCounted"
            inner = "class Course extends RefCounted:\n" + "\n".join("\t"+line if line else "" for line in course)
            source = (ROOT / "tools/rpg_rundgang.gd").read_text("utf8")
            source = source.replace("# COURSE", inner)
        script = game.parent / "rundgang.gd"
        script.write_text(source, "utf8")
        write(out/"stand.json", dict(pack=digest(pack), binary=digest(binary), script=digest(script)))
        # Der Release startet kein --script. Nur die private Kopie lädt den
        # Messknoten über die externe Godot-Konfiguration.
        for path in (pack, binary):
            dest = game.parent/path.name
            shutil.copyfile(path, dest)
            if digest(dest)!=digest(path):
                raise ValueError(dest)
        binary = game.parent/binary.name
        config = game.parent/"override.cfg"
        config.write_text('[autoload]\nRPGMessung="*'+script.as_posix()+'"\n', 'utf8')
        if args.last:
            execute(binary, out/"run", env, 199, False, False)
            report(out/"run", False)
            return
        if args.warm:
            warm(binary, out, env, rpg=True)
            return
        rows = []
        durations = [0]*5 if args.starts else [0,0,600,600,600]
        for i, seconds in enumerate([args.probe] if args.probe is not None else durations, 1):
            folder = out/f"run-{i}"
            row = execute(binary, folder, env, seconds, False, False)
            if seconds>=600:
                raw = json.loads((folder/"run.json").read_bytes())
                if (row["laps"]!=6 or row["gates"]!=17 or raw["peak_tiles"]>25 or not raw["complete_us"]
                        or abs(raw["metres"]-3754.48)>.05 or row["internal"]!=[992,672]):
                    raise RuntimeError("Strecke unvollständig")
                row["targets"] = (row["p95_ms"]<=16.7 and row["p99_ms"]<=33.3 and row["max_ms"]<=100
                                  and row["peak_MiB"]<=2048 and 0<row["reported_video_MiB"]<=2560)
            rows.append({k:v for k,v in row.items() if k!="segments"})
            write(out/"results.json",rows)
        if args.probe is None and ((not args.starts and not all(r["targets"] for r in rows[2:])) or
                                   any(r["wall_ms"]>(8000 if i==0 else 3000) for i,r in enumerate(rows))):
            raise SystemExit("R02 Messziel verfehlt")


if __name__=="__main__":
    main()
