#!/bin/bash
# Verteilt Runs auf alle Kerne: tools/simulate.sh <Runs je Strategie> [weitere Optionen]
cd "$(dirname "$0")/.."; N=${1:-40}; shift; J=$(nproc); P=$(( (N + J - 1) / J ))
for i in $(seq 0 $((J-1))); do
  godot --headless --path . --script tools/simulate.gd -- runs=$P from=$((i*P+${FROM:-1})) "$@" 2>&1 & 
done | python3 tools/report.py
