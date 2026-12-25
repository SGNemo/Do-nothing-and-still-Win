extends SceneTree
## Misst den Versuch "Klappe!": godot --headless --path . -s tools/klappe.gd -- [Läufe]
## blind: irgendeine Karte irgendwohin. naheliegend: Karte auf freie Marke, nimmt den besten von vier Versuchen im Kopf.
## klug: probiert alles aus und nimmt das Beste für die nächste Klappe.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 30
	for wie: String in ([args[1]] if args.size() > 1 else ["blind", "naheliegend", "klug"]):
		var ende := {}
		var klappen := 0
		var kette := 0
		var laenge: Array = []
		var punkte: Array = []
		var arten := {} # Szene und Aufgabe: gespielt, gescheitert, Klappen
		for i in Klappe.PLAN.size():
			punkte.append([])
		for s in n:
			var k := Klappe.new()
			k.neu(1000 + s + (int(args[2]) if args.size() > 2 else 0))
			var w := RandomNumberGenerator.new()
			w.seed = s
			while true:
				KlappeBot.tu(k, KlappeBot.zug(k, wie, w))
				var d := k.dreh()
				d.alles()
				laenge.append(d.zeit)
				klappen += 1
				var sz := k.szene
				var e := k.gedreht(d)
				if e != "nochmal":
					punkte[sz].append(d.lacher)
					var was: String = str(sz + 1) + " " + k.szenen[sz].get("wunsch", k.szenen[sz].get("star", "lachen"))
					arten[was] = arten.get(was, [0, 0, 0])
					arten[was][0] += 1
					arten[was][1] += 1 if e == "aus" else 0
					arten[was][2] += k.klappe_nr
				if e == "aus":
					ende[k.szene + 1] = int(ende.get(k.szene + 1, 0)) + 1
					break
				if e == "weiter":
					if k.szene + 1 < Klappe.PLAN.size():
						var a := k.regie_angebot()
						k.regie.append(a[w.randi() % a.size()] if wie != "klug" else _beste_regie(k, a))
					if not k.naechste_szene():
						ende["Sieg"] = int(ende.get("Sieg", 0)) + 1
						break
			kette += k.laengste
		print(wie, "  Ende in Szene: ", ende, "  Klappen je Film: ", snappedf(klappen / float(n), 0.1), "  längste Kette: ", snappedf(kette / float(n), 0.1), "  Sekunden: Mitte ", (_sortiert(laenge))[laenge.size() / 2], " höchstens ", laenge[-1])
		var namen := arten.keys()
		namen.sort()
		for a: String in namen:
			print("   ", a, ": gespielt ", arten[a][0], ", gescheitert ", arten[a][1], ", Klappen im Schnitt ", snappedf(arten[a][2] / float(arten[a][0]), 0.1))
	quit()

func _beste_regie(k: Klappe, a: Array[String]) -> String:
	var b := a[0]
	var bw := -1.0
	k.szene += 1
	for id in a:
		k.regie.append(id)
		var w := KlappeBot.wert(k)
		k.regie.pop_back()
		if w > bw:
			bw = w
			b = id
	k.szene -= 1
	return b

func _sortiert(a: Array) -> Array:
	a.sort()
	return a
