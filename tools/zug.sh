#!/bin/bash
# Misst Western gegen Friedhof mit den neuen Kampfregeln, ohne Bilder und auf allen Kernen: tools/zug.sh <Runs je Feld> [weitere Angaben, siehe zug.gd]
cd "$(dirname "$0")/.."; W=$(mktemp -d); N=$1; shift; J=$(nproc); P=$(( (N + J - 1) / J ))
mkdir -p "$W/scripts" "$W/tools"; cp tools/zug.gd "$W/tools/"
for f in sim dammbruch rausch zutaten variante regie zwischenboss volldampf finster kesselkunst flucht western krimi bots schlau meta schwung geschmack duo skill karten fragen; do cp scripts/$f.gd "$W/scripts/" 2>/dev/null; done
printf 'config_version=5\n[application]\nconfig/name="zug"\n' > "$W/project.godot"
godot --headless --path "$W" --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: .*gd:" && { rm -rf "$W"; exit 1; }
for i in $(seq 0 $((J-1))); do godot --headless --path "$W" -s tools/zug.gd -- runs=$P from=$((i*P+1)) "$@" > "$W/o$i" 2> "$W/e$i" & done; wait
cat "$W"/e* | grep -A2 "SCRIPT ERROR" | sort | uniq -c | sort -rn | head
cat "$W"/o* | grep -v "^Godot" | { [ -n "$ROH" ] && cat || python3 tools/zug.py; }; rm -rf "$W"
