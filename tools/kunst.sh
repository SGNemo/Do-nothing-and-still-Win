#!/bin/bash
# Bilder vom Skill eines Kessels: tools/kunst.sh <Ordner> <Spielzeit> <Bilder danach> topf=0..3 [mal=1] [Startoptionen...], 30 Bilder sind eine Sekunde
# Beispiel, zweiter Dampfstoß: tools/kunst.sh /tmp/dampf 500 2,6,10,16,30 topf=1 mal=2 truppen=0:3,3:3,1:3 wave=8 nah=0.7
cd "$(dirname "$0")/.."; O="$1"; AB="$2"; B="$3"; shift 3; mkdir -p "$O"
timeout 170 xvfb-run -a -s "-screen 0 ${RES:-1280x720}x24" godot --path . --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps 30 --script tools/kunst.gd -- \
  auto="${PLAN:-Vielfalt}" keep="${KEEP:-nie auslassen}" seed=${SEED:-3} lang=de ab="$AB" ordner="$O" nach="$B" "$@" 2>&1 | grep -E "SCRIPT|at: .*gd" | sort | uniq -c | head -20
