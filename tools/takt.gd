extends SceneTree
## Läuft der Kessel im Takt und ohne zu rutschen? godot --headless --path . -s tools/takt.gd
## Spielt Musikpausen, Stückwechsel mitten im Schritt, Anhalten, Wenden und wechselndes Lauftempo durch.
func _initialize() -> void:
	for fall: Array in [[1.0, 120.0], [1.0, 132.0], [1.0, 208.0], [1.0, 240.0], [1.0, 280.0], [2.0, 208.0]]:
		var faktor: float = fall[0]
		var schlag: float = 60.0 / fall[1]
		var k := Kessel.new()
		root.add_child(k)
		k.reset("kessel", 0.0)
		var basis := Basis.looking_at(Vector3(0, -38, -28))
		var dt := 1.0 / 144.0
		var at := Vector2.ZERO
		var musik := -1.0 # Schläge im laufenden Stück
		var war := [false, false]
		var wo := [Vector2.ZERO, Vector2.ZERO]
		var fehler: Array[float] = []
		var gestoert := 0.0 # Zeit seit dem letzten Stückwechsel oder Losgehen
		var ruhig: Array[float] = []
		var rutscht := 0.0
		var schritt: Array[float] = []
		var letzte := 0.0
		var t := 0.0
		while t < 200.0:
			t += dt
			gestoert += dt
			var stueck := fmod(t, 50.0)
			if stueck < dt: # neues Stück, irgendwo mitten im Schritt
				musik = 0.0
				gestoert = 0.0
			elif stueck > 38.3:
				musik = -1.0
			elif musik >= 0.0:
				musik += dt / schlag
			var steht := fmod(t, 31.0) > 27.0
			if steht:
				gestoert = 0.0
			var v := 0.0 if steht else 2.75 * faktor * (1.0 + 0.45 * sin(t * 0.29))
			var kurs := 0.8 * sin(t * 0.5)
			at += Vector2.from_angle(kurs) * v * dt
			k.takt = musik
			k.beat_goal = schlag
			k.update(dt, Vector3(at.x, 0, at.y), kurs, 1, 0.95, basis)
			for i in 2:
				var f := k.feet[i]
				var unten := f.swing < 0.0
				if unten and war[i]:
					rutscht = maxf(rutscht, f.pos.distance_to(wo[i]) / dt if gestoert > 1.0 else 0.0)
				if unten and not war[i] and not steht and musik >= 0.0:
					var e := absf(wrapf(musik * k.steps, -1.0, 1.0)) * schlag / k.steps # zum nächsten Taktpunkt
					if gestoert > 4.0:
						ruhig.append(e)
						schritt.append(t - letzte)
				if unten and not war[i]:
					letzte = t
				war[i] = unten
				wo[i] = f.pos
		ruhig.sort()
		schritt.sort()
		print("Lauftempo x%d, %d Schläge: %d Schritte, Abstand zum Schlag im Mittel %.0f ms, höchstens %.0f ms, Schrittdauer %.2f s (%.2f bis %.2f), Fuß am Boden rutscht höchstens %.2f m/s" % [faktor, fall[1], ruhig.size(), 1000.0 * ruhig[ruhig.size() / 2], 1000.0 * ruhig[-1], schritt[schritt.size() / 2], schritt[0], schritt[-1], rutscht])
		k.free()
	quit()
