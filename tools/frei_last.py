"""Messung des freien Spiels im Windows-Release. Rohdaten bleiben lokal."""
import argparse
import time
from pathlib import Path
from p23_measure import ROOT, execute, export, isolated, report

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--quick", action="store_true")
    args = parser.parse_args()
    target = ROOT / "local-backup/qa/frei" / time.strftime("%Y%m%d-%H%M%S")
    target.mkdir(exist_ok=False, parents=True)
    print(target, flush=True)
    with isolated(Path.home() / "Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        binary = export(*tmp, free=True)
        execute(binary, target/"run", tmp[2], 0 if args.quick else 199, False, False)
        report(target/"run", args.quick)
