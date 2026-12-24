#!/bin/bash
# Alle Angriffe deiner Truppen auf einer leeren Bühne: tools/angriffe.sh <Datei.mp4 oder Ordner für Bilder> [arten=0,3,1,2] [stufen=1,2,3,4] [dauer=60] [bilder=80,84,88] [nah=0.62]
# Größer aufnehmen: G=1920x1080 davor. Die Stufe wechselt alle `dauer` Bilder (30 sind eine Sekunde), los geht es bei Bild 75
cd "$(dirname "$0")/.."; O="$1"; shift; F=(--path . --audio-driver Dummy --resolution ${G:-1280x720} --fixed-fps 30); T=$(mktemp -d)
[[ "$O" == *.mp4 ]] && F+=(--write-movie "$T/a.avi") || { mkdir -p "$O"; set -- ordner="$O" "$@"; }
timeout 280 xvfb-run -a -s "-screen 0 ${G:-1280x720}x24" godot "${F[@]}" --script tools/angriffe.gd -- dammbruch=1 auto="Vielfalt" seed=3 akt=2,0.5 save="user://angriffe-$$" "$@" 2>&1 | grep -E "SCRIPT|at: .*gd" | sort | uniq -c | head -20
if [ -f "$T/a.avi" ]; then ffmpeg -loglevel error -y -ss 2.5 -i "$T/a.avi" -an -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart "$O"; rm "$T/a.avi"; fi
rmdir "$T"
