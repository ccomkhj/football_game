"""Bakes the four story characters as skinned models. tools/portraits.gd then photographs them.

python3 tools/bake/people.py <makehuman checkout> <makehuman system assets> <output folder>
The models are only needed to make the portraits, so they are not committed.
"""
import os
import shutil
import sys

import numpy as np
from bake import Bake, only_head
from glb import Glb
from human import BONES, ORDER, Mesh, Source, calm, round_iris
from mocap import FPS, Poser, to_local
from PIL import Image

M = "macrodetails/"
PEOPLE = {
    "edith": {"shape": {"expression/units/caucasian/mouth-corner-puller": 0.35, M + "caucasian-female-old": .9, M + "caucasian-female-young": .1, M + "universal-female-old-averagemuscle-averageweight": 1, "mouth/mouth-angles-up": .5, "nose/nose-point-up": .3},
              "skin": "old_caucasian_female", "wear": ["female_elegantsuit01", "shoes03"], "hair": "ponytail01", "brow": 11, "tint": "c9c7c2", "pose": "idle"},
    "walt": {"shape": {"expression/units/caucasian/mouth-corner-puller": 0.4, M + "african-male-old": .85, M + "african-male-young": .15, M + "universal-male-old-averagemuscle-averageweight": 1, "mouth/mouth-angles-up": .6, "cheek/l-cheek-bones-incr": .4, "cheek/r-cheek-bones-incr": .4},
             "skin": "middleage_african_male", "wear": ["male_worksuit01", "fedora01", "shoes04"], "hair": None, "brow": 8, "tint": "b5b1aa", "pose": "idle"},
    "vane": {"shape": {M + "caucasian-male-old": .45, M + "caucasian-male-young": .55, M + "universal-male-young-averagemuscle-averageweight": 1, "nose/nose-hump-incr": .5, "chin/chin-width-decr": .4, "cheek/l-cheek-bones-incr": .6, "cheek/r-cheek-bones-incr": .6, "head/head-fat-decr": .5},
             "skin": "middleage_caucasian_male", "wear": ["male_elegantsuit01", "shoes03"], "hair": "short04", "brow": 12, "tint": "5b5650", "pose": "idle"},
    "priya": {"shape": {"expression/units/caucasian/mouth-corner-puller": 0.35, M + "caucasian-female-young": .55, M + "asian-female-young": .25, M + "african-female-young": .2, M + "universal-female-young-averagemuscle-averageweight": 1, "mouth/mouth-angles-up": .4},
              "skin": "young_caucasian_female", "tone": (.66, .53, .45), "wear": ["male_casualsuit05", "shoes01"], "hair": "long01", "brow": 7, "tint": "17100d", "pose": "idle"},
}


class Person(Bake):
    def __init__(self, src, assets, out, key, spec):
        self.src, self.assets, self.out = src, assets, out
        raw = src.curl_fingers(src.shape(spec["shape"]))
        self.floor = raw[:13380, 1].min() - .12
        self.raw, self.generic = raw, self.place(raw)
        self.heads, self.tails = src.skeleton(self.generic)
        self.glb = Glb()
        self.glb.skeleton(ORDER, {b: BONES[b][0] for b in ORDER}, self.heads)
        hidden = set()
        surfaces = []
        for item in spec["wear"]:
            v, uv, f, w = src.fit(f"clothes/{item}", raw)
            hidden |= self.covered(item)
            if "fedora" in item:  # a slightly larger hat, so the lining stays off the forehead
                middle = (v.min(0) + v.max(0)) / 2
                v = (v - middle) * [1.06, 1, 1.06] + middle + [0, .06, 0]
            surfaces.append((item, Mesh(self.place(v), uv, f, w if "fedora" not in item else only_head(len(v)))))
            self.copy(f"clothes/{item}", item)
        body = [fc for g, fc in src.faces if g == "body" and not all(a in hidden for a, _ in fc)]
        surfaces.insert(0, ("body", Mesh(self.generic, src.uv, body, src.weights)))
        file = [x for x in os.listdir(f"{assets}/skins/{spec['skin']}") if x.endswith("diffuse.png") or x.endswith("diffuse3.png")]
        im = np.asarray(Image.open(f"{assets}/skins/{spec['skin']}/{file[0]}").convert("RGB")).astype(float) * np.array(spec.get("tone", (1, 1, 1)))
        Image.fromarray(im.astype(np.uint8)).save(f"{out}/{key}_body.jpg", quality=93)
        v, uv, f, _ = src.fit("eyes_low", raw)
        surfaces.append(("eyes", round_iris(Mesh(self.place(v), uv, f, only_head(len(v))))))
        extra = [(f"eyebrows/eyebrow{spec['brow']:03d}", "brow")] + ([(f"hair/{spec['hair']}", "hair")] if spec["hair"] else [])
        for folder, name in extra:
            v, uv, f, _ = src.fit(folder, raw)
            m = Mesh(self.place(v), uv, f, only_head(len(v)))
            m.v += m.n * .0006
            surfaces.append((name, calm(m) if name == "brow" and key != "vane" else m))
            self.copy(folder, f"{key}_{name}")
        for name, m in surfaces:
            self.glb.mesh(name, [(name, m)])
        p = Poser(self.heads, self.tails)
        up = self.heads["hips"][1]
        stand = p.pose(hip=(0, up, 0), chest=(-2, 0, 0), arm_l=((.26, -1, 0), (.12, -1, .22)), arm_r=((-.26, -1, 0), (-.12, -1, .22)))
        crossed = p.pose(chest=(-4, 0, 0), arm_l=((.42, -.95, .42), (-1, .12, .50)), arm_r=((-.42, -.95, .30), (1, .05, .62)))
        h, g = p.clip([(0, crossed if spec["pose"] == "crossed" else stand), (.5, crossed if spec["pose"] == "crossed" else stand)])
        self.glb.clip("pose", FPS, h, to_local(g), ORDER)
        self.glb.save(f"{out}/{key}.glb")
        print(key, "done")

    def covered(self, item):
        """Body vertices the clothing file asks to hide."""
        path = f"{self.assets}/clothes/{item}"
        out, on = set(), False
        for line in open(os.path.join(path, [f for f in os.listdir(path) if f.endswith(".mhclo")][0]), encoding="utf-8"):
            p = line.split()
            if p and p[0] == "delete_verts":
                on = True
                continue
            if on:
                for i, t in enumerate(p):
                    if t == "-":
                        out |= set(range(int(p[i - 1]), int(p[i + 1]) + 1))
                    elif t.isdigit():
                        out.add(int(t))
        return out

    def copy(self, folder, name):
        for f in os.listdir(f"{self.assets}/{folder}"):
            for kind in ("diffuse", "normal"):
                if f.endswith(f"_{kind}.png") or (kind == "diffuse" and folder.startswith("eyebrows") and f.endswith(".png")):
                    im = Image.open(f"{self.assets}/{folder}/{f}")
                    im.thumbnail((2048, 2048))
                    im.save(f"{self.out}/{name}_{kind}.png")


if __name__ == "__main__":
    makehuman, assets, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    source = Source(makehuman, assets)
    for k, s in PEOPLE.items():
        Person(source, assets, out, k, s)
