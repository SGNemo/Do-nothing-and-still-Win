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
## Tracks für einen Anlass. Fehlt einer, läuft dort die übliche Mischung weiter.
const ANLASS: Array[String] = ["kino", "boss", "zug", "zugboss"]
const FINALE := "finale" # beginnt sofort, wenn die letzte Stufe erreicht ist
const RUNDEN: Array[int] = [2, 1] # so oft läuft ein Stück grau und bunt, dann ist Ruhe
const RUHE := Vector2(25.0, 45.0) # Sekunden Pause zwischen zwei Durchgängen
const LEISER := -9.0 # Musik, solange auf eine Entscheidung gewartet wird
## Geräusch: Mindestabstand in Sekunden, Streuung der Tonhöhe
const REGELN := {"gegner-platzt": [1.8, 0.12], "kessel-getroffen": [10.0, 0.06], "neue-truppe": [0.5, 0.08], "kiste": [2.0, 0.0]}
const NAMEN: Array[String] = ["level-up", "farbe", "neue-truppe", "gegner-platzt", "kiste", "kessel-getroffen", "ruelpser", "boss-kommt", "kessel-wartet", "gewonnen", "verloren"]

## Schläge pro Minute je Stück: grau und bunt in Stufe 1, darüber gilt Schwung.FAKTOR. Jedes hat seinen eigenen Rhythmus, der Kessel läuft danach
const TEMPO := {"schleich": [132.0, 208.0], "loeffel": [150.0, 232.0], "mitternacht": [116.0, 184.0], "tour": [140.0, 240.0]}

var an := true
var musik := 60
var geraeusche := 80
var nebenbei := false # kleines Fenster: nur das Wichtige
var farbe := false
var stufe := 0 # 0 bis 3, siehe schwung.gd
var im_kino := false
var western := false # Welt 2
var boss := false # ein Boss steht auf der Bühne
var wartet := false # Karten oder Boss-Frage offen
var stumm_bis := 0.0 # Musik schweigt für Fanfare oder Boss, Sekunden seit Spielstart

var _uhr := 0.0
var _duck := 0.0
var _klang := {}
var _zuletzt := {}
var _stimmen: Array[AudioStreamPlayer] = []
var _band := AudioStreamPlayer.new() # was gerade läuft
var _alt := AudioStreamPlayer.new() # was beim Wechsel zwischen Grau und Farbe verklingt
var _stuecke: Array = [] # je Stück fünf Fassungen, grau und vier Stufen bunt, null fehlt
var _namen: Array[String] = []
var _listen: Array = [] # je Fassung die Zeiten der Schläge, leer bei festem Tempo
var _anlass := "" # was die Musik gerade bestimmt, leer: die übliche Mischung
var _folge: Array[int] = [] # was als Nächstes drankommt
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
var _verzug := 0.0 # so spät kommt der Ton aus dem Lautsprecher

func _init() -> void:
	layer = 20

func _ready() -> void:
	for n: String in ["Musik", "Geraeusche"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in NAMEN:
		var ki := "res://ton/ki/%s.ogg" % n # ausgesuchte Fassung ohne geklärte Rechte, nicht im Repo
		_klang[n] = load(ki if ResourceLoader.exists(ki) else "res://ton/%s.ogg" % n)
	_laden()
	_folge.append(0)
	for p: AudioStreamPlayer in [_band, _alt]:
		p.bus = "Musik"
		add_child(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Geraeusche"
		add_child(p)
		_stimmen.append(p)
	_verzug = AudioServer.get_output_latency()
	_bauen()
	_stellen()

## Spielt ein Geräusch. Häufige haben einen Mindestabstand, sonst wird es bei vielen Gegnern zum Trommelfeuer.
func spiel(n: String, db := 0.0) -> void:
	if not an or geraeusche == 0:
		return
	var regel: Array = REGELN.get(n, [0.15, 0.0])
	var t := _uhr
	if t - _zuletzt.get(n, -99.0) < regel[0]:
		return
	_zuletzt[n] = t
	for p in _stimmen:
		if not p.playing:
			p.stream = _klang[n]
			p.volume_db = db
			p.pitch_scale = 1.0 + randf_range(-regel[1], regel[1])
			p.play()
			return

func _laden() -> void:
	for n: String in KI + STUECKE + ANLASS:
		if n == "mitternacht" and "mambo" in _namen: # ein Mambo reicht
			continue
		var satz: Array = []
		var listen: Array = []
		for i in 5:
			var s: AudioStreamOggVorbis = null
			var l := PackedFloat32Array()
			var ki := "res://ton/ki/%s%d" % [n, i]
			if ResourceLoader.exists(ki + ".ogg") and FileAccess.file_exists(ki + ".json"):
				s = load(ki + ".ogg")
				s.loop = false
				l = PackedFloat32Array(JSON.parse_string(FileAccess.get_file_as_string(ki + ".json")))
			elif n in STUECKE:
				s = load("res://ton/musik-%s-%s.ogg" % [n, ["alt", "voll1", "voll2", "voll3", "voll4"][i]])
				s.loop = true
			satz.append(s)
			listen.append(l)
		if satz.any(func(s: AudioStreamOggVorbis) -> bool: return s != null):
			_namen.append(n)
			_stuecke.append(satz)
			_listen.append(listen)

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
				if not "boss" in _namen: # sonst übernimmt gleich die Bossmusik
					platz(4.0)
		"die":
			if not nebenbei and randf() < 0.4:
				spiel("gegner-platzt", -5.0)
		"kettle":
			if not nebenbei:
				spiel("kessel-getroffen")

## Welcher Track zum Augenblick gehört
func _lage() -> String:
	var n := ""
	if im_kino:
		n = "kino"
	elif boss:
		n = "zugboss" if western else "boss"
	elif western:
		n = "zug"
	return n if n in _namen else "zug" if n == "zugboss" and "zug" in _namen else ""

func _anlass_wechsel(neu: String) -> void:
	_anlass = neu
	_folge.clear()
	_spielt = 0.0
	_ruhe = 1.6 if neu in ["boss", "zugboss"] else 0.4 # erst der Auftritt, dann die Kapelle
	if _band.playing:
		_tauschen(1.2)
		_band.stop()

## Jedes passende Stück einmal, dann neu gemischt, möglichst nicht zweimal dasselbe hintereinander
func _naechstes() -> void:
	_art = 1 + stufe if farbe else 0
	var passt := func(i: int) -> bool: return _stuecke[i][_art] != null and (_namen[i] == _anlass if _anlass != "" else not _namen[i] in ANLASS)
	_folge = _folge.filter(passt)
	if _folge.is_empty():
		_folge.assign(range(_stuecke.size()).filter(passt))
		_folge.shuffle()
		if _folge.size() > 1 and _folge[0] == _stueck:
			_folge.push_back(_folge.pop_front())
	_stueck = _folge.pop_front()
	_auflegen()

## Beginnt die passende Fassung bei Schlag 1
func _auflegen() -> void:
	_art = 1 + stufe if farbe else 0
	if _stuecke[_stueck][_art] == null:
		_naechstes()
		return
	_spielt = 0.0
	_takt = -1
	_band.stream = _stuecke[_stueck][_art]
	_dauer = _band.stream.get_length()
	_band.pitch_scale = 1.0
	_band.play()

## Zwischen Grau und Farbe, im selben Stück: Das Grammofon dreht hoch und die Band springt an, zurück läuft die Platte aus
func _wechsel() -> void:
	if farbe and _art == 0:
		_zur_farbe()
	_tauschen(0.6)
	_auflegen()
	_pegel = 1.0

func _zur_farbe() -> void:
	if "party" in _namen and _anlass == "":
		_folge.assign([_namen.find("party")])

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
	if not neu or _art == 1 + stufe or _stuecke[_stueck][1 + stufe] == null or _spielt > _dauer - 6.0:
		return
	if FINALE in _namen and _anlass == "" and 1 + stufe == _stuecke[0].size() - 1:
		_stueck = _namen.find(FINALE)
		_folge.erase(_stueck)
		_wechsel()
		return
	var wo := _band.get_playback_position() / _dauer
	_tauschen(0.12)
	_art = 1 + stufe
	_band.stream = _stuecke[_stueck][_art]
	_dauer = _band.stream.get_length()
	_spielt = wo * _dauer
	_band.pitch_scale = 1.0
	_band.play(_spielt)

func _process(delta: float) -> void:
	_uhr += delta
	var ziel := 1.0
	if not an or musik == 0 or _uhr < stumm_bis:
		ziel = 0.0
	if _lage() != _anlass:
		_anlass_wechsel(_lage())
	if _ruhe > 0.0:
		_ruhe -= delta
		if farbe and _art == 0: # die Party wartet nicht auf die Pause
			_ruhe = 0.0
			_zur_farbe()
	elif not _band.playing and not _liste().is_empty() and _spielt > 1.0 and ziel > 0.0: # der Track ist zu Ende
		_spielt = 0.0
		_ruhe = 0.3 if boss and _anlass != "" else randf_range(RUHE.x, RUHE.y) # im Bosskampf geht es gleich von vorn los
	elif not _band.playing:
		if ziel > 0.0:
			_naechstes()
			_pegel = 1.0 if boss and _anlass != "" else 0.0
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
		_duck = move_toward(_duck, LEISER if wartet else 0.0, delta * 18.0)
		_band.volume_db = linear_to_db(maxf(_pegel, 0.0001)) + _duck
	if _alt.playing:
		_weg = move_toward(_weg, 0.0, delta / _blende)
		_alt.volume_db = linear_to_db(maxf(_weg * _pegel, 0.0001)) + _duck
		if _blende > 0.3: # nur zwischen Grau und Farbe
			_alt.pitch_scale = lerpf(1.6 if _art > 0 else 0.4, 1.0, _weg)
		if _weg <= 0.0:
			_alt.stop()

# ---------------------------------------------------------------- Regler

func setzen(ton: bool, m: int, g: int) -> void:
	an = ton
	musik = clampi(m, 0, 100)
	geraeusche = clampi(g, 0, 100)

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
