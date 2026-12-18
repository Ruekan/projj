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


def market_gallery(out: Path) -> None:
    from review_a05 import uri
    views = {"Start": "Am Brunnen", "Brot": "Brotstand", "Stroh": "Strohlager",
             "Tor": "Vor der Schmiede", "Verkauf": "Am Tresen", "Esse": "Beim Schmied",
             "Schliff": "Schleifstein", "Kohle": "Kohlen und Werkzeug", "Hof": "Lieferhof",
             "Eisen": "Im Blickfeld", "Warnung": "Fremdes Eisen", "Last": "Erkannt",
             "Abend": "Abendlicht", "Gasse": "Hintereingang", "Nacht": "Nach Feierabend",
             "Hilfe": "Tasten und Inventar"}
    html = """<!doctype html><html lang="de"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>LOWBORN · Markttag</title><style>
* { box-sizing:border-box } body { background:#15141f;color:#fceacb;margin:4%;font:16px system-ui }
header, main { margin:auto;max-width:1800px } small { color:#9fd7c9;letter-spacing:.18em }
h1 { margin:.2em 0;font:clamp(34px,4vw,70px) Georgia } p { color:#cec3bd;line-height:1.55 }
main { display:grid;gap:24px;grid-template-columns:repeat(auto-fit,minmax(min(520px,100%),1fr)) }
figure { margin:0;cursor:zoom-in } img { display:block;width:100%;border:1px solid #8e6d50 }
figcaption { padding:.6em 0 } b { color:#edb766;padding-right:1em }
figure:focus,figure:hover { color:#edb766;outline:1px solid #edb766;outline-offset:6px }
dialog { background:#181824;color:#fdeacc;border:1px solid #edb766;padding:10px;cursor:zoom-out }
dialog img { width:auto;max-width:86vw;max-height:80vh } dialog::backdrop { background:#07060deb }
</style><header><small>LOWBORN &nbsp; / &nbsp; MARKTTAG</small><h1>Schiefer &amp; Glut</h1>
<p>16 Aufnahmen aus Godot. Die Bilder zeigen ausgewählte Spielsituationen.
<br>Bild anklicken zum Vergrößern. Mit den Pfeiltasten blättern und mit Esc schließen.</p></header>
<main>"""
    for i, (name, title) in enumerate(views.items(), 1):
        src = uri((out / f"Markttag-{name}.png").read_bytes())
        html += (f'<figure tabindex="0" role="button"><img src="{src}" alt="{title}">'
                 f'<figcaption><b>{i:02}</b>{title}</figcaption></figure>')
    html += """</main><dialog aria-label="Bildansicht"></dialog><script>
const items=[...document.querySelectorAll('figure')],panel=document.querySelector('dialog')
let current=0
function show(i){
  current=(i+items.length)%items.length
  panel.replaceChildren(...Array.from(items[current].children,c=>c.cloneNode(true)))
  if(!panel.open)panel.showModal()
}
items.forEach((f,i)=>{
  f.onclick=()=>show(i)
  f.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();show(i)}}
})
panel.onclick=()=>panel.close()
panel.onkeydown=e=>{
  if(e.key==='ArrowRight')show(current+1)
  if(e.key==='ArrowLeft')show(current-1)
}
</script></html>"""
    (out / "LOWBORN_Markttag.html").write_text(html, "utf8")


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
        play = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                     "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                     "--fixed-fps", "30", "--script", TOOLS / "capture_play.gd",
                     "--", out], game, env, render=True)
        if "VISUAL Markttag OK 16" not in play:
            raise RuntimeError("Visual Markttag incomplete: " + play[-800:])
        market_gallery(out)
        saves = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                      "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                      "--fixed-fps", "30", "--script", TOOLS / "capture_p03.gd",
                      "--", out], game, env, render=True)
        if "VISUAL P03 OK 8" not in saves:
            raise RuntimeError("Visual P03 incomplete: " + saves[-800:])
        print("VISUAL P03 OK 8", flush=True)
        town = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                     "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                     "--fixed-fps", "30", "--script", TOOLS / "capture_p04.gd",
                     "--", out], game, env, render=True)
        if "VISUAL P04 0 / " not in town or "Bilder 18" not in town or "118 Bereiche 258 Schwellen" not in town:
            raise RuntimeError("Visual P04 incomplete: " + town[-800:])
        world = _run([exe, "--path", game, "--audio-driver", "Dummy", "--rendering-driver",
                      "opengl3_angle", "--position", "-32000,-32000", "--disable-vsync",
                      "--fixed-fps", "30", "--script", TOOLS / "capture_world.gd",
                      "--", out], game, env, render=True)
        if "VISUAL Welt 0 / " not in world or "Bilder 12" not in world:
            raise RuntimeError("Visual Welt incomplete: " + world[-800:])
        for line in world.splitlines():
            if line.startswith("VISUAL Welt "):
                print(line, flush=True)
        for line in town.splitlines():
            if line.startswith(("VISUAL Stadt ", "VISUAL P04 ")):
                print(line, flush=True)
        for line in play.splitlines():
            if line.startswith("VISUAL Markttag "):
                print(line, flush=True)
        for line in study.splitlines():
            if line.startswith("VISUAL K02 "):
                print(line, flush=True)
