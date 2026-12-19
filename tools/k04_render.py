"""Optionale Druckausgabe des Datenplans mit lokalem Chromium, ohne Nutzerprofil."""
import argparse
import json
from hashlib import sha256
from pathlib import Path
import tempfile
import subprocess
from k04_map import BOX
from k04_plan import ROOT

def render(exe):
    docs=ROOT/"docs"
    qa=ROOT/"local-backup/qa"
    qa.mkdir(exist_ok=True,parents=True)
    source=(docs/"K04-Stadtplan.svg").read_text("utf8")
    page=(docs/"K04-Stadtplan.html").read_text("utf8")
    with tempfile.TemporaryDirectory(prefix="lowborn-atlas-") as tmp:
        folder=Path(tmp)
        def run(body,*args):
            target=folder/"plan.html"
            target.write_text(body,encoding="utf8")
            cmd=[exe,"--headless=new","--disable-gpu","--no-first-run","--disable-background-networking",
                 "--user-data-dir="+str(folder/"profil"),"--hide-scrollbars",*args,target.as_uri()]
            return subprocess.run(cmd,check=True,capture_output=True,timeout=30).stdout
        test="""<script>
        const check=(v)=>{if(!v)throw Error('Karte')}
        check(document.querySelectorAll('[data-zone]').length===data.buildings.length)
        $('keep').click();check(map.viewBox.baseVal.width===280)
        $('all').click();$('home').click();check(info.textContent.includes('Schiefen Dach'))
        const q=$('search');q.value='Alrik';q.dispatchEvent(new Event('input'))
        info.querySelector('button').click();check(info.textContent.includes('Königskemenate'))
        info.querySelector('details button').click();check($('spur').childNodes.length===4)
        const c=document.querySelectorAll('#bar input')
        for(const [i,k] of Object.keys(layers).entries()){
         c[i].click();check($(k).style.display==='none');c[i].click();check($(k).style.display==='')
        }
        document.body.textContent='K04_BROWSER_OK'
        </script>"""
        dom=run(page.replace("</html>",test+"</html>"),"--dump-dom")
        if dom.partition(b"<body>")[2].partition(b"</body>")[0].strip()!=b"K04_BROWSER_OK":
            raise RuntimeError("Browserprobe fehlgeschlagen")
        print("Browserprobe OK")
        for name,box,w,h in [("Stadtplan",BOX,1580,1070),("Burg","319 -23 280 210",1040,780),
                             ("Start","-5 245 216 144",1080,720)]:
            out=(qa if name=="Start" else docs)/("K04-"+name+".png")
            body='<!doctype html><meta charset="utf-8"><style>body{margin:0}svg{display:block;width:100vw;height:100vh}</style>'+source.replace(BOX,box)
            run(body,"--window-size="+str(w)+","+str(h),"--screenshot="+str(out))
            print(name,out.stat().st_size)
    hashes={p:sha256((docs/p).read_bytes() if p.endswith("png") else
                    (docs/p).read_text("utf8").encode()).hexdigest()
            for p in ("K04-Stadtplan.svg","K04-Stadtplan.png","K04-Burg.png")}
    (ROOT/"data/k04/preview.json").write_text(json.dumps(hashes,indent=2)+"\n","utf8")

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("chromium",type=Path)
    render(parser.parse_args().chromium)
