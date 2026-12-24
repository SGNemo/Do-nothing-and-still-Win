#!/bin/bash
# Bedient das laufende Spiel mit echter Maus und macht Bilder (braucht xvfb, xdotool, imagemagick).
# tools/maus.sh <Ordner> <Spielstand-Ordner> "klick 640 300; bild kino; warte 2; taste Escape" [weitere Startoptionen]
if [ -z "$INNEN" ]; then
	cd "$(dirname "$0")/.."; mkdir -p "$1"; export INNEN=1 R=${RES:-1280x720}
	xvfb-run -a -s "-screen 0 ${R}x24" bash tools/maus.sh "$@"
	grep -E "ERROR|SCRIPT|WARNING: .*script|at: .*gd|Seed|DEUTSCH" "$1/spiel.log" | sort | uniq -c | head -20; exit
fi
[ -n "$WM" ] && { $WM & sleep 1; } # etwa WM=openbox, sonst gibt es kein Vollbild
OUT=$1; SAVE=$2; STEPS=$3; shift 3
if [ -n "$EXE" ]; then W=(--main-pack "$EXE"); else W=(--path .); fi # EXE=build/Brew-Another-Day.exe prüft die gebaute Datei
godot "${W[@]}" --audio-driver Dummy --resolution $R -- save="$SAVE" "$@" > "$OUT/spiel.log" 2>&1 & G=$!
sleep ${START:-6}
xdotool mousemove 3 3 click 1; sleep 0.5 # ohne Fensterverwaltung geht der erste Klick nur ans Fenster
IFS=";" read -ra LIST <<< "$STEPS"
for s in "${LIST[@]}"; do read -r a b c <<< "$s"
	case $a in
		klick) xdotool mousemove $b $c; sleep 0.3; xdotool mousedown 1; sleep ${HALT:-0.4}; xdotool mouseup 1; sleep 0.5;; # gehalten wie von Hand, ein Klick in einem einzigen Bild verdeckt Fehler
		zeig) xdotool mousemove $b $c; sleep 0.5;;
		bild) import -window root "$OUT/$b.png";;
		warte) sleep $b;;
		taste) xdotool key $b; sleep 0.5;;
		absturz) kill -9 $G;;
	esac
done
kill $G 2>/dev/null; wait $G 2>/dev/null
