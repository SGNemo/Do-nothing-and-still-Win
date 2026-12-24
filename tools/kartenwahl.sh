#!/bin/bash
# Ein Bild vom Level-up: tools/kartenwahl.sh <Bild.png> truppen=0:2,3 karten=t0,l3,s1 [weitere Startoptionen, siehe kartenwahl.gd]
cd "$(dirname "$0")/.."; B=$1; shift
[ "$B" = alle ] && set -- alle=1 "$@" # Text auf allen Karten prüfen: tools/kartenwahl.sh alle lang=en [welt=krimi]
timeout 100 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --script tools/kartenwahl.gd -- auto=schlau zeig=999 seed=3 bild="$B" "$@" 2>&1 | grep -E "ERROR|SCRIPT|WARNING: .*script|at: .*gd|ZU VOLL|Zu volle"
