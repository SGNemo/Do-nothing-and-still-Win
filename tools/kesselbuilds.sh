#!/bin/bash
# Tabelle Kessel mal Spielweise: Welcher Build gewinnt in welchem Kessel? Jeder Kessel soll andere vorn haben.
# tools/kesselbuilds.sh <Runs je Feld> [plaene=datei] [set=…] [ausr=voll] … Mit plaene gelten feste Builds statt der Spielweisen.
# KESSEL="0 3" misst nur diese. KROH=datei hebt die Zeilen auf, FROM wie in schnell.sh.
N=$1; shift; D=$(dirname "$0"); A=$(mktemp)
S="styles=schlau Scharf,schlau Knallig,schlau Spukig,schlau Schleimig,schlau Herzhaft,schlau Spritzig,schlau breit,schlau tief"
case "$*" in *plaene=*|*styles=*) S="topf=0";; esac
for k in ${KESSEL:-0 1 2 3}; do
	BERICHT="sed s/^/$k;/" "$D/schnell.sh" "$N" "$S" "keep=nie auslassen" "$@" "topf=$k" >> "$A"
done
python3 "$D/kesselbuilds.py" "$A"; [ -n "$KROH" ] && cp "$A" "$KROH"; rm "$A"
