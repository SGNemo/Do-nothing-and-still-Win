class_name Filmklang
extends Node
## Lässt Musik und Geräusche klingen wie von einer Lichttonspur der 1930er: weniger Tiefe und Höhe, warme Mitte, leichte Sättigung,
## fast einkanalig, die Musik leiert ein wenig. Dazu selten ein Staubknacken und am Anfang eines Films kurz der Projektor.
## Geräusche werden nur halb so stark bearbeitet, sie müssen klar bleiben. Bei staerke 0 ist alles aus dem Weg.
## Anhören und messen: tools/filmklang.gd

const PROJEKTOR := 9.0 # Sekunden, bis der Projektor nach dem Start eines Films verklungen ist
const KNACKEN := Vector2(1.5, 7.0) # Sekunden zwischen zwei Knacksern
## Was die Bearbeitung an Lautheit kostet oder bringt, bei halber und voller Stärke. Gemessen, damit der Regler nur die Farbe ändert
const AUSGLEICH := {"Musik": [-1.0, 0.9], "Geraeusche": [-1.4, -1.2]}

var staerke := 100 # 0 bis 100
var leise := false # kleines Fenster: kein Projektor, kein Knacken

var _t := 0.0
var _bis := 0.0
var _knack_ab := 3.0
var _surren := AudioStreamPlayer.new()
var _staub := AudioStreamPlayer.new()
var _knackser: Array[AudioStream] = []

func _ready() -> void:
	for n: String in ["Musik", "Geraeusche"]:
		var b := AudioServer.get_bus_index(n)
		var eq := AudioEffectEQ6.new()
		var satt := AudioEffectDistortion.new()
		satt.mode = AudioEffectDistortion.MODE_ATAN
		satt.keep_hf_hz = 20000.0
		for e: AudioEffect in [AudioEffectHighPassFilter.new(), satt, AudioEffectLowPassFilter.new(), eq, AudioEffectStereoEnhance.new(), AudioEffectAmplify.new()]:
			AudioServer.add_bus_effect(b, e)
	for i in 4:
		_knackser.append(load("res://ton/film-knacken-%d.ogg" % (i + 1)))
	var s: AudioStreamOggVorbis = load("res://ton/film-projektor.ogg")
	s.loop = true
	_surren.stream = s
	_surren.bus = "Geraeusche"
	_staub.bus = "Musik"
	add_child(_surren)
	add_child(_staub)
	stellen()

## Nach jeder Änderung der Stärke rufen
func stellen() -> void:
	var k := staerke / 100.0
	for n: String in ["Musik", "Geraeusche"]:
		var b := AudioServer.get_bus_index(n)
		var q := k if n == "Musik" else k * 0.5
		var hoch: AudioEffectHighPassFilter = AudioServer.get_bus_effect(b, 0)
		hoch.cutoff_hz = 20.0 * pow(6.0, q)
		var satt: AudioEffectDistortion = AudioServer.get_bus_effect(b, 1)
		satt.drive = 0.45 * q
		var m := pow(10.0, satt.drive * satt.drive * 3.0) - 0.999 # so rechnet Godot die Sättigung, leise Stellen sollen gleich laut bleiben
		satt.post_gain = linear_to_db((1.0 + satt.drive * 8.0) * atan(m) / m)
		var tief: AudioEffectLowPassFilter = AudioServer.get_bus_effect(b, 2)
		tief.cutoff_hz = 20000.0 * pow(0.25, q)
		var eq: AudioEffectEQ6 = AudioServer.get_bus_effect(b, 3)
		eq.set_band_gain_db(2, 0.5 * q)
		eq.set_band_gain_db(3, 2.0 * q)
		eq.set_band_gain_db(4, 1.0 * q)
		var breit: AudioEffectStereoEnhance = AudioServer.get_bus_effect(b, 4)
		breit.pan_pullout = 1.0 - 0.85 * k
		var laut: AudioEffectAmplify = AudioServer.get_bus_effect(b, 5)
		var a: Array = AUSGLEICH[n]
		laut.volume_db = lerpf(0.0, a[0], k * 2.0) if k < 0.5 else lerpf(a[0], a[1], k * 2.0 - 1.0)
		for i in AudioServer.get_bus_effect_count(b):
			AudioServer.set_bus_effect_enabled(b, i, staerke > 0)

## Ein Film beginnt
func anlaufen() -> void:
	_bis = _t + PROJEKTOR

## So weit weicht die Musik gerade vom richtigen Tempo ab. Im Mittel 1, der Kessel bleibt also im Takt
func leiern() -> float:
	return 1.0 + staerke / 100.0 * (0.0026 * sin(_t * TAU * 0.55) + 0.0011 * sin(_t * TAU * 1.37) + 0.0006 * sin(_t * TAU * 6.3))

func laufen(delta: float, hoerbar: bool) -> void:
	_t += delta
	var k := staerke / 100.0 if hoerbar and not leise else 0.0
	var surrt := k * clampf((_bis - _t) / (PROJEKTOR * 0.6), 0.0, 1.0)
	if surrt > 0.0 and not _surren.playing:
		_surren.play(randf() * 4.0)
	elif surrt <= 0.0 and _surren.playing:
		_surren.stop()
	_surren.volume_db = linear_to_db(maxf(surrt, 0.0001))
	if k > 0.0 and _t >= _knack_ab:
		_knack_ab = _t + randf_range(KNACKEN.x, KNACKEN.y)
		_staub.stream = _knackser.pick_random()
		_staub.volume_db = linear_to_db(k) + randf_range(-8.0, 0.0)
		_staub.pitch_scale = randf_range(0.8, 1.2)
		_staub.play()
