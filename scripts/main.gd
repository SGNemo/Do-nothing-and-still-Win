extends Node
## Spielschleife. Ohne Eingabe läuft alles von selbst, nur Kaufpausen warten.
## Für Agenten: -- auto="ein Favorit" keep="jedes 4." seed=3 speed=8 shots=/pfad shotat=5,60 skip=1

const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const NAG_AT: Array[float] = [45.0, 180.0]

var sim: Sim
var world := World.new()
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
var auto_rng := RandomNumberGenerator.new()
var shots: Array[float] = []
var busy := false
var perf: Array[float] = [0.0, 0.0, 0.0]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	add_child(world)
	add_child(hud)
	add_child(player)
	player.volume_db = -14.0
	snd_pause = tone([523.0, 659.0, 784.0], 0.16, 0.9)
	snd_nag = tone([180.0, 240.0, 200.0], 0.09, 0.25)
	for n in 4:
		snd_chest.append(tone([659.0, 880.0, 1109.0, 1319.0, 1760.0].slice(0, n + 2), 0.09, 0.6))
	snd_win = tone([523.0, 659.0, 784.0, 1047.0], 0.18, 1.0)
	snd_lose = tone([330.0, 262.0, 196.0], 0.25, 1.0)
	hud.take_pressed.connect(func(id: String) -> void:
		if sim.take(id):
			chosen(id))
	hud.keep_pressed.connect(func() -> void:
		sim.keep()
		chosen(""))
	hud.go_on_pressed.connect(func() -> void:
		sim.go_on()
		waited = 0.0)
	hud.stop_pressed.connect(func() -> void: sim.stop())
	hud.restart_pressed.connect(func(same: bool) -> void: new_run(sim.seed_value if same else randi() % 1000000))
	hud.speed_pressed.connect(func() -> void:
		speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
		hud.speed_btn.text = "Tempo x%d" % int(speed))
	hud.sound_pressed.connect(func() -> void:
		muted = not muted
		hud.sound_btn.text = "Ton aus" if muted else "Ton an")
	hud.fullscreen_pressed.connect(toggle_fullscreen)
	randomize()
	if opt.has("shotat"):
		for s: String in opt.shotat.split(","):
			shots.append(float(s))
	speed = float(opt.get("speed", "1"))
	new_run(int(opt.get("seed", str(randi() % 1000000))))
	waited = float(opt.get("waited", "0"))

func new_run(s: int) -> void:
	sim = Sim.new(s, true)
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
	acc = 0.0
	waited = 0.0
	nags = 0
	end_shown = false
	auto_rng.seed = s * 7919 + 13
	world.start(sim)
	hud.start(sim)

func chosen(id: String) -> void:
	waited = 0.0
	hud.close_shop("%s rastet aus!" % Sim.T_NAMES[int(id[1])] if id != "" and id[0] == "l" and sim.raging(int(id[1])) else "")

func _process(delta: float) -> void:
	if not busy:
		_advance(delta)
	var moving := not sim.paused and not sim.over
	world.pace = speed * Sim.PACE
	var before := Time.get_ticks_usec()
	world.draw(delta, clampf(acc / Sim.TICK, 0.0, 1.0), moving)
	if opt.has("perf"): # Aufwand je Bild, ohne die Grafikkarte
		var used := (Time.get_ticks_usec() - before) / 1000.0
		perf[0] += 1.0
		perf[1] += used
		perf[2] = maxf(perf[2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	hud.draw(delta)
	# Bildrate gedeckelt: im Vordergrund 60, im Hintergrund oder in der Pause 30.
	if not opt.has("auto"):
		Engine.max_fps = 60 if focused and moving else 30

func _advance(delta: float) -> void:
	if sim.over:
		if not end_shown:
			end_shown = true
			sound(snd_win if sim.won else snd_lose)
			hud.show_end()
			if not opt.has("auto"):
				remember()
			if opt.has("auto"):
				print("Ende: Sieg=%s Zeit=%.1f Leben=%.1f Prüfwert=%s" % [sim.won, sim.time, sim.hp, sim.fingerprint()])
				if opt.has("perf"):
					print("Je Bild %.2f ms Rechnen, höchstens %d Zeichenaufrufe" % [perf[1] / perf[0], int(perf[2])])
				await snap("ende")
				get_tree().quit()
		return
	if sim.paused:
		if opt.has("auto"):
			await snap(("level%02d" % sim.player_level) if not sim.decision else "boss%d" % sim.bosses)
			hud.ask.hide()
			var had := sim.level.duplicate()
			Bots.choose(sim, opt.get("keep", "jedes 4."), opt.auto, auto_rng)
			var up := ""
			for i in Sim.KINDS:
				if sim.level[i] > had[i]:
					up = "l%d" % i
			chosen(up)
			return
		waited += delta
		if nags < NAG_AT.size() and waited > NAG_AT[nags]:
			hud.show_nag(randi())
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
			sim.step()
		for ev: Dictionary in sim.events:
			if ev.e == "chest":
				hud.show_chest(ev.rare, ev.text)
				sound(snd_chest[ev.rare])
			elif ev.e == "place":
				if ev.kind != Sim.ORT_BOSS:
					hud.show_banner(Sim.O_NAMES[ev.kind])
				if ev.kind == Sim.ORT_FRIEDHOF:
					sound(snd_chest[1])
			elif ev.e == "fuse":
				hud.show_banner("%s!" % Sim.T_NAMES[ev.kind])
				sound(snd_chest[3])
			elif ev.e == "eat":
				hud.show_banner("%s gefressen!" % Sim.T_NAMES[ev.kind])
			elif ev.e == "burp":
				hud.show_banner("Satt! Alle wieder draußen!")
			elif ev.e == "lid":
				hud.show_banner("Deckel drauf!")
			elif ev.e == "patched":
				hud.show_banner("Geflickt!")
			if ev.e == "wave":
				hud.show_banner(Sim.W_NAMES[sim.wave_kinds[sim.wave]])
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
					hud.show_decision()
				else:
					hud.open_shop()
			return

## Zählt mit, was in Runs passiert ist. Grundlage für spätere Freischaltungen.
func remember() -> void:
	const PATH := "user://statistik.json"
	var d := {}
	if FileAccess.file_exists(PATH):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if old is Dictionary:
			d = old
	var add := func(group: String, key: String) -> void:
		if not d.has(group):
			d[group] = {}
		d[group][key] = int(d[group].get(key, 0)) + 1
	add.call("runs", "gewonnen" if sim.won else "verloren")
	for i in sim.bosses:
		add.call("bosse", Sim.E_NAMES[[Sim.BOSS, Sim.DECKEL, Sim.SCHLEMMER][i % 3]])
	for m in sim.mixes:
		add.call("mischungen", Sim.T_NAMES[Sim.KNOCHEN + m])
	d["ruhm"] = int(d.get("ruhm", 0)) + sim.glory(sim.stopped)
	for i in Sim.KINDS:
		if sim.count[i] > 0:
			add.call("truppen", Sim.T_NAMES[i])
		if sim.raging(i):
			add.call("ausgerastet", Sim.T_NAMES[i])
	for f in sim.finds:
		add.call("fundstuecke", Sim.FINDS[f][0])
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(d, "\t"))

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
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_F11:
		toggle_fullscreen()

func toggle_fullscreen() -> void:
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
