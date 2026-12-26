"""Prints what each downloaded motion contains, for choosing clips. python3 analyse.py <makehuman> <assets> <bvh folder>"""
import glob, os, sys
import numpy as np
from human import ORDER, Source
from mocap import FPS, Bvh, best_cycle, face_forward, retarget
src = Source(sys.argv[1], sys.argv[2]); v = src.shape({}) * 0.1
heads, tails = src.skeleton(v)
for f in sorted(glob.glob(sys.argv[3] + "/*.bvh")):
    b = Bvh(f); h, g = retarget(b, heads, tails)
    sp = np.linalg.norm(np.diff(h[:, [0, 2]], axis=0), axis=1) * FPS
    toe = g[:, ORDER.index("shin.R")] @ np.array([0, -1.0, 0]); toel = g[:, ORDER.index("shin.L")] @ np.array([0, -1.0, 0])
    kv = np.linalg.norm(np.gradient(toe, axis=0), axis=1) * FPS; kl = np.linalg.norm(np.gradient(toel, axis=0), axis=1) * FPS
    line = f"{os.path.basename(f):12} {len(h)/FPS:5.1f}s speed mean {sp.mean():.1f} max {sp.max():.1f} hipY {h[:,1].min():.2f}-{h[:,1].max():.2f} R swing {kv.max():.0f}@{kv.argmax()/FPS:.2f} L {kl.max():.0f}@{kl.argmax()/FPS:.2f}"
    print(line)
