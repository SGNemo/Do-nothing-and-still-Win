class_name Ton
extends CanvasLayer
## Musik und Geräusche mit getrennter Lautstärke, dazu das kleine Fenster mit den Reglern.
## Liest nur mit, ändert nie das Ergebnis eines Runs. Dateien: ton/

signal changed # Lautstärke oder Ton an/aus, bitte sichern

const STUECKE: Array[String] = ["schleich", "loeffel", "mitternacht", "tour"] # das erste eröffnet, danach gemischt
const RUNDEN := 2 # so oft läuft ein Stück, dann ist Ruhe
const RUHE := Vector2(25.0, 45.0) # Sekunden Pause zwischen zwei Durchgängen
const LEISER := -9.0 # Musik, solange auf eine Entscheidung gewartet wird
## Geräusch: Mindestabstand in Sekunden, Streuung der Tonhöhe
const REGELN := {"gegner-platzt": [1.8, 0.12], "kessel-getroffen": [10.0, 0.06], "neue-truppe": [0.5, 0.08], "kiste": [2.0, 0.0]}
const NAMEN: Array[String] = ["level-up", "farbe", "neue-truppe", "gegner-platzt", "kiste", "kessel-getroffen", "ruelpser", "boss-kommt", "kessel-wartet", "gewonnen", "verloren"]

const SCHLAG := 0.5 # Sekunden je Schlag. Alle Stücke haben 120 Schläge pro Minute, der Kessel läuft danach

var an := true
var musik := 60
var geraeusche := 80
var nebenbei := false # kleines Fenster: nur das Wichtige
var farbe := false
var wartet := false # Karten oder Boss-Frage offen
var stumm_bis := 0.0 # Musik schweigt für Fanfare oder Boss, Sekunden seit Spielstart

var _uhr := 0.0
var _duck := 0.0
var _klang := {}
var _zuletzt := {}
var _stimmen: Array[AudioStreamPlayer] = []
var _band := AudioStreamPlayer.new()
var _stuecke: Array[AudioStreamSynchronized] = []
var _folge: Array[int] = [] # was als Nächstes drankommt
var _beide: AudioStreamSynchronized
var _bunt := 0.0 # 0 Grammofon, 1 volle Band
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
		_klang[n] = load("res://ton/%s.ogg" % n)
	for n in STUECKE:
		var beide := AudioStreamSynchronized.new()
		beide.stream_count = 2
		for i in 2:
			var s: AudioStreamOggVorbis = load("res://ton/musik-%s-%s.ogg" % [n, ["alt", "voll"][i]])
			s.loop = true
			beide.set_sync_stream(i, s)
		_stuecke.append(beide)
	_folge.append(0)
	_band.bus = "Musik"
	add_child(_band)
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

## Wie viele Schläge das laufende Stück schon hinter sich hat, passend zu dem, was man gerade hört. Unter 0: Es läuft keins.
func schlag() -> float:
	if not _band.playing or _ruhe > 0.0:
		return -1.0
	return maxf(0.0, _band.get_playback_position() + AudioServer.get_time_since_last_mix() - _verzug) / schlagdauer()

## Sekunden je Schlag des laufenden Stücks
func schlagdauer() -> float:
	return SCHLAG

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
				platz(4.0)
		"die":
			if not nebenbei and randf() < 0.4:
				spiel("gegner-platzt", -5.0)
		"kettle":
			if not nebenbei:
				spiel("kessel-getroffen")

## Jedes Stück einmal, dann neu gemischt, nie zweimal dasselbe hintereinander
func _naechstes() -> void:
	var vorher := _stuecke.find(_beide)
	if _folge.is_empty():
		_folge.assign(range(_stuecke.size()))
		_folge.shuffle()
		if _folge[0] == vorher:
			_folge.push_back(_folge.pop_front())
	_beide = _stuecke[_folge.pop_front()]
	_dauer = _beide.get_sync_stream(0).get_length()
	_band.stream = _beide

func _process(delta: float) -> void:
	_uhr += delta
	var ziel := 1.0
	if not an or musik == 0 or _uhr < stumm_bis:
		ziel = 0.0
	if _ruhe > 0.0:
		_ruhe -= delta
	elif not _band.playing:
		if ziel > 0.0:
			_spielt = 0.0
			_pegel = 0.0
			_naechstes()
			_band.play()
	else:
		_spielt += delta
		if _spielt > _dauer * RUNDEN - 3.0: # ausklingen lassen
			ziel = 0.0
			if _pegel <= 0.0:
				_band.stop()
				_ruhe = randf_range(RUHE.x, RUHE.y)
	_pegel = move_toward(_pegel, ziel, delta / (2.0 if ziel > 0.0 else 0.8 if _uhr < stumm_bis or not an else 2.5))
	_bunt = move_toward(_bunt, 1.0 if farbe else 0.0, delta / 0.6)
	if _band.playing:
		_duck = move_toward(_duck, LEISER if wartet else 0.0, delta * 18.0)
		_band.volume_db = linear_to_db(maxf(_pegel, 0.0001)) + _duck
		_beide.set_sync_stream_volume(0, linear_to_db(maxf(1.0 - _bunt, 0.0001)))
		_beide.set_sync_stream_volume(1, linear_to_db(maxf(_bunt, 0.0001)))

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
