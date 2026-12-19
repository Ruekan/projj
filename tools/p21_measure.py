"""P21b nutzt die identische Release- und Prozessmessung wie P20."""
from argparse import ArgumentParser
import json
from pathlib import Path
import time
from validate import ROOT, isolated
from p20_measure import prepare, execute, write


def main():
    parser = ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    parser.add_argument("--smoke",type=int)
    args = parser.parse_args()
    output = ROOT/"local-backup/qa/aschenfurt"/time.strftime("%Y%m%d-%H%M%S")
    output.mkdir(exist_ok=False,parents=True)
    print(output,flush=True)
    with isolated(args.godot) as (exe,game,env):
        binary = prepare(exe,game,env,False,city=True)
        results = []
        for i,seconds in enumerate([args.smoke] if args.smoke is not None else [0,0,600,600,600],1):
            folder = output/f"run-{i}"
            row = execute(binary,folder,env,seconds,False,False)
            raw = json.loads((folder/"run.json").read_text("utf8"))
            for k in ("sector_us","peak_tiles","sectors","pace","metres","complete_us"):
                row[k] = raw[k]
            if seconds>=600:
                samples = json.loads((folder/"memory.json").read_text("utf8"))
                rss = [min(samples,key=lambda s:abs(s[0]-row["wall_ms"]/1000-t/1e6))[1]
                       for t,_,_ in raw["returns"]]
                if len(rss)!=6 or row["gates"]!=17 or row["peak_tiles"]>25 or not row["complete_us"]:
                    raise ValueError("R02 unvollständig")
                row["warm_rss_MiB"] = [round(x/1048576,3) for x in rss]
                row["growth_pct"] = round(100*(rss[-1]/rss[0]-1),3)
                row["targets"] = (row["sector_us"]<=2000 and row["p95_ms"]<=16.7 and row["p99_ms"]<=33.3
                    and row["max_ms"]<=100 and row["growth_pct"]<5 and row["peak_MiB"]<=2048
                    and 0<row["reported_video_MiB"]<=2560)
            results.append({k:v for k,v in row.items() if k!="segments"})
            write(output/"results.json",results)
        if args.smoke is None and (not all(r["targets"] for r in results[2:]) or
                                   any(r["wall_ms"]>(8000 if i==0 else 3000) for i,r in enumerate(results))):
            raise SystemExit("R02 Messziel verfehlt")


if __name__=="__main__":
    main()
