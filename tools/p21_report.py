"""Prüft die fünf Prozesse einer isolierten Serie gegen die P21-Ziele."""
import argparse
import array
import hashlib
import json
import sys
from p20_measure import stats, ROOT

OUT = ROOT / "local-backup/qa/aschenfurt"


def read(path):
    return json.loads(path.read_bytes())


def check(series):
    rows = read(series/"results.json")
    if len(rows)!=5:
        raise ValueError("Keine vollständige R02-Serie")
    for number,row in enumerate(rows,1):
        folder = series/f"run-{number}"
        raw = read(folder/"run.json")
        summary = read(folder/"summary.json")
        ready = read(folder/"ready.json")
        memory = read(folder/"memory.json")
        frames = array.array("i")
        frames.frombytes((folder/"frames.us").read_bytes())
        if sys.byteorder!="little":
            frames.byteswap()
        if (raw["error"] or not ready["release"] or ready["vsync"] or ready["window"]!=[1920,1080]
                or ready["internal"]!=[992,672] or ready["driver"]!="opengl3"
                or any(row[k]!=v for k,v in ready.items()) or row["wall_ms"]!=summary["wall_ms"]
                or row["peak_MiB"]!=round(max(x[2] for x in memory)/1048576,2)
                or row["wall_ms"]>(8000 if number==1 else 3000)):
            raise ValueError(f"Prozess {number} Start oder Profil")
        row["digests"] = {name:hashlib.sha256((folder/name).read_bytes()).hexdigest()
                          for name in ("ready.json","run.json","memory.json","frames.us")}
        if number<=2:
            if frames:
                raise ValueError("Start ohne Rundgang erwartet")
            continue
        if not (len(frames)==raw["frames"]==row["frames"] and min(frames)>0 and
                600000000<=sum(frames)==raw["elapsed_us"]<600000000+frames[-1] and
                raw["pace"]==[4,3,4][number-3] and 0<raw["complete_us"]<=raw["elapsed_us"]
                and abs(raw["metres"]-3754.48)<0.05 and raw["gates"]==17 and raw["laps"]==6
                and len(raw["returns"])==6 and raw["peak_tiles"]<=25 and raw["sector_us"]<=2000):
            raise ValueError(f"Prozess {number} Strecke")
        measured = stats(frames)
        if any(row[k]!=v for k,v in measured.items()):
            raise ValueError("Bildzeiten")
        rss = [min(memory,key=lambda s:abs(s[0]-row["wall_ms"]/1000-t/1e6))[1] for t,_,_ in raw["returns"]]
        if (row["growth_pct"]!=round(100*(rss[-1]/rss[0]-1),3) or row["growth_pct"]>=5 or
                row["peak_MiB"]>2048 or row["reported_video_MiB"]!=round(raw["video_bytes"]/1048576,2)
                or not 0<row["reported_video_MiB"]<=2560 or measured["p95_ms"]>16.7 or
                measured["p99_ms"]>33.3 or measured["max_ms"]>100 or not row["targets"]):
            raise ValueError(f"Prozess {number} Grenzwerte")
        row["peak_ms_by_sector"] = {}
        spans = raw["spans"]+[[len(frames),"end"]]
        for j,((a,place),(b,_)) in enumerate(zip(spans,spans[1:]),1):
            if a==b:
                continue
            value = max(frames[a:b])/1000
            if value!=summary["segments"][f"{j:02} {place}"]["max_ms"]:
                raise ValueError(f"Bildspitze {place}")
            peaks = row["peak_ms_by_sector"]
            peaks[place] = max(peaks.get(place,0),value)
    return dict(series=series.name,runs=rows)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("series")
    parser.add_argument("--verify",action="store_true")
    args = parser.parse_args()
    if not (len(args.series)==15 and args.series[8]=="-" and (args.series[:8]+args.series[9:]).isdecimal()):
        parser.error("Zeitstempel JJJJMMTT-HHMMSS")
    report = check(OUT/args.series)
    if args.verify:
        if report!=read(ROOT/"data/p21/measurements.json"):
            raise ValueError("Abweichende Serie")
    else:
        (OUT/args.series/"report.json").write_text(json.dumps(report,indent=2)+"\n","utf8")
    print("R02 Rohdaten und Messziele bestätigt",args.series)
