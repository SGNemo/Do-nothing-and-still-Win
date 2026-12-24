#!/bin/bash
# Ein ganzer Weg am Stück als Bilderreihe: tools/durchgang.sh <Ordner> stand=neu lang=de, siehe durchgang.gd
cd "$(dirname "$0")/.."; O="$1"; shift; mkdir -p "$O"
timeout 230 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --script tools/durchgang.gd -- \
  ordner="$O" save="user://durchgang-$(basename "$O")" "$@" 2>&1 | grep -E "SCRIPT|at: .*gd|Bilder|DEUTSCH" | sort | uniq -c | head -20
