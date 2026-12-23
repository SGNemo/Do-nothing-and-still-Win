extends SceneTree
## Verlauf einzelner Runs: Zeiten der Level-ups und Endstand.
func _initialize() -> void:
	for s in range(1, 5):
		var m := Bots.play(s, "mind. brodelt", "ein Favorit")
		print(m.level_times.map(func(x: float) -> int: return int(x)), " Sieg=", m.won, " Zeit=", int(m.time), " Leben=", int(m.hp), " Anzahl", m.count, " Stufe", m.level, " Werte", m.stat, " Essenz ", m.essence, " Preis ", m.price())
	quit()
