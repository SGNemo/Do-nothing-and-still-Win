class_name TopfkriegTon
extends Ton
## Geräusche zu "Zwei Töpfe". Jede Endform hat ihren eigenen Klang, dazu platzende, überkochende und spuckende Töpfe.
## Gerechnet mit tools/werkstatt/ton/topfkrieg.py, liegt frei im Repo.

const EIGEN := {"topf-plopp": 0.45, "donner": 0.8, "rollen": 2.4, "feuer": 2.6, "geist": 3.0, "knochen": 2.2, "topf-zerspringt": 1.0} # Mindestabstand in Sekunden

var wann := {}

func _ready() -> void:
	super()
	for n: String in EIGEN:
		var satz := []
		while ResourceLoader.exists("res://ton/%s-%d.ogg" % [n, satz.size() + 1]):
			satz.append(load("res://ton/%s-%d.ogg" % [n, satz.size() + 1]))
		_klang[n] = satz

func _eigen(n: String, db := 0.0) -> void:
	if _uhr - wann.get(n, -99.0) >= EIGEN[n] * randf_range(1.0, 1.4):
		wann[n] = _uhr
		spiel(n, db)

func ereignis(ev: Dictionary) -> void:
	match ev.e:
		"spuckt":
			_eigen("topf-plopp", -3.0 if ev.eigen else -9.0)
			_treffer = true
		"walze":
			_eigen("rollen", -1.0 if ev.n > 5 else -5.0)
		"donner":
			_eigen("donner", -2.0)
		"brennt":
			_eigen("feuer", -4.0)
		"platzt":
			spiel("explosion", -7.0)
		"wumms":
			if ev.kind != Sim.GOLEM or randf() < 0.3:
				spiel("wumms", -6.0)
		"kommt_wieder":
			_eigen("geist" if ev.kind == Sim.GEIST else "knochen", -3.0)
		"verhext":
			_eigen("geist", -5.0)
		"steht_auf":
			_eigen("knochen", -6.0)
		"form":
			spiel("neue-truppe")
			_eigen(["knochen", "feuer", "donner", "rollen", "geist"][ev.g])
		"kocht_ueber":
			spiel("kessel-getroffen" if ev.eigen else "wumms", 0.0 if ev.eigen else -1.0)
			_eigen("topf-plopp")
		"zersprungen":
			_eigen("topf-zerspringt")
			spiel("explosion", -4.0)
		_:
			super(ev)
