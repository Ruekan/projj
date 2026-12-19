"""Negative controls. No writes in the real checkout or remote."""
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import assets_qa as assets
import assets_a05
import git_qa
from check_a01 import ROOT


class Checks(unittest.TestCase):
    def test_project_skills(self):
        import validate
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)/"skills"
            shutil.copytree(ROOT/"tools/codex/skills",folder)
            validate.check_skills(folder)
            for role in validate.SKILLS:
                name = "lowborn-"+role
                path = folder/name/"SKILL.md"
                original = path.read_text("utf8")
                path.unlink()
                with self.assertRaisesRegex(RuntimeError,name):
                    validate.check_skills(folder)
                path.write_text(original.replace("name: "+name,"name: other"),encoding="utf8")
                with self.assertRaisesRegex(RuntimeError,name):
                    validate.check_skills(folder)
                path.write_text(original.split("\n---\n",1)[0]+"\n---\n  \n",encoding="utf8")
                with self.assertRaisesRegex(RuntimeError,name):
                    validate.check_skills(folder)
                path.write_text(original,encoding="utf8")
            validate.check_skills(folder)

    def test_k04_plan(self):
        import k04_plan
        city = k04_plan.build(k04_plan.load())
        self.assertEqual(k04_plan.validate(city), [])
        city["people"][0]["home"] = "B-999"
        self.assertTrue(any(x.startswith("ORT_FEHLT") for x in k04_plan.validate(city)))

    def test_k04_damage(self):
        import k04_plan
        import copy
        baseline=k04_plan.build(k04_plan.load())
        for code,damage in [
            ("BETT",lambda c:c["people"][1].update(bed=c["people"][0]["bed"])),
            ("BAUFELD",lambda c:c["buildings"][0]["footprint"].__setitem__(0,[-10,-10])),
            ("SCHICHTLÜCKE",lambda c:c["shifts"][0]["days"].pop()),
            ("WEG",lambda c:c["posts"][4]["route"].__setitem__(1,"93")),
            ("ZEIT",lambda c:c["people"][0]["plans"]["Werktag"][0].__setitem__(0,1)),
            ("LÄNGE",lambda c:c["edges"][0].update(m=1)),
            ("KAPAZITÄT",lambda c:c["buildings"][183].update(capacity=1)),
        ]:
            with self.subTest(code=code):
                city=copy.deepcopy(baseline)
                damage(city)
                self.assertTrue(any(x.startswith(code) for x in k04_plan.validate(city)),code)
        for path in ("tools/k04_space.py","docs/K04.md","tools/codex/agents/qa_reviewer.toml"):
            self.assertIn("planning",git_qa.areas([path]))
        road=(ROOT/"docs/K04-Roadmap.md").read_text("utf8")
        for old,new in (("| P29a | R07","| P98 | R07"),("V13 Eigentum","V77 Eigentum"),("T15 ab erster","T88 ab erster")):
            with self.assertRaises(ValueError):
                k04_plan.audit_matrix(road.replace(old,new))

    def test_p20_contract(self):
        import p20_contract as audit
        city = audit.load("../k04/city.json")
        for damage in [
            lambda c: c["houses"][0].update(to="B-001"),
            lambda c: c["houses"][2].update(second_to="B-051.back"),
            lambda c: c["houses"][24].update(second_to="B-121.front"),
            lambda c: c["roles"].reverse(),
            lambda c: c["gate_layers"]["east"].update(xz_m=[-47,23.5]),
            lambda c: c["station_candidates"].update({"05.market/bed":"B-001"}),
        ]:
            contract = audit.load("contract.json")
            damage(contract)
            with self.assertRaises(ValueError):
                audit.validate(contract,audit.load("legacy.json"),city)
        old = audit.load("legacy.json")
        old["points"].pop("05.market/05.front")
        with self.assertRaisesRegex(ValueError,"Schwelle"):
            audit.validate(audit.load("contract.json"),old,city)
        history = audit.load("history.json")
        history[1]["envelope"] = history[1]["envelope"][:-1]
        with self.assertRaisesRegex(ValueError,"Archivdatei"):
            audit.check_history(history)
        series = audit.load("baseline.json")
        series["runs"][3]["gates"].pop()
        with self.assertRaisesRegex(ValueError,"T01 Lauf"):
            audit.check_series(series)
        for path in ("tools/p20_replay.gd","data/p20/history.json"):
            self.assertTrue({"planning","godot"} <= git_qa.areas([path]))

    def test_p21_export(self):
        import p21_export
        plan = json.loads((ROOT/"data/k04/city.json").read_text("utf8"))
        plan["edges"][0]["b"] = "fehlend"
        with self.assertRaisesRegex(ValueError,r"edges\[0\].b"):
            p21_export.build(plan)
        self.assertIn("planning",git_qa.areas(["lowborn/rules/aschenfurt.tres"]))

    def test_a05(self):
        blank, road = [0]*16, [1]*16
        open_edge = blank[:3] + road[3:13] + blank[13:]
        with self.assertRaisesRegex(RuntimeError, "Nachbarmaske"):
            assets_a05.check_border(blank, open_edge, road, blank, True, "Nord")
        with self.assertRaisesRegex(RuntimeError, "Randmaterial"):
            assets_a05.check_border(blank, road, road, road, True, "West")
        with self.assertRaisesRegex(RuntimeError, "Ungeklärte"):
            assets_a05.provenance({"id":"audio","origin":"offen"}, {}, "LOWBORN")
        for path in ["lowborn/data/town/town_03.tres","lowborn/audio/audio_01.ogg.import"]:
            self.assertTrue({"visual","assets","godot"} <= git_qa.areas([path]))

    def test_bad_pixels(self):
        src = ROOT/"lowborn/assets/a02/schieferlicht_figuren.png"
        rows,_ = assets.png(src,(192,200),True)
        with tempfile.TemporaryDirectory() as d:
            bad = Path(d)/"bad.png"
            data = bytearray(src.read_bytes())
            data[60] ^= 1
            bad.write_bytes(data)
            with self.assertRaisesRegex(RuntimeError,"CRC"):
                assets.png(bad,(192,200))
        with self.assertRaises(RuntimeError):
            assets.png(src,(192,201))
        spec = dict(cell=[32,40],anchor=[16,36],ms=100,counts=[2,6,6,6,6])
        for row in rows[40:80]:
            row[32:64] = row[:32]
        with self.assertRaisesRegex(RuntimeError,"Doppelbild"):
            assets.animation(rows,spec,"probe")
        for row in rows[40:80]:
            row[32:64] = [bytes(4)]*32
        with self.assertRaisesRegex(RuntimeError,"Leeres Bild"):
            assets.animation(rows,spec,"probe")

    def test_progress(self):
        c = json.loads((ROOT/"assets/catalog.json").read_text("utf8"))
        record = {"terrain_01":{"status":"in_arbeit","issues":["Test"]}}
        stats = assets.report(c,record,output=False)["Gesamt"]
        self.assertEqual((stats["laufend"],stats["erstellt"],stats["fehlerhaft"]),(1,0,1))
        record["terrain_01"]["accepted"] = True
        with self.assertRaises(RuntimeError):
            assets.report(c,record,output=False)
        with self.assertRaises(RuntimeError):
            assets.report(c,{"a01_walk":{}},output=False)
        with self.assertRaises(RuntimeError):
            assets.report(c,{"terrain_01":{"status":"erstellt","export":"res://assets/a02/schieferlicht_hof.png"}},output=False)
        with tempfile.TemporaryDirectory() as tmp, patch.object(assets, "ROOT", Path(tmp).resolve()):
            source = assets.ROOT/"art/example.openpixel"
            target = assets.ROOT/"lowborn/example.png"
            source.parent.mkdir()
            target.parent.mkdir()
            shutil.copyfile(ROOT/"art/a01/bread.openpixel",source)
            shutil.copyfile(ROOT/"lowborn/assets/a01/bread.png",target)
            item = dict(status="erstellt",export="res://example.png",source="art/example.openpixel",
                        size=[16,16],technical=True,visual=True,accepted=True)
            stats = assets.report(c,{"terrain_01":item},check_pixels=True,output=False)["Gesamt"]
            self.assertEqual((stats["erstellt"],stats["abgenommen"],stats["fehlend"]),(1,1,1119))
            with self.assertRaises(RuntimeError):
                assets.report(c,{"terrain_01~1":item},output=False)

    def test_selection_and_filters(self):
        self.assertEqual(git_qa.areas(["docs/STATE.md"]),{"quick"})
        for path in ["lowborn/rules/sites/smithy.tres", "lowborn/rules/validator.gd", "lowborn/tests/p00.gd"]:
            self.assertTrue({"rules", "godot"} <= git_qa.areas([path]))
        self.assertTrue({"visual","assets","godot"} <= git_qa.areas(["lowborn/assets/example.png"]))
        for path in ["lowborn/.mcp.json","lowborn/.godot/x","local-backup/test.json",".env"]:
            with self.assertRaises(ValueError):
                git_qa.scan(path,b"{}")
        with self.assertRaises(RuntimeError):
            json.loads('{"a":1,"a":2}',object_pairs_hook=assets.unique)

    def test_hooks(self):
        with tempfile.TemporaryDirectory(prefix="lowborn-test-git-") as tmp:
            d = Path(tmp)/"work"
            d.mkdir()
            remote = Path(tmp)/"remote.git"
            def git(*args,fail=None):
                proc = subprocess.run(["git",*args],cwd=d,capture_output=True,timeout=40)
                logs = (proc.stdout+proc.stderr).decode("utf8","replace")
                if fail:
                    self.assertNotEqual(proc.returncode,0,logs[-400:])
                    self.assertIn(fail,logs)
                else:
                    self.assertEqual(proc.returncode,0,logs[-600:])
                return proc.stdout.strip()
            git("init","-q","-b","main")
            git("init","-q","--bare",str(remote))
            git("config","user.name","QA")
            git("config","user.email","qa@example.invalid")
            git("config","core.hooksPath",".githooks")
            for sub in ("tools","assets",".githooks","art/a01","art/a04","lowborn/assets","lowborn/data","lowborn/audio","lowborn/rules"):
                shutil.copytree(ROOT/sub,d/sub,ignore=shutil.ignore_patterns("__pycache__"))
            (d/"lowborn/tests").mkdir()
            shutil.copyfile(ROOT/"lowborn/tests/p00.gd", d/"lowborn/tests/p00.gd")
            (d/"lowborn/project.godot").write_text('config_version=5\n[application]\nconfig/name="P00"\n', encoding="utf8")
            git("add","--","tools","assets/catalog.json","assets/production.json",".githooks",
                "art/a01","art/a04","lowborn/assets","lowborn/data","lowborn/audio")
            git("update-index","--chmod=+x",".githooks/pre-commit",".githooks/pre-push")
            probe = d/"probe.json"
            def stage(data):
                probe.write_text(data,encoding="utf8")
                git("add","--","probe.json")
            stage("{")
            probe.write_text("{}",encoding="utf8")
            git("commit","-qm","invalid",fail="Git-")
            stage(json.dumps({"api_key":"dummy" * 7}))
            git("commit","-qm","credential",fail="Geheimnis")
            stage("{}")
            probe.write_text("{",encoding="utf8")
            git("commit","-qm","valid snapshot")
            self.assertEqual(git("show","HEAD:probe.json"),b"{}")
            # A local repair must not hide an invalid staged rule.
            site = d/"lowborn/rules/sites/smithy.tres"
            original = site.read_text("utf8")
            site.write_text(original.replace('b = "05.eg.lager"', 'b = "missing"'), encoding="utf8")
            git("add", "--", "lowborn/rules", "lowborn/tests/p00.gd", "lowborn/project.godot")
            site.write_text(original, encoding="utf8")
            git("commit", "-qm", "broken rules", fail="MISSING_ROOM")
            git("add", "--", "lowborn/rules/sites/smithy.tres")
            git("commit", "-qm", "valid rules")
            # Establish a local receiver at the first commit, then exercise the actual push hook.
            git("--git-dir="+str(remote),"fetch","-q",str(d),"main:refs/heads/main")
            probe.write_text("{}",encoding="utf8")
            (d/"readme.md").write_text("ok",encoding="utf8")
            git("add","--","readme.md")
            git("commit","-qm","docs")
            git("push","-q",str(remote),"main")
            before = git("rev-parse","HEAD")
            # Build a deliberately bad commit via plumbing in this disposable repo only.
            stage("{")
            bad = git("commit-tree",git("write-tree").decode(),"-p","HEAD","-m","bad").decode()
            git("push",str(remote),bad+":refs/heads/main",fail="Git-")
            self.assertEqual(git("--git-dir="+str(remote),"rev-parse","main"),before)


if __name__=="__main__":
    unittest.main()
