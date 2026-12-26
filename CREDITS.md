# Credits

| What | Source | Terms |
| --- | --- | --- |
| Engine | [Godot 4.8](https://godotengine.org) | MIT |
| Bodies, faces, hair, clothes | [MakeHuman](https://static.makehumancommunity.org/assets/assetpacks.html) base mesh and system assets | CC0 |
| Player movement | [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/resources.php), plus hand-set poses | Free for research and commercial use |
| Type | Barlow and Barlow Condensed, by Jeremy Tribby | OFL, see `assets/fonts/OFL.txt` |
| Music, crowd, effects | Made for this game by `tools/bake/audio.py` | |

The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.

Every person, club and sponsor in the game is invented.

## Rebuild the assets

`assets/` is committed, so you only need this to change a face, a kit or a movement. Put the downloads in one folder:

| Path | Contents |
| --- | --- |
| `mhsrc/` | The MakeHuman source repository |
| `sys/` | The unpacked MakeHuman system assets pack, plus `mhsrc/makehuman/data/eyes/low-poly` copied to `sys/eyes_low` |
| `cmu/bvh/` | The BVH files named in `tools/bake/bake.py` |

```
tools/bake/run.sh <folder>                                              # players and movement
python3 tools/bake/people.py <folder>/mhsrc <folder>/sys <models>       # story characters
godot --path . -s tools/portraits.gd -- <models> assets/portraits
uv run --with numpy,scipy,soundfile tools/bake/audio.py assets/audio    # sound
```
