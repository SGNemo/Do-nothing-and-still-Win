#!/bin/bash
# Filmt jeden Wechsel zwischen zwei Bildschirmen und legt je Wechsel einen Bogen mit Einzelbildern ab: tools/uebergaenge.sh <Ordner> [Optionen, siehe tools/uebergaenge.gd]
cd "$(dirname "$0")/.."; O="$1"; shift; mkdir -p "$O"
timeout ${ZEIT:-280} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 --write-movie "$O/film.avi" --script tools/uebergaenge.gd -- save=user://uebergaenge-$$ lang=de "$@" > "$O/log" 2>&1
grep -E "SCRIPT|at: .*gd" "$O/log" | sort | uniq -c | head
grep WECHSEL "$O/log" | while read -r _ N WAS; do # je Bild eine Dreißigstelsekunde, jedes dritte kommt auf den Bogen
  ffmpeg -nostdin -loglevel error -y -ss $(awk "BEGIN{print $N/30-0.1}") -t ${LANG_S:-1.7} -i "$O/film.avi" -vf "fps=10,scale=384:-1,tile=6x3" -frames:v 1 "$O/$WAS.png"
done
