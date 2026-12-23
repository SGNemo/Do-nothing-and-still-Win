extends Node
## Spielschleife. Ohne Eingabe läuft alles von selbst, nur Kaufpausen warten.
## Für Agenten: -- auto="ein Favorit" keep="jedes 4." seed=3 speed=8 shots=/pfad shotat=5,60 skip=1

const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const NAG_AT: Array[float] = [45.0, 180.0]

var sim: Sim
var world := _new_world()
var hud := Hud.new()
var acc := 0.0
var speed := 1.0
var waited := 0.0
var nags := 0
var end_shown := false
var focused := true
var muted := false
var player := AudioStreamPlayer.new()
var snd_pause: AudioStreamWAV
var snd_nag: AudioStreamWAV
var snd_win: AudioStreamWAV
var snd_chest: Array[AudioStreamWAV] = []
var snd_lose: AudioStreamWAV
# Automatik für Tests
var opt := {}
var kino := Kino.new()
var save: Save
var run := {} # läuft gerade: Startwert und alle Entscheidungen, siehe save.gd
var in_kino := false
var fenster: Fenster
var replay: Array = [] # Entscheidungen, die beim Fortsetzen noch nachzuspielen sind
var replaying := false
var quit_after := false # nach dem Nachspielen gleich beenden
var announced: Array[String] = []
var auto_rng := RandomNumberGenerator.new()
var shots: Array[float] = []
var busy := false
var perf: Array[float] = [0.0, 0.0, 0.0]
var mess := Messung.new() # F3 und F4, siehe messung.gd

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Texte.setup()
	save = _new_save(opt.get("save", "user://auto" if opt.has("auto") else "user://"))
	set_language(opt.get("lang", save.data.sprache))
	muted = not save.data.ton
	Film.an = save.data.film and opt.get("film", "1") != "0"
	add_child(world)
	add_child(hud)
	add_child(kino)
	fenster = Fenster.new(get_window(), save.data.klein)
	mess.main = self
	add_child(mess)
	kino.hide()
	hud.sound_btn.text = "Ton aus" if muted else "Ton an"
	hud.film_btn.text = "Film an" if Film.an else "Film aus"
	add_child(player)
	player.volume_db = -14.0
	snd_pause = tone([523.0, 659.0, 784.0], 0.16, 0.9)
	snd_nag = tone([180.0, 240.0, 200.0], 0.09, 0.25)
	for n in 4:
		snd_chest.append(tone([659.0, 880.0, 1109.0, 1319.0, 1760.0].slice(0, n + 2), 0.09, 0.6))
	snd_win = tone([523.0, 659.0, 784.0, 1047.0], 0.18, 1.0)
	snd_lose = tone([330.0, 262.0, 196.0], 0.25, 1.0)
	hud.take_pressed.connect(decide)
	hud.keep_pressed.connect(decide.bind("nichts"))
	hud.go_on_pressed.connect(decide.bind("weiter"))
	hud.stop_pressed.connect(decide.bind("aufhören"))
	hud.redeal_pressed.connect(decide.bind("neu"))
	hud.kino_pressed.connect(to_kino)
	hud.result.kino_pressed.connect(to_kino)
	hud.result.again_pressed.connect(func(same: bool) -> void: new_run(sim.seed_value if same else randi() % 1000000))
	hud.speed_pressed.connect(func() -> void:
		speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
		hud.speed_btn.text = tr("Tempo x%d") % int(speed))
	hud.sound_pressed.connect(toggle_sound)
	hud.film_pressed.connect(toggle_film)
	hud.fullscreen_pressed.connect(toggle_fullscreen)
	hud.small_pressed.connect(toggle_small)
	hud.klein.big_pressed.connect(toggle_small)
	hud.klein.size_pressed.connect(func() -> void:
		fenster.next_size()
		save.store())
	hud.klein.fenster = fenster
	kino.start_pressed.connect(func() -> void: new_run(randi() % 1000000))
	kino.resume_pressed.connect(resume)
	kino.finish_pressed.connect(func() -> void:
		quit_after = true
		resume())
	kino.sound_pressed.connect(toggle_sound)
	kino.film_pressed.connect(toggle_film)
	kino.fullscreen_pressed.connect(toggle_fullscreen)
	kino.quit_pressed.connect(func() -> void: get_tree().quit())
	kino.language_pressed.connect(func() -> void:
		set_language("en" if TranslationServer.get_locale() == "de" else "de")
		save.store()
		kino.refresh())
	if opt.has("nah"): # für Clips: dicht heran, ohne Anzeige
		world.cam.position *= float(opt.nah)
		hud.root.modulate.a = 0.0
	randomize()
	if opt.has("shotat"):
		for s: String in opt.shotat.split(","):
			shots.append(float(s))
	speed = float(opt.get("speed", "1"))
	if opt.has("auto"):
		new_run(int(opt.get("seed", str(randi() % 1000000))))
		waited = float(opt.get("waited", "0"))
		if opt.has("klein"): # gleich im kleinen Fenster starten
			toggle_small()
		if opt.has("messen"): # -- auto=… ab=<Spielzeit> messen=<Sekunden>, vorspulen und dann nur die normale Einstellung messen
			while sim.time < float(opt.get("ab", "0")) and not sim.over:
				if sim.paused:
					Bots.choose(sim, opt.get("keep", "jedes 4."), opt.auto, auto_rng)
				sim.step()
				sim.events.clear()
			_begin()
			mess.run_once(float(opt.messen))
	else:
		run = save.open_run()
		to_kino()

## Andere Welten setzen hier ihre eigenen Regeln ein, siehe western_main.gd.
func _new_world() -> World:
	return World.new()

func _new_sim(s: int, with_events: bool, load_out: Dictionary) -> Sim:
	return Sim.new(s, with_events, load_out)

## Meldungen, die es nur in einer anderen Welt gibt.
func _event(_ev: Dictionary) -> void:
	pass

func _new_save(where: String) -> Save:
	return Save.new(where)

func set_language(lang: String) -> void:
	var got := Texte.use(lang)
	if lang != "": # nur merken, was jemand gewählt hat
		save.data.sprache = got

func toggle_sound() -> void:
	muted = not muted
	save.data.ton = not muted
	save.store()
	hud.sound_btn.text = "Ton aus" if muted else "Ton an"
	if in_kino:
		kino.sound_btn.text = hud.sound_btn.text

func toggle_film() -> void:
	Film.an = not Film.an
	save.data.film = Film.an
	save.store()
	hud.film_btn.text = "Film an" if Film.an else "Film aus"
	if in_kino:
		kino.film_btn.text = hud.film_btn.text

## Ins Kino. Ein laufender Run bleibt stehen und wartet dort.
func to_kino() -> void:
	if fenster.on:
		toggle_small()
	in_kino = true
	world.hide()
	hud.hide()
	kino.open(save, not run.is_empty(), sim != null and sim.over and sim.hp <= 0.0)

func leave_kino() -> void:
	in_kino = false
	kino.hide()
	world.show()
	hud.show()

## Weiterspielen: entweder steht der Run noch da, oder er wird aus seinen Entscheidungen nachgespielt.
func resume() -> void:
	if sim != null and not sim.over and not run.is_empty():
		leave_kino()
		if quit_after:
			quit_after = false
			sim.give_up()
		return
	if run.is_empty():
		to_kino()
		return
	replay = run.wahl.duplicate()
	replaying = true
	kino.bubble.text = "Moment, ich spule vor …"
	kino.talk = 60.0
	sim = _new_sim(int(run.seed), false, run.load)

func _replay() -> void:
	var until := Time.get_ticks_msec() + 25
	while Time.get_ticks_msec() < until:
		if sim.over:
			return _replay_failed()
		if sim.paused:
			if replay.is_empty():
				replaying = false
				sim.record_events = true
				leave_kino()
				_begin()
				if sim.decision:
					hud.shop.hide()
					hud.show_decision()
				if quit_after:
					quit_after = false
					sim.give_up()
				return
			if not _apply(replay.pop_front()):
				return _replay_failed()
		sim.step()

func _replay_failed() -> void:
	replaying = false
	quit_after = false
	save.give_glory(run)
	run = {}
	sim = null
	to_kino()

func _apply(choice: String) -> bool:
	match choice:
		"nichts":
			if sim.decision:
				return false
			sim.keep()
		"weiter":
			if not sim.decision:
				return false
			sim.go_on()
		"aufhören":
			if not sim.decision:
				return false
			sim.stop()
		"neu":
			return sim.redeal()
		_:
			return sim.take(choice)
	return true

## Jede Entscheidung geht hier durch und wird sofort gesichert.
func decide(choice: String) -> void:
	if not _apply(choice):
		return
	if not sim.over:
		run.wahl.append(choice)
		run.ruhm = sim.glory()
		save.store_run(run)
	if choice == "neu":
		hud.open_shop()
	elif choice == "weiter":
		waited = 0.0
	elif choice != "aufhören":
		chosen(choice if choice != "nichts" else "")

## Neu erledigte Aufgaben gleich melden, verbucht werden sie am Ende des Runs.
func _announce() -> void:
	for id in save.fulfilled(sim):
		if not announced.has(id):
			announced.append(id)
			hud.show_task(id)
			sound(snd_chest[3])
			return # die nächste beim nächsten Halt

func new_run(s: int) -> void:
	var load_out: Dictionary = {} if opt.has("auto") and not opt.has("save") else save.load_out()
	sim = _new_sim(s, true, load_out)
	run = {"id": "%d-%d" % [Time.get_unix_time_from_system(), s], "spiel": Save.game_version(), "seed": s, "load": load_out, "wahl": [], "ruhm": 0}
	save.store_run(run)
	announced.clear()
	print("Run gestartet, Seed ", s)
	if opt.has("mix"): # zum Ansehen: Start mit fertigen Mischungen
		for m: String in opt.mix.split(","):
			for k: int in Sim.MIX[int(m)]:
				sim.count[k] = 3
			sim._fuse(int(m))
	if opt.has("wave"): # zum Ansehen: später einsteigen
		sim.wave = int(opt.wave) - 1
		sim.bosses = sim.wave / Sim.SECTION
		while sim.wave_kinds.size() <= sim.wave + 1:
			sim._plan_waves()
		sim.wave_left = 1.0
		sim.time = sim.wave * 95.0
		sim.player_level = sim.wave * 3 / 2
	auto_rng.seed = s * 7919 + 13
	leave_kino()
	_begin()

func _begin() -> void:
	acc = 0.0
	waited = 0.0
	nags = 0
	end_shown = false
	world.start(sim)
	if run.wahl.any(func(w: String) -> bool: return not w in ["nichts", "neu", "weiter", "aufhören"]):
		world.bring_colour(true)
	hud.draw_grey(world.colour_hole())
	hud.start(sim)

func chosen(id: String, took := id != "") -> void:
	if took:
		world.bring_colour()
	waited = 0.0
	_announce()
	hud.close_shop(tr("%s rastet aus!") % tr(Sim.T_NAMES[int(id[1])]) if id != "" and id[0] == "l" and sim.raging(int(id[1])) else "")

func _process(delta: float) -> void:
	if mess.active():
		mess.frame(delta)
	if opt.has("woerter") and Engine.get_process_frames() % 15 == 0:
		Texte.hunt(self)
	if in_kino:
		if not opt.has("auto"):
			pacing(false)
		kino.draw(delta)
		if replaying:
			_replay()
		return
	if not busy:
		_advance(delta)
	var moving := not sim.paused and not sim.over
	world.pace = speed * Sim.PACE
	var before := Time.get_ticks_usec()
	world.draw(delta, clampf(acc / Sim.TICK, 0.0, 1.0), moving)
	mess.add(Messung.WELT, before)
	if opt.has("perf"): # Aufwand je Bild, ohne die Grafikkarte
		var used := (Time.get_ticks_usec() - before) / 1000.0
		perf[0] += 1.0
		perf[1] += used
		perf[2] = maxf(perf[2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	before = Time.get_ticks_usec()
	hud.draw(delta)
	if fenster.on:
		if fenster.update(delta):
			save.store()
		hud.klein.draw(delta)
	hud.draw_grey(world.colour_hole())
	mess.add(Messung.ANZEIGE, before)
	if not opt.has("auto"):
		pacing(moving)

func pacing(moving: bool) -> void:
	# Die Bildrate folgt dem Monitor. Eine feste 60 ergibt auf 144 Hz abwechselnd lange und kurze Bilder, das sieht nach Ruckeln aus.
	var hz := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	if not hz >= 30.0: # unbekannt
		hz = 60.0
	var want: int
	if mess.running == Messung.OLD_CAP:
		want = 60
	elif get_window().mode == Window.MODE_MINIMIZED:
		want = 10
	else:
		# Vorne jedes Monitorbild. Im Hintergrund, in der Pause und im Kino nur jedes zweite, dritte …, aber mindestens 45.
		var part := 1.0 if focused and moving and not fenster.on else maxf(1.0, floorf(hz / 45.0))
		# Bei Teiler 1 gibt VSync den Takt vor, die Bremse liegt etwas darüber und greift nur, wenn VSync abgeschaltet ist.
		want = ceili(hz * 1.1) if part == 1.0 else roundi(hz / part)
	if Engine.max_fps != want:
		Engine.max_fps = want

func _advance(delta: float) -> void:
	if sim.over:
		if not end_shown:
			end_shown = true
			sound(snd_win if sim.won else snd_lose)
			hud.show_end(save.finish(sim, run.id))
			run = {}
			if opt.has("auto"):
				print("Ende: Sieg=%s Zeit=%.1f Leben=%.1f Prüfwert=%s" % [sim.won, sim.time, sim.hp, sim.fingerprint()])
				if opt.has("perf"):
					print("Je Bild %.2f ms Rechnen, höchstens %d Zeichenaufrufe" % [perf[1] / perf[0], int(perf[2])])
				await snap("ende")
				get_tree().quit()
		return
	if sim.paused:
		if waited < float(opt.get("zeig", "0")): # für Clips: Karten so lange stehen lassen
			waited += delta
			return
		if opt.has("auto"):
			waited = 0.0
			await snap(("level%02d" % sim.player_level) if not sim.decision else "boss%d" % sim.bosses)
			hud.ask.hide()
			var had := sim.level.duplicate()
			var bonus := sim.xp_bonus
			Bots.choose(sim, opt.get("keep", "jedes 4."), opt.auto, auto_rng)
			var up := ""
			for i in Sim.KINDS:
				if sim.level[i] > had[i]:
					up = "l%d" % i
			chosen(up, sim.xp_bonus == bonus)
			return
		waited += delta
		if nags < NAG_AT.size() and waited > NAG_AT[nags]:
			hud.show_nag(randi())
			if not fenster.on: # nebenbei bleibt es bei dem einen leisen Ton
				sound(snd_nag)
			nags += 1
		return
	if opt.has("skip"): # Für Screenshots: bis kurz vor das nächste Bild ohne Zeichnen vorspulen
		while not sim.paused and not sim.over and (shots.is_empty() or sim.time < shots[0] - 2.0):
			sim.step()
			sim.events.clear()
		if sim.paused or sim.over:
			acc = Sim.TICK
	acc += minf(delta, 0.25) * speed * Sim.PACE
	while acc >= Sim.TICK:
		acc -= Sim.TICK
		if not sim.paused and not sim.over:
			var before := Time.get_ticks_usec()
			sim.step()
			mess.add(Messung.SIM, before)
			mess.steps += 1
		for ev: Dictionary in sim.events:
			if mess.active():
				mess.events.append(ev.e)
			if ev.e == "chest":
				hud.show_chest(ev.rare, ev.lines)
				sound(snd_chest[ev.rare])
			elif ev.e == "place":
				if ev.kind != Sim.ORT_BOSS:
					hud.show_banner(Sim.O_NAMES[ev.kind])
				if ev.kind == Sim.ORT_FRIEDHOF:
					sound(snd_chest[1])
			elif ev.e == "fuse":
				hud.show_banner("%s!" % tr(Sim.T_NAMES[ev.kind]))
				sound(snd_chest[3])
			elif ev.e == "eat":
				hud.show_banner(tr("%s gefressen!") % tr(Sim.T_NAMES[ev.kind]))
			elif ev.e == "burp":
				hud.show_banner("Satt! Alle wieder draußen!")
			elif ev.e == "lid":
				hud.show_banner("Deckel drauf!")
			elif ev.e == "patched":
				hud.show_banner("Geflickt!")
			elif ev.e == "vent":
				hud.show_banner("Überdruck!")
			_event(ev)
			if ev.e == "wave":
				hud.show_banner(sim.wave_name(sim.wave_kinds[sim.wave]))
			else:
				world.play(ev)
		sim.events.clear()
		if not shots.is_empty() and sim.time >= shots[0]:
			var at: float = shots.pop_front()
			await snap("t%03d" % int(at))
		if sim.paused or sim.over:
			acc = 0.0
			if sim.paused:
				waited = 0.0
				nags = 0
				sound(snd_pause)
				if sim.decision:
					sound(snd_win)
					_announce()
					hud.show_decision()
				else:
					hud.open_shop()
			return

func snap(label: String) -> void:
	if not opt.has("shots"):
		return
	busy = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [opt.shots, label])
	busy = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_F11:
			toggle_fullscreen()
		KEY_F9:
			toggle_small()
		KEY_F3:
			mess.toggle()
		KEY_F4:
			mess.run_all(8.0)

## Kleines Fenster in der Ecke und zurück
func toggle_small() -> void:
	if fenster.on:
		fenster.leave()
	elif not in_kino and sim != null:
		fenster.enter()
		save.store()
	hud.set_small(fenster.on)
	world.near(fenster.on)

func toggle_fullscreen() -> void:
	if fenster.on: # aus dem kleinen Fenster immer ins Vollbild
		toggle_small()
		if fenster.before.mode == Window.MODE_FULLSCREEN:
			return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func sound(s: AudioStreamWAV) -> void:
	if muted:
		return
	player.stream = s
	player.play()

## Kleine weiche Tonfolge, selbst erzeugt. Kenney-Sounds folgen später.
static func tone(freqs: Array, gap: float, tail: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int((gap * freqs.size() + tail) * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var x := 0.0
		for k in freqs.size():
			var tt := float(i) / rate - k * gap
			if tt > 0.0:
				x += sin(TAU * freqs[k] * tt) * exp(-tt * 5.0) * minf(1.0, tt * 80.0)
		data.encode_s16(i * 2, int(clampf(x * 0.35, -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
