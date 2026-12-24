extends SceneTree
## Bilder vom Level-up, ohne zu spielen. Aufbau und Karten kommen aus den Startoptionen von main.gd:
## tools/kartenwahl.sh <Bild.png> truppen=0:2,3 hat=g2 karten=t0,l3,s1,t8 [wave=8 lang=en maus=300,300 warte=1.5 grau=1 klein=1 welt=western topf=1]
func _initialize() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await create_timer(1.6).timeout
	if opt.has("stat"): # Werte setzen, etwa stat=2,1,0,1
		for k in 4:
			m.sim.stat[k] = int(opt.stat.get_slice(",", k))
		m.sim._refresh_hp()
	if opt.has("level"):
		m.sim.player_level = int(opt.level)
	if opt.has("klein"):
		m.hud.klein.state = ""
	if opt.has("alle"):
		await _alle(m)
		return
	if opt.has("grau"): # wie vor der allerersten Karte
		m.world.farbe_t = -1.0
		m.world.color_r = 0.0
	m.hud.open_shop()
	await create_timer(1.2).timeout
	if opt.has("maus"): # erst daneben, dann drauf, sonst merkt der Knopf nichts
		for p in 2:
			var e := InputEventMouseMotion.new()
			e.position = Vector2(float(opt.maus.get_slice(",", 0)) + p, float(opt.maus.get_slice(",", 1)))
			e.global_position = e.position
			Input.parse_input_event(e)
			await create_timer(0.1).timeout
		await create_timer(float(opt.get("warte", "1.2"))).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(opt.bild)
	quit()

## Passt auf jeder Karte alles in ihr Feld? Jede Sorte in schmaler Fassung, Truppen auch mit zwei vollen Combos.
func _alle(m: Node) -> void:
	var bad := 0
	for lang: String in [TranslationServer.get_locale()]:
		for hoch in 4: # Geschmäcker leer bis fast voll, Truppen auf Stufe 1 bis 3
			var alle: Array = Sim.all_cards() + ["w0", "h0"]
			if hoch > 0: # der Rest ändert sich dabei nicht
				alle = alle.filter(func(id: String) -> bool: return id[0] in ["t", "l"])
			m.sim.aroma.fill(hoch)
			m.sim.level.fill(maxi(1, hoch))
			m.sim.stat.fill(4)
			for n in range(0, alle.size(), 5):
				var teil: Array = alle.slice(n, n + 5)
				while teil.size() < 5:
					teil.append("s0")
				m.sim.offer.assign(teil.filter(func(id: String) -> bool: return (id[0] != "w" or m.sim is Western) and (id[0] != "h" or m.sim is Krimi)))
				while m.sim.offer.size() < 5:
					m.sim.offer.append("s1")
				m.hud.open_shop()
				await process_frame
				await process_frame
				for k in 5:
					var b: Control = m.hud.card_row.get_child(k)
					var feld: Control = b.find_child("Mitte", true, false)
					var unten := 0.0
					for c: Control in feld.get_children():
						unten = maxf(unten, c.position.y + c.size.y)
					var zu_hoch := (feld.get_parent() as Control).position.y + feld.position.y + unten - (Kartenblatt.HOCH - Kartenblatt.ABRISS)
					if zu_hoch > 0.5 or b.size.y > Kartenblatt.HOCH + 1.0:
						print("ZU VOLL ", lang, " ", m.sim.offer[k], " Stand ", hoch, " um ", roundi(zu_hoch))
						bad += 1
	var k: Schaukasten = m.hud.kasten
	for was: Dictionary in _zettel(m.sim):
		k.zeig(was)
		await process_frame
		await process_frame
		var ende := k.inhalt.get_child(-1) as Control
		var ueber := k.inhalt.position.y + ende.position.y + ende.size.y - (k.size.y - Schaukasten.RAHMEN)
		if ueber > 0.5:
			print("ZU VOLL Schaukasten ", was.kopf, " um ", roundi(ueber))
			bad += 1
	print("Zu volle Karten: ", bad)
	quit(1 if bad else 0)

## Alles, was im Schaukasten stehen kann
func _zettel(s: Sim) -> Array:
	var out := []
	for k in Sim.KINDS:
		out.append(Erklaerung.truppe(s, k))
	for g in Geschmack.ANZAHL:
		out.append(Erklaerung.geschmack(g, 2, s))
	for i in 4:
		out.append(Erklaerung.wert(s, i))
	for id: String in Karten.alle():
		out.append(Erklaerung.karte(s, id))
	for w in s.wave_kinds.size():
		out.append(Erklaerung.welle(s, w))
	return out + [Erklaerung.auslassen(s), Erklaerung.neuziehen(s)]
