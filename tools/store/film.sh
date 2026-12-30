#!/bin/bash
# Films the app for Google Play (wide) and for TikTok, Facebook and Shorts (tall).
#   tools/store/film.sh OUT        needs flutter, ffmpeg, pdftoppm and python3 with numpy
# Four runs film a quarter each at the same time. The sound comes from music.py.
set -euo pipefail
cd "$(dirname "$0")/../.."
out=$(realpath -m "$1") frames=1800 part=450
mkdir -p "$out/work/paper"
[ -f "$out/work/paper/p-10.png" ] || pdftoppm -scale-to-x 900 -scale-to-y -1 -png files/bac/bac_2023_math_se_merged.pdf "$out/work/paper/p"
for shape in ${SHAPES:-wide tall}; do
  work="$out/work/$shape"
  mkdir -p "$work"
  : > "$work/list.txt"
  pids=()
  for i in 0 1 2 3; do
    echo "file 'part$i.mp4'" >> "$work/list.txt"
    SHAPE=$shape OUT="$work/part$i.mp4" PAPER="$out/work/paper" FROM=$((i * part)) TO=$((i * part + part)) \
      flutter test --no-pub tools/store/video_test.dart > "$work/part$i.log" 2>&1 &
    pids+=($!)
    sleep 4 # one after the other, or they disturb each other while compiling
  done
  for p in "${pids[@]}"; do wait "$p" || { cat "$work"/part?.log; exit 1; }; done
  python3 tools/store/music.py "$work/sounds.json" "$work/music.wav"
  loud=$(ffmpeg -hide_banner -nostats -i "$work/music.wav" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
  value() { echo "$loud" | sed -n "s/.*\"$1\" : \"\(.*\)\".*/\1/p"; }
  ffmpeg -y -loglevel error -f concat -safe 0 -i "$work/list.txt" -i "$work/music.wav" -frames:v $frames \
    -af "loudnorm=I=-14:TP=-1.5:LRA=11:linear=true:measured_I=$(value input_i):measured_TP=$(value input_tp):measured_LRA=$(value input_lra):measured_thresh=$(value input_thresh):offset=$(value target_offset),aresample=48000" \
    -c:v libx264 -preset slow -crf 17 -profile:v high -pix_fmt yuv420p -g 60 -bf 2 -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
    -c:a aac -b:a 256k -movflags +faststart "$out/study-dz-$shape.mp4"
done
