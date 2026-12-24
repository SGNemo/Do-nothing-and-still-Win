#!/usr/bin/env python3
"""Prüft die Übersetzungen: Hat jeder deutsche Text im Code eine Fassung in texte/*.tsv, und passen die Platzhalter?
Aufruf im Projektordner: python3 tools/texte.py   (Fehler = Rückgabewert 1)"""
import re, sys, glob
FILES = ["scripts/%s.gd" % n for n in ("sim", "hud", "main", "meta", "save", "kino", "ergebnis", "variante", "ui", "klein", "ton", "western", "volldampf", "krimi", "finster", "einstieg", "geschmack", "karten", "fragen", "titel", "schlussbild", "duo", "skill", "rueckblick", "erklaerung", "kartenblatt", "schaukasten", "programm", "pause", "meinrun", "saal", "einstellungen")] + ["stil/film.gd"]
SKIP = re.compile(r'^(res://|user://|[@#]|figuren/|orte/|effekte/|spielstand|Gleicher|Je Bild|Ende: |Run gestartet|HUD$|Kesselspiel|ProgressBar|PanelContainer|offset_|TooltipPanel|TooltipLabel|Button|Label|English$|Deutsch$|Spielstand konnte|Godot$|app_userdata|\+%d( XP)?$|[\d.,:%s/ d+\-()"„“?!]*$|[tlfaqgpmuw]%d$|merk:|pause:|kino:|karten:|Nadel$|Erklaerung$|Mitte$|%d-%d|application/|\.|lauf|%s/%s|%s\\n%s|kessel-|modulate|level%02|boss%d|jedes 4|aufhören|t%03|karten %d|F11$|Esc$|[a-z]+-[a-z]+$|Geraeusche$|position:|musik-|x%d|%d ► %d)')
def strings(path):
    for no, line in enumerate(open(path, encoding="utf8"), 1):
        code = re.sub(r'Color\("\w+"', 'Color(', re.sub(r'^\s*##?.*', '', line))
        if 'print(' in code or '<svg' in code: continue
        out, i = [], 0
        while i < len(code):
            if code[i] == '#': break
            if code[i] == '"':
                j = i + 1
                while code[j] != '"' or code[j-1] == '\\': j += 1
                out.append(code[i+1:j].replace('\\"', '"')); i = j
            i += 1
        for s in out: yield no, s
need = {}
for f in FILES:
    for no, s in strings(f):
        if SKIP.match(s) or len(s) < 3 or re.fullmatch(r'[a-z_0-9.]+', s) and s not in ("glimmt", "brodelt", "kocht", "glüht", "bereit"): continue
        if re.search(r'[A-Za-zÄÖÜäöüß]', s): need.setdefault(s, "%s:%d" % (f, no))
bad = 0; ph = lambda s: re.findall(r'%[sd%]', s)
for t in sorted(glob.glob("texte/*.tsv")):
    have = {}
    for no, l in enumerate(open(t, encoding="utf8"), 1):
        l = l.rstrip("\n")
        if not l or l.startswith("#"): continue
        c = l.split("\t")
        if len(c) != 2 or not c[1]: print("%s:%d: braucht genau zwei Spalten" % (t, no)); bad += 1; continue
        if c[0] in have: print("%s:%d: doppelt: %s" % (t, no, c[0])); bad += 1
        have[c[0]] = c[1]
        if ph(c[0]) != ph(c[1]): print("%s:%d: Platzhalter passen nicht: %s" % (t, no, c[0])); bad += 1
    for s, w in need.items():
        if s not in have: print("%s fehlt (%s): %s" % (t, w, s)); bad += 1
    for s in have:
        if s not in need and not s.startswith('%s %d'): print("%s: wird nicht mehr gebraucht: %s" % (t, s))
print("Texte: %d, Fehler: %d" % (len(need), bad)); sys.exit(bool(bad))
