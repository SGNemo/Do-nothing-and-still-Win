#!/bin/bash
# Alle Reaktionen und Abgänge der Gegner auf einer leeren Bühne: tools/reaktionen.sh <Datei.mp4 oder Ordner für Bilder> [arten=0,1,2] [figur=0] [runden=3] [welt=western] [nah=0.7]
cd "$(dirname "$0")/.."; O="$1"; shift; F=(--path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30); T=$(mktemp -d)
[[ "$O" == *.mp4 ]] && F+=(--write-movie "$T/a.avi") || { mkdir -p "$O"; set -- ordner="$O" "$@"; }
timeout 170 xvfb-run -a -s "-screen 0 1280x720x24" godot "${F[@]}" --script tools/reaktionen.gd -- auto="Vielfalt" seed=3 akt=2,0.5 nah=0.62 save="user://reaktionen-$$" "$@" 2>&1 | grep -E "SCRIPT|at: .*gd" | sort | uniq -c | head -20
[ -f "$T/a.avi" ] && ffmpeg -loglevel error -y -i "$T/a.avi" -an -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart "$O"; rm -r "$T"
