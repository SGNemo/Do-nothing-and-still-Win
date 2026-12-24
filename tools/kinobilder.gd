extends SceneTree
## Bilder von Kino, Tafeln und Schlusstafel ohne das ganze Spiel: tools/kinobilder.sh <Ordner> [was=kino,relikte,zettel,…] [stand=mitte|voll|neu] [lang=en]
## Dazu: laeufe (Rückblick), aus und abbruch (Schlusstafel anders ausgegangen), zahlen (Schlusstafel umgeblättert), viel (viel Neues), erster (nach dem ersten Run)
## Eine Bildfolge statt eines Standbilds: folge=<Anzahl> takt=<Sekunden zwischen zwei Bildern>

const ALLES := "kino,aufgaben,buch,relikte,kessel,filme,ende,sieg"
var opt := {"was": ALLES, "stand": "mitte", "lang": "de", "folge": "1", "takt": "0.05", "warte": "2.6"}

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
	var topf := ["alt", "druck", "suppe", "fondue"]
	for i in (Save.LAEUFE if voll else 5): # erfundene Runs, ihre Truppen ergeben weder Mischung noch Zusammenspiel
		var arten: Array = [[3, 4, 7, 9], [2, 6, 8, 11], [0, 4, 7], [1, 2, 5, 8], [3, 4, 9, 10]][i % 5]
		var karten: Array = arten.map(func(k: int) -> String: return "t%d" % k)
		var anteile: Array = arten.map(func(k: int) -> Array: return ["t%d" % k, 44 - 9 * arten.find(k)])
		s.data.laeufe.append({"welt": ["suppe", "western", "suppe", "krimi", "suppe"][i % 5], "topf": topf[i % 4], "stufe": i % 2, "welle": [14, 9, 23, 8, 6][i % 5], "wellen": 9 if i % 5 == 3 else 21,
			"bosse": [1, 1, 3, 1, 0][i % 5], "ende": [1, 2, 0, 0, 3][i % 5], "von": ["Der Deckel", "", "Kolosse", "", ""][i % 5], "kind": [5, 0, 2, 0, 0][i % 5], "ruhm": 90 + i * 37, "zeit": 420.0 + i * 61,
			"karten": karten + ["g%d" % (i + 3), "p%d" % i, "m%d" % (i % 8)], "werte": [2, i, 3, 0], "anteile": anteile + [["w", 6]]})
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
		if was in ["ende", "sieg", "aus", "abbruch", "zahlen", "viel", "erster"]:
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
		elif was == "laeufe":
			kino.show_panel("zettel", 1)
		elif not was in ["kino", "laeuft"]:
			kino.show_panel(was)
		await _bilder(was, func(d: float) -> void: kino.draw(d))
	quit()

func _ende(was: String) -> void:
	Sim.DUOS = 0.0 # kein Bild verrät ein Zusammenspiel
	var sim := Meta.new_sim(3, false, {"troops": [3, 4, 7, 9], "finds": range(8), "relics": [], "welt": opt.get("welt", "suppe")})
	while sim.wave < (4 if was == "erster" else 13) and not sim.over: # keine geheime Mischung nehmen
		if sim.paused:
			if sim.decision:
				sim.go_on()
				continue
			var frei: Array = sim.offer.filter(func(id: String) -> bool: return id[0] != "f")
			frei.sort_custom(func(x: String, y: String) -> bool: return x[0] in ["t", "l"] and not y[0] in ["t", "l"])
			if frei.is_empty() or sim.player_level % 5 == 0:
				sim.keep()
			else:
				sim.take(frei[0])
		sim.hp = sim.max_hp
		sim.step()
	sim.over = true
	sim.won = was in ["sieg", "viel"]
	if sim.won:
		sim.bosses = 3
		sim.wave = 21
	sim.hp = 0.0 if was in ["ende", "aus", "zahlen", "erster"] else sim.max_hp * 0.64
	if was == "aus": # an einem Boss gescheitert
		sim.recent_hurt.fill(0.0)
		sim.recent_frage.fill(0.0)
		sim.recent_hurt[sim.boss_kinds()[1]] = 100.0
		sim.boss = Sim.Unit.new()
		sim.boss.hp = 23.0
		sim.boss.max_hp = 100.0
	var layer := CanvasLayer.new()
	layer.layer = 6
	root.add_child(layer)
	var r := Ergebnis.new()
	r.theme = Ui.theme()
	layer.add_child(r)
	var news := {"ruhm": 214, "parts": [120, 60, 34, 0, 0], "tasks": ["masse", "gluehen"], "book": [[0, 4], [2, 3], [3, 0]], "beste": 17, "relikt": [3, 46]}
	if was == "viel":
		news.merge({"stufe": 1, "tasks": Meta.TASKS.slice(0, 9).map(func(t: Dictionary) -> String: return t.id), "book": range(9).map(func(i: int) -> Array: return [2, i]), "relikt": [3, 0], "raus": tr("Rollmops")}, true)
	elif was == "abbruch":
		news.merge({"tasks": [], "book": []}, true)
	elif was == "erster":
		news.merge({"erster": true, "beste": 0, "tasks": ["premiere"], "book": []}, true)
	r.open(sim, news)
	if was == "zahlen":
		r._umblaettern()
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
