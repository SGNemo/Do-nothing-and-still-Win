class_name Klang
extends Node
## Musik in drei Spuren, die mit dem Licht dazukommen. Geräusche leise und höchstens ein paar je Sekunde.
const NAMEN: Array[String] = ["blitz", "rakete", "bass", "maeher", "strahl"]
const LAUT: Array[float] = [-17.0, -13.0, -10.0, -21.0, -21.0]
var spuren: Array[AudioStreamPlayer] = []
var proben := {}
var spieler := AudioStreamPlayer.new()
var pause: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var stumm := false

func _ready() -> void:
	for i in 3:
		var p := AudioStreamPlayer.new(); var st: AudioStreamOggVorbis = load("res://ton/musik-%d.ogg" % (i + 1)); st.loop = true
		p.stream = st; p.volume_db = -60.0 if i else -14.0; add_child(p); spuren.append(p)
	for p in spuren: p.play()
	var poly := AudioStreamPolyphonic.new(); poly.polyphony = 24; spieler.stream = poly; add_child(spieler); spieler.play()
	for n in NAMEN:
		for i in 3: proben[n + str(i)] = load("res://ton/%s-%d.ogg" % [n, i + 1])
	for n in ["summen", "tipp", "kreis", "da", "leer"]: proben[n] = load("res://ton/%s.ogg" % n)

func eins(n: String, db: float, hoehe := 1.0) -> void:
	(spieler.get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(proben[n], 0.0, db, hoehe)

func schritt(e: PackedFloat32Array, menge: float) -> void:
	for j in range(0, e.size(), 6):
		var a := int(e[j])
		if a < 5 and pause[a] <= 0.0:
			pause[a] = randf_range(.09, .16) + menge * .002
			eins(NAMEN[a] + str(randi() % 3), LAUT[a] - minf(menge * .12, 6.0), randf_range(.88, 1.12))

func _process(d: float) -> void:
	for i in 5: pause[i] -= d

func licht(l: float, d: float, an: bool) -> void:
	var z: Array[float] = [-13.0, lerpf(-50.0, -13.0, clampf((l - 185.0) / 60.0, 0, 1)), lerpf(-50.0, -12.0, clampf((l - 380.0) / 220.0, 0, 1))]
	for i in 3: spuren[i].volume_db = move_toward(spuren[i].volume_db, z[i] if an or i == 0 else -50.0, d * 14.0)

func umschalten() -> void:
	stumm = not stumm; AudioServer.set_bus_mute(0, stumm)
