#!/usr/bin/env bash
# encode.sh: bash twin of encode.ps1 (same outputs and budgets) plus two extras:
#   LOOP_XFADE=0.5  bakes a seamless loop for ambient clips (tail crossfades into head)
#   TRIM=3          keeps only the first N seconds (intro/ambient)
#   DENOISE=1       light hqdn3d before a sequence encode (grainy clips compress ~30% smaller)
# Usage: scripts/media/encode.sh <in.mp4> <ambient|intro|sequence> <name> [width=1280] [fps=12] [quality=70] [out=static/media]
set -euo pipefail
IN=$1; PAT=$2; NAME=$3; W=${4:-1280}; FPS=${5:-12}; Q=${6:-70}; OUT=${7:-static/media}
mkdir -p "$OUT"; B="$OUT/$NAME"; SC="scale='min($W,iw)':-2"
mb() { du -cb "$@" | tail -1 | awk '{printf "%.2f", $1/1048576}'; }
case $PAT in
  ambient|intro)
    VF="$SC"; T=(); [ -n "${TRIM:-}" ] && T=(-t "$TRIM")
    if [ -n "${LOOP_XFADE:-}" ]; then
      D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$IN"); X=$LOOP_XFADE
      OFF=$(awk "BEGIN{print $D-2*$X}")
      FC="[0:v]split[a][b];[a]trim=start=$X,setpts=PTS-STARTPTS[body];[b]trim=0:$X,setpts=PTS-STARTPTS[head];[body][head]xfade=transition=fade:duration=$X:offset=$OFF,$SC[v]"
      ffmpeg -v error -y -i "$IN" -an -filter_complex "$FC" -map "[v]" -c:v libx264 -crf 26 -preset slow -pix_fmt yuv420p -movflags +faststart "$B.mp4"
      ffmpeg -v error -y -i "$IN" -an -filter_complex "$FC" -map "[v]" -c:v libvpx-vp9 -b:v 0 -crf 36 -row-mt 1 "$B.webm"
    else
      ffmpeg -v error -y -i "$IN" "${T[@]}" -an -vf "$VF" -c:v libx264 -crf 26 -preset slow -pix_fmt yuv420p -movflags +faststart "$B.mp4"
      ffmpeg -v error -y -i "$IN" "${T[@]}" -an -vf "$VF" -c:v libvpx-vp9 -b:v 0 -crf 36 -row-mt 1 "$B.webm"
    fi
    ffmpeg -v error -y -i "$B.mp4" -vf "$SC" -frames:v 1 -q:v 3 "$B-poster.jpg"
    if [ "$PAT" = intro ]; then ffmpeg -v error -y -sseof -0.1 -i "$B.mp4" -frames:v 1 -update 1 -q:v 3 "$B-still.jpg"
    else ffmpeg -v error -y -ss 2 -i "$B.mp4" -frames:v 1 -q:v 3 "$B-still.jpg"; fi
    echo "$NAME.mp4 $(mb "$B.mp4") MB | $NAME.webm $(mb "$B.webm") MB | budget 2.5 MB"
    ;;
  sequence)
    rm -rf "$B"; mkdir -p "$B"
    ffmpeg -v error -y -i "$IN" -an -vf "fps=$FPS,${DENOISE:+hqdn3d=2:1.5:4:3,}$SC" -c:v libwebp -quality "$Q" -compression_level 6 "$B/f_%03d.webp"
    N=$(ls "$B"/f_*.webp | wc -l); IFS=, read -r WW HH < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$B/f_001.webp")
    printf '{\n  "count": %d,\n  "width": %d,\n  "height": %d,\n  "fps": %d,\n  "pattern": "f_%%03d.webp (1-based)",\n  "source": "%s"\n}\n' "$N" "$WW" "$HH" "$FPS" "$(basename "$IN")" > "$B/manifest.json"
    BUD=5; [ "$W" -le 800 ] && BUD=3
    echo "$NAME sequence: $N frames ${WW}x$HH, $(mb "$B"/f_*.webp) MB | budget $BUD MB"
    ;;
  *) echo "unknown pattern $PAT"; exit 1;;
esac
