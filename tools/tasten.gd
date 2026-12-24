extends SceneTree
## Prüft Pause, Einstellungen und Tastatur im echten Spiel, ohne Grafik, in wenigen Sekunden:
## godot --headless --path . --script tools/tasten.gd -- save=user://tastentest lang=de

const ORT := "user://tastentest/"
var m: Node
var fehler := 0

func _initialize() -> void:
	_run()

func ist(gut: bool, was: String) -> void:
	print("ok      " if gut else "FEHLER  ", was)
	fehler += 0 if gut else 1

func warte(sek := 0.0) -> void:
	var bis := Time.get_ticks_msec() + int(sek * 1000.0)
	for i in 3:
		await process_frame
	while Time.get_ticks_msec() < bis:
		await process_frame

func tippe(k: Key, mal := 1) -> void:
	for i in mal:
		for unten: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.pressed = unten
			Input.parse_input_event(e)
			await warte()

func maus(auf: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = auf
	e.global_position = auf
	e.relative = Vector2(20, 0)
	Input.parse_input_event(e)
	await warte()

func stand() -> Dictionary:
	return Save.read_json(ORT + "spielstand.json")

func text() -> String:
	var w: Variant = m.tasten.wahl
	return w.text if is_instance_valid(w) and w is Button else ""

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ORT))
	for f in ["spielstand.json.alt", "spielstand.json.neu", "lauf.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ORT + f))
	# Spielstand von früher: ohne die neuen Felder, mit eigenen Werten
	Save.write(ORT + "spielstand.json", {"version": 1, "ruhm": 777, "musik": 35, "geraeusche": 15, "ton": false, "filmlook": 1, "sprache": "de", "zahlen": {"runs": 9}, "klein": {"groesse": 2, "schirm": -1, "x": 0.5, "y": 0.0}})
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await warte(0.3)
	ist(m.einstellung("musik") == 35 and m.einstellung("geraeusche") == 15 and not m.einstellung("ton") and m.einstellung("filmlook") == 1 and m.einstellung("klein") == 2, "alte Einstellungen gelten weiter")
	ist(int(m.save.data.ruhm) == 777 and m.save.data.klein.x == 0.5, "übriger Spielstand unberührt")

	# Mausklick, der wie bei einem Menschen über mehrere Bilder geht. Fast alle Knöpfe lösen erst beim Loslassen aus.
	var knopf := Button.new()
	knopf.size = Vector2(60, 60)
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	layer.add_child(knopf)
	var gedrueckt := [0]
	knopf.pressed.connect(func() -> void: gedrueckt[0] += 1)
	var hin := InputEventMouseMotion.new()
	hin.position = Vector2(30, 30)
	root.push_input(hin, true) # ohne Grafik ist das Fenster winzig, deshalb gleich in Bildpunkten des Spiels
	await warte()
	for unten: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = unten
		e.position = hin.position
		root.push_input(e, true)
		await warte(0.12)
	ist(gedrueckt[0] == 1, "langsamer Mausklick löst aus")
	ist(root.gui_get_focus_owner() == null, "danach ist nichts ausgewählt")
	layer.queue_free()
	await maus(Vector2(640, 400))

	# Kino
	await tippe(KEY_RIGHT)
	ist(m.tasten.wahl == m.kino.spots.start, "im Kino geht es beim Startknopf los")
	await maus(Vector2(300, 300))
	ist(not Tastatur.aktiv and not m.tasten.rahmen.visible, "die Maus blendet die Auswahl aus")
	await tippe(KEY_ESCAPE)
	ist(m.pause.seite == "einstellungen", "Esc im Kino öffnet die Einstellungen")
	await tippe(KEY_DOWN)
	ist(text() == "An", "Auswahl beginnt oben")
	await tippe(KEY_DOWN)
	await tippe(KEY_RIGHT, 3)
	ist(m.einstellung("musik") == 50, "Regler mit Pfeilen, Musik %d" % m.einstellung("musik"))
	await tippe(KEY_DOWN, 2)
	await tippe(KEY_LEFT, 6)
	ist(m.einstellung("filmklang") == 50 and m.ton.film.staerke == 50, "Regler Filmklang, %d" % m.einstellung("filmklang"))
	await tippe(KEY_DOWN)
	await tippe(KEY_RIGHT, 4)
	await tippe(KEY_ENTER)
	ist(text() == "Stark" and Film.staerke == 3, "Alter Film stark")
	await tippe(KEY_DOWN)
	await tippe(KEY_ENTER)
	ist(text() == "Weniger" and Film.ruhig, "weniger Wackeln")
	await tippe(KEY_DOWN)
	await tippe(KEY_ENTER)
	ist(text() == "Größer" and Ui.gross and m.pause.tafel.size.y < 710.0, "größere Schrift, Fenster passt ins Bild, %d" % m.pause.tafel.size.y)
	await tippe(KEY_DOWN, 3)
	await tippe(KEY_ENTER)
	ist(TranslationServer.get_locale() == "en" and m.pause.seite == "einstellungen", "Sprache gewechselt, Fenster bleibt offen")
	ist(m.tasten.wahl != null and text() == "English", "Auswahl bleibt nach dem Neuaufbau stehen")
	m.einstellen("sprache", "de")
	await tippe(KEY_ESCAPE)
	ist(not m.pause.offen(), "Esc schließt")
	var s := stand()
	ist(int(s.musik) == 50 and int(s.filmklang) == 50 and int(s.filmlook) == 3 and s.ruhig and s.schrift and s.sprache == "de" and int(s.ruhm) == 777, "gesichert")
	for tafel: String in ["aufgaben", "buch", "relikte", "kessel", "stufe", "filme"]:
		m.kino.show_panel(tafel)
		await warte()
		await tippe(KEY_DOWN)
		ist(m.tasten.wahl != null and m.kino.board.is_ancestor_of(m.tasten.wahl), "Tafel %s mit der Tastatur" % tafel)
		await tippe(KEY_ESCAPE)
		ist(m.kino.open_panel == "", "Esc schließt %s" % tafel)

	m.kino.show_panel("relikte")
	await tippe(KEY_DOWN)
	await tippe(KEY_RIGHT, 2)
	var hier: Vector2 = Tastatur.platz(m.tasten.wahl).get_center()
	m.kino.refresh()
	await warte()
	ist(m.tasten.wahl != null and Tastatur.platz(m.tasten.wahl).get_center().distance_to(hier) < 6.0, "Relikte: Auswahl bleibt nach dem Kauf stehen")
	await tippe(KEY_ESCAPE)

	# Kampf
	m.new_run(5)
	await warte(0.6)
	var karte: Control = m.hud.card_row.get_child(1)
	await tippe(KEY_2)
	ist(m.tasten.wahl == karte and m.sim.paused, "2 wählt die zweite Karte")
	await tippe(KEY_ESCAPE)
	ist(m.pause.seite == "pause" and paused, "Esc im Kampf macht Pause")
	await tippe(KEY_ESCAPE)
	ist(not paused and m.tasten.wahl == karte, "zurück zur selben Karte")
	await tippe(KEY_2)
	ist(not m.sim.paused, "noch einmal 2 nimmt sie")
	await warte(1.0)
	ist(not m.tasten.rahmen.visible, "im Kampf kein Rahmen")
	await tippe(KEY_P)
	var zeit: float = m.sim.time
	await warte(1.0)
	ist(paused and m.sim.time == zeit and zeit > 0.0, "in der Pause steht die Zeit")
	await tippe(KEY_DOWN, 5)
	ist(text() == "Run beenden", "unterster Knopf")
	await tippe(KEY_ENTER)
	ist(m.pause.seite == "frage" and text() == "Nein, weiterspielen", "Nachfrage, vorgewählt ist Nein")
	await tippe(KEY_ESCAPE)
	m.tasten.geh_zu(m.pause.erster)
	await tippe(KEY_DOWN)
	ist(text() == "Mein Run", "Mein Run steht unter Weiter")
	await tippe(KEY_ENTER)
	ist(m.pause.seite == "run" and m.pause.tafel.offen == "t0", "Mein Run beginnt bei der ersten Truppe")
	var stuecke: Dictionary = m.pause.tafel.stuecke
	for id: String in stuecke:
		m.tasten.geh_zu(stuecke[id][0])
		await warte()
		ist(m.pause.tafel.offen == id and m.pause.tafel.blatt.get_child_count() == 1, "erklärt %s" % id)
	await tippe(KEY_UP, 6)
	await tippe(KEY_DOWN, 2)
	ist(m.tasten.wahl != null and m.pause.tafel.is_ancestor_of(m.tasten.wahl), "Pfeile auf Mein Run")
	await tippe(KEY_ESCAPE)
	ist(m.pause.seite == "pause", "Esc geht zurück zur Pause")
	await tippe(KEY_ESCAPE)
	await warte(0.5)
	ist(m.sim.time > zeit and not m.sim.over and not m.tasten.rahmen.visible, "es geht weiter")
	await tippe(KEY_ESCAPE)
	await tippe(KEY_DOWN, 5)
	await tippe(KEY_ENTER)
	await tippe(KEY_DOWN)
	await tippe(KEY_ENTER)
	await warte(0.5)
	ist(m.sim.over and not paused and m.hud.result.visible, "Run beendet, Auswertung zu sehen")
	ist(int(stand().zahlen.runs) == 10, "Run gezählt")
	await tippe(KEY_RIGHT)
	ist(m.tasten.wahl != null and m.hud.result.is_ancestor_of(m.tasten.wahl), "Auswertung mit der Tastatur")
	await tippe(KEY_ESCAPE)
	ist(m.pause.seite == "pause", "Pause geht auch auf der Auswertung")
	m.einstellen("sprache", "en")
	await warte(0.2)
	m.pause_aus()
	ist(m.hud.result.visible, "Sprachwechsel auf der Auswertung")
	print("Fehler: ", fehler)
	quit(1 if fehler else 0)
