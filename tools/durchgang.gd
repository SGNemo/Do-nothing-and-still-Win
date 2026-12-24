extends SceneTree
## Ein ganzer Weg am Stück mit Bildern: Kino, Einstellungen, Kartenwahl, Kampf, Pause, Ins Kino und weiter, Niederlage, Schlusstafel, Rückblick, zurück.
## tools/durchgang.sh <Ordner> stand=neu|alt lang=de|en [welt=western] [klein=1]. Gezeichnet wird nur, was gespeichert wird.

var opt := {"stand": "neu", "lang": "de", "ordner": "/tmp"}
var ort := ""
var m: Node
var nr := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	ort = opt.save + "/"
	_run()

func warte(sek: float) -> void:
	var bis := Time.get_ticks_msec() + int(sek * 1000.0)
	while Time.get_ticks_msec() < bis:
		await process_frame

func bild(was: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	nr += 1
	root.get_texture().get_image().save_jpg("%s/%02d-%s.jpg" % [opt.ordner, nr, was], 0.9)
	RenderingServer.render_loop_enabled = false

## Karten nehmen, bis so viele Level erreicht sind. Der Kampf läuft dabei schneller.
func spiele(bis_level: int, bilder := false) -> void:
	var ende := Time.get_ticks_msec() + 40000
	while m.sim.player_level < bis_level and not m.sim.over and Time.get_ticks_msec() < ende:
		m.speed = 12.0
		if m.sim.paused and m.hud.shop.visible:
			if bilder:
				await warte(0.8)
				await bild("karten-%d" % m.sim.player_level)
			m.hud.take_pressed.emit(m.sim.offer[0])
		await process_frame
	m.speed = 1.0

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ort))
	for f in ["spielstand.json", "spielstand.json.alt", "spielstand.json.neu", "lauf.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ort + f))
	var s := {"version": 1, "sprache": opt.lang, "ton": false}
	if opt.stand == "alt": # wie vor Runde 9
		s.merge({"ruhm": 777, "film": true, "zahlen": {"runs": 9, "siege": 1}, "welt": opt.get("welt", "suppe"), "stufe_frei": 1, "aufgaben": ["premiere"], "buch": {"truppen": ["skelett"], "bosse": ["umruehrer"]}})
	Save.write(ort + "spielstand.json", s)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await warte(1.5)
	await bild("kino")
	m.kino.settings_pressed.emit()
	await warte(0.6)
	await bild("einstellungen")
	m.pause.zurueck()
	m.kino.start_pressed.emit()
	await warte(3.0)
	if opt.has("klein"):
		m.toggle_small()
	await spiele(5, opt.stand == "neu" or opt.has("klein"))
	await warte(1.5)
	await bild("kampf")
	if not opt.has("klein"):
		m.pause_an() if m.has_method("pause_an") else m.hud.pause_pressed.emit()
		await warte(0.6)
		await bild("pause")
		m.pause._zeig("frage")
		await warte(0.5)
		await bild("frage")
		m.pause.kino.emit()
		await warte(2.5)
		await bild("kino-wartet")
		m.kino.resume_pressed.emit()
		await warte(3.0)
	await spiele(9)
	await bild("kampf-spaeter")
	if m.sim.paused:
		m.hud.take_pressed.emit(m.sim.offer[0])
	var ende := Time.get_ticks_msec() + 25000
	while not m.sim.over and Time.get_ticks_msec() < ende:
		if not m.sim.paused:
			m.sim._hurt_kettle(0, 1e6) # sonst dauert es je nach Lauf zu lange
		if m.sim.paused:
			m.hud.take_pressed.emit(m.sim.offer[0])
		m.speed = 4.0
		await process_frame
	m.speed = 1.0
	await warte(1.2)
	await bild("schlussbild")
	ende = Time.get_ticks_msec() + 20000
	while (m.hud.news.is_empty() or m.hud.szene) and Time.get_ticks_msec() < ende:
		await process_frame
	await warte(3.5)
	await bild("schlusstafel")
	if opt.has("klein"):
		m.toggle_small()
		await warte(0.5)
		await bild("wieder-gross")
	for b: Button in m.hud.result.find_children("*", "Button", true, false):
		if b.text == "Alle Zahlen":
			b.pressed.emit()
	await warte(0.6)
	await bild("zahlen")
	m.hud.result.kino_pressed.emit()
	await warte(3.0)
	await bild("zurueck-im-kino")
	for tafel: String in ["aufgaben", "buch", "relikte", "kessel", "stufe", "filme"]:
		m.kino.show_panel(tafel)
		await warte(0.7)
		await bild(tafel)
	print("Bilder: ", nr)
	quit()
