"""RPG-Proben immer in einer privaten Spielkopie, niemals im Spielerprofil."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import time

from frei_wege import run as walk
from p23_qa import prepare
from p23_measure import export
from validate import ROOT, isolated

OUT = ROOT / "local-backup/qa/rpg"
ENGINE = Path.home() / "Desktop/Godot_v4.8-stable_win64.exe"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def check(tmp, name, marker, *, visual=False, pack=None, args=(), limit=240):
    exe, game, env = tmp
    script = ROOT / "tools" / (name + ".gd") if name in ("rpg_eingabe", "rpg_blick", "rpg_uebernahme", "frei_bilder") else "res://tests/" + name + ".gd"
    external = name in ("rpg_zugaenge", "rpg_lebenswege")
    if external:
        script = game/"tests"/(name+".gd")
        shutil.copyfile(ROOT/"tools"/script.name,script)
    if pack and (external or str(script).startswith("res://tests/")):
        # Die Prüfungen kommen von außen. Nur ihre Verweise auf andere
        # Testskripte liegen in der Kopie. Alle Spielressourcen kommen aus der PCK.
        tests = game / "tests"
        path = tests / (name + ".gd")
        text = path.read_text("utf8")
        path.write_text(text.replace('"res://tests/', '"'+tests.as_posix()+'/'), "utf8")
        script = path
    options = ["--position", "-32000,-32000", "--fixed-fps", "60", "--disable-vsync"] if visual else ["--headless"]
    cmd = [exe, "--path", game, *(["--main-pack", pack] if pack else []),
           *options, "--audio-driver", "Dummy", "--quit-after", "48000", "--script", script, "--", OUT, *args]
    print("Probe", name, pack or "Projektkopie", flush=True)
    path = OUT / (name + ("-" + args[0] if name == "rpg_uebernahme" else "-jahr" if "--jahr" in args else "-fortsetzen" if "--fortsetzen" in args else "") + ".log")
    with path.open("wb") as stream:
        result = subprocess.run(cmd, cwd=game, env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=limit)
    log = path.read_text("utf8", errors="replace")
    if result.returncode or marker not in log or "ERROR:" in log or "WARNING:" in log:
        print(log[:1250], log[-320:], flush=True)
        raise RuntimeError(f"Fehler in {name}, siehe {path}")
    print(log[-240:], flush=True)


def candidate(tmp, target):
    binary = export(*tmp, measure=False, free=True, rpg=True)
    dat = binary.with_suffix(".pck")
    target.mkdir(parents=True, exist_ok=False)
    for path in (binary, dat):
        copy = target / path.name
        shutil.copyfile(path, copy)
        if digest(copy) != digest(path):
            raise ValueError(copy)
    return target / dat.name


def process_probe(tmp, pack):
    binary = pack.with_suffix(".exe")
    for run in (1, 2):
        log = OUT / f"neustart-{run}.log"
        result = subprocess.run([binary, "--position", "-32000,-32000", "--audio-driver", "Dummy",
                                 "--quit-after", "140", "--log-file", log], cwd=pack.parent, env=tmp[2],
                                creationflags=subprocess.CREATE_NO_WINDOW, timeout=90, capture_output=True)
        text = log.read_text("utf8", errors="replace") + (result.stdout + result.stderr).decode("utf8", "replace")
        if result.returncode or "ERROR:" in text or "WARNING:" in text:
            raise RuntimeError(text[-1300:])
        print("Start ohne Editor", run, digest(pack), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--visual", action="store_true")
    parser.add_argument("--long", action="store_true")
    parser.add_argument("--year", action="store_true")
    parser.add_argument("--build", type=Path, help="Neuer lokaler Ausgabeordner")
    parser.add_argument("--pack", type=Path, help="Vorhandenes Aschenfurt.pck")
    parser.add_argument("--previous", type=Path, help="Übernahme aus der Vergleichsfassung prüfen")
    parser.add_argument("--walk", action="store_true")
    parser.add_argument("--views", action="store_true")
    parser.add_argument("--game", action="store_true")
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True, parents=True)
    with isolated(ENGINE) as tmp:
        if args.pack and args.build:
            raise ValueError("Nur eines von --pack und --build verwenden")
        pack = args.pack.resolve(strict=True) if args.pack else None
        if args.build:
            pack = candidate(tmp, args.build.resolve())
        if pack:
            print("SHA-256", digest(pack), flush=True)
            process_probe(tmp, pack)
        if args.game or not any(vars(args).values()):
            for name, result in [
                ("alltag", "failures=0"), ("wache", "Fehler 0 /"), ("frei", "Freies Leben Fehler 0 /"),
                ("rpg_stadt", "Fehler 0 /"), ("rpg_wirtschaft", "G05/G06 Fehler 0 /"),
                ("rpg_wirtschaft_profile", "R13 ENDE Fehler 0 /"), ("rpg", "RPG · Fehler 0 /"),
                ("rpg_zugaenge", "P46 Wege · Fehler 0 /")
            ]:
                check(tmp, name, result, pack=pack)
        if args.long:
            check(tmp, "rpg_lebenswege", "Lebenswege · Fehler 0 /", limit=1200, pack=pack)
            check(tmp, "rpg_wirtschaft_stadt", "100 Tage je Profil · Fehler 0 /", limit=2200, pack=pack)
        if args.year:
            check(tmp, "rpg_wirtschaft_profile", "P50 WIRTSCHAFT ENDE Fehler 0 /", args=["--jahr"], limit=1300, pack=pack)
        if args.previous:
            if not pack:
                raise ValueError("--previous benötigt auch den Kandidaten")
            previous = args.previous.resolve(strict=True)
            for version, mode in [(previous, "schreiben"), (pack, "lesen"), (previous, "zurück")]:
                check(tmp, "rpg_uebernahme", f"Übernahme {mode} · Fehler 0 /", pack=version, args=[mode])
        if args.visual:
            if not pack:
                prepare(*tmp)
            check(tmp, "rpg_stadt_bild", "Fehler 0 /", visual=True, args=["--bilder=" + str(OUT)], pack=pack)
            check(tmp, "frei_bilder", "Stadtbilder Fehler 0", visual=True, pack=pack)
        if args.visual or pack:
            check(tmp, "rpg_eingabe", "RPG Bedienung · Fehler 0 /", pack=pack, visual=True, args=["--gebaut"] if pack else [])
            check(tmp, "rpg_eingabe", "RPG Neustart · Fehler 0 /", pack=pack, visual=True, args=["--fortsetzen"])
        if args.views:
            if not args.visual and not pack:
                prepare(*tmp)
            check(tmp, "rpg_blick", "128 Ansichten · Fehler 0", pack=pack, visual=True, limit=500)
        if args.walk:
            if not pack:
                raise ValueError("--walk benötigt das tatsächliche Paket")
            target = OUT / time.strftime("wege-%Y%m%d-%H%M%S")
            target.mkdir(exist_ok=False)
            walk(*tmp, pack, target)


if __name__ == "__main__":
    main()
