"""Run an optional GUT comparison on a clean local checkout, never in the game."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import time

from validate import isolated

COMMIT = "aeb5d4f3f7f0a6c9b5e178876d6c99b791fda605"
TEST = """extends GutTest

const Site := preload("res://rules/site.gd")
const Validator := preload("res://rules/validator.gd")

func test_smithy() -> void:
    var site := load("res://rules/sites/smithy.tres") as Site
    assert_eq(Validator.check(site).size(), 0)

func test_duplicate_id() -> void:
    var site := (load("res://rules/sites/smithy.tres") as Site).duplicate_deep() as Site
    site.rooms[1].id = site.rooms[0].id
    assert_string_contains(" ".join(Validator.check(site)), "DUPLICATE_ID")
"""


def main():
    source = Path(sys.argv[1]).resolve(strict=True)
    def git(*args):
        return subprocess.check_output(["git", *args], cwd=source).decode().strip()
    if git("rev-parse", "HEAD") != COMMIT or git("status", "--porcelain", "--ignored", "--", "addons/gut"):
        raise ValueError("GUT v9.7.1 in einer sauberen Arbeitskopie erforderlich")
    binary = Path(os.environ.get("GODOT_BIN") or shutil.which("godot") or
                  Path.home()/"Desktop/Godot_v4.8-stable_win64.exe").resolve()
    with isolated(binary) as (exe, game, env):
        shutil.copytree(source/"addons/gut", game/"addons/gut")
        probe = game/"tests/test_gut_probe.gd"
        probe.write_text(TEST, encoding="utf8")
        cli = ["-s", "addons/gut/gut_cmdln.gd", "-gtest=res://tests/test_gut_probe.gd", "-gexit"]
        for label, args in [("import", ["--import"]), ("valid", cli), ("control", cli)]:
            if label == "control":
                probe.write_text(TEST.replace("size(), 0", "size(), 1"), encoding="utf8")
            start = time.monotonic()
            result = subprocess.run([exe, "--headless", "--path", game, *args], cwd=game, env=env,
                                    capture_output=True, timeout=100, text=True, encoding="utf8", errors="replace")
            log = result.stdout + result.stderr
            print(label, result.returncode, round(time.monotonic()-start, 2), "s", flush=True)
            print(log[-1500:], flush=True)
            if ("Godot Engine v4.8" not in log or "ERROR:" in log or
                    result.returncode != int(label == "control") or
                    (label != "import" and ("test_duplicate_id" not in log or "GUT version:  9.7.1" not in log)) or
                    (label == "valid" and "2/2 passed." not in log) or
                    (label == "control" and ("1/2 passed." not in log or "[0] expected to equal [1]" not in log))):
                raise RuntimeError(label)


if __name__ == "__main__":
    main()
