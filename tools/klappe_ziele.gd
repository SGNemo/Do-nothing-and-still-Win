extends SceneTree
## Was schafft ein naheliegender Spieler je Platz und Aufgabe nach einer, drei und fünf Klappen? Danach sind die Ziele in klappe.gd gesetzt.
## godot --headless --path . -s tools/klappe_ziele.gd -- <erste Saat> <Filme>
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for s in range(int(args[0]), int(args[0]) + int(args[1])):
		var k := Klappe.new()
		k.neu(5000 + s)
		var w := RandomNumberGenerator.new()
		w.seed = s
		for z in Klappe.PLAN.size():
			var p: Dictionary = k.szenen[z]
			p.ziel = 100000000 # nie voll, damit gleich viele Klappen gedreht werden
			if p.has("je"):
				p.je = 99
			var best := 0
			var reihe: Array = []
			for n in 5:
				KlappeBot.tu(k, KlappeBot.zug(k, "naheliegend", w))
				var d := k.dreh()
				d.alles()
				var v := d.wert()
				if p.get("wunsch", "") == "alle": # Kette, die 85 % der Schurken schaffen
					var b: Array = d.schurken.map(func(a: Klappe.Schurke) -> int: return a.beste)
					b.sort()
					v = b[int(b.size() * 0.15)]
				best = maxi(best, v)
				reihe.append(best)
				k.rollen = 8
				k.gedreht(d)
				if n == 2 and z < 5:
					k.set_meta("b", k.buehne.duplicate(true))
			print("Z;%d;%s;%d;%d;%d" % [z, p.get("wunsch", p.get("star", "lachen")), reihe[0], reihe[2], reihe[4]])
			if z < 5: # weiter geht es mit der Bühne nach drei Klappen, so wie im echten Film
				k.buehne = k.get_meta("b")
				k.regie.append(k.regie_angebot()[0])
				k.naechste_szene()
	quit()
