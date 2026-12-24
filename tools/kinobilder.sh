#!/bin/bash
# Bilder von Kino und Menüs, Beschreibung in tools/kinobilder.gd
cd "$(dirname "$0")/.."; mkdir -p "$1"
timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 --script tools/kinobilder.gd -- "$@" 2>&1 | grep -E "ERROR|SCRIPT|WARNING: .*script|at: .*gd|DEUTSCH"
