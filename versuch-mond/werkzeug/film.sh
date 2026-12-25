#!/bin/bash
# Probefilm: werkzeug/film.sh ziel.mp4 bilder [startoptionen]
cd "$(dirname "$0")/.."; T=$(mktemp -d); O="$1"; N="$2"; shift 2
timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 --windowed --fixed-fps ${FPS:-30} --write-movie "$T/a.avi" --quit-after "$N" -- "$@" 2>&1 | grep -E "ERROR|at:"
ffmpeg -loglevel error -y -i "$T/a.avi" -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac -movflags +faststart "$O"; rm -r "$T"
