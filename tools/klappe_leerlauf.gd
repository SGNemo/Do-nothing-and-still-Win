extends SceneTree
## Wo ist "Klappe!" leer oder beliebig? Je Szene: Leerlauf (Sekunden ohne Gag, Lücken über 1 s), ungenutzte Gags,
## wie viele der möglichen Züge fast so gut sind wie der beste, wie weit die Vorschau des Ersten vom Ergebnis entfernt ist.
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ab := int(args[0]) if args.size() > 0 else 0
	var m := {}
	for s in range(ab, ab + 4):
		var k := Klappe.new()
		k.neu(3000 + s)
		var w := RandomNumberGenerator.new()
		w.seed = s
		while true:
			var z := k.szene
			if not m.has(z):
				m[z] = {"n": 0, "zeit": 0.0, "leer": 0.0, "faul": 0, "gags": 0, "gut": 0, "zuege": 0, "besser": 0, "voll": 0.0}
			var e: Dictionary = m[z]
			var vorher := KlappeBot.wert(k)
			var werte: Array = []
			var alt := k.buehne.duplicate(true)
			for id in k.angebot:
				for i in Klappe.MARKEN:
					k.setzen(id, i)
					werte.append(KlappeBot.wert(k))
					k.buehne = alt.duplicate(true)
			var best: float = werte.max()
			for v: float in werte:
				e.zuege += 1
				e.gut += 1 if v >= best * 0.85 else 0
				e.besser += 1 if v > vorher else 0
			KlappeBot.tu(k, KlappeBot.zug(k, "naheliegend", w))
			var d := k.dreh()
			var letzter := 0.0
			var benutzt := {}
			var voll := -1.0
			while not d.fertig:
				d.schritt(Klappe.SCHRITT)
				for x in d.ereignisse:
					if x.was == "gag":
						benutzt[x.marke] = true
					if x.was == "lachen":
						if d.zeit - letzter > 1.0:
							e.leer += d.zeit - letzter
						letzter = d.zeit
				d.ereignisse.clear()
				if voll < 0.0 and d.lacher >= int(Klappe.SZENEN[z].ziel):
					voll = d.zeit
			if d.zeit - letzter > 1.0:
				e.leer += d.zeit - letzter
			e.n += 1
			e.zeit += d.zeit
			for i in Klappe.MARKEN:
				if k.buehne[i] != null:
					e.gags += 1
					e.faul += 0 if benutzt.has(i) else 1
			var r := k.gedreht(d)
			if r == "aus":
				break
			if r == "weiter":
				k.regie.append(k.regie_angebot()[0])
				if not k.naechste_szene():
					break
	for z: int in m:
		var e: Dictionary = m[z]
		print("%d;%d;%f;%f;%d;%d;%d;%d;%d" % [z + 1, e.n, e.zeit, e.leer, e.faul, e.gags, e.gut, e.besser, e.zuege])
	quit()
