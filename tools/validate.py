"""LOWBORN entry point. Exit 0 passed, 1 failed, 2 blocked/usage."""
import argparse
import contextlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib
import traceback
import time

import assets_qa
import git_qa
from check_a01 import require, ROOT, GAME

OUT = ROOT / "local-backup/qa"
NAMES = ("quick","planning","assets","rules","godot","visual","mcp","selftest")


SKILLS = ("game-design","godot","pixelart","playtesting","qa","economy",
          "crime-stealth","npc-perception","crime-justice","city-planning")


def check_skills(folder):
    for role in SKILLS:
        name = "lowborn-"+role
        path = folder/name/"SKILL.md"
        require(path.is_file(), f"Fehlende Projektanleitung {name}")
        data = path.read_text("utf8")
        require(re.fullmatch(r"---\nname: "+name+r"\ndescription: [^\n:#]+\n---\n[\s\S]+",data), name)
        require(data.split("\n---\n",1)[1].strip(), f"Leere Anleitung {name}")


def structure():
    check_skills(ROOT/"tools/codex/skills")
    if (ROOT/".agents/skills").exists():
        check_skills(ROOT/".agents/skills")
    for name in ("qa_reviewer","art_reviewer","economy_analyst"):
        agent = tomllib.loads((ROOT/"tools/codex/agents"/(name+".toml")).read_text("utf8"))
        require(agent["name"]==name and agent["description"] and agent["developer_instructions"],name)
    for path in (ROOT/"tools").glob("*.py"):
        compile(path.read_text("utf8"),str(path),"exec")
    for path in (ROOT/"tools").glob("*.cjs"):
        proc = subprocess.run(["node","--check",path],capture_output=True,timeout=10)
        require(not proc.returncode,proc.stderr.decode("utf8","replace")[:200])
    git_qa.workspace()
    print(f"{len(SKILLS)} SKILL.md, 3 Rollendefinitionen, Syntax, JSON und Dateifilter OK")


def planning():
    import k04_plan
    import p20_contract
    city = k04_plan.check()
    p20_contract.check()
    import p21_export
    p21_export.check()
    import p21_timing
    p21_timing.check()
    import p23_export
    p23_export.check()
    require((ROOT / "docs/K04.md").is_file() and (ROOT / "docs/K04-Stadtplan.html").is_file(), "K04 Einstieg/Karte")
    print(f"K04 Planung: {len(city['buildings'])} Gebäude, {len(city['people'])} Personen, Fehler 0")


@contextlib.contextmanager
def isolated(binary):
    if not binary.is_file():
        raise FileNotFoundError(f"Godot fehlt: {binary}")
    with tempfile.TemporaryDirectory(prefix="lowborn-validation-") as directory:
        tmp = Path(directory)
        exe = Path(shutil.copy2(binary,tmp))
        (tmp/"_sc_").touch()
        env = dict(os.environ,APPDATA=directory,LOCALAPPDATA=directory,
                   GODOT_MCP_TOKEN_PATH=str(tmp/"test-token"))
        game = shutil.copytree(GAME,tmp/"lowborn",ignore=shutil.ignore_patterns(
            ".godot",".mcp.json","export_credentials.cfg","*.log","build"))
        config = game/"project.godot"
        text = config.read_text("utf8")
        text = re.sub(r"(?m)^(MCPRuntimeServer=|enabled=PackedStringArray\([^\n]*godot_mcp_toolkit).*$","",text)
        config.write_text(text,encoding="utf8")
        yield exe,game,env


def check_rules(exe, game, env):
    result = subprocess.run([exe, "--headless", "--path", game, "--script", "res://tests/p00.gd"],
                            cwd=game, env=env, capture_output=True, timeout=30, text=True,
                            encoding="utf8", errors="replace")
    log = result.stdout + result.stderr
    print(log)
    errors = [line for line in log.splitlines() if "ERROR:" in line or "P00 Fehler " in line]
    require(result.returncode == 0 and re.search(r"^Godot Engine v4\.8\.", log, re.M)
            and errors == ["P00 Fehler 0"]
            and re.search(r"^P00 Prüfungen [1-9]\d*$", log, re.M),
            "P00 " + " ".join(errors[:3] or log.splitlines()[-4:]))


def engine(exe,game,env):
    (OUT/'visual').mkdir(parents=True,exist_ok=True)
    for name,cmd in [("import",["--import"]),("A01",["--script","res://tests/a01.gd"]),
                     ("A02",["--script","res://tests/a02.gd"]),
                     ("A03",["--fixed-fps","60","--script","res://tests/a03.gd"]),
                     ("A04",["--script","res://tests/a04.gd","--",OUT/"visual"]),
                     ("A05",["--script",ROOT/"tools/check_a05.gd","--",OUT/"visual"]),
                     ("P01",["--script","res://tests/p01.gd"]),
                     ("P02",["--fixed-fps","60","--script","res://tests/p02.gd"]),
                     ("K02",["--fixed-fps","60","--script","res://tests/k02.gd"]),
                     ("Figur",["--fixed-fps","60","--script","res://tests/fitting.gd"]),
                     ("Markttag",["--fixed-fps","60","--script","res://tests/markttag.gd"]),
                     ("P03",["--fixed-fps","60","--script","res://tests/p03.gd"]),
                     ("P03-Speichern",["--script","res://tests/p03.gd","--","write03",game.parent/"restart03"]),
                     ("P03-Laden",["--script","res://tests/p03.gd","--","read03",game.parent/"restart03"]),
                     ("P04",["--fixed-fps","60","--script","res://tests/p04.gd"]),
                     ("Welt",["--fixed-fps","60","--script","res://tests/world.gd"]),
                     ("R01",["--script","res://tests/r01.gd"]),
                     ("R02",["--script","res://tests/r02.gd"]),
                     ("R03",["--script","res://tests/r03.gd","--",game.parent/"stadt-test"]),
                     ("P23a",["--script","res://tests/p23a.gd"]),
                     ("P23b",["--script","res://tests/p23b.gd","--",game.parent/"stadtleben-test"]),
                     ("P20",["--fixed-fps","60","--script",ROOT/"tools/p20_replay.gd","--",
                             ROOT/"data/p20",game.parent/"p20-test"])]:
        result = subprocess.run([exe,"--headless","--path",game,*cmd],cwd=game,env=env,
                    capture_output=True,timeout=100,text=True,encoding="utf8",errors="replace")
        output = result.stdout+result.stderr
        print(output)
        errors = [l for l in output.splitlines() if "ERROR:" in l or "Fehler " in l]
        require(result.returncode == 0 and "ERROR:" not in output and
                ("Godot Engine v4.8" in output if name=="import" else name+" Fehler 0" in output),
                name+" "+" ".join(errors[:4] or output.splitlines()[-4:]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for flag in (*NAMES,"changed","all","progress","verbose"):
        parser.add_argument("--"+flag,action="store_true")
    parser.add_argument("--godot-bin",type=Path,default=Path(os.environ.get("GODOT_BIN")
                        or shutil.which("godot") or Path.home()/"Desktop/Godot_v4.8-stable_win64.exe"))
    args = parser.parse_args()
    checks = {name for name in NAMES if args.all or getattr(args,name)}
    if args.changed:
        try:
            checks.update(git_qa.areas(git_qa.changed()))
        except Exception as exc:
            print("BLOCKIERT Git:",exc)
            return 2
    if args.progress:
        checks.add("assets")
    if not checks:
        checks.add("quick")
    if "visual" in checks:
        checks.add("godot")
    if "godot" in checks:
        checks.add("rules")
    OUT.mkdir(exist_ok=True,parents=True)
    results = {}
    def run(name,fn):
        buf = io.StringIO()
        status,detail = "OK",""
        start = time.monotonic()
        try:
            with contextlib.redirect_stdout(buf):
                fn()
        except Exception as exc:
            status = "BLOCKIERT" if isinstance(exc,Blocked) or (
                isinstance(exc,FileNotFoundError) and exc.filename in ("node","git","powershell.exe")) else "FEHLER"
            detail = " ".join(str(exc).split())[:380]
            traceback.print_exc(file=buf)
        (OUT/(name+".log")).write_text(buf.getvalue(),encoding="utf8")
        results[name] = status
        print(f"{status} {name} {time.monotonic()-start:.1f}s",detail,flush=True)
        if args.verbose or (name=="assets" and args.progress):
            print(buf.getvalue().strip())
        else:
            for line in buf.getvalue().splitlines():
                if line.startswith(("HINWEIS ","WARNUNG ","VISUAL ")):
                    print(line)
        return status=="OK"

    if "quick" in checks:
        run("quick",structure)
    if "planning" in checks:
        run("planning",planning)
    if checks & {"assets","quick"}:
        run("assets" if "assets" in checks else "catalog",
            lambda: assets_qa.check("assets" in checks,args.progress))
    if "selftest" in checks:
        def controls():
            env = {k:v for k,v in os.environ.items() if not k.startswith("GIT_")}
            result = subprocess.run([sys.executable,ROOT/"tools/test_quality.py"],cwd=ROOT,
                    env=dict(env,PYTHONUTF8="1",GODOT_BIN=str(args.godot_bin.resolve())),
                    timeout=150,capture_output=True,
                    text=True,encoding="utf8",errors="replace")
            print(result.stdout+result.stderr)
            require(not result.returncode,(result.stdout+result.stderr)[-380:])
        run("selftest",controls)
    if "godot" in checks or "rules" in checks:
        with contextlib.ExitStack() as stack:
            def context_for_test():
                nonlocal context
                if not args.godot_bin.is_file():
                    raise Blocked("Godot fehlt, --godot-bin setzen")
                if context is None:
                    context = stack.enter_context(isolated(args.godot_bin.resolve()))
                return context
            context = None
            run("rules", lambda: check_rules(*context_for_test()))
            engine_ok = "godot" in checks and run("godot", lambda: engine(*context_for_test()))
            if engine_ok and "visual" in checks:
                def render():
                    import visual
                    try:
                        visual.run(*context,OUT/"visual")
                        import city_qa
                        city_qa.views(*context)
                        import p23_qa
                        p23_qa.views(*context)
                    except FileNotFoundError as e:
                        raise Blocked(str(e)) from e
                run("visual",render)
            elif "visual" in checks:
                results["visual"] = "BLOCKIERT"
                print("BLOCKIERT visual: Godot-Test fehlgeschlagen")
    if "mcp" in checks:
        def probe():
            if not args.godot_bin.is_file() or not (GAME/".mcp.json").is_file():
                raise Blocked("Godot oder lokale lowborn/.mcp.json fehlt")
            proc = subprocess.run([sys.executable,ROOT/"tools/mcp_probe.py","--godot",args.godot_bin.resolve()],
                cwd=ROOT,timeout=200,capture_output=True,text=True,encoding="utf8",errors="replace")
            log = proc.stdout+proc.stderr
            print(log)
            if proc.returncode==2:
                raise Blocked(log[-350:])
            require(not proc.returncode,log[-350:])
        run("mcp",probe)
    skipped = [n for n in NAMES if n not in results]
    if skipped:
        print("ÜBERSPRUNGEN (nicht gewählt)",", ".join(skipped))
    (OUT/"result.json").write_text(json.dumps(results,indent=2),encoding="utf8")
    return 1 if "FEHLER" in results.values() else 2 if "BLOCKIERT" in results.values() else 0


class Blocked(RuntimeError):
    pass


if __name__=="__main__":
    sys.exit(main())
