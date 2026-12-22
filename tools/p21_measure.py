"""P21b nutzt die identische Release- und Prozessmessung wie P20."""
from argparse import ArgumentParser
import json
from pathlib import Path
import time
from validate import ROOT, isolated
from p20_measure import prepare, execute, write


def warm(binary, output, env, *, rpg=False):
    folder = output/"warm"
    row = execute(binary,folder,env,0,True,False,rpg=rpg)
    raw = json.loads((folder/"run.json").read_text("utf8"))
    samples = json.loads((folder/"memory.json").read_text("utf8"))
    visits = raw["returns"]
    if (len(visits)!=6 or row["laps"]!=6 or row["gates"]!=102 or raw["peak_tiles"]>25
            or len({v["tiles"] for v in visits})!=1 or row["internal"]!=[992,672]
            or any(v["west"]!=6 or abs(v["metres"]-3754.48)>0.05 for v in visits)):
        raise ValueError("Sechs vollständige Umläufe erwartet")
    rss = []
    for visit in visits:
        goal = row["wall_ms"]/1000+visit["time_us"]/1e6
        nearest = min(samples,key=lambda s:abs(s[0]-goal))
        if abs(nearest[0]-goal)>.25:
            raise ValueError("Speicherwert außerhalb der Zielpause")
        rss.append(nearest[1])
    growth = 100*(rss[-1]/rss[0]-1)
    video = [v["video_bytes"] for v in visits]
    if min(video)<=0:
        raise ValueError("Grafikzähler fehlt")
    gpu_growth = 100*(video[-1]/video[0]-1)
    result = dict(rss_MiB=[round(x/1048576,3) for x in rss],growth_pct=round(growth,3),
                  video_MiB=[round(x/1048576,3) for x in video],video_growth_pct=round(gpu_growth,3))
    write(output/"warm.json",result)
    print(result,flush=True)
    if max(growth,gpu_growth)>=5 or row["peak_MiB"]>2048 or row["reported_video_MiB"]>2560:
        raise ValueError("Speichergrenze überschritten")


def main():
    parser = ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--smoke",type=int)
    mode.add_argument("--warm",action="store_true")
    args = parser.parse_args()
    output = ROOT/"local-backup/qa/aschenfurt"/time.strftime("%Y%m%d-%H%M%S")
    output.mkdir(exist_ok=False,parents=True)
    print(output,flush=True)
    with isolated(args.godot) as (exe,game,env):
        binary = prepare(exe,game,env,False,city=True,warm=args.warm)
        if args.warm:
            warm(binary,output,env)
            return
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
