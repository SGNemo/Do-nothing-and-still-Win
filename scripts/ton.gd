class_name Ton
extends CanvasLayer
## Musik und Geräusche mit getrennter Lautstärke, dazu das kleine Fenster mit den Reglern.
## Liest nur mit, ändert nie das Ergebnis eines Runs. Dateien: ton/

signal changed # Lautstärke oder Ton an/aus, bitte sichern

const STUECKE: Array[String] = ["schleich", "loeffel", "mitternacht", "tour"] # das erste eröffnet, danach gemischt
## Fertige Tracks aus ton/ki/, falls vorhanden, gemischt mit der eigenen Musik. Sie liegen nicht im Repo (siehe QUELLEN.md dort im Tonordner).
## Name: Stufen, 0 ist Grau. Sie haben einen echten Schluss und laufen einmal durch, das Tempo steht als Schlagliste daneben.
## Heißt ein Track wie ein eigenes Stück, ersetzt er es Stufe für Stufe.
const KI: Array[String] = ["grau", "party", "mambo", "finale"]
## Tracks für einen Anlass: das Kino, eine Welt (Kürzel aus Meta.WORLDS) oder ihr Boss. Mehrere wechseln sich ab. Fehlen alle, läuft dort die übliche Mischung weiter.
const ANLASS := {"kino": "kino", "boss": "suppeboss", "zug": "western", "saloon": "western", "zugboss": "westernboss", "krimi": "krimi", "krimiboss": "krimiboss"}
const FINALE := "finale" # beginnt sofort, wenn die letzte Stufe erreicht ist
const RUNDEN: Array[int] = [2, 1] # so oft läuft ein Stück grau und bunt, dann ist Ruhe
const RUHE := Vector2(25.0, 45.0) # Sekunden Pause zwischen zwei Durchgängen
const LEISER := -9.0 # Musik, solange auf eine Entscheidung gewartet wird
## Geräusch: Mindestabstand in Sekunden, Streuung der Tonhöhe. Gibt es mehrere Fassungen (ton/ki/<name>-1.ogg und weiter), kommt nie zweimal dieselbe hintereinander.
const REGELN := {"gegner-platzt": [1.8, 0.12], "kessel-getroffen": [10.0, 0.06], "neue-truppe": [0.5, 0.08], "kiste": [2.0, 0.0],
	"treffer": [0.0, 0.12], "wumms": [2.5, 0.08], "explosion": [0.8, 0.1], "karte": [0.15, 0.04]}
const NAMEN: Array[String] = ["level-up", "farbe", "neue-truppe", "gegner-platzt", "kiste", "kessel-getroffen", "ruelpser", "boss-kommt", "kessel-wartet", "gewonnen", "verloren"]
const NUR_KI: Array[String] = ["treffer", "wumms", "explosion", "karte"] # gibt es bisher nur in ton/ki/, ohne den Ordner bleiben sie still
const TREFFER_PAUSE := Vector2(1.2, 3.5) # Sekunden zwischen zwei gewöhnlichen Treffern. Das Gewühl läuft stundenlang, es soll nur angedeutet sein

## Schläge pro Minute je Stück: grau und bunt in Stufe 1, darüber gilt Schwung.FAKTOR. Jedes hat seinen eigenen Rhythmus, der Kessel läuft danach
const TEMPO := {"schleich": [132.0, 208.0], "loeffel": [150.0, 232.0], "mitternacht": [116.0, 184.0], "tour": [140.0, 240.0]}

var an := true
var musik := 60
var geraeusche := 80
var nebenbei := false # kleines Fenster: nur das Wichtige
var farbe := false
var stufe := 0 # 0 bis 3, siehe schwung.gd
var im_kino := false
var welt := "suppe" # Kürzel aus Meta.WORLDS
var boss := false # ein Boss steht auf der Bühne
var wartet := false # Karten oder Boss-Frage offen
var stumm_bis := 0.0 # Musik schweigt für Fanfare oder Boss, Sekunden seit Spielstart

var _uhr := 0.0
var _duck := 0.0
var _klang := {}
var _zuletzt := {}
var _letzte := {} # welche Fassung zuletzt kam
var _treffer := false # seit dem letzten Schlag der Musik hat jemand zugehauen
var _treffer_ab := 0.0
var _vor := 0.0
var _stimmen: Array[AudioStreamPlayer] = []
var _band := AudioStreamPlayer.new() # was gerade läuft
var _alt := AudioStreamPlayer.new() # was beim Wechsel zwischen Grau und Farbe verklingt
var _stuecke: Array = [] # je Stück fünf Dateien, grau und vier Stufen bunt, leer: fehlt
var _namen: Array[String] = []
var _listen: Array = [] # je Fassung die Zeiten der Schläge, leer bei festem Tempo
var _anlass := "" # was die Musik gerade bestimmt, leer: die übliche Mischung
var _halt := {} # geladene Fassungen: was läuft und was gleich gebraucht wird
var _bestellt: Array[String] = [] # lädt im Hintergrund
var _folge: Array[int] = [] # was als Nächstes drankommt
var _offen := -1 # ausgesucht, wartet noch auf seine Datei
var _offen_art := 0
var _stueck := -1
var _art := 0 # 0 Grammofon, 1 bis 4 die Band in ihren Stufen
var _takt := -1 # in welchem Takt das Stück gerade ist
var _blende := 0.6 # Sekunden, bis die alte Fassung weg ist
var _weg := 0.0 # 1 bis 0: wie viel vom alten noch zu hören ist
var _pegel := 0.0 # 0 still, 1 normal
var _dauer := 1.0
var _spielt := 0.0 # Sekunden im laufenden Durchgang
var _ruhe := 0.0
var _tafel := PanelContainer.new()
var _an_btn: Button
var film := Filmklang.new()
var _verzug := 0.0 # so spät kommt der Ton aus dem Lautsprecher

func _init() -> void:
	layer = 20

func _ready() -> void:
	for n: String in ["Musik", "Geraeusche"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in NAMEN:
		_klang[n] = _fassungen(n)
		if _klang[n].is_empty():
			_klang[n] = [load("res://ton/%s.ogg" % n)]
	for n in NUR_KI:
		_klang[n] = _fassungen(n)
	_laden()
	_offen = 0
	for p: AudioStreamPlayer in [_band, _alt]:
		p.bus = "Musik"
		add_child(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Geraeusche"
		add_child(p)
		_stimmen.append(p)
	add_child(film)
	_verzug = AudioServer.get_output_latency()
	_bauen()
	_stellen()

## Ausgesuchte Fassungen ohne geklärte Rechte, nicht im Repo
func _fassungen(n: String) -> Array:
	var alle := []
	while ResourceLoader.exists("res://ton/ki/%s-%d.ogg" % [n, alle.size() + 1]):
		alle.append(load("res://ton/ki/%s-%d.ogg" % [n, alle.size() + 1]))
	if alle.is_empty() and ResourceLoader.exists("res://ton/ki/%s.ogg" % n):
		alle.append(load("res://ton/ki/%s.ogg" % n))
	return alle

## Spielt ein Geräusch. Häufige haben einen Mindestabstand, sonst wird es bei vielen Gegnern zum Trommelfeuer.
func spiel(n: String, db := 0.0) -> void:
	if not an or geraeusche == 0 or _klang[n].is_empty():
		return
	var regel: Array = REGELN.get(n, [0.15, 0.0])
	var t := _uhr
	if t - _zuletzt.get(n, -99.0) < regel[0]:
		return
	_zuletzt[n] = t
	for p in _stimmen:
		if not p.playing:
			var satz: Array = _klang[n]
			var i := randi() % satz.size()
			if satz.size() > 1 and i == _letzte.get(n, -1):
				i = (i + 1 + randi() % (satz.size() - 1)) % satz.size()
			_letzte[n] = i
			p.stream = satz[i]
			p.volume_db = db
			p.pitch_scale = 1.0 + randf_range(-regel[1], regel[1])
			p.play()
			return

## Merkt sich nur, was da ist. Geladen wird erst, was gleich spielt.
func _laden() -> void:
	var da := func(n: String, i: int) -> bool: return ResourceLoader.exists("res://ton/ki/%s%d.ogg" % [n, i]) and FileAccess.file_exists("res://ton/ki/%s%d.json" % [n, i])
	for n: String in KI + STUECKE + ANLASS.keys():
		var satz: Array[String] = []
		var listen: Array = []
		for i in 5:
			var l := PackedFloat32Array()
			if da.call(n, i):
				satz.append("res://ton/ki/%s%d.ogg" % [n, i])
				l = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string("res://ton/ki/%s%d.json" % [n, i])))
			elif n in STUECKE and not da.call("grau" if i == 0 else "mambo" if n == "mitternacht" else n, i): # neben den Tracks kein eigenes Grau und kein zweiter Mambo
				satz.append("res://ton/musik-%s-%s.ogg" % [n, ["alt", "voll1", "voll2", "voll3", "voll4"][i]])
			else:
				satz.append("")
			listen.append(l)
		if satz.any(func(s: String) -> bool: return s != ""):
			_namen.append(n)
			_stuecke.append(satz)
			_listen.append(listen)

## Die Fassung, oder null, solange sie noch im Hintergrund lädt
func _hole(datei: String) -> AudioStreamOggVorbis:
	if _halt.has(datei):
		return _halt[datei]
	if not datei in _bestellt:
		_bestellt.append(datei)
		ResourceLoader.load_threaded_request(datei)
	if ResourceLoader.load_threaded_get_status(datei) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	_bestellt.erase(datei)
	var s: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(datei)
	s.loop = not datei.begins_with("res://ton/ki/")
	_halt[datei] = s
	return s

## Hält bereit, was als Nächstes kommen kann: die höhere Stufe und im grauen Spiel die Party
func _vorladen() -> void:
	var soll: Array[String] = [_stuecke[_stueck][_art]]
	if _art == 0 and _anlass == "" and "party" in _namen:
		soll.append(_stuecke[_namen.find("party")][1])
	elif _art == 0:
		soll.append(_stuecke[_stueck][1])
	elif _art < 4:
		soll.append(_stuecke[_namen.find(FINALE) if _art == 3 and _anlass == "" and FINALE in _namen else _stueck][_art + 1])
	for d: String in _bestellt.duplicate(): # Überholtes abholen, sonst bleibt es im Speicher
		if not d in soll and ResourceLoader.load_threaded_get_status(d) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_hole(d)
	for d: String in _halt.keys():
		if not d in soll:
			_halt.erase(d)
	for d in soll:
		if d != "":
			_hole(d)

func _ort() -> float:
	return maxf(0.0, _band.get_playback_position() + AudioServer.get_time_since_last_mix() - _verzug)

func _liste() -> PackedFloat32Array:
	return _listen[_stueck][_art] if _stueck >= 0 else PackedFloat32Array()

## Wie viele Schläge das laufende Stück schon hinter sich hat, passend zu dem, was man gerade hört. Unter 0: Es läuft keins.
func schlag() -> float:
	if not _band.playing or _ruhe > 0.0:
		return -1.0
	var l := _liste()
	if l.is_empty():
		return _ort() / schlagdauer()
	var i := clampi(l.bsearch(_ort(), false) - 1, 0, l.size() - 2) # gespielte Musik schwankt, deshalb die Liste
	return maxf(0.0, i + (_ort() - l[i]) / (l[i + 1] - l[i]))

## Sekunden je Schlag des laufenden Stücks
func schlagdauer() -> float:
	var l := _liste()
	if l.is_empty():
		return 60.0 / _tempo(_art)
	var i := clampi(l.bsearch(_ort(), false) - 3, 0, l.size() - 5)
	return (l[i + 4] - l[i]) / 4.0

func _tempo(art: int) -> float:
	var t: Array = TEMPO.get(_namen[maxi(_stueck, 0)], TEMPO.schleich)
	return t[0] if art == 0 else t[1] * Schwung.FAKTOR[art - 1]

## Macht der Musik für ein paar Sekunden Platz
func platz(sekunden: float) -> void:
	stumm_bis = _uhr + sekunden

## Ereignisse aus der Sim
func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"chest":
			spiel("kiste", -10.0 + 3.0 * ev.rare)
		"fuse":
			spiel("kiste")
		"hero":
			spiel("neue-truppe")
		"burp":
			spiel("ruelpser")
		"emerge":
			if Sim.is_boss(ev.kind):
				spiel("boss-kommt")
				if not _gibt(welt + "boss"): # sonst übernimmt gleich die Bossmusik
					platz(4.0)
		"die":
			if not nebenbei and randf() < 0.4:
				spiel("gegner-platzt", -5.0)
		"kettle":
			if not nebenbei:
				spiel("kessel-getroffen")
		"hurt":
			_treffer = _treffer or ev.src in Trick.NAHKAMPF
		"slam":
			if not nebenbei:
				spiel("wumms", -2.0)
		"blast", "boom":
			var r: float = ev.get("r", 3.0)
			if not nebenbei and (r >= 3.0 or _uhr - _zuletzt.get("explosion", -99.0) > 2.5): # viele kleine werden zum Geknatter
				spiel("explosion", clampf(remap(r, 1.5, 4.0, -8.0, -1.0), -8.0, -1.0))

## Gewöhnliche Treffer kommen auf den Schlag der Musik, so wie die Figuren zuhauen
func _hauen() -> void:
	var b := schlag()
	var vor := b + (_verzug + 0.02) / schlagdauer() if b >= 0.0 else 0.0
	var jetzt := b < 0.0 or fposmod(vor, 1.0) < fposmod(_vor, 1.0)
	_vor = vor
	if _treffer and jetzt:
		_treffer = false
		if not nebenbei and _uhr >= _treffer_ab:
			_treffer_ab = _uhr + randf_range(TREFFER_PAUSE.x, TREFFER_PAUSE.y)
			spiel("treffer")

func _gibt(anlass: String) -> bool:
	return _namen.any(func(n: String) -> bool: return ANLASS.get(n, "") == anlass)

## Welche Tracks zum Augenblick gehören
func _lage() -> String:
	if im_kino:
		return "kino" if _gibt("kino") else ""
	if boss and _gibt(welt + "boss"):
		return welt + "boss"
	return welt if _gibt(welt) else ""

func _anlass_wechsel(neu: String) -> void:
	_anlass = neu
	_folge.clear()
	_offen = -1
	_spielt = 0.0
	_ruhe = 1.6 if neu.ends_with("boss") else 0.4 # erst der Auftritt, dann die Kapelle
	if _band.playing:
		_tauschen(1.2)
		_band.stop()

func _passt(i: int, art: int) -> bool:
	return _stuecke[i][art] != "" and ANLASS.get(_namen[i], "") == _anlass

## Jedes passende Stück einmal, dann neu gemischt, möglichst nicht zweimal dasselbe hintereinander
func _waehlen(art: int) -> int:
	if art > 0 and _art == 0 and _anlass == "" and "party" in _namen: # mit der Farbe beginnt die Party
		return _namen.find("party")
	_folge = _folge.filter(_passt.bind(art))
	if _folge.is_empty():
		_folge.assign(range(_stuecke.size()).filter(_passt.bind(art)))
		_folge.shuffle()
		if _folge.size() > 1 and _folge[0] == _stueck:
			_folge.push_back(_folge.pop_front())
	return _folge.pop_front()

## Beginnt ein Stück bei Schlag 1. Falsch, solange die Datei noch lädt, dann im nächsten Bild noch einmal.
func _auflegen(blende := 0.0) -> bool:
	var art := 1 + stufe if farbe else 0
	if _offen < 0 or art != _offen_art or not _passt(_offen, art):
		_offen = _stueck if blende > 0.0 and _passt(_stueck, art) and not (art > 0 and _art == 0 and "party" in _namen and _anlass == "") else _waehlen(art)
		_offen_art = art
	var s := _hole(_stuecke[_offen][art])
	if s == null:
		return false
	if blende > 0.0:
		_tauschen(blende)
	_stueck = _offen
	_art = art
	_offen = -1
	_folge.erase(_stueck)
	_spielt = 0.0
	_takt = -1
	_band.stream = s
	_dauer = s.get_length()
	_band.pitch_scale = 1.0
	_band.play()
	_vorladen()
	return true

## Zwischen Grau und Farbe: Das Grammofon dreht hoch und die Band springt an, zurück läuft die Platte aus
func _wechsel() -> void:
	if _auflegen(0.6):
		_pegel = 1.0

func _tauschen(blende: float) -> void:
	var neu := _alt
	_alt = _band
	_band = neu
	_weg = 1.0
	_blende = blende

## Nächste Stufe: Am Taktanfang spielt die schnellere Fassung an derselben Stelle weiter
func _steigern() -> void:
	var takt := floori(schlag() / 4.0)
	var neu := takt != _takt and _takt >= 0
	_takt = takt
	if not neu or _art == 1 + stufe or _stuecke[_stueck][1 + stufe] == "" or _spielt > _dauer - 6.0:
		return
	if FINALE in _namen and _anlass == "" and 1 + stufe == _stuecke[0].size() - 1:
		_offen = _namen.find(FINALE)
		_offen_art = 1 + stufe
		_wechsel()
		return
	var s := _hole(_stuecke[_stueck][1 + stufe])
	if s == null: # nächster Takt
		return
	var wo := _band.get_playback_position() / _dauer
	_tauschen(0.12)
	_art = 1 + stufe
	_band.stream = s
	_dauer = s.get_length()
	_spielt = wo * _dauer
	_band.pitch_scale = 1.0
	_band.play(_spielt)
	_vorladen()

func _process(delta: float) -> void:
	_uhr += delta
	film.leise = nebenbei
	film.laufen(delta, an)
	_hauen()
	var ziel := 1.0
	if not an or musik == 0 or _uhr < stumm_bis:
		ziel = 0.0
	if _lage() != _anlass:
		_anlass_wechsel(_lage())
	if _ruhe > 0.0:
		_ruhe -= delta
		if farbe and _art == 0: # die Party wartet nicht auf die Pause
			_ruhe = 0.0
	elif not _band.playing and not _liste().is_empty() and _spielt > 1.0 and ziel > 0.0: # der Track ist zu Ende
		_spielt = 0.0
		_ruhe = 0.3 if boss and _anlass != "" else randf_range(RUHE.x, RUHE.y) # im Bosskampf geht es gleich von vorn los
	elif not _band.playing:
		if ziel > 0.0:
			_pegel = 1.0 if _auflegen() and boss and _anlass != "" else 0.0
	else:
		if farbe != (_art > 0):
			_wechsel()
		elif farbe:
			_steigern()
		_spielt += delta
		if _liste().is_empty() and _spielt > _dauer * RUNDEN[mini(_art, 1)] - 3.0: # ausklingen lassen
			ziel = 0.0
			if _pegel <= 0.0:
				_band.stop()
				_ruhe = randf_range(RUHE.x, RUHE.y)
	_pegel = move_toward(_pegel, ziel, delta / (2.0 if ziel > 0.0 else 0.8 if _uhr < stumm_bis or not an else 2.5))
	if _band.playing:
		_band.pitch_scale = film.leiern()
		_duck = move_toward(_duck, LEISER if wartet else 0.0, delta * 18.0)
		_band.volume_db = linear_to_db(maxf(_pegel, 0.0001)) + _duck - (film.staerke * 0.025 if _art == 0 else 0.0) # die grauen Stücke haben nur Mitten, der Filmklang hebt sie sonst heraus
	if _alt.playing:
		_weg = move_toward(_weg, 0.0, delta / _blende)
		_alt.volume_db = linear_to_db(maxf(_weg * _pegel, 0.0001)) + _duck
		if _blende > 0.3: # nur zwischen Grau und Farbe
			_alt.pitch_scale = lerpf(1.6 if _art > 0 else 0.4, 1.0, _weg)
		else:
			_alt.pitch_scale = film.leiern()
		if _weg <= 0.0:
			_alt.stop()

# ---------------------------------------------------------------- Regler

func setzen(ton: bool, m: int, g: int, f: int) -> void:
	an = ton
	musik = clampi(m, 0, 100)
	geraeusche = clampi(g, 0, 100)
	film.staerke = clampi(f, 0, 100)

func _stellen() -> void:
	for e: Array in [["Musik", musik], ["Geraeusche", geraeusche]]:
		var i := AudioServer.get_bus_index(e[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pow(e[1] / 100.0, 2.0), 0.0001)))
		AudioServer.set_bus_mute(i, not an or e[1] == 0)
	if _an_btn != null:
		_an_btn.text = knopf()

func knopf() -> String:
	return "Ton an" if an else "Ton aus"

func umschalten() -> void:
	an = not an
	_stellen()
	changed.emit()

func auf_zu() -> void:
	_tafel.visible = not _tafel.visible

func zu() -> void:
	_tafel.hide()

func _bauen() -> void:
	_tafel.theme = Ui.theme()
	add_child(_tafel)
	_tafel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tafel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tafel.offset_right = -16
	_tafel.offset_top = 62
	_tafel.hide()
	var v := Ui.rows(_tafel, 8)
	Ui.title(v, "Ton", 28)
	_regler(v, "Musik", musik, func(x: float) -> void: musik = int(x))
	_regler(v, "Geräusche", geraeusche, func(x: float) -> void: geraeusche = int(x)).drag_ended.connect(func(_c: bool) -> void: spiel("neue-truppe", 8.0))
	_regler(v, "Filmklang", film.staerke, func(x: float) -> void:
		film.staerke = int(x)
		film.stellen())
	var h := Ui.line(v, 8)
	_an_btn = Ui.button(h, knopf(), 16, umschalten)
	Ui.push(h)
	Ui.button(h, "Fertig", 16, zu)

func _regler(p: Node, text: String, wert: int, f: Callable) -> HSlider:
	var h := Ui.line(p, 12)
	Ui.label(h, text, 18).custom_minimum_size.x = 110
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(220, 34)
	s.max_value = 100
	s.step = 5
	s.value = wert
	s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", Ui.box(Ui.INK, Ui.PAPER, 8, 5))
	s.add_theme_stylebox_override("grabber_area", Ui.box(Ui.GOLD, Ui.INK, 8, 5))
	s.add_theme_stylebox_override("grabber_area_highlight", Ui.box(Ui.GOLD, Ui.INK, 8, 5))
	h.add_child(s)
	s.value_changed.connect(func(x: float) -> void:
		f.call(x)
		_stellen())
	s.drag_ended.connect(func(_c: bool) -> void: changed.emit())
	return s
