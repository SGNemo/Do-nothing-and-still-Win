extends Node
## Spielschleife für den Versuch "Der einfache Kern". Kein Kino, kein Spielstand, nur der Kampf und die Karten.
## Zum Ansehen: godot --path . res://kern.tscn -- auto=klug seed=3 shots=/pfad shotat=5,20,40 tempo=1

const TEMPO := 1.75 # Spielsekunden je echter Sekunde

var sim: Kern
var world := KernWelt.new()
var hud := KernHud.new()
var ton := Ton.new()
var blende := Blende.new()
var opt := {}
var acc := 0.0
var speed := 1.0
var pause := false
var ende := false
var warte := 0.0
var shots: Array[float] = []
var busy := false
var uhr := 0.0
var zufall := RandomNumberGenerator.new()
var ms: Array[float] = [0.0, 0.0, 0.0, 0.0]
var bilder := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Texte.setup()
	Texte.use("de")
	var da := Save.read_json("user://" + Save.FILE) # nur lesen: Lautstärke und Bild wie im richtigen Spiel
	ton.setzen(da.get("ton", true), int(da.get("musik", 60)), int(da.get("geraeusche", 80)), int(da.get("filmklang", 50)))
	Film.staerke = clampi(int(da.get("filmlook", 2)), 0, 3)
	Film.ruhig = da.get("ruhig", false)
	for n: Node in [world, hud, blende, ton]:
		add_child(n)
	hud.gewaehlt.connect(nimm)
	hud.nochmal.connect(func() -> void: blende.wechsel(get_viewport().get_visible_rect().size * 0.5, neu))
	hud.tempo.connect(func() -> void: speed = 2.0 if speed == 1.0 else 1.0)
	hud.ton_an_aus.connect(func() -> void: ton.umschalten())
	hud.anhalten.connect(func() -> void: pause = not pause)
	if opt.has("shotat"):
		for s: String in opt.shotat.split(","):
			shots.append(float(s))
	speed = float(opt.get("tempo", 1))
	neu()

func _regeln(samen: int) -> Kern:
	return Kern.new(samen, true)

func neu() -> void:
	sim = _regeln(int(opt.get("seed", randi() % 1000000)))
	zufall.seed = 5
	if opt.has("stufen"): # zum Ansehen: "0:6,3:5"
		for p: String in opt.stufen.split(","):
			var k := int(p.get_slice(":", 0))
			sim.stufe_[k] = int(p.get_slice(":", 1))
			sim.level[k] = 4 if sim.stufe_[k] >= Kern.RAST else mini(3, sim.stufe_[k])
			sim.ausbau[k] = maxf(0.0, sim.stufe_[k] - Kern.RAST)
			if sim.count[k] == 0:
				sim._dazu(k)
		sim.kipp = true
	if opt.has("sturm"):
		sim.wave = int(opt.sturm) - 1
		sim.bosses = sim.wave / 5
		for i in sim.wave:
			sim.umgehauen += Kern.PLAN[i][1]
		while sim._ziel(sim.karten) <= sim.umgehauen:
			sim.karten += 1
		sim._neuer_sturm()
	acc = 0.0
	ende = false
	pause = false
	world.start(sim)
	world.bring_colour(true)
	ton.film.anlaufen()
	hud.start(sim)

func nimm(id: String) -> void:
	if not sim.take(id):
		return
	ton.spiel("karte")
	hud.karten_weg()
	warte = 0.0
	if sim.paused and not sim.over:
		hud.karten_her()

func _process(delta: float) -> void:
	if busy:
		return
	ton.farbe = true
	ton.stufe = sim.hitze()
	ton.boss = sim.boss != null and not sim.over
	ton.wartet = sim.paused or pause
	uhr += delta
	var laeuft := not blende.haelt and not pause
	var t0 := Time.get_ticks_usec()
	if laeuft:
		_weiter(delta)
	var t1 := Time.get_ticks_usec()
	var moving := laeuft and not sim.paused and not sim.over
	world.pace = speed * TEMPO
	world.kettle.takt = ton.schlag()
	world.kettle.beat_goal = ton.schlagdauer()
	world.draw(delta if not pause else 0.0, clampf(acc / Sim.TICK, 0.0, 1.0), moving)
	var t2 := Time.get_ticks_usec()
	hud.zeig(delta, world, speed, ton.an, pause)
	bilder += 1
	ms[0] += (t1 - t0) / 1000.0
	ms[1] += (t2 - t1) / 1000.0
	ms[2] += (Time.get_ticks_usec() - t2) / 1000.0
	ms[3] = maxf(ms[3], (Time.get_ticks_usec() - t0) / 1000.0)
	if not shots.is_empty() and uhr >= shots[0]:
		await _bild("t%05.1f" % shots.pop_front())
		print("t %.0f Sturm %d da %d ms Regeln %.2f Welt %.2f Anzeige %.2f max %.1f Leben %.0f" % [uhr, sim.wave + 1, sim.enemies.size(), ms[0] / bilder, ms[1] / bilder, ms[2] / bilder, ms[3], sim.hp])
		bilder = 0
		ms.fill(0.0)
		if shots.is_empty() and opt.has("auto"):
			get_tree().quit()

func _weiter(delta: float) -> void:
	if sim.over:
		if not ende:
			if world.schau > 0.0:
				return
			ende = true
			ton.spiel("gewonnen" if sim.won else "verloren")
			ton.platz(6.0)
			world.trick.finale(sim.won)
			hud.schluss()
		return
	if sim.paused:
		if world.schau > 0.0:
			return
		if not hud.karten_da:
			ton.spiel("level-up")
			hud.karten_her()
			warte = 0.0
		warte += delta
		if opt.has("auto") and warte > float(opt.get("zeig", 0.8)):
			sim.automat(opt.auto, zufall)
			hud.karten_weg()
			if sim.paused:
				hud.karten_her()
			warte = 0.0
		return
	acc += minf(delta, 0.1) * speed * TEMPO
	while acc >= Sim.TICK and not sim.paused and not sim.over:
		acc -= Sim.TICK
		sim.step()
		for ev: Dictionary in sim.events:
			ton.ereignis(ev)
			if ev.e in ["kippt", "deckel"]:
				ton.spiel("neue-truppe")
			elif ev.e in ["schwung", "wucht", "hau"]:
				ton._treffer = true
			if ev.e == "wave":
				hud.neuer_sturm()
			else:
				world.play(ev)
		sim.events.clear()
	if sim.paused or sim.over:
		acc = 0.0

func _bild(n: String) -> void:
	busy = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [opt.get("shots", "user://"), n])
	busy = false

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	match e.keycode:
		KEY_1, KEY_2, KEY_3:
			if sim.paused and hud.karten_da and e.keycode - KEY_1 < sim.offer.size():
				nimm(sim.offer[e.keycode - KEY_1])
		KEY_ESCAPE, KEY_P, KEY_SPACE:
			pause = not pause
		KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		world.zoom_ziel = clampf(world.zoom_ziel + (-0.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.1), World.ZOOM_NAH, World.ZOOM_WEIT)
