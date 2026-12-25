#!/bin/bash
# Spielweisen messen: werkzeug/bots.sh 200
cd "$(dirname "$0")/.."
for s in zufall nebenbei mensch klug gierig; do godot --headless --path . -s werkzeug/bots.gd -- ${1:-100} $s | tail -n +3 & done; wait
