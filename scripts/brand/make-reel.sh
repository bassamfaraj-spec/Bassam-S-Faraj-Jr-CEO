#!/bin/bash
#
# make-reel.sh — turns Story images into a 9:16 Reel: 3.4 seconds a frame,
# a slow push-in on each, cross-fades and a silent track (add a sound in the
# Instagram app). With no arguments it cuts the six "What's coming next"
# Stories (about 18 seconds); give an output file and two or more images to
# cut any other set, in that order.
#
#   scripts/brand/make-reel.sh            # writes branding/media/whats-next-reel.mp4
#   scripts/brand/make-reel.sh out.mp4 one.png two.png three.png
#
# Needs ffmpeg. Run scripts/brand/render-media.js first if the Stories changed.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail
cd "$(dirname "$0")/../.."
frames=102          # 3.4 s at 30 fps
fade=0.5
step=2.9            # 3.4 s per frame minus the fade

if [ "$#" -ge 3 ]; then
  out=$1; shift
  files=("$@")
elif [ "$#" -eq 0 ]; then
  dir=branding/media/stories
  out=branding/media/whats-next-reel.mp4
  files=()
  for i in 1 2 3 4 5 6; do files+=("$(ls "$dir"/whats-next-"$i"-*.png)"); done
else
  echo "usage: $0 [out.mp4 image1.png image2.png ...]" >&2; exit 2
fi
count=${#files[@]}

inputs=()
filters=""
for n in $(seq 0 $((count - 1))); do
  inputs+=(-i "${files[$n]}")
  filters+="[$n:v]scale=2160:3840,zoompan=z='1+0.05*on/$frames':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=$frames:s=1080x1920:fps=30,setsar=1,format=yuv420p[v$n];"
done
last="v0"
for k in $(seq 1 $((count - 1))); do
  offset=$(awk "BEGIN{print $k*$step}")
  label="x$k"; [ "$k" -eq $((count - 1)) ] && label="v"
  filters+="[$last][v$k]xfade=transition=fade:duration=$fade:offset=$offset[$label];"
  last="$label"
done

ffmpeg -y -loglevel error "${inputs[@]}" -f lavfi -i anullsrc=r=44100:cl=stereo \
  -filter_complex "${filters%;}" -map "[v]" -map "$count:a" -shortest \
  -c:v libx264 -profile:v high -crf 20 -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 128k -movflags +faststart "$out"
echo "wrote $out"
