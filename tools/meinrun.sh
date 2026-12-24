#!/bin/bash
# Bilder von der Pause und von „Mein Run“: tools/meinrun.sh <Anfang der Bildnamen> truppen=0:2,3:4 stueck=t3,a0 [hat= finds= stat= wave= seiten=einstellungen,frage folge=20 lang=en schrift=1]
cd "$(dirname "$0")/.."; B=$1; shift
timeout 100 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --script tools/meinrun.gd -- auto=schlau zeig=999 seed=3 bild="$B" "$@" 2>&1 | grep -E "ERROR|SCRIPT|at: .*gd"
