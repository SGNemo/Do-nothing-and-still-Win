#!/bin/bash
# Holt Bilder, Schriften und Musik aus dem Hauptspiel. Die Kopien liegen nicht im Repo.
cd "$(dirname "$0")"
S=../stil; M=${MUSIK:-/mnt/project-files/musik-ki/}
mkdir -p bild/figuren
for f in skelett golem kraehen krake rollmops bombenschleim feuerteufel suppenhuhn geist pilz trommelhase irrlicht beschwoerer; do cp $S/figuren/$f.png $S/figuren/$f.tres bild/figuren/; done
cp $S/kessel/kessel.png $S/kessel/teile.json $S/kulissen/{friedhof,western,krimi}.png $S/effekte/{explosion-gold,explosion-gruen,treffer-gruen}.{png,tres} $S/landschaft/ei.png $S/landschaft/schatten.png $S/film/staub.png $S/lobster.ttf $S/fraunces.ttf $S/lobster-LIZENZ.txt $S/fraunces-LIZENZ.txt $S/uebersicht.json bild/
cp $S/kino/boss-{deckel,feinschmecker,umruehrer}.png bild/
cp ../scripts/kulissen_teile.gd skripte/
cp ../ton/{gewonnen,verloren,kiste,neue-truppe,level-up,kessel-getroffen,ruelpser,film-projektor,boss-kommt,kino-kauf,kino-papier,kino-stempel}.ogg ton/
for f in loeffel1 loeffel3 saloon2 krimi3 party4 finale4 kino0 wumms-1 wumms-2 wumms-3 wumms-4 treffer-1 treffer-2 treffer-3 treffer-4 karte-1 explosion-1 explosion-2 level-up neue-truppe-1; do cp "$M$f.ogg" ton/ 2>/dev/null; done
python3 werkzeug/toene.py
godot --headless --path . --import
