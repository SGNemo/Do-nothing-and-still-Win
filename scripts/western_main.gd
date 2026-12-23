extends "res://scripts/main.gd"
## Testfassung von Welt 2, eigener Start über western.tscn. Kein Kino, eigener Speicherordner, zählt nirgends mit.

class Probe extends Save: # merkt sich nur Ton, Film, Sprache und Fenster
	func open_run() -> Dictionary:
		return {}

	func store_run(_run: Dictionary) -> void:
		pass

	func fulfilled(_sim: Sim) -> Array:
		return []

	func load_out() -> Dictionary:
		return {}

	func finish(sim: Sim, _run_id := "") -> Dictionary:
		return {"parts": sim.glory_parts(sim.stopped), "ruhm": sim.glory(sim.stopped), "tasks": [], "book": [],
			"text": "Das war ein Test der zweiten Welt. Ruhm und Aufgaben zählen hier nicht, dein Spielstand bleibt, wie er ist."}

func _new_world() -> World:
	return WesternWelt.new()

func _ready() -> void:
	super()
	hud.kino_btn.text = "Neu anfangen"

func _new_sim(s: int, with_events: bool, load_out: Dictionary) -> Sim:
	return Western.new(s, with_events, load_out)

func _new_save(where: String) -> Save:
	return Probe.new(where.path_join("western"))

## Es gibt kein Kino, der Knopf startet einen neuen Run.
func to_kino() -> void:
	if fenster.on:
		toggle_small()
	new_run(randi() % 1000000)

func _event(ev: Dictionary) -> void:
	match ev.e:
		"wagonbroke":
			hud.show_banner("Waggon kaputt!")
			ton.spiel("kessel-getroffen")
		"repaired":
			hud.show_banner("Waggon geflickt!")
		"wagon":
			hud.show_banner("Waggon angehängt!")
			ton.spiel("kiste", -4.0)
		"pushed":
			hud.show_banner("Zurückgedrängt!")
			ton.spiel("neue-truppe")
		"crash":
			hud.show_banner("Zusammenstoß!")
			ton.spiel("kessel-getroffen", 3.0)
