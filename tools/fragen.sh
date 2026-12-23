#!/bin/bash
# Prüfstand für die Fragen, siehe fragen.gd. tools/fragen.sh [seeds=6] [welt=western] [welle=10] [set=Fragen/WURF:12]. Dauert mit seeds=6 unter einer Minute.
FRAGEN=1 "$(dirname "$0")/schnell.sh" 4 "$@"
