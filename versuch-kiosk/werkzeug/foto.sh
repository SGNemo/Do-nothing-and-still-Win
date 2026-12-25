#!/bin/bash
# Ein Bild: werkzeug/foto.sh ziel.png ab=400 karten=... 
cd "$(dirname "$0")/.."; Z=$1; shift
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --fixed-fps 30 --resolution 1920x1080 -- bis=${BIS:-1.6} foto=$Z "$@" 2>&1 | grep -E "ERROR|SCRIPT|at:" | grep -v -i vsync | head
