extends SceneTree
## Spielt jeden Wechsel zwischen zwei Bildschirmen einmal durch, zum Filmen: tools/uebergaenge.sh <Ordner> [teil=kino,start,karten,pause,boss,akt,ende] [welt=western] [lang=en] [ruhig=1] [klein=1]
## Schreibt mit, bei welchem Bild welcher Wechsel beginnt, daraus macht das Skript je Wechsel einen Bogen mit Einzelbildern.

var main: Node
var opt := {"teil": "kino,start,karten,pause,boss,akt,ende"}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_los()

func warte(sek: float) -> void:
	await create_timer(sek).timeout

func jetzt(n: String) -> void:
	print("WECHSEL %d %s" % [Engine.get_frames_drawn(), n])

func _los() -> void:
	await process_frame
	var save: Save = main.save
	var kino: Kino = main.kino
	var hud: Hud = main.hud
	save.data.gesehen = Einstieg.TEXT.keys()
	save.data.ruhm = 1500
	save.data.zahlen.runs = 9
	save.data.zahlen.welle = 17
	save.data.welt = opt.get("welt", "suppe")
	for i in 13:
		save.data.aufgaben.append(Meta.TASKS[i].id)
	save.data.buch.truppen = Meta.T_IDS.slice(0, 7)
	save.data.buch.bosse = Meta.B_IDS.slice(0, 3)
	var rel: Array[int] = [0, 1, 5]
	save.set_relics(rel)
	for was_: String in save.data.angesehen:
		save.data.angesehen[was_] = save.stand(was_)
	main.opt.ohneduo = "1" # kein Film verrät ein Zusammenspiel
	main.opt.truppen = "3:3,4:2,9:1"
	if opt.has("ruhig"):
		Film.ruhig = true
	kino.open(save, false)
	var teile: PackedStringArray = opt.teil.split(",")
	await warte(1.0)
	if "kino" in teile:
		jetzt("kino-tafel-auf")
		kino.show_panel("relikte")
		await warte(1.2)
		jetzt("kino-tafel-zu")
		kino.close()
		await warte(1.0)
		kino.show_panel("aufgaben")
		await warte(1.0)
		jetzt("kino-reiter")
		kino.show_panel("aufgaben", 1)
		await warte(0.9)
		jetzt("kino-einstellungen-auf")
		kino.close()
		main.pause.einstellungen()
		await warte(1.0)
		jetzt("kino-einstellungen-zu")
		main.pause.zu()
		await warte(0.9)
	jetzt("start")
	main._vorhang(3)
	await warte(3.6)
	if opt.has("klein"):
		main.toggle_small()
	var sim: Sim = main.sim
	if "karten" in teile:
		jetzt("karte-nehmen")
		hud.take_pressed.emit(_karte(sim))
		await warte(1.2)
		while not sim.paused:
			sim.hp = sim.max_hp
			main.speed = 4.0
			if sim.player_level < 2:
				sim.earned += 0.5
			await process_frame
		main.speed = 1.0
		jetzt("karten-auf")
		await warte(1.4)
		hud.take_pressed.emit(_karte(sim))
		await warte(0.8)
	while sim.paused and not sim.decision:
		main.decide(_karte(sim))
	hud.shop.hide()
	main.world.bring_colour(true)
	if "pause" in teile:
		await warte(0.6)
		jetzt("pause-auf")
		main.pause_an()
		await warte(1.1)
		jetzt("pause-einstellungen")
		main.pause._zeig("einstellungen")
		await warte(1.0)
		jetzt("pause-zurueck")
		main.pause.zurueck()
		await warte(1.0)
		jetzt("pause-zu")
		main.pause_aus()
		await warte(1.0)
		jetzt("pause-ins-kino")
		main.pause_an()
		await warte(0.7)
		main.pause.kino.emit()
		await warte(1.8)
		jetzt("kino-weiterspielen")
		kino.resume_pressed.emit()
		await warte(1.8)
	if "boss" in teile:
		await _frei(sim)
		jetzt("boss")
		sim.wave_kinds[sim.wave] = Sim.W_BOSS1
		hud.titel.boss(sim, false)
		await warte(3.2)
	if "akt" in teile:
		sim.bosses = 1
		sim.decision = true
		sim.paused = true
		jetzt("boss-frage")
		main.world.schau = 0.0
		hud.show_decision()
		await warte(1.4)
		jetzt("akt")
		hud.ask_go.pressed.emit()
		await warte(4.2)
		await _frei(sim)
	if "ende" in teile:
		sim.wave_kinds[sim.wave] = Sim.W_GEMISCHT
		sim.kills = 640
		sim.time = 420.0
		sim.recent_hurt[1] = 60.0
		for d: Array in [[4, 900.0], [5, 520.0], [0, 90.0]]:
			sim.dealt[d[0]] = d[1]
		jetzt("ende")
		sim.over = true
		sim.hp = 0.0
		await warte(1.6)
		while not main.end_shown:
			await process_frame
		jetzt("tafel")
		await warte(3.4)
		jetzt("tafel-ins-kino")
		hud.result.kino_pressed.emit()
		await warte(1.8)
		jetzt("schluss")
	quit()

func _karte(sim: Sim) -> String:
	for id in sim.offer:
		if id[0] in ["s", "g"]:
			return id
	return sim.offer[0]

func _frei(sim: Sim) -> void:
	while sim.paused and not sim.decision:
		main.decide(_karte(sim))
		await process_frame
	hud_zu()

func hud_zu() -> void:
	main.hud.shop.hide()
