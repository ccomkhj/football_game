"""Reads MakeHuman CC0 data and builds fitted, weighted meshes for the game skeleton."""
import json
import os
from functools import lru_cache

import numpy as np

SCALE = 0.1  # MakeHuman works in decimetres

# Game bone: (parent, joint it starts at, joint it points to, MakeHuman bones it takes weights from)
BONES = {
    "hips": (None, "root____head", "spine05____tail", ["root", "pelvis.L", "pelvis.R", "spine05"]),
    "spine": ("hips", "spine04____head", "spine03____tail", ["spine04", "spine03"]),
    "chest": ("spine", "spine02____head", "spine01____tail", ["spine02", "spine01", "breast.L", "breast.R"]),
    "neck": ("chest", "neck01____head", "neck03____tail", ["neck01", "neck02", "neck03"]),
    "head": ("neck", "head____head", "head____tail", None),
}
for _s in "LR":
    BONES.update({
        f"clavicle.{_s}": ("chest", f"clavicle.{_s}____head", f"clavicle.{_s}____tail", [f"clavicle.{_s}"]),
        f"upper_arm.{_s}": (f"clavicle.{_s}", f"upperarm01.{_s}____head", f"upperarm02.{_s}____tail",
                            [f"shoulder01.{_s}", f"upperarm01.{_s}", f"upperarm02.{_s}"]),
        f"forearm.{_s}": (f"upper_arm.{_s}", f"lowerarm01.{_s}____head", f"lowerarm02.{_s}____tail",
                          [f"lowerarm01.{_s}", f"lowerarm02.{_s}"]),
        f"hand.{_s}": (f"forearm.{_s}", f"wrist.{_s}____head", f"finger3-1.{_s}____head", ["wrist", "metacarpal", "finger"]),
        f"thigh.{_s}": ("hips", f"upperleg01.{_s}____head", f"upperleg02.{_s}____tail", [f"upperleg01.{_s}", f"upperleg02.{_s}"]),
        f"shin.{_s}": (f"thigh.{_s}", f"lowerleg01.{_s}____head", f"lowerleg02.{_s}____tail", [f"lowerleg01.{_s}", f"lowerleg02.{_s}"]),
        f"foot.{_s}": (f"shin.{_s}", f"foot.{_s}____head", f"toe3-1.{_s}____head", [f"foot.{_s}"]),
        f"toe.{_s}": (f"foot.{_s}", f"toe3-1.{_s}____head", f"toe3-3.{_s}____tail", ["toe"]),
    })
ORDER = list(BONES)


def _game_bone(name):
    for b, (_, _, _, src) in BONES.items():
        if src and name in src:
            return b
    side = name[-1]
    if name.startswith(("wrist", "metacarpal", "finger")):
        return f"hand.{side}"
    if name.startswith("toe"):
        return f"toe.{side}"
    return "head"


def read_obj(path):
    v, vt, faces, group = [], [], [], ""
    for line in open(path):
        if line.startswith("v "):
            v.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("vt "):
            vt.append([float(x) for x in line.split()[1:3]])
        elif line.startswith("g "):
            group = line[2:].strip()
        elif line.startswith("f "):
            c = [[int(i or 1) - 1 for i in (p.split("/") + [""])[:2]] for p in line.split()[1:]]
            faces.append((group, c))
    return np.array(v), np.array(vt) if vt else np.zeros((1, 2)), faces


class Source:
    """The MakeHuman base mesh, its targets and its skin weights."""

    def __init__(self, makehuman, assets):
        self.data = os.path.join(makehuman, "makehuman", "data")
        self.assets = assets
        self.base, self.uv, self.faces = read_obj(f"{self.data}/3dobjs/base.obj")
        self.rig = json.load(open(f"{self.data}/rigs/default.mhskel"))
        raw = json.load(open(f"{self.data}/rigs/default_weights.mhw"))["weights"]
        self.weights = np.zeros((len(self.base), len(ORDER)))
        for name, pairs in raw.items():
            col = ORDER.index(_game_bone(name))
            for i, w in pairs:
                self.weights[i, col] += w
        self.fingers = {n: pairs for n, pairs in raw.items() if n.startswith("finger")}
        total = self.weights.sum(1, keepdims=True)
        self.weights /= np.where(total > 0, total, 1)

    @lru_cache(None)
    def target(self, name):
        d = np.zeros_like(self.base)
        for line in open(f"{self.data}/targets/{name}.target"):
            if line[0] != "#" and line.strip():
                i, x, y, z = line.split()
                d[int(i)] = float(x), float(y), float(z)
        return d

    def shape(self, mix):
        """Base mesh plus a weighted sum of targets."""
        v = self.base.copy()
        for name, w in mix.items():
            v += self.target(name) * w
        return v

    def joint(self, verts, name):
        return verts[self.rig["joints"][name]].mean(0)

    def curl_fingers(self, verts, degrees=22.0):
        """Relax the flat hands of the rest pose."""
        out = verts.copy()
        for side, sign in (("L", 1.0), ("R", -1.0)):
            for f in range(2, 6):
                for j in range(3, 0, -1):
                    pivot = self.joint(out, f"finger{f}-{j}.{side}____head")
                    along = self.joint(out, f"finger{f}-{j}.{side}____tail") - pivot
                    across = self.joint(out, f"finger5-1.{side}____head") - self.joint(out, f"finger2-1.{side}____head")
                    axis = across / np.linalg.norm(across) * sign
                    r = rotation(axis, np.radians(degrees) * -sign)
                    # The palm faces the thigh, so the tip must move towards the body.
                    if ((r @ along) - along)[0] * sign > 0:
                        r = r.T
                    w = np.zeros(len(out))
                    for k in range(j, 4):
                        for i, x in self.fingers[f"finger{f}-{k}.{side}"]:
                            w[i] += x
                    for k in range(j, 4):  # carry the joint markers along
                        for end in ("head", "tail"):
                            w[self.rig["joints"][f"finger{f}-{k}.{side}____{end}"]] = 1.0
                    w = np.clip(w, 0, 1)[:, None]
                    out = out * (1 - w) + ((out - pivot) @ r.T + pivot) * w
        return out

    def skeleton(self, verts):
        return {b: self.joint(verts, spec[1]) for b, spec in BONES.items()}, {b: self.joint(verts, spec[2]) for b, spec in BONES.items()}

    def fit(self, folder, verts):
        """Place a clothing or hair asset on a body. Returns vertices, uvs, faces and bone weights."""
        path = os.path.join(self.assets, folder)
        name = [f for f in os.listdir(path) if f.endswith(".mhclo")][0]
        scale, rows, on = np.ones(3), [], False
        obj = None
        for line in open(os.path.join(path, name), encoding="utf-8"):
            p = line.split()
            if not p or line[0] == "#":
                continue
            if p[0] == "obj_file":
                obj = p[1]
            elif p[0] in ("x_scale", "y_scale", "z_scale"):
                k = "xyz".index(p[0][0])
                scale[k] = abs(verts[int(p[1])][k] - verts[int(p[2])][k]) / float(p[3])
            elif p[0] == "verts":
                on = True
            elif on:
                if p[0] == "delete_verts":
                    on = False
                elif not p[0].isdigit():
                    continue
                elif len(p) >= 9:
                    rows.append(([int(x) for x in p[:3]], [float(x) for x in p[3:6]], [float(x) for x in p[6:9]]))
                else:
                    rows.append(([int(p[0])] * 3, [1.0, 0.0, 0.0], [0.0] * 3))
        idx = np.array([r[0] for r in rows])
        bary = np.array([r[1] for r in rows])
        off = np.array([r[2] for r in rows])
        v = (verts[idx] * bary[..., None]).sum(1) + off * scale
        w = np.clip((self.weights[idx] * bary[..., None]).sum(1), 0, None)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        _, uv, faces = read_obj(os.path.join(path, obj))
        assert len(v) == len(read_obj(os.path.join(path, obj))[0]), folder
        return v, uv, [f for _, f in faces], w


def rotation(axis, angle):
    x, y, z = axis
    c, s, t = np.cos(angle), np.sin(angle), 1 - np.cos(angle)
    return np.array([[t * x * x + c, t * x * y - s * z, t * x * z + s * y],
                     [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
                     [t * x * z - s * y, t * y * z + s * x, t * z * z + c]])


def between(a, b):
    """The smallest rotation that turns direction a into direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    n = np.linalg.norm(axis)
    if n < 1e-8:
        return np.eye(3)
    return rotation(axis / n, np.arctan2(n, a @ b))


class Mesh:
    """Triangles with split vertices, ready to export."""

    def __init__(self, v, uv, faces, w, color=None):
        self.key, index, self.tri = {}, [], []
        for f in faces:
            ids = []
            for a, b in f:
                if (a, b) not in self.key:
                    self.key[(a, b)] = len(index)
                    index.append((a, b))
                ids.append(self.key[(a, b)])
            self.tri += [(ids[0], ids[i], ids[i + 1]) for i in range(1, len(ids) - 1)]
        index = np.array(index)
        self.tri = np.array(self.tri)
        self.v = v[index[:, 0]]
        self.uv = uv[index[:, 1]].copy()
        self.uv[:, 1] = 1 - self.uv[:, 1]
        self.w = w[index[:, 0]]
        self.color = None if color is None else color[index[:, 0]]
        used = np.unique([a for f in faces for a, _ in f])
        n = vertex_normals(v, [[a for a, _ in f] for f in faces])
        self.n = n[index[:, 0]]
        self.src = index[:, 0]
        self.uv2 = None
        self.morphs = {}
        assert len(used) > 0


def vertex_normals(v, faces):
    n = np.zeros_like(v)
    for f in faces:
        for i in range(1, len(f) - 1):
            c = np.cross(v[f[i]] - v[f[0]], v[f[i + 1]] - v[f[0]])
            for k in (f[0], f[i], f[i + 1]):
                n[k] += c
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def components(count, faces):
    p = list(range(count))

    def root(a):
        while p[a] != a:
            p[a] = p[p[a]]
            a = p[a]
        return a
    for f in faces:
        for a, _ in f[1:]:
            p[root(a)] = root(f[0][0])
    out = {}
    for f in faces:
        out.setdefault(root(f[0][0]), []).append(f)
    return list(out.values())


UNIT = "expression/units/caucasian/"
FACES = {
    "blink": {"eye-left-closure": 1, "eye-right-closure": 1},
    "smile": {"mouth-corner-puller": .8, "mouth-part-later": .25, "eye-left-slit": .3, "eye-right-slit": .3},
    "talk": {"mouth-open": .45, "mouth-part-later": .2},
    "worry": {"eyebrows-left-inner-up": .9, "eyebrows-right-inner-up": .9, "mouth-depression": .5},
}


def calm(brow):
    """The source eyebrows all frown. Lift the inner ends until the face rests."""
    x = np.abs(brow.v[:, 0] - brow.v[:, 0].mean())
    k = np.clip(1 - (x - x.min()) / (np.ptp(x) + 1e-9), 0, 1)
    brow.v[:, 1] += .0024 * k - .0005
    return brow


def round_iris(eyes):
    """The low-poly eyes bend their texture until the pupil looks square. Project it straight from the front instead."""
    for side in (1, -1):
        on = eyes.v[:, 0] * side > 0
        p = eyes.v[on]
        middle, radius = (p.min(0) + p.max(0)) / 2, np.ptp(p[:, 1]) / 2
        # In eyes.jpg one eye sits at 147, 363 of 512, with an iris 58 wide from the middle: half the eyeball.
        eyes.uv[on] = np.array([147, 363]) / 512 + (p - middle)[:, :2] / radius * [1, -1] * 116 / 512
    return eyes
