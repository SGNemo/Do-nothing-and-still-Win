extends SceneTree
## Prüfwert eines Runs ohne Grafik, zum Vergleich mit dem Spiel mit Grafik.
func _initialize() -> void:
	var o := OS.get_cmdline_user_args() # seed, Strategie, Einkaufsstil, für andere Welten dazu western oder krimi
	var m := Bots.play(int(o[0]), o[1], o[2], false, [], {}, o[3] if o.size() > 3 else "")
	print("Ende: Sieg=%s Zeit=%.1f Leben=%.1f Prüfwert=%s" % [m.won, m.time, m.hp, m.fingerprint()])
	quit()
