#!/bin/bash
# Kurzer Film: werkzeug/film.sh ziel.avi sekunden ab=400 karten=...
cd "$(dirname "$0")/.."; Z=$1; T=$2; shift 2
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --write-movie $Z --fixed-fps ${FPS:-30} --resolution ${GR:-1280x720} -- bis=$T "$@" 2>&1 | grep -E "ERROR|SCRIPT" | head
