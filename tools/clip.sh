#!/bin/bash
# Kurzer Clip aus dem laufenden Spiel: tools/clip.sh <Datei.mp4> <Seed> <Strategie> <Bilder> [weitere Startoptionen...]
cd "$(dirname "$0")/.."; T=$(mktemp -d); O="$1"; S="$2"; A="$3"; N="$4"; shift 4
timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 --write-movie "$T/a.avi" --quit-after "$N" -- \
  auto="$A" keep="jedes 4." seed="$S" zeig=1.6 lang=de "$@" 2>&1 | grep -E "SCRIPT|at: .*gd|Seed"
ffmpeg -loglevel error -y -i "$T/a.avi" -an -c:v libx264 -crf ${CRF:-20} -pix_fmt yuv420p -movflags +faststart "$O"; rm "$T/a.avi"; rmdir "$T"; ls -la "$O"
