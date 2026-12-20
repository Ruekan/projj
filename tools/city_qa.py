"""Szenenproben der Großstadt, getrennt von Markttag und persönlichen Spielständen."""
from pathlib import Path
import subprocess
import argparse

from validate import ROOT, isolated
import tour_qa

OUT = ROOT / "local-backup/qa/aschenfurt"


def views(exe,game,env):
    OUT.mkdir(exist_ok=True,parents=True)
    cmd = [exe,"--path",game,"--position","-32000,-32000","--audio-driver","Dummy",
           "--fixed-fps","60","--disable-vsync","--quit-after","1200",
           "--script",ROOT/"tools/city_probe.gd","--",OUT,game.parent/"stadtprobe"]
    for name,args in [("views",[]),("resume",["resume"])]:
        p = subprocess.run(cmd+args,cwd=game,env=env,capture_output=True,timeout=85)
        log = (p.stdout+p.stderr).decode("utf8","replace")
        (OUT/f"{name}.log").write_text(log,"utf8")
        print(log[:1650])
        if p.returncode or "ERROR:" in log or "Aschenfurt Fehler 0" not in log:
            raise RuntimeError(f"Stadtprobe, siehe {name}.log")

    tour_qa.views(exe,game,env)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    args=parser.parse_args()
    with isolated(args.godot) as tmp:
        tour_qa.prepare(*tmp)
        views(*tmp)
