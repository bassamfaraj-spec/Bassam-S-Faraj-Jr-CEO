#!/bin/bash
#
# make-reel.sh — turns the six "What's coming next" Stories into a 9:16 Reel
# (about 18 seconds, slow push-in on each frame, cross-fades, silent track:
# add a sound in the Instagram app).
#
#   scripts/brand/make-reel.sh            # writes branding/media/whats-next-reel.mp4
#
# Needs ffmpeg. Run scripts/brand/render-media.js first if the Stories changed.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail
cd "$(dirname "$0")/../.."
dir=branding/media/stories
out=branding/media/whats-next-reel.mp4
frames=102          # 3.4 s at 30 fps
fade=0.5
step=2.9            # 3.4 s per frame minus the fade

inputs=()
filters=""
for i in 1 2 3 4 5 6; do
  file=$(ls "$dir"/whats-next-"$i"-*.png)
  inputs+=(-i "$file")
  n=$((i - 1))
  filters+="[$n:v]scale=2160:3840,zoompan=z='1+0.05*on/$frames':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$frames:s=1080x1920:fps=30,setsar=1,format=yuv420p[v$n];"
done
last="v0"
for k in 1 2 3 4 5; do
  offset=$(awk "BEGIN{print $k*$step}")
  label="x$k"; [ "$k" -eq 5 ] && label="v"
  filters+="[$last][v$k]xfade=transition=fade:duration=$fade:offset=$offset[$label];"
  last="$label"
done

ffmpeg -y -loglevel error "${inputs[@]}" -f lavfi -i anullsrc=r=44100:cl=stereo \
  -filter_complex "${filters%;}" -map "[v]" -map 6:a -shortest \
  -c:v libx264 -profile:v high -crf 20 -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 128k -movflags +faststart "$out"
echo "wrote $out"
