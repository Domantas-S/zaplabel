#!/bin/bash
# Usage: make-clips.sh FOLDER [TASK]
# Makes a small dataset of sounds and videos. TASK is segments unless given, or classify. Needs ffmpeg.
# The strip on top of film.webm shows the frame number as 12 black or white blocks, lowest bit on the left,
# so a test can read which frame is on screen. The sound in talk.wav and talk.mp3 is loud for one second,
# quiet for the next, and so on.
set -euo pipefail
out=${1:?folder}
task=${2:-segments}
mkdir -p "$out/clips"
cat > "$out/zaplabel.json" <<JSON
{
  "name": "crossing-videos",
  "task": "$task",
  "items": "items.jsonl",
  "question": "What is it",
  "transcribe": true,
  "labels": [{ "name": "Bus" }, { "name": "Cyclist" }, { "name": "Crossing" }]
}
JSON
cat > "$out/items.jsonl" <<JSONL
{"id":"film","video":"clips/film.webm"}
{"id":"talk","audio":"clips/talk.wav"}
{"id":"song","audio":"clips/talk.mp3"}
{"id":"phone","video":"clips/phone.mp4"}
{"id":"broken","video":"clips/broken.webm"}
{"id":"gone","audio":"clips/gone.wav"}
JSONL
ff() { ffmpeg -hide_banner -loglevel error -y "$@"; }
ff -f lavfi -i "testsrc2=s=640x360:r=30:d=48" -f lavfi -i "sine=440:d=48" \
   -f lavfi -i "color=black:s=12x1:r=30:d=48,format=gray,geq=lum='255*mod(floor(N/pow(2,X)),2)',scale=640:40:flags=neighbor" \
   -filter_complex "[0][2]overlay=0:0,format=yuv420p[v]" -map "[v]" -map 1:a \
   -c:v libvpx -b:v 2M -g 60 -deadline realtime -cpu-used 8 -c:a libopus "$out/clips/film.webm"
ff -f lavfi -i "aevalsrc='(0.05+0.75*lt(mod(t,2),1))*sin(2*PI*220*t)*(0.6+0.4*sin(9*t))':s=48000:d=40" -c:a pcm_s16le "$out/clips/talk.wav"
ff -i "$out/clips/talk.wav" "$out/clips/talk.mp3"
ff -f lavfi -i "testsrc=s=360x640:r=25:d=6" -c:v libx264 -pix_fmt yuv420p "$out/clips/phone.mp4"
echo "not a video" > "$out/clips/broken.webm"
