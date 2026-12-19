#!/bin/bash
#
# make-studio-os-reel.sh — cuts the BSFJ Studio OS spotlight Reel (9:16) from
# a screen recording of The Network Beyond app: the title card, then the
# recording inside the phone window of studio-os-2-frame.png, then the vote
# card. The track is silent: add a sound in the Instagram app.
#
#   scripts/brand/make-studio-os-reel.sh RECORDING [OUT]
#   START=2 LENGTH=30 scripts/brand/make-studio-os-reel.sh ~/Desktop/studio-os.mov
#
# START is where to begin in the recording, in seconds (default 0). LENGTH is
# how much of it to use (default: the rest of it, up to 40 seconds). OUT
# defaults to branding/media/studio-os/studio-os-reel.mp4.
#
# Needs ffmpeg. Run `node scripts/brand/render-media.js studio-os` first if the
# cards changed. The window (x 194, y 232, 692 x 1500, corner radius 64)
# matches WIN in scripts/brand/render-media.js.
#
# © 2026 Bassam S Faraj Jr. All rights reserved.

set -euo pipefail
[ $# -ge 1 ] || { echo "usage: $0 RECORDING [OUT]" >&2; exit 2; }
[ -f "$1" ] || { echo "no such file: $1" >&2; exit 2; }
rec="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
case "${2:-}" in /*|"") out_arg="${2:-}" ;; *) out_arg="$(pwd)/$2" ;; esac
cd "$(dirname "$0")/../.."
dir=branding/media/studio-os
out="${out_arg:-$dir/studio-os-reel.mp4}"

start="${START:-0}"
total=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$rec")
len="${LENGTH:-$(awk -v t="$total" -v s="$start" 'BEGIN { d = t - s; if (d > 40) d = 40; printf "%.2f", d }')}"
awk -v d="$len" 'BEGIN { exit !(d >= 3) }' || { echo "the recording is too short after START: ${len}s" >&2; exit 2; }
title=2.6; vote=3.4; fade=0.5
x=194; y=232; w=692; h=1500; r=64

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Rounded-corner mask for the recording: white inside the window shape, black outside.
ffmpeg -y -loglevel error -f lavfi -i "color=c=white:s=${w}x${h}:d=1" -frames:v 1 \
  -vf "format=gray,geq=lum='if(gt(abs(X-W/2),W/2-$r)*gt(abs(Y-H/2),H/2-$r),if(lte(hypot(abs(X-W/2)-(W/2-$r),abs(Y-H/2)-(H/2-$r)),$r),255,0),255)'" \
  "$tmp/mask.png"

off1=$(awk -v a="$title" -v f="$fade" 'BEGIN { print a - f }')
off2=$(awk -v a="$title" -v l="$len" -v f="$fade" 'BEGIN { print a + l - 2 * f }')

ffmpeg -y -loglevel error \
  -loop 1 -framerate 30 -t "$title" -i "$dir/studio-os-1-title.png" \
  -loop 1 -framerate 30 -t "$len" -i "$dir/studio-os-2-frame.png" \
  -ss "$start" -t "$len" -i "$rec" \
  -loop 1 -framerate 30 -t "$len" -i "$tmp/mask.png" \
  -loop 1 -framerate 30 -t "$vote" -i "$dir/studio-os-3-vote.png" \
  -f lavfi -i anullsrc=r=44100:cl=stereo \
  -filter_complex "
    [0:v]scale=1080:1920,setsar=1,fps=30,format=yuv420p[t];
    [2:v]fps=30,scale=$w:$h:force_original_aspect_ratio=decrease,pad=$w:$h:(ow-iw)/2:(oh-ih)/2:color=0x070B0A,setsar=1,format=rgba[r0];
    [3:v]format=gray[m];
    [r0][m]alphamerge[r];
    [1:v]scale=1080:1920,setsar=1,fps=30,format=rgba[bg];
    [bg][r]overlay=$x:$y:shortest=1,format=yuv420p[mid];
    [4:v]scale=1080:1920,setsar=1,fps=30,format=yuv420p[e];
    [t][mid]xfade=transition=fade:duration=$fade:offset=$off1[a];
    [a][e]xfade=transition=fade:duration=$fade:offset=$off2[v]" \
  -map "[v]" -map 5:a -shortest \
  -c:v libx264 -profile:v high -crf 20 -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 128k -movflags +faststart "$out"
echo "wrote $out ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out") s)"
