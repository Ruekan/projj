"""P20. Isolierter Windows-Release-Messlauf mit dem P04.3-Hauptspiel."""
import argparse
import array
import ctypes
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import subprocess
import time
import zipfile

from validate import ROOT, isolated

TOOLS = ROOT / "tools"
OUT = ROOT / "local-backup/qa/p20"
TEMPLATE = OUT / "Godot_v4.8-stable_export_templates.tpz"
SHA = "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78"


def run_game(cmd, cwd, env, timeout=100):
    proc = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, timeout=timeout)
    log = (proc.stdout + proc.stderr).decode("utf8", "replace")
    errors = [s for s in log.splitlines() if "ERROR:" in s or " at: " in s or s.startswith("P03 ")]
    if proc.returncode or errors:
        raise RuntimeError(str(errors[:12]) + "\n" + log[-650:])
    return log


def prepare(exe, game, env, resume, city=False, warm=False):
    with TEMPLATE.open("rb") as f:
        if hashlib.file_digest(f, "sha256").hexdigest() != SHA:
            raise RuntimeError("Godot-4.8-Vorlage stimmt nicht")
    binary = game.parent / "p20.exe"
    with zipfile.ZipFile(TEMPLATE) as z:
        binary.write_bytes(z.read("templates/windows_release_x86_64.exe"))
    cfg = game / "project.godot"
    config = cfg.read_text("utf8").replace('config/name="Lowborn"', 'config/name="P20_'+game.parent.name+'"')
    if 'config/name="P20_' not in config:
        raise RuntimeError("Isolierter Projektname fehlt")
    cfg.write_text(config, "utf8")
    head = [exe, "--headless", "--path", game]
    if city:
        config = config.replace("res://scenes/markttag.tscn","res://scenes/aschenfurt.tscn")
        shutil.copyfile(game/"tests/circuit.gd",game/"city_circuit.gd")
    elif not resume:
        shutil.copyfile(TOOLS/"p20_motion.gd",game/"p20_motion.gd")
        print(run_game([*head, "--script", TOOLS/"p20_route.gd"], game, env)[-300:], flush=True)
        shutil.copyfile(game/"p20_route.json", game.parent/"route.json")
    probe = "p21_probe.gd" if city else ("p20_resume.gd" if resume else "p20_probe.gd")
    if warm:
        if not city or resume:
            raise ValueError("Warmlauf nur für Aschenfurt")
        probe = "p21_warm.gd"
    shutil.copyfile(TOOLS/probe, game/"p20_probe.gd")
    config = config.replace("[autoload]", '[autoload]\nP20="*res://p20_probe.gd"')
    cfg.write_text(config, "utf8")
    (game/"export_presets.cfg").write_text('''[preset.0]
name="P20"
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
    run_game([*head, "--import"], game, env)
    run_game([*head, "--export-pack", "P20", binary.with_suffix(".pck")], game, env)
    return binary


class Memory(ctypes.Structure):
    _fields_ = [("cb", ctypes.c_ulong), ("faults", ctypes.c_ulong)] + [
        (n, ctypes.c_size_t) for n in "peak rss a b c d page peak_page private".split()]


def execute(binary, folder, env, seconds, fast, resume, *, rpg=False):
    folder.mkdir()
    if resume:
        (folder/"saves").mkdir()
        seed = json.loads((ROOT/"data/p20/history.json").read_text("utf8"))[3]["envelope"].encode()
        for i in range(2):
            (folder/"saves"/f"manual-{i}.sav").write_bytes(seed)
    cmd = [binary, "--position", "-32000,-32000", "--resolution", "1920x1080",
           "--disable-vsync", "--audio-driver", "Dummy", "--log-file", folder/"engine.log"]
    if fast:
        cmd.extend(["--fixed-fps","10","--time-scale","1"])
    cmd.extend(["--",folder,str(seconds)])
    memory = Memory()
    memory.cb = ctypes.sizeof(memory)
    read = ctypes.WinDLL("psapi").GetProcessMemoryInfo
    read.argtypes = [ctypes.c_void_p,ctypes.POINTER(Memory),ctypes.c_ulong]
    samples = []
    ready = folder/"ready.json"
    wall = None
    t0 = time.perf_counter()
    with (folder/"console.log").open("wb") as stream, subprocess.Popen(
            cmd, env=env, cwd=binary.parent, stdout=stream, stderr=stream,
            creationflags=subprocess.CREATE_NO_WINDOW) as p:
        try:
            while p.poll() is None:
                elapsed = time.perf_counter()-t0
                if elapsed > (1500 if rpg and fast else seconds+75):
                    raise RuntimeError("Timeout "+str(folder))
                if wall is None and ready.is_file():
                    wall = round(1000*elapsed,2)
                if read(int(p._handle),ctypes.byref(memory),memory.cb):
                    samples.append((round(elapsed,3),memory.rss,memory.peak,memory.private))
                time.sleep(.005 if wall is None else .2)
        finally:
            if p.poll() is None:
                p.kill()
                p.wait()
    write(folder/"memory.json",samples)
    log = "\n".join(f.read_text("utf8",errors="replace") for f in folder.glob("*.log"))
    run = json.loads((folder/"run.json").read_text("utf8")) if (folder/"run.json").exists() else {}
    if p.returncode or "ERROR:" in log or not run or not samples or not ready.exists():
        raise RuntimeError(f"{folder} {p.returncode} {run.get('error')} {log[-750:]}")
    meta = json.loads(ready.read_text("utf8"))
    if wall is None or meta["vsync"]!=0 or meta["window"]!=[1920,1080] or not meta["release"] or not meta["gpu"]:
        raise RuntimeError(str(meta))
    if resume:
        if not (0 < meta["resume_us"] < meta["ready_us"]) or any(
                (folder/"saves"/f"manual-{i}.sav").read_bytes()!=seed for i in range(2)):
            raise RuntimeError("Fehler beim Wiedereinstieg")
    raw = array.array("i")
    raw.frombytes((folder/"frames.us").read_bytes())
    if len(raw)!=run["frames"] or (seconds and (not raw or min(raw)<0 or sum(raw)<seconds*1000000)):
        raise RuntimeError("Rohzeiten unvollständig")
    result = dict(meta, wall_ms=wall, peak_MiB=round(max(s[2] for s in samples)/1048576,2),
                  reported_video_MiB=round(run["video_bytes"]/1048576,2),
                  gates=run["gates"],laps=run["laps"], frames=len(raw),tail_s=round(run["tail_us"]/1e6,3))
    if seconds:
        result.update(stats(raw))
        result["segments"]={}
        spans=run["spans"]+[[len(raw),"end"]]
        for index, ((i,key),(j,_)) in enumerate(zip(spans,spans[1:]),1):
            if i<j:
                result["segments"][f"{index:02} {key}"]=stats(raw[i:j])
        if seconds>=600 and (run["laps"]<2 or run["gates"]<8 or sum(raw)>seconds*1000000+max(raw)):
            raise RuntimeError("Tag und Nacht unvollständig")
    write(folder/"summary.json",result)
    print(folder.name,{k:v for k,v in result.items() if k!="segments"},flush=True)
    if seconds:
        print("Spitze",max(result["segments"].items(),key=lambda x:x[1]["max_ms"]),flush=True)
    return result


def stats(times):
    ordered=sorted(times)
    return {"n":len(times),"p95_ms":ordered[math.ceil(.95*len(times))-1]/1000,
            "p99_ms":ordered[math.ceil(.99*len(times))-1]/1000,"max_ms":max(times)/1000,
            "over_100":sum(t>100000 for t in times)}


def write(path,data):
    path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+"\n","utf8")


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--smoke",type=int)
    mode.add_argument("--resume",action="store_true")
    parser.add_argument("--fast",action="store_true")
    args=parser.parse_args()
    if args.fast and not args.smoke:
        parser.error("--fast nur bei --smoke")
    output=OUT/time.strftime("%Y%m%d-%H%M%S")
    output.mkdir(exist_ok=False,parents=True)
    print(output,flush=True)
    with isolated(args.godot) as (exe,game,env):
        binary=prepare(exe,game,env,args.resume)
        if not args.resume:
            shutil.copyfile(game.parent/"route.json",output/"route.json")
        durations = [0]*3 if args.resume else [0,0,600,600,600]
        rows=[]
        for i,seconds in enumerate([args.smoke] if args.smoke is not None else durations):
            rows.append(execute(binary,output/f"run-{i+1}",env,seconds,args.fast,args.resume))
            write(output/"results.json",rows)


if __name__=="__main__":
    main()
