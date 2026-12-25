#!/bin/bash
# Viele Runs auf vier Kernen: werkzeug/bots.sh klug 16
cd "$(dirname "$0")/.."; N=$(( ($2+3)/4 ))
for k in 0 1 2 3; do godot --headless --path . -s werkzeug/bots.gd -- art=$1 runs=$N saat=$((k*N+${3:-1})) > /tmp/bots-$1-$k.txt 2>&1 & done; wait
cat /tmp/bots-$1-?.txt | grep -v Godot | grep .
