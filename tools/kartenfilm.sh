#!/bin/bash
# Film von den Szenen der Kartenwahl: tools/kartenfilm.sh <Datei.mp4> truppen=0:2,3 karten=t0,l3,s1,t8 [weitere Startoptionen]
cd "$(dirname "$0")/.."; O=$1; shift; T=$(mktemp -d)
timeout 200 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --write-movie "$T/a.avi" --script tools/kartenfilm.gd -- auto=schlau zeig=999 seed=3 "$@" 2>&1 | grep -E "SCRIPT|ERROR: [^0-9]|at: .*gd|^(vor|neu|gen|aus)"
ffmpeg -loglevel error -y -ss 1.5 -i "$T/a.avi" -an -c:v libx264 -crf ${CRF:-20} -pix_fmt yuv420p -movflags +faststart "$O"; rm "$T/a.avi"; rmdir "$T"; ls -la "$O"
