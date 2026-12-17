"""LOWBORN: validate catalog and imported assets in a self-contained Godot editor."""
import argparse
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "lowborn"


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def validate(catalog):
    seen, assets = set(), set()
    source = derived = assembly = audio = 0
    sizes = {}
    for group in catalog["groups"]:
        key, items = group["id"], group["items"]
        require(key not in seen and set(group["depends"]) <= seen, key)
        seen.add(key)
        sizes[key] = len(items)
        if group["category"] == "Audio":
            audio += len(items)
        elif group["category"] == "Montage":
            assembly += len(items)
        else:
            source += len(items)
            derived += len(items) * group["variantsPerSource"]
        for item in items:
            require(item["id"] not in assets and item["frames"] >= 1, item["id"])
            assets.add(item["id"])
    total = source + derived + assembly
    require(catalog["counts"] == dict(source=source, derived=derived, assembly=assembly,
            visual=total, audio=audio, all=total+audio), "Catalog totals")
    require(sizes["buildings"] == 25 and sizes["people"] == 41, "MVP coverage")
    require(40 <= sum(sizes[g] for g in ("food", "raw", "goods", "tools")) <= 60, "Items")
    require(len({t["id"] for t in catalog["test"]}) == 8, "A01 IDs")
    for test in catalog["test"]:
        require(test["related"] in assets and (ROOT/test["source"]).is_file(), test["id"])
        png = (GAME/test["path"].removeprefix("res://")).read_bytes()
        shape = struct.unpack_from(">IIBB", png, 16)
        require(png.startswith(b"\x89PNG") and shape == (test["width"]*test["frames"],
                test["height"], 8, 6), test["id"])
    print("A00 OK", catalog["counts"], flush=True)


def check_mcp(exe, env, tmp):
    env = dict(env, GODOT_MCP_READ_ONLY="1")
    log = tmp/"editor.log"
    with subprocess.Popen([exe, "--headless", "--editor", "--path", GAME,
            "--max-fps", "30", "--quit-after", "900", "--log-file", log,
            "res://scenes/a01.tscn"], cwd=GAME, env=env, stdout=subprocess.DEVNULL,
            stderr=subprocess.STDOUT) as editor:
        for i in range(150):
            output = log.read_text("utf8", errors="replace") if log.exists() else ""
            if "listening on 127.0.0.1" in output and "[ DONE ] loading_editor_layout" in output:
                time.sleep(1)
                break
            if editor.poll() is not None:
                break
            time.sleep(.1)
        if editor.poll() is not None or "listening on 127.0.0.1" not in output:
            print(output[-850:], flush=True)
        require(editor.poll() is None, "Editor exited before bridge test")
        subprocess.run(["node", ROOT/"tools/check_mcp.cjs"], cwd=GAME,
                       env=env, check=True, timeout=20)
        require(editor.wait(timeout=50) == 0, "Editor exit failed")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN") or shutil.which("godot")
                        or Path.home()/"Desktop/Godot_v4.8-stable_win64.exe")
    parser.add_argument("--mcp", action="store_true", help="Also test the local MCP bridge")
    parser.add_argument("--a02", action="store_true", help="Also test the A02 style comparison")
    args = parser.parse_args()
    validate(json.loads((ROOT/"assets/catalog.json").read_text("utf8")))
    with tempfile.TemporaryDirectory(prefix="lowborn-a01-") as directory:
        tmp = Path(directory)
        exe = Path(shutil.copy2(args.godot, tmp))
        (tmp/"_sc_").touch()
        env = dict(os.environ, APPDATA=directory, LOCALAPPDATA=directory,
                   GODOT_MCP_TOKEN_PATH=str(tmp/"a01-token"))
        checks = [["--import"], ["--script", "res://tests/a01.gd"]]
        if args.a02:
            checks.append(["--script", "res://tests/a02.gd"])
        for cmd in checks:
            result = subprocess.run([exe, "--headless", "--path", GAME, *cmd], cwd=GAME,
                env=env, capture_output=True, timeout=90, text=True, encoding="utf8", errors="replace")
            output = result.stdout + result.stderr
            for line in output.splitlines():
                if any(s in line for s in ("ERROR", "WARNING", "Fehler ", "Godot Engine v")):
                    print(line, flush=True)
            require(result.returncode == 0 and "ERROR:" not in output, str(cmd))
            if "--script" in cmd:
                phase = Path(cmd[1]).stem.upper()
                require(f"{phase} Fehler 0" in output, "Test did not finish")
        if args.mcp:
            check_mcp(exe, env, tmp)
    print("A01 OK")


if __name__ == "__main__":
    main()
