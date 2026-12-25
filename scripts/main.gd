extends Node
## Spielschleife. Ohne Eingabe läuft alles von selbst, nur Kaufpausen warten.
## Für Agenten: -- auto="ein Favorit" keep="jedes 4." seed=3 speed=8 shots=/pfad shotat=5,60 skip=1

const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const NAG_AT: Array[float] = [75.0, 240.0]

var sim: Sim
var world := World.new()
var hud := Hud.new()
var acc := 0.0
var speed := 1.0
var waited := 0.0
var nags := 0
var end_shown := false
var news := {} # was der Run gebracht hat, wartet auf das Ende des Schlussbilds
var focused := true
var ton := Ton.new()
# Automatik für Tests
var opt := {}
var kino := Kino.new()
var blende := Blende.new()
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
var pause := Pause.new()
var tasten := Tastatur.new()
var rad := 0.0 # angefangener Schritt am Mausrad
var zoom_ruhe := Timer.new()
var ungesichert := false # an den Einstellungen wurde gedreht
var versuch := false # nur der Kampf aus dammbruch.gd, ohne Kino, mit eigenem Spielstand
var mess := Messung.new() # F3 und F4, siehe messung.gd

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Texte.setup()
	versuch = OS.has_feature("dammbruch") or opt.has("dammbruch")
	save = Save.new(opt.get("save", "user://auto" if opt.has("auto") else "user://versuch" if versuch else "user://"))
	if versuch:
		_versuch_stand()
	set_language(opt.get("lang", save.data.sprache))
	ton.setzen(save.data.ton, int(save.data.musik), int(save.data.geraeusche), int(save.data.filmklang))
	Film.ruhig = save.data.ruhig
	Ui.gross = opt.schrift == "1" if opt.has("schrift") else save.data.schrift
	if save.data.vollbild and not opt.has("auto"):
		get_window().mode = Window.MODE_FULLSCREEN
	Film.staerke = clampi(int(opt.get("film", save.data.filmlook)), 0, 3) # Startoption film=0 bis 3
	process_mode = Node.PROCESS_MODE_ALWAYS # in der Pause steht der Baum, die Schleife hier und der Ton laufen weiter
	for n: Node in [world, hud, kino, blende]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(n)
	pause.lies = einstellung
	pause.setz = einstellen
	pause.hud = hud
	add_child(pause)
	tasten.bereich = _tasten_bereich
	tasten.name_ = _tasten_name
	tasten.anfang = _tasten_anfang
	tasten.grau = func() -> bool: return not in_kino and hud.farblos and not pause.offen()
	add_child(tasten)
	fenster = Fenster.new(get_window(), save.data.klein)
	mess.main = self
	add_child(mess)
	kino.hide()
	add_child(ton)
	hud.klein.sound_btn.text = ton.knopf()
	ton.changed.connect(_ton_changed)
	hud.take_pressed.connect(decide)
	hud.keep_pressed.connect(decide.bind("nichts"))
	hud.go_on_pressed.connect(_naechster_akt)
	hud.stop_pressed.connect(decide.bind("aufhören"))
	hud.redeal_pressed.connect(decide.bind("neu"))
	hud.pin_pressed.connect(func(id: String) -> void: decide("merk:" + id))
	hud.pause_pressed.connect(pause_an)
	pause.weiter.connect(pause_aus)
	pause.kino.connect(func() -> void:
		_szene(func() -> void: # die Blende schließt sich über der Pause, erst im Dunkeln wird aufgeräumt
			pause.zu(true)
			get_tree().paused = false
			to_kino()))
	pause.beenden.connect(func() -> void:
		pause_aus()
		sim.give_up())
	pause.zugemacht.connect(_sichern)
	zoom_ruhe.one_shot = true
	zoom_ruhe.timeout.connect(_sichern)
	add_child(zoom_ruhe)
	hud.result.merken_pressed.connect(func() -> void: save.merken(Save.zettel_von(sim)))
	hud.result.klang.connect(ton.spiel)
	hud.klopfer.klopft.connect(func() -> void: ton.spiel("kessel-wartet"))
	hud.result.kino_pressed.connect(_szene.bind(to_kino))
	hud.result.again_pressed.connect(func(same: bool) -> void: _vorhang(sim.seed_value if same else randi() % 1000000))
	hud.speed_pressed.connect(func() -> void:
		speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
		hud.speed_btn.text = tr("Tempo x%d") % int(speed))
	hud.sound_pressed.connect(ton.umschalten)
	hud.small_pressed.connect(toggle_small)
	hud.zoom_pressed.connect(zoomen)
	hud.klein.big_pressed.connect(toggle_small)
	hud.klein.size_pressed.connect(func() -> void:
		fenster.next_size()
		save.store())
	hud.klein.fenster = fenster
	blende.oeffnet.connect(func() -> void:
		if not in_kino and not hud.schluss.visible:
			blende.auf = hud.topf
		# die ersten Karten werden ausgeteilt, wenn man es sehen kann
		if sim != null and not in_kino and hud.shop.visible and sim.paused:
			hud.trick.fertig()
			hud.trick.austeilen(hud.card_row.get_children(), hud.topf, 0.2))
	kino.start_pressed.connect(func() -> void: _vorhang(randi() % 1000000))
	kino.resume_pressed.connect(func() -> void: # steht der Run noch da, geht es mit der Blende hinüber, sonst erst nach dem Vorspulen
		if sim != null and not sim.over and not run.is_empty():
			_szene(resume)
		else:
			resume())
	kino.finish_pressed.connect(func() -> void:
		quit_after = true
		resume())
	kino.settings_pressed.connect(pause.einstellungen)
	kino.klang.connect(func(n: String, db: float) -> void: ton.spiel(n, db))
	kino.quit_pressed.connect(func() -> void: get_tree().quit())
	_near()
	if opt.has("zufall"): # zum Vergleichen zweier Fassungen: jedes Bild kommt genau gleich wieder
		seed(int(opt.zufall))
	else:
		randomize()
	if opt.has("shotat"):
		for s: String in opt.shotat.split(","):
			shots.append(float(s))
	speed = float(opt.get("speed", "1"))
	if opt.has("auto"):
		if opt.has("topf") or opt.has("stufe") or opt.has("relikte"): # zum Ansehen: anderer Kessel, andere Vorstellung
			opt.load = {"troops": range(Sim.KINDS), "finds": range(Sim.FINDS.size()), "relics": range(Meta.RELICS.size()) if opt.has("relikte") else [], "pot": int(opt.get("topf", "0")), "stufe": int(opt.get("stufe", "0"))}
		new_run(int(opt.get("seed", str(randi() % 1000000))))
		waited = float(opt.get("waited", "0"))
		if opt.has("klein"): # gleich im kleinen Fenster starten
			toggle_small()
		if opt.has("messen") or opt.has("ab"): # -- auto=… ab=<Spielzeit> messen=<Sekunden>, vorspulen und dann nur die normale Einstellung messen
			while sim.time < float(opt.get("ab", "0")) and not sim.over:
				if sim.paused:
					if sim is Dammbruch:
						_automat()
					else:
						Bots.choose(sim, opt.get("keep", "jedes 4."), opt.auto, auto_rng)
				sim.step()
				sim.events.clear()
			_begin()
			world._warm_up() # der Kessel steht jetzt woanders, was am Start bereitlag, war nie im Bild
			if opt.has("leben"): # zum Ansehen: Kessel fast zerbrochen
				sim.hp = sim.max_hp * float(opt.leben)
			if opt.has("messen"):
				mess.run_once(float(opt.messen))
			else: # nur zum Ansehen einer späteren Stelle
				world.bring_colour(true)
				hud.shop.visible = sim.paused
	elif versuch:
		new_run(int(opt.get("seed", randi() % 1000000)))
	else:
		run = save.open_run()
		to_kino()

## Der Versuch rührt den richtigen Spielstand nicht an, übernimmt aber Lautstärke, Bild und Sprache daraus.
func _versuch_stand() -> void:
	var da := Save.read_json("user://" + Save.FILE)
	for was: String in ["sprache", "ton", "musik", "geraeusche", "filmklang", "filmlook", "ruhig", "vollbild", "schrift"]:
		if da.has(was):
			save.data[was] = da[was]
	save.data.gesehen = Einstieg.TEXT.keys()
	save.data.zahlen.runs = maxi(3, int(save.data.zahlen.runs))

## Kulisse wechseln, falls der Run in einer anderen Welt spielt als der letzte.
func _stage() -> void:
	var want: Script = FinsterWelt if sim is Finster else VolldampfWelt if sim is Volldampf else DammbruchWelt if sim is Dammbruch else WesternWelt if sim is Western else KrimiWelt if sim is Krimi else World
	if world.get_script() == want:
		return
	remove_child(world)
	world.queue_free()
	world = want.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	move_child(world, 0)
	_near()

func _near() -> void:
	world.near(fenster.on, float(opt.get("zoom", save.data.klein.zoom if fenster.on else save.data.zoom)))
	if opt.has("nah"): # für Clips: dicht heran, ohne Anzeige
		world.nah = float(opt.nah)
		hud.root.modulate.a = 0.0

func set_language(lang: String) -> void:
	var got := Texte.use(lang)
	if lang != "": # nur merken, was jemand gewählt hat
		save.data.sprache = got

func _ton_changed() -> void:
	save.data.ton = ton.an
	save.data.musik = ton.musik
	save.data.geraeusche = ton.geraeusche
	save.data.filmklang = ton.film.staerke
	save.store()
	hud.klein.sound_btn.text = ton.knopf()

# ---------------------------------------------------------------- Pause, Einstellungen, Tastatur

func pause_an() -> void:
	if in_kino or sim == null or fenster.on or blende.laeuft or busy or pause.offen():
		return
	Erklaerung.zu()
	get_tree().paused = true
	pause.pause(sim)

func pause_aus() -> void:
	pause.zu()
	get_tree().paused = false

## Werte für das Einstellungsfenster. Neue Einstellung: hier, in einstellen, in Save.fresh und eine Zeile in einstellungen.gd.
func einstellung(was: String) -> Variant:
	match was:
		"filmlook":
			return Film.staerke
		"vollbild":
			return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
		"klein":
			return clampi(int(save.data.klein.groesse), 0, 2)
		"sprache":
			return TranslationServer.get_locale().left(2)
		"ton":
			return bool(save.data.ton)
		"ruhig":
			return Film.ruhig
		"schrift":
			return Ui.gross
	return int(save.data[was])

func einstellen(was: String, wert: Variant) -> void:
	if einstellung(was) == wert:
		return
	ungesichert = true
	match was:
		"ton", "musik", "geraeusche", "filmklang":
			save.data[was] = wert
			ton.setzen(save.data.ton, int(save.data.musik), int(save.data.geraeusche), int(save.data.filmklang))
			hud.klein.sound_btn.text = ton.knopf()
			if was == "geraeusche":
				ton.probe()
		"filmlook":
			Film.staerke = wert
			save.data.filmlook = wert
		"ruhig":
			Film.ruhig = wert
			save.data.ruhig = wert
		"schrift":
			Ui.gross = wert
			save.data.schrift = wert
			Ui.nachziehen(get_tree().root)
			_neu_aufbauen()
		"vollbild":
			toggle_fullscreen()
		"klein":
			save.data.klein.groesse = wert
		"sprache":
			set_language(wert)
			_neu_aufbauen()

## Nach einem Wechsel von Sprache oder Schriftgröße
func _neu_aufbauen() -> void:
	if in_kino:
		kino.refresh()
	else:
		hud.neue_sprache()
	pause.neu.call_deferred() # der Knopf, der das ausgelöst hat, muss erst fertig werden

func _sichern() -> void:
	if ungesichert:
		ungesichert = false
		save.store()

## Wo die Tastatur gerade wählen darf, das Wichtigste zuerst
func _tasten_bereich() -> Array[Control]:
	if blende.laeuft or fenster.on or replaying:
		return []
	if pause.offen():
		return [pause.tafel]
	if in_kino:
		return [kino.board] if kino.open_panel != "" else [kino.root]
	if sim == null or hud.schluss.visible and not hud.schluss.fertig():
		return []
	if hud.result.visible:
		return [hud.result]
	if hud.ask.visible:
		return [hud.ask, hud.corner]
	if hud.shop.visible and sim.paused:
		return [hud.shop, hud.corner]
	return []

func _tasten_name() -> String:
	if pause.offen():
		return "pause:" + pause.seite
	if in_kino:
		return "kino:%s%d" % [kino.open_panel, kino.tab]
	return "ende" if hud.result.visible else "boss" if hud.ask.visible else "karten:%d" % sim.player_level

func _tasten_anfang() -> Control:
	if pause.offen():
		return pause.erster
	if in_kino:
		if kino.open_panel == "":
			return kino.spots.get("start")
		for c in tasten.alle([kino.board] as Array[Control]): # nicht beim Zurück-Knopf in der Kopfzeile anfangen
			if Tastatur.platz(c).get_center().y > Tastatur.platz(kino.board).position.y + 90.0:
				return c
		return null
	if hud.ask.visible:
		return hud.ask_go
	if hud.shop.visible and hud.card_row.get_child_count() > 0:
		return hud.card_row.get_child(0)
	return null

## Szenenwechsel mit der Irisblende. Das Spiel steht, bis sie wieder aufgeht.
func _szene(danach: Callable, titel := "", unter := "") -> void:
	if opt.has("auto"): # Tests und Bilderreihen brauchen keine Übergänge
		danach.call()
		return
	# nach dem Run schließt sich das Bild um den Kessel, und im Kino steht er wieder da
	var mitte := kino.focus() if in_kino else pause.saal.topf_mitte() if pause.saal != null else hud.result.topf_mitte() if hud.result.is_visible_in_tree() else get_viewport().get_visible_rect().size * 0.5
	blende.wechsel(mitte, danach, titel, unter)

## Nach einem Boss weiterspielen: Akt-Karte in der Blende, im Dunkeln wechselt die Umgebung.
func _naechster_akt() -> void:
	if blende.laeuft or not sim.decision:
		return
	var text := Titel.akt_text(sim)
	hud.ask_weg()
	blende.wechsel(hud.topf, func() -> void:
		decide("weiter")
		world.neuer_akt(sim.bosses), text[0], text[1], Titel.schatten(sim))

## Neuer Run: erst der Filmtitel auf einer Karte
func _vorhang(s: int) -> void:
	if versuch:
		_szene(new_run.bind(s))
		return
	var film: Dictionary = Meta.WORLDS[save.world()]
	var stufe := int(save.load_out().get("stufe", 0))
	_szene(new_run.bind(s), film.name, tr(film.genre) + (", " + tr(Meta.STUFEN[stufe].name) if stufe > 0 else ""))

## Ins Kino. Ein laufender Run bleibt stehen und wartet dort.
func to_kino() -> void:
	if versuch: # hier gibt es kein Kino, es geht einfach von vorn los
		new_run(randi() % 1000000)
		return
	if fenster.on:
		toggle_small()
	in_kino = true
	world.hide()
	hud.hide()
	kino.lauf = run.get("load", {})
	kino.open(save, not run.is_empty(), sim != null and sim.over and sim.hp <= 0.0)
	blende.auf = kino.focus()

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
	sim = Meta.new_sim(int(run.seed), false, run.load)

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
				if not opt.has("auto"):
					blende.oeffnen()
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
		_ when choice.begins_with("merk:"):
			return sim.pin(choice.substr(5))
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
		waited = 0.0
		ton.spiel("karte", -6.0)
		hud.open_shop()
	elif choice.begins_with("merk:"):
		hud.show_pins()
		ton.spiel("karte", -9.0)
	elif choice == "weiter":
		waited = 0.0
	elif choice != "aufhören":
		chosen(choice if choice != "nichts" else "")

## Neu erledigte Aufgaben gleich melden, verbucht werden sie am Ende des Runs.
func _announce() -> void:
	if versuch:
		return
	for id in save.fulfilled(sim):
		if not announced.has(id):
			announced.append(id)
			hud.show_task(id)
			return # die nächste beim nächsten Halt

func new_run(s: int) -> void:
	var load_out: Dictionary = opt.load if opt.has("load") else {} if opt.has("auto") and not opt.has("save") else save.load_out()
	if versuch:
		load_out = {"versuch": 1, "troops": range(Sim.KINDS), "finds": [], "relics": [], "pot": 0, "stufe": 0, "karten": 0, "welt": opt.get("welt", "suppe"), "varianten": Array(opt.get("varianten", "").split(","))} # varianten=0,2,1,... je Truppe
	if opt.has("welt"):
		load_out = load_out.duplicate()
		load_out.welt = opt.welt
	sim = Meta.new_sim(s, true, load_out)
	if opt.has("lieb") and sim is Dammbruch: # für Clips und Messungen: diese Truppe zuerst
		(sim as Dammbruch).lieb = int(opt.lieb)
		if not sim.offer.has("t" + opt.lieb):
			sim.offer[0] = "t" + opt.lieb
	run = {"id": "%d-%d" % [Time.get_unix_time_from_system(), s], "spiel": Save.game_version(), "seed": s, "load": load_out, "wahl": [], "ruhm": 0}
	save.store_run(run)
	announced.clear()
	print("Run gestartet, Seed ", s)
	Sim.DUOS = 0.0 if opt.has("ohneduo") or versuch else 1.0 # zum Vorführen, damit kein Clip ein Zusammenspiel verrät
	if opt.has("truppen"): # zum Ansehen: Start mit diesen Arten, "8:3" gleich auf Stufe 3
		for part: String in opt.truppen.split(","):
			var k := int(part.get_slice(":", 0))
			sim.level[k] = maxi(1, int(part.get_slice(":", 1))) if part.contains(":") else 1
			for i in 2:
				sim.count[k] += 1
				sim._add_troop(k)
	if opt.has("mix"): # zum Ansehen: Start mit fertigen Mischungen
		for m: String in opt.mix.split(","):
			for k: int in Sim.MIX[int(m)]:
				sim.count[k] = 3
			sim._fuse(int(m))
	if opt.has("karten"): # zum Ansehen: diese Karten liegen zuerst aus, etwa "g0,p1,m2"
		sim.offer.assign(opt.karten.split(","))
	if opt.has("hat"): # zum Ansehen: diese Karten schon genommen
		for id: String in opt.hat.split(","):
			sim._learn(id[0], Sim.num(id))
	if sim is Dammbruch and opt.has("art"): # Automat legt sich auf diese Truppe fest
		(sim as Dammbruch).lieb = int(opt.art)
	if sim is Dammbruch and opt.has("rausch"): # zum Ansehen: diese Truppen sind schon ausgerastet, "4,9"
		(sim as Dammbruch).zeig_rausch(opt.rausch.split(","), int(opt.get("wave", 9)) - 1)
	elif sim is Dammbruch and opt.has("zb"): # zum Ansehen: dieser Zwischenboss (1 bis 6), mit wave=3, 5, 10, 12, 17 oder 19
		(sim as Dammbruch).zeig_zb = int(opt.zb)
		sim.wave = int(opt.get("wave", 3)) - 1
	elif opt.has("wave"): # zum Ansehen: später einsteigen
		sim.wave = int(opt.wave) - 1
		sim.bosses = sim.wave / Sim.SECTION if not sim is Krimi else 0
		while sim.wave_kinds.size() <= sim.wave + 1:
			sim._plan_waves()
		sim.wave_left = 1.0
		sim.time = sim.wave * 95.0
		sim.player_level = sim.wave * 3 / 2
	if opt.has("bossleben"): # zum Ansehen: Bosse mit so viel weniger Leben
		for i in Sim.BOSS_HP.size():
			Sim.BOSS_HP[i] *= float(opt.bossleben)
			Western.BOSS_LIFE[i] *= float(opt.bossleben)
		for i in Dammbruch.BOSS_LEBEN.size():
			Dammbruch.BOSS_LEBEN[i] *= float(opt.bossleben)
		for i in 3:
			Volldampf.BOSS_ZUG[i] *= float(opt.bossleben)
			Finster.BOSS_NACHT[i] *= float(opt.bossleben)
		Krimi.BOSS_LIFE *= float(opt.bossleben)
	auto_rng.seed = s * 7919 + 13
	leave_kino()
	_begin()

func _begin() -> void:
	acc = 0.0
	waited = 0.0
	nags = 0
	end_shown = false
	news = {}
	hud.szene = false
	hud.titel.weg()
	hud.schluss.zu()
	_stage()
	world.start(sim)
	ton.film.anlaufen()
	if opt.has("akt"): # zum Ansehen: Umgebung eines späteren Akts, dahinter wie weit er ist (über 0 gleich ganz bunt), etwa akt=2,0.5
		world.ansicht = Vector2(float(opt.akt.split(",")[0]), float((opt.akt + ",0.5").split(",")[1]))
	if run.wahl.any(func(w: String) -> bool: return not w in ["nichts", "neu", "weiter", "aufhören"] and not w.begins_with("merk:")) or opt.has("karten"):
		world.bring_colour(true)
	hud.draw_grey(world)
	hud.einstieg.start(save if not opt.has("auto") or opt.has("save") else null)
	hud.start(sim)

func chosen(id: String, took := id != "") -> void:
	if took:
		if world.farbe_t < 0.0:
			ton.spiel("farbe")
		else:
			ton.spiel("karte")
		world.bring_colour()
	waited = 0.0
	hud.einstieg.genommen(took)
	_announce()
	hud.close_shop(tr("%s rastet aus!") % tr(sim.art_name(Sim.num(id))) if id != "" and id[0] == "l" and sim.raging(Sim.num(id)) and not sim is Dammbruch else "") # im neuen Kampf zeigt es der Starauftritt
	if sim.paused and not sim.decision and not sim.over: # "Anschreiben lassen": gleich die nächste Wahl
		hud.open_shop()

func _process(delta: float) -> void:
	if opt.has("ohneleiste"): # für Clips, die keine Truppen verraten sollen
		for c in hud.leiste:
			c.hide()
	if mess.active():
		mess.frame(delta)
	if opt.has("woerter") and Engine.get_process_frames() % 15 == 0:
		Texte.hunt(self)
	ton.nebenbei = fenster.on
	ton.farbe = not in_kino and world.farbe_t >= 0.7 # die Band setzt mit dem Platschen ein
	ton.stufe = Schwung.stufe(sim.player_level) if sim != null else 0
	if sim is Dammbruch:
		ton.stufe = 3 if sim.kipp else mini(ton.stufe, 1)
	ton.im_kino = in_kino
	if not run.is_empty(): # am Ende eines Runs bleibt die Musik in seiner Welt
		ton.welt = run.load.get("welt", "suppe")
	ton.boss = not in_kino and sim != null and sim.boss != null and not sim.over
	ton.wartet = not in_kino and sim != null and sim.paused or get_tree().paused
	if get_tree().paused: # alles steht, nur der Filter läuft weiter, damit man sieht, was man einstellt
		world.film.lauf(delta)
		pacing(false)
		return
	if in_kino:
		if not opt.has("auto"):
			pacing(false)
		kino.draw(delta)
		if replaying:
			_replay()
		return
	if not busy and not blende.haelt and not hud.titel.haelt and not Starauftritt.haelt_an():
		_advance(delta)
	var moving := not sim.paused and not sim.over and not hud.titel.haelt and not Starauftritt.haelt_an()
	world.pace = speed * Sim.PACE
	var before := Time.get_ticks_usec()
	world.kettle.takt = ton.schlag()
	world.kettle.beat_goal = ton.schlagdauer()
	world.draw(delta, clampf(acc / Sim.TICK, 0.0, 1.0), moving)
	mess.add(Messung.WELT, before)
	if opt.has("perf"): # Aufwand je Bild, ohne die Grafikkarte
		var used := (Time.get_ticks_usec() - before) / 1000.0
		perf[0] += 1.0
		perf[1] += used
		perf[2] = maxf(perf[2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	before = Time.get_ticks_usec()
	hud.zoom_ziel = world.zoom_ziel
	hud.draw(delta)
	if fenster.on:
		if fenster.update(delta):
			save.store()
		hud.klein.draw(delta)
	hud.durchscheinen(world, delta)
	hud.draw_grey(world)
	hud.topf = world.cam.unproject_position(world.kpos + Vector3(0, 2.0, 0))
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
		if news.is_empty():
			if world.schau > 0.0: # der letzte Boss fällt erst um
				return
			ton.spiel("gewonnen" if sim.won else "verloren")
			ton.platz(8.0)
			news = save.finish(sim, run.id)
			run = {}
			hud.ask.hide()
			hud.titel.weg()
			if sim.won or sim.hp <= 0.0:
				world.trick.finale(sim.won)
				hud.szene = true
			return
		if not end_shown and hud.szene and world.schau <= 0.0:
			if not hud.schluss.visible: # dieselbe Blende wie überall, um den Kessel zu und um ihn wieder auf
				var buehne := func() -> void:
					hud.schluss.open(world)
					world.hide()
					blende.auf = hud.schluss.topf_mitte()
				if opt.has("auto"):
					buehne.call()
				else:
					blende.wechsel(hud.topf, buehne)
					return
			if not hud.schluss.fertig():
				return
			if opt.has("auto"):
				await snap("schlussbild")
		if not end_shown and world.schau <= 0.0:
			end_shown = true
			hud.szene = false
			hud.show_end(news)
			if opt.has("auto"):
				print("Ende: Sieg=%s Zeit=%.1f Leben=%.1f Prüfwert=%s" % [sim.won, sim.time, sim.hp, sim.fingerprint()])
				if opt.has("perf"):
					print("Je Bild %.2f ms Rechnen, höchstens %d Zeichenaufrufe" % [perf[1] / perf[0], int(perf[2])])
				if opt.has("ausklang"): # zum Ansehen: die Schlusstafel erst ausfahren lassen
					busy = false
					await get_tree().create_timer(float(opt.ausklang)).timeout
				await snap("ende")
				get_tree().quit()
		return
	if sim.paused:
		if world.schau > 0.0: # erst fällt der Boss um
			return
		if hud.szene:
			hud.szene = false
			_announce()
			hud.show_decision()
		if waited < float(opt.get("zeig", "0")): # für Clips: Karten so lange stehen lassen
			waited += delta
			return
		if opt.has("auto"):
			waited = 0.0
			await snap(("level%02d" % sim.player_level) if not sim.decision else "boss%d" % sim.bosses)
			hud.ask.hide()
			var had := sim.level.duplicate()
			var bonus := sim.xp_bonus
			if sim is Dammbruch:
				_automat()
			else:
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
				hud.klopfer.los()
			nags += 1
		return
	if opt.has("skip"): # Für Screenshots: bis kurz vor das nächste Bild ohne Zeichnen vorspulen
		while not sim.paused and not sim.over and (shots.is_empty() or sim.time < shots[0] - 2.0):
			sim.step()
			sim.events.clear()
		if sim.paused or sim.over:
			acc = Sim.TICK
	if opt.has("auf") and int(sim.time / float(opt.auf)) > int(sim.time / float(opt.auf) - delta * speed * Sim.PACE / float(opt.auf)): # zum Ansehen: alle auf=8 Sekunden steigt jede Art eine Stufe
		for k in Sim.KINDS:
			sim.level[k] = mini(Sim.MAX_LEVEL, sim.level[k] + 1)
	acc += minf(delta, 0.25) * speed * Sim.PACE
	while acc >= Sim.TICK:
		acc -= Sim.TICK
		if not sim.paused and not sim.over:
			var before := Time.get_ticks_usec()
			sim.step()
			mess.add(Messung.SIM, before)
			mess.steps += 1
		var duos := sim.events.filter(func(ev: Dictionary) -> bool: return ev.e == "duo")
		var combos := sim.events.filter(func(ev: Dictionary) -> bool: return ev.e == "combo")
		if not duos.is_empty(): # beides zugleich wäre zu viel, und die Combo steht ohnehin schon auf der Karte
			hud.show_duo(duos[0].i)
		elif not combos.is_empty():
			hud.show_combos(combos)
		for ev: Dictionary in sim.events:
			if mess.active():
				mess.events.append(ev.e)
			var wart := world.wartet(ev) # manches kommt erst zum nächsten Schlag, dann auch sein Geräusch
			if wart > 0.0:
				world.trick.spaeter(wart, ton.ereignis.bind(ev))
			else:
				ton.ereignis(ev)
			if ev.e == "chest":
				hud.show_chest(ev.rare, ev.lines)
			elif ev.e == "place":
				if ev.kind != Sim.ORT_BOSS:
					hud.show_banner(sim.place_name(ev.kind))
			elif ev.e == "fuse":
				hud.show_banner("%s!" % tr(Sim.T_NAMES[ev.kind]))
			elif ev.e == "eat":
				hud.show_banner(tr("%s gefressen!") % tr(Sim.T_NAMES[ev.kind]))
			elif ev.e == "burp":
				hud.show_banner("Satt! Alle wieder draußen!")
			elif ev.e == "zb_kommt":
				Zwischenschild.zeig(hud, ev.art, speed)
				ton.spiel("boss-kommt", -4.0)
				ton.platz(2.5)
			elif ev.e in ["kippt", "aufdrehen"]:
				Starauftritt.zeig(hud, world, ev.kind, ev.rang, speed, not mess.active())
				ton.spiel("neue-truppe")
				ton.platz(1.6)
			elif ev.e == "dammbruch":
				Starauftritt.trifft()
			elif ev.e == "mauer_steht":
				hud.show_banner("Die Mauer steht noch! Jetzt kommt sie dicker.")
			elif ev.e == "mauer_faellt":
				hud.show_banner("Mauer gebrochen!" if (sim as Dammbruch).kipp else "Mauer ausgehalten!")
			elif ev.e == "lid":
				hud.show_banner("Deckel drauf!")
			elif ev.e == "patched":
				hud.show_banner("Geflickt!")
			elif ev.e == "vent":
				hud.show_banner("Überdruck!")
			elif ev.e == "mad":
				hud.show_banner(tr("%s ruft Verstärkung!") % tr(sim.enemy_name(ev.kind)))
			var line := sim.headline(ev)
			if not line.is_empty():
				hud.show_banner(line[0])
				if line[1] != "":
					ton.spiel(line[1])
			if ev.e == "wave":
				if sim.is_boss_wave():
					if not mess.active() or opt.has("titel"): # der Messlauf misst den Kampf
						hud.titel.boss(sim, save.in_book(3, Programm.boss_bild(sim, sim.wave_kinds[sim.wave] - Sim.W_BOSS1)), speed)
				else:
					hud.titel.welle(sim, speed)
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
				if sim.decision:
					ton.spiel("gewonnen", -4.0)
					ton.platz(6.0)
					hud.szene = true
				else:
					ton.spiel("level-up")
					hud.open_shop()
			return

## Testspieler im neuen Kampf: Passt keine Karte zu ihm, nimmt er nichts. Nach dem dritten Boss hört er auf.
func _automat() -> void:
	if (sim as Dammbruch).nimm():
		return
	if not sim.decision:
		sim.keep()
	elif sim.bosses < 3:
		sim.go_on()
	else:
		sim.stop()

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
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and save != null:
		_sichern()

## Näher heran (1), weiter weg (-1) oder zurück auf normal (0). Nur im Kampf, nie während einer Wahl. Ändert nichts am Run.
func zoomen(schritt: int) -> void:
	if not _im_kampf():
		return
	var ziel := 1.0 if schritt == 0 else clampf(snappedf(world.zoom_ziel - 0.1 * schritt, 0.1), World.ZOOM_NAH, World.ZOOM_WEIT)
	if ziel == world.zoom_ziel:
		return
	world.zoom_ziel = ziel
	var wo: Dictionary = save.data.klein if fenster.on else save.data
	wo.zoom = ziel
	ungesichert = true
	zoom_ruhe.start(1.0) # nicht bei jedem Rasten des Rads schreiben

func _im_kampf() -> bool:
	return not in_kino and not replaying and not blende.laeuft and not get_tree().paused and sim != null and not sim.paused and not sim.over

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _im_kampf():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rad += (event.factor if event.factor > 0.0 else 1.0) * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
			if absf(rad) >= 0.99: # ein Touchpad schickt viele kleine Stücke
				zoomen(int(signf(rad)))
				rad = 0.0
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_ESCAPE, KEY_P:
			if pause.offen():
				pause.zurueck()
			elif in_kino and event.keycode == KEY_ESCAPE and not blende.laeuft and not replaying:
				pause.einstellungen()
			else:
				pause_an()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_karte_waehlen(event.keycode - KEY_1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: # Schlussbild und Bossvorstellung abkürzen, wie mit einem Klick
			if not in_kino and not get_tree().paused:
				hud.schluss.kurz()
				hud.titel.kurz()
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			zoomen(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoomen(-1)
		KEY_0, KEY_KP_0:
			zoomen(0)
		KEY_F11:
			toggle_fullscreen()
		KEY_F9:
			toggle_small()
		KEY_F3:
			mess.toggle()
		KEY_F4:
			mess.run_all(8.0)

## Zahl auf der Tastatur: erst wählen, dieselbe Zahl noch einmal nimmt die Karte
func _karte_waehlen(i: int) -> void:
	if not _tasten_bereich().has(hud.shop) or i >= hud.card_row.get_child_count():
		return
	var b := hud.card_row.get_child(i) as Button
	if tasten.aktiv and tasten.wahl == b and not b.disabled:
		b.pressed.emit()
	elif not b.disabled:
		tasten.geh_zu(b)

## Kleines Fenster in der Ecke und zurück
func toggle_small() -> void:
	if get_tree().paused:
		pause_aus()
	if fenster.on:
		fenster.leave()
	elif not in_kino and sim != null:
		fenster.enter()
		save.store()
	hud.set_small(fenster.on)
	_near()

func toggle_fullscreen() -> void:
	if fenster.on: # aus dem kleinen Fenster immer ins Vollbild
		toggle_small()
		if fenster.before.mode == Window.MODE_FULLSCREEN:
			return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	save.data.vollbild = not full
	if pause.offen(): # F11, während das Fenster mit dem Schalter offen ist
		ungesichert = true
		pause.neu.call_deferred()
	else:
		save.store()
