"""Writes a minimal binary glTF: one skeleton, skinned meshes, animations."""
import json
import struct

import numpy as np


class Glb:
    def __init__(self):
        self.blob = bytearray()
        self.doc = {"asset": {"version": "2.0", "generator": "hometown bake"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [],
                    "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "skins": [], "animations": []}

    def _acc(self, a, kind, comp, target=None, bounds=False):
        while len(self.blob) % 4:
            self.blob.append(0)
        raw = a.tobytes()
        view = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(raw)}
        if target:
            view["target"] = target
        self.blob += raw
        self.doc["bufferViews"].append(view)
        acc = {"bufferView": len(self.doc["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": kind}
        if bounds:
            b = a.reshape(len(a), -1)
            acc["min"], acc["max"] = b.min(0).tolist(), b.max(0).tolist()
        self.doc["accessors"].append(acc)
        return len(self.doc["accessors"]) - 1

    def skeleton(self, order, parents, heads):
        first = len(self.doc["nodes"])
        self.bone = {b: first + i for i, b in enumerate(order)}
        for b in order:
            at = heads[b] - (heads[parents[b]] if parents[b] else 0)
            self.doc["nodes"].append({"name": b, "translation": [float(x) for x in at],
                                      "children": [first + i for i, c in enumerate(order) if parents[c] == b]})
            if not self.doc["nodes"][-1]["children"]:
                del self.doc["nodes"][-1]["children"]
        inv = np.tile(np.eye(4, dtype=np.float32), (len(order), 1, 1))
        for i, b in enumerate(order):
            inv[i, 3, :3] = -heads[b]  # stored column-major
        self.doc["skins"].append({"joints": [self.bone[b] for b in order], "skeleton": first,
                                  "inverseBindMatrices": self._acc(inv.reshape(-1, 16), "MAT4", 5126)})
        self.doc["scenes"][0]["nodes"].append(first)

    def mesh(self, name, surfaces):
        """surfaces: [(material name, Mesh)]. Mesh.morphs may hold offsets by name; every surface then gets the same names."""
        morphs = sorted({k for _, m in surfaces for k in m.morphs})
        prims = []
        for mat, m in surfaces:
            top = np.argsort(-m.w, axis=1)[:, :4]
            w = np.take_along_axis(m.w, top, 1).astype(np.float32)
            w /= w.sum(1, keepdims=True)
            attr = {"POSITION": self._acc(m.v.astype(np.float32), "VEC3", 5126, 34962, True),
                    "NORMAL": self._acc(m.n.astype(np.float32), "VEC3", 5126, 34962),
                    "TEXCOORD_0": self._acc(m.uv.astype(np.float32), "VEC2", 5126, 34962),
                    "JOINTS_0": self._acc(top.astype(np.uint8), "VEC4", 5121, 34962),
                    "WEIGHTS_0": self._acc(w, "VEC4", 5126, 34962)}
            if m.uv2 is not None:
                attr["TEXCOORD_1"] = self._acc(m.uv2.astype(np.float32), "VEC2", 5126, 34962)
            if m.color is not None:
                attr["COLOR_0"] = self._acc(m.color.astype(np.float32), "VEC4", 5126, 34962)
            names = [x["name"] for x in self.doc["materials"]]
            if mat not in names:
                self.doc["materials"].append({"name": mat})
                names.append(mat)
            prims.append({"attributes": attr, "indices": self._acc(m.tri.astype(np.uint32).reshape(-1), "SCALAR", 5125, 34963),
                          "material": names.index(mat)})
            if morphs:
                prims[-1]["targets"] = [{"POSITION": self._acc(m.morphs.get(k, np.zeros_like(m.v)).astype(np.float32), "VEC3", 5126, 34962, True)} for k in morphs]
        self.doc["meshes"].append({"name": name, "primitives": prims})
        if morphs:
            self.doc["meshes"][-1].update(weights=[0.0] * len(morphs), extras={"targetNames": morphs})
        self.doc["nodes"].append({"name": name, "mesh": len(self.doc["meshes"]) - 1, "skin": 0})
        self.doc["scenes"][0]["nodes"].append(len(self.doc["nodes"]) - 1)

    def clip(self, name, fps, root, rots, order):
        """root: frames x 3, rots: frames x bones x 4 as xyzw."""
        t = self._acc((np.arange(len(root)) / fps).astype(np.float32), "SCALAR", 5126, None, True)
        a = {"name": name, "samplers": [], "channels": []}

        def add(node, path, data, kind):
            a["samplers"].append({"input": t, "output": self._acc(data.astype(np.float32), kind, 5126), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": node, "path": path}})
        add(self.bone[order[0]], "translation", root, "VEC3")
        for i, b in enumerate(order):
            add(self.bone[b], "rotation", rots[:, i], "VEC4")
        self.doc["animations"].append(a)

    def save(self, path):
        while len(self.blob) % 4:
            self.blob.append(0)
        self.doc["buffers"] = [{"byteLength": len(self.blob)}]
        for k in ("animations", "materials", "skins"):
            if not self.doc[k]:
                del self.doc[k]
        j = json.dumps(self.doc, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.blob)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
            f.write(struct.pack("<II", len(self.blob), 0x004E4942) + self.blob)
