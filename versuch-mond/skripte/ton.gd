class_name Ton
extends Node
var spieler: Array[AudioStreamPlayer] = []
var musik := AudioStreamPlayer.new()
var pfeife := AudioStreamPlayer.new()
var wirbel := AudioStreamPlayer.new()
var stueck := ""
var musik_laut := -14.0
var pf_laut := -60.0
var aus := false

func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		spieler.append(p)
	add_child(musik)
	musik.volume_db = -40.0
	for e in [[pfeife, "pfeife"], [wirbel, "wirbel"]]:
		var s: AudioStreamWAV = load("res://ton/%s.wav" % e[1])
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		e[0].stream = s
		e[0].volume_db = -60.0
		add_child(e[0])
	pfeife.play()

func _process(dt: float) -> void:
	musik.volume_db = lerpf(musik.volume_db, musik_laut, 1.0 - exp(-dt * 4.0))
	pfeife.volume_db = lerpf(pfeife.volume_db, pf_laut, 1.0 - exp(-dt * 14.0))
	AudioServer.set_bus_mute(0, aus)

func spiel(name_: String, laut := 0.0, hoch := 1.0) -> void:
	var weg := "res://ton/%s.ogg" % name_
	if not ResourceLoader.exists(weg):
		return
	for p in spieler:
		if not p.playing:
			p.stream = load(weg)
			p.volume_db = laut
			p.pitch_scale = hoch
			p.play()
			return

func eins(name_: String, n: int, laut := 0.0, hoch := 1.0) -> void:
	spiel("%s-%d" % [name_, randi_range(1, n)], laut, hoch * randf_range(0.94, 1.06))

func lied(name_: String) -> void:
	if name_ == stueck or not ResourceLoader.exists("res://ton/%s.ogg" % name_):
		return
	stueck = name_
	var s: AudioStreamOggVorbis = load("res://ton/%s.ogg" % name_)
	s.loop = true
	musik.stream = s
	musik.volume_db = -40.0
	musik.play()

func trommeln(an: bool) -> void:
	if an and not wirbel.playing:
		wirbel.volume_db = -7.0
		wirbel.play()
	elif not an:
		wirbel.stop()
