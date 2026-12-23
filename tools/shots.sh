#!/bin/bash
# Screenshots vom laufenden Spiel: tools/shots.sh <Ordner> <Seed> <Einkaufsstil> <Strategie> <Sekunden,...>
# Welt 2: SZENE=res://western.tscn davor
cd "$(dirname "$0")/.."; mkdir -p "$1"
timeout 280 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 ${SZENE} -- \
  ${EXTRA} perf=1 skip=1 shots="$1" seed="$2" auto="$3" keep="$4" shotat="$5" 2>&1 | grep -E "ERROR|WARNING: .*script|SCRIPT|Seed|Ende|Je Bild|at: .*gd|DEUTSCH"
