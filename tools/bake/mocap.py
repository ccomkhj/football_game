"""Turns CMU motion capture and hand-set poses into clips for the game skeleton.

Every bone of the game skeleton rests with no rotation, so a clip stores the change in
direction from the rest pose. Forward is +Z, the left hand is at +X.
"""
import numpy as np
from human import BONES, ORDER, between
from scipy.spatial.transform import Rotation as R
from scipy.spatial.transform import Slerp

FPS = 30
SOURCE = {"hips": "Hips", "spine": "Spine", "chest": "Spine1", "neck": "Neck", "head": "Head"}
CHILD = {}
for _s, _n in (("L", "Left"), ("R", "Right")):
    SOURCE.update({f"clavicle.{_s}": f"{_n}Shoulder", f"upper_arm.{_s}": f"{_n}Arm", f"forearm.{_s}": f"{_n}ForeArm", f"hand.{_s}": f"{_n}Hand",
                   f"thigh.{_s}": f"{_n}UpLeg", f"shin.{_s}": f"{_n}Leg", f"foot.{_s}": f"{_n}Foot", f"toe.{_s}": f"{_n}ToeBase"})
    CHILD.update({f"upper_arm.{_s}": f"{_n}ForeArm", f"forearm.{_s}": f"{_n}Hand", f"thigh.{_s}": f"{_n}Leg", f"shin.{_s}": f"{_n}Foot"})


class Bvh:
    def __init__(self, path):
        self.names, self.parent, self.offset, self.channels = [], [], [], []
        lines = open(path).read().split("\n")
        stack, i, skip = [], 0, False
        while not lines[i].startswith("MOTION"):
            p = lines[i].split()
            if p and p[0] in ("ROOT", "JOINT"):
                self.names.append(p[1])
                self.parent.append(stack[-1] if stack else -1)
                stack.append(len(self.names) - 1)
            elif p and p[0] == "End":
                skip = True
                stack.append(-9)
            elif p and p[0] == "OFFSET" and not skip:
                self.offset.append([float(x) for x in p[1:]])
            elif p and p[0] == "CHANNELS":
                self.channels.append(p[2:])
            elif p and p[0] == "}":
                if stack.pop() == -9:
                    skip = False
            i += 1
        self.dt = float(lines[i + 2].split()[-1])
        self.data = np.array([[float(x) for x in row.split()] for row in lines[i + 3:] if row.strip()])
        self.offset = np.array(self.offset)
        self.solve()

    def solve(self):
        n, f = len(self.names), len(self.data)
        self.rot = np.zeros((f, n, 3, 3))
        self.pos = np.zeros((f, n, 3))
        c = 0
        for j in range(n):
            ch = self.channels[j]
            block = self.data[:, c:c + len(ch)]
            c += len(ch)
            rot = [k for k, x in enumerate(ch) if "rotation" in x]
            order = "".join(ch[k][0] for k in rot)
            local = R.from_euler(order.upper(), block[:, rot], degrees=True).as_matrix()
            p = self.parent[j]
            if p < 0:
                self.rot[:, j] = local
                self.pos[:, j] = block[:, :3]
            else:
                self.rot[:, j] = self.rot[:, p] @ local
                self.pos[:, j] = self.pos[:, p] + self.rot[:, p] @ self.offset[j]


def retarget(bvh, heads, tails, start=None, end=None):
    """Global rotation of every game bone per frame, plus hip positions in metres."""
    ix = {b: bvh.names.index(s) for b, s in SOURCE.items()}
    src_leg = np.linalg.norm(bvh.offset[bvh.names.index("LeftLeg")]) + np.linalg.norm(bvh.offset[bvh.names.index("LeftFoot")])
    our_leg = np.linalg.norm(heads["shin.L"] - heads["thigh.L"]) + np.linalg.norm(heads["foot.L"] - heads["shin.L"])
    step = max(1, round(1 / FPS / bvh.dt))
    a = 1 if start is None else int(start / bvh.dt) + 1
    z = len(bvh.data) if end is None else int(end / bvh.dt) + 1
    fr = np.arange(a, min(z, len(bvh.data)), step)
    g = np.zeros((len(fr), len(ORDER), 3, 3))
    for k, b in enumerate(ORDER):
        rest = bvh.rot[0, ix[b]]
        align = np.eye(3)
        if b in CHILD:
            c = bvh.names.index(CHILD[b])
            align = between(tails[b] - heads[b], bvh.pos[0, c] - bvh.pos[0, ix[b]])
        elif b.startswith("hand"):
            align = None
        if align is None:  # hands follow the forearm's correction
            align = g_align[f"forearm.{b[-1]}"]
        else:
            g_align[b] = align
        g[:, k] = bvh.rot[fr, ix[b]] @ rest.T @ align
    hips = bvh.pos[fr, 0] * (our_leg / src_leg)
    return hips, g


g_align = {}


def ankle_heights(hips, g, heads):
    """Heights of heel and toe points over the clip, for planting the feet."""
    out = []
    for s in "LR":
        p = hips.copy()
        chain = ["hips", f"thigh.{s}", f"shin.{s}", f"foot.{s}", f"toe.{s}"]
        for a, b in zip(chain, chain[1:]):
            p = p + g[:, ORDER.index(a)] @ (heads[b] - heads[a])
            if b.startswith("foot"):
                out.append(p[:, 1] - heads[b][1])
        out.append(p[:, 1] - heads[f"toe.{s}"][1])
    return np.array(out)


def face_forward(hips, g, lock=False):
    """Turn the clip so it travels, or looks, along +Z."""
    if lock:
        fwd = g[:, 0] @ np.array([0, 0, 1.0])
        d = fwd.mean(0)
    else:
        d = hips[-1] - hips[0]
    a = -np.arctan2(d[0], d[2])
    turn = R.from_euler("y", a).as_matrix()
    return hips @ turn.T, turn @ g


def smooth_loop(hips, g, period, at):
    """Cut one cycle of `period` frames from `at` and blend its end into its start."""
    n, blend = period, max(3, period // 4)
    q = R.from_matrix(g[at:at + n + blend].reshape(-1, 3, 3)).as_quat().reshape(-1, len(ORDER), 4)
    h = hips[at:at + n + blend].copy()
    travel = h[n] - h[0]
    line = np.linspace(0, 1, n + 1)[:, None] * travel
    speed = np.linalg.norm(travel[[0, 2]]) / (n / FPS)
    h[:n + 1] -= line * [1, 0, 1]
    h[n + 1:] -= (travel + travel / n * np.arange(1, blend)[:, None]) * [1, 0, 1]
    out_q, out_h = q[:n].copy(), h[:n].copy()
    for i in range(blend):
        k = i / blend
        k = k * k * (3 - 2 * k)
        for b in range(len(ORDER)):
            out_q[i, b] = mix(q[n + i, b], q[i, b], k)
        out_h[i] = h[n + i] * (1 - k) + h[i] * k
    out_q = np.concatenate([out_q, out_q[:1]])
    out_h = np.concatenate([out_h, out_h[:1]])
    out_h[:, [0, 2]] -= out_h[:, [0, 2]].mean(0)
    return out_h, R.from_quat(out_q.reshape(-1, 4)).as_matrix().reshape(-1, len(ORDER), 3, 3), speed


def mix(a, b, k):
    if a @ b < 0:
        b = -b
    q = a * (1 - k) + b * k
    return q / np.linalg.norm(q)


def best_cycle(g, lo, hi):
    """Find the start and length whose ends match best, by leg directions."""
    legs = [ORDER.index(f"{b}.{s}") for b in ("thigh", "shin", "upper_arm") for s in "LR"]
    f = (g[:, legs] @ np.array([0, 1.0, 0.2])).reshape(len(g), -1)
    v = np.gradient(f, axis=0) * 3
    f = np.concatenate([f, v], 1)
    best = (1e9, 0, lo)
    for n in range(lo, hi):
        for a in range(2, len(g) - n - n // 4 - 1):
            d = np.linalg.norm(f[a] - f[a + n]) + np.linalg.norm(f[a + 2] - f[a + n + 2])
            if d < best[0]:
                best = (d, a, n)
    return best[1], best[2], best[0]


def to_local(g):
    """Global rotations to parent-relative quaternions, kept on one side of the sphere."""
    out = np.zeros((len(g), len(ORDER), 4))
    for i, b in enumerate(ORDER):
        p = BONES[b][0]
        m = g[:, i] if p is None else np.swapaxes(g[:, ORDER.index(p)], 1, 2) @ g[:, i]
        q = R.from_matrix(m).as_quat()
        for k in range(1, len(q)):
            if q[k] @ q[k - 1] < 0:
                q[k] = -q[k]
        out[:, i] = q
    return out


def phase_shift(hips, g):
    """Start every gait with the left thigh swinging forward through vertical, so gaits blend in step."""
    k = ORDER.index("thigh.L")
    z = (g[:-1, k] @ np.array([0, -1.0, 0]))[:, 2]
    z = z - z.mean()
    n = len(z)
    c = [i for i in range(n) if z[i] <= 0 < z[(i + 1) % n]]
    at = max(c, key=lambda i: z[(i + 3) % n] - z[i])
    roll = lambda a: np.concatenate([np.roll(a[:-1], -at, 0), np.roll(a[:-1], -at, 0)[:1]])
    return roll(hips), roll(g)


class Poser:
    """Hand-set key poses. Limbs are given as directions, the trunk as pitch, yaw and roll in degrees."""

    def __init__(self, heads, tails):
        self.heads = heads
        self.dir = {b: (tails[b] - heads[b]) for b in ORDER}

    def pose(self, hip=(0, None, 0), body=(0, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), **limbs):
        """limbs: arm_l=(upper, lower) and leg_l=(thigh, shin[, foot pitch]) as direction vectors in body space."""
        e = lambda a: R.from_euler("yxz", [a[1], a[0], a[2]], degrees=True).as_matrix()
        g = {"hips": e(body)}
        g["spine"] = g["hips"] @ e(spine)
        g["chest"] = g["spine"] @ e(chest)
        g["neck"] = g["chest"] @ e(np.array(head) * 0.5)
        g["head"] = g["neck"] @ e(np.array(head) * 0.5)
        for s in "LR":
            m = 1 if s == "L" else -1
            up, low = limbs.get(f"arm_{s.lower()}", ((0.25 * m, -1, 0.05), (0.15 * m, -1, 0.25)))
            g[f"clavicle.{s}"] = g["chest"] @ (np.eye(3) if up[1] < 0.2 else R.from_euler("z", 22 * m * min(1.0, up[1]), degrees=True).as_matrix())
            g[f"upper_arm.{s}"] = g["chest"] @ between(self.dir[f"upper_arm.{s}"], np.array(up, float))
            g[f"forearm.{s}"] = g["chest"] @ between(self.dir[f"forearm.{s}"], np.array(low, float))
            g[f"hand.{s}"] = g[f"forearm.{s}"]
            leg = limbs.get(f"leg_{s.lower()}", ((0.08 * m, -1, 0.02), (0.04 * m, -1, -0.02)))
            g[f"thigh.{s}"] = g["hips"] @ between(self.dir[f"thigh.{s}"], np.array(leg[0], float))
            g[f"shin.{s}"] = g["hips"] @ between(self.dir[f"shin.{s}"], np.array(leg[1], float))
            g[f"foot.{s}"] = g[f"shin.{s}"] @ e((leg[2] if len(leg) > 2 else 0, 0, 0))
            g[f"toe.{s}"] = g[f"foot.{s}"]
        m = np.array([g[b] for b in ORDER])
        h = np.array([hip[0], self.heads["hips"][1] if hip[1] is None else hip[1], hip[2]], float)
        return h, m

    def clip(self, keys, loop=False):
        """keys: [(time, pose)]. Eased between keys."""
        t = np.array([k[0] for k in keys], float)
        n = int(round(t[-1] * FPS)) + 1
        at = np.linspace(0, t[-1], n)
        seg = np.clip(np.searchsorted(t, at, "right") - 1, 0, len(t) - 2)
        k = (at - t[seg]) / (t[seg + 1] - t[seg])
        k = k * k * (3 - 2 * k)
        soft = t[seg] + k * (t[seg + 1] - t[seg])
        h = np.stack([np.interp(soft, t, [p[0][i] for _, p in keys]) for i in range(3)], 1)
        g = np.zeros((n, len(ORDER), 3, 3))
        for b in range(len(ORDER)):
            g[:, b] = Slerp(t, R.from_matrix(np.array([p[1][b] for _, p in keys])))(soft).as_matrix()
        return h, g
