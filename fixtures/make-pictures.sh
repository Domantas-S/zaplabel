#!/bin/bash
# Usage: make-pictures.sh FOLDER [SIZE] [TASK]
# Makes a dataset of 100 pictures with noise, like photos. SIZE is 1600:1200 unless given; a phone
# photo is about 4000:3000. TASK is classify unless given, or boxes. Needs ffmpeg.
# Picture N shows a red, blue, yellow and green box for the bits 1, 2, 4 and 8 of N, so the right
# labels are known.
set -euo pipefail
out=${1:?folder}
size=${2:-1600:1200}
task=${3:-classify}
multi=$([[ $task == classify ]] && echo true || echo false)
mkdir -p "$out/pictures"
cat > "$out/zaplabel.json" <<JSON
{
  "name": "coloured-boxes",
  "task": "$task",
  "question": "In the picture",
  "multi": $multi,
  "labels": [{ "name": "Red" }, { "name": "Blue" }, { "name": "Yellow" }, { "name": "Green" }]
}
JSON
make_one() {
  local n=$1 out=$2 size=$3 f="null"
  (( n & 1 )) && f+=",drawbox=x=$((80 + n * 3)):y=120:w=420:h=360:color=0xC0392B:t=fill"
  (( n & 2 )) && f+=",drawbox=x=900:y=$((90 + n * 2)):w=460:h=320:color=0x2F62C9:t=fill"
  (( n & 4 )) && f+=",drawbox=x=160:y=$((640 + n)):w=520:h=380:color=0xE0B020:t=fill"
  (( n & 8 )) && f+=",drawbox=x=$((820 + n)):y=680:w=400:h=400:color=0x2E8B57:t=fill"
  f+=",scale=$size,noise=alls=24:allf=u"
  ffmpeg -v error -y -f lavfi -i "color=c=0x8E9A9F:s=1600x1200" -frames:v 1 -vf "$f" -q:v 3 "$(printf '%s/pictures/%03d.jpg' "$out" "$n")"
}
export -f make_one
seq 1 100 | xargs -P "$(nproc)" -I{} bash -c 'make_one "$1" "$2" "$3"' _ {} "$out" "$size"
