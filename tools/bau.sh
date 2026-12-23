#!/bin/bash
# Prüfstand für Builds, siehe bau.gd: tools/bau.sh datei [seeds=6] [welle=12] [set=…]. Mit ROH=datei bleiben die Einzelwerte liegen.
BAU=$(realpath "$1"); shift
BERICHT="grep ^B\|ERROR" FRAGEN=1 "$(dirname "$0")/schnell.sh" 4 "bau=$BAU" welle=12 "$@"
