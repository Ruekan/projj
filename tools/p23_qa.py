"""Isolierte Messbilder des Stadtlebens."""
import subprocess
from pathlib import Path
from validate import ROOT, isolated

OUT = ROOT / "local-backup/qa/stadtleben"


def views(exe,game,env):
    OUT.mkdir(exist_ok=True,parents=True)
    cmd = [exe,"--path",game,"--position","-32000,-32000","--audio-driver","Dummy",
           "--fixed-fps","60","--disable-vsync","--quit-after","560",
           "--script",ROOT/"tools/p23_probe.gd","--",OUT,game.parent/"stadtleben"]
    for suffix in ["", "neustart"]:
        p = subprocess.run(cmd+([suffix] if suffix else []),cwd=game,env=env,capture_output=True,timeout=85)
        log = (p.stdout+p.stderr).decode("utf8","replace")
        name = f"stadtleben{suffix}.log"
        (OUT/name).write_text(log,"utf8")
        print(log[:1500])
        if p.returncode or "ERROR:" in log or "WARNING:" in log or "Stadtleben Fehler 0" not in log:
            raise RuntimeError(f"Stadtprobe, siehe {name}")

    streets = OUT/"strassen"
    streets.mkdir(exist_ok=True)
    for script, success, flags in [
        ("p23_flow", "Fußwege Fehler 0", ["--headless"]),
        ("p23_streets", "Straßen Fehler 0", ["--position","-32000,-32000"]),
    ]:
        command = [exe,"--path",game,*flags,"--audio-driver","Dummy","--fixed-fps","60",
                   "--disable-vsync","--quit-after","1100","--script",ROOT/f"tools/{script}.gd","--",streets]
        p = subprocess.run(command,cwd=game,env=env,capture_output=True,timeout=125)
        log = (p.stdout+p.stderr).decode("utf8","replace")
        (streets/f"{script}.log").write_text(log,"utf8")
        print(log[:5500])
        if p.returncode or "ERROR:" in log or "WARNING:" in log or success not in log:
            raise RuntimeError(f"Stadtverkehr, siehe {script}.log")


def prepare(exe,game,env):
    p = subprocess.run([exe,"--headless","--path",game,"--import"],cwd=game,env=env,capture_output=True,timeout=100)
    log = (p.stdout+p.stderr).decode("utf8","replace")
    if p.returncode or "ERROR:" in log:
        raise RuntimeError([s for s in log.splitlines() if "ERROR:" in s][:5])


if __name__=="__main__":
    with isolated(Path.home()/"Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        prepare(*tmp)
        views(*tmp)
