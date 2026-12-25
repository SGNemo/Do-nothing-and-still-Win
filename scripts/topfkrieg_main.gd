extends "res://scripts/kern_main.gd"
## Spielschleife für den Versuch "Zwei Töpfe".
## Zum Ansehen: godot --path . res://topfkrieg.tscn -- auto=klug seed=3 etappe=6 topf=0*3,3*2,5 kunst=0,3 shots=/pfad shotat=5,20

func _init() -> void:
	world.free()
	world = TopfkriegWelt.new()
	hud.free()
	hud = TopfkriegHud.new()
	ton.free()
	ton = TopfkriegTon.new()

func _regeln(samen: int) -> Kern:
	var s := Topfkrieg.new(samen, true)
	if opt.has("topf"): # Art und Stufe: 0*3
		s.topf.clear()
		for p: String in opt.topf.split(","):
			s._rein(int(p.get_slice("*", 0))).stufe = int(p.get_slice("*", 1)) if "*" in p else 1
	if opt.has("kunst"):
		for p: String in opt.kunst.split(","):
			s.kunst[int(p)] = true
	s._formen()
	s.events.clear()
	if opt.has("etappe"):
		s.wave = int(opt.etappe) - 1
		s.enemies.clear()
		s.boss = null
		while s.karten < s.KARTE_BEI.size() and s.karten < s.wave * 1.3:
			s.umgehauen = s._ziel(s.karten)
			s.karten += 1
		s._etappe()
		if opt.has("fast"): # der rote Topf platzt gleich, zum Ansehen von Übergang und Schluss
			s.gp_hp = 1.0
	if opt.has("topf") or opt.has("etappe"):
		s.taken = 9
		s._offer()
	return s
