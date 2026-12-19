"""Optionale P20-Sichtprobe und Bestandsabzug. Ersetzt keine Referenzdateien."""
import argparse
import json
from pathlib import Path
from p20_measure import run_game, OUT, TOOLS
from validate import ROOT, isolated


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",type=Path,default=Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    parser.add_argument("--views",action="store_true")
    parser.add_argument("--replay",action="store_true")
    args=parser.parse_args()
    OUT.mkdir(exist_ok=True,parents=True)
    data=ROOT/"data/p20"
    with isolated(args.godot) as (exe,game,env):
        head=[exe,"--headless","--path",game]
        run_game([*head,"--import"],game,env)
        inv=game.parent/"inventory"/"p20-test"
        inv.parent.mkdir()
        test=[*head,"--script",TOOLS/"p20_replay.gd","--"]
        run_game([*test,"inventory",inv],game,env)
        layout=json.loads(inv.read_text("utf8"))
        # Pro Übergang eine Zeile, damit Änderungen an der Zuordnung sichtbar sind.
        def dump(x):
            return json.dumps(x,ensure_ascii=False,separators=(",",":"))
        text="{\n"+",\n".join('  '+dump(k)+': {\n'+',\n'.join('    '+dump(a)+': '+dump(b)
                for a,b in sorted(v.items()))+'\n  }' for k,v in sorted(layout.items()))+"\n}\n"
        (OUT/"legacy.json").write_text(text,"utf8",newline="\n")
        print("P20 Inventar",{k:len(v) for k,v in layout.items()},flush=True)
        if (data/"legacy.json").exists() and text!=(data/"legacy.json").read_text("utf8"):
            raise ValueError("ID-Vertrag weicht ab")
        if args.replay:
            log=run_game([*test,data,game.parent/"p20-test"],game,env,timeout=140)
            if "P20 Fehler 0 / " not in log:
                raise RuntimeError(log[-480:])
            print(log,flush=True)
        if args.views:
            photos=OUT/"scenes"
            photos.mkdir(exist_ok=True)
            slots=game.parent/"resume"
            slots.mkdir()
            west=json.loads((data/"history.json").read_text("utf8"))[3]["envelope"]
            (slots/"manual-0.sav").write_text(west,"utf8",newline="\n")
            for label in ["new","resume","day","k02","a01","a02","a03","a04"]:
                cmd=[exe,"--path",game,"--position","-32000,-32000","--audio-driver","Dummy",
                     "--disable-vsync","--fixed-fps","60","--script",TOOLS/"p20_views.gd",
                     "--",photos,label,game.parent/label]
                log=run_game(cmd,game,env)
                if f"P20 Ansicht {label} true" not in log:
                    raise RuntimeError(log[-480:])
                print(label,"OK",flush=True)


if __name__=="__main__":
    main()
