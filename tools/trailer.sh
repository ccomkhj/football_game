#!/bin/sh
# Film the trailer and write media/trailer.mp4, media/trailer.webp and media/poster.jpg.
# Usage: tools/trailer.sh <work folder>. Needs ffmpeg and uv.
cd "$(dirname "$0")/.." || exit 1
work=$1
[ -f "$work/music.wav" ] || uv run -q --with numpy,scipy,soundfile tools/bake/audio.py "$work/audio" "$work/music.wav" || exit 1
[ -n "$SKIP_FILM" ] || godot --path . --write-movie "$work/film.avi" --fixed-fps 60 -s tools/trailer.gd || exit 1
ffmpeg -v error -y -i "$work/film.avi" -i "$work/music.wav" -filter_complex \
  "[0:a]volume=0.5[g];[1:a]volume=0.9[m];[g][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]" \
  -map 0:v -map "[a]" -c:v libx264 -preset slow -crf 14 -r 30 -vf scale=1280:720:flags=lanczos -pix_fmt yuv420p \
  -c:a aac -b:a 256k -shortest "$work/master.mp4" || exit 1
# GitHub plays videos up to 10 MB on the file page, so aim just under it.
for pass in 1 2; do
  ffmpeg -v error -y -i "$work/master.mp4" -c:v libx264 -preset veryslow -b:v 1080k -pass $pass -passlogfile "$work/pass" \
    -c:a aac -b:a 112k -movflags +faststart media/trailer.mp4 || exit 1
done
# The README shows this short silent loop, which links to the video.
ffmpeg -v error -y -i "$work/master.mp4" -filter_complex \
  "[0:v]split=6[a][b][c][d][e][f];[a]trim=8.6:10.4,setpts=PTS-STARTPTS[a1];[b]trim=12.2:14,setpts=PTS-STARTPTS[b1];[c]trim=17.6:20.8,setpts=PTS-STARTPTS[c1];[d]trim=39:44.4,setpts=PTS-STARTPTS[d1];[e]trim=45.6:48,setpts=PTS-STARTPTS[e1];[f]trim=51.4:53.8,setpts=PTS-STARTPTS[f1];[a1][b1][c1][d1][e1][f1]concat=n=6:v=1,fps=12,scale=800:-1:flags=lanczos" \
  "$work/loop.mp4" || exit 1
rm -rf "$work/loop"; mkdir "$work/loop"
ffmpeg -v error -y -i "$work/loop.mp4" "$work/loop/%04d.png"
uv run -q --with pillow python3 -c "
import glob, sys
from PIL import Image
f = [Image.open(p).convert('RGB') for p in sorted(glob.glob(sys.argv[1] + '/loop/*.png'))]
f[0].save('media/trailer.webp', save_all=True, append_images=f[1:], duration=83, loop=0, quality=52, method=5)
" "$work"
ls -la media
