# Figuren zeichnen

Quelltext aller Figuren. Braucht Python mit pillow, numpy, scipy. Alles selbst gezeichnet.

| Datei | Inhalt |
|---|---|
| `toon.py` | Zeichenmaschine: Tuschelinie, Schläuche, Handschuhe, Schuhe, Augen |
| `trickfilm.py` | baut darauf auf: Haltungslinie, Nachschwingen, Wischbilder, lebendiger Strich, Gang mit Gewicht |
| `truppen.py` | alle eigenen Figuren im Spiel, damit wird gepackt |
| `rang.py` | Hüte je Stufe und Strahlenkranz, Anleitung im README unter Inszenierung |
| `neu.py`, `mehr.py`, `diener.py`, `truppen2.py`, `figuren_alt.py` | ältere Zeichnungen, dienen noch als Bausteine |
| `zauberer.py` | was der Beschwörer sonst noch treibt, hängt sich an `truppen.py` an |
| `paket.py`, `pruef.py`, `fx.py` | alter Packer, Rahmenprüfung, alte Effekte |

- Ansehen: `python3 truppen.py probe /tmp/a.png golem` (eine Zeile je Bewegung), nur bestimmte: `... golem atk hol`
- Einbauen: `python3 truppen.py packen <Repo>/stil/ golem`, danach `godot --headless --path . --import`
- "Rand golem atk 2 U" heißt: Bild 2 stößt unten an, Rahmen in `FIG` vergrößern.

## Bewegungen
| Kürzel | im Spiel | Bilder | Regel |
|---|---|---|---|
| move | `laufen` | 24 | gerade Anzahl, zwei Schritte |
| idle | `warten` | 16 | gerade Anzahl |
| hol | `ausholen` | 4, Truppen 6 | Schleife, zittert bis zum Schlag. Bei den zwölf Truppen (`schwung` in der Eigenart) eine Folge: `weit(u)` sagt, wie weit gespannt ist, Bild 4 und 5 zittern |
| atk | `angriff` | 10 | Bild 0 ist das Wischbild, Bild 1 der Treffer |
| hol2, atk2 | `ausholen-wild`, `angriff-wild` | 6, 10 | nur Truppen, ab Stufe 3: dieselbe Zeichnung mit `e['wild']=1`, größere Waffe, weiterer Schwung |
| hol3, atk3 | `ausholen-pointe`, `angriff-pointe` | 6, 10 | nur Truppen, ab Stufe 2: der große Gag, je Truppe eine Funktion in `pointen.py`. Bild 0 ist das Wischbild |
| hit, die | `getroffen`, `sterben` | 8, 12 | |
| flug | `flug` | 4 | freiwillig, solange die Figur in der Luft ist |
| gag | `faxen` | 28 | freiwillig, selten beim Herumstehen |

Ohne `ausholen` gilt der alte Aufbau (12 Bilder, Schlag ab Bild 6). `breit` und `hoch` in `uebersicht.json` sind die Maße der Figur ohne den Platz für Wischbilder, danach richten sich Schatten und Mitte.

## Eine Figur anlegen
Zeichnung `f(c, an, u, e)`: `c` Leinwand (`trickfilm.F`), `an` Kürzel, `u` von 0 bis 1, `e` Eigenart. `Gang(an, u, Schritt, Hub, Wippen, e=e)` liefert Haltung und Füße.
Eigenart: `wucht` Gewicht, `bieg` wie stark sich der Körper biegt, `lag` wie spät die Spitze folgt, `stolz` Haltung beim Gehen, `wisch` Richtung des Wischbilds, `hoch` Höhe der Figur, `dehn` für Zeichnungen, die sich nicht selbst stauchen, `bilder` andere Anzahl je Bewegung.
Alles, was hängt (Ohren, Hut, Blume, Zunge), mit Verzögerung bewegen: `sin(2*w - 1.8)` statt `sin(2*w)`.
