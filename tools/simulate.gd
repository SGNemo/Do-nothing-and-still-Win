extends SceneTree
## godot --headless --path . --script tools/simulate.gd -- runs=100 from=1 styles=breit,zufällig keep=...
## Ausgabe je Strategie als CSV. check=1 prüft: gleicher Seed, gleiches Ergebnis.

func _initialize() -> void:
	var o := {"runs": "50", "from": "1", "styles": "breit,Skelett,Schleim,Irrlicht,zufällig", "keep": ",".join(Bots.KEEP.keys()), "check": "0", "hp": "1.0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		o[kv[0]] = kv[1]
	Sim.difficulty = float(o.hp)
	if o.check == "1":
		check()
		return
	for style: String in o.styles.split(","):
		for keep: String in o.keep.split(","):
			if keep == "alles behalten" and style != "breit":
				continue # kauft nie, der Stil ist egal
			for s in range(int(o.from), int(o.from) + int(o.runs)):
				var m := Bots.play(s, keep, style)
				var top := m.defeat_reason()
				print("R;%s;%s;%d;%d;%.0f;%.0f;%d;%d;%d;%s;%s;%.2f" % [style, keep, s, int(m.won), m.time, m.hp, m.earned, m.spent, m.wave, "-".join(m.wave_kinds.map(str)), str(top.kind), m.dealt[0] / maxf(1.0, m.dealt[0] + m.dealt[1] + m.dealt[2] + m.dealt[3])])
	quit()

func check() -> void:
	var bad := 0
	var seen := {}
	for s in range(1, 13):
		for keep: String in ["alles ausgeben", "mind. kocht halten"]:
			var a := Bots.play(s, keep, "zufällig").fingerprint()
			if a != Bots.play(s, keep, "zufällig").fingerprint():
				bad += 1
			seen[a] = true
	print("Gleicher Seed, gleiches Ergebnis: %s (%d verschiedene Runs)" % ["JA" if bad == 0 else "NEIN, %d Abweichungen" % bad, seen.size()])
	quit(1 if bad else 0)
