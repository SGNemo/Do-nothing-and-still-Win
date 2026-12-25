#!/bin/bash
# Spielt ganze Runs ohne Bild durch und meldet Fehler und Ausgang: werkzeug/durch.sh 1 12
cd "$(dirname "$0")/.."
seq $1 $2 | xargs -P4 -I{} sh -c 'echo "{} $(timeout 100 godot --headless --path . --fixed-fps 20 --quit-after 12000 -- auto tempo=4 denk=0.2 seed={} 2>&1 | grep -E "ENDE|ERROR|at:" | sort | uniq -c | head -5)"'
