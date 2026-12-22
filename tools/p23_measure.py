"""P23. Lokale Windows-Release-Messung in einer isolierten Projektkopie."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import time
import zipfile

from p20_measure import SHA, TEMPLATE, ROOT, execute, isolated, run_game, stats, write

OUT = ROOT / "local-backup/qa/p23"


def export(exe, game, env, measure=True, *, free=False, rpg=False):
    with TEMPLATE.open("rb") as f:
        if hashlib.file_digest(f, "sha256").hexdigest() != SHA:
            raise RuntimeError("Exportvorlage passt nicht zur geprüften Version")
    name = "Aschenfurt" if free else "Stadtleben"
    if rpg and (measure or not free):
        raise ValueError("Das RPG muss ohne Messzugänge als freies Spiel starten")
    scene = "abend" if rpg else ("frei" if free else "stadtleben")
    binary = game.parent / (name + ".exe")
    with zipfile.ZipFile(TEMPLATE) as z:
        binary.write_bytes(z.read("templates/windows_release_x86_64.exe"))
    cfg = game / "project.godot"
    config = cfg.read_text("utf8").replace('config/name="Lowborn"', f'config/name="LOWBORN {name}"')
    config = config.replace("res://scenes/markttag.tscn",f"res://scenes/{scene}.tscn")
    if f'run/main_scene="res://scenes/{scene}.tscn"' not in config or "MCPRuntimeServer" in config:
        raise RuntimeError("Isolierter Stadtstart fehlt")
    if measure:
        shutil.copyfile(ROOT/"tools/p23_load.gd",game/"p23_load.gd")
        script = "p23_load"
        if free:
            script = "frei_last"
            shutil.copyfile(ROOT/"tools/frei_last.gd",game/"frei_last.gd")
    cfg.write_text(config, "utf8")
    (game/"export_presets.cfg").write_text('''[preset.0]
name="P23"
platform="Windows Desktop"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="*.json"
exclude_filter="addons/*,tests/*"
export_path=""
script_export_mode=1

[preset.0.options]
binary_format/architecture="x86_64"
''', "utf8")
    head = [exe, "--headless", "--path", game]
    run_game([*head, "--import"], game, env)
    if free:
        log = run_game([exe, "--path", game, "--position", "-32000,-32000", "--audio-driver", "Dummy",
                        "--script", ROOT / "tools/rpg_kulisse.gd", "--", "--exportkopie"], game, env)
        if "Stadtbild geprüft" not in log or not (game / "stadtbild.res").is_file():
            raise RuntimeError(log[-660:])
        print(log.splitlines()[-1], flush=True)
    if measure:
        # Der Straßenexport ist noch keine Messfahrt und hat eigene Argumente.
        config = config.replace("[autoload]", f'[autoload]\nMessung="*res://{script}.gd"')
        cfg.write_text(config, "utf8")
    run_game([*head, "--export-pack", "P23", binary.with_suffix(".pck")], game, env)
    return binary


def report(folder, quick):
    raw = json.loads((folder/"run.json").read_text("utf8"))
    row = json.loads((folder/"summary.json").read_text("utf8"))
    paths, speed, io = raw["paths"], raw["speed"], raw["io"]
    spent = stats(paths["us"])
    budget = max(paths["batches"])
    delay = speed["us"]/1e6*3/speed["minutes"]-1
    print("Wege", spent, "Scheibe", budget, "Aufträge µs", paths["elapsed_us"])
    print("Nah/Sicht/Überlauf/Bestand/Aufbau",raw["market"])
    print("Zeitraffer",speed,"Rückstand",round(delay*100,3),"% Schlaf µs",raw["sleep_us"],"Speicher",io)
    counts = [[n,min(n,64),min(n,79),max(0,n-79),420] for n in (20,40,80,100)]
    goals = {
        "population": [r[:5] for r in raw["market"]]==counts and speed["population"]==420,
        "clock": not speed["error"] and speed["missed"]==0 and speed["minutes"] >= (12 if quick else 600)
                 and delay<=.05 and raw["sleep_us"]<=2000000,
        "paths": paths["ok"]==1000 and spent["p95_ms"]<=2 and budget<=4000 and paths["elapsed_us"]<=1000000,
        "io": io["written"] and io["read"] and io.get("equal") and io["save_us"]<=1000000
              and io["load_us"]<=3000000 and all(f.stat().st_size<=8388608 for f in (folder/"save").glob("*.sav")),
        "memory": row["peak_MiB"]<=2048 and 0<row["reported_video_MiB"]<=2560,
    }
    if not quick:
        for name, seg in row["segments"].items():
            print(name,seg)
        goals["frames"] = row["p95_ms"]<=16.7 and row["p99_ms"]<=33.3 and row["max_ms"]<=100
    write(folder/"targets.json",goals)
    print("Vorprobe" if quick else "R04",goals)
    if not all(goals.values()):
        raise SystemExit("Messziel verfehlt")


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--quick",action="store_true")
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    args = parser.parse_args()
    output = OUT/time.strftime("%Y%m%d-%H%M%S")
    output.mkdir(exist_ok=False,parents=True)
    print(output,flush=True)
    with isolated(args.godot) as tmp:
        binary = export(*tmp)
        execute(binary,output/"run",tmp[2],0 if args.quick else 199,False,False)
        report(output/"run",args.quick)
