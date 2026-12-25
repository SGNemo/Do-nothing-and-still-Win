extends "res://scripts/kern_main.gd"
## Spielschleife für den Versuch "Verschmelzen im Kessel".
## Zum Ansehen: godot --path . res://schmelze.tscn -- auto=klug seed=3 sturm=6 band=12-14*90,23*16 koch=12-14 shots=/pfad shotat=5,20

func _init() -> void:
	world.free()
	world = SchmelzeWelt.new()
	hud.free()
	hud = SchmelzeHud.new()

func _regeln(samen: int) -> Kern:
	var s := Schmelze.new(samen, true)
	if opt.has("band"): # Art, Reiter und Zahl: 12-14*90
		for h: Schmelze.Held in s.band.duplicate():
			s._weg(h)
		for p: String in opt.band.split(","):
			var wer := p.get_slice("*", 0)
			s._neu(int(wer.get_slice("-", 0)), int(wer.get_slice("-", 1)) if "-" in wer else -1, float(p.get_slice("*", 1)))
		s.kipp = true
		s.fusionen = 1
		if s.paused:
			s._offer()
	return s
