#!/bin/bash
# Bilder eines Aufbaus mitten im Kampf: tools/aufbau.sh <Ordner> <Spielzeit> <Bild,Bild,...> [Startoptionen...], 30 Bilder sind eine Sekunde
# art=4 zeigt Reaktionen und Abgänge einer Trefferart (Nummern wie in reaktion.gd). Beispiel, viermal Scharf: tools/aufbau.sh /tmp/scharf 860 90,150,210 truppen=2:3,7:3,9:3,10:3 wave=9 nah=0.8
cd "$(dirname "$0")/.."; O="$1"; AB="$2"; B="$3"; shift 3; mkdir -p "$O"
timeout 170 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 --script tools/aufbau.gd -- \
  auto="${PLAN:-Vielfalt}" keep="${KEEP:-immer auslassen}" seed=${SEED:-3} lang=de ab="$AB" ordner="$O" bilder="$B" "$@" 2>&1 | grep -E "SCRIPT|at: .*gd" | sort | uniq -c | head -20
