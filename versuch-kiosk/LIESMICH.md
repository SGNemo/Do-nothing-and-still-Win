# Nur kurz zum Kiosk (Versuch)

Ein Zombie-Survivors zum Zuschauen. Ein Typ läuft von selbst zum Kiosk, trinkt Kaffee, schaut aufs Handy. Eigenes kleines Godot-Projekt (4.7), unabhängig vom Hauptspiel.

## Regeln
- Fünf Dinge töten: Blitz, Rakete, Bass, Mähroboter, Strahl.
- Acht Wahlen je Run. Pfeilkarten sagen, was ein Toter auslöst ("Jeder 8. Blitz-Tote explodiert"). Schließen die Pfeile einen Kreis, zünden sie darin viermal so oft.
- Tote geben Licht. Licht ist Reichweite, Bildausschnitt und Stärkeanzeige in einem.
- Kaffee ist das Leben. Wer dran ist, verschüttet ihn. Ziel ist der Kiosk nach acht Minuten.
- Eine Wahl hält das Spiel nicht an. Bleibt sie länger als sechs Sekunden liegen, bleibt er stehen: nichts wird schwerer, kein Kaffee geht verloren.

## Aufbau
- `skripte/sim.gd` nur Regeln, Balance-Hebel oben. `bild.gd` zeichnet, `handy.gd` Anzeige und Wahl, `klang.gd` Ton, `haupt.gd` Ablauf und Startoptionen.
- `shader/`: Die Lichtkarte (kleines Nebenbild) beleuchtet Boden, Bäume und den Rand der Umrisse. Die Horde ist ein Zeichenaufruf.
- Bilder: `werkzeug/zeichnen.py` (pycairo, scipy). Töne: `werkzeug/toene.py`. Alles selbst gemacht, Schrift Fredoka (OFL).

## Werkzeug
- `werkzeug/foto.sh ziel.png ab=420 karten=n1,p13,p31` Bild, `werkzeug/film.sh ziel.avi 8 ...` Film (Optionen oben in `haupt.gd`).
- `werkzeug/mess.sh 24` kluge gegen blinde Wahl (gut 2 Minuten).
- `xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 60 -s werkzeug/klick.gd` (braucht ein Bild) Bedienung mit echten Klicks.
- Windows: `godot --headless --path . --export-release Windows build/Nur-kurz-zum-Kiosk.exe`
