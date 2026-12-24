#!/bin/bash
# Bilder der Truppenvarianten im Kampf, Beschreibung in tools/varianten.gd
cd "$(dirname "$0")/.."; mkdir -p "$1"; o=$1; shift
XDG_DATA_HOME=${XDG_DATA_HOME:-$(mktemp -d)} timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 --script tools/varianten.gd -- dammbruch=1 seed=3 ordner="$o" "$@" 2>&1 | grep -E "ERROR|SCRIPT|at: .*gd|DEUTSCH|Bild"
