"""LOWBORN: test the installed Windows Godot MCP stack in a disposable copy."""
import argparse
from contextlib import ExitStack
import json
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time

TOOLS = Path(__file__).resolve().parent
GAME = TOOLS.parent / "lowborn"
SERVER = "godot-mcp-toolkit"


class Blocked(Exception):
    """External prerequisite missing."""


def local_server():
    config = GAME / ".mcp.json"
    if not config.is_file():
        raise Blocked("lowborn/.mcp.json fehlt, siehe docs/ENVIRONMENT.md")
    server = json.loads(config.read_text("utf-8-sig"))["mcpServers"][SERVER]
    env = server["env"]
    if env.get("GODOT_MCP_READ_ONLY") == "1" or os.getenv("GODOT_MCP_READ_ONLY") == "1":
        raise Blocked("GODOT_MCP_READ_ONLY=1")
    if (Path(env["GODOT_MCP_PROJECT_PATH"]).resolve() != GAME
            or env["GODOT_MCP_CONFIG_VERSION"] != "1"
            or server["command"] != "node" or len(server["args"]) != 1):
        raise ValueError("Projektpfad oder Konfigurationsversion in lowborn/.mcp.json")
    bridge = Path(server["args"][0])
    if not bridge.is_absolute() or not bridge.is_file():
        raise Blocked("lokale MCP-Installation fehlt, siehe docs/ENVIRONMENT.md")
    package = json.loads((bridge.parent.parent / "package.json").read_text("utf8"))
    if package["name"] != "@npgamedev/godot-mcp-server" or bridge.name != "index.js":
        raise ValueError("unerwartete MCP-Brücke")
    print(f"MCP {package['name']} {package['version']} ({bridge})", flush=True)
    return bridge


def ports():
    with ExitStack() as stack:
        sockets = [stack.enter_context(socket.socket()) for _ in range(5)]
        for sock in sockets:
            sock.bind(("127.0.0.1", 0))
        return [sock.getsockname()[1] for sock in sockets]


def run_probe(tmp, godot, bridge):
    game = tmp / "lowborn"
    shutil.copytree(GAME, game, ignore=shutil.ignore_patterns(
        ".godot", ".mcp.json", "export_credentials.cfg", "*.log", "build"))
    # Reuse the same repository-relative client as a regular LOWBORN session.
    (tmp / "tools").mkdir()
    for name in ("godot_mcp.cjs", "mcp_probe.cjs"):
        shutil.copy2(TOOLS / name, tmp / "tools")
    project = game / "project.godot"
    settings = project.read_text("utf8")
    if 'config/name="Lowborn"' not in settings:
        raise ValueError("unerwarteter Projektname")
    project.write_text(settings.replace('config/name="Lowborn"', f'config/name="Lowborn-{tmp.name}"'), "utf8")
    config = {"command": "node", "args": [str(bridge)],
              "env": {"GODOT_MCP_CONFIG_VERSION": "1", "GODOT_MCP_PROJECT_PATH": str(game)}}
    (game / ".mcp.json").write_text(json.dumps({"mcpServers": {SERVER: config}}), "utf8")

    exe = Path(shutil.copy2(godot, tmp))
    (tmp / "_sc_").touch()
    env = dict(os.environ, APPDATA=str(tmp), LOCALAPPDATA=str(tmp), GODOT_MCP_PROJECT_PATH=str(game))
    # The plugin creates a fresh token inside the private Godot user directory.
    env.pop("GODOT_MCP_TOKEN_PATH", None)
    editor_port, runtime, lsp, dap, debug = ports()
    env.update(GODOT_MCP_EDITOR_PORT=str(editor_port), GODOT_MCP_RUNTIME_PORT=str(runtime),
               GODOT_MCP_LSP_PORT=str(lsp))
    version = subprocess.check_output([exe, "--version"], env=env, timeout=10,
                                      stderr=subprocess.STDOUT, text=True).strip()
    if not version.startswith("4.8."):
        raise Blocked("Godot 4.8 erforderlich")
    print(f"MCP Godot {version} ({godot})", flush=True)
    result = subprocess.run([exe, "--headless", "--path", game, "--import"], cwd=game,
                            env=env, capture_output=True, timeout=60)
    if result.returncode or b"ERROR:" in result.stdout + result.stderr:
        raise ValueError("Godot-Import der Testkopie fehlgeschlagen")

    log = tmp / "editor.log"
    cmd = [exe, "--editor", "--path", game, "--max-fps", "30", "--log-file", log,
           "--lsp-port", str(lsp), "--dap-port", str(dap), "--debug-server",
           f"tcp://127.0.0.1:{debug}", "res://scenes/a01.tscn"]
    with subprocess.Popen(cmd, cwd=game, env=env, stdout=subprocess.DEVNULL,
                          stderr=subprocess.STDOUT) as editor:
        try:
            deadline = time.monotonic() + 45
            while time.monotonic() < deadline:
                if editor.poll() is not None:
                    raise Blocked("Godot-Grafikeditor beendet")
                output = log.read_text("utf8", errors="replace") if log.exists() else ""
                if (f"listening on 127.0.0.1:{editor_port}" in output
                        and "[MCPRegistry] registered" in output):
                    time.sleep(1)
                    break
                time.sleep(.2)
            else:
                raise Blocked("Grafikeditor oder Plugin nach 45 s nicht bereit")
            plugin = re.search(r"Godot MCP Toolkit v([\d.]+)", output)
            if not plugin:
                raise ValueError("Toolkit-Version fehlt im Editorprotokoll")
            print("MCP Toolkit", plugin[1], flush=True)
            env["LOWBORN_EDITOR_PID"] = str(editor.pid)
            result = subprocess.run(["node", tmp / "tools/mcp_probe.cjs"], cwd=game,
                                    env=env, timeout=65, stderr=subprocess.PIPE)
            output = log.read_text("utf8", errors="replace")
            tested = re.search(r"latest tested version is ([\d.]+)", output)
            if tested:
                print("WARNUNG MCP Toolkit getestet bis Godot", tested[1].rstrip("."))
            if b"[bridge] ERROR:" in result.stderr:
                raise ValueError("MCP-Brücke meldet Kompatibilitätsfehler")
            if b"WARNING: version mismatch" in result.stderr:
                print("WARNUNG MCP Versionsabweichung zwischen Toolkit und Server")
            return result.returncode if result.returncode in (0, 2) else 1
        except subprocess.TimeoutExpired:
            # A hung client cannot send game_stop. Target only our own editor tree.
            if editor.poll() is None:
                subprocess.run(["taskkill.exe", "/T", "/F", "/PID", str(editor.pid)],
                               capture_output=True, timeout=5)
            raise
        finally:
            if editor.poll() is None:
                editor.terminate()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN") or shutil.which("godot")
                        or Path.home() / "Desktop/Godot_v4.8-stable_win64.exe")
    args = parser.parse_args()
    try:
        if os.name != "nt":
            raise Blocked("Windows erforderlich")
        if not (GAME / "addons/godot_mcp_toolkit/plugin.cfg").is_file():
            raise Blocked("Godot MCP Toolkit fehlt im Projekt")
        if not shutil.which("node"):
            raise Blocked("Node.js fehlt")
        godot = Path(args.godot).resolve()
        if not godot.is_file():
            raise Blocked("Godot fehlt, --godot mit EXE-Pfad angeben")
        bridge = local_server()
        with tempfile.TemporaryDirectory(prefix="lowborn-mcp-") as directory:
            return run_probe(Path(directory).resolve(), godot, bridge)
    except (Blocked, PermissionError, FileNotFoundError, subprocess.TimeoutExpired) as exc:
        print("BLOCKIERT MCP", str(exc) if isinstance(exc, Blocked) else type(exc).__name__)
        return 2
    except (OSError, KeyError, TypeError, IndexError, ValueError, subprocess.CalledProcessError) as exc:
        print("FEHLER MCP", str(exc) if type(exc) is ValueError else type(exc).__name__)
        return 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
