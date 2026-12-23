extends SceneTree
## godot --headless --path . --script tools/simulate.gd -- runs=100 from=1 styles=zufällig keep=… set=POWER:1.3
## check=1 prüft: gleicher Seed, gleiches Ergebnis.

func _initialize() -> void:
	if OS.get_cmdline_user_args().has("check=1"):
		check()
		return
	preload("res://tools/lauf.gd").run(OS.get_cmdline_user_args())
	quit()

func check() -> void:
	var bad := 0
	var seen := {}
	for s in range(1, 13):
		for keep: String in ["nie auslassen", "jedes 4."]:
			var a := Bots.play(s, keep, "zufällig").fingerprint()
			if a != Bots.play(s, keep, "zufällig").fingerprint():
				bad += 1
			seen[a] = true
	print("Gleicher Seed, gleiches Ergebnis: %s (%d verschiedene Runs)" % ["JA" if bad == 0 else "NEIN, %d Abweichungen" % bad, seen.size()])
	quit(1 if bad else 0)
