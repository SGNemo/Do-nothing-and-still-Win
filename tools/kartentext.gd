extends SceneTree
## Prüft bei "Zwei Töpfe", ob auf jeder Karte aller Text Platz hat: godot --headless --path . -s tools/kartentext.gd
func _init() -> void:
	await process_frame
	Texte.setup()
	Texte.use("de")
	var hud := TopfkriegHud.new()
	root.add_child(hud)
	await process_frame
	var zu := 0
	var alle := 0
	for voll in 2:
		for n in 2:
			var s := Topfkrieg.new(1)
			for k in Topfkrieg.ZUTATEN:
				s.topf.clear()
				s.kunst.clear()
				var z := s._rein(k)
				z.stufe = 3
				if voll: # voller Topf: die Karte sagt zusätzlich, wer rausfliegt
					for q: int in Topfkrieg.ZUTATEN.filter(func(x: int) -> bool: return x != k).slice(0, 5):
						s._rein(q)
				s.taken = n
				hud.tk = s
				var g := Topfkrieg.gericht_von(k)
				for id: String in ["r%d" % k, "s%d" % z.id, "a%d" % k, "t%d" % (n % Topfkrieg.TOPFKARTE.size())]:
					for p in Topfkrieg.BRAUCHT[2]:
						z.stufe = p + 1
						var c := hud._karte(id)
						hud.root.add_child(c)
						var v: Control = c.get_children().filter(func(x: Node) -> bool: return x is VBoxContainer)[0]
						await process_frame
						alle += 1
						var hoch := v.get_combined_minimum_size().y
						var breit := v.get_combined_minimum_size().x
						if breit > 247.0:
							print("ZU BREIT %s %s %d" % [id[0], Sim.T_NAMES[k], breit])
						if hoch > c.custom_minimum_size.y - 134.0 + 1.0:
							zu += 1
							print("ZU LANG %s %s Gericht %d Punkte %d: %d statt %d" % [id[0], Sim.T_NAMES[k], g, p, hoch, c.custom_minimum_size.y - 134.0])
						c.free()
	print("Karten geprüft: %d, zu lang: %d" % [alle, zu])
	quit()
