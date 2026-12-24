extends SceneTree
## Filmklang anhören und messen, ohne Spiel: schreibt eine WAV neben die Bilder von --write-movie.
## godot --path . --audio-driver Dummy --resolution 64x64 --fixed-fps 60 --write-movie <Ordner>/x.png -s tools/filmklang.gd -- <Stärke> <Sekunden> <Ereignis> ...
## Ereignis: Datei,Sekunde,Bus,dB und bei Musik auf Wunsch ab welcher Sekunde. "film,0" lässt den Projektor anlaufen. "sauber" schaltet Knacken und Projektor aus.
var film: Node
var liste: Array = []
var ende := 0.0
var t := 0.0
var musik: Array[AudioStreamPlayer] = []

func _initialize() -> void:
	seed(7)
	var o := OS.get_cmdline_user_args()
	for n: String in ["Musik", "Geraeusche"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_volume_db(AudioServer.bus_count - 1, linear_to_db(0.36 if n == "Musik" else 0.64)) # die Regler, wie sie im Spiel anfangs stehen
	film = load("res://scripts/filmklang.gd").new()
	film.staerke = int(o[0])
	film.leise = "sauber" in o
	ende = float(o[1])
	root.add_child(film)
	for a in o.slice(2):
		if a != "sauber":
			liste.append(a.split(","))

func _process(delta: float) -> bool:
	for e: PackedStringArray in liste.duplicate():
		if t < float(e[1]):
			continue
		liste.erase(e)
		if e[0] == "film":
			film.anlaufen()
			continue
		var p := AudioStreamPlayer.new()
		p.stream = load("res://ton/%s.ogg" % e[0])
		p.bus = e[2]
		p.volume_db = float(e[3])
		root.add_child(p)
		p.play(float(e[4]) if e.size() > 4 else 0.0)
		if e[2] == "Musik":
			musik.append(p)
	film.laufen(delta, true)
	for p in musik:
		p.pitch_scale = film.leiern()
	t += delta
	return t >= ende
