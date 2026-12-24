"""Bakes the footballers. Needs numpy, scipy and Pillow.

python3 tools/bake/bake.py <makehuman checkout> <makehuman system assets> <cmu bvh folder> <output folder>

Sources and licences are listed in CREDITS.md. The output is committed, so only run this to change the models.
"""
import json
import os
import sys

import numpy as np
from glb import Glb
from human import FACES, UNIT, round_iris, BONES, ORDER, SCALE, Mesh, Source, calm, components
from looks import LOOKS, SHAPES
from mocap import FPS, Bvh, Poser, ankle_heights, best_cycle, face_forward, mix, phase_shift, retarget, smooth_loop, to_local
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter
from scipy.spatial.transform import Rotation as R
from scipy.spatial.transform import Slerp

BODY = {"macrodetails/universal-male-young-maxmuscle-averageweight": .25, "macrodetails/universal-male-young-averagemuscle-averageweight": .75,
        "macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions": .6}
SKINS = {"african": "young_african_male/young_darkskinned_male_diffuse.png", "asian": "young_asian_male/young_lightskinned_male_diffuse3.png",
         "caucasian": "young_caucasian_male/young_lightskinned_male_diffuse.png"}
GAIT_FRAMES = 24  # every gait gets the same length, so blending between them keeps the feet in step
HEAD_PX = (768, 1408)
HEAD_BOX = (.628, .135, .372, .69)  # the head island of the MakeHuman map: u, v, width, height


def race(mix_):
    return {f"macrodetails/{n}-male-young": w for n, w in zip(("african", "asian", "caucasian"), mix_) if w}


def face_targets(look):
    d = dict(race(look["mix"]))
    if look["old"]:
        for n, w in zip(("african", "asian", "caucasian"), look["mix"]):
            if w:
                d[f"macrodetails/{n}-male-old"] = w * look["old"]
                d[f"macrodetails/{n}-male-young"] = w * (1 - look["old"])
    for k, w in look["face"].items():
        for t in SHAPES[k]:
            if w < 0:
                t = t.replace("-incr", "-decr").replace("-down", "-up")
            d[t] = d.get(t, 0) + abs(w)
    return d


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Bake:
    def __init__(self, makehuman, assets, bvh, out):
        self.src = Source(makehuman, assets)
        self.assets, self.bvh, self.out = assets, bvh, out
        os.makedirs(out, exist_ok=True)
        generic = self.src.shape({**BODY, **race((1 / 3, 1 / 3, 1 / 3))})
        generic = self.src.curl_fingers(generic)
        self.floor = self.src.joint(generic, "ground")[1] if "ground" in self.src.rig["joints"] else generic[:13380, 1].min()
        self.floor -= 0.12  # boot soles
        self.generic = self.place(generic)
        self.raw = generic
        self.heads, self.tails = self.src.skeleton(self.generic)
        k = self.src.weights[:, ORDER.index("head")] + self.src.weights[:, ORDER.index("neck")] * .6
        self.head_mask = np.clip(k, 0, 1)[:, None]
        body = [f for g, f in self.src.faces if g == "body"]
        self.body_faces = body
        self.glb = Glb()
        self.glb.skeleton(ORDER, {b: BONES[b][0] for b in ORDER}, self.heads)

    def place(self, v):
        return (v - [0, self.floor, 0]) * SCALE

    def pick(self, bones, low=.35):
        w = self.src.weights[:, [ORDER.index(b) for b in bones]].sum(1)
        return [f for f in self.body_faces if min(w[a] for a, _ in f) > low]

    # --- Kit -------------------------------------------------------------

    def kit(self):
        v, uv, faces, w = self.src.fit("clothes/male_casualsuit06", self.raw)
        v = self.place(v)
        parts = sorted(components(len(v), faces), key=lambda fs: -max(v[a][1] for f in fs for a, _ in f))
        shirt, jeans = parts[0], parts[1]
        # The shirt hangs a little loose and long.
        s = v.copy()
        axis = np.array([0, 0, self.heads["spine"][2]])
        low = smoothstep(1.30, .95, s[:, 1])[:, None]
        trunk = np.clip(w[:, [ORDER.index(b) for b in ("hips", "spine", "chest")]].sum(1), 0, 1)[:, None]
        s += (s - axis) * [1, 0, 1] * (.035 + .05 * low) * trunk
        self.shirt = Mesh(s, uv, shirt, w)
        # Front and back maps for numbers and patterns: across in u, up in v, back half on the right.
        m = self.shirt
        x = np.clip(m.v[:, 0] / .62 + .5, 0, 1)
        y = (m.v[:, 1] - .92) / (1.56 - .92)
        back = m.n[:, 2] < 0
        m.uv2 = np.stack([np.where(back, .5 + (1 - x) * .5, x * .5), 1 - y], 1)
        arm = np.clip(m.w[:, [ORDER.index(b) for b in ("upper_arm.L", "upper_arm.R")]].sum(1), 0, 1)
        m.color = np.stack([arm, back.astype(float), arm * 0, arm * 0 + 1], 1)
        # Shorts: trouser tops cut above the knee and flared.
        cut = self.heads["shin.L"][1] + .085
        p = v.copy()
        hip_y = self.heads["thigh.L"][1]
        for side in (1, -1):
            on = p[:, 0] * side > 0
            leg = on & (p[:, 1] < hip_y)
            t = np.clip((hip_y - p[:, 1]) / (hip_y - cut), 0, 1)[:, None]
            top, end = self.heads["thigh.L" if side > 0 else "thigh.R"], self.heads["shin.L" if side > 0 else "shin.R"]
            mid = top + (end - top) * np.clip((top[1] - p[:, 1:2]) / (top[1] - end[1]), 0, 1)
            push = (p - mid) * [1, 0, 1]
            out = p + push * t * [.42, 0, .34]
            p[leg] = out[leg]
        seat = p[:, 1] >= hip_y
        p[seat] += ((p[seat] - [0, 0, axis[2]]) * [1, 0, 1]) * .02
        sv, suv, sf, sw = clip_below(p, uv, jeans, w, cut)
        self.shorts = Mesh(sv, suv, sf, sw)
        # Socks: the lower leg moved out by a few millimetres.
        shin = [f for f in self.body_faces if max(self.generic[a][1] for a, _ in f) < self.heads["shin.L"][1] - .045
                and min(self.generic[a][1] for a, _ in f) > .055 and abs(self.generic[f[0][0]][0]) < .35]
        base = Mesh(self.generic, self.src.uv, shin, self.src.weights)
        top = smoothstep(self.heads["shin.L"][1] - .075, self.heads["shin.L"][1] - .05, base.v[:, 1])
        guard = np.clip(base.n[:, 2], 0, 1) * smoothstep(.12, .2, base.v[:, 1]) * smoothstep(.42, .34, base.v[:, 1])
        base.v = base.v + base.n * (.0035 + .003 * top + .006 * guard)[:, None]
        base.uv2 = np.stack([base.v[:, 0], base.v[:, 1] / self.heads["shin.L"][1]], 1)
        self.socks = base
        v, uv, faces, w = self.src.fit("clothes/shoes05", self.raw)
        v = self.place(v)
        boots = [f for fs in components(len(v), faces) if min(v[a][2] for f in fs for a, _ in f) > -9 and max(v[a][2] for f in fs for a, _ in f) > .14 for f in fs]
        self.boots = Mesh(v, uv, boots, w)
        # Bare arms and knees. Red marks forearms, green marks hands.
        arms = self.pick([f"{b}.{s}" for b in ("upper_arm", "forearm", "hand") for s in "LR"], .5)
        legs = [f for f in self.body_faces if self.heads["shin.L"][1] - .075 < min(self.generic[a][1] for a, _ in f)
                and max(self.generic[a][1] for a, _ in f) < cut + .16 and max(abs(self.generic[a][0]) for a, _ in f) < .3]
        # Collarbones and upper chest close the gap between neck and collar.
        chest = [f for f in self.body_faces if self.heads["neck"][1] - .13 < min(self.generic[a][1] for a, _ in f) and max(self.generic[a][1] for a, _ in f) < self.heads["neck"][1] + .035
                 and max(abs(self.generic[a][0]) for a, _ in f) < .13]
        hand = self.src.weights[:, [ORDER.index("hand.L"), ORDER.index("hand.R")]].sum(1)
        is_arm = self.src.weights[:, [ORDER.index(b) for b in ("upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R", "hand.L", "hand.R")]].sum(1)
        c = np.stack([np.clip(is_arm - hand, 0, 1), smoothstep(.3, .6, hand), 0 * hand, 0 * hand + 1], 1)
        self.limbs = Mesh(self.generic, self.src.uv, arms + legs + chest, self.src.weights, c)
        # Tuck the top of the chest under the neck, or its edge shows as teeth.
        m = self.limbs
        tuck = smoothstep(self.heads["neck"][1] - .03, self.heads["neck"][1] + .005, m.v[:, 1]) * (np.abs(m.v[:, 0]) < .13)
        m.v -= m.n * (.009 * tuck)[:, None]
        for name, m in (("Shirt", self.shirt), ("Shorts", self.shorts), ("Socks", self.socks), ("Boots", self.boots), ("Limbs", self.limbs)):
            self.glb.mesh(name, [(name.lower(), m)])
            print(f"{name:8} {len(m.v)} vertices, {len(m.tri)} triangles")
        for src, dst, px in (("clothes/male_casualsuit06/male_casualsuit06_normal.png", "cloth_normal.png", 1024),
                             ("clothes/male_casualsuit06/male_casualsuit06_ao.png", "cloth_ao.jpg", 512)):
            Image.open(f"{self.assets}/{src}").convert("RGB").resize((px, px), Image.LANCZOS).save(f"{self.out}/{dst}", quality=90)
        im = Image.open(f"{self.assets}/clothes/shoes05/shoes05_diffuse.png").convert("L").resize((512, 512), Image.LANCZOS)
        im.save(f"{self.out}/boots.jpg", quality=90)

    # --- Heads -----------------------------------------------------------

    def look(self, i, look):
        verts = self.src.shape({**BODY, **face_targets(look)})
        # Keep the shared neck and body, take only the head from this look.
        j = self.src.joint(verts, "head____head") - self.src.joint(self.raw, "head____head")
        verts = self.raw * (1 - self.head_mask) + (verts - j) * self.head_mask
        placed = self.place(verts)
        w = self.src.weights
        near = w[:, ORDER.index("head")] + w[:, ORDER.index("neck")]
        collar = self.heads["neck"][1] - .05
        faces = [f for f in self.body_faces if (max(near[a] for a, _ in f) > .02 or min(placed[a][1] for a, _ in f) > collar)
                 and max(abs(placed[a][0]) for a, _ in f) < .14 and min(placed[a][1] for a, _ in f) > collar - .06]
        u, v, wide, high = HEAD_BOX
        at = self.src.uv
        faces = [f for f in faces if all(u < at[b][0] and v < at[b][1] < v + high for _, b in f)]
        uv = (at - [u, v]) / [wide, high]
        head = Mesh(placed, uv, faces, w)
        self.skin(i, look, placed, uv, faces)
        surf = [("skin", head)]
        v, euv, ef, ew = self.src.fit("eyes_low", verts)
        surf.append(("eyes", round_iris(Mesh(self.place(v), euv, ef, only_head(len(v))))))
        folder = f"eyebrows/eyebrow{look['brow']:03d}"
        v, buv, bf, _ = self.src.fit(folder, verts)
        v_brow = v
        m = Mesh(self.place(v), buv, bf, only_head(len(v)))
        m.v += m.n * .0006
        surf.append((f"brow{look['brow']:03d}", calm(m)))
        if look["hair"]:
            v, huv, hf, _ = self.src.fit(f"hair/{look['hair']}", verts)
            surf.append((f"hair_{look['hair']}", Mesh(self.place(v), huv, hf, only_head(len(v)))))
        # Expressions move the skin and the eyebrows. Eyes and hair stay where they are.
        for name, units in FACES.items():
            bent = verts + sum(self.src.target(UNIT + u) * k for u, k in units.items())
            head.morphs[name] = (self.place(bent) - placed)[head.src]
            m.morphs[name] = (self.src.fit(folder, bent)[0] - v_brow)[m.src] * SCALE
        self.glb.mesh(f"Look{i:02d}", surf)

    def skin(self, i, look, placed, uv, faces):
        """Compose the head texture: base skin, scalp stubble and beard."""
        im = Image.open(f"{self.assets}/skins/{SKINS[look['skin']]}").convert("RGB")
        W = im.width
        x0, y0 = HEAD_BOX[0] * W, (1 - HEAD_BOX[1] - HEAD_BOX[3]) * W
        im = im.transform(HEAD_PX, Image.EXTENT, (x0, y0, x0 + HEAD_BOX[2] * W, y0 + HEAD_BOX[3] * W), Image.BICUBIC)
        a = np.asarray(im).astype(float) / 255
        pos = raster(placed, uv, faces, HEAD_PX)
        got = pos[..., 3] > 0
        a = np.clip(a * look["tone"], 0, 1)
        eye = (self.src.joint(placed, "eye.L____head") + self.src.joint(placed, "eye.R____head")) / 2
        mouth = placed[self.mouth_ring()].mean(0)
        x, y, z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]
        rng = np.random.default_rng(100 + i)
        grain = gaussian_filter(rng.random(HEAD_PX[::-1]), .8)
        grain = np.clip((grain - grain.mean()) / grain.std() * .22 + .62, 0, 1)
        patch = gaussian_filter(rng.random(HEAD_PX[::-1]), 14)
        patch = (patch - patch.mean()) / patch.std() * .008
        # Beard: below a line from the ear to the moustache, above the throat, off the lips.
        line = mouth[1] + .020 + np.clip(x - .035, 0, 1) * .95 - smoothstep(.012, .035, x) * .010
        beard = smoothstep(line + .010, line - .014, y + patch * .6) * smoothstep(mouth[1] - .078, mouth[1] - .05, y + np.clip(eye[2] - z, 0, .06) * -.35 + patch)
        beard *= smoothstep(eye[2] - .105, eye[2] - .08, z)
        lips = np.hypot(x / .029, (y - mouth[1]) / .0125)
        beard *= smoothstep(.95, 1.25, lips)
        # Scalp: above the hairline at the front, above the ears at the sides, down to the nape behind.
        depth = eye[2] - z
        front = eye[1] + .068 - np.clip(depth - .02, 0, 1) * .25
        sides = np.where(depth < .055, front - smoothstep(.03, .055, depth) * .03, eye[1] + .012 - np.clip(depth - .085, 0, .2) * .75)
        sides = np.where((depth >= .055) & (depth < .085), eye[1] + .012 + (0.085 - depth) * .9, sides)
        scalp = smoothstep(sides - .006, sides + .008, y + patch)
        dark = np.array([.052, .04, .034])
        full = look["fade"] if not look["hair"] else .55
        cover = np.maximum(scalp * full, beard * look["beard"])
        cover = np.where(got, cover, 0) * (.55 + .45 * grain)
        a = a * (1 - cover[..., None] * .93) + dark * cover[..., None] * .93
        Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(f"{self.out}/head_{i:02d}.jpg", quality=90)
        # Mean cheek colour drives the arms and legs.
        cheek = got & (np.abs(y - (eye[1] - .035)) < .012) & (x > .02) & (x < .05) & (z > eye[2] - .05)
        self.tones.append([round(float(c), 4) for c in a[cheek].mean(0)])

    tones = []

    def mouth_ring(self):
        ring = self.src.rig["joints"]
        return [i for n in ring if n.startswith(("oris04.L____tail", "oris04.R____tail", "oris06.L____tail", "oris06.R____tail")) or n in ("oris03.L____tail", "oris03.R____tail") for i in ring[n]]

    def shared_textures(self):
        lim = Image.open(f"{self.assets}/skins/{SKINS['caucasian']}").convert("RGB").resize((1024, 1024), Image.LANCZOS)
        a = np.asarray(lim).astype(float) / 255
        uvs = self.limbs.uv
        px = a[(uvs[:, 1] * 1023).astype(int) % 1024, (uvs[:, 0] * 1023).astype(int) % 1024].mean(0)
        Image.fromarray((np.clip(a / px * .5, 0, 1) * 255).astype(np.uint8)).save(f"{self.out}/limbs.jpg", quality=88)
        for h in sorted({l["hair"] for l in LOOKS if l["hair"]}):
            file = [f for f in os.listdir(f"{self.assets}/hair/{h}") if f.endswith("_diffuse.png")][0]
            im = Image.open(f"{self.assets}/hair/{h}/{file}").convert("RGBA").resize((1024, 1024), Image.LANCZOS)
            a = np.asarray(im).astype(float)
            g = a[..., :3].mean(2)
            g = g / max(1, g[a[..., 3] > 128].mean()) * 110
            Image.fromarray(np.stack([np.clip(g, 0, 255), a[..., 3]], 2).astype(np.uint8), "LA").save(f"{self.out}/hair_{h}.png", optimize=True)
        for b in sorted({l["brow"] for l in LOOKS}):
            im = Image.open(f"{self.assets}/eyebrows/eyebrow{b:03d}/eyebrow{b:03d}.png").convert("RGBA").resize((256, 256), Image.LANCZOS)
            im.convert("LA").save(f"{self.out}/brow{b:03d}.png", optimize=True)
        # The source iris is quite red. Pull it to a dark natural brown and leave the white alone.
        a = np.asarray(Image.open(f"{self.src.data}/eyes/materials/brown_eye.png").convert("RGB").resize((512, 512), Image.LANCZOS)).astype(float)
        grey = a.mean(2, keepdims=True)
        k = smoothstep(120, 60, grey)
        a = a * (1 - k) + grey * np.array([1.28, .98, .74]) * 1.9 * k
        a = np.where(k < .5, a * .9 + a.mean(2, keepdims=True) * .1, a)
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"{self.out}/eyes.jpg", quality=92)

    # --- Motion ----------------------------------------------------------

    def motion(self):
        info = {}

        def add(name, hips, g, loop=False, speed=0.0, plant=True, **extra):
            if plant:
                hips = hips.copy()
                hips[:, 1] -= np.sort(ankle_heights(hips, g, self.heads).min(0))[max(0, len(hips) // 20)]
            self.glb.clip(name + ("-loop" if loop else ""), FPS, hips, to_local(g), ORDER)
            info[name] = {"seconds": round((len(hips) - 1) / FPS, 4), "speed": round(float(speed), 3), **extra}
            print(f"clip {name:12} {info[name]}")

        def cap(file, start=None, end=None):
            return retarget(Bvh(f"{self.bvh}/{file}.bvh"), self.heads, self.tails, start, end)

        def gait(name, file, lo, hi, push=1.0, lean=0.0, arms=1.0):
            h, g = face_forward(*cap(file))
            at, n, err = best_cycle(g, lo, hi)
            h, g, speed = smooth_loop(h, g, n, at)
            if push != 1.0 or lean:
                g = stretch(g, push, arms, lean)
            h, g = phase_shift(h, g)
            stride = speed * push * (len(h) - 1) / FPS
            h, g = resample(h, g, GAIT_FRAMES)
            print(f"     {file}: {n} frames from {at}, mismatch {err:.2f}")
            add(name, h, g, True, stride / (GAIT_FRAMES / FPS))

        gait("walk", "35_01", 28, 42)
        gait("jog", "16_35", 18, 28)
        gait("run", "09_01", 16, 24, 1.12, 3, 1.05)
        gait("sprint", "16_45", 14, 24, 1.32, 9, 1.2)
        p = Poser(self.heads, self.tails)
        up = self.heads["hips"][1]
        stand = p.pose(hip=(.012, up - .012, 0), body=(0, 3, 0), spine=(3, 0, 0), chest=(-2, 0, 0), head=(3, -3, 0), arm_l=((.24, -1, -.02), (.10, -1, .22)), arm_r=((-.24, -1, .0), (-.10, -1, .26)),
                       leg_l=((.09, -1, .03), (.05, -1, -.06)), leg_r=((-.13, -1, .10), (-.08, -1, -.06)))
        shift = p.pose(hip=(-.016, up - .016, .004), body=(0, -2, 0), spine=(4, 0, 0), chest=(-3, 2, 0), head=(2, 4, 0), arm_l=((.26, -1, .0), (.11, -1, .27)), arm_r=((-.25, -1, -.02), (-.12, -1, .22)),
                       leg_l=((.12, -1, .06), (.08, -1, -.07)), leg_r=((-.09, -1, .06), (-.06, -1, -.05)))
        add("idle", *p.clip([(0, stand), (2.0, shift), (4.0, stand)]), loop=True)

        def kick(name, file, at, before, after):
            h, g = cap(file, at - before, at + after)
            h, g = face_forward(h, g, lock=True)
            h = h - h[int(before * FPS)] * [1, 0, 1]
            h[:, [0, 2]] *= .12
            add(name, h, g, hit=round(before, 3))
        kick("shoot", "11_01", 3.37, .30, .62)
        kick("pass", "10_05", 2.50, .20, .40)
        h, g = cap("13_39", .75, 2.05)
        h, g = face_forward(h, g, lock=True)
        h = (h - h[0] * [1, 0, 1]) * [.2, 1, .2]
        add("jump", h, g, hit=round(float(h[:, 1].argmax() / FPS), 3))

        ready = p.pose(hip=(0, up - .10, 0), spine=(14, 0, 0), chest=(8, 0, 0), head=(-14, 0, 0), arm_l=((.55, -.8, .3), (.25, -.25, 1)), arm_r=((-.55, -.8, .3), (-.25, -.25, 1)),
                       leg_l=((.3, -1, .35), (.05, -1, -.3)), leg_r=((-.3, -1, .35), (-.05, -1, -.3)))
        breathe = p.pose(hip=(0, up - .12, 0), spine=(16, 0, 0), chest=(9, 0, 0), head=(-15, 0, 0), arm_l=((.6, -.75, .35), (.3, -.15, 1)), arm_r=((-.6, -.75, .35), (-.3, -.15, 1)),
                         leg_l=((.32, -1, .4), (.05, -1, -.34)), leg_r=((-.32, -1, .4), (-.05, -1, -.34)))
        add("ready", *p.clip([(0, ready), (.5, breathe), (1.0, ready)]), loop=True)
        reach = p.pose(hip=(0, up - .16, .10), body=(8, 0, 0), spine=(10, 0, 0), chest=(0, -10, 0), arm_l=((.9, -.3, -.2), (.8, .1, .3)), arm_r=((-.9, -.2, .1), (-.8, .2, .3)),
                       leg_l=((.12, -1, -.5), (.05, -.7, -.8), 25), leg_r=((-.1, -.9, .85), (-.05, -1, .55), -15))
        add("tackle", *p.clip([(0, ready), (.12, reach), (.24, reach), (.45, ready)]), hit=.12)
        down = p.pose(hip=(0, .20, 0), body=(-48, 0, 12), spine=(16, 0, 0), chest=(14, 0, 0), head=(24, 0, 0), arm_l=((.8, -.7, -.7), (.5, -.9, -.3)), arm_r=((-.9, .1, .3), (-.8, .3, .4)),
                      leg_l=((.5, -.55, .9), (-.6, -.9, -.1)), leg_r=((-.12, -.75, 1), (-.05, -.72, 1), -25))
        add("slide", *p.clip([(0, reach), (.14, down), (.5, down)]), plant=False)
        sit = p.pose(hip=(0, .17, 0), body=(-22, 0, 0), spine=(18, 0, 0), chest=(16, 0, 0), head=(5, 0, 0), arm_l=((.6, -.9, -.6), (.3, -1, -.2)), arm_r=((-.6, -.9, -.6), (-.3, -1, -.2)),
                     leg_l=((.3, -.1, 1), (.0, -1, .35)), leg_r=((-.25, -.35, 1), (-.05, -.8, .8)))
        kneel = p.pose(hip=(0, .52, 0), spine=(30, 0, 0), chest=(10, 0, 0), head=(-18, 0, 0), arm_l=((.3, -1, .4), (.0, -.8, .6)), arm_r=((-.4, -1, .2), (-.2, -1, .4)),
                       leg_l=((.2, -.25, 1), (.0, -1, .02)), leg_r=((-.15, -1, .15), (-.05, -.12, -1), 40))
        add("down", *p.clip([(0, sit), (.35, sit), (.7, kneel), (1.0, ready)]), plant=False)
        crouch = p.pose(hip=(0, up - .26, 0), spine=(24, 0, 0), chest=(6, 0, 0), head=(-20, 0, 0), arm_l=((.7, -.5, .5), (.4, .1, 1)), arm_r=((-.7, -.5, .5), (-.4, .1, 1)),
                        leg_l=((.45, -.8, .6), (.1, -1, -.55)), leg_r=((-.45, -.8, .6), (-.1, -1, -.55)))
        for name, m in (("dive_l", 1), ("dive_r", -1)):
            a, b = ("l", "r") if m > 0 else ("r", "l")
            fly = p.pose(hip=(m * .35, .92, 0), body=(0, 0, -72 * m), spine=(-6, 0, -8 * m), chest=(-6, 0, -8 * m), head=(0, 0, 14 * m), **{
                f"arm_{a}": ((m * .25, 1, .25), (m * .05, 1, .2)), f"arm_{b}": ((-m * .05, 1, .35), (m * .2, 1, .25)),
                f"leg_{a}": ((m * .1, -1, .5), (m * .05, -1, -.5)), f"leg_{b}": ((-m * .3, -1, -.05), (-m * .2, -1, -.3))})
            land = p.pose(hip=(m * .5, .22, 0), body=(0, 0, -86 * m), spine=(4, 0, 0), chest=(6, 0, 4 * m), head=(0, 0, 10 * m), **{
                f"arm_{a}": ((m * .2, 1, .45), (m * .05, .9, .5)), f"arm_{b}": ((-m * .1, .9, .6), (m * .3, .9, .5)),
                f"leg_{a}": ((m * .1, -1, .5), (m * .05, -1, -.4)), f"leg_{b}": ((-m * .15, -1, .3), (-m * .05, -1, -.5))})
            add(name, *p.clip([(0, crouch), (.2, fly), (.42, land), (.8, land)]), plant=False)
        hold = p.pose(hip=(0, up - .02, 0), spine=(6, 0, 0), chest=(4, 0, 0), arm_l=((.45, -1, .35), (-.55, .18, 1)), arm_r=((-.45, -1, .35), (.55, .18, 1)))
        add("hold", *p.clip([(0, hold), (.5, hold)]), loop=True)
        back = p.pose(spine=(-12, 0, 0), chest=(-10, 0, 0), arm_l=((.45, .9, -.3), (-.5, .35, -1)), arm_r=((-.45, .9, -.3), (.5, .35, -1)), leg_l=((.1, -1, .3), (.05, -1, -.1)), leg_r=((-.1, -1, -.25), (-.05, -1, -.35), 20))
        toss = p.pose(spine=(16, 0, 0), chest=(14, 0, 0), arm_l=((.3, .6, 1), (.0, .2, 1)), arm_r=((-.3, .6, 1), (.0, .2, 1)), leg_l=((.1, -1, .3), (.05, -1, -.1)), leg_r=((-.1, -1, -.3), (-.05, -1, -.4), 25))
        add("throw", *p.clip([(0, back), (.18, toss), (.5, ready)]), hit=.1)
        add("throw_ready", *p.clip([(0, back), (.4, back)]), loop=True)

        # Celebrations: real running legs under set arms, a leap with a punch, a knee slide.
        h, g = face_forward(*cap("16_35"))
        at, n, _ = best_cycle(g, 18, 28)
        h, g, speed = smooth_loop(h, g, n, at)
        plane = overlay(g, p.pose(chest=(-8, 0, 0), head=(-8, 0, 0), arm_l=((1, .25, -.1), (1, .3, .1)), arm_r=((-1, .25, -.1), (-1, .3, .1)))[1])
        h, plane = phase_shift(h, plane)
        stride = speed * (len(h) - 1) / FPS
        h, plane = resample(h, plane, GAIT_FRAMES)
        add("cheer_run", h, plane, True, stride / (GAIT_FRAMES / FPS))
        h, g = cap("13_40", .7, 2.0)
        h, g = face_forward(h, g, lock=True)
        h = (h - h[0] * [1, 0, 1]) * [.1, 1, .1]
        fist = overlay(g, p.pose(chest=(-6, 0, 0), head=(-14, 0, 0), arm_l=((.5, -.6, .4), (.2, .3, 1)), arm_r=((-.35, 1, .1), (-.1, 1, .15)))[1], .85)
        add("cheer_jump", h, fist)
        tall = p.pose(chest=(-10, 0, 0), head=(-16, 0, 0), arm_l=((.55, 1, .0), (.35, 1, .1)), arm_r=((-.55, 1, .0), (-.35, 1, .1)))
        wide = p.pose(hip=(0, up - .03, 0), chest=(-14, 0, 0), head=(-20, 0, 0), arm_l=((1, .55, .0), (.8, 1, .1)), arm_r=((-1, .55, .0), (-.8, 1, .1)))
        add("cheer_arms", *p.clip([(0, tall), (.45, wide), (.9, tall)]), loop=True)
        clap1 = p.pose(chest=(-2, 0, 0), arm_l=((.4, -.55, .7), (-.75, .7, .8)), arm_r=((-.4, -.55, .7), (.75, .7, .8)))
        clap2 = p.pose(chest=(-2, 0, 0), arm_l=((.55, -.5, .65), (-.25, .7, .9)), arm_r=((-.55, -.5, .65), (.25, .7, .9)))
        add("clap", *p.clip([(0, clap1), (.17, clap2), (.34, clap1)]), loop=True)
        crossed = p.pose(chest=(-5, 0, 0), head=(-3, 0, 0), arm_l=((.42, -.95, .42), (-1, .12, .50)), arm_r=((-.42, -.95, .30), (1, .05, .62)), leg_l=((.17, -1, 0), (.1, -1, -.02)), leg_r=((-.17, -1, 0), (-.1, -1, -.02)))
        crossed2 = p.pose(chest=(-7, 0, 0), head=(-4, 0, 0), arm_l=((.43, -.95, .43), (-1, .14, .50)), arm_r=((-.43, -.95, .31), (1, .07, .62)), leg_l=((.17, -1, 0), (.1, -1, -.02)), leg_r=((-.17, -1, 0), (-.1, -1, -.02)))
        add("crossed", *p.clip([(0, crossed), (1.4, crossed2), (2.8, crossed)]), loop=True)
        slump = p.pose(hip=(0, up - .04, 0), spine=(16, 0, 0), chest=(14, 0, 0), head=(28, 0, 0), arm_l=((.35, -1, .15), (-.35, -1, .25)), arm_r=((-.35, -1, .15), (.35, -1, .25)))
        add("sad", *p.clip([(0, slump), (.5, slump)]), loop=True)
        return info

    def run(self):
        self.kit()
        for i, look in enumerate(LOOKS):
            self.look(i, look)
        self.shared_textures()
        info = self.motion()
        self.glb.save(f"{self.out}/footballer.glb")
        json.dump({"clips": info, "tones": self.tones, "looks": [{"hair": l["hair"] or "", "beard": l["beard"], "brow": l["brow"]} for l in LOOKS],
                   "hip": round(float(self.heads["hips"][1]), 4), "head": round(float(self.heads["head"][1]), 4)}, open(f"{self.out}/footballer.json", "w"), indent=1)
        print("glb", os.path.getsize(f"{self.out}/footballer.glb") // 1024, "KB")


def only_head(n):
    w = np.zeros((n, len(ORDER)))
    w[:, ORDER.index("head")] = 1
    return w


def overlay(g, pose, amount=1.0):
    """Put the pose's arms and trunk lean on top of a moving clip."""
    out = g.copy()
    chest = ORDER.index("chest")
    for i, b in enumerate(ORDER):
        if b.split(".")[0] in ("clavicle", "upper_arm", "forearm", "hand", "neck", "head"):
            want = g[:, chest] @ (pose[chest].T @ pose[i])
            for f in range(len(g)):
                a, c = R.from_matrix(g[f, i]).as_quat(), R.from_matrix(want[f]).as_quat()
                out[f, i] = R.from_quat(mix(a, c, amount)).as_matrix()
    return out


def resample(hips, g, frames):
    """Stretch a clip to a new number of frames."""
    old, new = np.linspace(0, 1, len(hips)), np.linspace(0, 1, frames + 1)
    h = np.stack([np.interp(new, old, hips[:, i]) for i in range(3)], 1)
    out = np.stack([Slerp(old, R.from_matrix(g[:, b]))(new).as_matrix() for b in range(len(ORDER))], 1)
    return h, out


def stretch(g, legs, arms, lean):
    """Exaggerate a run: longer strides, bigger arm swing, more lean."""
    from human import between as turn_to
    out = g.copy()
    for s in "LR":
        for b, k in ((f"thigh.{s}", legs), (f"upper_arm.{s}", arms)):
            i = ORDER.index(b)
            v = R.from_matrix(g[:, i]).as_rotvec()
            mean = R.from_matrix(g[:, i]).mean().as_matrix()
            d = R.from_matrix(mean.T @ g[:, i]).as_rotvec() * k
            new = mean @ R.from_rotvec(d).as_matrix()
            fix = new @ np.swapaxes(g[:, i], 1, 2)
            for kid in ((f"shin.{s}", f"foot.{s}", f"toe.{s}") if "thigh" in b else (f"forearm.{s}", f"hand.{s}")):
                out[:, ORDER.index(kid)] = fix @ out[:, ORDER.index(kid)]
            out[:, i] = new
    tip = R.from_euler("x", lean, degrees=True).as_matrix()
    for b in ORDER:
        if b in ("spine", "chest") or b.split(".")[0] in ("clavicle", "upper_arm", "forearm", "hand"):
            i = ORDER.index(b)
            out[:, i] = tip @ out[:, i]
    return out


def clip_below(v, uv, faces, w, y):
    """Keep the part of the mesh above height y, cutting faces exactly."""
    V, U, W, out, cache = list(v), list(uv), list(w), [], {}

    def cut(a, b):
        key = tuple(sorted((a, b)))
        if key not in cache:
            k = (y - v[a[0]][1]) / (v[b[0]][1] - v[a[0]][1])
            pk = ("p",) + tuple(sorted((a[0], b[0])))
            if pk not in cache:
                V.append(v[a[0]] * (1 - k) + v[b[0]] * k)
                W.append(w[a[0]] * (1 - k) + w[b[0]] * k)
                cache[pk] = len(V) - 1
            U.append(uv[a[1]] * (1 - k) + uv[b[1]] * k)
            cache[key] = (cache[pk], len(U) - 1)
        return cache[key]
    for f in faces:
        f = [tuple(c) for c in f]
        poly = []
        for i, c in enumerate(f):
            p = f[i - 1]
            inside, was = v[c[0]][1] >= y, v[p[0]][1] >= y
            if inside != was:
                poly.append(cut(p, c))
            if inside:
                poly.append(c)
        if len(poly) > 2:
            out.append(poly)
    return np.array(V), np.array(U), out, np.array(W)


def raster(v, uv, faces, px):
    """Position of the surface at each texel."""
    img = np.zeros((px[1], px[0], 4))
    for f in faces:
        for i in range(1, len(f) - 1):
            t = [f[0], f[i], f[i + 1]]
            p = np.array([[uv[b][0] * px[0], (1 - uv[b][1]) * px[1]] for _, b in t])
            q = np.array([v[a] for a, _ in t])
            lo, hi = np.floor(p.min(0) - 1).astype(int), np.ceil(p.max(0) + 1).astype(int)
            lo, hi = np.clip(lo, 0, np.array(px) - 1), np.clip(hi, 1, px)
            X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
            d = (p[1][1] - p[2][1]) * (p[0][0] - p[2][0]) + (p[2][0] - p[1][0]) * (p[0][1] - p[2][1])
            if abs(d) < 1e-9 or X.size == 0:
                continue
            a = ((p[1][1] - p[2][1]) * (X - p[2][0]) + (p[2][0] - p[1][0]) * (Y - p[2][1])) / d
            b = ((p[2][1] - p[0][1]) * (X - p[2][0]) + (p[0][0] - p[2][0]) * (Y - p[2][1])) / d
            c = 1 - a - b
            on = (a > -.08) & (b > -.08) & (c > -.08)
            at = a[..., None] * q[0] + b[..., None] * q[1] + c[..., None] * q[2]
            img[lo[1]:hi[1], lo[0]:hi[0]][on] = np.concatenate([at, np.ones_like(a)[..., None]], 2)[on]
    return img


if __name__ == "__main__":
    Bake(*sys.argv[1:5]).run()
