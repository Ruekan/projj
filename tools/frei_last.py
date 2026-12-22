"""Messung des freien Spiels im Windows-Release. Rohdaten bleiben lokal."""
import argparse
import time
from pathlib import Path
from p23_measure import ROOT, execute, export, isolated, report

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--quick", action="store_true")
    parser.add_argument("--starts", type=int, choices=range(1, 6), default=1,
                        help="Getrennte Prozesse am selben Export, der letzte fährt die gewählte Strecke")
    args = parser.parse_args()
    target = ROOT / "local-backup/qa/frei" / time.strftime("%Y%m%d-%H%M%S")
    target.mkdir(exist_ok=False, parents=True)
    print(target, flush=True)
    with isolated(Path.home() / "Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        binary = export(*tmp, free=True)
        samples = []
        for i in range(1, args.starts):
            sample = execute(binary, target/f"start-{i}", tmp[2], 0, False, False)
            samples.append(sample["wall_ms"])
        result = execute(binary, target/"run", tmp[2], 0 if args.quick else 199, False, False)
        samples.append(result["wall_ms"])
        print("Start bis Messbereitschaft in ms, kein belegter Kaltstart", samples, flush=True)
        report(target/"run", args.quick)
        if args.starts > 1 and max(samples[1:]) > 3000:
            raise SystemExit("Warmer Start über 3 s")
