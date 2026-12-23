extends SceneTree
## Bilder von Kino, Tafeln und Schlusstafel ohne das ganze Spiel: tools/kinobilder.sh <Ordner> [was=kino,relikte,zettel,…] [stand=mitte|voll|neu] [lang=en]
## Eine Bildfolge statt eines Standbilds: folge=<Anzahl> takt=<Sekunden zwischen zwei Bildern>

const ALLES := "kino,aufgaben,buch,relikte,kessel,filme,ende,sieg"
var opt := {"was": ALLES, "stand": "mitte", "lang": "de", "folge": "1", "takt": "0.05", "warte": "1.4"}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
		else:
			opt.ordner = a
	_run()

## Spielstände ohne eine einzige geheime Mischung, die sollen auf Bildern nie auftauchen.
func _stand() -> Save:
	var dir := "user://kinobilder/"
	for f in ["spielstand.json", "spielstand.json.alt", "spielstand.json.neu"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + f))
	var s := Save.new(dir)
	if opt.stand == "neu":
		return s
	var voll: bool = opt.stand == "voll"
	s.data.gesehen = Einstieg.TEXT.keys()
	s.data.ruhm = 9000 if voll else 1500
	s.data.stufe_frei = 3 if voll else 1
	s.data.stufe = s.data.stufe_frei
	s.data.zahlen.runs = 40 if voll else 9
	s.data.zahlen.siege = 12 if voll else 2
	s.data.zahlen.stempel = {"alt": 2, "druck": 1}
	var n := Meta.TASKS.size() if voll else 13
	s.data.aufgaben = []
	for i in n:
		s.data.aufgaben.append(Meta.TASKS[i].id)
	s.data.buch.truppen = Meta.T_IDS.slice(0, 12 if voll else 7)
	s.data.buch.fundstuecke = Meta.F_IDS.slice(0, 16 if voll else 9)
	s.data.buch.zusammenspiele = Duo.IDS.slice(0, 12 if voll else 4)
	s.data.zettel = [{"karten": ["t10", "t1", "t2", "g1", "g9", "p2", "m3"], "werte": [2, 5, 1, 0], "welle": 21, "sieg": true},
		{"karten": ["t0", "t8", "t9", "t3", "g3"], "werte": [0, 3, 4, 1], "welle": 14, "sieg": false}]
	s.data.zettel_an = 0
	s.data.buch.bosse = Meta.B_IDS.slice(0, 7 if voll else 3)
	var rel: Array[int] = []
	for i: int in (range(15) if voll else [0, 1, 5, 6, 10]):
		rel.append(i)
	s.set_relics(rel)
	s.store()
	return s

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(opt.ordner)
	Texte.setup()
	Texte.use(opt.lang)
	var s := _stand()
	var kino := Kino.new()
	root.add_child(kino)
	await process_frame
	for was: String in opt.was.split(","):
		if was in ["ende", "sieg"]:
			kino.hide()
			await _ende(was)
			continue
		kino.open(s, was == "laeuft")
		if was == "kauf": # ein Relikt kaufen, am besten als Bildfolge
			kino.show_panel("relikte")
			await create_timer(1.0).timeout
			s.toggle_relic(7)
			kino.bought = 7
			kino.refresh()
			kino.bought = -1
		elif not was in ["kino", "laeuft"]:
			kino.show_panel(was)
		await _bilder(was, func(d: float) -> void: kino.draw(d))
	quit()

func _ende(was: String) -> void:
	var sim := Sim.new(3)
	while sim.wave < 5 and not sim.over: # keine geheime Mischung nehmen
		if sim.paused:
			var frei: Array = sim.offer.filter(func(id: String) -> bool: return id[0] != "f")
			frei.sort_custom(func(x: String, y: String) -> bool: return x[0] == "t" and y[0] != "t")
			if frei.is_empty():
				sim.keep()
			else:
				sim.take(frei[0])
		sim.hp = sim.max_hp
		sim.step()
	sim.over = true
	sim.won = was == "sieg"
	sim.hp = 50.0 if sim.won else 0.0
	var layer := CanvasLayer.new()
	layer.layer = 6
	root.add_child(layer)
	var r := Ergebnis.new()
	r.theme = Ui.theme()
	layer.add_child(r)
	r.open(sim, {"ruhm": 214, "parts": [120, 60, 34, 0, 0], "tasks": ["masse", "gluehen"], "book": [[0, 4], [2, 3], [3, 0]]})
	await _bilder(was, func(_d: float) -> void: pass)
	layer.queue_free()

func _bilder(name_: String, zeichne: Callable) -> void:
	var n := int(opt.folge)
	var bis := float(opt.takt) if n > 1 else float(opt.warte)
	for i in n:
		var t := 0.0
		while t < bis:
			await process_frame
			var d := root.get_process_delta_time()
			t += d
			zeichne.call(d)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s%s.png" % [opt.ordner, name_, "" if n == 1 else "-%02d" % i])
