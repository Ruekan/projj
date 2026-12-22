"""Freies Leben P24–38. Zwei Tastaturwege mit frischen Spielständen."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import time

from p23_measure import export
from validate import ROOT, isolated


def run(exe, game, env, pack, dest):
    script = ROOT / "tools/frei_wege.gd"
    cmd = [exe, "--path", game, "--main-pack", pack, "--script", script,
           "--audio-driver", "Dummy", "--position", "-32000,-32000", "--disable-vsync",
           "--fixed-fps", "60", "--quit-after", "48000", "--", dest]
    log = dest / "wege.log"
    print("Paket", hashlib.sha256(pack.read_bytes()).hexdigest(), log, flush=True)
    with log.open("wb") as stream:
        result = subprocess.run(cmd, cwd=game, env=env, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=600)
    text = log.read_text("utf8", errors="replace")
    print(text[-840:])
    if result.returncode or "ERROR:" in text or "WARNING:" in text or "Fußprobe Fehler 0" not in text:
        raise RuntimeError(f"Fußprobe fehlgeschlagen, siehe {log}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--pack", type=Path, help="Vorhandenes lokales Aschenfurt.pck prüfen")
    args = parser.parse_args()
    target = ROOT / "local-backup/qa/frei" / time.strftime("wege-%Y%m%d-%H%M%S")
    target.mkdir(parents=True, exist_ok=False)
    with isolated(Path.home() / "Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        package = (args.pack.resolve(strict=True) if args.pack else
                   export(*tmp, measure=False, free=True).with_suffix(".pck"))
        run(*tmp, package, target)
