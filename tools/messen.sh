#!/bin/bash
# Misst Rechen- und Zeichenlast: tools/messen.sh <ab Spielsekunde> <Sekunden> [Auflösung, "ohne" = ganz ohne Grafik]
# FPS=144 misst wie auf einem schnellen Monitor. EXTRA="alle=1" misst zusätzlich mit weggelassenen Teilen. Kleine Auflösung zeigt den Aufwand des Prozessors, große den der Bildpunkte (hier rechnet beides der Prozessor).
cd "$(dirname "$0")/.."; R=${3:-1280x720}; A=(--path . --audio-driver Dummy --fixed-fps ${FPS:-60})
Z=(-- seed=${SEED:-3} auto="ein Favorit" keep="jedes 4." ab="$1" messen="$2" ${EXTRA})
if [ "$R" = ohne ]; then timeout 280 godot --headless "${A[@]}" "${Z[@]}" 2>&1
else timeout 280 xvfb-run -a -s "-screen 0 ${R}x24" godot "${A[@]}" --resolution $R "${Z[@]}" 2>&1; fi | grep -vE "^Godot|^$|OpenGL API|Abstände"
