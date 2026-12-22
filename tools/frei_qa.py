"""Separater Integrationslauf für P24–38. Originalspielstände bleiben unberührt."""
import argparse
from pathlib import Path
import subprocess

from p23_qa import prepare
from validate import ROOT, isolated
from viertel_export import encode, OUT as REGISTER

OUT = ROOT / "local-backup/qa/frei"


def run(exe, game, env, *, screens=True):
    OUT.mkdir(exist_ok=True, parents=True)
    if REGISTER.read_text("utf8") != encode():
        raise ValueError("Baubuch, Bildbelege oder Zuordnungen geändert")
    tests = [("alltag", "failures=0"), ("wache", "Fehler 0 /"), ("frei", "Freies Leben Fehler 0 /")]
    if screens:
        tests.append(("frei_bilder", "Stadtbilder Fehler 0"))
    for name, result in tests:
        visual = name == "frei_bilder"
        flags = ["--position", "-32000,-32000", "--disable-vsync", "--fixed-fps", "60"] if visual else ["--headless"]
        script = ROOT / "tools/frei_bilder.gd" if visual else "res://tests/" + name + ".gd"
        command = [exe, "--path", game, *flags, "--audio-driver", "Dummy",
                   "--quit-after", "1200", "--script", script, "--", OUT]
        print("Prüfe", name, flush=True)
        p = subprocess.run(command, env=env, cwd=game, capture_output=True, timeout=180)
        text = (p.stdout + p.stderr).decode("utf8", "replace")
        (OUT / (name + ".log")).write_text(text, "utf8")
        print(text[:2000], flush=True)
        if p.returncode or "ERROR:" in text or "WARNING:" in text or result not in text:
            raise RuntimeError(f"Fehler in {name}, siehe {OUT}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--headless", action="store_true")
    args = parser.parse_args()
    with isolated(Path.home() / "Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        if not args.headless:
            prepare(*tmp)
        run(*tmp, screens=not args.headless)
