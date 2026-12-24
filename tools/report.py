#!/usr/bin/env python3
"""Play computer matches in parallel and compare them with real football.
Usage: tools/report.py [matches] [home level] [away level]"""
import json, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

matches, home, away = (sys.argv[1:] + ["24", "65", "65"][len(sys.argv) - 1:])[:3]
JOBS = 6
size = max(1, int(matches) // JOBS)

def shard(i):
    out = subprocess.run(["godot", "--headless", "--path", ".", "-s", "tools/sim_report.gd", "--",
                          str(size), home, away, str(1 + i * size)], capture_output=True, text=True)
    lines = [l for l in out.stdout.splitlines() if l.startswith("SUMS ")]
    errors = [l for l in (out.stdout + out.stderr).splitlines() if "SCRIPT ERROR" in l or "STUCK" in l]
    if errors or not lines:
        sys.exit("shard failed:\n" + "\n".join(errors or [out.stderr[-2000:]]))
    return json.loads(lines[0][5:])

with ThreadPoolExecutor(JOBS) as pool:
    parts = list(pool.map(shard, range(JOBS)))
n = sum(p["matches"] for p in parts)
total = {k: sum(p["sum"][k] for p in parts) for k in parts[0]["sum"]}
goals = [sum(p["goals"][t] for p in parts) for t in (0, 1)]
points = [sum(p["points"][t] for p in parts) for t in (0, 1)]
row = {k: v / n / 2 for k, v in total.items()}
row["goals"] = sum(goals) / n / 2
row["pass_pct"] = 100 * total["completed"] / total["passes"]
# A six-minute match with real-speed players cannot hold 90 minutes of passes. Shots and goals should match the real game.
TARGET = {"goals": (0.9, 2.0), "shots": (6, 15), "on_target": (2.5, 7), "xg": (0.8, 2.0), "pass_pct": (70, 88),
          "passes": (42, 108), "tackles": (4, 20), "fouls": (0.4, 3), "corners": (0.7, 6), "offsides": (0.2, 3), "saves": (1, 5)}
bad = 0
for k, (lo, hi) in TARGET.items():
    ok = lo <= row[k] <= hi
    bad += not ok
    print(f"{'ok  ' if ok else 'MISS'} {k:10} {row[k]:7.2f}   target {lo} to {hi}")
print(f"{n} matches, goals {goals}, points {points}, {1000 * sum(p['ms'] for p in parts) // sum(p['ticks'] for p in parts)} us/tick")
sys.exit(bad > 0 and home == away)
