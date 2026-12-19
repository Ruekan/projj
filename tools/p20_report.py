"""T01 auswerten. Nur Messablage schreiben. Keine automatischen Referenzupdates."""
import argparse
import array
import hashlib
import json
import math
import sys

from p20_measure import stats, OUT, SHA, write
from p20_contract import require, load, check_series, ROUTE


def read(path):
    return json.loads(path.read_bytes())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def summarize(folder, index):
    run = read(folder/"run.json")
    ready = read(folder/"ready.json")
    recorded = read(folder/"summary.json")
    samples = read(folder/"memory.json")
    raw = array.array("i")
    raw.frombytes((folder/"frames.us").read_bytes())
    if sys.byteorder != "little":
        raw.byteswap()
    require(not run["error"] and run["frames"]==len(raw)==recorded["frames"], "Messlauf")
    require(ready["release"] and ready["vsync"]==0 and ready["window"]==[1920,1080]
            and ready["internal"]==[992,672] and ready["driver"]=="opengl3", "Messprofil")
    require(all(recorded[k]==v for k,v in ready.items()) and recorded["wall_ms"]>0, "Start")
    require(len(samples)>1 and all(b[0]>=a[0] for a,b in zip(samples,samples[1:])), "Speicherreihe")
    peak = round(max(s[2] for s in samples)/1048576,2)
    require(peak==recorded["peak_MiB"], "Arbeitssatz")
    row = dict(process=index, start_ms=recorded["wall_ms"], engine_ms=ready["ready_us"]/1000,
               peak_rss_MiB=peak, peak_private_MiB=round(max(s[3] for s in samples)/1048576,2),
               sha256={k:digest(folder/k) for k in ("ready.json","run.json","memory.json","frames.us")})
    if index<3:
        require(not raw and run["laps"]==run["gates"]==0, "Startprobe")
        return row
    require(raw and min(raw)>0 and sum(raw)==run["elapsed_us"] and
            sum(raw)-raw[-1]<600_000_000<=sum(raw), "600 Sekunden")
    require(run["laps"]==2 and run["gates"]==len(run["actions"])==8, "Rückkehr")
    require(0<=run["tail_us"]<30_100_000, "Nachlauf")
    row.update(stats(raw))
    require(all(recorded[k]==row[k] for k in stats(raw)), "Perzentile")
    row.update(duration_s=sum(raw)/1e6, return_after_s=run["tail_us"]/1e6,
               laps=run["laps"], video_counter_MiB=round(run["video_bytes"]/1048576,2))
    hits = set()
    gates = []
    for i,action in enumerate(run["actions"]):
        at = action["frame"]
        require(0<=at<len(raw) and at not in hits and action["gate"]==i+1, "Torzeit")
        require(math.hypot(action["x"]-(-752 if i%2==0 else 1312),action["z"]-376)<1.25
                and action["deck"]==(i%4>=2), "Torebene")
        require((480<=action["minute"]<1080) if i<4 else
                (1170<=action["minute"]<1440 or action["minute"]<360), "Tag/Nacht")
        hits.add(at)
        gates.append([at,action["minute"],action["save_us"]/1000,action["load_us"]/1000,raw[at]/1000])
    row["gates"] = gates
    other = [t for i,t in enumerate(raw) if i not in hits]
    row["outside_gate_frames"] = stats(other)
    spans = run["spans"]+[[len(raw),"end"]]
    require(spans[0][0]==0 and len(spans)==45, "Abschnitte")
    sections = []
    worst = raw.index(max(raw))
    for k, ((a,name),(b,_)) in enumerate(zip(spans,spans[1:]),1):
        require(a<b and name.startswith(str((k-1)//22)+"/"), "Wegfolge")
        timings = stats(raw[a:b])
        require(timings==recorded["segments"][f"{k:02} {name}"], "Sektormessung")
        sections.append([name,a,b-a,timings["p95_ms"],timings["p99_ms"],timings["max_ms"],timings["over_100"]])
        if a<=worst<b:
            row["worst"] = dict(frame=worst, sector=k, label=name, gate=worst in hits,
                                elapsed_s=sum(raw[:worst+1])/1e6)
    row["sectors"] = sections
    return row


def report(path):
    require(digest(path/"route.json")==ROUTE, "Referenzweg")
    data = {"schema":1,"series":path.name,"route_sha256":ROUTE,"template_sha256":SHA,
            "profile":read(path/"run-1"/"ready.json"),
            "gate_columns":["frame","minute","save_ms","load_ms","interval_ms"],
            "sector_columns":["lap/target","frame","n","p95_ms","p99_ms","max_ms","over_100"],
            "runs":[]}
    del data["profile"]["ready_us"]
    for i in range(1,6):
        folder = path/f"run-{i}"
        ready = read(folder/"ready.json")
        require(all(ready[k]==v for k,v in data["profile"].items()), "Gerätewechsel")
        row = summarize(folder,i)
        data["runs"].append(row)
        if i>=3:
            same = data["runs"][2]["sectors"]
            require([s[0] for s in same]==[s[0] for s in row["sectors"]], "Wegvergleich")
    return data


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("series", help="Zeitstempel unter local-backup/qa/p20")
    parser.add_argument("--verify",action="store_true")
    args = parser.parse_args()
    require(len(args.series)==15 and args.series[8]=="-" and
            (args.series[:8]+args.series[9:]).isdecimal(), "Serienname")
    path = OUT/args.series
    data = report(path)
    check_series(data)
    for row in data["runs"]:
        print({k:v for k,v in row.items() if k not in ("sectors","sha256","gates")})
    if args.verify:
        require(data==load("baseline.json"), "Rohdaten weichen vom P20-Protokoll ab")
    else:
        write(path/"baseline.json",data)


if __name__=="__main__":
    main()
