#!/bin/bash
# Schnelle Simulation auf allen Kernen, mit der Release-Fassung von Godot (gut ein Drittel schneller).
# tools/schnell.sh <Runs je Feld> [styles=…] [keep=…] [set=…] [endlos=1] [ausr=start|voll] [welt=western|krimi]. ROH=datei hebt die Einzelwerte auf.
# Braucht `godot` im Pfad und die Vorlage linux_release.x86_64.
cd "$(dirname "$0")/.."; HERE=$PWD; W=$(mktemp -d); N=$1; shift; J=$(nproc)
mkdir -p "$W/p/scripts" "$W/p/tools"; cp scripts/sim.gd scripts/kesselkunst.gd scripts/flucht.gd scripts/western.gd scripts/krimi.gd scripts/bots.gd scripts/schlau.gd scripts/meta.gd scripts/schwung.gd scripts/geschmack.gd scripts/duo.gd scripts/skill.gd scripts/karten.gd scripts/fragen.gd "$W/p/scripts/"; cp tools/lauf.gd tools/fragen.gd tools/bau.gd tools/jagd.gd "$W/p/tools/"; cd "$W/p"
printf 'config_version=5\n[application]\nconfig/name="schnell"\nrun/main_scene="res://run.tscn"\n' > project.godot
printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://run.gd" id="1"]\n[node name="r" type="Node"]\nscript = ExtResource("1")\n' > run.tscn
printf 'extends Node\nfunc _ready() -> void:\n\tpreload("res://tools/lauf.gd").run(OS.get_cmdline_user_args())\n\tget_tree().quit()\n' > run.gd
printf '[preset.0]\nname="L"\nplatform="Linux"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\nexport_path="x"\nscript_export_mode=0\n[preset.0.options]\nbinary_format/embed_pck=false\nbinary_format/architecture="x86_64"\n' > export_presets.cfg
{ godot --headless --path . --import; godot --headless --path . --export-pack L ../run.pck; } 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: .*gd:" && { rm -rf "$W"; exit 1; } # sonst hängt der Lauf
cp ~/.local/share/godot/export_templates/4.7.2.stable/linux_release.x86_64 ../run; chmod +x ../run; cd ..
P=$(( (N + J - 1) / J ))
for i in $(seq 0 $((J-1))); do ./run --headless -- runs=$P from=$((i*P+${FROM:-1})) ${FRAGEN:+teil=$i teile=$J} "$@" > out$i 2> err$i & done; wait
grep -h -A1 "SCRIPT ERROR" err* | sort | uniq -c | head
cat out* > "${ROH:-roh}"; cat "${ROH:-roh}" | ${BERICHT:-python3 "$HERE/tools/report.py"}; rm -rf "$W"
