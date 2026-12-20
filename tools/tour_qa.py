"""Isolierte Messbilder des Stadtspaziergangs."""
import subprocess
from pathlib import Path
from validate import ROOT, isolated

OUT = ROOT / "local-backup/qa/rundgang"


def views(exe,game,env):
    OUT.mkdir(exist_ok=True,parents=True)
    cmd = [exe,"--path",game,"--position","-32000,-32000","--audio-driver","Dummy",
           "--fixed-fps","60","--disable-vsync","--quit-after","260",
           "--script",ROOT/"tools/tour_probe.gd","--",OUT,game.parent/"rundgang"]
    p = subprocess.run(cmd,cwd=game,env=env,capture_output=True,timeout=85)
    log = (p.stdout+p.stderr).decode("utf8","replace")
    (OUT/"rundgang.log").write_text(log,"utf8")
    print(log[:1500])
    if p.returncode or "ERROR:" in log or "WARNING:" in log or "Rundgang Fehler 0" not in log:
        raise RuntimeError("Stadtprobe, siehe rundgang.log")


def prepare(exe,game,env):
    p = subprocess.run([exe,"--headless","--path",game,"--import"],cwd=game,env=env,capture_output=True,timeout=100)
    log = (p.stdout+p.stderr).decode("utf8","replace")
    if p.returncode or "ERROR:" in log:
        raise RuntimeError([s for s in log.splitlines() if "ERROR:" in s][:5])


if __name__=="__main__":
    with isolated(Path.home()/"Desktop/Godot_v4.8-stable_win64.exe") as tmp:
        prepare(*tmp)
        views(*tmp)
