"""Capture Godot comparisons and galleries in an imported, isolated project."""
from pathlib import Path
import json
import shutil
import subprocess
import tempfile

TOOLS = Path(__file__).resolve().parent
ART = TOOLS.parent / "art"
LOOPS = (("A01", "LOWBORN_A01", 25, 105),
         ("A02", "LOWBORN_A02_Schieferlicht", 20, 90))

# Windows ships a GIF decoder. Keep the 4x images unscaled for Godot and
# index them by the first native tick of each GIF frame (long initial hold).
DECODE = r"""
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$gif = [Drawing.Image]::FromFile($env:QA_GIF)
try {
    $time = [Drawing.Imaging.FrameDimension]::Time
    $delays = $gif.GetPropertyItem(0x5100).Value
    $tick = 0
    for ($i = 0; $i -lt $gif.GetFrameCount($time); $i++) {
        $duration = [BitConverter]::ToInt32($delays, 4 * $i) * [int]$env:QA_FPS
        if ($duration -le 0 -or $duration % 100) { throw "Invalid GIF timing at $i" }
        $null = $gif.SelectActiveFrame($time, $i)
        $gif.Save("$env:QA_PREFIX$tick.png", [Drawing.Imaging.ImageFormat]::Png)
        $tick += [int]($duration / 100)
    }
    if ($tick -ne [int]$env:QA_COUNT) { throw "Invalid GIF length: $tick" }
} finally { $gif.Dispose() }
"""


def _run(args, game, env, render=False):
    startup = None
    if hasattr(subprocess, "STARTUPINFO"):
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = subprocess.SW_HIDE
    try:
        result = subprocess.run(args, cwd=game, env=env, capture_output=True,
                                text=True, encoding="utf8", errors="replace", timeout=60,
                                startupinfo=startup, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError(f"Visual timeout: {Path(args[0]).name}") from exc
    output = result.stdout + result.stderr
    if render and "Using Device:" not in output and any(s in output.lower() for s in (
            "display server", "display driver", "opengl", "d3d11")):
        raise FileNotFoundError("Godot OpenGL ANGLE unavailable: " + output[-500:])
    if result.returncode or "ERROR:" in output:
        raise RuntimeError(f"Visual {Path(args[0]).name} ({result.returncode}): {output[-1200:]}")
    return output


def k02_gallery(out: Path) -> None:
    from review_a05 import uri
    names = [s + suffix for s in "ABCD" for suffix in ("", "-Nacht", "-Werkstatt")]
    names.extend(("HUD", "Brunnen", "Gasse", "Hof", "Laden", "Lager"))
    names.extend("D-" + view for view in ("Abend", "HUD", "Brunnen", "Tor", "Laden", "Feuer",
                                         "Lager", "Hof", "Gasse"))
    names.extend(("Wald", "Transport", "Lagerprobe", "Ranzen"))
    names.extend(prefix + str(i) for prefix in ("Anprobe", "Zyklus") for i in range(5))
    periods = json.loads((out / "K02-Zeiten.json").read_text("utf8"))
    if len(periods) != 5 or not all(0.1 < period < 3 for period in periods):
        raise RuntimeError("Visual K02 invalid motion timing")
    shots = {name: uri((out / f"K02-{name}.png").read_bytes()) for name in names}
    page = (TOOLS / "review_k02.html").read_text("utf8")
    page = page.replace("@PERIODS@", json.dumps(periods))
    (out / "LOWBORN_K02.html").write_text(page.replace("@IMAGES@", json.dumps(shots)), "utf8")


def run(exe: Path, game: Path, env: dict, out: Path) -> None:
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    for name in ("contact.png", "A01-diff.png", "A02-diff.png"):
        (out / name).unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="lowborn-visual-") as work:
        tmp = Path(work)
        for phase, name, fps, count in LOOPS:
            reference = ART / phase.lower() / name
            for ext in (".png", ".gif"):
                if not reference.with_suffix(ext).is_file():
                    raise RuntimeError(f"Missing visual reference: {reference.name}{ext}")
            shutil.copyfile(reference.with_suffix(".png"), tmp / f"{phase}-still.png")
            _run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", DECODE],
                 game, dict(env, QA_GIF=str(reference.with_suffix(".gif")), QA_FPS=str(fps),
                            QA_PREFIX=str(tmp / f"{phase}-ref-"), QA_COUNT=str(count)))
            scene = [f"res://scenes/{phase.lower()}.tscn"]
            _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                  "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                  "--fixed-fps", str(fps), "--write-movie", tmp / f"{phase}.png",
                  "--quit-after", str(count), *scene], game, env, render=True)
        output = _run([exe, "--headless", "--path", game, "--script", TOOLS / "q00_visual.gd",
                       "--", tmp, out], game, env)
        if "VISUAL OK" not in output or not (out / "contact.png").is_file():
            raise RuntimeError("Visual check incomplete: " + output[-800:])
        for line in output.splitlines():
            if line.startswith("VISUAL "):
                print(line, flush=True)
        shots = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                      "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                      "--fixed-fps", "30", "--script", "res://tests/capture_a03.gd",
                      "--", out], game, env, render=True)
        if "VISUAL A03 OK" not in shots or not (out / "A03.png").is_file():
            raise RuntimeError("Visual A03 incomplete: " + shots[-800:])
        print("VISUAL A03 OK", flush=True)
        gallery = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                        "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                        "--fixed-fps", "30", "--script", TOOLS / "capture_a04.gd",
                        "--", out], game, env, render=True)
        if "VISUAL A04 OK" not in gallery or not (out / "A04.png").is_file():
            raise RuntimeError("Visual A04 incomplete: " + gallery[-800:])
        print("VISUAL A04 OK", flush=True)
        import review_a05
        review_a05.build(out)
        day = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                    "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                    "--fixed-fps", "30", "--script", TOOLS / "capture_day.gd",
                    "--", out], game, env, render=True)
        if "VISUAL P02 OK 10" not in day or not (out / "P02-Markt.png").is_file():
            raise RuntimeError("Visual P02 incomplete: " + day[-800:])
        print("VISUAL P02 OK", flush=True)
        study = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                      "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                      "--fixed-fps", "30", "--script", TOOLS / "capture_k02.gd",
                      "--", out], game, env, render=True)
        if "VISUAL K02 OK 27" not in study:
            raise RuntimeError("Visual K02 incomplete: " + study[-800:])
        fitting = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                        "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                        "--fixed-fps", "30", "--script", TOOLS / "capture_fitting.gd",
                        "--", out], game, env, render=True)
        if "VISUAL ANPROBE OK 9 ZYKLEN 5" not in fitting:
            raise RuntimeError("Visual Anprobe incomplete: " + fitting[-800:])
        print("VISUAL ANPROBE OK 9 ZYKLEN 5", flush=True)
        k02_gallery(out)
        for line in study.splitlines():
            if line.startswith("VISUAL K02 "):
                print(line, flush=True)
