#!/bin/bash
# Mehrere Messungen des Kampfs gleichzeitig, je Argument eine: tools/dammbruch.sh "runs=12 art=alle ausr=frei" "runs=12 style=blind ausr=voll stufe=3"
# Zeigt nur die Summe, mit LANG1=1 davor auch jeden Run. Ein Feld mit 12 Runs dauert gut eine Minute, nach GRENZE Sekunden (240) ist Schluss.
cd "$(dirname "$0")/.." || exit 1
O=$(mktemp -d)
n=0
for a in "$@"; do n=$((n + 1)); echo "$O/$n $a"; done | xargs -P "${KERNE:-4}" -L 1 sh -c 'f=$0; timeout "${GRENZE:-240}" stdbuf -oL godot --headless --path . -s tools/dammbruch.gd -- "$@" > "$f" 2>&1 || echo "ABGEBROCHEN: $*" >> "$f"'
for ((j = 1; j <= $#; j++)); do
	if [ -n "$LANG1" ]; then grep -v "^  \[" "$O/$j" | tail -n +3; else grep -E "SCRIPT|at: .*gd|SUMME|WEIT|KESSEL|ABGEBROCHEN" "$O/$j" | sort | uniq -c | sort -rn | head -12; fi
done
rm -r "$O"
