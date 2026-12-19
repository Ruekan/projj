"""Optionale Rekonstruktion historischer Muster. Schreibt nur in die lokale QA-Ablage."""
import argparse
from pathlib import Path
import json
import subprocess
import tempfile
import os

from validate import ROOT

SOURCES = ["26895b3200255ee52c3bd5ca7e181e4d1d247ad7"]*2+[
    "a2072d4bcd121d97adce2a6ca5e34f7b189784e2",
    "79a44b41c70f1d5cf035f7ec5699c694da7eab79"]


def git(*args):
    return subprocess.check_output(["git",*args],cwd=ROOT)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    args=parser.parse_args()
    out=ROOT/"local-backup/qa/p20"
    out.mkdir(exist_ok=True,parents=True)
    records=[]
    for commit in dict.fromkeys(SOURCES):
        with tempfile.TemporaryDirectory(prefix="lowborn-p20-history-") as temp:
            path=Path(temp)
            (path/"project.godot").write_text('config_version=5\n[application]\nconfig/name="P20History"\n',"utf8")
            env=dict(os.environ,APPDATA=temp,LOCALAPPDATA=temp)
            for name in git("ls-tree","-r","--name-only",commit,"--","lowborn/game","lowborn/rules").decode().splitlines():
                if not name.endswith((".gd",".tres")):
                    continue
                target=path/Path(name).relative_to("lowborn")
                if not target.resolve().is_relative_to(path):
                    raise ValueError(name)
                target.parent.mkdir(exist_ok=True,parents=True)
                target.write_bytes(git("show",commit+":"+name))
            for version,source in enumerate(SOURCES,1):
                if source!=commit:
                    continue
                raw=path/"synthetic.sav"
                cmd=[args.godot,"--headless","--path",path,"--script",ROOT/"tools/p20_history.gd","--",str(version),raw]
                run=subprocess.run(cmd,cwd=path,env=env,capture_output=True,timeout=40)
                log=(run.stdout+run.stderr).decode("utf8","replace")
                if run.returncode or "ERROR:" in log or f"P20 Archiv {version} " not in log:
                    raise RuntimeError(log[-800:])
                print(log.splitlines()[-1])
                records.append(dict(version=version,serializer=commit,envelope=raw.read_text("utf8")))
    data=json.dumps(records,ensure_ascii=False,indent=2)+"\n"
    dest=out/"history.json"
    dest.write_text(data,"utf8",newline="\n")
    known=ROOT/"data/p20/history.json"
    if known.exists() and known.read_text("utf8")!=data:
        raise ValueError("Historische Muster weichen ab. Keine Referenz wurde ersetzt.")


if __name__=="__main__":
    main()
