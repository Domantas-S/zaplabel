#!/bin/bash
# Makes the large media files for the step 1 risk test. They are too big to commit.
# Usage: fixtures/make-risk-media.sh OUT_DIR   (needs ffmpeg)
set -eu
out=$1; mkdir -p "$out"
ff() { ffmpeg -hide_banner -loglevel error -y "$@"; }

# 90 s at 30 fps, over 16 MB. The top strip shows the frame number as 12 black or white blocks,
# lowest bit on the left, so a test can read which frame is on screen.
ff -f lavfi -i "testsrc2=s=640x360:r=30:d=90,noise=alls=30:allf=t" \
   -f lavfi -i "color=black:s=12x1:r=30:d=90,format=gray,geq=lum='255*mod(floor(N/pow(2,X)),2)',scale=640:40:flags=neighbor" \
   -filter_complex "[0][1]overlay=0:0,format=yuv420p" \
   -c:v libvpx -b:v 4M -minrate 3M -g 150 -deadline realtime -cpu-used 8 -threads 2 "$out/clip.webm" &

ff -f lavfi -i "testsrc=s=1600x1200:d=1" -frames:v 1 "$out/photo.png"
# 120 s, 48 kHz, mono, 16-bit. A rising sweep, so every moment sounds (and samples) different.
ff -f lavfi -i "aevalsrc='0.3*sin(2*PI*(200*t+5*t*t))':s=48000:d=120" -c:a pcm_s16le "$out/sweep.wav"
wait
