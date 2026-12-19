"""Reproduzierbarer, rein räumlicher K04-Export ohne Tagespläne oder Spielstände."""
import argparse
import json
from pathlib import Path
import k04_plan

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "lowborn/rules/aschenfurt.tres"


def build(city):
    for i,edge in enumerate(city["edges"]):
        for end in ("a","b"):
            if edge[end] not in city["nodes"]:
                raise ValueError(f"city.edges[{i}].{end} → {edge[end]}")
    for key,node in city["anchors"].items():
        if node not in city["nodes"]:
            raise ValueError(f"city.anchors.{key} → {node}")
    issues = k04_plan.validate(city)
    if issues:
        raise ValueError(issues[:6])
    fields = ("id","district","block","use","access","footprint","parcel","floors","cellar","entrances")
    data = {k:city[k] for k in ("schema","city","districts","blocks","nodes","edges","wall","castle",
                               "river","heights","anchors")}
    data["buildings"] = [{k:house[k] for k in fields} for house in city["buildings"]]
    data["catalog"] = 1

    def encode(row):
        return json.dumps(row,ensure_ascii=False,separators=(",",":"),allow_nan=False)

    def lines(value):
        if isinstance(value,list):
            return "[\n"+",\n".join(map(encode,value))+"\n]"
        if isinstance(value,dict):
            return "{\n"+",\n".join(encode(k)+":"+encode(v) for k,v in sorted(value.items()))+"\n}"
        return encode(value)
    return ('[gd_resource type="Resource" load_steps=2 format=3]\n\n'
            '[ext_resource type="Script" path="res://rules/city_atlas.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\nsource = {\n'+
            ",\n".join(encode(k)+":"+lines(v) for k,v in data.items())+"\n}\n")


def check(write=False):
    data = json.loads((ROOT/"data/k04/city.json").read_text("utf8"),object_pairs_hook=k04_plan.unique)
    result = build(data)
    if write:
        OUT.write_text(result,"utf8",newline="\n")
    if result!=OUT.read_text("utf8"):
        raise ValueError("Aschenfurt weicht vom K04-Meterplan ab")
    print("R01 K04 und Godot identisch",len(data["buildings"]),len(data["nodes"]),len(data["edges"]))


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--write",action="store_true")
    check(parser.parse_args().write)
