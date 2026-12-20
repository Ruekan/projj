"""Git checks run on an index or commit snapshot, never unstaged files."""
from pathlib import Path, PurePosixPath
import json
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
SECRET = re.compile(rb"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----|"
                    rb"(?:gh[pousr]_|github_pat_|sk-(?:proj-)?)[\w-]{25,}|AKIA[A-Z0-9]{16}|"
                    rb"https?://[^/\s:]+:[^/\s@]+@|"
                    rb"""(?im:(?:^|[{,;])\s*["']?(?:api[_-]?key|password|access[_-]?token|client_secret|auth_token)["']?\s*[:=]\s*["']?[A-Za-z0-9_+./=-]{12,}["']?\s*(?=$|[,;}]))""")
BAD = re.compile(r"(^|/)(?:\.env(?:\..*)?|\.mcp\.json|\.godot|\.import|\.cache|local-backup|"
                 r"node_modules|__pycache__|\.venv|build|dist|test-results|screenshots|"
                 r"credentials[^/]*\.json|secrets[^/]*\.json|id_(rsa|ed25519)|export_credentials\.cfg|"
                 r"desktop\.ini|thumbs\.db|\.ds_store|\.codex/(?:config\.toml|hooks\.json))(/|$)|"
                 r"\.(?:log|pyc|pem|pfx|key|bak|tmp|exe|p12|token|keystore|jks)$|\.local(?:\.|$)|"
                 r"godot_mcp_toolkit/icon\.svg(?:\.import)?$",re.I)


def git(*args, cwd=None, timeout=30):
    r = subprocess.run(["git",*args],cwd=cwd or ROOT,capture_output=True,timeout=timeout)
    if r.returncode:
        raise RuntimeError(f"git {args[0]}: {r.stderr.decode('utf8','replace')[:240]}")
    return r.stdout


def paths(raw):
    return [s.decode("utf8") for s in raw.split(b'\0') if s]


def changed():
    return set(paths(git('diff','--name-only','-z')) +
               paths(git('diff','--cached','--name-only','-z')) +
               paths(git('ls-files','--others','--exclude-standard','-z')))


def scan(name,data):
    if BAD.search(name) and not name.endswith(".env.example"):
        raise ValueError(f"Lokale/gesperrte Datei: {name}")
    if SECRET.search(data):
        raise ValueError(f"Mögliches Geheimnis: {name} (Wert unterdrückt)")
    if name.endswith('.json'):
        json.loads(data)


def workspace():
    # git ls-files respects nested Godot ignores. Archive snapshots have no .git.
    if (ROOT/'.git').exists():
        names = paths(git("ls-files","--cached","--others","--exclude-standard","-z"))
        for name in set(names):
            p = ROOT/name
            if p.is_file():
                if p.is_symlink() or not p.resolve().is_relative_to(ROOT):
                    raise ValueError(f"Externer Pfad {name}")
                scan(name,p.read_bytes())


def extract(tree,dest=None,seen=None):
    # git archive filters and LFS smudging would hide the actual bytes to be checked.
    entries = git('ls-tree','-rz',tree).split(b'\0')
    files = []
    for line in entries:
        if not line:
            continue
        meta,raw = line.split(b'\t',1)
        mode,kind,oid = meta.split()
        name = raw.decode('utf8')
        rel = PurePosixPath(name)
        if (mode not in (b'100644',b'100755') or kind!=b'blob' or rel.is_absolute()
                or '..' in rel.parts or '\\' in name or ':' in name
                or '.git' in name.lower().split('/') or (dest and not (dest/name).resolve().is_relative_to(dest))):
            raise ValueError(f"Ungültiger Git-Pfad/Modus: {name}")
        if seen is not None:
            if (name,oid) in seen:
                continue
            seen.add((name,oid))
        files.append((name,oid))
    if not files:
        return
    r = subprocess.run(['git','cat-file','--batch'],cwd=ROOT,input=b''.join(o+b'\n' for _,o in files),
                       capture_output=True,check=True,timeout=45)
    pos = 0
    for name,oid in files:
        end = r.stdout.index(b'\n',pos)
        got,kind,size = r.stdout[pos:end].split()
        if got!=oid or kind!=b'blob':
            raise ValueError(name)
        data = r.stdout[end+1:end+1+int(size)]
        pos = end+2+int(size)
        scan(name,data)
        if dest is None:
            continue
        p = dest/name
        p.parent.mkdir(parents=True,exist_ok=True)
        with p.open('xb') as f:
            f.write(data)


RULE_PATHS = ('lowborn/rules/', 'lowborn/tests/p00.gd')


def areas(names):
    result = {'quick'}
    for path in names:
        if path.startswith(("lowborn/rules/aschenfurt.", "tools/p21", "docs/P21",
                            "lowborn/rules/wochenplan.", "lowborn/rules/week_book.", "tools/p23", "docs/P23",
                            "data/p20/", "docs/P20", "tools/p20",
                            "data/k04/", "docs/K04", "assets/k04_plan", "tools/k04", "tools/codex/",
                            "docs/ROADMAP", "docs/DESIGN", "docs/QUALITY", "docs/ARCHITECTURE",
                            "docs/ART_DIRECTION", "docs/K0", "docs/P04", "AGENTS.md")):
            result.add("planning")
        if path.startswith(RULE_PATHS):
            result.add('rules')
        if path.startswith(('.githooks/', 'tools/test_quality', 'tools/git_qa', 'tools/validate')):
            result.add('selftest')
        if path.startswith(('art/','assets/','lowborn/assets/','lowborn/data/','lowborn/audio/',
                            'lowborn/project.godot','tools/assets_')):
            result.add('assets')
        if path.startswith(('lowborn/', 'tools/', 'data/p20/')) and not path.startswith('tools/codex/'):
            result.add('godot')
        if path.startswith(('lowborn/scenes/','lowborn/game/','lowborn/assets/','lowborn/project.godot',
                            'lowborn/data/','lowborn/audio/','art/a0','tools/visual','tools/q00_visual',
                            'tools/p23_qa', 'tools/p23_probe', 'tools/city_', 'tools/capture_',
                            'tools/check_a05', 'tools/review_a05', 'tools/review_k02')):
            result.add('visual')
        if path.startswith(('lowborn/addons/', 'tools/mcp_', 'tools/godot_mcp', 'tools/check_mcp')):
            result.add('mcp')
    return result


def snapshot(tree,checks):
    print("Git-Prüfung",tree[:12],",".join(sorted(checks)),flush=True)
    with tempfile.TemporaryDirectory(prefix='lowborn-index-') as tmp:
        folder = Path(tmp).resolve()
        extract(tree,folder)
        env = {k:v for k,v in os.environ.items() if not k.startswith('GIT_')}
        # Rebuild a non-secret local bridge descriptor for this exact temporary checkout.
        cfg = ROOT/'lowborn/.mcp.json'
        if 'mcp' in checks and cfg.is_file():
            key = "godot-mcp-toolkit"
            original = json.loads(cfg.read_text("utf-8-sig"))["mcpServers"][key]
            local = folder/'lowborn'
            options = {"GODOT_MCP_PROJECT_PATH":str(local),"GODOT_MCP_CONFIG_VERSION":"1"}
            if original["env"].get("GODOT_MCP_READ_ONLY") == "1":
                options["GODOT_MCP_READ_ONLY"] = "1"
            server = {"command":"node","args":[original["args"][0]],"env":options}
            (local/'.mcp.json').write_text(json.dumps({"mcpServers":{key:server}}),encoding="utf8")
        subprocess.run([sys.executable,'tools/validate.py',*['--'+c for c in sorted(checks)]],
                       env=env,cwd=folder,check=True,timeout=420)


def reviewed(sha,checks):
    """Reuse a successful immutable push snapshot for this environment for one workday."""
    cache = ROOT/"local-backup/qa/pre-push.json"
    cfg = ROOT/"lowborn/.mcp.json"
    stamp = [sys.version,os.getenv("GODOT_BIN"),os.getenv("GODOT_MCP_READ_ONLY")]
    for path in (cfg,Path(__file__),ROOT/"tools/validate.py"):
        stamp.append(hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None)
    if cache.is_file() and 0 <= time.time()-cache.stat().st_mtime < 8*3600:
        try:
            last = json.loads(cache.read_text("utf8"))
            if last["commit"]==sha and last["env"]==stamp and checks<=set(last["passed"]):
                print("Prüfstand wiederverwendet",sha[:12])
                return
        except (ValueError,TypeError,KeyError):
            pass
    snapshot(sha,checks)
    cache.parent.mkdir(parents=True,exist_ok=True)
    cache.write_text(json.dumps(dict(commit=sha,env=stamp,passed=sorted(checks))),encoding="utf8")


def pre_push(lines):
    seen = set()
    for line in lines:
        _,sha,_,old = line.split()
        if not int(sha,16):
            raise ValueError("Löschen von Remote-Refs ist nicht Teil dieses Ablaufs")
        if not int(old,16):
            checks = {"quick","assets","rules","godot","visual","mcp","selftest","planning"}
            revisions = [sha]
        else:
            git("merge-base","--is-ancestor",old,sha)
            checks = areas(paths(git("diff","--name-only","-z",old,sha)))
            revisions = [old+'..'+sha]
        # Earlier commits can expose secrets even if the final tree is clean.
        for commit in git("rev-list",*revisions).decode().splitlines():
            if commit != sha:
                extract(commit,seen=seen)
        reviewed(sha,checks)


if __name__=="__main__":
    try:
        if sys.argv[1:] == ["pre-commit"]:
            checks = {"quick"}
            staged = paths(git("diff","--cached","--name-only","--no-renames","-z"))
            if any(path.startswith(("data/k04/","docs/K04","data/p20/","docs/P20")) for path in staged):
                checks.add("planning")
            if any(path.startswith(RULE_PATHS) for path in staged):
                checks.add("rules")
            snapshot(git("write-tree").decode().strip(),checks)
        elif sys.argv[1:] == ["pre-push"]:
            pre_push(sys.stdin)
        else:
            raise ValueError("pre-commit | pre-push")
    except Exception as exc:
        print("Git-Prüfung fehlgeschlagen:",str(exc)[:300],file=sys.stderr)
        sys.exit(1)
