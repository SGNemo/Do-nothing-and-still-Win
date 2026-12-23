#!/bin/bash
# Bilder von Zwischentiteln, Bossvorstellungen, Akt-Karten und Schlussbildern: tools/szenen.sh <Ordner> [was=boss] [welt=western] [lang=en] [klein=1]
cd "$(dirname "$0")/.."; mkdir -p "$1"; O="$1"; shift; R=1280x720; [[ " $* " == *" klein=1 "* ]] && R=640x360
timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy --resolution $R --script tools/szenen.gd -- ordner="$O" save=user://szenen-$$ "$@" 2>&1 | grep -E "ERROR|SCRIPT|at: .*gd|Bild "
