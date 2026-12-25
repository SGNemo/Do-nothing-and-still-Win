# Brew Another Day

Der Name steht nur in `project.godot` (`config/name`) und im Dateinamen in `export_presets.cfg`. Der Ordner für Spielstände heißt fest `Kesselspiel`, eine Umbenennung verliert also nichts.

Prototyp eines Idle-Roguelites. Der Kessel beschwört alle Einheiten, du entscheidest nur, welche und wie stark.

## Aufbau
- `scripts/sim.gd`: komplette Spiellogik, fester Takt, eigener Zufall mit Seed. Alle Zahlen stehen oben.
- `scripts/geschmack.gd`: welche Truppe wie schmeckt (Combos). `sim.aroma[g]` zählt die Arten, `sim.combo(g)` ist die Stufe 0 bis 3, `sim.prise[g]` lässt Karten mitzählen (danach `_taste()`). Neue Art: eine Zeile in `VON`. Die 18 Regeln stehen als Text in `REGEL`, ihre Wirkung am Ende von `sim.gd` unter "Combos", die Stärken oben als `static var` (`SCHARF_…`, `KNALL_…`, `SPUK_…`, `SCHLEIM_…`, `HERZ_…`, `SPRITZ_…`). `set=COMBOS:0` misst ohne sie. Zeichen: `Icon.make("a0")` bis `"a5"`, Siegel mit Punkten: `Requisite.Combo`.
- `scripts/bots.gd`: Spielweisen für die Simulation.
- `stil/`: alle Figuren, Effekte und Landschaft als Bilder, dazu `figur.gd`. Zum Austauschen nur hier ändern.
- `scripts/*.gdshader`: Ringe, Giftfelder, Tropfen, Schatten und Landschaft im selben Look.
- `scripts/world.gd`, `scripts/hud.gd`, `scripts/main.gd`: Darstellung, Anzeige, Spielschleife. Ändern nie das Ergebnis eines Runs.

## Kampf 
Der Kessel wandert von Ort zu Ort und spuckt Diener aus. Weg und Orte: `_walk`, `_next_place`, `_arrive_at`. Begegnungen: `_encounter`. Der Weg reagiert nie auf gewöhnliche Gegner, nur auf Bosse, siehe Flucht.
- Seit Version 8 kommt alles aus dem Kessel: Karten sind neue Arten, mehr davon (`BODIES`), Stufen oder Werte. Gefallene spuckt er der Reihe nach wieder aus (`_kettle`, `SUMMON_EVERY`).
- Nichts nehmen (`keep`) gibt bis zum Ende des Runs mehr XP (`SKIP_XP`, `SKIP_UP`).
- Geheime Mischungen: `MIX`, `_fuse`. Zwei ausgerastete Truppen werden zu einer neuen Figur.
- Neue Art: Eintrag in jeder `T_…`-Liste, `BODIES`, `NEEDS`, `FLYING`, eigene Quelle `SRC_…`, eine Funktion in `_troop`. Dazu `World.TROOP`, `Icon.COLOR`, Texte in `hud.gd`, Kürzel und Spruch in `meta.gd`, Aufgabe zum Freischalten. Figuren zeichnet `tools/werkstatt/figuren/truppen.py`.
- Gegner schieben und ziehen: `_shove`, benommen machen: `stun`. Bosse und Nester rührt beides nicht. Wer eine Trommel hört (`boost`), schlägt schneller zu (`_rhythm`).
- Neue Arten laufen im Western von allein mit. Wer sich lange einen Platz merkt (`hold`), gehört dort in die Liste in `_troop`, sonst fährt ihm der Zug davon.
- Bosse: Umrührer, `_lid`, `_gourmet`. Danach `go_on()` oder `stop()`, ab dem dritten endlos.

### Flucht vor Bossen
Alles in `scripts/flucht.gd`, Zahlen oben. `sim.flucht` sagt, was der Kessel tut, `sim.puste` (0 bis 1), wie viel Luft er noch hat:
- `RENNT`: Der Boss kommt näher als `NAH`. Er läuft im Bogen um die Stelle, an der die Jagd begann, die Truppen kommen mit.
- `KEUCHT`: Puste leer. Er steht, kann nicht ausweichen, und alles tut ihm `SCHWACH`-mal so weh.
- `SCHNAUFT`: Abstand gewonnen. Er steht und sammelt Puste.
- Der Kessel hüpft Angriffen aus dem Weg, solange er Puste für `HOPP` hat.

Jeder große Angriff kündigt sich an und trifft eine Stelle, keinen Verfolgten. Wer danebenhaut, ist benommen und nimmt `OFFEN`-mal so viel Schaden. Was ein Boss gerade tut, steht in `Unit.akt`.
- Umrührer: Sturmlauf. Deckel: Sprünge, nach dem dritten Fehlsprung liegt er. Feinschmecker: saugt alles an, auch den Kessel.
- Western: Der Zug fährt vor Gegenzug und Abkuppler weg (`gleis`), der Duellant zielt auf eine Stelle (`visier`). Krimi: Der Kessel rennt zu brennenden Laternen.
- Kein Kampf ohne Ende: Nach `GEDULD` Spielsekunden steigen Schaden auf beiden Seiten und Anstrengung stetig, und der Feinschmecker frisst und heilt sich dann nicht mehr.
- Anzeige: Balken `puste_bar` in der Tafel am Kessel (`hud.gd`, klein über dem Kessel in `klein.gd`), nur solange `sim.flucht` nicht `GEHT` ist.
- Messen: `BERICHT="python3 tools/jagd.py" tools/schnell.sh 24 jagd=1 styles=schlau` zeigt je Boss Dauer, Zustände, Treffer und Schaden. `set=Flucht/AN:0` schaltet auf die alten Bosse zurück.
- Bilder: `scripts/jagdbild.gd` (Warnzeichen am Boden, Staub, Sterne), Bewegungen in `kesselwesen.gd` (`flieht`, `keucht`, `schnauft`), je Kessel anders. Ansehen ohne Spiel: `tools/werkstatt/kesselprobe.gd` mit der Folge `jagd`.

## Fragen der Wellen
`scripts/fragen.gd`: Schwarm, Gepanzerte, Fernkämpfer, Schnelle. `sim.fragen[welle]` nennt die Frage je Welle (-1 = keine), `sim.leitfrage()` die des Abschnitts. Die Leitfrage prägt Welle 4, den Höhepunkt und den Boss samt Gefolge und steht ab Beginn des Abschnitts im Programmstreifen (`scripts/programm.gd`).
- Wer passt (`HILFT`), trifft diese Gegner doppelt, alle anderen etwa halb, siehe `wirkung`. Passende Geschmäcker (`WUERZE`) helfen allen. Bosse trifft die Frage etwas schwächer (`BOSS`). Jede Truppe beantwortet genau zwei Fragen, jede Frage hat sechs Antworten, zwei davon in der Startausrüstung. Neue Art: in zwei Zeilen von `HILFT` eintragen.
- Gegner dazu entstehen in `_trupp` und `_praegen`. Sie tragen Hüte (`stil/hut`, gezeichnet von `tools/werkstatt/huete.py`), dieselben Bilder stehen auf den Karten und in der Vorschau.
- `defeat_reason()` nennt die Frage, die dem Kessel zuletzt am meisten zugesetzt hat, und Truppen, die geholfen hätten.
- Prüfstand: `tools/fragen.sh [welt=western] [welle=10]` zeigt in einer Minute, welche Truppe welche Frage beantwortet. In vollen Runs vergleichen: `tools/schnell.sh 48 "styles=blind,schlau,schlau ohne Vorschau" "keep=nie auslassen"`.
- Mehr Gegner im Schwarm bringen zusammen nicht mehr XP (`wert`).

## Ablauf und Balance
- Ein Run hat drei Abschnitte zu je sieben Wellen (`SECTION`, `_plan_waves`): zwei mit wechselnden Fragen, eine leichte (Goldrausch oder Nacht der Toten), eine mit der Leitfrage, ein Höhepunkt (Brutzeit, Eingekesselt, zuletzt Alle auf einmal), kurze Ruhe, Boss. Längen, Menge und Orte je Wellenart: `W_LEN`, `W_RATE`, `W_PLACE`, `W_SIDES`.
- Bosse kommen bei x1 nach etwa 4,5, 9,6 und 15 Minuten. Danach wird es mit `ENDLESS_HP` und `ENDLESS_DMG` schnell härter.
- Schwierigkeit: `HP_A`, `HP_B`, `HP_C` (Leben der Gegner über den Run). `LEAK` und `SOFT` bestimmen, wie der Kessel Schaden nimmt: einzelne Treffer zählen, im Gedränge bricht er langsam.
- Schwung: ab Level 8, 15 und 22 werden Gang, Beschwören und alle Truppen je 5 Punkte schneller, im Takt der Musik (`scripts/schwung.gd`, im Kampf `drive`). Gegner nicht, dafür wächst ihr Leben steiler (`HP_B`). Die Stufen sind fest in die Musik eingespielt, also nie allein ändern.
- Stand 0.24, je 64 Runs (blind / ein Favorit / schlau): Startausrüstung 11, 33 und 62 %, alles frei 20, 50 und 89 %, alle Relikte 27, 48 und 94 %. `RELIKT_HP`: Ab dem sechsten Relikt hält jeder Gegner etwas mehr aus, nur auf dem Friedhof. `ausr=r5.6` misst einzelne Relikte. `LEVEL_BONUS` ist der Hebel für den Abstand: Mehr je Stufe belohnt, wer sich festlegt, `difficulty` zieht dann nach. Runs vergleichen immer mit denselben Seeds (`FROM=900`), ganze Seed-Blöcke unterscheiden sich um bis zu 10 Punkte.
- Die Spielweise `nebenbei` klickt wie ein Mensch, der nicht nachdenkt (`scripts/bots.gd`, Stufen und Mehr vom Gleichen, Schild COMBO, jede fünfte Karte irgendeine). Mit Startausrüstung soll sie selten gewinnen (Ziel 20 %), `schlau` gut die Hälfte. `FRUEH` in `sim.gd` macht den Anfang härter, `LEVEL_BONUS` belohnt, wer sich festlegt.
- Ein Bosskampf muss immer entschieden werden. Der Bericht nennt Kämpfe über 3 Minuten bei x1 mit Seed, `tools/bosskampf.gd -- <Seed> <Spielweise> [ausr]` zeigt sie im Verlauf.
- Jeder Kessel soll andere Builds belohnen. Messen: `tools/kesselbuilds.sh 24` (Tabelle Kessel mal Spielweise, gut 25 Minuten), mit `plaene=datei zettel=1` für feste Builds. `schlau breit` sammelt viele Arten, `schlau tief` wenige auf hoher Stufe. Die Stellwerte stehen oben in `scripts/kesselkunst.gd`.
- Ziele beim Einstellen (Startausrüstung / alle Relikte): `blind` höchstens 15 / 30 %, `ein Favorit` etwa 35 / 55 %, `schlau` etwa 65 / 85 %. Vorsicht: Einstellungen, die nur mit allem frei gemessen sind, können den allerersten Run viel zu leicht machen.

## Gewürze, Tauschgeschäfte, Meisterkarten
- `scripts/karten.gd`: Namen, Texte und Stellschrauben. Kürzel `g0` bis `g11` (Nummer / 2 ist der Geschmack), `p0` bis `p7`, `m0` bis `m7`. Wirkung in `sim.gd`, zu finden über `gewuerze[…]`, `handel_[…]` und `meister`, bei Treffern gebündelt in `_wuerzen`.
- `Karten.wer(sim, id)`: Arten im Topf, denen die Karte hilft. Dieselbe Liste steht unten auf der Karte. `Karten.passt(sim, id)`: 0 bis 1, für die Automaten.
- Höchstens eine Meisterkarte je Run. Nach dem ersten Boss liegt sicher eine dabei, bis man etwas nimmt oder auslässt. Häufigkeit und erstes Level: `G_…`, `P_…`, `M_…`, `S_GEWICHT` (Zahlenkarten).
- Neu ziehen: `redeal()`, dreimal je Run, einmal mehr je Boss, zweimal mehr mit dem Relikt. Vormerken: `pin(id)`, die Karte liegt dann bei jedem Angebot, bis man sie nimmt oder löst, und nimmt einer neuen den Platz weg. In der gespeicherten Wahl stehen dafür `neu` und `merk:<Kürzel>`.
- Neue Spieler: im ersten Run nur Gewürze, im zweiten auch Tauschgeschäfte, ab dem dritten Meisterkarten (`Einstieg.kartensorten`).
- Neue Karte: Zeile und Nummer in `karten.gd`, `_hilft` und `passt` ergänzen, Wirkung in `sim.gd`, Bild in `tools/werkstatt/karten.py` und Szene in `szenen.py`, englischer Text. Prüfen: `godot --headless --path . --script tools/karten.gd` (wirkt jede Karte?). Ansehen: Startoptionen `karten=g0,p1,m2` (liegen zuerst aus) und `hat=g3,p0` (schon genommen).

## Zusammenspiele und Merkzettel
- `scripts/duo.gd`: zwölf Paare, jede Truppe hat genau zwei Partner. Sind beide im Topf, wirkt das Zusammenspiel sofort. Wirkung und Stärken in `sim.gd` unter „Zusammenspiele“, der Schaden daraus zählt in `duo_dmg`. `set=DUOS:false` misst ohne.
- Das Spiel verrät ein Zusammenspiel erst, wenn man es erlebt hat: Meldung im Kampf, Seite im Rezeptbuch, danach steht der Partner auf der Karte. Nie dieselben Paare wie die geheimen Mischungen nehmen.
- Merkzettel: `Save.merken` hebt Truppen und besondere Karten eines Runs auf, höchstens drei. Der gültige Zettel geht als `rezept` in den nächsten Run, seine Karten liegen dann öfter aus (`REZEPT_ART`, `REZEPT_KARTE`), Partner von Truppen im Topf ohnehin (`DUO_ZUG`).
- Neues Zusammenspiel: Zeile in `duo.gd` (Kürzel nie ändern), Wirkung in `sim.gd`, englischer Text. Messen mit `tools/bau.sh`.

## Zwischen den Runs
- `scripts/meta.gd`: Aufgaben, Relikte mit Preisen, Kesselarten, Rezeptbuch. Reine Daten und Regeln.
- `scripts/save.gd`: Spielstand mit Sicherung, Übernahme älterer Stände. Ein offener Run wird als Seed und Entscheidungen gespeichert und beim Weiterspielen nachgespielt.
- `scripts/kino.gd`, `scripts/ergebnis.gd`: das Kino und die Auswertung nach dem Run.
- Schlusstafel (`ergebnis.gd`): oben der Weg durch den Run, darunter drei Zettel (woran es lag oder Star des Abends, was gewirkt hat, was es dafür gibt). Alles Übrige steht hinter „Alle Zahlen“. Neues gehört auf einen der drei Zettel, nicht daneben.
- Aussehen wie im Kino: Die Tafel hängt an Seilen und fällt aus dem Schnürboden (`Kulisse.seile`, `samt`, `fallen`), Bilder stehen vor Strahlen (`Kulisse.Strahlenbild`), Zettel hängen an Nägeln. Bleibt ein Zettel kurz, füllen ihn das Ensemble (`_ensemble`) und die nächste Aufgabe (`_ziel`). Ins Kino schließt sich die Blende um den Kessel oben links und geht um den Kessel auf der Bühne wieder auf.
- Einlaufen (`ablauf.gd`): Strecke, Zettel, Balken, Ruhm und Neues kommen nacheinander, Klick oder Taste macht alles fertig, ab dem dritten Mal geht es schneller. Neues auf der Tafel meldet sich dort an (`plopp`, `wirf`, `zaehle`, `dauert`), keine eigenen Tweens, sonst bleibt es beim Abkürzen hängen. Prüfen: `xvfb-run godot --path . --audio-driver Dummy --script tools/ablauf.gd`.
- Kleines Fenster (`schlussklein.gd`): dieselbe Strecke, zwei Zettel. Ansehen: `tools/szenen.sh /tmp/bilder was=schluss welt=suppe klein=1 truppen=3:4,4:3,7:2,9:1`.
- Rückblick (`rueckblick.gd`): die letzten acht Runs, zweiter Reiter der Tafel `zettel`, `kino.show_panel("zettel", 1)`. Einträge schreibt `Save.lauf_von` nach `laeufe`, `_lauf_heil` wirft beim Laden Unbrauchbares weg. Balken, Strecke, Build und „Build merken“ nutzt auch die Schlusstafel. Ansehen: `tools/kinobilder.sh /tmp/bilder was=laeufe,aus,sieg,viel,zahlen,abbruch,erster`.
- `Sim.new(seed, events, load_out)`: Ohne `load_out` ist alles frei und kein Relikt aktiv, so misst die Simulation. Ruhm: `glory_parts`.
- Texte: Deutsch steht im Code, Englisch in `texte/en.tsv`. Neue Texte dort eintragen, `python3 tools/texte.py` findet Lücken.

## Einstieg für neue Spieler
- `scripts/einstieg.gd`: was der erste Run und das Kino erst später zeigen (`AB`, `im_kino`), dazu kurze Tipps des Kessels mit Zeigehandschuh (`TEXT`). Jeder Tipp kommt einmal, gemerkt unter `gesehen`. Die Sim weiß davon nichts.
- Neuer Tipp: Text in `TEXT`, Bedingung in `karten`, `draw` oder `kino_tipp`, Englisch in `texte/en.tsv`. Geheime Mischungen nie erwähnen.
- Hatte ein Spielstand schon drei Runs, bevor es Tipps gab, gelten alle als gesehen. Ansehen mit leerem Stand: Startoption `save=user://neu`.

## Kessel und Vorstellungen
- Vier Kessel, jeder belohnt andere Entscheidungen. Regeln in `sim.gd` bei `K_DRUCK` und den Konstanten darunter, Texte in `Meta.POTS`, Anzeige über `Hud.pot_words`, `keep_words`, `card_mark`.
  - Alter Kessel: ohne Zusatzregel, daran wird alles andere gemessen.
  - Schnellkochtopf: jede Karte +1 Druck, mehr Druck heißt schneller beschwören, die vierte knallt (`_bang`). Auslassen senkt den Druck um zwei.
  - Suppentopf: nach ein- oder zweimal Auslassen zählt die nächste Karte zwei- oder vierfach (`card_times`, `card_gain`).
  - Fonduetopf: sieben Arten zu höchstens zwei, alle fangen schwächer an, ab der vierten macht jede Art alle stärker (`variety`).
- Skills: Was jeder Kessel von selbst kann, samt allen Zahlen, steht in `scripts/kesselkunst.gd` (`takt()` einmal je Takt aus `_kettle`). Jeder soll einen anderen Build zum besten machen, das ist beim Nachstellen das Ziel:
  - Alter Kessel, Tritt: wirkt nach dem stärksten Geschmack, belohnt einen Geschmack auf hoher Stufe.
  - Schnellkochtopf, Dampf: verbrüht unter Druck (`Unit.dampf`), Knalle treffen Verbrühte härter und sind je Druck überall stärker. Belohnt Knalle.
  - Suppentopf, Nachschlag: heilt und schützt (`Unit.satt`), die ganze Art schlägt härter zu, je weniger Arten im Topf, desto mehr. Belohnt wenige zähe Truppen.
  - Fonduetopf, Käsefäden: je Art hängt ein Gegner daran (`Unit.faden`), einzelne Treffer gehen anteilig an alle, je Art über drei mehr. Knalle, Brand und Gift nicht. Belohnt viele Arten.
- Auftritt der Skills: `scripts/kunstbild.gd` hört auf das Ereignis `kesselskill`, der Kessel spielt mit über `Kesselwesen.kunst()`. Bilder: `tools/werkstatt/kesselkunst.py`. Ansehen: `tools/kunst.sh /tmp/dampf 500 2,6,10,16 topf=1 mal=2 truppen=0:3,3:3 wave=8 nah=0.7`.
- Skills messen: `set=Kesselkunst/AN:0` schaltet alle ab, in `tools/bau.sh` wählt `k1 d2` den Kessel und seinen Druck.
- Aussehen und Charakter: `scripts/kesselwesen.gd`, je Kessel eine Klasse mit Maßen, Miene, Marotten im Stehen (`tricks`, `marotte`) und Beiwerk. `regel()` bekommt in jedem Bild Druck, Sud, gelernte Arten und die Zahl der Karten, daraus kommen alle Reaktionen. `scripts/kessel.gd` läuft und zeichnet für alle vier gleich, die Beine sind bei allen dieselben. Teile: `tools/werkstatt/kesselteile.py`, ansehen mit `tools/werkstatt/kesselprobe.gd` (`regel`, `tricks`).
- Im Kino steht derselbe Kessel (`scripts/kinokessel.gd`). Nach Änderungen am Aussehen die kleinen Bilder neu machen: `tools/kesselsymbole.gd`.
- Der Beschwörer: `scripts/beschwoerer.gd` entscheidet, was er tut (`ducken`, `jubeln`, `einmal`, `MUSSE` für die Langeweile), gezeichnet in `tools/werkstatt/figuren/zauberer.py`.
- Schwierigkeit: sechs Vorstellungen (`Sim.V_…`, `Meta.STUFEN`), jede behält die Regeln der vorigen und gibt mehr Ruhm (`STUFE_RUHM`). Die nächste öffnet ein Sieg auf der höchsten offenen. Im Spielstand: `stufe`, `stufe_frei`, `zahlen.stempel` (je Kessel die höchste gewonnene plus eins).
- Andere Welten: `boss_mul()` auf Boss-Leben malnehmen und `_boss_guards()` nach dem Aufstellen aufrufen, der Rest gilt über `super`.
- Messen: `tools/schnell.sh 16 "styles=zufällig,Vielfalt" "keep=jedes 4.,zum Kessel" topf=3 stufe=2 ausr=voll`. „zum Kessel" spielt so, wie der Kessel es belohnt. Ansehen: Startoptionen `topf=1 stufe=2`.

## Kleines Fenster
- Zoom: Mausrad, Plus und Minus, 0 für normal (`main.gd`, `zoomen`). Nur im Kampf, bei Karten, Pause und Kino tut er nichts. Die Stufe steht im Spielstand unter `zoom`, für das kleine Fenster unter `klein.zoom`. Die Kamera rückt nur (`World.abstand`), sie dreht sich nie.
- Der Zoom ändert nie einen Run: Gegner erscheinen immer außerhalb des weitesten Bildes (`Sim.BILD`), egal was eingestellt ist. Wer `World.ZOOM_WEIT`, den Blickwinkel oder `_bildmitte` ändert, muss `Sim.BILD` nachrechnen.
- Trupps laufen in `ANLAUF` Spielsekunden herein (`Sim._kommt`) und sammeln sich dort, wo sie früher aus dem Boden kamen. Neue Gegnergruppe: erst wie gewohnt hinstellen, dann `_kommt(p)`. Hinterhalte, Gullys, Kakteen und Nestbrut kommen weiter aus dem Boden. Ansehen: Startoption `zoom=1.4`.
- `scripts/fenster.gd`: Fenster in der Ecke (Knopf `Klein`, F9). Immer oben, nimmt nie den Tastaturfokus. Größe nach Höhe des Monitors, Platz als Anteil der freien Fläche, beides im Spielstand unter `klein`.
- `scripts/klein.gd`: eigene Anzeige, gerechnet auf 480 x 270. Liest nur aus `Sim` und `Hud`, wählt über dieselben Signale. Neue Kartenarten bekommen ihre Texte in `Hud.card_words`, das gilt für beide Ansichten.
- Prüfen: `godot --headless --path . --script tools/fenster.gd` rechnet erdachte Monitore durch. Bilder wie unten mit `EXTRA=klein=1 tools/shots.sh …`.

## Kulissen
- `scripts/umgebung.gd` baut die gezeichnete Umgebung: Boden, Landschaft, was im Wind weht, dunkle Umrisse am unteren Bildrand. Welche Welt welche nimmt, sagt `_kulisse()` in `world.gd`, `western_welt.gd`, `krimi_welt.gd`. Alles hängt nur vom Ort ab, die Regeln wissen davon nichts.
- Neues Ding: in `tools/werkstatt/kulissen.py` malen und in `WELT` eintragen (Breite, Höhe, Fußpunkt), `python3 tools/werkstatt/kulissen.py . friedhof` schreibt Sammelbild und `scripts/kulissen_teile.gd`. Dann in `umgebung.gd` aufstellen. Böden: `boden.py`, Zeichenmaschine: `cel.py` (numpy, scipy, pillow).
- Stil seit Runde 12: Trickfilm der 1930er statt Aquarell. Flache Farben, ein harter Schatten rechts unten, dunkelblaue Tuschelinie (`TUSCHE` in `cel.py`), dünner als bei den Figuren. Regel: Die Karte bleibt ruhiger und matter als alles, was darauf kämpft, und reines Schwarz gehört den Gegnern. Die Bilder sind doppelt so fein wie ihre Maße in `kulissen_teile.gd` (`AUS`), damit sie auch herangezoomt scharf sind.
- Klare Kanten am Boden: Flecken und Wege stehen als Abstand zum Rand in `flecken.png` und `karte-friedhof.png`, `kante()` und `tusche()` machen daraus Fläche und Linie. Nie eine weiche Wolke mit Schwellwert abschneiden, das gibt Treppen.
- Zoom: `World` setzt `Umgebung.zoom` (1 = normal). Ab dem Herauszoomen wird bis `WEIT` gestreut, die Umrisse vorn wandern mit der Kamera mit.
- Tiere (`scripts/getier.gd`, gemalt in `leben.py`) sitzen herum und fliehen vor Kessel, Figuren und Knall. Welche es wo gibt, steht in `Getier.WER`, höchstens `VIELE` zugleich.
- Die Umgebung reagiert: `Umgebung.stoss(ort, weite)` lässt Dinge hüpfen, Lichter zucken und Tiere fliehen. Gerufen wird es von `World._fx` (große Explosionen und Wellen) und `Trick.beben`. Halme biegen sich vor dem Kessel weg (`kulisse.gdshader`).
- Farben der Böden mischen die Shader `stil/shader/boden*.gdshader`, Gemeinsames steht in `trickboden.gdshaderinc`. Friedhofswege stehen in `karte-friedhof.png`, Shader und Aufstellung lesen dieselbe Karte.
- Schwarz-weiß und bunt: Ein Run beginnt ganz ohne Farbe. `scripts/grau.gdshaderinc` nimmt sie weg, einmal im Kinofilter über dem Spielfeld, einmal schwächer über den Anzeigen (`Hud.grau`, bis Level 10 kehrt ihre Farbe zurück). Boden und Dinge sind immer bunt gemalt. Wie weit der Kessel eingefärbt hat, steht in `World._ground_goal` (Level 1: 3 m, Level 10: 11 m, Level 20: 25 m, etwa ab Level 31 alles).
- Bilder in `stil/kulissen` bleiben ohne VRAM-Kompression, sonst dauert jedes Bild in der Cloud (Software-Grafik) zehnmal so lange.

## Welten
Welche Welt läuft, steht im Spielstand unter `welt` und in der Ausrüstung des Runs (`load_out.welt`). `main.gd` setzt danach die Regeln (`Meta.new_sim`) und die Kulisse (`_stage`) ein. Gewählt wird im Kino über die Leiste über dem Startknopf (`_film_page`), Namen und Bedingung stehen in `Meta.WORLDS` und `Save.world_open`. Zum Ansehen: Startoption `welt=western`.
- Neue Regeln für andere Welten nie in `sim.gd`, dort stehen nur Haken wie `deck()`, `wave_name()`, `boss_kinds()` oder `headline()` (Meldungen).
- Aufgaben: `Meta.ONLY_SOUP` zählen nur in Welt 1, die mit `"art": 3` nur im Western, der Rest überall.

### Western
- `scripts/western.gd` erbt von `Sim`: Gleis statt Wanderweg, Waggons mit Plätzen, eigene Gegner und Bosse. Aufbau des Runs, Tempostufen, Endlos und Beute wie in Welt 1. Alle Zahlen stehen oben.
- Truppen und Gegner rechnen mit `kp`. Während sie dran sind, zeigt `kp` auf ihren Waggon, der echte Platz des Kessels steht dann in `engine`.
- Waggons ändern: Plätze `SEATS`, Abstand `GAP`, Leben `WAGON_HP`, höchstens `MAX_WAGONS`. Wo einer steht, sagt nur `wagon_pos`, wo jemand sitzt nur `seat_pos`. Bild: `stil/landschaft/western-wagen-*.png`, gezeichnet in `western_welt.gd` (`_car`, `_draw_car`).
- Bosse: `_duellist` (Duell: genug Schaden in `DRAW` Sekunden, sonst fällt die stärkste Art), `_uncoupler` (hängt den letzten Waggon ab), `_oncoming` (Gegenzug). Leben: `BOSS_LIFE`. Pulverfässer: `_barrel`, Goldreiter: `_gold_run`.
- `scripts/western_welt.gd` zeichnet (Haken in `world.gd`: `_kulisse`, `_ahead`). Figuren: `tools/werkstatt/western.py`, `western2.py`, Plakate: `plakate.py`.
- Einstellen: `tools/schnell.sh 40 welt=western "styles=zufällig,ein Favorit" "keep=nie auslassen" set=Western/TOUGH:0.4`. `Western/bot_wagons:1` begrenzt die Waggons. Ziel wie in Welt 1.
- Bilder: `EXTRA="welt=western wave=6" tools/shots.sh …`


### Krimi (Probevorstellung)

- `scripts/krimi.gd` erbt von `Sim`, `scripts/krimi_welt.gd` von `World`. Zehn Wellen, ein Boss, danach ist Schluss. Zählt nicht als ganzer Sieg und nur in der Schwierigkeit Normal.
- Regel: Kessel und Truppen treffen nur, was im Licht steht. Solange die eigene Seite handelt, stehen in `enemies` nur die Gegner im Licht (`_our_turn`, `_foes_turn`), `alle` enthält jeden.
- Licht machen der Kessel (`licht`), Laternen (`laternen`) und alles aus `LEUCHTET`. Eine neue Art, die leuchten soll, kommt dort dazu. Der Boden zeichnet genau diese Kreise.
- Einstellen: `tools/schnell.sh 40 welt=krimi "styles=zufällig,ein Favorit" "keep=jedes 4." set=Krimi/TOUGH:1.5`. `Krimi/bot_licht:0` verzichtet auf die Karte "Mehr Licht".
- Zeichnungen: `tools/werkstatt/krimi.py`.
- Gegenden: Altstadt, Kinoviertel, Hafen. Jede hat ihren eigenen Straßenbelag in `boden_strasse.gdshader` (`gebiet`: wo gewechselt wird, was links und rechts liegt). Im Hafen wiederholt sich alles nach 36 m: 18 m Lagerhäuser, 18 m Wasser mit einem Schiff, Shader (`bucht`) und `Umgebung._krimi` müssen dabei zusammenpassen.
- Die Kamera schaut 1 m über den Kessel hinweg (`KrimiWelt._ahead`) und hat einen etwas weiteren Ausschnitt (`near`), damit die Häuser unter der Wellentafel zu sehen sind. Steht ein Gegner hinter der Truppenleiste, scheint sie durch (`Hud.durchscheinen`, `KrimiWelt.dahinter`). Neonschein auf der Straße besteht aus Schlieren am Bordstein, nie aus runden Flecken: Rund und hell heißt im Krimi "hier kann man treffen".
## Musik und Geräusche
- `scripts/ton.gd`: spielt alles ab, hört auf die Ereignisse der Sim (`ereignis`). Die Regler stehen im Einstellungsfenster. Musik und Geräusche haben eigene Busse, gespeichert unter `ton`, `musik`, `geraeusche`. Mindestabstände häufiger Geräusche: `REGELN`.
- Musik: je Stück `ton/musik-<name>-alt.ogg` (Grammofon, graues Spiel) und `-voll1.ogg` bis `-voll4.ogg` (Band, ab der ersten Farbe). Jedes Stück hat eigene Tempi (`TEMPO`). Von Grau zu Farbe beginnt die neue Fassung bei Schlag 1, zwischen den Stufen geht es beim nächsten Takt an derselben Stelle weiter.
- `scripts/filmklang.gd`: lässt beide Busse nach einer Lichttonspur der 1930er klingen (Regler „Filmklang“, gespeichert unter `filmklang`, bei 0 ist alles aus). Geräusche halb so stark wie Musik. Der Projektor surrt nur zu Beginn eines Films. Wer dort Werte ändert, misst `AUSGLEICH` neu, damit der Regler nicht leiser oder lauter macht. Anhören ohne Spiel: `tools/filmklang.gd`. Projektor und Knacken erzeugt `tools/werkstatt/ton/film.py`.
- Geräusche in mehreren Fassungen: `ton/ki/<name>-1.ogg` und weiter (nicht im Repo) ersetzen `ton/<name>.ogg` und wechseln sich ab. `treffer`, `wumms`, `explosion` und `karte` gibt es nur dort. Gewöhnliche Treffer klingen höchstens alle ein bis drei Sekunden und auf dem Schlag der Musik (`_hauen`).
- Fertige Tracks in `ton/ki/<name><stufe>.ogg` mit Schlagliste `.json` daneben (nicht im Repo, Rechte ungeklärt, siehe `QUELLEN.md`): Heißt einer wie ein eigenes Stück, ersetzt er es Stufe für Stufe, die aus `KI` kommen dazu, die aus `ANLASS` gehören zum Kino, zu einer Welt oder ihrem Boss. Die Welt ist das Kürzel aus `Meta.WORLDS`, eine neue Welt braucht also nur eine Zeile in `ANLASS`. Jeder darf fehlen, dann läuft die übliche Mischung. Im Speicher liegen nur das laufende Stück und das nächste, geladen wird im Hintergrund. Sie haben einen echten Schluss und laufen einmal durch. Geräusche dort ersetzen gleichnamige aus `ton/`.
- Die vier Stufen (Levelgrenzen und Tempofaktoren) stehen nur in `scripts/schwung.gd`. Wer dort Faktoren ändert, muss `FAKTOR` in `tools/werkstatt/ton/party.py` anpassen und die Musik neu erzeugen.
- Der Kessel läuft im Takt: `Ton.schlag()` sagt, wo die Musik ist, `scripts/kessel.gd` setzt auf jedem zweiten Schlag einen Fuß auf. Das Tempo kommt aus `Ton.schlagdauer()` und darf wechseln. Neue Stücke brauchen den ersten Schlag ganz am Anfang der Datei und eine Länge von ganzen Viererblöcken. Prüfen: `godot --headless --path . -s tools/takt.gd`.
- Dateien in `ton/`, erzeugt mit `tools/werkstatt/ton/`, Herkunft in `QUELLEN.md` dort.

## Pause, Einstellungen, Tastatur
- `scripts/pause.gd`: Pausenmenü (Esc, P oder Knopf) mit Nachfrage vor „Run beenden“ und das Einstellungsfenster, im Kino dasselbe. In der Pause steht der ganze Baum (`get_tree().paused`), nur `main.gd`, Ton, Pause und Tastatur laufen weiter. Neue Knoten unter `main.gd`, die mit stehen sollen, brauchen `PROCESS_MODE_PAUSABLE`.
- `scripts/saal.gd`: der Kinosaal hinter der Pause (Vorhang, Sitze mit den eigenen Truppen, Kessel mit Sprüchen in `SPRUECHE`). Nur im Kampf, im Kino gehen die Einstellungen über dem Kino auf. Alle Pausentafeln sind `Kulisse.Tafel` (`run`, `pause`, `einstellungen` in `GRUND`), `Kulisse.fallen` lässt sie herabfallen.
- `scripts/meinrun.gd`: „Mein Run“ in der Pause, links alles, was der Run dabeihat, rechts groß erklärt, worauf Maus oder Tastatur zeigen. Texte aus `erklaerung.gd`. Ansehen: `tools/meinrun.sh /tmp/r truppen=0:2,3:4 hat=g2 finds=5 stat=2,1,0,1 wave=3 stueck=t3,a0` (auch `lang=en schrift=1 seiten=einstellungen,frage folge=20`), Bilder heißen `/tmp/r-t3.png`.
- Neue Einstellung: Feld in `Save.fresh`, je ein Fall in `einstellung` und `einstellen` (`main.gd`), eine Zeile in `scripts/einstellungen.gd` (`_schalter` oder `_regler`). Gesichert wird beim Schließen.
- „Bild wackelt: Weniger“ ist `Film.ruhig`: keine Kamerastöße, kein Heranfahren, kein zitterndes Filmbild. Neue Kamerabewegungen bitte auch daran hängen.
- „Schrift: Größer“ ist `Ui.gross`: Schrift bis 20 wächst um 4, darüber weniger, ab 36 gar nicht. `Ui.label`, `title`, `block`, `button`, `hud.label`, `hud.title` und `Requisite.passend` machen das von allein, immer mit der normalen Größe aufrufen. Eigene Größen setzt man mit `Ui.schrift(knopf, 21)` statt `add_theme_font_size_override`. Wer selbst zeichnet oder Text ausmisst, nimmt `Ui.punkt(16)` statt `16`. Beim Umstellen im Spiel zieht `Ui.nachziehen` alles nach, danach laufen `kino.refresh()` oder `hud.neue_sprache()`. Wer noch mehr braucht, bekommt eine Methode `neue_schrift()`, sie wird gerufen. Das kleine Fenster bleibt, wie es ist. Ansehen: Startoption `schrift=1`.
- `scripts/tastatur.gd` findet alle sichtbaren Knöpfe und Regler im offenen Menü selbst. Neues Menü: in `main.gd` in `_tasten_bereich` und `_tasten_name` eintragen, sonst nichts. Der gewählte Knopf meldet `mouse_entered` und `mouse_exited` wie unter der Maus. Ob gerade die Tastatur wählt, sagt `Tastatur.aktiv`.
- Prüfen, ohne Grafik in unter einer Minute: `godot --headless --path . --script tools/tasten.gd -- save=user://tastentest lang=de`

## Gezeichnete Oberfläche
- `scripts/tusche.gd` ist eine StyleBox, die sich selbst zeichnet: Tuschelinie mit wechselnder Dicke, ein Schatten unten rechts, Schlagschatten. Formen: `blatt`, `karte`, `ticket`, `band`, `stern`, `blase` (Spitze über `zipfel`). `zier = 1` zieht einen Rahmen innen, `zier = 2` dazu verzierte Ecken.
- Benutzt wird sie über `Ui.box(…)`, `Ui.paint(…)` und `Ui.look(…)`. Glatte `StyleBoxFlat` nur noch dort, wo keine Linie zu sehen sein soll.
- `Feder.an(knopf)` lässt einen Knopf federn, `Ui.button` macht das von allein.
- Überschriften in Lobster (`Ui.title`), alles andere in Fraunces (`Ui.TEXT`, beide OFL).
- `scripts/kulisse.gd`: Bühnenteile. Tafeln fallen an Seilen herab (`Tafel`, Hintergrund je Inhalt in `GRUND`), Plakate pendeln am Nagel, dazu Lichtkegel, `Knall` und `plopp`.
- `scripts/blende.gd`: Irisblende mit Titelkarte. In `main.gd` läuft jeder Szenenwechsel über `_szene(danach, titel, unter)`, ein neuer Run über `_vorhang(seed)`. Solange `blende.haelt` gilt, steht die Spielzeit. Mit `auto=` gibt es keine Blenden.
- Startbild des Kinos: links Aufgaben und Rezeptbuch, in der Mitte Ruhm und was man sich leisten kann (`_screen`), rechts der nächste Run mit Startknopf (`_programm`, eine Zeile je Tafel). Neue Auswahl für den Run: Zeile in `_programm`, Tafel in `show_panel`, Hintergrund in `Kulisse.Tafel.GRUND`.
- Rote Fähnchen für Neues: `Save.stand(tafel)` nennt alles, was es dort gibt, `Save.neu(tafel)` was davon noch nicht angesehen ist. Das Aufschlagen der Tafel hakt es ab, dort bleiben die Fähnchen bis zum Schließen. `_faehnchen(knopf, text)` malt eins.
- Jede Aktion im Kino antwortet: `kino.relikt(i)` kauft oder gibt zurück (`Kulisse.Flug` lässt Sterne fliegen, `Lines.weit` das Gold laufen), `_waehlen(was)` setzt eine Auswahl und lässt die Schleife draufknallen, `_verhuellen(auf, rechteck, id)` packt Neues in Papier, das von selbst aufreißt. Alles steckt nur im Bild: Der Spielstand ist sofort geändert, und jeder Klick geht weiter. Töne über das Signal `klang`.
- Relikte tanzen beim Kauf: `Relikttanz.los(platz, bild, kuerzel, szene)` gibt jedem Bild Arme und Beine. Neue Bewegung: eine Liste von Haltungen in `SZENEN`. Töne im Kino sind eigene, kurze (`tools/werkstatt/ton/kinotoene.py`), lange Signale wie `kiste` gehören dort nicht hin, weil man viel hintereinander klickt.
- Wartet der Kessel lange auf eine Karte (`NAG_AT` in `main.gd`), klopft eine Faust an die Scheibe (`klopfhand.gd`), im Takt des Geräuschs `kessel-wartet`. Neues Geräusch: Zeiten in `SCHLAEGE` anpassen.
- Kesselwahl: Jede Karte zeigt aus `Meta.POTS` nur `fuer`, `gut` und `schlecht`, der ganze `text` steht auf dem Zettel unter der Maus. Ändert sich eine Regel, beides anpassen.
- Große Schrift im Kino prüfen: `tools/kinobilder.sh … schrift=1`. Kurze Führung als Film: `tools/kinofilm.gd`.
- Schrift im Kino nicht unter 14, längere Texte ab 17. `_passt(label, breite)` verkleinert eine Zeile, bis sie in beiden Sprachen passt.
- Kino und Menüs ansehen, ohne das Spiel zu bedienen: `tools/kinobilder.sh /tmp/bilder was=kino,relikte stand=mitte` (auch `neu`, `voll`, `lang=en`), Bildfolge mit `folge=12 takt=0.05`.

### Akte: Umgebung im Lauf eines Runs
- `scripts/stimmung.gd` hält je Welt und Akt Licht, Schatten, Bodenfarben und Wetter, jeweils für Anfang und Ende des Akts. `scripts/umgebung.gd` stellt je Gegend andere Dinge auf (`_gegend()`: 0, 1, 2). Gefärbt wird nur die Umgebung, nie die Figuren.
- Friedhof und Western wechseln nach jedem Boss: `World.neuer_akt(n)` schaltet hart um, gedacht für den Moment hinter der Blende. Ruft es niemand, holt es `_akt_folgen` eine Sekunde später nach. Der Krimi wechselt ab Welle 4 und 7 im Weiterlaufen (`Umgebung.weiter`). Endlos geht nach dem Morgenrot durch dieselben Gegenden.
- Ansehen: Startoption `akt=1,0.8` (zweiter Akt, zu 80 Prozent vorbei, gleich bunt), zusammen mit `welt=western`.
- Neue Dinge malt `tools/werkstatt/akte.py`, sie landen über `kulissen.py` im Sammelbild. Kräftiges Gelb darin leuchtet nachts von selbst.

### Anzeigen im Kampf
- Bilder der Karten: `stil/szenen/<Kürzel>.png`, gezeichnet von `python3 tools/werkstatt/szenen.py stil/szenen [Kürzel oder Sorte ...]`. Sorten: `t` neue Art, `n` mehr davon, `l` Stufe, `x` rastet aus, `f` Mischung, `s` Werte, `w`, `h`, `g` Gewürz (Küchentisch), `p` Tausch (Riss in der Mitte, links Gewinn, rechts Preis), `m` Meisterkarte (Bühne mit Vorhang). `scripts/szenen.gd` wählt die Szene und den Ausschnitt fürs kleine Fenster. Fehlt ein Bild, zeigt die Karte ihr Symbol auf Strahlen. Keine Schrift und keine Zahlen in die Bilder.
- Fundstücke (`u0` bis `u15`) und Relikte (`r0` bis `r19`): `tools/werkstatt/fundstuecke.py stil/karten`. Neue Bilder in beiden Ordnern mit `mipmaps/generate=true` importieren.
- `scripts/requisite.gd` zeichnet, was kein Kasten ist: `Karte` (Eintrittskarte zum Anklicken, `hinein()` wirft sie in den Kessel), `Tafel` (hängt an Schnüren oder wird von einer Hand gehalten), `Band` (Banderole hinter einem Label), `Rohr`, `Topf` (Leben), `Streifen` und `Filmbild` (Truppenleiste), `Knopf` (rund mit Zeichen, Text erst unter der Maus), `Lampen` (hier wartet eine Wahl), `Zacken` (Kessel knapp).
- Ordnung im Kampf (`hud.gd`): Links der Kessel mit höchstens einer Meldung (`_tafel`: was die Welt sagt, sonst der Kessel, alles Weitere unter der Maus). Oben der Weg durch den Abschnitt, ein Feld je Welle (`Rohr.teile`), am Ende der Boss. Unten nur Bild, Anzahl und Sterne jeder Truppe und die Combos, die schon wirken. Was zum Aufstieg fehlt, Geschmäcker, freie Plätze und Werte stehen erst bei der Kartenwahl da (`refresh_units`, `wahl`). Bis zu acht Arten passen nebeneinander.
- Das Level steht auf einer kleinen Eintrittskarte mitten auf der XP-Leiste (groß in `hud.gd`, klein in `klein.gd`), der Stern läuft dahinter durch. Schrift nie direkt auf eine Leiste legen, die sich füllt.
- `scripts/regung.gd` macht die Anzeigen lebendig: Eine Truppe wächst oder steigt auf (Hüpfer, Strahlen, Wort darüber), der Kessel verliert oder gewinnt Leben (Zahl), Kessel in Not und gerettet, neue Welle (Schild schwingt), Boss naht (rotes Schild, Bild klopft), Boss getroffen. Sie vergleicht nur alte und neue Werte der Sim, eigene Ereignisse braucht es nicht. Bausteine für andere Stellen: `Regung.hopp`, `Regung.schwingen`, `wort`. „Bild wackelt: Weniger“ dämpft alles davon. Im Krimi wird nur das Papier der Truppenleiste durchsichtig (`durchscheinen`).
- Neue Meldung: `show_toast`. Meldungen stellen sich an, höchstens drei warten.
- Eigene Formen in `_draw` mit `Requisite.form`, `linie`, `punkt` zeichnen und am Ende `Requisite.raus(self)` aufrufen, das bündelt alles zu einem Zeichenaufruf. Was leben soll, kommt in die Gruppe `Requisite.LEBT` (acht Zeichnungen je Sekunde).
- Neues Zeichen für einen runden Knopf: ein Fall in `Knopf._draw`. Neue Welt: ihre Bosse in `Ui.BOSS_PIC` eintragen, das Bild an der Bossleiste kommt von dort.
- Zum Ansehen: `relikte=1` (alle Relikte), `ab=600 leben=0.25` (Kessel fast zerbrochen).

### Kartenwahl und Erklärungen
- `scripts/kartenblatt.gd` baut eine Level-up-Karte. Alle sind gleich aufgeteilt: Bild, Schild mit der Sorte, Name, was sich ändert (vorher und nachher), unten der eigene Aufbau. Neue Kartenart: ein Fall in `sorte` und `bauen`, dazu `Erklaerung.SORTE`. Kopfzeile, Auslassen und Neuziehen stehen in `Hud._build_shop` und `open_shop`.
- `scripts/erklaerung.gd` ist der gemeinsame Zettel unter der Maus: `Erklaerung.an(teil, func() -> Dictionary: return Erklaerung.truppe(sim, k))`, als dritte Angabe die Seite, auf der er am liebsten steht (`Vector2.UP`). Fertige Inhalte: `truppe`, `geschmack`, `wert`, `frage`, `welle`, `duo`, `karte`, `sorte`. Eigene: `Erklaerung.zettel(kopf, [Erklaerung.zeile(text, bild, "gut")], bild, unterzeile, farbe)`. Zusammenspiele nur zeigen, wenn `save.in_book(4, i)` gilt.
- Während der Wahl stehen alle Erklärungen im Schaukasten rechts neben den Karten (`scripts/schaukasten.gd`), damit nichts verdeckt wird: `Erklaerung.kasten(bereich, schaukasten)` gilt für alles in dem Bereich. Zeigt die Maus auf nichts, steht dort das Programm (`Hud._vorschau`): die nächste Welle und was danach kommt. Er nimmt dieselben Zettel wie sonst und sucht sich die größte Schrift, die passt.
- Solange der Run noch schwarz-weiß ist, behalten bei der Wahl kräftige Farben ihre Farbe (`akzent` in `scripts/grau.gdshader`, gesteuert in `Hud.draw_grey`). Zeichen, Schilder und Sterne also kräftig färben, Papier blass, dann bleibt es grau. Ansehen: `tools/kartenwahl.sh` mit `grau=1`.
- Texte auf Karten suchen sich mit `Kartenblatt.gross` selbst die größte Schrift, die in ihr Feld passt, auch mit der Einstellung "Schrift: Größer".
- `scripts/kartentrick.gd`: kleine Szenen für Austeilen, Neuziehen, Wählen, Auslassen und Vormerken. Bewegt wird nur das Bild (`offset_transform`), zu klicken ist alles sofort, ein Klick beim Austeilen legt alle Karten gleich hin. Als Film mit echten Klicks: `tools/kartenfilm.sh /tmp/karten.mp4 lang=de truppen=0:2,3:3 karten=t8,s0,t3,g0`.
- Ansehen: `tools/kartenwahl.sh /tmp/bild.png lang=de truppen=0:2,3:3 stat=2,1,3,0 karten=t8,s0,t3,g0 maus=310,260`. Passt der Text auf allen Karten: `tools/kartenwahl.sh alle lang=en` (auch `welt=western`, `welt=krimi`).

## Werkzeuge (Godot 4.7.2 als `godot` im Pfad)
- Ganzer Weg als Bilderreihe (Kino, Karten, Kampf, Pause, Schlusstafel, Kino-Fenster), knapp anderthalb Minuten: `tools/durchgang.sh <Ordner> stand=neu|alt lang=de|en [welt=western] [klein=1]`. Mehrere zugleich sind möglich, jeder hat seinen eigenen Spielstand.
- Simulation auf allen Kernen: `tools/schnell.sh 24 "styles=zufällig,Golem" "keep=nie auslassen,jedes 4."` (Runs je Feld). Dazu `ausr=start` oder `ausr=voll`, `endlos=1` und `set=POWER:1.3,T_DMG.3:60` zum Ausprobieren von Werten. Etwa 35 Runs je Minute, unter 200 Runs ist die Streuung groß.
- Spielweisen zum Vergleichen: `blind` (irgendeine Karte), `erste Karte`, `ein Favorit` (einfacher Plan) und `schlau`, dazu `schlau Scharf` und je ein Plan für jeden Geschmack. Die schlauen stehen in `scripts/schlau.gd`, nutzen nur, was auf dem Bildschirm steht, und lassen selbst aus. Neue Kartenart: ein Fall in `Schlau.wert`.
- Wie stark ist ein fester Build: Datei mit Zeilen wie `Name|t1:3:2 t10:2 s0:2 g4 p2 m3` (Art:Karten:Stufe), dann `tools/bau.sh datei seeds=4 kraft=1 set=difficulty:6` (ohne das höhere Leben sterben alle Gegner, und jeder Build sieht gleich gut aus). Ausgabe: Schaden je Seed, je Quelle, durch Zusammenspiele.
- Wie oft klappt ein angesteuerter Build: `tools/schnell.sh 24 plaene=datei zettel=1`, je Zeile `Name|t1 t10 g4 m3`, das Wichtigste zuerst. Ohne `zettel=1` steht nichts auf dem Merkzettel.
- Ein Run als Protokoll: `godot --headless --path . --script tools/trace.gd -- 5 "jedes 4." zufällig`
- Gleicher Seed, gleiches Ergebnis: `godot --headless --path . --script tools/simulate.gd -- check=1`
- Screenshots vom laufenden Spiel: `tools/shots.sh /tmp/bilder 3 "ein Favorit" "jedes 4." 70,450,560`
- Prüfwert ohne Grafik, muss zu dem von `shots.sh` passen: `godot --headless --path . --script tools/fingerprint.gd -- 3 "jedes 4." "ein Favorit"` (andere Welten: dahinter `western` oder `krimi`)
- Weg und Bewegung der Horde in Zahlen: `godot --headless --path . --script tools/weg.gd`
- Relikt-Baum leer gegen voll: `tools/fortschritt.sh baum 24`, Fortschritt über viele Runs: `tools/fortschritt.sh weg 8`
- Sind alle Aufgaben schaffbar: `godot --headless --path . --script tools/aufgaben.gd`
- Spielstand prüfen: `godot --headless --path . --script tools/spielstand.gd`
- Bestimmte Arten ansehen: Startoption `truppen=8:4,10` (Art 8 auf Stufe 4, Art 10 auf Stufe 1), fertige Mischungen: `mix=0,3`. `auf=8`: alle 8 Spielsekunden steigt jede Art eine Stufe
- Bildrate und Lasten messen: im Spiel F3 (Anzeige) und F4 (Messlauf, schreibt `Messung.txt` neben das Spiel), ohne Bedienung `tools/messen.sh 5 8 128x72`. Der Messlauf steht in `scripts/messung.gd`, der Bildtakt in `pacing` in `scripts/main.gd`.
- Spiel mit echter Maus bedienen: `tools/maus.sh /tmp/bilder /tmp/stand "klick 808 575; warte 3; bild start"`. Die Taste bleibt 0,4 Sekunden unten (`HALT=`), denn ein zu kurzer Klick verdeckt Fehler. Mit `EXE=build/Brew-Another-Day.exe` geht es auch an der gebauten Datei.
- Inszenierung ansehen: `tools/clip.sh /tmp/boss.mp4 3 "ein Favorit" 600 wave=6 bossleben=0.02 nah=0.75` (Boss nach einer Sekunde, fällt schnell um), `ab=1000` spult zu dieser Spielzeit vor
- Windows-Datei: `mkdir -p build && godot --headless --path . --export-release Windows build/Brew-Another-Day.exe`

Nach einem frischen Klon einmal `godot --headless --path . --import` ausführen.

## Übergänge
Überall dieselbe Sprache, nichts springt hart an oder aus:
- Szenenwechsel: eine einzige Irisblende (`scripts/blende.gd`), 0,46 s zu und 0,46 s auf in derselben Bewegung, immer um den Kessel. Ein anderes Ziel zum Öffnen setzt `blende.auf`, im Dunkeln oder in `oeffnet`. Titelkarten blenden im Schwarzen. Keine zweite Blende im Filter oder in der Welt bauen.
- Tafeln kommen von oben (`Kulisse.fallen`) und gehen nach oben (`Kulisse.hoch`). Beim Abgang sind sie nur noch Bild (`Kulisse.tot`), darunter lässt sich sofort weiterspielen.
- Schleier, Lampenrahmen und Kopfzeilen blenden in 0,16 s (`Kulisse.sanft`, je Bild gefragt `Kulisse.blendet`).
- "Weniger Bewegung" ersetzt Fallen und Hochfahren durch Blenden.
- Ansehen: `tools/uebergaenge.sh <Ordner> [teil=kino,start,karten,pause,boss,akt,ende] [klein=1] [ruhig=1] [lang=en]` filmt jeden Wechsel und legt Bögen mit Einzelbildern daneben.

## Filmszenen im Run
- `scripts/titel.gd`: Zwischentitel (Tafel an zwei Seilen, der Kampf läuft weiter) und Bossvorstellung (`boss`). Solange `haelt` gilt, macht die Sim keine Schritte, Musik und Prüfwert bleiben davon unberührt. Beim ersten Mal in einer Sitzung ausführlich, danach kurz, Bosse aus dem Rezeptbuch immer kurz.
- Texte: `SPRUCH` und `BILD` je Welt und Wellenart, `ROLLE` je Boss (Reihenfolge wie `Ui.BOSS_PIC`), `AKT` je Welt. Neuer Boss: Posen in `tools/werkstatt/bossplakate.py` eintragen, das schreibt `stil/titel/`.
- Nach einem Boss schließt sich die Blende mit der Akt-Karte (`_naechster_akt` in `main.gd`). Im Dunkeln läuft `world.neuer_akt(n)`, dort darf die Umgebung hart umschalten.
- `scripts/schlussbild.gd`: Bühne mit dem echten Kessel aus `kessel.gd` (eigenes kleines 3D-Bild), beim Sieg mit allen Arten aus dem Topf, bei einer Niederlage mit dem, was `defeat_reason()` nennt. Ein Klick springt zur Auswertung.
- Ansehen ohne Run: `tools/szenen.sh /tmp/szenen was=boss welt=western`, was: titel, boss, akt, schluss. Dazu `lang=en`, `klein=1`.

## Getümmel lesbar halten
Alles nur im Bild, die Orte in `sim.gd` bleiben gleich.
- `TOPF` und `REST` oben in `world.gd` sind die Größe des Kessels und die von allem anderen (Truppen, Gegner, Bosse, Beschwörer, Knalle, Zeichen) gegenüber der Zeichnung. Kulisse, Wagen und Kreise am Boden bleiben, sie hängen an den Regeln. Der Deckel wächst mit dem Kessel, solange er darauf sitzt.
- `scripts/platz.gd` rückt Figuren im Gedränge auseinander (`WEIT`), Freund und Feind etwas mehr (`FRONT`), und hält den Platz vor und hinter dem Kessel frei (`TOPF_WEIT`). Hohe Hüte zählen mit. Der Kessel wird über alle gezeichnet, die dicht davor stehen, außer ein Boss ist in der Nähe. Der Versatz steht in `Show.platz`, `Show.feet` enthält ihn schon. Wer nicht rücken darf (Bosse, Nester, Pilz, Strudel, Sitzplätze im Zug), steht in `sitzt_fest`.
- Gewöhnliche Gegner sind matter als gezeichnet (`matt` in `_feindkleid`, gerechnet in `figuren.gdshader`), die roten Augen leuchten weiter. In Grau hebt `truppen` in `grau.gdshaderinc` kräftige Farben an, also deine Truppen.
- Kessel und Bosse haben einen hellen Hof (`_schein`, Farbe `HOF`), im Krimi beim Boss nur im Licht.
- Effekte (`_vorn` in `world.gd`): Der erste große Knall liegt vor den Figuren, weitere am selben Fleck dahinter, vor dem Bauch des Kessels keiner. Zeichen aus `marke()` werden dort durchsichtig. In großen Momenten (`Trick.fahrt`) gilt das nicht.

## Horde zeichnen
- `scripts/schar.gd` zeichnet alle häufigen Figuren samt Hüten gebündelt. Beim ersten Run in einer Welt kopiert es ihre Bilder auf gemeinsame Bögen, `figuren.gdshader` sucht sich über ein Verzeichnis das richtige Bild. Neue Figuren machen von allein mit, sobald sie in `held` stehen.
- `Show.f` ist deshalb ein `Statist` (`scripts/statist.gd`): kein Knoten, aber mit denselben Namen wie eine `Figur` (`play`, `frame`, `modulate`, `position`, dazu `x` und `y` als Achsen). Bosse, Mischungen und Nester stecken als echte `Figur` in `Statist.echt`. Was an einer Figur hängt, ist ein `Statist.Teil` in `teile`.
- Was sich sonst zwischen die Figuren schiebt (Kessel, Knalle, Wagen, Laternen), muss `fremde()` nennen, sonst liegt es davor oder dahinter falsch.
- Bei mehr als 96 Bildern je Sekunde rechnet eine ruhige Figur ihre Haltung nur noch `HALTUNGEN`-mal je Sekunde und gleitet dazwischen mit (`_gleiten` in `world.gd`).
- Prüfen: `tools/schar_vergleich.gd` nimmt dasselbe Bild gebündelt und mit einzelnen Figuren auf und vergleicht. Kleine Abweichungen kommen von Knallen, die genau aufeinander liegen.
- Last ohne das Ausmalen messen: `GALLIUM_NOOP=1 FPS=144 tools/messen.sh 1170 3`. `zufall=1` macht die Darstellung wiederholbar.

## Kinofilter
`stil/film.gd` und `stil/shader/film.gdshader`: Lichtschimmer, Farbsäume am Rand, Farbgebung, Korn, Kratzer, wanderndes Filmbild und das Entfärben des Spielfelds in einem Durchgang. Er liegt unter den Anzeigen, die bleiben scharf.
- Vier Stellungen (`Film.staerke`, im Spielstand `filmlook`, Startoption `film=0` bis `film=3`). Alle Werte stehen als Tabellen oben in `film.gd`, je Stellung einer.
- `voll` (volle Horde) und `klein` (kleines Fenster) nehmen Korn, Kratzer, Wackeln und Zittern zurück. Im Kino laufen Schimmer, Säume und Farbgebung nicht, dort stehen Texte unter dem Filter.
- Es schimmert nur, was heller ist als seine Umgebung. Sonst glüht der ganze Wüstenboden im Western, also nach Änderungen immer auch `welt=western` ansehen. Tusche und Gegner bleiben schwarz.
- Zitternde Umrisse: `stil/zitter.gdshaderinc` einbinden und den Bildzugriff durch `zitter_uv` schicken. Takt und Stärke sind globale Werte (`film_takt`, `film_zittern`), die `film.gd` setzt. Kulissen zittern nicht, die waren auch früher nur einmal gemalt.
- `rollenwechsel()` zeigt fünf Sekunden vor einem Boss zweimal den Punkt, mit dem Vorführer früher den Rollenwechsel ankündigten.

## Inszenierung im Trickfilm-Stil
`scripts/trick.gd` spielt alles, was albern federt: Ausholen, Schläge, Zucken, Todes-Gags, Mischungen, Auftritt und Ende der Bosse, Schlussbild. Reine Darstellung, `sim.gd` weiß nichts davon.
- Freiwillige Bewegungen je Figur: `ausholen`, `flug`, `faxen`, siehe `tools/werkstatt/figuren/LIESMICH.md`.
- Neue Figuren machen von allein mit, sobald `swing`, `hurt` und `die` für sie kommen.
- Eigener Angriffsstil: eine Zeile in `STIL` (Bilddatei → hieb, stampf, spuck, sturz, biss, knall).
- Schläge der zwölf Truppen: `scripts/angriff.gd`, je Truppe eine Zeile in `ART` (Ausholen, Schwung, Pause). Die Regeln schlagen oft schneller zu, als man schauen kann. Gezeigt wird höchstens ein Schlag je `pause`, dafür mit richtigem Ausholen und immer auf einem echten Treffer. Mit der Stufe wachsen Schwung und Nachbilder, ab Stufe 3 (`WILD`) gelten die übertriebenen Bilder `ausholen-wild` und `angriff-wild`. Die Fläche am Boden füllt sich im selben Maß und blitzt mit dem Wischbild.
- Schlusspointen: Ab Stufe 2 endet jede Schlagfolge mit einem großen Gag der Truppe (Bilder `ausholen-pointe`, `angriff-pointe`), nach 3, 2 und zuletzt nach jedem Schlag (`FOLGE`). Dafür wächst die Figur um `POINTE_GROSS` und tritt vor die anderen, und bis zu sechs Gegner werden kurz platt (`_platt`). Höchstens eine neue je `POINTE_RUHE` Sekunden, keine im kleinen Fenster und im Zeitraffer. Dazwischen kommt jeder zweite Schlag aus der Gegenrichtung. Alles nur Darstellung. Ansehen: `tools/angriffe.sh /tmp/a.mp4 arten=0,3 stufen=2,4 nah=0.55`.
- Angriffe ansehen: `tools/angriffe.sh /tmp/a.mp4 arten=0,3,1,2 stufen=1,4` (leere Bühne, Nummern wie `SKELETT, SCHLEIM, ...` in `sim.gd`, Ordner statt mp4 mit `bilder=80,84,88` gibt Einzelbilder).
- Auftritt und Abgang der Bosse: `BOSS_KOMMT` und `BOSS_GEHT`.
- Reaktionen der Gegner: `scripts/reaktion.gd`. Die Art eines Treffers (Hieb, Wucht, Knall, Feuer, Strom, Schleim, Gift, Spuk, Schnabel, Tanz, Griff) folgt aus der Schadensquelle (`VON`) und den Zuständen des Gegners. Je Art gibt es eine Reaktion für Lebende (`_flucht`, `haltung`) und Abgänge für Tote (`TOD`, `spiel`). Trifft ein Skill anders als seine Quelle, vorher `reaktion.als(id, Reaktion.STROM)` rufen. Zuschlagen geht vor, höchstens `MAX_SPIEL` spielen zugleich, die übrigen und die Großen zucken nur kurz (`ZUCKEN` in `trick.gd`). Wer im Bild wegläuft, bleibt in den Regeln stehen.
- Reaktionen ansehen: `tools/reaktionen.sh /tmp/r.mp4 arten=0,1,2,3,4,5` (leere Bühne, vorn getroffen, hinten umgefallen, Ordner statt mp4 gibt Bilder, dazu `welt=` und `figur=`), mitten im Kampf `art=4` hinter `tools/aufbau.sh` (Nummern wie im `enum`). Zeichen zeichnet `tools/werkstatt/reaktion.py`.
- Freiwillige Bewegungen einer Figur: `ausholen` (kurze Schleife vor dem Schlag, dann beginnt `angriff` bei Bild 0 mit dem Wischbild, und `trick.gd` federt nur noch leicht mit), `ko` (Haltung für die Todes-Gags), `witz` (eigener Abgang, Anteil `WITZ`). Ohne sie läuft alles wie vorher.
- Alle normalen Gegner und die Auferstandenen zeichnet `tools/werkstatt/gegner.py` (braucht `toon.py`). `python3 gegner.py bogen probe.png gegner-tintenfass` zeigt alle Posen auf einem Bogen, `python3 gegner.py ../../stil tintenfass` packt sie ins Spiel, danach `--import`. Der dünne helle Rand außen trennt Gegner im Haufen.
- Hüte: Ab Stufe 2 trägt jede Truppe etwas auf dem Kopf, mit jeder Stufe größer, auf Stufe 4 steht sie auf einem Strahlenkranz. `scripts/rang.gd` hängt die Bilder als Kinder an die Figur, sie machen also jede Bewegung mit. Erreicht eine Art Stufe 4, gibt es einmal den großen Auftritt (`_grosser_auftritt`). Mischungen tragen nichts, sie haben ihren Goldring.
- Hüte zeichnen: `tools/werkstatt/figuren/rang.py`, je Truppe und Stufe eine Funktion (`skelett_2`). `python3 rang.py probe /tmp/a.png` zeigt alle an ihren Trägern, `python3 rang.py packen <voller Pfad>/stil/` legt `stil/rang` neu an, danach `--import`. Wo der Kopf in jedem Bild sitzt, sagt `c.anker(x, y)` in `truppen.py`. Wer eine Truppe neu zeichnet oder eine neue anlegt, setzt den Anker mit und packt `rang.py` neu.
- Bosse spielt `scripts/bosse.gd`: Es wählt je Boss die passende Bewegung (`auftritt`, `laufen`, `warten`, `ausholen`, `angriff`, `getroffen`, `spott`, `wut`, `ko` und Eigenes wie `duell`, `greift`, `satt`), jede in drei Fassungen je nach Leben (`laufen`, `laufen-2`, `laufen-3`). Gezeichnet wird alles mit `tools/werkstatt/bosse.py` (Werkzeug `bosszeug.py`, Aufruf steht oben in der Datei), `breit` und `hoch` in `stil/uebersicht.json` nennen die Größe der Figur ohne Wischbilder. Die Blätter sind groß, deshalb lädt `vorladen()` sie in der Welle davor. Das Rezeptbuch nimmt die kleinen Bilder `stil/kino/boss-…`.
- Mimik des Kessels: `kettle.freu(sek)`, `schreck(sek)`, `weh(sek)`, dazu `last` (Deckel drauf) und `aus` (verloren). `leben` steuert Risse, Beulen, Lecks und Pflaster (`BLESSUREN` in `scripts/kessel.gd`). Der Gang bleibt davon unberührt.
- Zeichen wie Sterne, Staub und Kleckse laufen über `marke()` und `klecks()`, zusammen zwei Zeichenaufrufe.
- Große Momente: `halt(wo, sek, r)` lässt Figuren kurz stillstehen, `stoss(richtung, kraft)` stößt die Kamera an, `fahrt(wo, nah, sek)` fährt heran und zurück, `einschlag(wo, groesse)` zeichnet das Einschlagbild. Alles nur im Bild: Regeln, Kessel und Musik laufen weiter, Figuren holen danach weich auf. Die Funktionen bremsen sich selbst, im Zeitraffer passiert nichts davon. `shake` wirkt im Quadrat, unter 0.2 ist es kaum zu sehen.
- Effekte und Zeichen zeichnet `tools/werkstatt/effekte.py` (braucht `skia-python`, `numpy`, `pillow` und `libegl1`), `python3 tools/werkstatt/effekte.py /tmp/vorschau` legt Vorschaubilder dazu. Danach `godot --headless --path . --import`. Neue Zeichen: Zeile in `ZEICHEN`, gleiche Reihenfolge im `enum` von `trick.gd` und `FORMEN` in `trick.gdshader`.
- Takt: Alle Figuren wippen und laufen nach der Uhr des Kessels (`takt()`, geht ohne Musik weiter), ab 200 Schlägen je Minute wippen sie nur auf jeden zweiten. Schläge, Nahkampftreffer, Tode und ihr Geräusch erscheinen erst zum nächsten Punkt im Takt (`rest()`, höchstens eine Viertelsekunde). Explosionen und Geschosse warten nie, im Zeitraffer wartet niemand.
- Lesbarkeit: höchstens `MAX_GAGS` auffällige Tode zugleich, im kleinen Fenster `MAX_GAGS_KLEIN`. Diener lösen keine Sterne aus.

## Aufbau sichtbar im Kampf
`scripts/wuerze.gd` zeigt, was der Spieler gebaut hat: jeder Geschmack hat eine eigene Form (Scharf Flammenteufel, Knallig Zackensterne und Konfetti, Spukig Gespenster und Krallen, Schleimig Pfützen und Fäden, Herzhaft Topfdeckel und Brotwürfel, Spritzig Zitronen und Saftbögen), die mit den drei Stufen wächst. Dazu alle zwölf Gewürze und acht Meisterkarten. Reine Darstellung, `sim.gd` weiß nichts davon.
- Was dauert, liegt auf dem Boden (`BODEN`) oder hinter den Figuren (`HINTEN`) und verdeckt niemanden. Nur was kurz aufblitzt, liegt `VORN`. Treffer ersetzen den üblichen Stern und teilen sich sein Budget (`Trick.frei`), Knalle und Sprünge haben eigene (`knall_frei`, `kleb_frei`).
- Alles liegt auf einer Bildtafel und braucht zusammen drei Zeichenaufrufe. Gezeichnet mit `tools/werkstatt/geschmack.py [Vorschauordner]` (braucht dasselbe wie `effekte.py`), danach `--import`. Neues Zeichen: Funktion schreiben, hinten an `ZEILEN` hängen, gleicher Platz im `enum` von `wuerze.gd`.
- Zusammenspiele: `scripts/gespann.gd` erbt von `wuerze.gd` und gibt jedem der zwölf Paare einen eigenen gemeinsamen Moment, ausgelöst von `duo_trifft` und den Würfen, dazu ein paar Zeichen, die bleiben, solange das Paar wirkt. Jedes Paar höchstens etwa einmal je Sekunde, höchstens neun Momente zugleich. Bildtafel `gespann.png` aus `tools/werkstatt/gespann.py`, weitere drei Zeichenaufrufe. Neues Paar: Bild an `ZEILEN` hängen, gleicher Platz im `enum`, Fall in `_trifft`.
- Einen Aufbau ansehen: `tools/aufbau.sh /tmp/scharf 860 90,150,210 truppen=2:3,7:3,9:3,10:3 wave=9 nah=0.6 hat=g0,m4` macht in gut zehn Sekunden Bilder aus dem laufenden Kampf.

## Rangfolge und Wucht
`scripts/wucht.gd` sorgt dafür, dass der eigene Aufbau auffällt und Alltägliches zurücktritt. Reine Darstellung, `sim.gd` weiß nichts davon.
- Jeder Treffer gehört zu einem `grund`: Geschmack, Skill, Truppe mit Knall oder `KEINER` (Diener des Kessels, gewöhnlicher Hieb). Nur wer einen Grund hat, lässt Gegner aufblitzen, stößt sie zurück und färbt sie beim Umfallen in seiner Farbe (`_platzt` in `world.gd`). Neue Schadensquelle: in `_grund` prüfen, ob sie richtig zugeordnet wird.
- Fallen mehrere dicht hintereinander am selben Fleck, ist das eine Kette. Zählschilder und gezeichnete Geräuschwörter gab es, die Person wollte beides nicht.
- Ab der Latte entlädt sich die Kette: Scheinwerfer (`Film.scheinwerfer`, darin ist auch im Grauen alles bunt), Druckwelle, Einschlagbild. Die Latte steigt mit jeder Entladung und sinkt langsam, dazwischen liegen mindestens `RUHE` Sekunden. Neue große Momente bitte ebenso bremsen, nie mehr Effekte auf alles.
- Treffer auf den Kessel sammelt `topf()` und zeigt sie aus der Richtung des Schlags: Er taumelt (`Kessel.hieb`), leuchtet auf, die Suppe schwappt über. Auch hier gibt es eine Latte, im Gedränge ist nur jeder große Schlag groß. Bosse gehen vor.
- Im kleinen Fenster und im Zeitraffer gibt es keine Entladungen, mit "Bild wackelt: Weniger" keinen Scheinwerfer.

## Skills der Truppen
Jede der zwölf Truppen hat einen Skill, der von selbst auslöst, siehe `scripts/skill.gd` (Namen, Texte, Zahlen, Wirkung). `sim.gd` ruft ihn nur aus der Funktion der Truppe auf. Ab Stufe 3 (`GROSS`) kann er spürbar mehr, auf Stufe 4 rastet die Truppe zusätzlich aus wie bisher. Mischungen haben keinen.
- `Unit.skill` zählt je Figur, ab `VOLL` ist der Skill bereit und wartet, bis er wirklich jemanden trifft. Verspätete Treffer (`Hit.skill`) suchen sich ein neues Ziel, falls das alte schon weg ist.
- Gemessen wird in `skill_dmg` und `skill_mal`, beides druckt `tools/bau.sh`. `set=SKILL/AN:0` schaltet alle Skills ab, `set=SKILL/KOPF_MAL:2` ändert einen Wert.
- Gezeichnet werden sie in `scripts/skillbild.gd` aus dem Ereignis `skill` (`k` Art, `gross`). Bilder: `tools/werkstatt/skills.py [Vorschauordner]`, danach `--import`. Beim ersten Mal im Run steht der Name über der Truppe.
- Ansehen: `tools/aufbau.sh /tmp/x 600 60,90,120 truppen=2:3,4:3 wave=9 nah=0.6`.

## Der neue Kampf
Seit 0.30 der Kampf im normalen Spiel, in allen drei Welten (`Meta.new_sim`). `scripts/dammbruch.gd` erbt von `Sim`, `scripts/dammbruch_welt.gd` von `World`, die Ausraster stehen in `scripts/rausch.gd` (Regeln) und `scripts/rauschbild.gd` (Bilder).
- Der Versuch ohne Ausrüstung (`nackt`): Start mit `dammbruch=1`, im Export über das Merkmal `dammbruch` (Vorlage "Versuch Dammbruch"). Eigener Spielstand unter `user://versuch`, der echte wird nur für die Einstellungen gelesen.
- Drei Akte zu sieben Stürmen, der sechste ist die Mauer, der siebte der Boss. Zahlen in `STURM`, Bossleben in `BOSS_LEBEN`. Andere Welten überschreiben `sturm()`, `sturm_zahl()`, `mauern()`, `bosse()`, `_reihe()`, `_boss_kommt()` und `boss_kinds()`.
- Kipppunkt: Erreicht eine Truppe Stufe 4 (`raging(k)`), bricht der Damm und ihr Ausraster läuft (`Rausch.takt`). Karten, die zu ihr passen, zählen in `ausbau[k]`. `wucht(k)` gegen `haerte` entscheidet, ob ein Treffer reicht. Beides hat keinen Deckel. Unter `STANDFEST` prallt der Treffer ab. `umhauen()` ist der eine Treffer, den alle Ausraster benutzen.
- Zwei ausgerastete Truppen lösen sich gegenseitig aus (`Rausch.funke`, Häufigkeit `FUNKE`).
- `scripts/flaechen.gd` zeigt am Boden, wo ein Angriff trifft. Höchstens 9 zugleich, Rot bleibt den Bossen.
- Zwischenbosse: je Akt zwei, im dritten und fünften Sturm (`Zwischenboss.nummer`), auch wenn der Run endlos weitergeht. Regeln und Werte in `scripts/zwischenboss.gd`, Bilder in `scripts/zwischenbild.gd`, das Schild in `scripts/zwischenschild.gd`. Wer besiegt ist, lässt eine Kiste da (mindestens selten) und flickt den Kessel um 15 %. Der Sturm endet mit ihm. Nach `GEDULD` Spielsekunden steigt der Schaden beider Seiten, so endet jeder Kampf. Welten ohne sie geben bei `zwischenbosse()` eine leere Liste zurück.
- Zwischenboss ansehen: `dammbruch=1 zb=<1..6> wave=3|5|10|12|17|19`. Ohne sie messen: `zb=0` bei `tools/dammbruch.gd`. Zeichnen: `PYTHONPATH=tools/werkstatt:tools/werkstatt/figuren python3 tools/werkstatt/zwischenbosse.py packen stil [Name]`, dazu braucht es scipy und imagequant.
- Messen: `godot --headless --path . -s tools/dammbruch.gd -- runs=12 art=alle [style=nimm|fast|blind|nichts] [verlauf=1]`. `art=alle` legt sich bei Seed n auf Truppe n fest. Mehrere zugleich: `tools/dammbruch.sh`.
- `scripts/zutaten.gd`: alles, was Kessel, Karten, Fundstücke, Relikte, Mischungen und Vorstellungen am neuen Kampf ändern, Stellwerte oben. Neue Boni müssen dort in `wucht()` ankommen, denn nach dem Kipppunkt zählt Schaden kaum noch. Gegner je Sturm kommen aus `zeile()` (mit Endlosrunde, Vorstellung, Relikten), Bosse aus `boss_mal()`.
- Jeder Kessel belohnt etwas anderes: Alt = ein Geschmack, Druck = Knaller, Suppe = wenige Arten, Fondue = viele Arten. Messen: `tools/dammbruch.sh "runs=2 ausr=frei endlos=1 topf=0 style=geschmack art=3" …` mit den Stilen `geschmack`, `knall`, `wenige`, `viele`. Zeile KESSEL: So viel stärker macht der Kessel die Ausgerasteten. Zeile WEIT: So weit kam der Run. `ausr=start|frei|voll` stellt die Ausrüstung ein, `set=Zutaten/NAME:Wert` einen Stellwert.
- Kein Patt: Wer eine Mauer `HALTEN` Mal ohne Ausraster übersteht, ist durch. Dauert ein Schub länger als `GEDULD`, werden die Gegner immer wütender (`zorn()`).
- Länge und Skalieren im ganzen Spiel (nicht im Versuch): `AKT_SCHUEBE` gibt gewöhnlichen Stürmen mehr Schübe, jeder größer (`SCHUB_MEHR`), lange Stürme bringen mittendrin eine Karte. Bei Ausbau `RAENGE` dreht eine ausgerastete Truppe noch zweimal auf (`_aufdrehen`, Stand in `rang`). Neue Arten und Truppen mit gleichem Geschmack stecken Ausgerastete an (`VERWANDT`, `NEULING`), damit breite Builds mithalten.
- Schwierigkeit im ganzen Spiel, je Akt ein Wert, alles oben in `zutaten.gd`: `DRAENGLER` (dieser Anteil der Horde lässt sich nicht aufhalten oder betäuben und will nur zum Kessel) ist der wirksamste Hebel, danach `AKT_WEH`, `AKT_LEBEN`, `AKT_HAERTE`, `AKT_BOSS`. Leben allein ändert fast nichts, solange Truppen die Horde festhalten. In gewöhnlichen Stürmen und bei Zwischenbossen geht es knapp aus, entschieden wird an Mauern und Bossen (`_hurt_kettle`).
- Ganze Runs messen: Projekt importieren, dann `tools/feld.py 24 "ausr=start" "ausr=voll style=nimm art=alle" "ausr=start welt=krimi"` (vier Kerne, etwa 12 Runs je Minute). `nebenbei` ist der Maßstab, `nimm` spielt gezielt auf eine Truppe. Einzelner Wert zum Probieren: `set=Zutaten/DRAENGLER.1:0.4`.
- Speichern: Geänderte Kampfregeln brauchen eine neue `config/version`. `tools/fortsetzen.gd -- runs=2 welt=krimi` prüft, ob ein nachgespielter Run gleich endet, `tools/aufgaben.gd`, ob jede Aufgabe zu schaffen ist.
- Ansehen: `dammbruch=1 rausch=4,9 wave=10` startet mit fertigen Ausrastern, `art=4` legt den Automaten auf eine Truppe fest.
- Wucht und Mauer als Zahl: `scripts/kraftprobe.gd` rechnet `wucht(k)` und `haerte` mal zehn, dieselben Zahlen stehen im Balken der Truppenleiste (`Messer`), auf den Karten, in der Vorschau und auf der Tafel der Mauer. Die Ansage („reicht“, „wird knapp“, „wird sehr schwer“) ist eine Einschätzung, kein Ergebnis.
- Der große Moment beim Ausrasten und Aufdrehen: Der Kampf hält nie an, es gibt kein Schild, kein Vollbild, keine Kamerafahrt (Person, 25.12.2026). Nach der Karte spannt sich die Truppe an und hält den Schlag zurück (`_spannen`), bis die Horde dicht am Kessel steht, höchstens `LADE_LANG` Spielsekunden, bei wenig Leben sofort. Dann fegt der Knall von jeder Figur dieser Art los (`_zuenden`, Ereignis `dammbruch`). Danach wartet die Kartenwahl kurz (`karte_wartet`), damit man die Reihen fliegen sieht. Solange ein `Zwischenschild` hängt, warten die übrigen Meldungen (`Zwischenschild.haengt()`).

### Krimi mit dem neuen Kampf
`scripts/finster.gd` erbt von `Dammbruch`, `scripts/finster_welt.gd` zeichnet. Start: `dammbruch=1 welt=krimi`.
- Die eigene Regel: Im Dunkeln kommt keiner zu Fall. Deine Leute treffen nur, was im Licht steht, und wer im Dunkeln landet, steht wieder auf (`_aus`, höchstens `STEHAUF` Mal). Wer brennt oder frisch geblendet ist, bleibt auch dort liegen.
- Licht (`_glow_lights`): Kessel, Laternen, leuchtende Truppen (`LEUCHTET`), Fackelläufer und jeder Knall (`aufleuchten`, gerufen aus `rausch.gd`). Die Kreise am Boden sind genau die Regel, Zierlicht nie rund malen.
- `wucht(k)`: Wer sein Licht nicht selbst mitbringt (`HELL_VON_SELBST`), schlägt im Halbdunkel schwächer, die Karte "Mehr Licht" (`h0`) gleicht das aus.
- Die Mauer ist ein Stromausfall (`_strom`), der Kipppunkt macht die Straße für `TAGHELL` Sekunden hell.
- Stürme in `NACHT`, Härte ab dem zweiten Akt mal `HAERTER`, Bossleben in `BOSS_NACHT`. Bosse: Obermotte (frisst Licht, bis sie abstürzt), Kommissar (sucht die häufigste Truppe), Schattenmann (nur im Licht zu treffen).
- In `_our_turn` steht in `enemies` nur, was hell ist, die volle Liste heißt `alle`. Wer dort Gegner erzeugt, muss über `_spawn` gehen, sonst verschwinden sie.
- Messen: `tools/zug.sh 3 welten=krimi,western [arten=2,7] [licht=0..6] [werte=HAERTER:1.2]`. Bei `werte` geht jede `static var` aus `finster.gd`.
- Bosse zeichnen: `python3 tools/werkstatt/bosse.py packen stil boss-krimi-obermotte boss-krimi-kommissar`.
### Rollen der Truppen und die Regie (Ruhm)
- Jede Truppe hat neben dem Original zwei Rollen, je mit anderen Werten, Körpern und eigenem Ausraster. `scripts/variante.gd`: Texte, Preise (`PREIS`), Ausgleich (`stark`) und Regeln, `scripts/variantenbild.gd`: Bilder (`tools/werkstatt/varianten.py`).
- Eine Rolle ist nicht stärker, sondern anders. Je Truppe gibt es so für jeden der drei Werte eine Fassung.
- Kauf und Wahl: Kino, Tafel Relikte, Reiter Truppen (`_rollen_page`). Im Spielstand `varianten` (Truppe, gelernte Stufe, Wahl), in der Ausrüstung `varianten` als Liste mit 0, 1 oder 2 je Truppe. Gelerntes bleibt, Relikte lassen sich weiter zurückgeben.
- Regie, der vierte Relikt-Ast ab `Meta.REGIE`: fünf teure Relikte (`COST_REGIE`), jedes ändert eine Regel. Wirkung in `scripts/regie.gd`, nur im neuen Kampf.
- Messen: `tools/varianten.sh 1` (`FASSUNG=2 ART=4 RUNS=4`), Regie mit `tools/dammbruch.gd -- relikte=15,16,17,18,19`. Ansehen: `tools/variantenbilder.sh /tmp/bilder was=0:1,3:2`, Startoption `varianten=0,2,1,…`, Kino mit `tools/kinobilder.sh /tmp/bilder was=rollen,rollenkauf,regie,regiekauf stand=voll ruhm=3000`.
- Rollen gegen Originale messen: `python3 tools/rollen.py 6 stufe=3`. Nur die gemessene Truppe spielt ihre Rolle, gleiche Seeds, Endlosrunde bis Sturm 35. In Stufe 3 trennt es besser, weil sonst fast alle am Ende ankommen. `arten=4,7 rollen=2 aus=/tmp/x.json` misst einzelne.
- Stand 25.12.2026, gezielt gespielt, alles frei, Stufe 3, je 72 Runs: Originale kommen im Mittel bis Sturm 27,6, erste Rollen 28,4, zweite 28,8. Über Akt 3 hinaus kommen 47, 52 und 55. Einzelne Rollen liegen zwischen 22 und 34, die Originale zwischen 18 (Feuerteufel) und 36 (Rollmops). Bei sechs Runs je Rolle sind Unterschiede bis etwa sechs Stürme Zufall. Maß ist der Schnitt aller Truppen, weil die Originale selbst weit auseinanderliegen.
- Angleichen: zuerst `stark`. Wirkt das nicht, die Pause zwischen den Ausrastern (`r_cd`), so bei Diebesbande, Feuerspucker und Tintenwerfer.

### Western mit dem neuen Kampf
`scripts/volldampf.gd` erbt von `Dammbruch`, `scripts/volldampf_welt.gd` von `DammbruchWelt`. Start: `dammbruch=1 welt=western`. `scripts/western.gd` und `scripts/krimi.gd` laufen nicht mehr, liefern aber noch Namen und Werte.
- Oben und nebenher: Arten in `OBEN` stehen auf dem Wagen und brauchen einen Platz (`SEATS`), Schläger kommen nicht an sie heran. Alle anderen laufen neben dem Zug, `FLIEGT` fliegt. Auf der ersten Karte steht, wo eine Art kämpft (`Sim.wo`).
- Wer oben steht, schießt zusätzlich zu seiner Kunst auf alles, was sie nicht erreicht (`_dachschuss`, `SCHUSS…`): erst Fässer, dann Boss, dann Revolver. Ohne das kommen Pilz, Hase und Krake an keinen Boss heran.
- Was die Welt anders gewichtet: `WIND` (Wucht je Art, unter 1 holt der Ausraster auch langsamer Luft) und `ZUENDER` (Schaden an Pulverfässern je Art).
- Alles kreist: `_kreist` führt Reiter und Revolver im Ring um den ganzen Zug (`bahn`, `RING_…`). Jeder hat seinen Platz im Ring (`zw`) und seinen Abstand (`zt`), der langsam schrumpft. Je enger, desto größer die Not (`_eng`). Niemand schlägt zu, alle schießen.
- Bomben (`_bombe`, `_knall`): Kakteen und Fässer zünden, wenn sie nah genug sind (`LUNTE`), und reißen auch ihre Nachbarn um.
- Bosse sind Banden (`_bande`, `BANDE`): Kopien sind Schützen mit `look = KOPIE`, gelten als `riese` und teilen sich `boss.hp`. Treffer auf eine Kopie gehen zu `BANDE_WEH` und bei Ausrastern zu `BANDE_WUCHT` davon ab, `_ausduennen` lässt passend zum Leben Kopien fallen. Beim Gegenzug ist `kette` der Platz zwischen Ring und Zug, bei 0 kracht es.
- Stürme stehen in `UEBERFALL` (Reiter, Revolver, Kakteen, Fässer, Leben, Schübe, Härte), Bosse in `BOSS_ZUG`.
- Der Zug fährt wirklich: `kp` bewegt sich, `_eng` macht ihn langsamer. Was mitfahren soll, muss `kp - kp_prev` dazurechnen, sonst bleibt es zurück. Das ist die häufigste Falle bei neuen Ausrastern.
- Während eine Truppe oder ein Gegner dran ist, zeigt `kp` auf seinen Teil des Zuges (`bent`), der Kessel steht dann in `engine`.
- Messen: `tools/zug.sh 8` vergleicht alle zwölf Arten in beiden Welten (`welten=western arten=6,9 stil=blind`). `zug=REITER_SCHUSS:0.2` probiert andere Werte aus `volldampf.gd`. `verlauf=2` zeigt mit `ROH=1` das Leben am Anfang jedes Sturms und wer den Schaden gemacht hat, `verlauf=1` alle zehn Sekunden.

## Versuch: der einfache Kern (nicht entschieden)

Ein eigener, kurzer Kampf ohne Gewürze, Geschmäcker, Rollen und Zusammenspiele. Er startet mit `godot --path . res://kern.tscn`
oder in der Ausgabe "Versuch Kern" (Merkmal `kern`) und liest vom Spielstand nur Ton und Filmlook, schreibt aber nichts.

- Regel: Räumer (Skelett, Irrlicht, Rollmops) hauen je Schlag so viele Kleine um, wie ihre Zahl sagt. Brecher (Golem, Krähen, Krake)
  nehmen einem Großen so viel Leben. Kleine haben 1 Leben. Umgehauene bringen Karten, ab Stufe 5 rastet eine Truppe aus.
- Zehn Abschnitte: drei Stürme, Mauer, Boss, zweimal. Alle Werte stehen oben in `scripts/kern.gd`.
- `scripts/kern_welt.gd`, `kern_bild.gd`: Bild, mit billiger Haltung für Hunderte Kleine. `kern_hud.gd`: Anzeige. `kern_main.gd`: Schleife.
- Messen: `godot --headless --path . -s tools/kern.gd -- runs=24 wie=klug` (auch `blind`, `raeumer`, `brecher`, `verlauf=1`).
  Stand mit 24 Runs: klug 13, blind 0. Nur Räumer scheitern alle am ersten Boss, nur Brecher alle im dritten Sturm.
- Ansehen: `auto=klug seed=2 sturm=7 stufen=0:7,3:6` hinter `--`.

## Versuch: Verschmelzen im Kessel (nicht entschieden)

Baut auf dem einfachen Kern auf und startet mit `godot --path . res://schmelze.tscn` oder in der Ausgabe "Versuch Schmelze" (Merkmal `schmelze`).

- 1er: acht einzelne Truppen, schwach. 2er: zwei passende verschmelzen zu einer von sieben Mischungen. 3er: zwei verschiedene 2er
  werden ein Superstar, einer reitet auf dem anderen (21 Kombis). Er haut erst auf die eine Art zu, dann am selben Ort auf die andere.
- Höchstens vier Figuren sind dabei. Was kocht, fehlt solange auf dem Feld, und es kocht immer nur ein Gericht.
- `scripts/schmelze.gd`: Regeln und alle Werte (oben, der Plan der Stürme in `_init`). `schmelze_welt.gd`: Kochen und Reiter.
  `schmelze_bild.gd`: die sieben Arten zuzuhauen. `schmelze_hud.gd`: Bande links, Karten.
- Messen: `godot --headless --path . -s tools/kern.gd -- schmelze=1 runs=24 wie=klug` (auch `blind`, `futter`, `zweier`, `verlauf=1`).
  Stand mit 24 Runs: klug 15, blind 9. Wer nie verschmilzt, scheitert im dritten Sturm, wer nie einen Superstar macht, im sechsten oder siebten.
- Ansehen: `auto=klug seed=5 sturm=9 band=12-14*160,15*50` hinter `--` (Art, Reiter und Zahl).

## Versuch: Zwei Töpfe (nicht entschieden)

Idee der Person: Leute hüpfen laufend aus dem Topf, haben Leben, sterben endgültig, und der Topf beschwört weiter nach.
Startet mit `godot --path . res://topfkrieg.tscn` oder in der Ausgabe "Versuch Topfkrieg" (Merkmal `topfkrieg`).

- Dein Topf links, ein roter rechts, dazwischen eine Front. Bunt ist alles diesseits der Front. Zehn rote Töpfe je Run, der fünfte und zehnte mit Boss.
- Der Topf hat sechs Plätze. Jede Zutat kocht für sich und spuckt alle paar Sekunden ihre Portion aus. Karten ändern nur den Topf:
  neue Zutat, größere Portion, Kunststück je Zutat (oft beim Sterben) oder etwas für den ganzen Topf.
- Fällt einem Topf ein Herz, kocht er über: Alle davor fliegen zurück, und er spuckt alles auf einmal. Deine fünf Herzen gelten für den ganzen Run.
- Karten gibt es für jeden geplatzten Topf und für Umgehauene, damit auch jemand Hilfe bekommt, der feststeckt.
- `scripts/topfkrieg.gd`: Regeln und alle Werte (oben). `topfkrieg_welt.gd`: Bild, `topfkrieg_bild.gd`: Geschosse und Ringe, `topfkrieg_hud.gd`: Anzeige und Karten.
- Falle: Truppen und Gegner zählen ihre Arten beide ab 0 (Golem ist 3, ein Boss auch). Immer über `chef()` und `fremd()` fragen.
- Fünf Gerichte (`GERICHT`): Jede Zutat gehört zu genau einem, jede Karte dafür zählt einen Punkt. Bei 3, 7 und 11 kippt das Gericht in die nächste Form,
  bis zu Knochenarmee, Feuerwand, Dauergewitter, Mopswalze oder Geisterheer. Was eine Form tut, steht in `_gerichte`, `_stirbt` und `_todesfolgen`,
  gezeichnet wird sie in `topfkrieg_bild.gd`. Eine der drei Karten führt immer das stärkste Gericht weiter.
- Spannungsbogen je Topf (Sekunden, verlorene Herzen, wie weit die Front zurückkommt, wo Runs enden): `python3 tools/bogen.py 3 g0,g1,g2,g3,g4,blind,breit`.
  Ziel: ein Gericht verfolgen gewinnt etwa zwei von drei Runs, wahllos höchstens einen von drei, und verloren wird spät.
- Geräusche: `scripts/topfkrieg_ton.gd`, gerechnet mit `tools/werkstatt/ton/topfkrieg.py`, frei von fremden Quellen.
- Die fünf Gerichte einzeln messen: `wie=g0` bis `wie=g4`, dazu `wie=breit` (von allem etwas, soll verlieren).
- Messen: `godot --headless --path . -s tools/kern.gd -- topfkrieg=1 runs=8 wie=klug` (auch `blind`, `neu`, `satt`, `topf`), Werte ohne Codeänderung: `setz=MENGE:1.4,ZAEHER:0.5`, Listen mit Schrägstrich: `setz=MUMM:2/0.5/1/1/1`.
- Ansehen: `auto=klug seed=6 etappe=6 topf=0*2,8*2,4 kunst=0` hinter `--` (Art und Stufe).
